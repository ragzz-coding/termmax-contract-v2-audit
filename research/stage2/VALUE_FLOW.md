# Stage 2 — Value Flow Analysis

Tracks attacker-relevant paths: input → state transition → token movement → accounting → economic result.

---

## 1. Market mint / burn (liquidity)

```text
User debtToken
  → market.mint → FT+XT minted 1:1
  → debt held on market

User FT+XT
  → market.burn → debt returned
```

**Divergence risk:** Low if FT/XT always paired. Broken by fee FT minting (treasurer FT without XT) — intentional dilution.

---

## 2. Borrow / issue FT

```text
User collateral
  → gt.mint (pull collateral to GT)
  → ft.mint(user) + ft.mint(treasurer fee)
  → GT.debtAmt accounting += debt
```

No debtToken locked at issue time. Solvency depends on later repayments + collateral delivery at redeem.

**Leverage flash path**

```text
market.leverageByXt
  → debtToken.transfer(loanReceiver, xtAmt)
  → IFlashLoanReceiver.executeOperation(...)  // untrusted callback
  → gt.mint(loanReceiver, gtReceiver, debt, collateralData)  // pulls collateral from loanReceiver
  → xt.burn(xtOwner, caller, xtAmt)
  → ft.mint(treasurer, leverageFee)
```

**Critical ordering:** debt leaves market **before** collateral is secured. Failure to supply collateral reverts; success mints undercollateralization risk only via oracle/LTV checks inside `gt.mint`.

---

## 3. Order swap (AMM)

```text
Taker tokens in
  → curve quote (TermMaxCurve)
  → optional swapTrigger.afterSwap (vault interest update)
  → pull input / push output
  → _rebalance: market.mint/burn and/or pool.withdraw and/or issueFtToSelf(gtId)
  → fee FT to treasurer
```

**Divergence risks:**
- Curve reserve assumptions vs actual FT/XT balances  
- Negative XT/FT reserves triggering pool withdraw or GT debt increase  
- Vault `afterSwap` virtual `_totalFt` / interest vs real order assets

---

## 4. Repay / flash repay

```text
repay:
  reduce GT.debtAmt → (full) return collateral to owner
  → transfer debt or FT to market

flashRepay:
  reduce debt / remove collateral in storage
  → transfer collateral to msg.sender FIRST
  → callback executeOperation
  → transferFrom repayToken to market
```

**Divergence risk:** classic flash pattern; protected by `nonReentrant` + atomic repay pull. Callback can interact with external venues (Router swaps). Oracle-only attacks during callback need TermMax defect to qualify.

---

## 5. Liquidation

```text
liquidator pays debt or FT to market
  → _calcLiquidationResult splits collateral
  → liquidator / treasurer / owner
  → reduce or burn GT
```

**Divergence risk:** price scale / half-liquidation threshold math; reward percentages; repay-by-FT vs debt asymmetry for market reserves.

---

## 6. Maturity redeem

```text
After maturity (+ liquidation window if liquidatable):
  burn ALL FT balanceOf(market) reserves
  proportion = ftAmount / ft.totalSupply()
  burn user FT
  gt.delivery(proportion)  // uses GT ERC20 balanceOf(GT) * proportion
  transfer debtToken.balanceOf(market) * proportion
```

**Divergence risks:**
- Delivery uses **ERC20 balance**, not sum of `loanMapping` collateral  
- Sequential redeemers share remaining pool; rounding dust  
- FT repaid onto market burned as reserves — correct non-dilution design, but easy to get wrong in forks/custom markets

---

## 7. Vault deposit / withdraw

```text
deposit:
  transfer asset → vault
  → OrderManager.depositAssets: _totalFt += amt*S; _accretingPrincipal += amt*S
  → optional pool.deposit

withdraw:
  preview shares from totalAssets() = previewPrincipal/S
  → reduce virtual principal/totalFt
  → pool.withdraw or transfer asset
```

**Divergence risk (HIGH priority):** `totalAssets()` is **virtual** (accrued interest model), not `asset.balanceOf(vault)+pool+orders` mark-to-market. If virtual assets > liquid assets, withdrawals revert → **temporary freezing**; if ordering allows drain while virtual inflated → **insolvency for remaining LPs**.

---

## 8. Vault order lifecycle

```text
curator createOrder(market)
  → market.createOrder(maker=vault, swapTrigger=vault)
  → register maturity in vault

swaps on order → vault.afterSwap → update _totalFt / annualized interest

curator redeemOrder
  → order.redeemAll
  → if shortfall: _badDebtMapping[collateral] += badDebt
  → deposit remaining asset to pool

dealBadDebt (shareholder)
  → burn shares / reduce principal
  → claim proportional collateral balance on vault
```

**Divergence risks:** badDebt vs actual collateral; interest update near maturity (`/ (maturity - block.timestamp)`); unauthorized order callback rejection relies on `_orderMaturityMapping`.

---

## 9. Router batch

```text
user tokens → router
  → delegatecall adapters (whitelisted)
  → market/gt operations
  → return tokens
```

**Divergence risk:** adapter bug = router storage/balance compromise (confused deputy with router privileges during delegatecall).

---

## 10. Priority “accounting ≠ balance” checklist

| Location | Accounting | Tokens | Priority |
| --- | --- | --- | --- |
| Vault | `_accretingPrincipal`, `_totalFt` | pool + idle + orders | **P0** (A vaults TVL) |
| GT | `loanMapping[].collateralData` | collateral ERC20 on GT | **P0** (B markets) |
| Market redeem | FT supply / reserves | debt on market + GT collateral | **P0** |
| Order | curve reserves / virtualXt | FT/XT/debt/pool | **P1** |
| Bad debt map | `_badDebtMapping` | collateral on vault | **P1** |
