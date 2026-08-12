# Stage 4A — Money-Flow + Asset-Authority Mapping

## Scope and intent
This document is **Stage 4A only**: structural mapping of money movement and authority paths for TermMax V2 production surfaces (A/B), prioritizing core contracts that sit between user input and real asset transfer.

- **No PoC**
- **No vulnerability claim**
- **No exploitability conclusion**

Primary contracts mapped:
- `TermMaxMarketV2`
- `TermMaxOrderV2`
- `TermMaxVaultV2` + `OrderManagerV2`
- `AbstractGearingTokenV2`
- `TermMaxRouterV2` + whitelisted swap adapters

---

## 1) Asset-entry map (who deposits, who is credited, where stored, who can withdraw)

### 1.1 Debt token assets (USDC / RLUSD / similar debt assets)

#### Entry path A: Market mint
- Function: `TermMaxMarketV2.mint(recipient, debtTokenAmt)`
- Deposit actor: caller (`debtToken.safeTransferFrom(caller, market, amt)`)
- Accounting credit: recipient gets `FT` + `XT` mint 1:1 (same amount)
- Storage location: market contract debt-token balance
- Potential exit controllers:
  - `TermMaxMarketV2.burn(...)` (requires FT+XT burn)
  - `TermMaxMarketV2.redeem(...)` post-maturity window

#### Entry path B: Vault deposit (ERC4626 share mint)
- Function: `TermMaxVaultV2._deposit(...)`
- Deposit actor: caller sends vault `asset()` to vault
- Accounting credit: receiver gets vault shares
- Storage location:
  - directly vault, then
  - delegated `OrderManagerV2.depositAssets()` may push to configured pool (`IERC4626.deposit`)
- Potential exit controllers:
  - share owner / approved caller via ERC4626 withdraw/redeem
  - delegated `OrderManagerV2.withdrawAssets(...)`

#### Entry path C: Router collateralized borrowing flow
- Functions: `TermMaxRouterV2.borrowTokenFromCollateral*`, `leverage(...)`
- Deposit actor: user sends collateral and/or xt into router
- Accounting credit:
  - GT debt position minted by market/GT contracts
  - resulting FT/XT/debt assets routed through swap paths
- Storage location: transiently router, then market/order/GT/pool locations
- Potential exit controllers:
  - GT owner/delegate repayment/removal/liquidation paths

---

### 1.2 Collateral assets (USPC, ETH-like wrappers, other market collateral)

#### Entry path A: GT mint / issue Ft
- Functions:
  - `TermMaxMarketV2.issueFt(...)` -> `gt.mint(...)`
  - `TermMaxMarketV2.leverageByXt(...)` -> flash callback -> `gt.mint(...)`
- Deposit actor:
  - caller or callback provider contributes collateral data/asset transfer via GT implementation
- Accounting credit:
  - GT loan position (`loanMapping[id]`) with debt + collateralData
  - FT issuance to recipient / treasurer fee
- Storage location: GT collateral custody logic in concrete GT implementation
- Potential exit controllers:
  - GT owner/delegate via repay/remove-collateral/flashRepay/liquidate/delivery paths

#### Entry path B: Router rollover/flash repay callbacks
- Functions: `TermMaxRouterV2.executeOperation(...)` callback family
- Deposit actor: caller (or delegated external venue) during rollover sequence
- Accounting credit: new GT/collateralized position or external protocol collateral account (Aave/Morpho modes)
- Storage location: router transiently; then GT/external lending protocol
- Potential exit controllers: GT owner flow + callback sequence permissions

---

### 1.3 FT / XT assets

#### Entry path A: Market mint / issue
- FT+XT minted in `mint`; FT minted in `issueFt` and `issueFtByExistedGt`
- Credit location: recipient / treasurer

#### Entry path B: Order swaps
- `TermMaxOrderV2.swapExactTokenToToken` and `swapTokenToExactToken`
- User sends input token; receives output token
- Internal reserves updated; optional swap callback (`swapTrigger.afterSwap`)
- Storage location: order balances +/- pool balance

#### Entry path C: Vault accounting via `afterSwap`
- For vault-owned orders, `swapTrigger` is vault
- `TermMaxVaultV2.afterSwap` delegatecalls `OrderManagerV2.afterSwap`
- Virtual accounting updates (`_totalFt`, `_annualizedInterest`, `_accretingPrincipal` lifecycle)

