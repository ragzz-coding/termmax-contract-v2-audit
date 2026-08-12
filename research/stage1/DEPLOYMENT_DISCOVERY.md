# Stage 1 — Deployment Discovery

**Read-only discovery.** No on-chain calls that mutate state. Addresses below are classified by evidence type.

Classification key:

| Class | Meaning |
| --- | --- |
| SOURCE ADDRESS CLAIM | Address appears in source/comments/tests without being a deployment artifact |
| DEPLOYMENT RECORD | Address recorded in repo `deployments/`, `broadcast/`, or deploy scripts outputs |
| OFFICIAL DOCUMENTATION | Address from docs.ts.finance |
| ON-CHAIN ADDRESS | Independently confirmed via live RPC / explorer in this stage |

**Note:** This stage did **not** independently confirm ON-CHAIN ADDRESS status via explorer/RPC for the conflicting sets. Treat ON-CHAIN as open until verified.

---

## 1. Search coverage

Inspected:

- `deployments/**` (15 network folders)
- `broadcast/**` (Foundry broadcast logs, including chain ID `1`)
- `README.md`, `CHANGELOG.md`, `V2_CHANGES.md`, `SCRIPT_USAGE.md`
- `script/deploy/**`, `script/deploy/deploydata/**`
- `foundry.toml`, `env.example`, `env/`
- Docs: https://docs.ts.finance/technical-details/contract-addresses

Search themes: chain ID `1`, Factory/Vault/Router/Oracle/Viewer/MakerHelper, V2 naming, version strings.

---

## 2. Ethereum mainnet — official documentation

**Source:** https://docs.ts.finance/technical-details/contract-addresses (Ethereum tab)  
**Class:** OFFICIAL DOCUMENTATION

### TermMax Core (docs)

| Name | Address |
| --- | --- |
| AccessManager | `0xDA4aAF85Bb924B53DCc2DFFa9e1A9C2Ef97aCFDF` |
| MarketFactory | `0x37Ba9934aAbA7a49cC29d0952C6a91d7c7043dbc` |
| OracleAggregator | `0xE3a31690392E8E18DC3d862651C079339E2c1ADE` |
| TermMaxRouter | `0xC47591F5c023e44931c78D5A993834875b79FB11` |
| UniswapV3Adapter | `0x34F7b52b0d33959C8351eF95F3523C89b6123C0b` |
| OdosV2Adapter | `0x2aFEf28a8Ab57d2F5A5663Ef69351e9d3abf1779` |
| PendleSwapV3Adapter | `0x0B30251FA697A39Fd41813b267b50F03414E82da` |
| ERC4626VaultAdapter | `0x85ce30537c14EFB66B673f284bEa7c28351244F6` |
| Vault Factory | `0x4778CBf91d8369843281c8f5a2D7b56d1420dFF5` |
| PriceFeedFactory | `0xcac930B240163fDB71b74514E8FAA113ec0dA844` |
| Factory V2 | `0xC53aB74EeB5E818147eb6d06134d81D3AC810987` |
| Vault Factory V2 | `0x5b8B26a6734B5eABDBe6C5A19580Ab2D0424f027` |
| Price Feed Factory V2 | `0xFD9B5ee419C56f5ED3E86ba70953342906a7dE2B` |
| TermMax 4626 Factory | `0xD594eb03a43b4974Aa7B32b5740cdeCe961151Fa` |
| Whitelist Manager | `0xB84f2a39b271D92586c61232a73ee1F7adFBf317` |
| TermMax Viewer | `0xf574c1d7C18E250c341bdFb478cafefcaCbAbF09` |
| Maker Helper | `0x513690136500dEc06553385f7a00b010455dce92` |
| Oracle Aggregator V2 | `0xEDB5DFB6393551fAF499CF55494b1F6e44C2c612` |

### Vaults (docs)

| Vault | Address |
| --- | --- |
| TermMax USDC Vault (TMX-USDC) | `0x984408C88a9B042BF3e2ddf921Cd1fAFB4b735D1` |
| TermMax WETH Vault (TMX-WETH) | `0xDEB8a9C0546A01b7e5CeE8e44Fd0C8D8B96a1f6e` |

### Multisig (docs)

| Role | Address |
| --- | --- |
| Admin (Multi-sig) | `0x8409a9C1A911CED491892c5694E43994c9d47E8f` |
| Treasury (Multi-sig) | `0x719e77027952929ed3060dbFFC5D43EC50c1cf79` |

---

## 3. Ethereum — repo deployment JSON

### 3.1 `deployments/eth-mainnet/eth-mainnet-core-v2.json`

