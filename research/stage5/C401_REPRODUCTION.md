# C-4B-01 Reproduction Instructions (Local Fork Only)

**Do not run against live mainnet or public testnet.** Use a local mainnet fork only.

## Prerequisites
- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Public Ethereum RPC endpoint (read-only fork source)

## Files
- PoC test: `local/stage5/test/C401_RouterAdapter.t.sol`
- Foundry config: `local/stage5/foundry.toml`

## Run
```bash
cd local/stage5
forge test --match-test test_C401_unprivilegedCanUseOkxAdapterDataToDrainRouterHeldUSDC -vv
```

## Expected result
```
[PASS] test_C401_unprivilegedCanUseOkxAdapterDataToDrainRouterHeldUSDC()
```

## What the test demonstrates
1. Fork mainnet at block `25_730_000`.
2. Seed `500,000 USDC` onto Router V2 (`0x324596C1682a5675008f6e58F9C4E0A894b079c7`) to simulate router-held balance.
3. Unprivileged attacker calls public `swapTokens` using production-whitelisted OkxSwapAdapter (`0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63`).
4. Attacker-controlled `swapData` sets approval spender and external call target.
5. Router delegatecalls adapter; adapter approves and calls attacker target as Router.
6. Attacker receives `500,000 USDC`; Router balance goes to `0`.

## Production addresses (Ethereum mainnet)
| Component | Address |
|---|---|
| Router V2 proxy | `0x324596C1682a5675008f6e58F9C4E0A894b079c7` |
| OkxSwapAdapter | `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63` |
| WhitelistManager | `0xB84f2a39b271D92586c61232a73ee1F7adFBf317` |
| USDC | `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48` |

## Vulnerable code path
- Router: `TermMaxRouterV2._executeSwapUnits` → `units[i].adapter.delegatecall(dataToSwap)`
- Adapter: `OkxSwapAdapter._swap` decodes user `swapData` as `(router, okxApproveAddress, data)` and executes `safeApprove` + `router.call(data)` in router context.

## Integrity note
The official `termmax-contract-v2` submodule was not modified for this validation.
