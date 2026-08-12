# C-4B-01 Model — Router adapter whitelist vs delegatecall reach

## Scope
- Candidate: **C-4B-01 only**
- Boundary: `TermMaxRouterV2._executeSwapUnits` -> `units[i].adapter.delegatecall(dataToSwap)`
- No analysis of other candidates in this stage.

## Production deployment mapping (Ethereum mainnet)
- Router V2 proxy: `0x324596C1682a5675008f6e58F9C4E0A894b079c7`
- Router V2 implementation (EIP-1967 slot read): `0xc98a609d29f0c0e4a66f6e6f1af422c1138d378c`
- Whitelist manager: `0xB84f2a39b271D92586c61232a73ee1F7adFBf317`
- Source evidence files:
  - `deployments/eth-mainnet/eth-mainnet-core-v2.json`
  - `deployments/eth-mainnet/all-adapters.json`
  - `research/stage5/_c401_live_adapter_map.json` (on-chain `isWhitelisted(..., ADAPTER)` checks)

## Production-whitelisted adapter set observed
From deployment manifests + on-chain whitelist checks:
- `termMaxSwapAdapter` `0xd8a90e69...`
- `erc4626VaultAdapterV2` `0xf03f14d1...`
- `lifiSwapAdapter` `0x4eBA5ebC...`
- `odosV2AdapterV2` `0x7a9d0382...`
- `okxSwapAdapter` `0x8fE56ef6...`
- `ondoSwapAdapter` `0xfaa4cBa1...`
- `oneInchSwapAdapter` `0x06035214...`
- `pancakeSmartAdapter` `0x043516D0...`
- `pendleSwapV3AdapterV2` `0xfaF7D0EE...`
- `terminalVaultAdapter` `0xCe02a033...`

## Authority chain reconstructed
`unprivileged caller`
-> `RouterV2.swapTokens(paths)`
-> caller controls `SwapUnit{adapter, tokenIn, tokenOut, swapData}`
-> router checks `adapter` whitelist only
-> router performs `adapter.delegatecall(dataToSwap)` in **router storage/token context**
-> adapter can execute external calls and approvals as router
-> router continues and settles transfers

## Exact safety invariant for this boundary
For the boundary to be safe:

> A user-supplied swap path must not allow a whitelisted adapter, when executed via router delegatecall, to grant or exercise token authority beyond intended bounded swap semantics for the selected input path.

Concretely:
1. Delegatecalled adapter must not accept untrusted external call targets that execute arbitrary router-context calls.
2. Delegatecalled adapter must not accept untrusted spender targets for approvals in router context.
3. Any token movement must remain constrained to intended swap accounting and recipient semantics.

## Static kill attempt result
Static source review did **not** kill the candidate.

Key surviving mismatch (production-whitelisted adapter):
- `OkxSwapAdapter._swap(...)` decodes user-controlled `(router, okxApproveAddress, data)` from `swapData`.
- It then executes:
  - `tokenIn.safeApprove(okxApproveAddress, amount)`
  - `router.call(data)`
- Both spender and call target are caller-controlled values, while code runs under router delegatecall context.

This is a direct authority mismatch against the invariant above and warranted controlled local validation.