---

### 1.4 Vault shares
- Minted on deposit (`_mint(recipient, shares)`) in `TermMaxVaultV2._deposit`
- Burned on withdraw/redeem/withdrawFts/dealBadDebt
- Represents claim on vault `totalAssets()` (virtual principal + accrued mechanics)
- Withdraw authority: owner or allowance spender

---

## 2) Asset-exit map (transfer/withdraw/redeem/claim/settle/repay)

### 2.1 Market exits
- `burn(...)` -> burns FT+XT, transfers debt token to recipient
- `redeem(...)` -> post-deadline proportionate claim on debt token + GT delivery output

### 2.2 Order exits
- `withdrawAssets(token, recipient, amount)` (onlyOwner/maker)
- `redeemAll(recipient)` (onlyOwner, maturity redemption path)
- `withdrawAllAssetsBeforeMaturity(recipient)` (onlyOwner)
- `borrowToken(recipient, amount)` (onlyOwner)
- swap outputs in `swap*` transfer output tokens to recipient

### 2.3 Vault exits
- ERC4626 withdraw/redeem via `_withdraw` delegatecalls `OrderManagerV2.withdrawAssets`
- `withdrawFts(order, amount, recipient, owner)` burns shares and releases FT from order
- `dealBadDebt(...)` burns shares, pays collateral against bad debt bucket
- `withdrawPerformanceFee(...)` (curator/perf-fee authority path)

### 2.4 GT exits / debt reduction exits
- `repay`, `flashRepay`, `repayAndRemoveCollateral`, `removeCollateral`, `liquidate`, `delivery`
- Debt/FT repayments are transferred into market (`safeTransferFrom(msg.sender, marketAddr(), amt)`)
- Collateral transferred out to owner/caller/liquidator/recipient per branch

### 2.5 Router exits
- `swapTokens` final recipient payout
- `flashRepayFromColl` / `flashRepayToGetCollateral` output transfer
- `swapAndRepay` returns residual repayToken to user
- rollover paths return/assign new GT and external protocol positions

---

## 3) Debt lifecycle map

### Debt creation
- GT debt minted via:
  - `TermMaxMarketV2.issueFt` (gt.mint)
  - `TermMaxMarketV2.issueFtByExistedGt` (gt.augmentDebt)
  - `TermMaxMarketV2.leverageByXt` (gt.mint after flash callback)
- Borrow surfaces also materialize debt via router-assisted flows.

### Debt reduction
- GT-level repayment paths:
  - `AbstractGearingTokenV2.repay`
  - `flashRepay`
  - `repayAndRemoveCollateral`
  - liquidation path repayment
- Repay token can be debtToken or FT depending on branch (`byDebtToken`).

---

## 4) Share mint/burn map

### Vault shares
- Mint: `TermMaxVaultV2._deposit`
- Burn:
  - `TermMaxVaultV2._withdraw`
  - `withdrawFts`
  - `dealBadDebt`

### FT / XT (market-issued fungibles)
- Mint:
  - `TermMaxMarketV2.mint` (FT + XT)
  - `issueFt`, `issueFtByExistedGt` (FT)
- Burn:
  - `TermMaxMarketV2.burn`
  - `TermMaxMarketV2._redeem` (FT)
  - GT repay/burn interactions through market flows

---

## 5) Settlement / maturity map

### Maturity-sensitive branches
- `TermMaxMarketV2._checkDeadline()` gates redeem window (maturity + optional liquidation window)
- GT paths reject expired operations (`GtIsExpired`) for active-loan operations
- Order open/expiry checks (`onlyOpen`, order expiry timestamp)
- Vault `OrderManagerV2._accruedInterest` iterates maturities and adjusts annualized buckets

### Core settlement outputs
- Market redeem pays debt token and triggers GT delivery
- Order redeem-all aggregates market redemption + pool redemption
- Vault share withdrawals rely on accrued principal/interest accounting state

---

## 6) External callback surfaces

1. **Market flash-loan callback**
   - `TermMaxMarketV2._leverageByXt` calls `IFlashLoanReceiver(loanReceiver).executeOperation(...)`
2. **Order swap callback**
   - `TermMaxOrderV2.swap*` optionally calls `orderConfig.swapTrigger.afterSwap(...)`
   - Vault-owned orders set swapTrigger to vault/order-manager path
