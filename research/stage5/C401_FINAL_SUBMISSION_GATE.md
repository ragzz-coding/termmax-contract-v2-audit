# C-4B-01 Final Submission Gate (Adversarial Pre-Submission Review)

**Mode:** Report-validity review only.  
**Constraint:** C-4B-01 only. No new bugs. No PoC modification. No production source modification. Local fork / read-only only.  
**Reviewer posture:** Immunefi triager whose job is to close unsupported reports.

---

## 1. Executive verdict

The **technical primitive is real**:

unprivileged `swapTokens` → whitelisted `OkxSwapAdapter` → router `delegatecall` → attacker-controlled approval spender + external call target → Router-context ERC20 authority.

The **Immunefi-valid economic impact is not proven** by existing evidence:

- Production Router V2 balances are **$0** at the submission snapshot and again at re-check.
- The existing PoC **requires Foundry `deal()` + an artificial victim transfer** to create a stealable balance.
- Without that artificial balance, the same call path moves **nothing**.
- No demonstrated theft of economically owned third-party funds that already existed on mainnet.
- Residual / stranded third-party balances are **code-plausible** but **not demonstrated**.

**Classification of this report as-is:**

> TECHNICALLY VALID SECURITY BOUNDARY ISSUE  
> BUT IMMUNEFI IMPACT NOT YET PROVEN

This is **not** the same as “the bug is fake.” It means the existing package does not yet clear the bar for a paid Critical under a hostile triage read of TermMax’s listed impacts.

---

## 2. Code-path verification (Gate 1)

Source reviewed (submodule HEAD `e314f3f849577dfecd4614f148c4df81fdf8c72d`, architectural reference; on-chain Router version `2.0.1`):

| # | Statement | Status | Evidence |
|---|---|---|---|
| 1 | `swapTokens` is unprivileged | **PROVEN** | `TermMaxRouterV2.swapTokens` is `external`; gates are `nonReentrant`, `whenNotPaused`, `checkSwapPaths` only. No owner/role check. |
| 2 | Attacker controls `SwapPath` / `SwapUnit` / `swapData` | **PROVEN** | Caller supplies `paths[]`; units include `adapter`, `tokenIn`, `tokenOut`, `swapData`. |
| 3 | OkxSwapAdapter is production-whitelisted | **PROVEN** | Live `isWhitelisted(0x8fE5…, ADAPTER=0) == true` (re-checked this gate). Deployment JSON `deployments/eth-mainnet/all-adapters.json`. |
| 4 | Adapter executes in Router storage/address context | **PROVEN** | `_executeSwapUnits`: `units[i].adapter.delegatecall(dataToSwap)`. `OnlyProxy` requires `address(this) != addressThis`, which is satisfied under delegatecall into Router. |
| 5 | `swapData` controls `router` (call target) | **PROVEN** | `OkxSwapAdapter._swap`: `abi.decode(swapData, (address,address,bytes))` → `router.call(data)`. |
| 6 | `swapData` controls `okxApproveAddress` | **PROVEN** | Same decode → `tokenIn.safeApprove(okxApproveAddress, amount)`. |
| 7 | `swapData` controls external calldata | **PROVEN** | Decoded `data` passed to `_okxScaling` then `router.call(...)`. |
| 8 | Can grant Router-owned token allowance to attacker spender | **PROVEN** | `safeApprove` runs under Router context via delegatecall. PoC emits Approval from Router to malicious spender. |
| 9 | Can cause Router-context arbitrary external calls | **PROVEN with selector constraint** | Call target is arbitrary; calldata selector must be one accepted by `OKXScaleHelper` or scaling reverts. Within allowed selectors, callee is still attacker-chosen. |
| 10 | No hidden validation invalidates the malicious path | **PROVEN** | Okx path does **not** call `ERC20SwapAdapterV2._validateSelector` on outer payload. No hardcoding of OKX router/spender. Whitelist checks adapter address only, not decoded targets. |

**Selector nuance (not a kill):** `_okxScaling` reverts on unsupported selectors. The PoC uses `unxswapByOrderId`, which is supported. This constrains **selector shape**, not **call target / approve target**.

---

## 3. PoC verification (Gate 2)

Command re-run this gate:

```text
cd local/stage5 && forge test --match-test test_C401_unprivilegedCanUseOkxAdapterDataToDrainRouterHeldUSDC -vv
→ [PASS]
```

| Check | Result |
|---|---|
| Test passes | **PASS** |
| Attacker has no privileged role | **PASS** (`vm.prank(attacker, attacker)` only) |
| Okx adapter = production deployment | **PASS** (`0x8fE56ef6…`) |
| Router = production deployment | **PASS** (`0x324596C1…`) |
| Adapter whitelisted | **PASS** (live true) |
| 500k USDC is fork-seeded | **PASS** (`deal(USDC, victim, 500_000e6)` then victim `transfer` to Router) |
| 500k did **not** exist on mainnet at fork block | **PASS** — USDC `balanceOf(Router)` at block `25_730_000` = `0` |
| Transfer caused by vulnerable path, not mocked Router/adapter | **PASS** — uses live Router proxy + live Okx adapter bytecode; only sink contract is test-local |

