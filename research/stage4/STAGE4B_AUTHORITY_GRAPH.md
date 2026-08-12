# Stage 4B — Authority Graph Only

## Scope guard
- Stage 4A inputs used:
  - `research/stage4/STAGE4A_MONEY_FLOW_MAP.md`
  - `research/stage4/STAGE4A_AUTHORITY_TABLES.md`
  - `research/stage4/stage4a_inventory.json`
- This file performs **authority/privilege analysis only**.
- No PoC, no exploit testing, no vulnerability verdicts.

---

## Method
For each boundary:
1. Entry point and caller requirements
2. Untrusted input and first security-sensitive use
3. Authorization checks actually executed
4. Delegatecall/callback trust handoff
5. Reachable storage/accounting/asset authority
6. Authority chain (caller -> transfer)

---

## Boundary 1 — `TermMaxVaultV2 -> ORDER_MANAGER_SINGLETON.delegatecall(...)`

### A) Entry point
- Contract: `TermMaxVaultV2`
- Sensitive dispatcher: `_delegateCall(bytes)` (internal)
- Delegate target: immutable `ORDER_MANAGER_SINGLETON` set in constructor
- External entry functions that invoke `_delegateCall`:
  - `_deposit`, `_withdraw`, `withdrawFts`, `dealBadDebt`, `afterSwap`, governance setters using accruedInterest/pool ops
- Visibility/modifiers:
  - public/external wrappers include `nonReentrant`, ownership/allowance checks, role checks depending on function

### B) User control
Unprivileged users can control (depending on entry):
- `assets/shares/receiver/owner/order/recipient/collateral/badDebtAmt` through vault ERC4626 and helper functions
- `deltaFt/deltaXt/reserves` indirectly via order swaps into `afterSwap`
- first sensitive use:
  - parameters are ABI-encoded into delegated `IOrderManagerV2.*` calls
  - delegated code mutates vault storage directly

### C) Authorization
- Primary boundary checks occur in vault before delegatecall:
  - share ownership/allowance (`_spendAllowance`) for withdraw-like paths
  - role checks (`onlyCuratorRole`, `onlyGuardianRole`, `onlyOwner`) for admin flows
  - order membership checks happen inside delegated manager (`_checkOrder`)
- Delegated functions themselves are guarded with `onlyProxy` (from `OnlyProxyCall`), which requires execution context address != singleton address.

### D) Delegatecall analysis
1. Target-selection: immutable constructor param (`ORDER_MANAGER_SINGLETON`)
2. Target controller: deploy-time/admin governance (not per-call user parameter)
3. Configurability: not user-configurable at runtime from these paths
4. Calldata control: attacker controls parameters of exposed vault functions; vault constructs delegated payload
5. Writable storage (vault slots via delegate context):
   - `_totalFt`, `_accretingPrincipal`, `_annualizedInterest`, `_performanceFee`
   - `_maturityToInterest`, `_maturityMapping`, `_orderMaturityMapping`, `_badDebtMapping`, `_pool`
6. Reachable accounting:
   - share backing via `totalAssets()` preview path
   - order interest and lock checks (`_checkLockedFt`, `_checkApy`)
7. Reachable assets:
   - vault asset in wallet/pool (`_depositToPoolOrNot`, `_withdrawFromPoolOrNot`)
   - FT withdrawals from whitelisted/known orders
   - collateral transfer in `dealBadDebt`
8. Additional external calls reachable from delegated code:
   - `IERC4626.deposit/withdraw/redeem`
   - `ITermMaxOrderV2` methods
   - `ITermMaxMarket.mint`
9. Post-delegate asset transfer authority:
   - inherited from calling vault function’s ownership/allowance checks + manager internal order checks

### E) Authority chain
`unprivileged user` -> `vault external fn` -> `owner/allowance/role gate` -> `_delegateCall` -> `OrderManagerV2 state mutation in vault storage` -> `withdraw/move pool/order assets` -> `recipient`

### F) Asset authority summary
- User-derived authority: share ownership/allowance for withdraw-like exits
- Protocol-derived authority: order whitelist/mapping and maturity accounting in delegated manager
- Trusted component granting authority: immutable OrderManager singleton logic