**Class:** DEPLOYMENT RECORD  
**Metadata:** `gitBranch=v2/deployment`, `gitCommitHash=0x82afc5cf998559008bd5fc339dff30cbdf7d2e1f` (**not found in local git objects**), `deployedAt=1776233891`, `block.number=24883366`, `admin=0x8409a9C1A911CED491892c5694E43994c9d47E8f`

| Key | Address |
| --- | --- |
| factoryV2 | `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59` |
| vaultFactoryV2 | `0x5Ad6a60C71AE49e0e6DDb1a4CdC9a1B2a3D5F7d0` |
| priceFeedFactoryV2 | `0xFD9B5ee419C56f5ED3E86ba70953342906a7dE2B` |
| termMax4626Factory | `0x8ec01a807D088845e5176c20A129ebF9A0101dD5` |
| whitelistManager | `0xB84f2a39b271D92586c61232a73ee1F7adFBf317` |
| oracleAggregatorV2 | `0x16110F65047a46D39FFEB3dadd61ed33ec9FaBC2` |
| routerV1 | `0xC47591F5c023e44931c78D5A993834875b79FB11` |
| routerV2 | `0x324596C1682a5675008f6e58F9C4E0A894b079c7` |
| marketViewer | `0x506a9Dd073D51FcC0BF96d26727928008c4C5Ba3` |
| termMaxViewer | `0xf574c1d7C18E250c341bdFb478cafefcaCbAbF09` |
| makerHelper | `0x513690136500dEc06553385f7a00b010455dce92` |
| odosV2AdapterV2 | `0x7a9d038285aBf4B35906508821E5C3bB41493cf5` |
| pendleSwapV3AdapterV2 | `0xfaF7D0EE1300631f465fF8cA6ea332F9c5a27bbe` |
| vaultAdapterV2 | `0xf03f14d1c1672D9740E0B23c8Fe88dc25Ae4d463` |
| terminalVaultAdapter | `0xCe02a0331b4a5483f01C9bB45ca206cC2FEd5B67` |
| termMaxSwapAdapter | `0xd8a90e69aFa072B9ff33BbFdFf56767BE2028Dc9` |

**Conflict vs docs:** factoryV2, vaultFactoryV2, termMax4626Factory, oracleAggregatorV2 differ.

### 3.2 `deployments/eth-mainnet/eth-mainnet-core.json` (V1-era core)

**Class:** DEPLOYMENT RECORD  
**Metadata:** `gitBranch=deploy/v1.0.8`, block `22174730`

| Key | Address |
| --- | --- |
| factory | `0x37Ba9934aAbA7a49cC29d0952C6a91d7c7043dbc` |
| vaultFactory | `0x4778CBf91d8369843281c8f5a2D7b56d1420dFF5` |
| oracleAggregator | `0xE3a31690392E8E18DC3d862651C079339E2c1ADE` |
| router | `0xC47591F5c023e44931c78D5A993834875b79FB11` |

These align with the V1 portion of the docs table.

### 3.3 `deployments/eth-mainnet/eth-mainnet-access-manager.json`

**Class:** DEPLOYMENT RECORD  
AccessManager: `0xDA4aAF85Bb924B53DCc2DFFa9e1A9C2Ef97aCFDF` (matches docs).

### 3.4 Other eth-mainnet files (inventory only)

Also present (DEPLOYMENT RECORD files; not fully expanded here):

- `all-adapters.json`
- `eth-mainnet-maker-helper.json`
- `eth-mainnet-vault-factory.json`
- Multiple `eth-mainnet-v2-4626-pools-*.env`
- Multiple `eth-mainnet-v2-aave-pools-*.env`
- Price-feed adapter JSONs (ondo, dusd, deth, uspc, spark linear, pendle)
- `eth-mainnet-TMX-*.env`, `eth-mainnet-PRE-TMX-*.env`
- `eth-mainnet-accumulated.json` (aggregated config blob; not treated as authoritative alone)

---

## 4. Ethereum — Foundry broadcast records (chain ID 1)

**Class:** DEPLOYMENT RECORD

### 4.1 `broadcast/DeployCoreV2_20251002.s.sol/1/run-latest.json`

