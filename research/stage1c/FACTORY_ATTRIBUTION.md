# Stage 1C — Factory Attribution

**Observation window:** Ethereum mainnet, around block `25734976` (2026-08-11)  
**Submodule HEAD (read-only):** `e314f3f849577dfecd4614f148c4df81fdf8c72d`  
**Method:** Read-only RPC (`eth_getLogs` / `eth_call`); factory events preferred over repo JSON alone.

**Immunefi scope pin status:** still `SCOPE NOT YET PINNED` (no commit/address pin).  
**This stage’s economic question:** which live deployments control meaningful production assets?

---

## 1. Factory A — `0xC53aB74EeB5E818147eb6d06134d81D3AC810987`

| Field | Value | Confidence |
| --- | --- | --- |
| On-chain `getVersion()` | `2.0.0` | HIGH |
| Creation block / tx | `23488634` / `0xf48f7ae3…` (2025-10-02) | HIGH |
| Market implementation (immutable) | `0x0a63f881db0C009272B980Fab80EAf666B6486bc` (`2.0.0`) | HIGH |
| Architecture | 2-arg ctor; **no** whitelist gate | HIGH |
| Docs listing | Yes (Factory V2) | HIGH |
| Current `eth-mainnet-core-v2.json` | **Not** current `factoryV2` | HIGH |
| Markets created (unique) | **213** (`MarketCreated` logs from deploy → tip) | HIGH |
| Markets created **after** Factory B deploy (`≥24876010`) | **18** | HIGH |
| Latest market creation block | `24975104` | HIGH |
| Paired vault factory | `0x5b8B26a6734B5eABDBe6C5A19580Ab2D0424f027` | HIGH |
| Vault impl | `0x9f1882FfBb007DD275C931ac302CfA97A4cEaa1D` (`2.0.0`) | HIGH |
| Vaults created | **31** | HIGH |
| Funded vaults (`totalAssets > 0`) | **18** | HIGH |

### Economic signal (A)

- Vault TVL dominated by **TMKR-RLUSD** ≈ **20.7M RLUSD**, **TermMax-USDC-Vault-V2** ≈ **3.35M USDC**, plus other USDC vaults (~0.7M+).
- Markets with open FT supply: **53** (nonzero FT).
- Highest A markets by FT: PT-USDat/USDC (~663k), ynRWAx/USDC (~290k).
- **Recent user activity:** ynRWAx/USDC showed FT transfers + GT repay in the last ~30k blocks (latest ≈ `25731871`).

### Status label

**`ACTIVE PRODUCTION`**

Not historical-only: continued market creation after B’s deploy, large live vault balances, and at least one market with very recent interaction.

---

## 2. Factory B — `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59`

| Field | Value | Confidence |
| --- | --- | --- |
| On-chain `getVersion()` | `2.0.1` | HIGH |
| Creation block / tx | `24876010` / `0x5a755664…` (2026-04-14) | HIGH |
| Market implementation | `0x37dD629c59ceE0e20d9d21ff582AD96E1A7A1625` (`2.0.1`) | HIGH |
| Architecture | 3-arg ctor + **`WithWhitelistCheck`** | HIGH |
| Whitelist manager | `0xB84f2a39b271D92586c61232a73ee1F7adFBf317` (`2.0.1` proxy) | HIGH |
| Docs Factory V2 row | **Not** listed (docs still show A) | HIGH |
| Current repo JSON | `factoryV2` in `eth-mainnet-core-v2.json` | HIGH |
| Recorded git commit | `82afc5cf998559008bd5fc339dff30cbdf7d2e1f` | HIGH |
| Commit recoverable publicly? | **No** | HIGH |
| Markets created | **24** | HIGH |
| Latest market creation block | `25594012` | HIGH |
| Paired vault factory | `0x5Ad6a60C71AE49e0e6DDb1a4CdC9a1B2a3D5F7d0` (`2.0.1`) | HIGH |
| Vault impl | `0x4E2fE5F58df64368636DB6d9A9e728063585c78D` (`2.0.1`) | HIGH |
| Vaults created | **3** | HIGH |
| Funded VB vaults | **1** (dust-level) | HIGH |