---

## Boundary 2 — `TermMaxRouterV2 -> adapter.delegatecall(...)`

### A) Entry point
- Contract: `TermMaxRouterV2`
- Entry function family: `swapTokens`, leverage/borrow/repay/rollover flows that call `_executeSwapUnits`
- Sensitive call: `(success, ret) = units[i].adapter.delegatecall(dataToSwap)`
- Modifiers: `nonReentrant`, `whenNotPaused`, plus flow-specific `onlyWhitelisted(market)` and path checks

### B) User control
User controls, via `SwapPath/SwapUnit`:
- `adapter`, `tokenIn`, `tokenOut`, `swapData`, `recipient`, `inputAmount`, sequencing, `useBalanceOnchain`
- first sensitive use:
  - `adapter` validated by `_checkAdapterWhitelist`
  - then delegatecalled with user-supplied swap payload

### C) Authorization
- `adapter` authorization is whitelist-based (`_checkWhitelisted(adapter, ADAPTER module)`)
- `market` authorization for several entry flows is whitelist-based (`onlyWhitelisted(address(market))`)
- no per-user role requirement for swap entry itself (intended public router behavior)

### D) Delegatecall analysis
1. Target-selection: per swap unit (`units[i].adapter`)
2. Target control: user proposes; protocol whitelist decides admissibility
3. Target mutability: depends on whitelist manager governance, not caller
4. Calldata control: user controls `swapData` and token route fields
5. Router storage potentially writable by delegated adapter code:
   - any router storage slot under delegate context (including transient-storage interactions inside same tx)
   - token allowances and balances affected via router address context
6. Reachable accounting:
   - route-level input/output amount propagation (`inputAmt = abi.decode(returnData)`)
   - downstream repay/borrow calculations in same flow
7. Reachable assets:
   - tokens held by router for in-flight operation
   - final transfer to recipient/user occurs after delegatecall-returned amounts
8. Further external calls by adapter code: yes (DEXes/vault adapters/protocols), executed as router context
9. Post-call asset path:
   - router continues flow and transfers outputs/residuals (`safeTransfer`) to configured recipient/caller

### E) Authority chain
`unprivileged caller` -> `router entry` -> `path checks + adapter whitelist` -> `adapter delegatecall with caller-supplied route data` -> `router-context token/accounting effects` -> `router output transfer`

### F) Asset authority summary
- User-derived authority: route composition and calldata
- Protocol-derived authority: whitelist admits trusted adapters/markets
- Trusted component granting authority: whitelist manager + adapter implementation correctness assumptions

---

## Boundary 3 — `TermMaxOrderV2.swap* -> swapTrigger.afterSwap(...)`

### A) Entry point
- Contract: `TermMaxOrderV2`
- Functions:
  - `swapExactTokenToToken(...)`
  - `swapTokenToExactToken(...)`
- Visibility/modifiers: `external`, `nonReentrant`, `onlyOpen`, deadline checks

### B) User control
User controls:
- token direction, amounts, min/max limits, deadline, recipient
- first sensitive use:
  - determines branch-specific reserve deltas (`deltaFt`, `deltaXt`)
  - if callback configured, these deltas are passed to `swapTrigger.afterSwap(...)`

### C) Authorization
- Swap caller is intentionally unprivileged (public trading surface)
- hard checks:
  - `onlyOpen` (`block.timestamp < orderExpiryTimestamp` + not paused)
  - token pair admissibility (`CantNotSwapToken`, etc.)
- callback receiver authorization is configuration-based:
  - `swapTrigger` stored in `_orderConfig`
  - for vault-created orders, manager sets `swapTrigger = address(this)` (vault delegate context)

### D) Callback analysis
1. Initiator: order swap function
2. Receiver: configured `swapTrigger`
3. Receiver attacker-controlled?
   - not directly at swap-time; depends on prior order configuration rights
4. Callback timing: invoked before tokenIn transfer and rebalance finalization
5. Temporary non-finalized state:
   - deltas computed; token transfers/rebalance not fully settled yet
