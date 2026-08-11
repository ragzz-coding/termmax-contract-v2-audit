# Stage 1 — Bounty Scope (TermMax / Immunefi)

**Status:** Setup / scope discovery only. No vulnerability analysis performed.  
**Captured:** 2026-08-11 (agent run). Re-verify before Stage 2 if the program updates.

Legend:

- **VERIFIED** — observed directly from an authoritative page, git object, or local file in this workspace.
- **UNVERIFIED** — inferred, incomplete, conflicting, or not independently confirmed on-chain.

---

## 1. Immunefi program

| Field | Value | Evidence class |
| --- | --- | --- |
| Program name | TermMax (Term Structure Labs) | VERIFIED — Immunefi |
| Program URL | https://immunefi.com/bug-bounty/termstructurelabs/information/ | VERIFIED |
| Scope URL | https://immunefi.com/bug-bounty/termstructurelabs/scope/ | VERIFIED |
| Maximum bounty | $50,000 | VERIFIED |
| Live since | 12 June 2024 | VERIFIED |
| Last updated | 03 August 2026 | VERIFIED |
| Triaged by Immunefi | Yes | VERIFIED |
| PoC required | Yes (all severities) | VERIFIED |
| Rewards | USDC on Ethereum | VERIFIED |
| KYC | Not required | VERIFIED |
| Primacy | Primacy of Rules | VERIFIED |
| Paid reports (shown) | 19 | VERIFIED (dashboard counter; may change) |

### Smart-contract impacts (in scope)

**Critical (VERIFIED):**

- Direct theft of any user funds, whether at-rest or in-motion, other than unclaimed yield
- Permanent freezing of funds
- Protocol insolvency

**High (VERIFIED):**

- Theft of unclaimed yield
- Permanent freezing of unclaimed yield
- Temporary freezing of funds

(Web/app Critical impacts also listed on Immunefi; primary research target here is smart contracts.)

### Critical reward calculation (VERIFIED)

- 10% of funds directly affected, capped at $50,000
- Minimum critical reward $10,000

### High reward notes (VERIFIED)

- Theft/permanent freezing of unclaimed yield: $5,000–$25,000 depending on funds at risk (cap $25,000)
- Temporary freezing: doubles from full frozen value every additional 24h until high cap

### Testing prohibition (VERIFIED — Immunefi Prohibited Activities)

- No testing on mainnet or public testnet deployed code
- All testing on local forks only
- Additional default Immunefi prohibitions apply (phishing, DoS against project assets, etc.)

---

## 2. Official TermMax repository

| Field | Value | Evidence class |
| --- | --- | --- |
| Official repo | https://github.com/term-structure/termmax-contract-v2.git | VERIFIED — Immunefi asset + GitHub |
| Outer submodule remote | same URL | VERIFIED — `git remote get-url` |
| Immunefi asset text | “TermMax V2 smart contract. This is the most up-to-date contract and the primary contract to review.” | VERIFIED |
| Asset added on | 15 September 2025 | VERIFIED |
| Immunefi pins a commit/tag? | **No** — asset is the GitHub repository URL, not a SHA/tag | VERIFIED |

**Critical implication (VERIFIED):** GitHub `HEAD` is **not** automatically proven to be the in-scope deployment bytecode. Scope resolution requires matching deployment records / docs / on-chain code to a commit.

---

## 3. Exact source HEAD (current submodule checkout)

| Field | Value | Evidence class |
| --- | --- | --- |
| Branch | `main` | VERIFIED |
| HEAD | `e314f3f849577dfecd4614f148c4df81fdf8c72d` | VERIFIED |
| Tip subject | Merge pull request #35 from term-structure/dev | VERIFIED |
| Git tags | **None** in the cloned repository | VERIFIED — `git tag` empty |
| GitHub Releases | None published | VERIFIED — releases page empty |
| Code version strings | `VersionV2` → `"2.0.0"`; `VersionV2_0_1` → `"2.0.1"` | VERIFIED — source files |

