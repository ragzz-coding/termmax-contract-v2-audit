# Stage 1B — Evidence Matrix

Legend for **Class**: `IMMUNEFI` | `OFFICIAL_DOCS` | `DEPLOYMENT_RECORD` | `BROADCAST` | `ON_CHAIN` | `GIT` | `LOCAL_BUILD` | `SOURCE_CLAIM`

Legend for **Supports**: which conclusion the row supports.

---

## A. Bounty scope language

| ID | Claim | Evidence (path/URL + detail) | Class | Supports | Confidence |
| --- | --- | --- | --- | --- | --- |
| A1 | SC asset is GitHub V2 repo | https://immunefi.com/bug-bounty/termstructurelabs/scope/ — target URL `term-structure/termmax-contract-v2` | IMMUNEFI | Repo-scoped asset | HIGH |
| A2 | Asset described as V2 primary/current | Same page: “most up-to-date… primary contract to review” | IMMUNEFI | V2 primary | HIGH |
| A3 | No commit/tag/address in asset row | Scope table lists only repo URL + web assets | IMMUNEFI | Scope ambiguity | HIGH |
| A4 | No git tags/releases | `git tag` empty; GitHub releases page empty; branches API has no release tags | GIT | Scope ambiguity | HIGH |
| A5 | PoC + local-fork only | Immunefi information/prohibited activities | IMMUNEFI | Testing constraints | HIGH |
| A6 | Known Issue Assurance exists | Immunefi information page | IMMUNEFI | Audit exclusions policy | HIGH |
| A7 | Public known-issues body not extracted | Resources page fetched; no concrete known-issue entries recovered in this run | IMMUNEFI | Known-issues gap | MEDIUM |

---

## B. Factory Candidate A `0xC53aB74E…0987`

| ID | Claim | Evidence | Class | Supports | Confidence |
| --- | --- | --- | --- | --- | --- |
| B1 | Listed as docs Factory V2 | https://docs.ts.finance/technical-details/contract-addresses.md Ethereum tab | OFFICIAL_DOCS | A = documented production | HIGH |
| B2 | Created by DeployCoreV2_20251002 | `termmax-contract-v2/broadcast/DeployCoreV2_20251002.s.sol/1/run-latest.json` `contractAddress` | BROADCAST | A provenance | HIGH |
| B3 | Used in market deploy broadcasts | Multiple `broadcast/DeployMarkets.s.sol/1/run-*.json` reference this factory | BROADCAST | A historically operational | HIGH |
| B4 | Runtime code present | `cast code` via ethereum.publicnode.com; keccak `0x47700943…` | ON_CHAIN | Live | HIGH |
| B5 | `getVersion()==2.0.0` | `cast call` | ON_CHAIN | A = 2.0.0 generation | HIGH |
| B6 | Creation tx/block/time | Blockscout + `cast receipt` `0xf48f7ae3…`; block `23488634`; `2025-10-02 07:32:35 UTC` | ON_CHAIN | Deployment timing | HIGH |
| B7 | Deployer | `0x56E36650…B251` | ON_CHAIN / DEPLOYMENT_RECORD | Matches records | HIGH |
| B8 | Verified as TermMaxFactoryV2 | Blockscout smart-contract API; compiler `0.8.29`, opt 200, cancun | ON_CHAIN | Identity | HIGH |
| B9 | Constructor 2-arg; no whitelist | Verified source constructor `(admin, TERMMAX_MARKET_IMPLEMENTATION_)`; no `WithWhitelistCheck` | ON_CHAIN | Older architecture vs HEAD | HIGH |
| B10 | Market impl immutable | `TERMMAX_MARKET_IMPLEMENTATION()==0x0a63f881…`; matches broadcast market impl | ON_CHAIN / BROADCAST | Ties to Oct-2025 core | HIGH |
| B11 | Formerly in eth-mainnet-core-v2.json | Git history before commit `8e87972` | DEPLOYMENT_RECORD / GIT | Superseded in JSON by B | HIGH |
| B12 | Not equal to HEAD bytecode | Local `out/TermMaxFactoryV2.json` len 4514 vs on-chain 3049; keccak mismatch | LOCAL_BUILD | Not HEAD | HIGH |

