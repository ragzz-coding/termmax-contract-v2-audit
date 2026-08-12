# Stage 2 — Accounting Invariants

Explicit invariants to attack. Violation ⇒ candidate impact if reachable by unprivileged attacker with economic effect.

Notation: `S = Constants.DECIMAL_BASE_SQ` where vault amplifies amounts.

---

## I-FTXT — FT/XT pairing

**Statement:** For market liquidity mint/burn, ΔFT = ΔXT = Δdebt.  
**Allowed exception:** Treasurer fee FT minted on `issueFt` / `leverageByXt` without XT.  
**Break ⇒** redeem dilution / insolvency edge cases.  
**Status:** Exception is design; watch unexpected FT mint sites.

---

## I-GT-COL — GT collateral escrow

**Statement:** `Σ loanMapping[id].collateralAmount ≤ collateral.balanceOf(GT)` (ERC20 GT), except transient donation.  
**Break ⇒** delivery/liquidation overpay (if balance inflated) or underpay (if balance short).  
**Attack angle:** donation (usually not theft); shortfall from buggy remove/delivery.

---

## I-GT-DEBT — debt accounting

**Statement:** GT `debtAmt` decreases only via repay/flashRepay/liquidate; increases via mint/augmentDebt.  
**Break ⇒** free debt reduction or unbounded issue.

---

## I-REDEEM — post-maturity conservation

**Statement:** Across all successful `redeem` calls after deadline, total debt paid + collateral delivered to FT holders equals market debt balance + GT collateral reserve at unlock (modulo fees already paid and rounding).  
**Break ⇒** first redeemers extract > pro-rata share, or last redeemers frozen.

---

## I-REDEEM-PREVIEW — preview matches execution

**Statement:** `previewRedeem` denominator `(totalSupply - balanceOf(market))` matches redeem after burning reserves.  
**Break ⇒** sandwich / mis-quote (usually UX; theft if executable arb against vaults relying on preview).

---

## I-VAULT-SOLVENCY — virtual ≤ claimable

**Statement:** Sum of user `convertToAssets(shares)` should not durably exceed assets the vault can actually deliver (pool + idle + order residual + bad-debt collateral claims), except temporary unrealized FT discount that resolves at maturity.  
**Break ⇒** insolvency or temporary freeze.  
**Priority:** TMKR-RLUSD / TermMax-USDC-Vault-V2.

---

## I-VAULT-LOCKED — locked FT

**Statement:** `_accretingPrincipal + _performanceFee ≤ _totalFt` after interest/swap updates (`_checkLockedFt`).  
**Break ⇒** accounting corruption; blocked by check (DoS) or bypass (theft).

---

## I-VAULT-INTEREST — annualized interest consistency

**Statement:** `_annualizedInterest` reflects sum of maturity buckets; near-maturity updates must not inflate claimable assets beyond economic FT value.  
**Formula risk:** `deltaAnnualizedInterest = ftChanges * 365 days / (maturity - block.timestamp)`.  
**Break ⇒** share price manipulation / insolvency.

---

## I-VAULT-ORDER — afterSwap authorization

**Statement:** Only orders in `_orderMaturityMapping` may affect vault interest via `afterSwap`.  
**Break ⇒** external order manipulates vault accounting (confused deputy).

---

## I-BADDEBT — bad debt claims

**Statement:** `_badDebtMapping[collateral]` tracks redeem shortfall; `dealBadDebt` pays `amount * balance / badDebt` and reduces principal by `amount`.  
**Break ⇒** over-claim collateral or unfair share burn.

---

## I-ORDER-LIQ — order reserves

**Statement:** Swaps cannot extract more FT/XT/debt than rebalancing can source from balances/pool/gtId.  
**Break ⇒** insolvent order / taker loss / maker loss.

---

## I-LIQ — liquidation fairness

**Statement:** Liquidator reward bounded; owner residual correct; cannot liquidate healthy positions; half-liq threshold uses consistent decimals.  
**Break ⇒** value extraction from healthy users or frozen underwater positions.

---

## I-AUTH — capability confinement

**Statement:** Unprivileged callers cannot set vault pools/markets, factory whitelist, router adapters, or steal escrow without satisfying protocol rules.  
**Break ⇒** direct theft.