---

## 4. Latest release / tag

| Field | Value | Evidence class |
| --- | --- | --- |
| Latest git tag | **None found** | VERIFIED |
| Candidate “release” | No finalized tagged release in this repo | VERIFIED |
| Candidate in-scope code | Immunefi points at the live `termmax-contract-v2` repo; exact eligible commit for mainnet bytecode is **unresolved** | UNVERIFIED / open question |

Audit-related remote branches observed (not tags):

- `origin/audit/abdk_v1.1.0` @ `bbc76aecae3464640b63eb939ac2c46b6e6c97ca` — **not** an ancestor of current `main`
- `origin/audit/abdk_09_22_2025_format` @ `8179b314324900b5b00f47d26c1808b958cd8386`

---

## 5. Candidate mainnet deployments (Ethereum)

### 5.1 Official documentation (OFFICIAL DOCUMENTATION)

Source: https://docs.ts.finance/technical-details/contract-addresses (Ethereum tab)

| Contract | Address | Class |
| --- | --- | --- |
| AccessManager | `0xDA4aAF85Bb924B53DCc2DFFa9e1A9C2Ef97aCFDF` | OFFICIAL DOCUMENTATION |
| MarketFactory (V1) | `0x37Ba9934aAbA7a49cC29d0952C6a91d7c7043dbc` | OFFICIAL DOCUMENTATION |
| Factory V2 | `0xC53aB74EeB5E818147eb6d06134d81D3AC810987` | OFFICIAL DOCUMENTATION |
| Vault Factory V2 | `0x5b8B26a6734B5eABDBe6C5A19580Ab2D0424f027` | OFFICIAL DOCUMENTATION |
| Price Feed Factory V2 | `0xFD9B5ee419C56f5ED3E86ba70953342906a7dE2B` | OFFICIAL DOCUMENTATION |
| TermMax 4626 Factory | `0xD594eb03a43b4974Aa7B32b5740cdeCe961151Fa` | OFFICIAL DOCUMENTATION |
| Whitelist Manager | `0xB84f2a39b271D92586c61232a73ee1F7adFBf317` | OFFICIAL DOCUMENTATION |
| TermMax Viewer | `0xf574c1d7C18E250c341bdFb478cafefcaCbAbF09` | OFFICIAL DOCUMENTATION |
| Maker Helper | `0x513690136500dEc06553385f7a00b010455dce92` | OFFICIAL DOCUMENTATION |
| Oracle Aggregator V2 | `0xEDB5DFB6393551fAF499CF55494b1F6e44C2c612` | OFFICIAL DOCUMENTATION |
| TermMaxRouter (listed as TermMaxRouter) | `0xC47591F5c023e44931c78D5A993834875b79FB11` | OFFICIAL DOCUMENTATION (appears to be V1 router address; see conflicts) |

### 5.2 Foundry broadcast DeployCoreV2_20251002 (DEPLOYMENT RECORD)

Source: `termmax-contract-v2/broadcast/DeployCoreV2_20251002.s.sol/1/run-latest.json`

| Field | Value | Class |
| --- | --- | --- |
| Chain ID | 1 | DEPLOYMENT RECORD |
| Timestamp | `1759390559` (~2025-10-02 UTC) | DEPLOYMENT RECORD |
| Commit short | `18990bd` → `18990bdd4774761eacdf52271da851a2abeff18c` (exists in git history) | DEPLOYMENT RECORD |
| TermMaxFactoryV2 | `0xc53ab74eeb5e818147eb6d06134d81d3ac810987` | DEPLOYMENT RECORD — **matches docs Factory V2** |
| TermMaxVaultFactoryV2 | `0x5b8b26a6734b5eabdbe6c5a19580ab2d0424f027` | DEPLOYMENT RECORD — **matches docs** |
| TermMaxMarketV2 impl | `0x0a63f881db0c009272b980fab80eaf666b6486bc` | DEPLOYMENT RECORD |
| TermMaxOrderV2 impl | `0xeb14a3897ab4487d6f1d90e610ed85bde40a17c4` | DEPLOYMENT RECORD |
| TermMaxVaultV2 impl | `0x9f1882ffbb007dd275c931ac302cfa97a4ceaa1d` | DEPLOYMENT RECORD |

