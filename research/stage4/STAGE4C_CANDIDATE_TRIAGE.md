# Stage 4C — Candidate Triage Only

## Scope guard
- Inputs read:
  - `STAGE4A_MONEY_FLOW_MAP.md`
  - `STAGE4A_AUTHORITY_TABLES.md`
  - `STAGE4B_AUTHORITY_GRAPH.md`
  - `STAGE4B_TRUST_MATRIX.md`
  - `STAGE4B_CANDIDATES.md`
- No PoC, no fork, no tx execution, no fuzzing, no vulnerability claim.

## Triage scale
- **DEAD**: code evidence already eliminates meaningful attacker-controlled path.
- **LOW-SIGNAL**: requires stacked assumptions or mostly privileged preconditions.
- **MEDIUM-SIGNAL**: real authority boundary + plausible state/asset connection, but key guard unbroken.
- **HIGH-SIGNAL**: attacker control and boundary concentration directly touch accounting + asset authority with unresolved guard assumptions.

---

## C-4B-01 — Router adapter whitelist vs delegatecall reach

1. **Exact assumption**  
Whitelisted adapters cannot use router-context delegatecall execution to exceed intended swap authority.

2. **Exact enforcement**  
- `TermMaxRouterV2._executeSwapUnits`: `_checkAdapterWhitelist(units[i].adapter)` then `units[i].adapter.delegatecall(dataToSwap)`.
- Whitelist source: `WithWhitelistCheck` -> `IWhitelistManager.isWhitelisted(..., ADAPTER)`.

3. **Exact dependency**  
`swapTokens`, `leverage`, `borrowTokenFromCollateral*`, `flashRepay*`, `rollover*`, `swapAndRepay`, and callback continuations that call `_executeSwapUnits`.

4. **Attacker control**  
Unprivileged caller controls `SwapPath/SwapUnit`: adapter candidate, token route, recipient, `swapData`, ordering, `useBalanceOnchain`.

5. **Possible state impact if assumption fails**  
Router-context storage/balance/allowance effects during delegatecall; corrupted output accounting (`inputAmt` propagation) and downstream repay/transfer behavior.

6. **Asset connection**  
Directly connected to router-held tokens and eventual user-recipient transfers; can cascade into debt/repay/rollover flows (debt token, collateral, FT/GT-adjacent operations).

7. **Kill condition**  
Prove all production-whitelisted adapters are strictly non-mutating outside intended swap path in router context (no writable critical router slots/unsafe approvals/arbitrary transfer authority beyond explicit route output).

8. **Survival condition**  
Any whitelisted adapter permits user-controlled calldata to influence router-context state or token authority beyond bounded swap semantics.

9. **Required test (future, not now)**  
Static + symbolic adapter audit against router storage layout and token authority surfaces; targeted local harness to assert router critical slots/allowances unchanged except expected deltas for representative paths.

10. **Priority**  
**HIGH-SIGNAL** (public reachability + user-controlled calldata + delegatecall + direct asset path).

---

## C-4B-02 — Vault immutable manager trust vs delegated accounting authority

1. **Exact assumption**  
Delegated `OrderManager` logic cannot mutate vault accounting/asset authority beyond what vault entry auth and order membership intend.

2. **Exact enforcement**  
- `TermMaxVaultV2._delegateCall` -> immutable `ORDER_MANAGER_SINGLETON`.
- Manager guard: `onlyProxy` (`OnlyProxyCall`) + order checks (`_checkOrder`) + APY/locked checks (`_checkApy`, `_checkLockedFt`) inside delegated logic.

3. **Exact dependency**  
Vault share mint/burn economics and withdrawals: `_deposit`, `_withdraw`, `withdrawFts`, `dealBadDebt`, `afterSwap`, `totalAssets` backing.

4. **Attacker control**  
Unprivileged callers can supply share/asset/order/recipient parameters through vault externals (subject to ownership/allowance) and can indirectly shape `afterSwap` deltas via public order trading.