6. Recursive callable surface:
   - constrained by `nonReentrant` on order; external callback can call other protocol contracts unless blocked there
7. Authentication in callback target:
   - vault `afterSwap` delegates to manager `afterSwap` guarded by `onlyProxy` and `_checkOrder(msg.sender)` mapping
8. Callback data controllability:
   - delta/reserve values are swap-result dependent; attacker influences via trade direction/size
9. Accounting influence:
   - in vault path, callback updates `_totalFt`, `_annualizedInterest`, maturity buckets
10. Asset-transfer influence afterward:
   - subsequent rebalancing may mint/burn/withdraw and transfer outputs

### E) Authority chain
`public swap caller` -> `order swap input params` -> `order checks` -> `swapTrigger.afterSwap(deltas)` -> `vault/manager accounting updates` -> `order rebalance + transfers` -> `recipient`

### F) Asset authority summary
- User-derived authority: swap amounts/direction/timing influence callback inputs
- Protocol-derived authority: callback target and its internal order-auth checks
- Trusted component: order configuration integrity + vault manager order mapping

---

## Boundary 4 — `AbstractGearingTokenV2._flashRepay -> IFlashRepayer.executeOperation(...)`

### A) Entry point
- Contract: `AbstractGearingTokenV2`
- External entry:
  - `flashRepay(id, byDebtToken, callbackData)`
  - `flashRepay(id, repayAmt, byDebtToken, removedCollateral, callbackData)`
- Visibility/modifiers: `external`, `nonReentrant`, `isOwnerOrDelegate(id, msg.sender)`

### B) User control
Caller controls:
- `id`, `repayAmt` (in overload), `byDebtToken`, `removedCollateral`, `callbackData`
- and **is itself callback receiver** (`IFlashRepayer(msg.sender)`)
- first sensitive use:
  - loan repayment state updated
  - collateral transferred to `msg.sender`
  - callback invoked to source repay tokens

### C) Authorization
- strict ownership/delegate gate for target GT id
- maturity gate (`GtIsExpired`) rejects expired active-loan flow
- post-callback repayment enforced by `repayToken.safeTransferFrom(msg.sender, marketAddr(), finalRepayAmt)`

### D) Callback analysis
1. Initiator: GT contract `_flashRepay`
2. Receiver: `msg.sender` (position owner/delegate caller)
3. Receiver attacker-controlled: yes, by design (position owner flow)
4. Callback timing: after collateral is transferred out, before repayment pull-in
5. Temporary state:
   - debt/collateral mapping already adjusted for requested repay/remove branch
   - repayment not yet settled until callback returns + transferFrom succeeds
6. Recursive surface:
   - callback can call other contracts; GT has `nonReentrant` for same contract entry
7. Authentication:
   - authorization anchored at entry (`isOwnerOrDelegate`) not callback receiver trust
8. Callback data control: full caller control (`callbackData`)
9. Accounting influence:
   - callback itself does not directly write GT storage, but can orchestrate token sourcing
10. Asset-transfer influence:
   - success path requires token pull back to market; failure reverts transaction path

### E) Authority chain
`gt owner/delegate` -> `flashRepay` -> `ownership + maturity checks` -> `loan state update + collateral transfer to caller` -> `caller callback executes strategy` -> `GT pulls repay token to market`

### F) Asset authority summary
- User-derived authority: only over positions they control
- Protocol-derived authority: final repayment pull requirement and debt accounting rules
- Trusted component: callback counterparty is the authorized caller itself

---

## Boundary 5 — `TermMaxRouterV2.executeOperation(...)` callback handlers

### A) Entry point
- Contract: `TermMaxRouterV2`
- Functions:
  - `executeOperation(address, IERC20, uint256, bytes)` (market flash callback form)
  - `executeOperation(IERC20 repayToken, uint128 repayAmt, address, bytes removedCollateralData, bytes callbackData)` (GT flash callback form)
- Visibility/modifier: `external` + `onlyCallbackAddress`

### B) User control
Indirectly user-controlled via parent router calls:
- callback payload data, path units, rollover options, recipients
- first sensitive use:
  - callback function decodes data and executes swap paths / rollover logic

