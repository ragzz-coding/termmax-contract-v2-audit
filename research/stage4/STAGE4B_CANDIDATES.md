# Stage 4B — Authority Confusion Candidates Only

## Scope
This file records **candidates only** (no vulnerability verdict, no exploit claim).

Candidate definition used:
`A controls X -> B trusts X -> X can influence Y -> B assumes X cannot influence Y`.

---

## Candidate C-4B-01 — Router adapter whitelist assumption vs router-context delegatecall reach

### Assumption
If adapter address is whitelisted, delegatecalled adapter code is constrained to intended swap behavior only.

### Code enforcing assumption
- `TermMaxRouterV2._executeSwapUnits`:
  - `_checkAdapterWhitelist(units[i].adapter)`
  - `units[i].adapter.delegatecall(dataToSwap)`

### Code relying on assumption
- All router entry flows that use `_executeSwapUnits` and then perform repay/borrow/output transfers based on returned amounts.

### Influence chain
`user controls swap path + swapData` -> `router accepts whitelisted adapter` -> `delegatecall in router storage context` -> `router continues settlement logic`

### Evidence required later
1. Enumerate all whitelisted adapter implementations in deployed environment.
2. Slot-level review of router storage fields reachable by adapter bytecode.
3. Verify whether adapter execution can influence post-swap transfer authority beyond intended token routing.

---

## Candidate C-4B-02 — Vault immutable manager trust vs delegated accounting authority breadth

### Assumption
Immutable `ORDER_MANAGER_SINGLETON` only mutates vault accounting in ways fully aligned with vault entry authorization and intended order set.

### Code enforcing assumption
- `TermMaxVaultV2._delegateCall` delegates to immutable singleton.
- Manager-side `onlyProxy` and `_checkOrder(order)` for order-specific flows.

### Code relying on assumption
- Vault share mint/burn withdraw paths and totalAssets-backed accounting.
- `afterSwap` interest/accrual path for vault-owned orders.

### Influence chain
`user hits vault public function` -> `vault allowance/role checks` -> `delegatecall into manager` -> `vault storage mutation + optional external calls` -> `asset withdrawal/transfers`

### Evidence required later
1. Function-by-function slot mutation map for all delegated manager entrypoints reachable from unprivileged vault flows.
2. Confirmation that every delegated asset move is preceded by user-ownership or protocol-state authorization.
3. Invariant checks around `_totalFt`, `_accretingPrincipal`, `_performanceFee`, `_annualizedInterest` under mixed operation ordering.

---

## Candidate C-4B-03 — Order swap public inputs influencing callback-accounting assumptions

### Assumption
Public swap parameters can change price/reserve deltas but cannot push callback-linked accounting into unauthorized asset authority.

### Code enforcing assumption
- `TermMaxOrderV2.swap*`: `onlyOpen`, token pair/deadline checks.
- Callback target configured in order config; vault path checks order membership in manager.

### Code relying on assumption
- Vault order callback path (`afterSwap`) updates annualized interest and lock checks.
- Subsequent share-based withdraw authority depends on resulting accounting.

### Influence chain
`public taker controls swap params` -> `deltaFt/deltaXt computed` -> `swapTrigger.afterSwap` -> `vault accounting changed` -> `future maxWithdraw/totalAssets effects`

### Evidence required later
1. Enumerate all production order config pathways that can set/change `swapTrigger`.
2. Verify callback sequencing vs rebalance settlement assumptions under edge timing.
3. Quantify whether callback-induced accounting shifts can alter entitlement boundaries beyond pro-rata ownership.

---

## Candidate C-4B-04 — GT flashRepay callback ownership scope vs callback-executed strategy assumptions

### Assumption
Because only owner/delegate can call `flashRepay`, caller-controlled callback execution cannot violate repayment/authorization invariants.

### Code enforcing assumption
- Entry modifier `isOwnerOrDelegate(id, msg.sender)`.
- Maturity gate + mandatory final `repayToken.safeTransferFrom(msg.sender, marketAddr(), finalRepayAmt)`.

### Code relying on assumption
- Loan-state update/collateral-removal before callback is safe because repayment must finalize afterward.

### Influence chain
`position owner/delegate` -> `flashRepay` -> `loan update + collateral out` -> `caller callback executes` -> `repay token pulled to market`

### Evidence required later
1. Transaction-atomicity analysis for every branch where callback reverts/partially executes.
2. Validation that no external side effect can persist if final repay pull fails.
3. Cross-contract call graph to ensure callback cannot re-enter alternate authority path that reuses intermediate state unsafely.

---

## Candidate C-4B-05 — Router transient callback-address trust handoff assumptions

### Assumption
Transient callback sender slot always corresponds to exactly one intended callback counterparty for the active flow branch.

### Code enforcing assumption
- Router sets `T_CALLBACK_ADDRESS_STORE` immediately before flash-invoking market/GT paths.
- `onlyCallbackAddress` compares `_msgSender()` then clears slot.

### Code relying on assumption
- `executeOperation(...)` handlers proceed to swaps/rollover/repay operations assuming callback source authenticity.

### Influence chain
`router user callbackData` -> `router sets expected callback sender` -> `external flash flow` -> `callback into router` -> `onlyCallbackAddress` gate -> `asset/accounting operations`

### Evidence required later
1. Full branch audit for all set/clear sequences of transient callback slots and caller slot.
2. Ensure no path allows stale or overwritten callback sender assumptions before handler execution.
3. Validate nested/sequence behavior when multiple callback-capable flows are composed in one transaction.

---

## Candidate C-4B-06 — Whitelist manager trust transitivity

### Assumption
Whitelisted MARKET/ADAPTER/POOL/CALLBACK components preserve all higher-layer authorization assumptions.

### Code enforcing assumption
- `WithWhitelistCheck._checkWhitelisted(target,module)`.

### Code relying on assumption
- Router market/adapters acceptance.
- Vault market/pool acceptance.
- Any callback or external component admitted via whitelist modules.

### Influence chain
`governance/ops choose whitelist` -> `runtime checks pass` -> `trusted component gets execution authority` -> `component influences accounting/asset transfers`

### Evidence required later
1. Live whitelist inventory for production A/B surfaces.
2. Privilege model for whitelist updates (who can list/delist and through what controls).
3. Consistency check: module scoping matches actual privilege of each admitted component.

