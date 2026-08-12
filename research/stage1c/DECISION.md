# Stage 1C — Final Decision

## OPTION A

`PRODUCTION TARGET SUFFICIENTLY IDENTIFIED`

We know which deployed Ethereum contracts hold meaningful user funds and which implementation addresses execute those paths. Immunefi commit/address scope remains **unpinned** (`SCOPE NOT YET PINNED` from Stage 1B), but that no longer blocks a **constrained** Stage 2 surface selection based on economic attribution.

### Both generations are live

| Factory | Address | Label |
| --- | --- | --- |
| A | `0xC53aB74EeB5E818147eb6d06134d81D3AC810987` | **ACTIVE PRODUCTION** (`2.0.0`) |
| B | `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59` | **ACTIVE PRODUCTION** (`2.0.1`) |

### Recommended audit target set

**Factories**

- `0xC53aB74EeB5E818147eb6d06134d81D3AC810987` (A)
- `0xc1E9640F04B802Bbf0B02a4e9Fe394039AbE8B59` (B)

**Vault factories**

- `0x5b8B26a6734B5eABDBe6C5A19580Ab2D0424f027` (VA)
- `0x5Ad6a60C71AE49e0e6DDb1a4CdC9a1B2a3D5F7d0` (VB)

**Core implementations**

- MarketImplA `0x0a63f881db0C009272B980Fab80EAf666B6486bc`
- MarketImplB `0x37dD629c59ceE0e20d9d21ff582AD96E1A7A1625`
- VaultImplA `0x9f1882FfBb007DD275C931ac302CfA97A4cEaa1D`
- VaultImplB `0x4E2fE5F58df64368636DB6d9A9e728063585c78D`
- RouterV2 impl `0xc98a609d29f0c0e4a66f6e6f1af422c1138d378c`
- WhitelistManager (B path) proxy `0xB84f2a39b271D92586c61232a73ee1F7adFBf317`

**Priority markets**

- B `0x4a640c87d048dbcdb1f27e1a5882fb7947446e7d` (USPC/RLUSD)
- B `0x163c7607d9838793af8db2c6940cf275d503b379` (USPC/RLUSD)
- A `0xaf7560124faae12d4378ec030b7644f16b370ccc` (PT-USDat/USDC)
- A `0x776b9a6200c0f29b6c862e4d8e38a99ac3272110` (ynRWAx/USDC)

**Priority vaults**

- VA TMKR-RLUSD `0x7a84fcb839beb377861001c6339a986b9e6d6d68`
- VA TermMax-USDC-Vault-V2 `0xf488ccdf04079cc03183cdb6a147d12cf97f9317`
- Docs TMX-WETH `0xDEB8a9C0546A01b7e5CeE8e44Fd0C8D8B96a1f6e` (legacy impl — secondary)

**Source / artifact basis**

- Primary: on-chain clone targets + explorer-verified factory sources for the matching version string
- Secondary: submodule HEAD `e314f3f8…` as **adjacent** 2.0.1 reference (**not** bytecode-equal)
- B deployment record commit `82afc5cf…`: still missing — do not fabricate

**Confidence**

- Economic targeting (where funds are): **HIGH**
- Exact source commit for B-generation bytecode: **MEDIUM / unresolved**
- Single Immunefi-official pin: **still absent**

Stage 2 may proceed against the target set above as a **constrained dual-generation audit**, with explicit mismatch notes — not as “HEAD is production.”
