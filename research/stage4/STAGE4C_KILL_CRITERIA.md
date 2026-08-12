# Stage 4C — Kill / Survival Criteria

## Purpose
Provide exact criteria to stop weak lines early and only authorize controlled validation for survivors.

---

## C-4B-01 (Router adapter whitelist vs delegatecall reach)
- **Kill immediately if:**
  1. All production-whitelisted adapters are immutable/trusted set with code-reviewed guarantees that user-controlled calldata cannot write critical router state or create unauthorized token authority.
  2. Adapter execution surface is provably limited to bounded swap semantics with no arbitrary external-call side effects in router context.
- **Survive if:**
  - Any whitelisted adapter permits user-controlled calldata to influence router-context authority outside intended swap outputs.
- **Minimum future validation:**
  - Adapter-by-adapter router-context authority test harness with router slot/allowance invariants.

## C-4B-02 (Vault manager delegatecall accounting breadth)
- **Kill immediately if:**
  1. Every unprivileged-reachable delegated function is provably preceded by ownership/allowance/order-membership checks matching intended entitlement.
  2. Storage mutation map shows no path to asset authority drift without corresponding share/protocol authorization.
- **Survive if:**
  - Any delegated state transition can alter withdrawable authority without equivalent entitlement changes.
- **Minimum future validation:**
  - Delegated-call invariant suite over mixed operation orderings.

## C-4B-03 (Public swap inputs vs callback-accounting trust)
- **Kill immediately if:**
  1. Callback target configuration is non-user-influenceable in production paths relevant to takers.
  2. Callback-induced accounting shifts are always pro-rata and cannot affect ownership-derived withdraw authority.
- **Survive if:**
  - Public swap deltas can produce accounting acceptance that changes entitlement boundaries.
- **Minimum future validation:**
  - Branch comparison around maturity and ownership mix for callback-induced state.

## C-4B-05 (Transient callback-address handoff)
- **Kill immediately if:**
  1. All set/check/clear sequences are single-use and branch-complete, including nested/composed callback flows.
  2. No stale/overwritten transient state can pass `onlyCallbackAddress`.
- **Survive if:**
  - Any callback-capable sequence admits sender confusion and reaches asset-affecting continuation.
- **Minimum future validation:**
  - Instrumented control-flow model over all callback branches.

## C-4B-04 (GT flashRepay callback scope)
- **Kill immediately if:**
  1. Callback cannot persist side effects when repayment pull fails.
  2. All effects remain bounded to authorized owner/delegate position scope.
- **Survive if:**
  - Callback can produce persistent authority/state effects beyond intended position boundary.
- **Minimum future validation:**
  - Atomicity and reentrancy-adjacent branch audit with failure injection.

## C-4B-06 (Whitelist trust transitivity)
- **Kill immediately if:**
  1. Whitelist role boundary is outside unprivileged attacker reach in-scope.
  2. Module-to-component mapping is strict and does not elevate call-context authority unexpectedly.
- **Survive if:**
  - Any user-reachable whitelisted component/module mismatch yields unintended authority crossing.
- **Minimum future validation:**
  - Live whitelist inventory + per-component authority matrix against actual call contexts.

---

## Next validation target recommendation
**Authorize C-4B-01 first**, because it combines:
- unprivileged reach,
- user-controlled calldata,
- delegatecall execution context,
- direct asset-transfer continuation.

If C-4B-01 is killed by code/config evidence, proceed to **C-4B-02** next.