5. **Possible state impact if assumption fails**  
Vault storage mutation of `_totalFt`, `_accretingPrincipal`, `_annualizedInterest`, `_performanceFee`, maturity buckets, bad debt mapping, pool interactions.

6. **Asset connection**  
Direct connection to vault asset withdrawals, pool withdrawals/redeems, FT withdrawals from orders, collateral payout through `dealBadDebt`.

7. **Kill condition**  
Show every delegated entry reachable from unprivileged callers is fully constrained by ownership/allowance/order-membership and cannot create withdrawal authority without corresponding share/accounting entitlement.

8. **Survival condition**  
Any delegated path allows state mutation that can alter withdrawable authority without equivalent ownership or protocol-state authorization.

9. **Required test (future, not now)**  
Function-level storage-delta invariant harness for delegated calls under mixed operation sequences (deposit/withdraw/afterSwap/withdrawFts/dealBadDebt), asserting entitlement conservation.

10. **Priority**  
**HIGH-SIGNAL** (delegatecall into vault accounting core + direct share-to-asset authority).

---

## C-4B-03 — Public order swap inputs vs callback-accounting assumptions

1. **Exact assumption**  
Public swap-controlled deltas passed to `swapTrigger.afterSwap` cannot be accepted as trusted accounting in a way that breaks entitlement boundaries.

2. **Exact enforcement**  
- `TermMaxOrderV2.swap*`: `onlyOpen`, token/deadline checks.
- Callback target from `_orderConfig.swapTrigger`; vault path validates order membership in manager `_checkOrder(msg.sender)` and runs locked/APY checks.

3. **Exact dependency**  
Vault-owned order accounting path (`TermMaxVaultV2.afterSwap` -> delegated `OrderManagerV2.afterSwap`) and downstream share valuation/withdrawability.

4. **Attacker control**  
Public swap caller controls token direction, trade size, timing, min/max/deadline; indirectly controls resulting `deltaFt/deltaXt` callback inputs.

5. **Possible state impact if assumption fails**  
Incorrect annualized interest/principal trajectories or maturity bucket updates treated as trusted vault state.

6. **Asset connection**  
Connected through `totalAssets/maxWithdraw` and share redemption economics; affects vault LP entitlement paths.

7. **Kill condition**  
Demonstrate callback-induced accounting changes remain bounded by pro-rata ownership and cannot create non-owner asset authority under all maturity/order-state branches.

8. **Survival condition**  
Evidence that callback-accepted deltas can shift entitlement so attacker withdrawable value exceeds authorized contribution/ownership.

9. **Required test (future, not now)**  
Controlled local sequence comparing no-swap vs adversarial swap branches across maturity boundaries and ownership distributions, measuring entitlement invariants.

10. **Priority**  
**MEDIUM-SIGNAL** (public control is real, but multiple internal guards and prior H-01 evidence reduce immediate confidence).

---

## C-4B-04 — GT flashRepay owner/delegate scope vs callback strategy assumptions

1. **Exact assumption**  
Because `flashRepay` is owner/delegate-gated and repayment is pulled post-callback, callback strategy cannot exceed intended position-scoped authority.

2. **Exact enforcement**  
- `isOwnerOrDelegate(id, msg.sender)`.
- maturity checks (`GtIsExpired` guard paths).
- mandatory `repayToken.safeTransferFrom(msg.sender, marketAddr(), finalRepayAmt)` after callback.

3. **Exact dependency**  
GT debt/collateral transitions in `flashRepay`, related router flash-repay flows, market debt settlement correctness.

4. **Attacker control**  
Caller controls callback contract (self as `IFlashRepayer`), callbackData, repay mode/amount, and collateral removal parameters for owned/delegated position.

5. **Possible state impact if assumption fails**  
Improper debt/collateral state finalization around callback timing; unauthorized persistence of intermediate state.

6. **Asset connection**  
Collateral and debt token/FT transfers in GT repayment lifecycle; impact limited to authorized position scope unless cross-path contamination exists.

