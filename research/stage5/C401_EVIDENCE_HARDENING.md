# C-4B-01 Evidence Hardening Pass (Pre-Submission)

**Purpose:** Final production-evidence pass before Immunefi submission. No PoC changes. No new exploitation.

**Queried at (UTC):** 2026-08-12T10:22:19Z  
**Mainnet block:** `25,738,288` (subsequent reads through `25,738,292`)  
**RPC:** `https://rpc.mevblocker.io` (read-only)

---

## 1) What assets can Router V2 legitimately hold?

Router V2 (`0x324596C1682a5675008f6e58F9C4E0A894b079c7`) is an orchestration contract, not a vault. Source analysis (`TermMaxRouterV2.sol`) shows it may temporarily or residually hold ERC20/ETH across these classes:

| Class | Mechanism | Typical nature |
|---|---|---|
| **Transient swap input** | `swapTokens` / `_executeSwapPaths` with `useBalanceOnchain=false` does `transferFrom(caller, router, inputAmount)` before swap units execute | User funds **in-motion** through router during the caller's transaction |
| **Transient intermediate hop** | Multi-unit `_executeSwapUnits` sends non-final hop output to `address(this)` (router) before next adapter | User/protocol swap proceeds **in-motion** within same tx |
| **On-chain router balance path** | `useBalanceOnchain=true` uses `IERC20(tokenIn).balanceOf(address(this))` as swap input | Any ERC20 already sitting on router (stranded/residual/accidental) |
| **Leverage / borrow flows** | `leverage`, `borrowTokenFromCollateral`, `borrowTokenFromCollateralAndXt` pull collateral/debt/XT through router | User collateral/debt tokens **in-motion** |
| **Flash repay / rollover** | Callback paths (`executeOperation`) hold repay/collateral/debt tokens during swap/repay choreography; Morpho path may `borrow(..., address(this))` to router | User position assets **in-motion** during callback |
| **Residual repay token** | `swapAndRepay` returns leftover `repayToken` to `msg.sender` after repay — only if surplus exists | Would-be user residual if function completes |
| **Stranded / accidental** | Direct ERC20 transfers to router address (not a protocol deposit function) | User funds **at-rest** on router (unintended custody) |
| **Protocol treasury** | Not held on router — treasury multisig documented separately | **Out of scope for router balance** |
| **Vault TVL** | Vault shares/assets live in `TermMaxVaultV2` contracts, not router | **Out of scope for router balance** |

**Conclusion:** Router-held assets are a **combination** of transient user swap/leverage funds (in-motion) and occasional at-rest stranded balances. Router is **not** designed as long-term custody, but code explicitly supports consuming router on-chain balances (`useBalanceOnchain`).

---

## 2) Production mainnet balances at submission time

### Snapshot (block ~25,738,288)

| Asset | Address | Router balance |
|---|---|---|
| ETH | native | `0` |
| USDC | `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48` | `0` |
| USDT | `0xdAC17F958D2ee523a2206206994597C13D831ec7` | `0` |
| WETH | `0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2` | `0` |
| DAI | `0x6B175474E89094C44Da98b954EedeAC495271d0F` | `0` |
| WBTC | `0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599` | `0` |
| RLUSD | `0x8292bb45bf1ee4d140127049757c2e0ff06317ed` | `0` |
| XAUt | `0x68749665ff8d2d112fa859aa293f07a622782f38` | `0` |
| USD0 | `0xdde3ec717f220fc6a4be73f91da5b718e55` | `0` |

Additional scan: all Stage-1C priority market debt/collateral/vault asset tokens → **all zero** on router.

**USD total directly on router at submission:** **$0** (conservative, verified tokens only).

Raw machine output: `research/stage5/_c401_mainnet_balances.json`

**Important:** Zero current balance does **not** disprove the vulnerability. It bounds **payout-relevant funds at risk at submission time**.

---

## 3) Can the vulnerable path reach those balances without a victim transaction?

### At-rest router balances — **YES, no concurrent victim tx required**

Attacker calls public `swapTokens` with:
- `useBalanceOnchain = true`
- `tokenIn` = token to steal
- whitelisted `OkxSwapAdapter`
- malicious `swapData`

Router uses **existing** `balanceOf(router)` as input. No `transferFrom` from a victim in the same transaction is required.

Precondition: router already holds transferable `tokenIn` (from prior activity, accidental transfer, or uncleaned residual).

### In-motion funds during another user's transaction — **NO unprivileged same-tx theft demonstrated**

- Router entry functions use `nonReentrant`.
- Malicious external call executes inside the already-locked `swapTokens` path; reentering router entrypoints should revert.
- Stealing another user's in-flight balance within the same victim transaction would require the victim to supply attacker-controlled `swapData` (malicious frontend/calldata) — that is a different threat model than the demonstrated unprivileged self-aller path.

**Submission-safe wording:** The demonstrated exploit path does **not** require a victim to send a transaction at exploit time; it requires router-held tokens to exist.

---

## 4) Repeatability

**YES.** Each successful call with `useBalanceOnchain=true` can consume the router's full on-chain balance of `tokenIn` (PoC drains 100% of seeded USDC). Attacker may repeat whenever new router-held balances appear.

No admin role, no per-address rate limit, no one-time guard observed in source for this path.

---

## 5) Maximum directly affected production balance (bounty payout input)