### Economic signal (B)

- Markets with nonzero FT: **7**.
- Dominant markets are **USPC/RLUSD**:
  - `0x4a640c87…` — FT ≈ **11.93M RLUSD-notional**, GT collateral ≈ **13.97M USPC**, 10 GT positions.
  - `0x163c7607…` — FT ≈ **8.91M**, GT collateral ≈ **11.02M USPC**, 16 GT positions.
- Secondary: `0xf61d02ae…` PT-srUSDat/USDC — FT ≈ **276k**, GT collateral ≈ **328k**.
- Activity: both large USPC/RLUSD markets show FT transfers + GT repay in the last **~200k blocks** (latest ≈ `25623904` / `25642825`), but **not** in the last ~30k blocks.

### Status label

**`ACTIVE PRODUCTION`**

Fewer markets/vaults than A, but the **largest market-side notionals and GT collateral** observed in this stage sit under B.

---

## 3. Both active?

**Yes — both A and B are `ACTIVE PRODUCTION`.**

| Evidence class | A | B |
| --- | --- | --- |
| Live code + version string | Yes (`2.0.0`) | Yes (`2.0.1`) |
| Created markets still holding FT / collateral | Yes | Yes (largest) |
| Vault TVL | **HIGH** (esp. RLUSD + USDC vaults) | Negligible VB vault TVL |
| Recent user txs (≤30k blocks) | Yes (ynRWAx) | No (in sampled top markets) |
| User txs in ≤200k blocks | Yes | Yes (USPC/RLUSD) |
| Market creation after the other factory exists | Yes (18 after B) | Yes (latest `25594012`) |
| Official docs pointer | Yes | No |
| Current deployment JSON pointer | No | Yes |

Implication for bounty work: the economically relevant surface is **multi-generation** until Immunefi pins a single address/commit. Do **not** drop A because JSON moved to B, and do **not** drop B because docs still list A.

---

## 4. Docs TMX vaults (neither VA nor VB)

| Vault | Address | `totalAssets` (approx) | Clone impl | Creator |
| --- | --- | --- | --- | --- |
| TMX-USDC | `0x984408C88a9B042BF3e2ddf921Cd1fAFB4b735D1` | ≈ 7,114 USDC | `0x6ac78b7d…` | `0x01D8C1e0…` (contract, 1653 bytes) |
| TMX-WETH | `0xDEB8a9C0546A01b7e5CeE8e44Fd0C8D8B96a1f6e` | ≈ 148.04 WETH | same | same |

- **Not** emitted by VaultFactory A (`0x5b8B26…`) or B (`0x5Ad6a6…`) `VaultCreated` logs.
- `getVersion()` reverts; lineage is a **funded legacy / alternate vault implementation**, still economically real (especially WETH).
- Other docs addresses (TMX-WBTC / USDT / USDe from some tables) had **no code** at probed addresses — treat as stale/wrong until re-verified.

---

## 5. Graph skeleton (factories → children)

```
Factory A (2.0.0) ──clone──► MarketImplA ──► 213 markets (FT/XT/GT/orders)
        │
        └── paired VA ──clone──► VaultImplA (2.0.0) ──► 31 vaults

Factory B (2.0.1 + whitelist) ──clone──► MarketImplB ──► 24 markets
        │
        └── paired VB ──clone──► VaultImplB (2.0.1) ──► 3 vaults

Docs TMX-* ──clone──► VaultImplLegacy (0x6ac78b7d…)  [creator 0x01D8C1e0…]
```

Markets and vaults are **EIP-1167 clones** (45-byte runtime) of the factory-configured implementations.

---

## 6. Confidence notes / caveats

1. Market-side “TVL” uses **FT totalSupply**, **debt token `balanceOf(market)`**, and **collateral `balanceOf(GT)`**. Order contracts and vault-held FT are not fully expanded — figures are **directional**, not audited AUM.
2. No mainnet state modification was performed.
3. Exact bytecode ≠ submodule HEAD for either generation (see `SOURCE_CORRESPONDENCE.md`).
4. Missing public commit `82afc5cf…` still blocks a perfect B source pin; it does **not** block identifying B as economically live.