7. **Kill condition**  
Prove transaction atomicity plus post-callback repayment pull always restore/abort cleanly, with no persistent side effects outside owned/delegated position authority.

8. **Survival condition**  
Find branch where callback can cause persistent state/asset authority effects even when repayment obligations are not correctly satisfied.

9. **Required test (future, not now)**  
Branch-complete callback failure/success atomicity validation with reentrancy adjacency checks across GT + router flash flows.

10. **Priority**  
**LOW-SIGNAL** (strong ownership gate and explicit repayment enforcement narrow unprivileged threat).

---

## C-4B-05 — Router transient callback-address handoff assumptions

1. **Exact assumption**  
Transient callback sender slot (`T_CALLBACK_ADDRESS_STORE`) cannot be stale, confused, or overwritten across callback-capable flow branches.

2. **Exact enforcement**  
- Router writes transient slot before invoking external flash path.
- `onlyCallbackAddress` checks `_msgSender()` equals stored value, then clears slot.

3. **Exact dependency**  
Both `executeOperation` callback handlers and all flash/rollover flows that rely on sender authenticity before continuing swap/repay/transfer logic.

4. **Attacker control**  
Caller controls entry sequence and callback payloads; indirectly influences flow composition and nested path structure.

5. **Possible state impact if assumption fails**  
Unauthorized callback acceptance in router mid-flow, enabling untrusted continuation logic under router authority.

6. **Asset connection**  
Direct: callback handlers perform swaps, repay/rollover operations, then transfer outputs/residuals.

7. **Kill condition**  
Exhaustive branch proof that callback slot set/clear discipline is single-use, non-stale, and unambiguous under all callback-capable sequences.

8. **Survival condition**  
Any demonstrable path where stale/overwritten callback identity passes gate and reaches asset-affecting continuation code.

9. **Required test (future, not now)**  
Targeted local control-flow instrumentation over all flash/rollover branches and nested callback permutations, asserting callback identity invariants.

10. **Priority**  
**MEDIUM-SIGNAL** (single check is clear but correctness depends on branch-complete transient-state discipline).

---

## C-4B-06 — Whitelist manager trust transitivity assumptions

1. **Exact assumption**  
Whitelist admission process only grants execution authority to components consistent with higher-level protocol authorization assumptions.

2. **Exact enforcement**  
`WithWhitelistCheck._checkWhitelisted(target,module)`; whitelist mutation is role-gated in `WhitelistManager.batchSetWhitelist(... ) hasRole(WHITELIST_ROLE)`.

3. **Exact dependency**  
Router adapter/market acceptance, vault market/pool acceptance, callback/module trust chains.

4. **Attacker control**  
Unprivileged users do not directly set whitelist; control is indirect via interacting with already-whitelisted components.

5. **Possible state impact if assumption fails**  
If a mis-scoped whitelisted component has excessive authority, it can mutate accounting or move assets through trusted entrypoints.

6. **Asset connection**  
Transitive: admitted components (adapters/pools/markets/callbacks) can touch router/vault/market asset flows.

7. **Kill condition**  
Prove governance role boundaries are uncompromised in-scope and all whitelisted production components are module-correct and privilege-minimized for their call contexts.

8. **Survival condition**  
Evidence that whitelist module scoping or admitted component behavior grants user-reachable authority beyond intended trust boundaries.

9. **Required test (future, not now)**  
Configuration and component-privilege audit: live whitelist inventory mapped to concrete callable authority and call-context capabilities.

10. **Priority**  
**LOW-SIGNAL** (mostly governance/ops trust transitivity unless paired with another user-reachable boundary fault).

---

## Stage 4C triage outcome (ordered)
Recommended validation order (one candidate at a time):
1. **C-4B-01** (HIGH-SIGNAL)
2. **C-4B-02** (HIGH-SIGNAL)
3. **C-4B-03** (MEDIUM-SIGNAL)
4. **C-4B-05** (MEDIUM-SIGNAL)
5. **C-4B-04** (LOW-SIGNAL)
6. **C-4B-06** (LOW-SIGNAL)

