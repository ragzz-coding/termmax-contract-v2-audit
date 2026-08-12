# C-4B-01 Third-Party Funds Investigation

**Question:** Can the vulnerable Router authority reach assets belonging to someone other than the attacker under normal production operation?

**Constraints honored:** C-4B-01 only. No PoC modification. No submodule changes. No live exploit txs. Read-only / local analysis only.

---

## Executive answer

| Claim | Result |
|---|---|
| Does Router V2 see real user funds in production? | **YES** |
| Do those funds remain on Router after normal txs (at-rest residual)? | **NOT OBSERVED** in sampled production history |
| Can a separate unprivileged attacker steal another user’s **in-flight** funds? | **NO** (`nonReentrant`) |
| Can a separate unprivileged attacker steal **at-rest** third-party Router balances? | **Only if residuals exist** — **none found** historically for checked assets |
| Is the existing `deal()` PoC still economically artificial? | **YES** |
| Harden report for paid Critical now? | **NO — not yet** |

**Bottom line:** We strengthened the **custody story** (Router really handles user funds), but we did **not** find the missing link for Immunefi impact:

> production third-party balance that remains attacker-reachable without victim participation.

---

## Path 1 — Historical Router balances

### Method
- Spot-check `balanceOf(Router)` for USDC/USDT/WETH across many blocks from adapter deploy (`~24,696,192`) through latest.
- Earlier dense samples (every ~25k–50k blocks) for USDC: **all zero**.
- Submission snapshot + re-check: **zero** for priority assets.
- Etherscan address page: ETH `0`; token holdings **$0.00** (2 spam tokens only, e.g. Duhash.games).

### Result
**No historical nonzero block-end balance found** for USDC/USDT/WETH/DAI in sampled blocks.

**Limitation (honest):** RPC `eth_getLogs` was heavily rate-limited (50-block cap / Cloudflare), so an exhaustive Transfer-log reconstruction of every residual window was not completed. Block-end balance sampling + per-tx residual checks below are the strongest available evidence in this pass.

**Does not prove “never held mid-tx.”** It does show **no durable at-rest USDC/WETH/USDT inventory** in sampled history.

---

## Path 2 — Residual / in-flight analysis

### Source residual risk (Okx)
`OkxSwapAdapter._swap` does:
1. `safeApprove(okxApproveAddress, amount)`
2. `router.call(scaledData)`
3. decode `tokenOutAmt` and optionally transfer `tokenOut`

It does **not** refund unused `tokenIn`. So a legitimate Okx swap that spends less than `amount` **could** leave residual `tokenIn` on Router.

That residual would be economically the prior user’s leftover and would be drainable later via `useBalanceOnchain=true`.

### Production residual checks (observed txs)
For multiple live Router txs, balances of **every token that touched the Router in that tx** were checked at `block-1` and `block` end:

| Tx | Method | Okx in calldata? | Tokens observed through Router | End-of-block Router balance |
|---|---|---|---|---|
| `0x003edfb0…` | `swapTokens` | No (TermMaxSwapAdapter) | FT:RLUSD/USPC | **0** |
| `0xd1fc6a71…` | `swapTokens` | No | (same class flow) | **0** |
| `0x79ebea43…` | `swapTokens` | No | (same class flow) | **0** |
| `0x10e96646…` | `swapAndRepay` | No | USDC, FT:USDC/ynRWAx | **0** |
| `0xbb822e0d…` | `flashRepayFromColl` | **Yes** | USDC, sUSDe, PT-sUSDE, GT, Pendle bits | **0** |
| `0xf79707c0…` | `borrowTokenFromCollateral` | No | ynRWAx, GT, FT | **0** |

**Observed residual after these production operations: none.**

Artifacts:
- `research/stage5/_c401_prod_tx_token_flows.json`
- analysis notes in this file

---

## Path 3 — Legitimate production asset-flow (ownership boundary)

### Production activity (Etherscan)
- **132** external transactions to Router V2
- **673** ERC-20 token transfers involving Router (includes spam/hidden filters)
- Live methods observed: `swapTokens`, `swapAndRepay`, `borrowTokenFromCollateral`, `flashRepayFromColl`, …

### Concrete ownership example — `swapTokens` `0x003edfb0…` (block `25,644,163`)

**Before**
- Router FT balance: `0`
- User `0xb70d15a4…` initiates tx

