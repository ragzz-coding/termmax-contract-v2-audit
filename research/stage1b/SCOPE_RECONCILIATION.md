# Stage 1B — Scope Reconciliation

**Verdict: `SCOPE NOT YET PINNED`**

**Date:** 2026-08-11  
**Submodule HEAD inspected:** `e314f3f849577dfecd4614f148c4df81fdf8c72d` (`main`)  
**Stage 2 authorization:** **NOT AUTHORIZED**

This document reconciles Immunefi scope language with Ethereum mainnet deployments, documentation, broadcast artifacts, bytecode evidence, and audit/known-issue materials. No vulnerability analysis was performed.

---

## 0. Executive stop condition

Exact Ethereum mainnet V2 production/source correspondence could **not** be established at **HIGH** confidence for a single bounty pin because:

1. Immunefi pins a **GitHub repository URL**, not a commit/tag/release/address set.
2. Two distinct live Ethereum `TermMaxFactoryV2` deployments exist with different versions (`2.0.0` vs `2.0.1`).
3. Official docs still list Factory **A** (`2.0.0`); repo `eth-mainnet-core-v2.json` lists Factory **B** (`2.0.1`).
4. Factory B’s recorded source commit `82afc5cf…` is **missing** from public git history.
5. Local compile of current `main` HEAD does **not** bytecode-match either factory (even after CBOR metadata strip). Constructor immutables + source drift explain mismatch; correspondence is therefore **not** proven to HEAD.

Remaining evidence required is listed in §10.

---

## 1. Confirmed bounty target

### What Immunefi actually defines

| Item | Value | Confidence |
| --- | --- | --- |
| Program | TermMax / Term Structure Labs on Immunefi | HIGH |
| Smart-contract asset URL | `https://github.com/term-structure/termmax-contract-v2` | HIGH |
| Asset name/text | “TermMax V2 smart contract. This is the most up-to-date contract and the primary contract to review.” | HIGH |
| Asset added | 15 September 2025 | HIGH |
| Commit / tag / release pin | **None** | HIGH |
| Address pin | **None** | HIGH |
| Chain pin | **None** (program category shows ETH; no chain/address table for SC) | HIGH |
| Max bounty | $50,000 | HIGH |
| PoC | Required (all severities) | HIGH |
| Testing | Local forks only; no mainnet/public-testnet testing | HIGH |

**Confirmed (HIGH):** The in-scope *named* smart-contract asset is the official TermMax V2 GitHub repository, described as the primary/current contract to review.

**Not confirmed:** Which commit, which deployment generation (`2.0.0` vs `2.0.1`), or which on-chain addresses Immunefi considers the production bounty surface.

**Ambiguity created by missing tags/releases:** HIGH — there are **no git tags** and **no GitHub Releases** on the official repo. Absence of a release pin is an **explicit scope ambiguity**, not a license to assume `main` HEAD.

---

## 2. Confirmed production deployment(s)

### Candidate A — Factory V2 `0xC53aB74EeB5E818147eb6d06134d81D3AC810987`

| Field | Evidence | Class |
| --- | --- | --- |
| On-chain code | Present; runtime ~3049 bytes; `getVersion()=="2.0.0"` | ON-CHAIN |
| Name / verified | Blockscout: `TermMaxFactoryV2`, fully verified | ON-CHAIN |
| Creation tx | `0xf48f7ae35117748286b65c1de9bc33b3560531276ed8f099a585baec8c5d5567` | ON-CHAIN |
| Creation block / time | `23488634` / `2025-10-02 07:32:35 UTC` | ON-CHAIN |
| Deployer | `0x56E3665038C5F0b56Cc7D81aC66C86521274B251` | ON-CHAIN + DEPLOYMENT RECORD |
| Owner | `0xDA4aAF85Bb924B53DCc2DFFa9e1A9C2Ef97aCFDF` (AccessManager) | ON-CHAIN |
| Market impl (immutable) | `0x0a63f881db0C009272B980Fab80EAf666B6486bc` (`getVersion 2.0.0`) | ON-CHAIN |
| Constructor (verified src) | `(address admin, address TERMMAX_MARKET_IMPLEMENTATION_)` — **2 args**; **no** `WithWhitelistCheck` | ON-CHAIN (verified source) |
| Version inheritance | `VersionV2` → `"2.0.0"` | ON-CHAIN (verified source) |
| Official docs | Listed as **Factory V2** on docs.ts.finance Ethereum tab | OFFICIAL DOCUMENTATION |
| Broadcast | Created in `broadcast/DeployCoreV2_20251002.s.sol/1/*`; used as factory in many `DeployMarkets.s.sol/1/*` runs | DEPLOYMENT RECORD |
| Repo JSON (current) | **Not** the current `factoryV2` in `eth-mainnet-core-v2.json` (replaced 2026-04-16) | DEPLOYMENT RECORD history |
| Local HEAD bytecode match | **No** (size 3049 vs local 4514; hashes differ) | LOCAL COMPARE |

