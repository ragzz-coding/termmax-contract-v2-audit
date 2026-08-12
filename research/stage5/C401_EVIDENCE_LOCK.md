# C401 Evidence Lock (C-4B-01)

## Scope lock
- This document preserves evidence for C-4B-01 only.
- No new exploitation or expansion performed in this stage.
- No production interaction beyond read-only deployment/whitelist verification previously recorded.

---

## Canonical evidence chain

### 1) Exact vulnerable router function
- `TermMaxRouterV2._executeSwapUnits(address recipient, uint256 inputAmt, SwapUnit[] memory units)`
- Called by public `swapTokens(...)` and several router flows.

### 2) Exact delegatecall site
- In `_executeSwapUnits`:
  - `(bool success, bytes memory returnData) = units[i].adapter.delegatecall(dataToSwap);`

### 3) Exact production Router V2 deployment
- Proxy: `0x324596C1682a5675008f6e58F9C4E0A894b079c7`
- Implementation slot resolved to: `0xc98a609d29f0c0e4a66f6e6f1af422c1138d378c`
- Evidence: `research/stage5/_c401_live_adapter_map.json`, Stage5 model notes.

### 4) Exact production-whitelisted OkxSwapAdapter deployment
- Adapter: `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63`
- ADAPTER whitelist check: `true`
- Evidence: `research/stage5/_c401_live_adapter_map.json`.

### 5) Exact adapter function
- `OkxSwapAdapter._swap(address recipient, IERC20 tokenIn, IERC20 tokenOut, uint256 amount, bytes memory swapData)`

### 6) Exact user-controlled parameters
- From `SwapUnit` path input:
  - `adapter`, `tokenIn`, `tokenOut`, `swapData`
- In `OkxSwapAdapter._swap`, decoded from user-provided `swapData`:
  - `(address router, address okxApproveAddress, bytes memory data)`

### 7) Exact point where external call target becomes attacker-controlled
- `OkxSwapAdapter._swap` line equivalent:
  - `(bool success, bytes memory returnData) = router.call(data);`
- Here `router` is decoded from attacker-controlled `swapData`.

### 8) Exact point where approval target becomes attacker-controlled
- `OkxSwapAdapter._swap` line equivalent:
  - `IERC20(tokenIn).safeApprove(okxApproveAddress, amount);`
- `okxApproveAddress` is decoded from attacker-controlled `swapData`.

### 9) Why delegatecall changes the security boundary
- Router executes adapter via `delegatecall`, so adapter logic runs in **router execution context**.
- Consequences:
  - approvals are issued by router address,
  - external calls are made as router,
  - router-held balances/allowances are directly affected.

### 10) Exact router-held asset affected in validated PoC
- USDC at router address (`0xA0b8...` balance on router proxy).
- PoC measured transfer of `500,000 USDC` from router-held balance to attacker on local fork.

### 11) Exact authorization / ownership invariant violated
- Invariant expected for safe adapter boundary:
  - user-supplied swap paths must not grant arbitrary token-approval/call authority over router-held assets beyond bounded swap semantics.
- Violation demonstrated:
  - unprivileged caller uses whitelisted adapter path to set approval target and call target, resulting in unauthorized transfer of router-held USDC.

### 12) Why attacker is unprivileged
- Entry path uses public `RouterV2.swapTokens`.
- No owner/role privilege required for caller.
- Required condition is only selecting an adapter that passes whitelist check (which production adapter does).

### 13) Existing local-fork PoC result (no expansion)
- File: `local/stage5/test/C401_RouterAdapter.t.sol`
- Result: pass
- Demonstrated before/after:
  - Router USDC: `500,000 -> 0`
  - Attacker USDC: `0 -> 500,000`

### 14) FACT vs INFERENCE vs ASSUMPTION

#### FACT
- Router delegatecalls adapter in `_executeSwapUnits`.
- Okx adapter decodes user-controlled `(router, okxApproveAddress, data)`.
- Okx adapter uses decoded values in `safeApprove` and `call`.
- Okx adapter is production-whitelisted in ADAPTER module.
- Local-fork PoC demonstrates unauthorized router-held USDC transfer via unprivileged caller path.

#### INFERENCE
- The delegatecall boundary allows approved adapters to act with router token authority; therefore adapter parameter trust becomes a critical security boundary.
- If router ever holds user/protocol funds during normal operation (in-motion/stranded/residual), this primitive can impact real assets.

#### ASSUMPTION
- Real-world router-held balances with economic significance exist at exploit time.
- Production operational patterns do not otherwise prevent user entry into the demonstrated path.

### 15) Immunefi scope / impact check against Stage1 records
- Stage1 `BOUNTY_SCOPE.md` (verified):
  - smart contract in-scope impact includes direct theft of user funds.
  - local-fork-only testing requirement satisfied.
- Conservative statement for this finding:
  - Demonstrated impact is direct theft of **router-held USDC** in local-fork reproduction.
  - Maximum real-world severity depends on whether such router-held balances correspond to user/protocol funds in production operations.

---

## Evidence references
- `research/stage5/C401_MODEL.md`
- `research/stage5/C401_RESULTS.md`
- `research/stage5/C401_VERDICT.md`
- `research/stage5/_c401_live_adapter_map.json`
- `local/stage5/test/C401_RouterAdapter.t.sol`
- `research/stage1/BOUNTY_SCOPE.md`
