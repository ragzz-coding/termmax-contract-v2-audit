# C-4B-02 Kill Attempt — Entitlement / Authority Invariants

**Date:** 2026-08-12  
**Method:** Source reconstruction (HEAD) + live eth_call probes + Stage 3 H-01 fork results.  
**No new PoC.** No mainnet txs. PoC only if a path survived.

---

## Kill criteria (from Stage 4C)

Kill C-4B-02 if:
1. Every unprivileged-reachable delegated function is preceded by ownership/allowance/order-membership checks matching intended entitlement.
2. Storage mutation map shows no path to asset authority drift without corresponding share/protocol authorization.

Survive if:
- Any delegated state transition can alter withdrawable authority without equivalent entitlement changes **in a way that yields unauthorized extraction/freezing/insolvency**.

Economic gate (user):
> attacker input → unauthorized state change → real entitlement → actual extraction/freezing/insolvency

---

## K1 — OM target not attacker-selectable

**Evidence:** `ORDER_MANAGER_SINGLETON` is `immutable` set in vault constructor. Live:
- USDC vault → `0xAEc65F8F…4b41`
- TMKR-RLUSD → same OrderManagerA

**Result:** Attacker cannot redirect `_delegateCall` to hostile code. **KILLED** as confused-deputy via target swap.

---

## K2 — Direct OM calls blocked (`onlyProxy`)

**Code:** `OnlyProxyCall.onlyProxy` requires `addressThis != address(this)`.

**Live probe:**
```
cast call OrderManagerA afterSwap(...) 
→ revert OnlyCallableThroughProxy() (selector 0x0bcd1474)
```

**Result:** Unprivileged caller cannot invoke OM storage logic against OM's own (empty) storage to forge vault state. **KILLED.**

---

## K3 — Vault builds OM calldata (no arbitrary selector injection)

All vault wrappers use `abi.encodeCall(IOrderManager*.specificFn, (...))`. User controls **parameters of the vault function**, not the OM selector stream.

**Result:** No C-4B-01-style "user-controlled external call target under delegatecall." **KILLED** for arbitrary-call authority.

---

## K4 — `depositAssets` entitlement conservation

**Path:** `deposit/mint` → transfer asset in → `depositAssets` → mint shares.

| Check | Status |
|---|---|
| Assets pulled from caller before OM | Yes (`safeTransferFrom`) |
| `_totalFt` / `_accretingPrincipal` += `assets * DECIMAL_BASE_SQ` | Matches contributed assets |
| Shares minted via ERC4626 preview | Tied to `totalAssets` |

**Unauthorized extraction?** No — attacker funds themselves. **KILLED.**

---

## K5 — `withdrawAssets` entitlement conservation

**Path:** `withdraw/redeem` → `_spendAllowance` if needed → `withdrawAssets` → burn shares.

| Check | Status |
|---|---|
| Ownership / allowance before OM | Yes |
| OM `_reduceAssets` decreases principal by same `assets` | Yes |
| Asset payout to `receiver` | Yes |
| Shares burned after successful OM | Yes (`nonReentrant`) |

**Unauthorized extraction?** Requires owning/approved shares. **KILLED.**

---

## K6 — `withdrawFts` entitlement conservation

**Path:** preview shares for `amount` → maxRedeem check → allowance → OM `withdrawFts` (`_checkOrder` + `_reduceAssets` + `order.withdrawAssets(ft,…)`) → burn.

| Check | Status |
|---|---|
| Share burn matches `previewWithdraw(amount)` | Yes |
| Order must be vault-owned (`_orderMaturityMapping`) | Yes |
| FT withdrawn from that order only | Yes |

**Unauthorized extraction?** No path to FT without burning proportional shares. **KILLED.**

---

## K7 — `dealBadDebt` entitlement conservation

**Path:** collateral≠asset → preview shares → maxRedeem → allowance → **burn first** → OM pays pro-rata collateral from `_badDebtMapping`.

| Check | Status |
|---|---|
| Requires preexisting `_badDebtMapping[collateral] > 0` | Yes (set by curator `redeemOrder`) |
| `amount <= badDebtAmt` | Yes |
| Shares burned for `badDebtAmt` face | Yes |
| Collateral out = `amount * collBal / badDebt` | Pro-rata, not free mint |

**Unauthorized extraction?** Cannot invent bad debt without curator redeem; cannot claim without shares. **KILLED.**

---

## K8 — Curator-only delegated paths

`createOrder`, `updateOrdersConfiguration`, `removeLiquidityFromOrders`, `redeemOrder`, `withdrawPerformanceFee` — all `onlyCuratorRole` (or owner).

**Result:** Out of unprivileged C-4B-02 attacker model. **KILLED** for unprivileged reach.

---

## K9 — `afterSwap` authorization (order membership)