**Gate 2 status:** PoC is valid as a **primitive reproduction**. It is **not** valid as proof of production economic loss.

**Not BLOCKED** on reproduction mechanics.

---

## 4. Funds-ownership analysis (Gate 3) — the critical gate

### Case matrix

| Case | Description | Possible? | Demonstrated? | Production-realistic? | Economically meaningful? | In-scope “theft”? |
|---|---|---|---|---|---|---|
| **A** | Attacker deposits own tokens, then recovers same tokens | **Yes** | Easy, but **not what PoC does** | Yes | No net profit | **NO — not theft** |
| **B** | Protocol-owned / residual / stranded tokens on Router | **Yes if balance exists** | **No** (live balance $0) | Possible but unproven volume | Only if nonzero | **Maybe** if protocol-owned funds count; TermMax Critical text says **user** funds |
| **C** | Another user’s funds at rest on Router | **Yes if balance exists** | **Only via artificial victim transfer in PoC** | Accidental transfer / uncleared residual | Only if nonzero | **Yes, if real** |
| **D** | Another user’s funds temporarily held mid-tx | Router holds them mid-call | **No** | Common during swaps | Yes while in flight | **Not attacker-reachable** via separate `swapTokens` because `nonReentrant` |
| **E** | Victim funds received in same attacker-controlled tx | Requires victim to send/approve into attacker flow | **No** | Phishing / malicious calldata UX | Yes | Usually out / different threat model; not “unprivileged against unwilling victim” |
| **F** | Victim tx leaves residual; later unprivileged attacker drains | **Code-plausible** | **No** | Plausible: Okx path approves full `amount` and **does not refund unused `tokenIn`** | Depends on residual size/frequency | **Yes, if residual exists** |

### Hard rules applied

- **Case A is not theft.** If the report were “attacker recovers self-seeded USDC,” reject.
- Existing PoC is **Case C simulated**: `makeAddr("victim")` receives `deal()`, transfers to Router, then separate `attacker` drains. Ownership in the test narrative is third-party, but the balance is **synthetic**.
- Existing evidence does **not** demonstrate Case D theft (blocked by `nonReentrant`).
- Existing evidence does **not** demonstrate Case F with a real prior user swap leaving leftover.

### Answer to the one question that matters

> Can an unprivileged attacker steal somebody else’s money through this path, without that victim participating in the attack transaction?

| Layer | Answer |
|---|---|
| Code capability when Router already holds third-party tokens | **Yes** (`useBalanceOnchain=true` consumes `balanceOf(Router)`) |
| Demonstrated in existing PoC with non-artificial funds | **No** |
| Demonstrated against live mainnet balances | **No** (balances are zero) |
| Requires victim to sign the attack tx | **No** (for at-rest balances) |
| Requires *someone* to have previously left tokens on Router | **Yes** |

---

## 5. Production exposure analysis (Gates 4–5)

### Gate 4 — existing production balance

`research/stage5/_c401_mainnet_balances.json` (block `25,738,288`): all checked assets **0**.

Re-check this gate (block `25,738,385`):

- USDC / USDT / WETH / ETH on Router: **0**

**Does the vulnerability require a non-zero pre-existing Router balance for the demonstrated `useBalanceOnchain` drain path?**

**Yes.** Explicitly:

```solidity
if (path.useBalanceOnchain) {
    uint256 balanceOnChain = IERC20(path.units[0].tokenIn).balanceOf(address(this));
    ...
}
```

If `balanceOnChain == 0`, there is nothing economically to extract via this PoC shape.

- `deal()` is **not** evidence of production exposure.
- Protocol *can* cause temporary balances during normal flows.
- Whether user funds **legitimately remain** after tx end is the open question (residual / stranded).
- A **different** unprivileged party can attack those leftovers via `useBalanceOnchain` **if they exist**.

### Gate 5 — normal user flow (tokenIn ingress)

| Path | Who sends? | Economic owner | How long held? | Can other caller `swapTokens` while held? | `nonReentrant` effect | Expected zero at end? | Legitimate residual? |
|---|---|---|---|---|---|---|---|
| `swapTokens` (`useBalanceOnchain=false`) | Caller `transferFrom` self | Caller | Intra-tx | No (reentrancy locked) | Prevents cross-user mid-tx drain | Intended yes after successful swap | Possible if adapter doesn’t consume/refund full amount |
| `swapTokens` (`useBalanceOnchain=true`) | Nobody new; uses existing Router balance | Whoever left the balance | Until drained | Yes, if balance already present | N/A to prior leftover | N/A | This is the drain path |
| `leverage` / borrow / flashRepay / rollover / swapAndRepay | Caller and/or flash sources | User position / user | Intra-tx (+ callback) | No during locked entry | Prevents external `swapTokens` reentry | Intended yes; some paths explicitly return residuals to user | Accidental leftover still possible |
| Direct ERC20 transfer to Router | Arbitrary sender | Sender (stranded) | Until swept/stolen | Yes | N/A | Not expected protocol custody | Yes (user error / ops) |