### 5.3 Repo deployment JSON `eth-mainnet-core-v2.json` (DEPLOYMENT RECORD — CONFLICTS WITH DOCS)

Source: `termmax-contract-v2/deployments/eth-mainnet/eth-mainnet-core-v2.json`

| Field | Value | Class |
| --- | --- | --- |
| factoryV2 | `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59` | DEPLOYMENT RECORD — **differs from docs / Oct-2025 broadcast** |
| vaultFactoryV2 | `0x5Ad6a60C71AE49e0e6DDb1a4CdC9a1B2a3D5F7d0` | DEPLOYMENT RECORD — **differs from docs** |
| priceFeedFactoryV2 | `0xFD9B5ee419C56f5ED3E86ba70953342906a7dE2B` | DEPLOYMENT RECORD — matches docs |
| routerV2 | `0x324596C1682a5675008f6e58F9C4E0A894b079c7` | DEPLOYMENT RECORD |
| oracleAggregatorV2 | `0x16110F65047a46D39FFEB3dadd61ed33ec9FaBC2` | DEPLOYMENT RECORD — **differs from docs `0xEDB5...`** |
| whitelistManager | `0xB84f2a39b271D92586c61232a73ee1F7adFBf317` | DEPLOYMENT RECORD — matches docs |
| makerHelper | `0x513690136500dEc06553385f7a00b010455dce92` | DEPLOYMENT RECORD — matches docs |
| termMaxViewer | `0xf574c1d7C18E250c341bdFb478cafefcaCbAbF09` | DEPLOYMENT RECORD — matches docs |
| gitBranch | `v2/deployment` | DEPLOYMENT RECORD |
| gitCommitHash | `0x82afc5cf998559008bd5fc339dff30cbdf7d2e1f` | DEPLOYMENT RECORD — **commit NOT present in this clone’s history** |
| deployedAt | `1776233891` (~2026-04-15 UTC) | DEPLOYMENT RECORD |

### 5.4 Earlier broadcast DeployCoreV2_20250930 (DEPLOYMENT RECORD — likely superseded)

- Factory at `0x34bab42f022d0ad6d9da468c3672501a131a8906` (chain 1) — different from docs; treat as prior/superseded unless proven still live.

### Candidate in-scope release (working hypothesis)

| Hypothesis | Status |
| --- | --- |
| Docs + `DeployCoreV2_20251002` Factory V2 `0xC53aB74E...0987` is a primary Ethereum V2 factory candidate | **Candidate — VERIFIED as docs + broadcast agreement; ON-CHAIN live status NOT verified in this stage** |
| `eth-mainnet-core-v2.json` describes a later / alternate deployment set | **Candidate conflict — UNVERIFIED which set Immunefi currently considers in-scope** |
| Current git `HEAD` equals deployed bytecode | **UNVERIFIED — do not assume** |

---

## 6. Multi-chain deployments

**VERIFIED:** `deployments/` contains V2 core JSON for many networks, including:

`eth-mainnet`, `arb-mainnet`, `bnb-mainnet`, `base-mainnet`, `bera-mainnet`, `b2-mainnet`, `xlayer-mainnet`, `pharos-mainnet`, `hyperevm-mainnet`, plus testnets.

Immunefi asset list (smart contract) names only the GitHub V2 repo — it does **not** enumerate chain IDs or addresses. Whether non-Ethereum deployments are in scope is an **unresolved scope question**.

---

## 7. Known issues

