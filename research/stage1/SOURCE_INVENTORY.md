# Stage 1 — Source Inventory (architectural only)

**No vulnerability analysis.** Inventory of the official submodule at HEAD `e314f3f849577dfecd4614f148c4df81fdf8c72d`.

Counts are approximate filesystem counts from the clean checkout (Solidity files may include mocks/tests under `contracts/`).

---

## 1. Top-level layout

| Path | Role |
| --- | --- |
| `contracts/` | Solidity sources (v1 + v2 + shared interfaces/mocks) |
| `test/` | Foundry tests (unit, integration, invariant, mainnet-fork, oracle, pool, tokenomics) |
| `script/` | Deploy / utility Foundry scripts |
| `deployments/` | Per-network deployment JSON/ENV records |
| `broadcast/` | Foundry broadcast logs from past deploys |
| `abi_typescript/` | Generated/exported ABIs for TS consumers |
| `env/` + `env.example` | Environment templates for RPC/fork tests |
| `foundry.toml` | Foundry + Soldeer config |
| `remappings.txt` | Import remappings |
| `soldeer.lock` | Locked Soldeer dependencies |
| `package.json` / `package-lock.json` | npm tooling (Prettier / TS), not Hardhat |
| `README.md`, `CHANGELOG.md`, `V2_CHANGES.md`, `SCRIPT_USAGE.md` | Docs |
| `Termmax White Paper.pdf` | Protocol paper |
| `.github/workflows/test.yml` | CI |

**Toolchain signal:** Foundry + Soldeer primary; npm only for formatting/TS helpers. No Hardhat config observed.

---

## 2. Solidity counts (approx.)

| Area | `*.sol` count |
| --- | --- |
| `contracts/` total | 215 |
| `contracts/v1/` | 76 |
| `contracts/v2/` | 128 |
| `contracts/interfaces/` | 10 |
| `contracts/mocks/` | 1 |
| `test/` | 76 |
| `script/` | 35 |
| Tracked files in git HEAD | 666 |
| Deployment files | ~100 |
| Broadcast files | ~162 |

---

## 3. Configuration

| File | Notes |
| --- | --- |
| `foundry.toml` | `src=contracts`, `libs=["dependencies"]`, `evmVersion=cancun`, `viaIR=true`, optimizer 200 runs, `ffi=true`, Soldeer deps |
| Soldeer deps | forge-std 1.9.6, OZ 5.2.0 (+ upgradeable), Chainlink, Uniswap V3, Pendle, MetaMorpho |
| Solidity pragma (core V2) | `^0.8.27` (e.g. Market/Order); build used Solc **0.8.35** |
| `remappings.txt` | Maps `@openzeppelin`, `@pendle`, `@uniswap`, `@chainlink`, `@morpho`, `forge-std` into `dependencies/` |
| `package.json` | `packageManager: npm@10.9.2`; prettier + prettier-plugin-solidity + typescript |
| No `hardhat.config.*` | — |
| No `pnpm-lock.yaml` / `yarn.lock` | npm lockfile only |

---

## 4. Contracts — V2 core architecture

### Markets / orders / versions

| Component | Path |
| --- | --- |
| TermMaxMarketV2 | `contracts/v2/TermMaxMarketV2.sol` |
| ITermMaxMarketV2 | `contracts/v2/ITermMaxMarketV2.sol` |
| TermMaxOrderV2 | `contracts/v2/TermMaxOrderV2.sol` |
| ITermMaxOrderV2 | `contracts/v2/ITermMaxOrderV2.sol` |
| VersionV2 / VersionV2_0_1 | `contracts/v2/VersionV2.sol`, `VersionV2_0_1.sol` |
| Storage | `contracts/v2/storage/TermMaxStorageV2.sol` |

### Factories

| Component | Path |
| --- | --- |
| TermMaxFactoryV2 | `contracts/v2/factory/TermMaxFactoryV2.sol` |
| TermMaxVaultFactoryV2 | `contracts/v2/factory/TermMaxVaultFactoryV2.sol` |
| ITermMaxVaultFactoryV2 | `contracts/v2/factory/ITermMaxVaultFactoryV2.sol` |
| TermMaxPriceFeedFactoryV2 | `contracts/v2/factory/TermMaxPriceFeedFactoryV2.sol` |
| TermMax4626Factory | `contracts/v2/factory/TermMax4626Factory.sol` |