| Field | Value |
| --- | --- |
| timestamp | `1759390559` |
| commit | `18990bd` (`18990bdd4774761eacdf52271da851a2abeff18c` exists locally) |
| TermMaxFactoryV2 | `0xc53ab74eeb5e818147eb6d06134d81d3ac810987` (**matches docs Factory V2**) |
| TermMaxVaultFactoryV2 | `0x5b8b26a6734b5eabdbe6c5a19580ab2d0424f027` (**matches docs**) |
| TermMaxMarketV2 | `0x0a63f881db0c009272b980fab80eaf666b6486bc` |
| TermMaxOrderV2 | `0xeb14a3897ab4487d6f1d90e610ed85bde40a17c4` |
| TermMaxVaultV2 | `0x9f1882ffbb007dd275c931ac302cfa97a4ceaa1d` |
| OrderManagerV2 | `0xaec65f8f45b93e2de4cde40cbef9cac8e3345b41` |
| MintableERC20V2 | `0x32e84d6dd9bb0dfdbc980153d61e3851478d3a67` |

### 4.2 `broadcast/DeployCoreV2_20250930.s.sol/1/run-latest.json`

Earlier run (`timestamp=1759282569`, commit `91d12bb`):

- TermMaxFactoryV2 `0x34bab42f022d0ad6d9da468c3672501a131a8906` — **does not match docs**; treat as prior deployment candidate.

### 4.3 Other chain-1 broadcasts observed

Directories under `broadcast/*/1/` include: `DeployAavePool`, `DeployAdapters`, `DeployMakerHelper`, `DeployMarket`, `DeployMarkets`, `DeployOtherPool`, `DeployTMX`, etc. These contain additional market/pool/adapter addresses (DEPLOYMENT RECORD). Full enumeration deferred; files remain in submodule.

---

## 5. Multi-chain `*-core-v2.json` factory summary

**Class:** DEPLOYMENT RECORD (all claim `gitCommitHash=0x82afc5cf...` except noted)

| Network | factoryV2 | routerV2 |
| --- | --- | --- |
| eth-mainnet | `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59` | `0x324596C1682a5675008f6e58F9C4E0A894b079c7` |
| arb-mainnet | `0xcaF2632BdB12Aa20b17f3E80CeAF9781b4aD4F38` | `0xCAa5689bfe6E1B9c79D7C44D9E4410f6BFb6c4b5` |
| bnb-mainnet | `0x4a34b4cAaA6AD23B95d6ec6394472fbB857eB064` | `0xFB0c46985d937C755265f697BC10AD3387Ae801a` |
| base-mainnet | `0x08c50Bd46992d35694208eC3Cf1f1EDcE38f5fd1` | `0x830fBad7Cd1c3Cc5B693Dc64b985f2901B253C5B` |
| bera-mainnet | `0x2A15CC106bCa1Ee17a411d77A9C53eC3509d47C2` | `0x0B30251FA697A39Fd41813b267b50F03414E82da` |
| b2-mainnet | `0x5BA2d33fB50d08D7755787E729183FedD6a3F3e7` | `0x830fBad7Cd1c3Cc5B693Dc64b985f2901B253C5B` |
| xlayer-mainnet | `0x3d2C215DE72877c3611cD0A9D8d69f60f1a5dB93` | `0xa50929A67daF9Ff3567e2Bb3411204A134f72546` |
| pharos-mainnet | `0xEDC206E67eAc5C949c0a90A02E29B4b2791c8395` | `0xc56cF74254C5aDd64fa1198476233BEC1878145B` |
| hyperevm-mainnet | `0xC1Ce945e55506B384daDDEf48FA5A78554560ad3` | `0x0000...0000` (null in JSON) |

**Docs vs JSON mismatch is not limited to Ethereum** — e.g. docs Arbitrum Factory V2 `0x18b8A9433dBefcd15370F10a75e28149bcc2e301` ≠ arb-mainnet JSON factory above.

---

## 6. SOURCE ADDRESS CLAIM examples (non-authoritative)

| Location | Claim | Class |
| --- | --- | --- |
| `test/v2/integration/ForkXauePriceFeedAdapter.t.sol` | Hardcodes PriceFeedFactory `0xFD9B5ee419C56f5ED3E86ba70953342906a7dE2B` | SOURCE ADDRESS CLAIM (test fixture; happens to match docs) |

Do not treat comments or test hardcodes as deployment proof by themselves.

---

## 7. Findings for Stage 1

1. **At least two Ethereum V2 factory address sets exist** in authoritative-looking materials (docs+broadcast Oct 2025 vs April 2026 deployment JSON).
2. Deployment JSON references git commit `82afc5cf...` which is **absent** from the public clone’s object database — provenance gap.
3. No ON-CHAIN confirmation performed yet.
4. Multiple chains have V2 deployments; Immunefi smart-contract asset does not list addresses/chains explicitly.
5. V1 and V2 addresses coexist in docs and `deployments/`.

See `BOUNTY_SCOPE.md` for unresolved scope questions.
EOF