Per Immunefi TermMax rules (Stage 1 record): **10% of funds directly affected at submission time**, Critical cap **$50,000**, Critical minimum **$10,000**.

| Metric | Value |
|---|---|
| Verified router ERC20/ETH balances at submission | **$0** |
| Implied 10% payout from current on-chain balance | **$0** |
| Program Critical minimum (if classified Critical and accepted) | **$10,000** (per published rules — triage may disagree) |
| PoC demonstrated amount | **$500,000 USDC** (fork test seeding only — **not** production balance) |

**Do not claim $500k production loss or $50k automatic payout.** The PoC amount establishes exploitability, not submission-time funds at risk.

---

## 6) PoC artificial vs reproducible state

| Element | Artificial? | Notes |
|---|---|---|
| Production Router V2 address | **No** | `0x324596C1682a5675008f6e58F9C4E0A894b079c7` from fork |
| Production OkxSwapAdapter | **No** | `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63`, whitelisted |
| Attacker privilege / whitelist bypass | **No** | Public `swapTokens`; adapter whitelisted normally |
| `deal()` + transfer USDC to router | **Yes** | Simulates router-held funds; **not** present on live router at submission |
| Attacker-deployed `MaliciousOkxRouter` | **Yes (expected)** | Standard PoC sink; not a production contract |
| `vm.prank(attacker, attacker)` | **Yes (test harness)** | Sets `tx.origin` for recipient; reproducible on live chain with attacker EOA |

**PoC is clean for the authority-boundary primitive** but **does not prove** $500k production exposure today.

---

## 7) Deployment cross-check

| Item | Evidence | On-chain match |
|---|---|---|
| Router V2 proxy | `deployments/eth-mainnet/eth-mainnet-core-v2.json`, `deployments/eth-mainnet/all-adapters.json` → `0x324596C1682a5675008f6e58F9C4E0A894b079c7` | **Yes** |
| Router implementation | `cast implementation` → `0xc98a609d29f0c0e4a66f6e6f1af422c1138d378c` | Matches prior Stage 5 record |
| Router version | `getVersion()` → `"2.0.1"` | **Yes** |
| Router paused | `paused()` → `false` | Active |
| OkxSwapAdapter | `all-adapters.json` → `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63` | **Yes** |
| Okx ADAPTER whitelist | `isWhitelisted(adapter, ADAPTER=0)` → `true` | **Yes** |
| Official docs Ethereum table | Lists V1 `TermMaxRouter` only; **does not list Router V2** | Deployment JSON + on-chain activity are stronger evidence than docs page |

**Note:** Okx adapter is absent from `eth-mainnet-core-v2.json` `swapAdapterV2` subsection but present in `all-adapters.json` (later deployment record).

---

## 8) Known-issue / audit cross-check

| Source | Result |
|---|---|
| Immunefi resources page | Links "Audits & Known Issues" — **no public entry found** for this specific Okx delegatecall approval/call-target issue |
| Cantina LightChaser gist (`LightChaserV3_Cantina_Termmax_2`) | Mentions generic `delegatecall` style findings (e.g., Low-26); **no OkxSwapAdapter-specific match** |
| TermMax `ForkOkxSwapAdapterV2.t.sol` | **Intentionally encodes** `(okxRouter, okxApprovalAddress, data)` in `swapData` for legitimate OKX routing — shows design expects user-supplied router/spender fields, but **does not document malicious-target risk under router delegatecall** |
| Plume/Immunefi OKX helper report (different protocol) | Different codebase/context — **not a TermMax disclosure** |

**Conclusion:** No evidence this exact issue was publicly disclosed as a known TermMax issue. Recommend stating **"not found in reviewed audit/known-issue materials"** in submission.

---

## 9) Severity vs payout (separate questions)

### Impact classification (Immunefi V2.3 mapping)

**Recommend: Critical — Direct theft of user funds**

Rationale:
- Unprivileged caller → production-whitelisted adapter → router `delegatecall` context → attacker-selected approval/call targets → unauthorized ERC20 transfer from router address.
- Stolen assets are router-held user/protocol tokens (in-motion or stranded), not attacker-minted test tokens in a real exploit scenario.

### Payout expectation (honest)

- **Funds directly affected at submission:** **$0** verified on-chain.
- **Classification and payout are separate:** valid Critical finding may still receive program minimum ($10,000) per published rules, but triage may dispute Critical if they treat zero balance as no concrete loss.
- **Do not assert $50,000 payout** without evidence of ≥$500k router-held funds at submission.

---

## 10) Canonical submission statements (frozen)

**Impact summary:**
> An unprivileged caller can cause Router V2 to approve and call attacker-selected targets through the production-whitelisted OkxSwapAdapter delegatecall path, resulting in unauthorized transfer of router-held tokens.

**Demonstrated (local fork):**
> The local-fork PoC demonstrated transfer of 500,000 USDC from a Router-held balance to an attacker-controlled recipient using Foundry-seeded funds.

**Production at submission:**
> Verified Ethereum mainnet Router V2 balances for all priority audit tokens were **zero** at block ~25,738,288. Any assets that later accumulate on Router V2 through the same custody surface remain exposed.

---

## 11) Integrity

- `termmax-contract-v2` submodule: **unchanged**
- PoC file: **unchanged**
- No live mainnet transactions executed
