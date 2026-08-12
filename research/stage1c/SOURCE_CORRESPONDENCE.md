# Stage 1C — Source Correspondence

Question: **Can we identify the source code implementing contracts that currently hold user funds?**

Short answer: **Partially.** Live implementations are identifiable as addresses + explorer-verified families + clone targets. Exact match to submodule `main` HEAD (`e314f3f8…`) **fails** for core factories/impls. Factory B’s recorded commit `82afc5cf…` remains **missing**.

---

## 1. Method

- `eth_getCode` runtime keccak (full + CBOR-stripped heuristic)
- EIP-1167 clone decoding → implementation address
- Compare to local `forge` artifacts under `termmax-contract-v2/out/` at HEAD
- Cross-check Stage 1B explorer verification notes (Factories A/B verified on Blockscout)

No commit guessing. No bytecode patching.

---

## 2. Clone → implementation (highest-value instances)

| Instance | Runtime | Decoded impl | Impl `getVersion` |
| --- | --- | --- | --- |
| B market `0x4a640c87…` | 45B EIP-1167 | `0x37dD629c59ceE0e20d9d21ff582AD96E1A7A1625` | `2.0.1` |
| B market `0x163c7607…` | 45B | same MarketImplB | `2.0.1` |
| A market `0xaf756012…` | 45B | `0x0a63f881db0C009272B980Fab80EAf666B6486bc` | `2.0.0` |
| A market `0x776b9a62…` | 45B | same MarketImplA | `2.0.0` |
| VA vaults (TMKR-RLUSD, TermMax-USDC-Vault-V2, …) | 45B | `0x9f1882FfBb007DD275C931ac302CfA97A4cEaa1D` | `2.0.0` |
| VB vaults | 45B | `0x4E2fE5F58df64368636DB6d9A9e728063585c78D` | `2.0.1` |
| Docs TMX-USDC / TMX-WETH | 45B | `0x6ac78b7d787b5ddde1b342a1346fb545acf44e01` | `getVersion` reverts |

---

## 3. Core contract vs HEAD artifact

| On-chain contract | Runtime len | Match HEAD artifact? | Notes |
| --- | --- | --- | --- |
| Factory A | 3049 | **No** (HEAD factory artifact 4514) | Older 2.0.0 shape; explorer-verified |
| Factory B | 4514 | **Size match only** — keccak **≠** HEAD `TermMaxFactoryV2` | Immutables + source drift / missing commit |
| MarketImplA | 15111 | **No** (HEAD market 15096) | |
| MarketImplB | 15084 | **No** (HEAD 15096) | Closest generation to HEAD architecture |
| VaultFactoryA | 1728 | **No** (HEAD VF 3475) | |
| VaultFactoryB | 3475 | Size match; keccak **≠** HEAD | |
| VaultImplA | 20887 | **No** (HEAD vault 21552) | |
| VaultImplB | 21527 | **No** (HEAD 21552) | Close size delta (−25 bytes) |
| RouterV2 proxy | 130 | N/A (proxy) | Impl `0xc98a609d…` version `2.0.1` |
| WhitelistManager proxy | 130 | N/A | Impl version `2.0.1` |

**HEAD is useful for architecture review of the 2.0.1 family, not as a proven bytecode pin for live funds.**

---

## 4. Per-contract source labels

| Contract | Source label | Evidence |
| --- | --- | --- |
| Factory A | **Verified explorer source (2.0.0)** + broadcast `DeployCoreV2_20251002` | Stage 1B + on-chain version |
| MarketImplA / A market clones | **Tied to Factory A generation**; explorer/impl version `2.0.0` | Clone target |
| VaultImplA / VA vaults | **Factory A vault generation `2.0.0`** | Clone + `getVersion` |
| Factory B | **Verified explorer source (2.0.1)**; deployment JSON commit **MISSING** | `82afc5cf…` unresolved |
| MarketImplB / B market clones | **Factory B generation `2.0.1`**; **SOURCE ≠ HEAD bytecode** | Clone + keccak mismatch |
| VaultImplB | **Factory B generation `2.0.1`**; ≠ HEAD bytecode | |
| Docs TMX vaults / impl `0x6ac78b7d…` | **`SOURCE UNRESOLVED` relative to VA/VB/HEAD** | Different impl; creator `0x01D8C1e0…` not VA/VB |
| Router V2 impl | Version `2.0.1`; exact commit **unresolved** | Proxy + version string |

---

## 5. Audit provenance (correlation only — not findings reuse)

| Material | Relation to live cores |
| --- | --- |
| ABDK Phase 1 / 2 / 3 PDFs (Term Structure audits repo) | Historical TermMax lineage; **not** proven equal to MarketImplB/VaultImplB bytecode |
| ABDK TermMax V2 PDF (public ABDK mirror) | V2-era; commit mapping to A vs B **unknown** |
| ABDK TMX PDF | Tokenomics/TMX-focused; weak link to market/vault fund paths |
| Cantina competition / portfolio (2024–2025) | Earlier scopes / marked-fixed portfolio items; **unknown** whether identical to live A or B impls |

### Labels for active cores

| Core | Audit-version label |
| --- | --- |
| Factory A + MarketImplA + VaultImplA | **unknown exact audit commit** — pre/parallel to B; treat as **possibly audited V2.0.0-era**, not proven |
| Factory B + MarketImplB + VaultImplB | **post-A / 2.0.1**; JSON cites missing commit — label **`unknown` / likely post-audit modifications** relative to published ABDK V2 PDF |
| Legacy TMX vault impl | **unknown** |
| Router V2 `2.0.1` | **unknown** |

Do not treat audit PDFs as a substitute for bytecode-commit pinning.

---

## 6. Practical consequence for Stage 2

For contracts holding funds:

1. Prefer **on-chain implementation addresses** + **explorer-verified source** for the matching version string (`2.0.0` vs `2.0.1`).
2. Use repo HEAD only as **adjacent** 2.0.1 reference, with explicit mismatch notes.
3. Keep A and B as **separate implementation review targets**.
4. Mark legacy TMX vault impl `SOURCE UNRESOLVED` unless explorer source for `0x6ac78b7d…` is pulled and matched.

---

## 7. Still missing for a perfect pin

1. Public recovery of `82afc5cf998559008bd5fc339dff30cbdf7d2e1f`
2. Bytecode-equal local build for MarketImplB / VaultImplB / Factory B
3. Verified source blob for legacy vault impl `0x6ac78b7d…`
4. Immunefi commit/address pin (out of band)