**Distinction required by this gate:**

- “Router temporarily holds **the attacker’s own input**” → **not theft**.
- “Router holds **someone else’s funds** a separate attacker can steal” → **requires leftover/at-rest balance**; **not currently present**; **not demonstrated without artificial seeding**.

---

## 6. Arbitrary call vs impact (Gate 6)

| Claim | Status |
|---|---|
| **PRIMITIVE:** attacker-controlled Router-context approval / external call via whitelisted Okx adapter | **PROVEN** |
| **IMPACT:** unauthorized economic loss to a party other than the attacker | **NOT PROVEN with existing evidence** |

Therefore mandatory label:

**TECHNICALLY VALID SECURITY BOUNDARY ISSUE BUT IMMUNEFI IMPACT NOT YET PROVEN**

Do **not** force Critical from the primitive alone.

---

## 7. Attacker economics (Gate 7) — existing 500k PoC

| Item | Value |
|---|---|
| Attacker capital required (on-chain) | ~gas only |
| 500k origin | Foundry `deal(USDC, victim, 500_000e6)` — **not mainnet** |
| Owner before attack | `victim` test address, then Router custody after `victim.transfer` |
| Owner after attack | `attacker` |
| Attacker amount deposited | `0` USDC |
| Attacker amount recovered | `500,000` USDC |
| Attacker **apparent** net | `+500,000` USDC |
| Victim loss | `500,000` USDC (**synthetic victim**) |
| Protocol loss | Router balance `500k → 0` (**synthetic**) |
| Production loss | **$0** |

**Interpretation:** The PoC shows third-party ownership **inside the test**, but the economic object is **artificially created**. It does **not** show attacker recovering only self-deposited funds (Case A). It also does **not** show real mainnet victim loss.

---

## 8. Production deployment (Gate 8)

| Item | Value | Status |
|---|---|---|
| Chain | Ethereum mainnet | Verified |
| Router V2 proxy | `0x324596C1682a5675008f6e58F9C4E0A894b079c7` | Matches deployment JSON |
| Implementation | `0xc98a609d29f0c0e4a66f6e6f1af422c1138d378c` | Verified |
| Version | `2.0.1` | Verified |
| Paused | `false` | Verified |
| OkxSwapAdapter | `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63` | Matches `all-adapters.json` |
| Whitelist ADAPTER | `true` | Verified |
| Official docs table | Lists V1 Router, not this V2 address | Docs incomplete; on-chain + deployment JSON prevail |

---

## 9. Known-issue / prior audit (Gate 9)

| Source | Classification |
|---|---|
| Immunefi resources / Term Structure docs known-issue pages reviewed in prior stages | **NOT FOUND** for this exact issue |
| Cantina LightChaser-style generic `delegatecall` nits | **POSSIBLY RELATED** only at buzzword level; not Okx user-controlled approve/call-target drain |
| TermMax `ForkOkxSwapAdapterV2.t.sol` encoding `(okxRouter, okxApproveAddress, data)` | **POSSIBLY RELATED** as evidence of **intentional parameter shape**; **not** an exact disclosure that arbitrary targets under Router delegatecall are accepted security risk |
| Unrelated OKX helper reports on other protocols | Not TermMax |

**Exact match:** **NOT FOUND** → not auto-disqualified as known issue.

---

## 10. Immunefi impact analysis (Gate 10)

Program impacts (from Stage 1 `BOUNTY_SCOPE.md`):

- Critical: Direct theft of any **user** funds, at-rest or in-motion (other than unclaimed yield)
- Critical: Permanent freezing of funds
- Critical: Protocol insolvency
- High: Theft of unclaimed yield / temp freeze variants

**Existing evidence mapped:**

| Impact | Satisfied by existing evidence? |
|---|---|
| Direct theft of user funds (at-rest) | **Not satisfied** — no proven real user at-rest balance stolen |
| Direct theft of user funds (in-motion) | **Not satisfied** — mid-tx third-party drain not demonstrated; `nonReentrant` blocks separate-caller mid-flight theft |
| Permanent freezing | Not claimed / not shown |
| Protocol insolvency | Not shown |
| Theft of unclaimed yield | Not shown |

