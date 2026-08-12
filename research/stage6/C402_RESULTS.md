# C-4B-02 Results

## Live probes (2026-08-12, Tenderly public mainnet)

| Probe | Target | Result |
|---|---|---|
| `ORDER_MANAGER_SINGLETON()` | TermMax-USDC-Vault-V2 `0xf488…9317` | `0xAEc65F8F…4b41` (OrderManagerA) |
| `ORDER_MANAGER_SINGLETON()` | TMKR-RLUSD `0x7a84…d68` | `0xAEc65F8F…4b41` |
| `getVersion()` | both priority vaults | `"2.0.0"` |
| `totalAssets()` | USDC vault | `3,347,686,357,610` (~3.35M USDC units) |
| `totalAssets()` | TMKR-RLUSD | ~2.07e25 RLUSD units (~20.7M) |
| Direct `OrderManagerA.afterSwap` | OM singleton | revert `OnlyCallableThroughProxy()` `0x0bcd1474` |
| `Vault.afterSwap` as EOA `0x…01` | USDC vault | revert `UnauthorizedOrder(0x…01)` `0x10dacb5d` |
| OM A runtime code | bytecode | contains `afterSwap` selector `0x7f98f3c5` and `365 days` (`0x01e13380`) |

## Static reconstruction artifacts

- Model: `research/stage6/C402_MODEL.md`
- Kill attempt: `research/stage6/C402_KILL_ATTEMPT.md`
- Source refs: `TermMaxVaultV2.sol`, `OrderManagerV2.sol`, `OnlyProxyCall.sol`, `TermMaxOrderV2.sol`

## Prior fork evidence reused (not re-executed)

| Suite | Location | Finding |
|---|---|---|
| H-01 afterSwap interest | `local/stage3/test/H01_AfterSwapInterest.t.sol` | 4/4 pass; annualizedInterest amplifies near maturity; withdrawable deltas pro-rata; no attacker-only rights; no profitable extraction on USDC A-path |

## PoC status

**Not built.** Kill criteria met without a surviving unauthorized extraction path. Building a PoC would only restate H-01's already-negative economic result.

## Integrity

- No submodule changes
- No production transactions
- Research-only under `research/stage6/`