### C) Authorization
- `onlyCallbackAddress` compares `msg.sender` against transient storage slot `T_CALLBACK_ADDRESS_STORE`
- slot is set immediately before calling market/GT flash function and cleared on check
- if mismatch -> revert `CallbackAddressNotMatch`

### D) Callback analysis
1. Initiator: market/GT contracts in flash flow
2. Receiver: router callback handlers
3. Receiver attacker-controlled: no (router fixed), but payload often caller-provided
4. Callback timing: mid-flow before final asset settlement
5. Temporary state:
   - router may hold in-flight assets and transient expected callback address/caller ids
6. Recursive surface:
   - callback executes `_executeSwapUnits` (adapter delegatecall path) and rollover subroutines
7. Authentication:
   - single callback-address check; assumes set slot accurately represents current expected counterparty
8. Callback data control:
   - user-provided data decoded into options and swap paths
9. Accounting influence:
   - affects router flow state/output amounts and downstream GT/market interactions
10. Asset-transfer influence:
   - callback outcome drives final repay, borrow, rollover, and output transfer

### E) Authority chain
`router user` -> `router flash/rollover entry` -> `router sets expected callback address (transient)` -> `market/gt callback into router` -> `onlyCallbackAddress gate` -> `swap/delegatecall/repay logic` -> `final output/residual transfer`

### F) Asset authority summary
- User-derived authority: callback payload and swap paths
- Protocol-derived authority: callback sender check bound to transient slot set by router
- Trusted component: market/GT callback caller identity and router’s transient-slot discipline

---

## Cross-boundary asset authority mapping (G)

### Debt tokens (USDC/RLUSD-like)
- Move authority sources:
  - market burn/redeem rules
  - vault share withdrawal rules
  - GT repay transfer-to-market rules
  - router post-swap transfer logic
- Authorization provenance:
  - user ownership (shares/GT ownership)
  - protocol state (maturity/open/whitelist/order mapping)
  - trusted components (delegatecalled manager, whitelisted adapters)

### Collateral tokens
- Move authority sources:
  - GT collateral transfer/removal/liquidation/delivery
  - vault dealBadDebt branch
  - router flash/rollover callbacks
- Authorization provenance:
  - GT owner/delegate rights + LTV/maturity checks
  - vault share burn + badDebt mapping

### FT / XT
- Move authority sources:
  - market mint/burn/redeem
  - order swaps/rebalance/liquidity flows
  - vault withdrawFts
- Authorization provenance:
  - token ownership/allowance
  - order ownership for admin liquidity ops
  - callback-triggered accounting pathways for vault-owned orders

---

## Prioritization (J) — authority-boundary ranking only

Ranking criteria used: unprivileged reachability, attacker control, accounting authority, asset-transfer authority, callback/reentrancy exposure, delegatecall/storage exposure, multiplicative blast radius.

1. **Router -> adapter delegatecall**
   - Public reachability + caller-provided route/calldata + delegatecall in router context + cross-market multiplicative usage.
2. **Vault -> OrderManager delegatecall**
   - Delegatecall into vault accounting/asset authority storage; central for share-backed asset movement.
3. **Order swap -> swapTrigger.afterSwap**
   - Public swap input influences callback deltas that feed vault accounting path when vault-owned.
4. **Router executeOperation callbacks**
   - Callback sender gate exists, but payload-driven mid-flow orchestration touches swaps/repay/rollover paths.
5. **GT flashRepay callback**
   - Stronger owner/delegate gate narrows unprivileged reach; still a key authority handoff for controlled positions.

---

## Explicit handoff points (where authority changes hands)

1. **Whitelist handoff:** router accepts user adapter choice only if whitelist says trusted.
2. **Delegatecall handoff:** caller-authorized vault/router functions hand execution authority to delegated code in caller storage context.
3. **Callback handoff:** protocol contract yields temporary control to callback receiver before final settlement.
4. **Ownership handoff:** GT/vault/token ownership+allowance checks transform caller rights into asset-move rights.