| Item | Status |
| --- | --- |
| Immunefi “Known Issue Assurance” | VERIFIED — program commits to disclose known issues publicly or via self-reported submissions |
| Public known-issues list retrieved | **Not retrieved** from Immunefi resources page in this run (page links “Audits & Known Issues” but content not fully extracted) |
| Automated LightChaser findings (Cantina comps) | External gists exist; Cantina competitions marked automated findings out of scope for those comps — relationship to Immunefi known issues is **UNVERIFIED** |

---

## 8. Previous audits

| Audit | Evidence | Notes |
| --- | --- | --- |
| Cantina competition (Nov–Dec 2024) | https://cantina.xyz/competitions/205f8ca3-27fc-4da2-a2e6-0d43e1c60a41 | Earlier TermMax codebase scope |
| Cantina competition / portfolio (Feb 2025) | https://cantina.xyz/portfolio/6f373ea8-adf6-45d2-8d72-a76fe5b7f21e | 8H/11M/8L/1I — all marked fixed on portfolio page |
| Another Cantina listing | https://cantina.xyz/competitions/5c4a63a2-e744-43bd-b38b-d0063c117765 | Scope appears V1-era layout |
| ABDK TermMax Phase I–III PDFs | https://github.com/abdk-consulting/audits (term_structure/) | VERIFIED listing exists |
| Repo audit branches | `audit/abdk_v1.1.0`, `audit/abdk_09_22_2025_format` | VERIFIED remote branches |
| Immunefi statement | Unfixed vulns in completed audit reports are not eligible | VERIFIED |

**Unresolved:** Exact mapping of each audit to V2 commit/deployment currently in Immunefi scope.

---

## 9. Explicit scope exclusions (VERIFIED — Immunefi)

Smart-contract specific defaults:

- Incorrect data supplied by third-party oracles *(does **not** exclude oracle manipulation / flash-loan attacks)*
- Impacts requiring basic economic and governance attacks (e.g. 51% attack)
- Lack of liquidity impacts
- Impacts from Sybil attacks
- Impacts involving centralization risks

All-categories defaults include (non-exhaustive):

- Already-exploited damage by the reporter
- Leaked keys/credentials
- Privileged-address attacks without additional privilege modification
- External stablecoin depeg where attacker did not cause depeg via a code bug
- Mentions of secrets in GitHub without proof of production use
- Best practice recommendations / feature requests
- Impacts on test/config files unless stated otherwise
- Phishing / social engineering

Program also prohibits mainnet/public-testnet testing.

---

## 10. Unresolved scope questions (block Stage 2 until answered)

1. **Which exact commit / bytecode is in-scope for Immunefi?** Repo URL only; no tag/release pin.
2. **Which Ethereum Factory V2 is live and in-scope?** Docs/`DeployCoreV2_20251002` (`0xC53aB74E...`) vs `eth-mainnet-core-v2.json` (`0xc1E9640F...`).
3. **Is Router V2 address in docs incomplete?** Docs emphasize V1-era router address; repo JSON lists `routerV2 = 0x3245...`.
4. **Are non-Ethereum deployments in scope?**
5. **Are V1 contracts still in scope?** Immunefi primary asset is V2; V1 code remains in the same repository.
6. **Are adapters / extensions / tokenomics (TMX, PreTMX) in scope?**
7. **Where is the authoritative public known-issues list?**
8. **Does later `v2/deployment` commit `82afc5cf...` exist outside this clone** (private branch / force-pushed history)?
9. **Which audit findings remain unfixed** relative to current HEAD / deployed code?

---

## Evidence sources used

1. https://immunefi.com/bug-bounty/termstructurelabs/scope/
2. https://immunefi.com/bug-bounty/termstructurelabs/information/
3. https://immunefi.com/bug-bounty/termstructurelabs/resources/
4. https://github.com/term-structure/termmax-contract-v2
5. https://docs.ts.finance/technical-details/contract-addresses
6. Local submodule git history / files under `termmax-contract-v2/`
7. Cantina / ABDK public listings (secondary)
EOF