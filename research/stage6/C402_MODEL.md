# C-4B-02 Model — Vault → OrderManager delegatecall accounting authority

**Candidate:** Vault immutable manager trust vs delegated accounting authority breadth  
**Date:** 2026-08-12  
**Scope:** Static reconstruction + live auth probes + prior H-01 fork evidence. No exploit. No PoC (kill path).

---

## Exact assumption under test

> When `TermMaxVaultV2` `delegatecall`s immutable `ORDER_MANAGER_SINGLETON`, OrderManager logic cannot mutate vault accounting/asset authority beyond what vault entry authorization and order membership intend — and cannot create unauthorized withdrawal/extraction rights for an unprivileged attacker.

---

## Production targets (live)

| Component | Factory A (priority TVL) | Factory B |
|---|---|---|
| Version | `2.0.0` | `2.0.1` |
| Vault impl | `0x9f1882FfBb007DD275C931ac302CfA97A4cEaa1D` | `0x4E2fE5F58df64368636DB6d9A9e728063585c78D` |
| OrderManager | `0xAEc65F8F45b93e2De4Cde40CBEF9CAC8E3345b41` | `0xf2F2898D4550E24b70cA14398910B6F98E57Ad24` |
| Priority vaults | TMKR-RLUSD `0x7a84fcb8…`, TermMax-USDC-Vault-V2 `0xf488ccd…` | low TVL |

Live check (2026-08-12): both priority vaults report `ORDER_MANAGER_SINGLETON() == OrderManagerA` and `getVersion()=="2.0.0"`.

Repo HEAD (`TermMaxVaultV2` / `OrderManagerV2`) is B-family architectural reference. Gen A OM bytecode contains `afterSwap(address,uint256,uint256,int256,int256)` selector and `365 days` constant — same formula family as HEAD.

---

## Boundary mechanics

```
unprivileged / role caller
  → TermMaxVaultV2 external/internal entry
  → vault-side ownership / allowance / role / pause gate
  → _delegateCall(abi.encodeCall(IOrderManagerV2.* / IOrderManager.*, ...))
  → ORDER_MANAGER_SINGLETON.delegatecall (vault storage context)
  → onlyProxy + OM-side _checkOrder / accounting guards
  → storage mutation and/or asset movement
```

**Target selection:** immutable constructor param — **not** user-controlled per call.  
**Calldata construction:** vault encodes selector + args — attacker cannot inject arbitrary OM selectors through vault wrappers.

---

## Delegated surface map (HEAD)

| Vault entry | Gate | OM function | Unprivileged? | Asset move |
|---|---|---|---|---|
| `_deposit` | pause + capacity | `depositAssets` | **Yes** | optional pool deposit |
| `_withdraw` | allowance + burn after | `withdrawAssets` | **Yes** | pool/wallet → receiver |
| `withdrawFts` | allowance + burn after + order | `withdrawFts` | **Yes** | order FT → recipient |
| `dealBadDebt` | allowance + burn **before** + badDebt state | `dealBadDebt` | **Yes** | collateral → recipient |
| `afterSwap` | pause only (OM: order membership) | `afterSwap` | **Indirect** (via public order swap) | optional `_releaseLiquidity` into order |
| `createOrder` / config / redeem / fee / removeLiq | curator | matching OM | No | various |
| fee accrual setters | curator / timelock | `accruedInterest` | No | none |

Storage mutated under OM (vault slots): `_totalFt`, `_accretingPrincipal`, `_annualizedInterest`, `_performanceFee`, `_maturityToInterest`, `_maturityMapping`, `_orderMaturityMapping`, `_badDebtMapping`, `_lastUpdateTime`, `_pool` interactions.

---

## Intended vs dangerous authority

| Path | Intended entitlement | Dangerous if |
|---|---|---|
| deposit | assets in → shares out | shares without assets |
| withdraw / withdrawFts | shares burned → assets/FT out | payout without share burn / wrong order |
| dealBadDebt | shares burned → collateral out vs `_badDebtMapping` | collateral without burn / without bad debt |
| afterSwap | vault-owned order trade updates interest/FT buckets | fake order caller; or deltas create non-pro-rata claim / insolvency |

---

## Related prior work

- Stage 2 H-01: near-maturity `afterSwap` annualized interest amplification  
- Stage 3 H-01 fork suite: **mechanism exists; NO IMPACT** on USDC A-path; global **INCONCLUSIVE** (TMKR incomplete)  
- Stage 4C: C-4B-02 ranked HIGH-SIGNAL after C-4B-01  

C-4B-02 is the **delegatecall boundary / entitlement-conservation** question. Near-maturity formula abuse without boundary failure is **H-01 / C-4B-03**, not automatic C-4B-02 survival.
