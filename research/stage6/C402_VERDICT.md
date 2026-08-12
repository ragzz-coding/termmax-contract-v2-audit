# C-4B-02 VERDICT

## Final classification

# PROVEN NOT VULNERABLE

Relative to the C-4B-02 thesis:

> Vault → OrderManager `delegatecall` can be abused by an unprivileged caller to mutate accounting / asset authority beyond entitlement and extract, freeze, or insolvent vault TVL.

---

## One-paragraph rationale

The OrderManager singleton is an immutable, non-user-selectable code body that only runs under vault `delegatecall` (`onlyProxy`). Vault wrappers construct all OM calldata. Every hard asset path (`deposit`, `withdraw`, `withdrawFts`, `dealBadDebt`) pairs OM mutation with matching share mint/burn and ownership/allowance (or preexisting curator-created bad-debt state). The only unprivileged accounting mutator without share ownership — `afterSwap` — is gated to vault-registered orders (`_orderMaturityMapping[msg.sender]`), feeds order-computed deltas (not arbitrary OM args), cannot pay assets to an attacker EOA (`_releaseLiquidity` mints into the vault's own order), and prior Stage 3 fork evidence shows only pro-rata LP effects with **no** attacker-selective extraction. Live probes confirm `OnlyCallableThroughProxy` and `UnauthorizedOrder` on the abuse attempts. Therefore C-4B-02 does **not** yield Immunefi-eligible economic impact.

---

## Decision table

| Outcome | Definition | This pass |
|---|---|---|
| PROVEN VULNERABLE | Unauthorized state → entitlement → extraction/freeze/insolvency | — |
| **PROVEN NOT VULNERABLE** | Kill criteria met; economic gate fails | **YES** |
| INCONCLUSIVE | Missing evidence blocks go/no-go | — |

---

## What survived vs what died

| Item | Status |
|---|---|
| Delegatecall into vault storage | By design; not alone a bug |
| Immutable OM / onlyProxy / vault-built calldata | Protective — kills C-4B-01-style target control |
| Hard asset entitlement paths | Conserved |
| afterSwap order membership | Enforced (live + source) |
| afterSwap near-maturity annualizedInterest amplification | Real mechanism (H-01) but **not** unauthorized extraction under C-4B-02 / economic gate |
| Attacker-only vault claim from swaps | Disproven on USDC A-path (H-01 Control 3) |

---

## Explicit non-claims

- Does **not** claim OrderManager interest math is optimally safe in all maturity edge cases.
- Does **not** reopen C-4B-01 (already residual-audit dead for paid Critical).
- Does **not** authorize C-4B-03/04/05/06 deep dives.

---

## Hard stop (user rule)

| Candidate | Result | Next |
|---|---|---|
| C-4B-01 | Dead / no eligible residual impact | Done |
| **C-4B-02** | **PROVEN NOT VULNERABLE** | **Stop TermMax hunting** |
| C-4B-03+ | Not started | **Move to a new bounty** |

---

## Artifacts

- `research/stage6/C402_MODEL.md`
- `research/stage6/C402_KILL_ATTEMPT.md`
- `research/stage6/C402_RESULTS.md`
- `research/stage6/C402_VERDICT.md` (this file)