**Vault wrapper:** `whenNotPaused` only — no ownership check (callback design).

**OM gate:**
```solidity
maturity = _orderMaturityMapping[msg.sender];
require(maturity != 0, UnauthorizedOrder(orderAddress));
```

**How orders enter the map:** only curator `createOrder` → OM sets `_orderMaturityMapping[order] = maturity` and hardcodes `swapTrigger = vault`.

**Can attacker change `swapTrigger`?**  
`TermMaxOrderV2.setGeneralConfig` is `onlyOwner`. Vault-created orders have `maker = vault`. Curator `updateOrdersConfiguration` calls only `setCurveAndPrice` — **not** `setGeneralConfig`.

**Live probe:**
```
cast call USDC_Vault afterSwap(...) --from 0x00…01
→ revert UnauthorizedOrder(0x00…01) (selector 0x10dacb5d)
```

**Result:** Fake/direct callback from EOA **fails**. Only vault-registered orders can drive afterSwap. **Boundary authorization KILLED.**

---

## K10 — `afterSwap` economic effect (survives as *mechanism*, dies as *exploit*)

### What afterSwap can do without the swapper holding vault shares
- Update `_totalFt`, `_annualizedInterest`, `_maturityToInterest`
- Accrue into `_accretingPrincipal` over time → change `totalAssets()` / `maxWithdraw` for **all** LPs (pro-rata)
- Optionally `_releaseLiquidity`: withdraw from pool → `market.mint(order, amount)` — assets stay in vault's order, **not** attacker EOA

### Constraints
- Deltas are **order-computed** from a real swap, not free-form attacker integers into OM
- `_checkLockedFt`: `_accretingPrincipal + _performanceFee <= _totalFt`
- Negative-interest and `_checkApy` on FT-decreasing swaps
- Near maturity: `deltaAnnualizedInterest = ftChanges * 365 days / (maturity - now)` amplifies the **metric** (H-01)

### Prior fork evidence (Stage 3 H-01 — do not re-run as C-4B-02 PoC)
- Near maturity: `annualizedInterest` jumped ~8× on adversarial swap (**mechanism real**)
- Attacker vs victim `maxWithdraw` extras were **pro-rata** (~10:1 LP weights), not attacker-selective
- Attacker with **no** vault shares: `maxWithdraw` stayed `0`
- Swap economics: attacker lost on the trade; incremental withdrawable (+103 USDC units) negligible vs input
- Locked-FT invariant held

### Economic gate applied

| Step | Result |
|---|---|
| attacker input | Yes (public swap) |
| unauthorized state change | **No** — state change is protocol-authorized for vault-owned orders |
| real entitlement for attacker alone | **No** — pro-rata LP only; zero if not LP |
| actual extraction / freeze / insolvency | **Not demonstrated**; USDC path NO IMPACT |

**Result for C-4B-02:** afterSwap does **not** create a delegatecall *authority bypass*. Remaining near-maturity formula curiosity is **H-01 / C-4B-03**, already fork-tested to no extraction on the primary USDC surface. **KILLED as C-4B-02 survival.**

---

## K11 — Reentrancy note (`afterSwap` lacks `nonReentrant`)

Vault `afterSwap` is not `nonReentrant`. During `_releaseLiquidity`, OM may call `pool.withdraw` and `market.mint`.

- Vault deposit/withdraw **are** `nonReentrant` — cross-entry from callback into those paths blocked if reentrancy guard engages on same vault.
- Order swap itself is `nonReentrant` on the order.
- No identified path where afterSwap external calls re-enter to forge share burns or drain without entitlement.

Treated as **defense-in-depth gap**, not proven exploitable authority break. Does not alone survive C-4B-02.

---

## Kill summary table

| Path | Unprivileged reach | Auth matching entitlement | Asset to attacker without entitlement | Verdict |
|---|---|---|---|---|
| deposit | Yes | Yes | N/A (self-fund) | KILL |
| withdraw | Yes | Yes | No | KILL |
| withdrawFts | Yes | Yes | No | KILL |
| dealBadDebt | Yes | Yes | No | KILL |
| afterSwap (direct) | Attempt | Order map rejects | No | KILL |
| afterSwap (via order swap) | Yes | Order-gated, intended | No (pro-rata / none) | KILL for C-4B-02 |
| curator OM ops | No | Role | N/A | OOS |
| direct OM | Attempt | onlyProxy | No | KILL |

**No surviving unprivileged path meeting the economic gate.**

---

## What was *not* claimed

- Did not re-prove H-01 globally closed on TMKR-RLUSD (prior Stage 3 gap remains).
- Did not declare the near-maturity division "beautiful design" — only that it does not convert into C-4B-02 Critical extraction under available evidence.
- Did not audit C-4B-03/04/05/06 (hard stop if C-4B-02 dies).