### Vaults / order manager

| Component | Path |
| --- | --- |
| TermMaxVaultV2 | `contracts/v2/vault/TermMaxVaultV2.sol` |
| ITermMaxVaultV2 | `contracts/v2/vault/ITermMaxVaultV2.sol` |
| OrderManagerV2 | `contracts/v2/vault/OrderManagerV2.sol` |
| IOrderManagerV2 | `contracts/v2/vault/IOrderManagerV2.sol` |
| VaultStorageV2 | `contracts/v2/vault/VaultStorageV2.sol` |

### Tokens / gearing / ERC4626 pools

| Component | Path |
| --- | --- |
| AbstractGearingTokenV2 | `contracts/v2/tokens/AbstractGearingTokenV2.sol` |
| GearingTokenWithERC20V2 | `contracts/v2/tokens/GearingTokenWithERC20V2.sol` |
| MintableERC20V2 | `contracts/v2/tokens/MintableERC20V2.sol` |
| StableERC4626ForAave / For4626 / ForVenus / ForCustomize | `contracts/v2/tokens/StableERC4626*.sol` |
| VariableERC4626ForAave | `contracts/v2/tokens/VariableERC4626ForAave.sol` |
| StakingBuffer | `contracts/v2/tokens/StakingBuffer.sol` |
| Interfaces | `IGearingTokenV2.sol`, `IMintableERC20V2.sol`, `IStableERC4626For4626.sol` |

### Router / flash / leverage helpers

| Component | Path |
| --- | --- |
| TermMaxRouterV2 | `contracts/v2/router/TermMaxRouterV2.sol` |
| ITermMaxRouterV2 | `contracts/v2/router/ITermMaxRouterV2.sol` |
| MakerHelper | `contracts/v2/router/MakerHelper.sol` |
| TermMaxViewer | `contracts/v2/router/TermMaxViewer.sol` |
| IERC20SwapAdapter | `contracts/v2/router/IERC20SwapAdapter.sol` |
| Shared flash interfaces | `contracts/interfaces/IFlashLoanReceiver.sol`, `IFlashRepayer.sol` |

> Note: README gas table references `contracts/v2/loader/TermMaxRouterV2.sol`; actual path observed is `contracts/v2/router/TermMaxRouterV2.sol`.

### AMM / curve / libraries

| Component | Path |
| --- | --- |
| ArrayUtilsV2 | `contracts/v2/lib/ArrayUtilsV2.sol` |
| MarketConstantsV2 | `contracts/v2/lib/MarketConstantsV2.sol` |
| TransferUtilsV2 | `contracts/v2/lib/TransferUtilsV2.sol` |
| DelegateAble / OnlyProxyCall / TransactionReentrancyGuard | `contracts/v2/lib/*.sol` |
| V1 curve lib (legacy) | `contracts/v1/lib/TermMaxCurve.sol` |

Order trading / curve configuration lives primarily in `TermMaxOrderV2` (+ V1 `TermMaxOrder` for legacy).

### Liquidation / gearing risk logic

Primarily in gearing token abstracts and market/order flows:

- `contracts/v2/tokens/AbstractGearingTokenV2.sol`
- Related errors/events under `contracts/v2/errors/*`, `contracts/v2/events/*`
- V1 counterparts under `contracts/v1/tokens/AbstractGearingToken.sol`

### Oracle / price feeds / adapters

| Area | Path |
| --- | --- |
| OracleAggregatorV2 / WithSequencer | `contracts/v2/oracle/` |
| Price feeds | `contracts/v2/oracle/priceFeeds/*` (ERC4626, PT, TWAP, Spark linear, caps, converters, USPC, DUSD, …) |
| Chain adapters | `oracle/adapters/{b2,beefy,ondo,pharos,xaue}/` |

### Access control / whitelist

| Component | Path |
| --- | --- |
| AccessManagerV2 | `contracts/v2/access/AccessManagerV2.sol` |
| WhitelistManager | `contracts/v2/access/WhitelistManager.sol` |
| Roles / WithAccessManagerRole / WithWhitelistCheck | `contracts/v2/access/*` |

### Swap adapters (router extensions)

Under `contracts/v2/router/swapAdapters/`:

UniswapV3, OdosV2, PendleSwapV3, ERC4626Vault, KyberswapV2, Lifi, Okx, Ondo, OneInch, PancakeSmart, Kodiak, StrataVault, TerminalVault, TermMaxSwap, ERC20SwapAdapterV2, …