**Interpretation:** Live, verified, documented, historically used market-creation factory for the Oct-2025 V2 core generation. Still referenced by official docs. Older architecture vs current submodule source (`VersionV2_0_1` + whitelist constructor).

### Candidate B — Factory V2 `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59`

| Field | Evidence | Class |
| --- | --- | --- |
| On-chain code | Present; runtime ~4514 bytes; `getVersion()=="2.0.1"` | ON-CHAIN |
| Name / verified | Blockscout: `TermMaxFactoryV2`, fully verified | ON-CHAIN |
| Creation tx | `0x5a7556646776b40c9a2ed4e47faae90747301de3a178d855901e5b60f3e47fe6` | ON-CHAIN |
| Creation block / time | `24876010` / `2026-04-14 05:42:35 UTC` | ON-CHAIN |
| Deployer | same deployer `0x56E36650…B251` | ON-CHAIN |
| Market impl (immutable) | `0x37dD629c59ceE0e20d9d21ff582AD96E1A7A1625` (`getVersion 2.0.1`) | ON-CHAIN |
| GT implement mapping | `0x01D48188894E390D13e8C692BCEce0FAb335e0b5` | ON-CHAIN |
| Constructor (verified src) | `(accessManager, TERMMAX_MARKET_IMPLEMENTATION_, _whitelistManager)` — **3 args**; **has** `WithWhitelistCheck` | ON-CHAIN (verified source) |
| Version inheritance | `VersionV2_0_1` → `"2.0.1"` | ON-CHAIN (verified source) |
| Official docs | **Not** listed on current docs Factory V2 row | (docs still show A) |
| Broadcast | **No** Ethereum chain-1 broadcast file found creating this address | — |
| Repo JSON (current) | `deployments/eth-mainnet/eth-mainnet-core-v2.json` `factoryV2` | DEPLOYMENT RECORD |
| Recorded git commit | `0x82afc5cf998559008bd5fc339dff30cbdf7d2e1f` on branch `v2/deployment` | DEPLOYMENT RECORD |
| Commit resolvable? | **No** — absent locally/remotely (see §D) | — |
| Local HEAD bytecode match | **No** exact match; **same runtime length** as local compile (4514) but different keccak (immutables + likely source drift) | LOCAL COMPARE |

**Interpretation:** Live, verified, newer generation (`2.0.1` + whitelist), recorded as current in repo deployment JSON, **not** reflected in official docs Factory V2 address, **no** matching public broadcast, **no** recoverable source commit.

### Related paired factories (same split)

| Role | Candidate A (2.0.0 / docs) | Candidate B (2.0.1 / JSON) |
| --- | --- | --- |
| VaultFactoryV2 | `0x5b8B26a6734B5eABDBe6C5A19580Ab2D0424f027` (created 2025-10-02) | `0x5Ad6a60C71AE49e0e6DDb1a4CdC9a1B2a3D5F7d0` (created 2026-04-14) |
| TermMax4626Factory | docs `0xD594…51Fa` (`2.0.0`) | JSON `0x8ec0…1dD5` (`2.0.1`) |
| OracleAggregatorV2 | docs `0xEDB5…c612` (`2.0.0`) | JSON `0x1611…aBC2` (`2.0.0` version string; different address) |

Docs-listed vaults still hold assets (read-only):

- TMX-USDC `0x9844…35D1` — `totalAssets≈7.11e9` (USDC base units)
- TMX-WETH `0xDEB8…1f6e` — `totalAssets≈1.48e20` wei WETH

These vaults do **not** expose `getVersion()` successfully in probes; factory linkage not proven in this stage.

### Shared / overlapping addresses (appear in both docs + JSON)

| Contract | Address | Notes |
| --- | --- | --- |
| PriceFeedFactoryV2 | `0xFD9B…dE2B` | Same in docs + JSON; on-chain `getVersion 2.0.0` |
| WhitelistManager | `0xB84f…f317` | Same; proxy → impl; `getVersion 2.0.1` |
| MakerHelper | `0x5136…ce92` | Same; proxy; `getVersion 2.0.1` |
| TermMaxViewer | `0xf574…bF09` | Same; proxy |
| Router V1 | `0xC475…FB11` | Docs “TermMaxRouter”; JSON `routerV1` |
| Router V2 | JSON only `0x3245…79c7` | Proxy; impl `0xc98a…378c`; `getVersion 2.0.1` — **not** listed as Router V2 on docs Ethereum table |

