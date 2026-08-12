# Stage 2 — Architecture Decomposition

**Date:** 2026-08-12  
**Branch:** `cursor/termmax-v2-research-setup-c17d`  
**Submodule HEAD (read-only):** `e314f3f849577dfecd4614f148c4df81fdf8c72d`  
**Immunefi formal pin:** none (scope unpinned)  
**Audit mode:** constrained dual-generation economic surface (Stage 1C Option A)

### Source discipline

| Artifact | Role |
| --- | --- |
| Live bytecode + explorer-verified factories | Primary for “what runs” |
| Clone → implementation addresses | Primary for market/vault logic binding |
| Repo HEAD `e314f3f8` | **B-family architectural reference only** — not bytecode-equal to live A or B |
| Commit `82afc5cf…` | **UNRESOLVED** — not used |
| Gen A behavior | Live probes + git history *before* `feat/whitelist_check` (inferred where needed, labeled) |

---

## 1. System map

```text
AccessManager / AccessManagerV2
        │
        ├─ Factory A (2.0.0) ──clone──► MarketImplA ──► FT/XT/GT + Orders
        │         └─ paired VaultFactory A ──clone──► VaultImplA + OrderManagerA
        │
        └─ Factory B (2.0.1) ──clone──► MarketImplB ──► FT/XT/GT + Orders
                  └─ paired VaultFactory B ──clone──► VaultImplB + OrderManagerB
                  └─ WhitelistManager (MARKET/ADAPTER/POOL/ORDER_CALLBACK)

User entry:
  direct Market/Order/GT  OR  Router V1/V2 (+ adapters)  OR  ERC4626 Vault
```

### Live anchors (Stage 1C)

| Node | Address | Gen |
| --- | --- | --- |
| Factory A | `0xC53aB74EeB5E818147eb6d06134d81D3AC810987` | A |
| MarketImpl A | `0x0a63f881db0C009272B980Fab80EAf666B6486bc` | A |
| VaultImpl A | `0x9f1882FfBb007DD275C931ac302CfA97A4cEaa1D` | A |
| OrderManager A (immutable on VaultImplA) | `0xAEc65F8F45b93e2De4Cde40CBEF9CAC8E3345b41` | A |
| Factory B | `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59` | B |
| MarketImpl B | `0x37dD629c59ceE0e20d9d21ff582AD96E1A7A1625` | B |
| VaultImpl B | `0x4E2fE5F58df64368636DB6d9A9e728063585c78D` | B |
| OrderManager B | `0xf2F2898D4550E24b70cA14398910B6F98E57Ad24` | B |
| WhitelistManager | `0xB84f2a39b271D92586c61232a73ee1F7adFBf317` | B-path |
| Router V2 proxy → impl | `0x3245…79c7` → `0xc98a609d…378c` | B-tagged |

Priority vaults TMKR-RLUSD / TermMax-USDC-Vault-V2 resolve to **VaultImplA + OrderManagerA** and report `getVersion()=="2.0.0"`. `whitelistManager()` **reverts** on these vaults → A vaults match **pre-protocol-whitelist** vault shape.

---

## 2. Component roles

### Factory
- CREATE2/clone markets (and register on B whitelist as `MARKET`)
- Holds GT implementation registry (`setGtImplement`)
- A: Ownable / admin-gated creation (historical)  
- B: `MARKET_ROLE` + `WithWhitelistCheck`

### Market (clone of MarketImpl)
- Owns FT/XT/GT clones
- `mint`/`burn`: debt ↔ FT+XT
- `issueFt` / `leverageByXt`: open GT debt + mint FT (fee to treasurer)
- `redeem`: post-maturity FT → debt + GT `delivery` collateral
- `createOrder`: **permissionless** while open (both gens in HEAD reference)

### Order (clone)
- Maker-owned AMM curve between FT/XT/debt
- Optional ERC4626 `pool` for idle debt
- Optional `swapTrigger` callback (`afterSwap`) — vaults use this for interest accounting
- Fees to market treasurer

### GearingToken (GT)
- ERC721 loan; collateral escrowed on GT contract (`GearingTokenWithERC20`)
- `repay` / `flashRepay` / `liquidate` / `delivery`
- LTV via market-configured oracle

### Vault (ERC4626)
- Curator/guardian/timelock Morpho-style roles
- Idle asset optionally in ERC4626 `pool`
- Creates orders on whitelisted markets; vault = maker; vault = `swapTrigger`
- Virtual accounting: `_totalFt`, `_accretingPrincipal`, `_annualizedInterest`, `_performanceFee`
- Bad debt mapping after `redeemOrder`

### Router
- UUPS; user batching for leverage / flash repay / rollover / swaps
- **delegatecall** into ADAPTER-whitelisted adapters (B-path)

---

## 3. Authorities that can move user value

| Authority | Can move | Gen notes |
| --- | --- | --- |
| User (token owner) | Own deposits, GT, FT/XT, vault shares | Both |
| Liquidator (anyone) | Undercollateralized GT collateral (rules-based) | Both |
| Market owner | Fee/config/GT config; not arbitrary sweeps | Both |
| Order maker | Order liquidity, `setPool`, curve, trigger | Both |
| Vault curator (+ timelock accepts) | Orders, pool, market list, fees | Both; A lacks protocol WL |
| Vault guardian | Revoke pendings | Both |
| AccessManager / role holders | Factory create, whitelist, upgrades (B) | B heavier |
| WhitelistManager `WHITELIST_ROLE` | Protocol allowlists | B |
| Router owner | Pause / UUPS upgrade | Router |
| Treasurer address | Receives fees (not pull) | Both |

---

## 4. Clone / initializer pattern

- Implementations: `_disableInitializers()` in constructor
- Markets/orders/vaults/GT/FT/XT: EIP-1167 clones + `initialize`
- Vault logic split: vault clone `delegatecall` → OrderManager singleton (`onlyProxy`)
- Adapters: `OnlyProxyCall` (delegatecall-from-router)

---

## 5. Trust boundaries (audit focus)

1. **Accounting token vs ERC20 balance** (vault virtual principal; GT loan map vs GT ERC20 balance; FT reserves on market)
2. **Callback surfaces** (`leverageByXt` flash receiver; GT `flashRepay`; order `swapTrigger`; router adapters)
3. **Permissionless `createOrder`** vs gated MakerHelper/Router
4. **Maker-chosen ERC4626 pool** on non-vault orders
5. **A vs B authorization thickness** (whitelist / roles) without assuming B is safer for accounting bugs
6. **Oracle** — only when TermMax mis-integrates; not “wrong price from third party” alone

---

## 6. Priority production surfaces (from Stage 1C)

1. VaultImplA path: TMKR-RLUSD, TermMax-USDC-Vault-V2  
2. MarketImplB: USPC/RLUSD markets `0x4a640c87…`, `0x163c7607…`  
3. MarketImplA: PT-USDat, ynRWAx markets  
4. Shared Router V2 + adapters  
5. Legacy docs TMX-WETH vault (secondary; different impl)
