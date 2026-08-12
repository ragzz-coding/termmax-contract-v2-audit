# Stage 4B — Trusted-Component Matrix

## Scope
Authority/trust matrix for Stage 4A high-value boundaries. This is not a vulnerability report.

| Component | Trusted by | Can caller influence it? | Can it mutate accounting? | Can it move assets? | Authorization mechanism |
|---|---|---|---|---|---|
| `TermMaxVaultV2` | Vault LPs and protocol governance | Yes (public deposit/withdraw params, share approvals) | Yes (`_totalFt`, share supply interactions via delegated manager) | Yes (vault asset/pool exits) | ERC4626 ownership/allowance; role checks for admin paths |
| `ORDER_MANAGER_SINGLETON` (via vault delegatecall) | Vault contract | Indirectly through vault-exposed parameters only | Yes (principal/interest/maturity/badDebt mappings) | Yes (pool/order/asset moves in delegated routines) | `onlyProxy` + vault prechecks + order whitelist/mapping checks |
| `TermMaxRouterV2` | End users for orchestration | Yes (swap paths, callback data, recipients, amounts) | Yes (flow-level balance/accounting decisions) | Yes (holds and transfers in-flight tokens) | `nonReentrant`, `whenNotPaused`, market/adapter whitelist checks |
| Whitelisted adapter (delegatecalled by router) | Router (when admitted by whitelist manager) | User proposes adapter + calldata; whitelist decides admission | Potentially (via router-context writes during delegatecall) | Yes (executes swaps and token ops in router context) | `_checkAdapterWhitelist` / whitelist manager module checks |
| `TermMaxOrderV2` | Market/vault makers + swap users | Yes (public swap inputs) | Yes (reserves/rebalance state) | Yes (swap outputs, liquidity removal, redemption) | `onlyOpen`, token pair checks, owner-only for admin liquidity functions |
| `swapTrigger` callback target | Order contract | Config-influenced (not set at swap-time by taker) | Yes for callback implementation (e.g., vault accounting path) | Indirectly through post-callback order/vault flows | Order configuration authority (`onlyOwner` / factory-created defaults) |
| `AbstractGearingTokenV2` | GT holders and market owner | Yes for owned/delegated position parameters | Yes (`loanMapping`, debt/collateral state) | Yes (collateral transfer + repay token pull) | `isOwnerOrDelegate`, maturity checks, token transferFrom repayment enforcement |
| `IFlashRepayer(msg.sender)` in GT flow | GT contract (for callback completion) | Yes (caller chooses callback contract by being caller) | No direct GT storage write permission | Yes via callback strategy and token approvals/transfers | Entry authorization already constrained to position owner/delegate |
| `TermMaxRouterV2.executeOperation` callback handlers | Market/GT flash callback callers | Payload is often user-originated from parent call | Yes (flow progression, rollover bookkeeping via transient values) | Yes (swap/repay/transfer in callback continuation) | `onlyCallbackAddress` transient callback sender check |
| `WithWhitelistCheck.whitelistManager` | Router/Vault contracts using it | Not by unprivileged users directly | Indirectly (controls trusted component set) | Indirectly (admits contracts that can move assets) | `isWhitelisted(target,module)` checks |

## Boundary-focused interpretation

### 1) Vault -> OrderManager delegatecall
- Trust anchor: immutable singleton target + vault gating + manager `onlyProxy`.
- Authority concentration: high (vault accounting + asset movement hooks in one delegated component).

### 2) Router -> adapter delegatecall
- Trust anchor: adapter whitelist.
- Caller influence remains high on calldata/path even when target set is constrained.

### 3) Order swap -> swapTrigger callback
- Trust anchor: callback target configuration integrity (owner/factory path), not swap taker.
- Public users can shape callback inputs via swap deltas.

### 4) GT flashRepay -> IFlashRepayer callback
- Trust anchor: position ownership/delegation requirement at entry.
- Callback receiver is intentionally caller-controlled within owned-position boundary.

### 5) Router executeOperation callbacks
- Trust anchor: transient callback-address gate.
- Critical that the expected sender slot is set/cleared correctly across flow branches.