---

## 3. Rejected / stale / non-authoritative candidates

| Candidate | Status | Why |
| --- | --- | --- |
| Assume `main` HEAD is bounty bytecode | **REJECTED as pin** | Immunefi does not pin HEAD; local HEAD bytecode ≠ either live factory |
| Factory `0x34baB42f…8906` (Sep 30 2025 DeployCoreV2_20250930) | **Historical / superseded** for core factory role | Replaced in JSON/broadcast by Candidate A on 2025-10-02 |
| Zero-address factory placeholders in earliest JSON | Stale scaffolding | Pre-deploy records |
| Choosing A or B by intuition alone | **Forbidden / not done** | Both are live; evidence conflicts across docs vs JSON |

**Important:** Candidate A is **not** “rejected as non-existent.” It is live and documented. Candidate B is **not** “rejected as fake.” It is live and recorded in repo JSON. What fails is selecting **one** as *the* Immunefi production pin with HIGH confidence.

---

## 4. Unresolved ambiguities

1. Does Immunefi in-scope surface mean (a) docs addresses, (b) latest repo deployment JSON, (c) all live V2 deployments, or (d) repository source only?
2. Are **both** Factory A and Factory B in scope because both hold live V2 code?
3. Exact source commit for Factory B / JSON generation (`82afc5cf…` missing).
4. Why official docs still list Factory A after April 2026 JSON update to Factory B.
5. Whether markets/vaults created under A remain the economically relevant production set (docs vaults still funded).
6. Non-Ethereum networks: in scope or not?
7. V1 contracts in the same repo / still listed on docs: in scope or not?
8. Exact Immunefi public known-issues list content (resources page did not yield extractable known-issue entries in this run).

---

## 5. Evidence table (summary)

| Claim | Evidence | Class | Confidence |
| --- | --- | --- | --- |
| Immunefi SC asset is V2 GitHub repo | Immunefi scope page | OFFICIAL (Immunefi) | HIGH |
| No commit/tag pin | Immunefi scope + empty git tags/releases | OFFICIAL + GIT | HIGH |
| Factory A exists on ETH | `cast code` + Blockscout creation tx | ON-CHAIN | HIGH |
| Factory B exists on ETH | `cast code` + Blockscout creation tx | ON-CHAIN | HIGH |
| A is docs Factory V2 | docs.ts.finance contract-addresses | OFFICIAL DOCUMENTATION | HIGH |
| B is current repo JSON Factory V2 | `eth-mainnet-core-v2.json` | DEPLOYMENT RECORD | HIGH |
| A version 2.0.0 / B version 2.0.1 | `getVersion()` + verified source inheritance | ON-CHAIN | HIGH |
| B is newer deployment | Creation timestamps A=2025-10-02, B=2026-04-14 | ON-CHAIN | HIGH |
| B matches current source *shape* | 3-arg constructor + whitelist + VersionV2_0_1 vs HEAD source | ON-CHAIN + SOURCE | MEDIUM-HIGH (architecture), not bytecode pin |
| HEAD bytecode equals B | keccak compare failed | LOCAL COMPARE | HIGH that it does **not** match |
| `82afc5cf…` missing | local/remote/API 422 | GIT | HIGH |
| `v2/deployment` branch absent on GitHub | `ls-remote` / GitHub branches API | GIT | HIGH |
| Historical merge messages mention GitLab `gitlab.com:tkspring/termmax-contract-v2` | git log subjects | GIT HISTORY | MEDIUM (explains possible private/deploy branch origin; does not recover commit) |

Full matrix: `research/stage1b/evidence_matrix.md`.

---

## 6. V1 / V2 conclusion

**`V1 SCOPE UNRESOLVED`**

Evidence:

- Immunefi smart-contract asset name/text emphasizes **TermMax V2** as primary/current.
- The scoped URL is `termmax-contract-v2` (repo contains both `contracts/v1` and `contracts/v2`).
- Immunefi does **not** list a separate V1 smart-contract asset.
- Docs still publish V1 core addresses (MarketFactory, OracleAggregator, TermMaxRouter, adapters, Vault Factory) alongside V2.
- Separate Immunefi web asset “TermMax App V1” is a **web/app** target, not a SC pin.