3. **GT flash-repay callback**
   - `AbstractGearingTokenV2._flashRepay` calls `IFlashRepayer(msg.sender).executeOperation(...)`
4. **Router callback handlers**
   - `TermMaxRouterV2.executeOperation(...)` overloads for market and GT callback forms
5. **ERC721 receiver hooks**
   - Router and helper contracts implement `onERC721Received`

---

## 7) Delegatecall surfaces

1. `TermMaxVaultV2._delegateCall(...)` -> `ORDER_MANAGER_SINGLETON.delegatecall(data)`
   - Vault storage is mutated by OrderManager logic under delegatecall.
2. `TermMaxRouterV2._executeSwapUnits(...)` -> `adapter.delegatecall(dataToSwap)`
   - Router storage/context is shared with adapter execution.

Both are structural high-impact boundaries for later stages (authority + storage assumptions), but this stage makes no exploit claim.

---

## 8) User-controlled parameters that can influence eventual asset transfer

### Directly user-specified in high-level calls
- Swap direction/token pair and amount (`swap*`, router swap paths)
- Recipient addresses (many market/order/router methods)
- Deadlines and min/max constraints in swaps
- Callback payload bytes (market leverage callbackData, GT flashRepay callbackData, router rollover payloads)
- Repay mode (`byDebtToken` flags)
- Position identifiers (`gtId`, order addresses in vault/order interfaces)

### Conditionally user-influenced via delegated routes
- Adapter selection and adapter calldata in router swap units (subject to whitelist checks)
- Path composition and sequencing in router swaps
- Whether flow uses on-chain router balance vs transferFrom (`useBalanceOnchain`)

---

## 9) End-to-end chains (user input -> accounting -> real transfer)

### Chain A: User debt deposit -> market FT/XT credit -> debt withdrawal
1. User `mint` transfers debt token to market.
2. Market mints FT+XT to recipient.
3. Later `burn` burns FT+XT and transfers debt token out.

### Chain B: User vault deposit -> share mint -> delegated asset management -> withdraw
1. User deposits vault asset, receives shares.
2. Vault delegatecalls OrderManager to increase `_totalFt/_accretingPrincipal` and possibly pool-deposit.
3. User withdraw burns shares and delegate-withdraws underlying asset.

### Chain C: User swap against order -> callback -> vault accounting mutation -> future share redemption capacity
1. User calls order `swap*` with token+amount+deadline.
2. Order computes reserve deltas and calls swapTrigger (`afterSwap`) when configured.
3. Vault path delegatecalls OrderManager `afterSwap`, mutating annualized/principal accounting.
4. Share `maxWithdraw/totalAssets` are subsequently impacted by this accounting path.

### Chain D: Collateralized debt position
1. User collateral enters GT mint path (`issueFt`/`leverageByXt`).
2. GT debt recorded in `loanMapping`.
3. Repay/liquidate/remove-collateral paths reduce debt and transfer collateral/debt tokens according to branch.

### Chain E: Router orchestrated transitions
1. User provides inputs/path config.
2. Router performs whitelisted adapter delegatecall swaps + callback-mediated operations.
3. Router/GT/market settle final balances and transfer residual/output to recipient.

---

## 10) Highest-value contracts/functions between user input and real transfer

### Market (`TermMaxMarketV2`)
- `mint`, `burn`, `issueFt`, `issueFtByExistedGt`, `leverageByXt`, `redeem`

### Order (`TermMaxOrderV2`)
- `swapExactTokenToToken`, `swapTokenToExactToken`, `_rebalance`, `redeemAll`, `withdrawAllAssetsBeforeMaturity`, `borrowToken`

### Vault + OrderManager
- `TermMaxVaultV2._deposit/_withdraw/withdrawFts/dealBadDebt/afterSwap`
- `OrderManagerV2.depositAssets/withdrawAssets/withdrawFts/dealBadDebt/afterSwap/_accruedInterest`

### GT
- `mint`, `augmentDebt`, `repay`, `flashRepay`, `repayAndRemoveCollateral`, `liquidate`, `delivery`

### Router
- `_executeSwapUnits` (adapter delegatecall), `leverage`, `flashRepay*`, `rollover*`, `swapAndRepay`, callback `executeOperation` handlers

---

## Stage 4A completion marker
This money-flow map is the base layer for Stage 4B (authority graph) and Stage 4C (economic invariants), without making any finding claims.