### Protocol extensions / integrations

Under `contracts/v2/extensions/`: aave, morpho, pendle, venus, ondo, pancake, kodiak, strata, terminal, 1inch.

### Tokenomics / activity

| Component | Path |
| --- | --- |
| TMX / PreTMX / UniversalFactory | `contracts/v2/tokenomics/` |
| TermMaxRewardContract | `contracts/v2/activity/TermMaxRewardContract.sol` |

### Errors / events

`contracts/v2/errors/*`, `contracts/v2/events/*` (Factory, GT, Order, Router, Vault, MakerHelper, ERC4626).

### Mocks / test helpers inside contracts

`contracts/v2/test/*`, `contracts/v1/test/*`, `contracts/mocks/MockVToken.sol`.

---

## 5. Contracts — V1 (legacy, same repo)

Still present under `contracts/v1/`: Market, Order, Factory, VaultFactory, Router (+ V1_1_2 variant), OracleAggregator, GearingToken, AccessManager, vault OrderManager, swap adapters, libs including `TermMaxCurve`.

Shared top-level interfaces under `contracts/interfaces/` bridge some V1/V2 concepts (`ITermMaxMarket`, `ITermMaxOrder`, `ITermMaxRouter`, `ITermMaxVault`, `IGearingToken`, `IMintableERC20`, `ITermMax4626Pool`, flash interfaces, `ISwapCallback`).

---

## 6. Tests

| Area | Path |
| --- | --- |
| V2 unit / component | `test/v2/*.sol` (e.g. Order, GT, …) |
| Integration | `test/v2/integration/` |
| Invariant | `test/v2/invariant/` |
| Mainnet fork | `test/v2/mainnet-fork/` |
| Oracle / pool / tokenomics / utils | `test/v2/{oracle,pool,tokenomics,utils}/` |
| Fixtures | `test/testdata/`, `test/testdata/fork/`, `test/testdata/fuzzSwap/` |
| Misc | `test/k6-test/`, `test/logs/` |
| Helper script | `test.sh` |

Documented commands (README):

- `forge test --skip Fork`
- `forge test --skip Fork --isolate`
- `./test.sh sepolia ...`

---

## 7. Scripts / deploy

| Area | Path |
| --- | --- |
| Deploy scripts | `script/deploy/*.s.sol` (CoreV2 dated scripts, markets, pools, adapters, TMX, …) |
| Deploy data | `script/deploy/deploydata/` |
| Safe wallet helper | `script/deploy/safe_wallet_helper/` |
| Utils | `script/utils/` |
| Shell wrappers | `deploy.sh`, `script.sh`, `coverage.sh` |

---

## 8. Deployment artifacts

| Area | Notes |
| --- | --- |
| `deployments/{network}/` | JSON + ENV per network (see `DEPLOYMENT_DISCOVERY.md`) |
| `broadcast/` | Historical Foundry run artifacts including Ethereum `1/` |
| Networks observed | eth, arb, bnb, base, bera, b2, xlayer, pharos, hyperevm, plasma (+ testnets) |

---

## 9. Functional map (for later stages — not analysis)

| Concern | Primary V2 loci |
| --- | --- |
| Factories | `factory/*` |
| Markets | `TermMaxMarketV2` |
| Orders / AMM curves | `TermMaxOrderV2` |
| Vaults / allocation queues | `vault/*` |
| Gearing / collateral / liquidation | `tokens/AbstractGearingTokenV2`, `GearingTokenWithERC20V2` |
| Router leverage / flash repay / swaps | `router/TermMaxRouterV2`, swapAdapters |
| Flash loans | interfaces + router/GT flows |
| Oracles | `oracle/**` |
| Access / whitelist | `access/**` |
| ERC4626 yield wrappers | `tokens/StableERC4626*`, `TermMax4626Factory` |
| Tokenomics | `tokenomics/**` |

---

## 10. Inventory caveats

1. V1 and V2 coexist; bounty primary target is V2, but V1 code is in-tree.
2. README path for Router (`loader/`) may be stale vs `router/`.
3. Test import casing bug: `TermMaxPricefeedFactoryV2.sol` vs file `TermMaxPriceFeedFactoryV2.sol`.
4. No vulnerability hypotheses recorded here by design.
EOF