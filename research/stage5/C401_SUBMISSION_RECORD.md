# C-4B-01 Immunefi Submission Record

> **Status:** READY TO SUBMIT — awaiting user submission via Immunefi dashboard.
> This file preserves the evidence chain and submission metadata. Fill in Immunefi fields after you click Submit.

---

## Program
- **Platform:** [Immunefi — TermMax (Term Structure Labs)](https://immunefi.com/bug-bounty/termstructurelabs/information/)
- **Submit URL:** https://immunefi.com/bug-bounty/termstructurelabs/information/
- **Responsible publication:** Category 3 — Approval Required (do not disclose publicly until approved)

---

## Submission metadata (fill after submit)

| Field | Value |
|---|---|
| Submission ID | _PENDING — fill after Immunefi confirmation_ |
| Submitted at (UTC) | _PENDING_ |
| Submitter | _your Immunefi account_ |
| Severity selected | Critical — Direct theft of user funds |
| Impact selected | Direct theft of user funds (router-held tokens) |
| Funds directly affected at submission | **$0 verified** (block ~25,738,288) |
| Payout expectation | 10% of funds at risk per program rules; $0 current balance; Critical minimum $10k if accepted |
| Asset / scope selection | Primacy of Impact placeholder per program rules |

---

## Evidence commit
- **Repository:** `ragzz-coding/termmax-contract-v2-audit`
- **Branch:** `cursor/termmax-v2-research-setup-c17d`
- **Evidence-lock commit:** `2a214a2` (stage5c c401: finalize submission package)
- **Prior validation commit:** `fca4797` (stage5 c401: validate router adapter delegatecall authority mismatch)

---

## PoC result (frozen)
- **Test:** `local/stage5/test/C401_RouterAdapter.t.sol`
- **Command:** `cd local/stage5 && forge test --match-test test_C401 -vv`
- **Last verified:** 2026-08-12 — **PASS**
- **Demonstrated delta:** Router USDC `500,000 → 0`; Attacker USDC `0 → 500,000`
- **Environment:** local mainnet fork only (block `25_730_000`); no live transactions

---

## Submitted report (canonical text)
Use `research/stage5/C401_REPORT_DRAFT.md` as the Immunefi report body. Canonical summary:

> An unprivileged caller can cause Router V2 to approve and call attacker-selected targets through the production-whitelisted OkxSwapAdapter delegatecall path, resulting in unauthorized transfer of router-held USDC.
>
> The local-fork PoC demonstrated transfer of 500,000 USDC from the Router-held balance to the attacker-controlled recipient.

---

## Attachments / references for Immunefi form
1. `research/stage5/C401_REPORT_DRAFT.md` — full report
2. `research/stage5/C401_EVIDENCE_LOCK.md` — evidence chain
3. `research/stage5/C401_VERDICT.md` — verdict: `PROVEN VULNERABLE`
4. `research/stage5/C401_REPRODUCTION.md` — reproduction steps
5. `research/stage5/C401_EVIDENCE_HARDENING.md` — production balance / payout analysis
6. `research/stage5/_c401_mainnet_balances.json` — on-chain balance snapshot
7. `local/stage5/test/C401_RouterAdapter.t.sol` — PoC source
6. GitHub PR (private research repo): https://github.com/ragzz-coding/termmax-contract-v2-audit/pull/1

---

## Consistency check (final — 2026-08-12)

| Item | Value | Consistent across artifacts |
|---|---|---|
| Router V2 | `0x324596C1682a5675008f6e58F9C4E0A894b079c7` | Yes |
| OkxSwapAdapter | `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63` | Yes |
| Vulnerable router fn | `TermMaxRouterV2._executeSwapUnits` | Yes |
| Delegatecall site | `units[i].adapter.delegatecall(dataToSwap)` | Yes |
| Attacker-controlled input | `SwapUnit.swapData` → `(router, okxApproveAddress, data)` | Yes |
| Demonstrated amount | `500,000 USDC` (fork only) | Yes |
| Attacker privilege | None required (public `swapTokens`) | Yes |
| Test environment | Local fork only | Yes |
| Submodule modified | No | Yes |

---

## Immunefi / Term Structure response log

| Date (UTC) | From | Summary |
|---|---|---|
| _PENDING_ | Immunefi triage | |
| _PENDING_ | Term Structure Labs | |

---

## Freeze rules (active)
- Do not modify PoC except documentation corrections.
- Do not start C-4B-02 or further hunting.
- Do not test against live deployments.
- Do not disclose publicly until program approval.
- Keep `termmax-contract-v2` submodule untouched.