---

## C. Factory Candidate B `0xc1E9640F…8B59`

| ID | Claim | Evidence | Class | Supports | Confidence |
| --- | --- | --- | --- | --- | --- |
| C1 | Current JSON factoryV2 | `deployments/eth-mainnet/eth-mainnet-core-v2.json` | DEPLOYMENT_RECORD | B = repo’s current recorded core | HIGH |
| C2 | Introduced in JSON on 2026-04-16 | git commit `8e87972` (“deployments for factories”) replaced A→B | GIT | JSON currency | HIGH |
| C3 | Claims gitCommitHash `82afc5cf…` / branch `v2/deployment` | same JSON metadata | DEPLOYMENT_RECORD | Source pin claimed | HIGH |
| C4 | Commit not recoverable | local `cat-file` fail; `rev-list --all` miss; GitHub API HTTP 422; not on `ls-remote` | GIT | Source pin broken | HIGH |
| C5 | `v2/deployment` branch absent on GitHub | branches API / `ls-remote` | GIT | Deploy branch unpublished | HIGH |
| C6 | Runtime code present | `cast code`; len 4514; keccak `0x9cd7e18f…` | ON_CHAIN | Live | HIGH |
| C7 | `getVersion()==2.0.1` | `cast call` | ON_CHAIN | Newer version string | HIGH |
| C8 | Creation tx/block/time | `0x5a755664…`; block `24876010`; `2026-04-14 05:42:35 UTC` | ON_CHAIN | Newer than A | HIGH |
| C9 | Same deployer as A | `0x56E36650…B251` | ON_CHAIN | Same deploy authority | HIGH |
| C10 | Verified TermMaxFactoryV2 0.8.29 | Blockscout API | ON_CHAIN | Identity | HIGH |
| C11 | Constructor 3-arg + whitelist | Verified source matches HEAD shape (`accessManager`, market impl, whitelistManager) + `VersionV2_0_1` + `WithWhitelistCheck` | ON_CHAIN / SOURCE | Aligns with current source architecture | HIGH |
| C12 | Market impl distinct from A | `0x37dD629c…1625` version `2.0.1` | ON_CHAIN | Separate generation | HIGH |
| C13 | No chain-1 broadcast creating B | ripgrep over `broadcast/**/1/**` finds A extensively, not B as created factory | BROADCAST | Broadcast gap | HIGH |
| C14 | Not in current docs Factory V2 row | docs still show A | OFFICIAL_DOCS | Docs lag / conflict | HIGH |
| C15 | Not exact HEAD bytecode | same length 4514; full/stripped keccak ≠ local artifact | LOCAL_BUILD | Cannot pin HEAD | HIGH |

---

## D. Missing commit `82afc5cf998559008bd5fc339dff30cbdf7d2e1f`

| ID | Claim | Evidence | Class | Supports | Confidence |
| --- | --- | --- | --- | --- | --- |
| D1 | Appears only in deployment JSON files | rg hits in eth/arb/bnb/base/bera/b2/xlayer/pharos `*-core-v2.json` | DEPLOYMENT_RECORD | Artifact-embedded | HIGH |
| D2 | Not in local object DB | `git cat-file` / `rev-list --all` / `fsck --unreachable` / reflog | GIT | Not local | HIGH |
| D3 | Not on GitHub refs | `ls-remote`; commits API 422 | GIT | Not public remote | HIGH |
| D4 | Prior JSON hashes also missing | e.g. `5347d4b3…`, `1ffe4f73…` also 422/absent; only some broadcast commits like `18990bd` exist | GIT | Pattern of private/deploy commits | MEDIUM |
| D5 | History mentions GitLab remote | merge messages `gitlab.com:tkspring/termmax-contract-v2` | GIT | Possible non-GitHub origin | MEDIUM |
| D6 | Cannot prove force-push vs never-published vs other repo | negative evidence only | — | **Cannot be established** which of (deleted/force-pushed/private/other) | HIGH that it’s unprovable from public data |

