# Stage 1C — TVL / Priority

Labels are for **audit prioritization**, not bounty math. Precision is approximate.

Observation ≈ block `25734976`.

---

## 1. Factory-level priority

| Factory | Market notional (FT by debt asset) | Vault AUM (approx) | Recent activity | Priority |
| --- | --- | --- | --- | --- |
| **A `2.0.0`** | USDC FT ≈ **1.00M**; RLUSD FT ≈ 8k; dust others | RLUSD vaults ≈ **20.7M**; USDC vaults ≈ **4.05M**; WETH ≈ **22** (VA) + docs | Hot market (ynRWAx) | **HIGH** |
| **B `2.0.1`** | RLUSD FT ≈ **20.85M**; USDC FT ≈ **0.28M** | VB vaults ≈ dust | Warm (USPC/RLUSD ≤200k blks) | **HIGH** |
| Docs legacy TMX vaults | n/a | USDC ≈ 7.1k; WETH ≈ **148** | Not sampled | **MEDIUM** (WETH) / **LOW** (USDC) |

**Both A and B are HIGH.** They matter for different reasons: **B dominates open market GT collateral / FT**; **A dominates vault AUM** and shows the freshest user flow in the sample.

---

## 2. Market priority table

| Rank | Factory | Market | Assets | VaR proxy | Priority |
| --- | --- | --- | --- | --- | --- |
| 1 | B | `0x4a640c87…` | USPC/RLUSD | ~14M USPC collateral + ~12M FT | **HIGH** |
| 2 | B | `0x163c7607…` | USPC/RLUSD | ~11M USPC + ~8.9M FT | **HIGH** |
| 3 | A | `0xaf756012…` | PT-USDat/USDC | ~0.82M col + ~0.66M FT + ~0.20M debt inv. | **HIGH** |
| 4 | A | `0x776b9a62…` | ynRWAx/USDC | ~0.34M col + ~0.29M FT; **hottest** | **HIGH** |
| 5 | B | `0xf61d02ae…` | PT-srUSDat/USDC | ~0.33M col + ~0.28M FT | **MEDIUM** |
| 6 | A | `0x1f5feef7…` | PT-RLP/USDC | ~tens of k | **MEDIUM** |
| … | A/B | long tail | various | &lt;~20k | **LOW** |

Value-at-risk caveat: FT notional ≠ USD TVL one-for-one (especially PT collateral); USPC/RLUSD assumed ~stable for prioritization only.

---

## 3. Vault priority table

| Rank | Parent | Vault | Asset | Approx AUM | Priority |
| --- | --- | --- | --- | --- | --- |
| 1 | VA | TMKR-RLUSD `0x7a84fcb8…` | RLUSD | ≈ **20.7M** | **HIGH** |
| 2 | VA | TermMax-USDC-Vault-V2 `0xf488ccdf…` | USDC | ≈ **3.35M** | **HIGH** |
| 3 | VA | TMX-HCL-USDC `0x17337c22…` | USDC | ≈ **0.67M** | **MEDIUM** |
| 4 | DOCS | TMX-WETH `0xDEB8a9C0…` | WETH | ≈ **148 ETH** | **MEDIUM** |
| 5 | VA | TermMax-WETH-Vault-V2 `0x95fb8760…` | WETH | ≈ **22 ETH** | **MEDIUM** |
| 6 | VA | EDGE-USDC / TMLO-USDC / … | USDC | ~7k–10k | **LOW** |
| 7 | DOCS | TMX-USDC | USDC | ≈ 7.1k | **LOW** |
| 8 | VB | tmXAUt-Gate etc. | — | dust | **LOW** |

---

## 4. Account / position counts (practical)

| Venue | Signal | Count |
| --- | --- | --- |
| B USPC/RLUSD `0x4a64…` | `GT.totalSupply` | 10 |
| B USPC/RLUSD `0x163c…` | `GT.totalSupply` | 16 |
| A PT-USDat | GT supply | 3 |
| A ynRWAx | GT supply | 5 |
| VA funded vaults | `totalAssets>0` | 18 |
| Unique markets with FT>0 | — | 53 A + 7 B |

Full unique depositor enumeration was **not** performed (would require transfer graph indexing).

---

## 5. Combined “where is the money?”

1. **VaultImplA / Factory A vaults** — especially RLUSD + USDC ERC4626 vaults (~**$25M+** stable-equivalent if RLUSD≈$1).  
2. **MarketImplB / Factory B USPC-RLUSD markets** — ~**25M USPC** collateral locked in GTs + large FT claims.  
3. **MarketImplA** sizable PT/ynRWA markets — ~**$1M+** combined open state.  
4. **Legacy TMX-WETH** — material ETH, different code.

---

## 6. Unknowns

| Item | Label |
| --- | --- |
| USD price of USPC / PT collateral | **UNKNOWN** (treat carefully) |
| Order-book inventory beyond market/GT balances | **UNKNOWN** / incomplete |
| Exact share of vault assets inside TermMax orders vs external ERC4626 pools | **UNKNOWN** without per-vault order walk |
| Non-Ethereum deployments | **OUT OF SCOPE for this Ethereum attribution pass** (still unresolved at Immunefi pin level) |
