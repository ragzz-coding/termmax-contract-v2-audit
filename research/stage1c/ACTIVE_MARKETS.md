# Stage 1C — Active Markets

**Chain:** Ethereum mainnet  
**Factories:** A=`0xC53aB74E…0987` (`2.0.0`), B=`0xc1E9640F…8B59` (`2.0.1`)  
**Observation block ≈** `25734976`

“Active” here means: nonzero open FT supply and/or GT collateral and/or recent interaction — not merely “was created once.”

---

## 1. Counts

| Factory | Markets created | Nonzero FT supply | Notes |
| --- | --- | --- | --- |
| A | 213 | **53** | Long tail of dust/empty markets |
| B | 24 | **7** | Value concentrated in few USPC/RLUSD markets |

---

## 2. Priority markets (by FT supply / GT collateral)

### Factory B

| Market | Pair | FT supply (debt units) | Col @ GT | Debt @ market | GT # | Creation block | Activity |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `0x4a640c87d048dbcdb1f27e1a5882fb7947446e7d` | USPC / RLUSD | ≈ **11,934,657** | ≈ **13,974,312 USPC** | ≈ 0.33 RLUSD | 10 | 25326774 | FT xfer + repay in last 200k blks; idle in last 30k |
| `0x163c7607d9838793af8db2c6940cf275d503b379` | USPC / RLUSD | ≈ **8,912,116** | ≈ **11,022,996 USPC** | ≈ 3.64 RLUSD | 16 | (from probes) | Same pattern; latest FT xfer ≈ 25642825 |
| `0xf61d02ae5d19fa11fc825dc565cfaf264720f6c4` | PT-srUSDat-27AUG2026 / USDC | ≈ **275,884** | ≈ **328,139** | ≈ 0 | 2 | (refreshed) | No FT xfer in last 200k (sampled) |
| `0x02d59e7c407ca565bacb0cdb1929d678786eb2af` | (see probe) | ≈ 54.7 | — | — | — | — | LOW |
| Others with dust FT | various | ≪ 1 | — | — | — | — | LOW |

Clone impl for B markets: **`0x37dD629c59ceE0e20d9d21ff582AD96E1A7A1625`** (`2.0.1`).

### Factory A

| Market | Pair | FT supply | Col @ GT | Debt @ market | GT # | Activity |
| --- | --- | --- | --- | --- | --- | --- |
| `0xaf7560124faae12d4378ec030b7644f16b370ccc` | PT-USDat-27AUG2026 / USDC | ≈ **663,081** | ≈ **823,516** | ≈ 200,082 USDC | 3 | No FT xfer in last 200k (sampled) — still large open state |
| `0x776b9a6200c0f29b6c862e4d8e38a99ac3272110` | ynRWAx / USDC | ≈ **290,403** | ≈ **344,869** | ≈ 53,541 USDC | 5 | **Most recent** — FT xfer + repay in last 30k (latest ≈ 25731871) |
| `0x1f5feef78d7186a718f779a4282cad33d43825e5` | PT-RLP-9APR2026 / USDC | ≈ **21,842** | ≈ **12,636** | ≈ 10,987 USDC | 2 | Quiet in last 200k |
| `0xcdaa56ffefe38e83270a6e04f9190343aaa99c2c` | PT-reUSD-25JUN2026 / USDC | ≈ **16,777** | 0 | ≈ 16,777 USDC | 0 | Liquidity-only / matured GT pattern |
| `0x4036493e7c6635cf0689e229b05dbab85e5b25c3` | USPC / RLUSD | ≈ **8,176** | 0 | ≈ 8,176 RLUSD | 0 | A-side USPC remnant vs B giants |
| Long tail | many PT-*/stable pairs | &lt; 3k each | often 0 | ≈ FT | 0–1 | Mostly idle |

Clone impl for A markets: **`0x0a63f881db0C009272B980Fab80EAf666B6486bc`** (`2.0.0`).

---

## 3. Activity classification rubric (applied)

| Label | Criteria used | Examples |
| --- | --- | --- |
| **Hot** | Events in last ~30k blocks | A `ynRWAx/USDC` |
| **Warm** | Events in last ~200k blocks, quiet recently | B USPC/RLUSD pair markets |
| **Cold but funded** | Large open FT/GT, no recent sampled events | A PT-USDat/USDC; B PT-srUSDat |
| **Empty / dust** | FT≈0 | Majority of A markets; most B markets |

No MarketCreated on A or B in the last ~90k blocks (creation cadence cooled), but that does **not** imply dormancy of existing positions.

---

## 4. Vault-side “markets” (lending venues that hold idle + order liquidity)

Highest vault balances (Factory A vault factory unless noted):

| Vault | Symbol | `totalAssets` (human) | Version / impl |
| --- | --- | --- | --- |
| `0x7a84fcb839beb377861001c6339a986b9e6d6d68` | TMKR-RLUSD | ≈ **20.72M RLUSD** | `2.0.0` / VaultImplA |
| `0xf488ccdf04079cc03183cdb6a147d12cf97f9317` | TermMax-USDC-Vault-V2 | ≈ **3.35M USDC** | `2.0.0` |
| `0x17337c22cf8b7c1b6fc86f0ef7fcf05a7fa93f48` | TMX-HCL-USDC | ≈ **674.5k USDC** | `2.0.0` |
| `0x95fb87609f80c47e3102b976455023d2b9be9b8f` | TermMax-WETH-Vault-V2 | ≈ **21.84 WETH** | `2.0.0` |
| `0x984408C88a9B042BF3e2ddf921Cd1fAFB4b735D1` | TMX-USDC (docs) | ≈ **7.1k USDC** | legacy impl `0x6ac78b7d…` |
| `0xDEB8a9C0546A01b7e5CeE8e44Fd0C8D8B96a1f6e` | TMX-WETH (docs) | ≈ **148.04 WETH** | legacy impl |

Factory B vault factory children are **not** material for TVL in this snapshot.

---

## 5. Interactability

- Markets/vaults above still have bytecode and respond to `tokens()` / `totalAssets()` / ERC20 views.
- Factory B path is whitelist-gated at factory level for **new** creation; existing markets remain callable subject to their own `isOpen`/maturity controls (not fully enumerated here).
- Router entrypoints observed in deployment records: Router V1 `0xC475…FB11`, Router V2 proxy `0x3245…79c7` → impl `0xc98a…378c` (`2.0.1`).

---

## 6. Audit prioritization shortlist

1. B markets `0x4a640c87…`, `0x163c7607…` + MarketImplB  
2. A vaults TMKR-RLUSD + TermMax-USDC-Vault-V2 + VaultImplA  
3. A markets `0xaf756012…`, `0x776b9a62…` + MarketImplA  
4. Shared router / oracle / whitelist / adapters  
5. Docs TMX-WETH legacy vault (material WETH, different impl)