**Primacy note:** Stage 1 recorded **Primacy of Rules** for this program. Do not rely on “Primacy of Impact saves a zero-balance Critical” unless independently re-verified on the live Immunefi page at submit time.

---

## 11. Strongest rejection arguments (Gate 11)

| ID | Triager rejection | Assessment | Why |
|---|---|---|---|
| **A** | “Router currently holds zero funds.” | **PARTIALLY VALID** | True fact. Does not disprove the primitive, but **directly attacks Critical payout / funds-at-risk** and weakens “direct theft” as currently evidenced. |
| **B** | “PoC seeds the Router artificially.” | **VALID** | Exact description of the PoC. Without `deal()` + victim transfer, fork state has 0 USDC on Router. |
| **C** | “Attacker only steals their own deposited funds.” | **INVALID** against this PoC | PoC uses distinct `victim` and `attacker`. Still, the funds are synthetic — rejection A/B remain. |
| **D** | “No victim tx required, but no victim funds present.” | **VALID** | Correct summary of current production state. |
| **E** | “Adapter intentionally accepts arbitrary OKX router/spender.” | **PARTIALLY VALID** | Parameterization is intentional for OKX integration. Intentional trust of user-supplied targets under **Router delegatecall** is still a security boundary failure if third-party funds are reachable. Intent ≠ out-of-scope by itself. |
| **F** | “Intended trust boundary, not asset-loss boundary.” | **PARTIALLY VALID** | Strong if team argues users must trust their own `swapData`. Weak if any third-party leftover can be drained by strangers via `useBalanceOnchain`. |
| **G** | “Primitive ≠ in-scope impact.” | **VALID** against current package | This is the strongest close argument. |
| **H** | “Already known / audited.” | **INVALID** on current evidence | No exact prior disclosure found. |

---

## 12. Exact unresolved assumptions

1. **Frequency/size of legitimate Router residuals** after real Okx (or other) swaps on mainnet — unresolved; not measured.
2. **Whether any historical Router-held user funds were ever drainable in practice** — unresolved (no log-backed residual study completed in this gate).
3. **Whether TermMax/Immunefi treat stranded accidental transfers as in-scope “user funds”** — unresolved policy question.
4. **Whether zero funds-at-risk at submission still yields Critical minimum under current program text** — unresolved / triage-dependent.
5. **Live Primacy of Rules vs Impact** wording at submit time — Stage 1 says Rules; re-verify before paying fee.

---

## 13. Final recommendation

**Do not pay the Immunefi submission fee yet on the current package if the goal is a paid Critical.**

What is proven is severe from an engineering perspective. What is **not** proven is the listed impact with non-artificial economic ownership.

If submitting anyway, the honest submission posture would be:

- report a **security boundary / unauthorized Router-context token authority** issue;
- explicitly admit **$0** verified production balance;
- explicitly admit PoC uses seeded funds;
- **do not** claim demonstrated Critical theft of real user funds;
- expect triage to challenge impact.

To upgrade confidence later (out of scope for this gate; listed only as gaps):

- demonstrate a **realistic residual** left by a normal non-malicious swap path without `deal()` narrative shortcuts; or
- show historical nonzero Router balances that were third-party-owned and drainable; or
- prove an in-motion theft path that survives `nonReentrant` (currently not evidenced).

None of those were performed here, by design.

---

## FINAL DECISION: SUBMIT — MATERIAL RISK

### Why not HIGH CONFIDENCE

Fails the mandatory bar:

6. stolen funds economically owned by someone other than the attacker — **only true inside an artificially funded test, not in production evidence**;  
7. impact fits an Immunefi in-scope impact — **not established by existing evidence**;  
9. major assumption remains unresolved — **production third-party balance existence/residual realism**.

### Why not DO NOT SUBMIT

- Code path, deployment, whitelist, delegatecall, and attacker control are real.
- PoC is not Case A self-drain.
- Third-party at-rest drain is code-capable when balances exist.
- Known-issue exact match not found.

That is enough to keep the finding alive as a **material-risk** report candidate, **not** enough to clear “pay $10 with high confidence of paid Critical.”

---

## REPOSITORY INTEGRITY

```text
git status -sb
## cursor/termmax-v2-research-setup-c17d...origin/cursor/termmax-v2-research-setup-c17d

git diff --stat
(empty before this gate file is added)

git submodule status
 e314f3f849577dfecd4614f148c4df81fdf8c72d termmax-contract-v2 (heads/main)

git -C termmax-contract-v2 status -sb
## main...origin/main

git -C termmax-contract-v2 rev-parse HEAD
e314f3f849577dfecd4614f148c4df81fdf8c72d
```

**Integrity notes:**
- Existing PoC **not modified**.
- Production submodule **unchanged**.
- Prior C401 verdict/report files **not modified** by this gate.
- Only deliverable of this gate: `research/stage5/C401_FINAL_SUBMISSION_GATE.md`.