**During**
- User path: `useBalanceOnchain = false`
- Adapter: TermMaxSwapAdapter (`0xd8a90e69…`), **not** Okx
- Flow:
  1. User → Router: `FT:RLUSD/USPC@31JUL2026`
  2. Router → order/adapter path
  3. Output ultimately to user recipient
- Economic owner during hop: **the caller’s own funds in-motion**
- Attacker does **not** control this calldata

**After**
- Router FT balance: `0`
- No leftover for a later stranger drain

### Concrete Okx production example — `flashRepayFromColl` `0xbb822e0d…` (block `25,615,588`)

**During**
- Calldata includes production Okx adapter `0x8fE56ef6…`
- Router interacts with real OKX approve address `0x40aA958d…`
- USDC and related collateral/debt tokens transit Router
- Approvals emitted from Router to OKX spender
- Final USDC returns to user `0x9cf37168…`

**After**
- Router USDC / sUSDe / PT / GT balances: **0**

This proves:
1. Okx path is **production-used**
2. Router exercises token authority over **user** assets during the user’s own transaction
3. Cleanup left **no** stealable residual in this observed case

### Cross-user attack during in-flight custody?

Router entrypoints use `nonReentrant`.

A separate unprivileged attacker **cannot** enter `swapTokens` while the victim’s Router call is in progress.

Therefore in-flight third-party funds are **not** reachable by the demonstrated attack shape unless the victim themselves supplies malicious `swapData` (different threat model: malicious UI / phishing calldata — not “stranger drains stranger”).

---

## Mapping to required evidence standard

Required:

> Production transaction → real funds → Router balance/state → intended owner → vulnerable authority boundary → unauthorized transfer capability

| Step | Status |
|---|---|
| Production transaction | **PROVEN** (132 txs; decoded samples) |
| Real funds | **PROVEN** (USDC, FT, PT, sUSDe, etc. transit Router) |
| Router balance/state | **PROVEN mid-tx**; **NOT proven as durable post-tx balance** |
| Intended owner | **Caller / position owner** during their own tx |
| Vulnerable authority boundary | **PROVEN** (prior C401 work; Okx also appears in live flashRepay) |
| Unauthorized transfer by **separate** attacker | **NOT PROVEN** — requires post-tx residual or other at-rest balance, which was **not found** |

Ideal Before/During/After for Critical:

- **Before:** real production balance owned by someone else — **missing**
- **During:** legitimate op where attacker doesn’t control victim calldata — **found**, but not stealable cross-user mid-tx
- **After:** redirect to attacker — **only demonstrated with artificial `deal()` seeding**

---

## What this means for Case A–F (from final gate)

| Case | Updated status |
|---|---|
| A attacker self-funds | Still not theft |
| B protocol residual | Not found |
| C user funds at rest | Not found historically |
| D user funds in-flight | **Exists in production**, but **not separately attacker-reachable** |
| E same-tx victim funding attacker path | Requires victim participation |
| F leftover then later drain | **Code-plausible (Okx no refund)**; **not observed** in sampled txs |

---

## Impact on submission readiness

### What got stronger
- Router is not a dead unused container.
- Real users put real assets under Router authority.
- Okx adapter is used on mainnet (flashRepay sample).
- Mechanism PoC remains valid as **authority-boundary proof**.

### What remains weak (still fatal for HIGH CONFIDENCE Critical)
- No production at-rest third-party balance to point at.
- No demonstrated unauthorized loss to a party other than the attacker without artificial seeding.
- In-motion funds do not currently convert into a stranger-drain Critical without additional assumptions.

### Recommendation
**Do not pay the Immunefi fee yet.**

Keep C-4B-01 frozen. If continuing, the only productive next probe is a **more exhaustive residual hunt** (complete Transfer in/out accounting for Router across all tokens, looking for any block where `in_sum - out_sum > 0` for a valuable token). That requires better archive/log access than the rate-limited public RPCs available in this environment.

Until that yields a real residual or another non-artificial third-party balance, the report still fails the “somebody else’s money, without victim participation” test.

---

## Integrity
- PoC unchanged
- `termmax-contract-v2` submodule unchanged
- No mainnet transactions sent
- New artifacts only under `research/stage5/`

## FINAL VERDICT FOR THIS INVESTIGATION

**THIRD-PARTY FUNDS UNDER ROUTER AUTHORITY: YES (IN-MOTION ONLY)**  
**ATTACKER-REACHABLE THIRD-PARTY ECONOMIC IMPACT: NOT PROVEN**  
**SUBMIT NOW: NO**
