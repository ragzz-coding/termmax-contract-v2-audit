# Stage 2 — Verdict

**Stop point:** Stage 2 complete. Stage 3 **not** started.

---

## 1. Strongest surviving hypotheses

1. **H-01 (MEDIUM)** — Near-maturity vault `afterSwap` interest inflation on **OrderManagerA / VaultImplA**, threatening TMKR-RLUSD and TermMax-USDC-Vault-V2 solvency or fair redemption.  
2. **H-05 (MEDIUM as a class)** — Router V2 adapter `delegatecall` surface; needs a **named** adapter gap before PoC.  
3. **H-02 (LOW–MEDIUM)** — Virtual `totalAssets` vs liquid assets → temporary freeze; eligibility may be “design”.  
4. **H-04 (LOW–MEDIUM)** — Liquidation decimal/half-threshold drift between gens / pre-fix bytecode.

No **HIGH** confidence Immunefi-ready exploit claim at end of Stage 2.

---

## 2. Hypotheses killed (and why)

| ID | Why killed |
| --- | --- |
| K-01 | A missing protocol WL ≠ unprivileged vault drain |
| K-02 | Permissionless createOrder doesn’t steal market escrow |
| K-03 | Bare oracle wrong-price claims out of scope |
| K-04 | Cannot treat HEAD as live B |
| K-05 | Auto-whitelist needs privileged role compromise |
| K-06 | Fee FT mint is design |
| K-07 | Donations aren’t theft alone |
| K-08 | UUPS admin upgrade trusted |

---

## 3. A/B differences that matter

- **A** holds **vault TVL** and uses **OrderManagerA** without live `whitelistManager` on priority vaults → prioritize vault accounting.  
- **B** holds **market GT collateral** (USPC/RLUSD) and adds **whitelist/roles/router gates** → prioritize GT/redeem/liquidation and router/adapters; do not assume whitelist fixes accounting.  
- **Different OrderManager singletons** (`0xAEc65F8F…` vs `0xf2F2898D…`) ⇒ fixes on HEAD may not apply to both.  
- Whitelist is an **authorization** change, not a proof of safety for interest/liquidation math.

---

## 4. Unresolved B-source limitations

- Commit `82afc5cf…` still **missing**.  
- Live MarketImplB / VaultImplB / Factory B **≠** submodule HEAD bytecode.  
- Analysis of B used: live addresses + version strings + explorer factory shape + HEAD as **reference only**.  
- Any Stage 3 PoC against B must bind to **live implementation bytecode** (or explorer-verified source), not HEAD alone.

---

## 5. Stage 3 PoC authorization?

**Not auto-authorized.**

Stage 3 **may be requested** for:

| Candidate | Justification |
| --- | --- |
| **H-01** | Strongest concrete mechanism + production vault TVL; fork PoC can confirm/kill quickly |
| **H-05** | Only after picking a specific adapter and suspected missing validation |

Do **not** open Stage 3 for H-02/H-03/H-04/H-06 until confidence rises.

---

## 6. Contracts / markets / vaults for deeper investigation

**Must deepen next (if Stage 3 approved for H-01):**

- OrderManagerA `0xAEc65F8F45b93e2De4Cde40CBEF9CAC8E3345b41` (extract verified source / decompile compare)  
- VaultImplA `0x9f1882FfBb007DD275C931ac302CfA97A4cEaa1D`  
- TMKR-RLUSD `0x7a84fcb839beb377861001c6339a986b9e6d6d68`  
- TermMax-USDC-Vault-V2 `0xf488ccdf04079cc03183cdb6a147d12cf97f9317`  
- Active vault-owned orders on those vaults (enumerate on fork)

**Parallel deepen for market-side (analytical / optional PoC later):**

- MarketImplB `0x37dD629c…1625` + markets `0x4a640c87…`, `0x163c7607…`  
- GT clones on those markets  
- RouterV2 impl `0xc98a609d…378c` + each whitelisted adapter

**Secondary:**

- MarketImplA large markets `0xaf756012…`, `0x776b9a62…`  
- Legacy TMX-WETH vault only if time permits  

---

## 7. Formal scope reminder

Immunefi still has **no** commit/factory pin. This Stage 2 is a **constrained dual-generation** research pass over Stage 1C’s economic target set — not a claim of official Immunefi scope equality with HEAD or with only Factory B.

---

## Deliverables index

```text
research/stage2/
  00_PREAMBLE.md
  ARCHITECTURE.md
  VALUE_FLOW.md
  AUTHORITY_MODEL.md
  ACCOUNTING_INVARIANTS.md
  A_VS_B_DIFFERENTIAL.md
  ATTACK_SURFACE.md
  HYPOTHESES.md
  STAGE2_VERDICT.md
  _live_immutables.json
```