Therefore: V2 is clearly the **primary** SC review target; whether legacy V1 contracts in-repo or on-chain remain bounty-eligible is **not** explicitly settled by Immunefi text.

---

## 7. Network scope conclusion

**`NETWORK SCOPE UNRESOLVED` (beyond “ETH category”)**

- Immunefi SC asset does not enumerate chains or addresses.
- Repo has V2 deployment folders for many networks (see `deployment_inventory.json`).
- Docs publish addresses for Ethereum, Arbitrum, BNB, Bera, B Squared, X Layer (and not all repo networks).
- For several chains, docs Factory V2 ≠ repo `*-core-v2.json` Factory V2 (same docs-vs-JSON lag pattern as Ethereum).

Do **not** treat every `deployments/*` file as bounty-in-scope.

---

## 8. Source / deployment correspondence

| Deployment | Closest known public source | Correspondence |
| --- | --- | --- |
| Factory A (2.0.0) | Broadcast commit `18990bd` (`DeployCoreV2_20251002`); verified source uses `VersionV2`, 2-arg constructor | **MEDIUM** for Oct-2025 generation; **not** equal to current HEAD |
| Factory B (2.0.1) | Claimed `82afc5cf…` on `v2/deployment` — **unrecoverable** in public repo | Architecture aligns with HEAD (`VersionV2_0_1`+whitelist), but **bytecode ≠ HEAD**; source pin **fails** |
| Current submodule HEAD | `e314f3f…` | Compiles; **not** proven deployed as either factory |

Bytecode comparison method:

- Fetched runtime via `cast code`
- Compared full keccak and CBOR-metadata-stripped keccak against `forge build` artifacts under `out/` from HEAD
- Result: no exact match for Factories A/B or Market impls A/B
- Note: factories embed constructor immutables; exact equality to a generic local artifact is not expected unless rebuilt with identical constructor args **and** identical source. Even then, B ≠ HEAD hashes.

---

## 9. Audit / known-issue exclusions

### Official Term Structure audit bundle

Docs: https://docs.ts.finance/security-and-risks/audit-reports.md → https://github.com/term-structure/audits/tree/main/TermMax

| Report file | Source |
| --- | --- |
| `TermMax-ABDK-audit-report-Phase1-v2.pdf` | official audits repo |
| `TermMax-ABDK-audit-report-Phase2.pdf` | official audits repo |
| `TermMax-ABDK-audit-report-Phase3-v2.pdf` | official audits repo |
| `TermMax-ABDK-audit-report-TMX-v-1-0.pdf` | official audits repo |
| `TermMax-Cantina-competition-20250320.pdf` | official audits repo |

### Additional public ABDK copies

https://github.com/abdk-consulting/audits/tree/main/term_structure includes Phase1–3, TermMaxV2, TMX, etc.

### Cantina

- Competition Nov–Dec 2024: https://cantina.xyz/competitions/205f8ca3-27fc-4da2-a2e6-0d43e1c60a41
- Portfolio competition Feb 2025: https://cantina.xyz/portfolio/6f373ea8-adf6-45d2-8d72-a76fe5b7f21e (8H/11M/8L/1I marked fixed on portfolio page)

### Immunefi Known Issue Assurance

- Program states known issues are disclosed publicly or via private self-reported submission; unfixed audit findings are ineligible.
- This run could **not** extract a concrete public known-issues list from Immunefi resources UI content.
- Repo audit branches exist: `audit/abdk_v1.1.0`, `audit/abdk_09_22_2025_format` (not ancestors of current `main`).

**Do not treat audit findings as fresh hypotheses.** They are exclusion/context only until mapped to the pinned deployment/source.

---

## 10. Confidence assessment & remaining evidence required

| Question | Confidence now |
| --- | --- |
| Immunefi asset is V2 repo URL | HIGH |
| Exact commit in scope | **LOW / UNPINNED** |
| Single current ETH Factory V2 address | **LOW / CONFLICTING** (A docs+broadcast vs B JSON+newer on-chain) |
| HEAD == production | **LOW** (bytecode mismatch) |
| Stage 2 ready | **NO** |

### Evidence still required to pin scope

1. Explicit Immunefi / Term Structure statement of in-scope addresses **or** commit/tag.
2. Recovery of `82afc5cf…` (or authoritative source tree used for Factory B).
3. Docs update explanation: why Factory A remains published if B superseded it (or confirmation both are live production).
4. Inventory of markets/vaults per factory (which factory minted current TVL).
5. Public known-issues list snapshot from Immunefi.

Until then: **`SCOPE NOT YET PINNED`** — Stage 2 vulnerability analysis is **not authorized**.
EOF