**Conclusion for D:** Commit does **not** exist in the public clone or GitHub refs. Best supported statement: **cannot be established** beyond “recorded in deployment JSON; not present in public GitHub history.” Possible private/deploy (GitLab) provenance is suggested by merge messages but not proven for this SHA.

---

## E. Multi-network / docs mismatch (selected)

| Network | Docs Factory V2 | JSON factoryV2 | Match? |
| --- | --- | --- | --- |
| eth-mainnet | `0xC53a…0987` | `0xc1E9…8B59` | NO |
| arb-mainnet | `0x18b8…e301` | `0xcaF2…4F38` | NO |
| bnb-mainnet | `0xdffE…73b5` | `0x4a34…B064` | NO |
| bera-mainnet | `0x4BC4…0F7f` | `0x2A15…47C2` | NO |
| b2-mainnet | `0x3393…b421` | `0x5BA2…3e7` | NO |
| xlayer-mainnet | `0xFaD1…4B9c` | `0x3d2C…B93` | NO |

Source: docs contract-addresses + `deployments/*/…-core-v2.json`.

---

## F. V1 vs V2

| ID | Claim | Evidence | Supports | Confidence |
| --- | --- | --- | --- | --- |
| F1 | Primary SC asset is V2 | Immunefi asset name/text | V2 primary | HIGH |
| F2 | Repo contains V1+V2 | `contracts/v1`, `contracts/v2` | Possible V1 code presence in scoped repo | HIGH |
| F3 | Docs still list V1 core | Ethereum MarketFactory/Router/adapters rows | V1 still published | HIGH |
| F4 | No separate V1 SC asset on Immunefi | Scope table | No explicit V1 SC pin | HIGH |
| F5 | App V1 is web asset | Immunefi scope web target | Not SC | HIGH |

**Conclusion:** `V1 SCOPE UNRESOLVED`.

---

## G. Audits

| ID | Artifact | URL / path | Notes |
| --- | --- | --- | --- |
| G1 | Official audit folder | https://github.com/term-structure/audits/tree/main/TermMax | Linked from docs audit-reports |
| G2 | ABDK Phase1/2/3 + TMX + Cantina PDF | files in G1 | Indexed; findings not re-analyzed |
| G3 | ABDK public mirror | https://github.com/abdk-consulting/audits/tree/main/term_structure | Includes `ABDK_TermStructure_TermMaxV2_v_1_0.pdf` |
| G4 | Cantina portfolio Feb 2025 | https://cantina.xyz/portfolio/6f373ea8-adf6-45d2-8d72-a76fe5b7f21e | All listed findings marked fixed |
| G5 | Repo audit branches | `audit/abdk_v1.1.0`, `audit/abdk_09_22_2025_format` | Not ancestors of current main |

---

## H. Bytecode comparison method

1. RPC: `https://ethereum.publicnode.com` (read-only).
2. On-chain runtime: `cast code <addr>`.
3. Local artifacts: `termmax-contract-v2/out/<Contract>.sol/<Contract>.json` `deployedBytecode` from contracts-only build of submodule HEAD.
4. Compared:
   - full runtime keccak
   - CBOR-metadata-stripped runtime keccak (cut at last `a264697066735822` / `a265627a7a72305820` marker when present)
5. Result: **no exact matches** for Factories A/B or Market impls A/B vs HEAD artifacts.
6. Limits: immutables/constructor args alter runtime; compiler version on-chain verified as `0.8.29` while this environment’s HEAD build used Solc `0.8.35`.

---

## Bottom line

Evidence **confirms two live Ethereum V2 factory generations** and a **docs vs JSON conflict**. Evidence does **not** support pinning a single production bounty target or equating `main` HEAD to either deployment.  

**`SCOPE NOT YET PINNED`**
EOF