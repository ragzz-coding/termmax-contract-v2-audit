# Stage 1C — Economic Flow Map

Purpose: map **user fund paths** onto **deployed contracts** that actually hold or account for value. No vulnerability hypotheses.

---

## 1. Master graph (Ethereum mainnet)

```text
                    ┌─────────────────────────────────────┐
                    │ AccessManager 0xDA4aAF85…CFDF         │
                    └───────────────┬─────────────────────┘
                                    │ owns / administers
          ┌─────────────────────────┼─────────────────────────┐
          ▼                         ▼                         ▼
   Factory A 2.0.0           Factory B 2.0.1            VaultFactory A/B
   0xC53aB74E…0987           0xc1E9640F…8B59            0x5b8B26… / 0x5Ad6a6…
          │                         │                         │
          │ CREATE2/clone           │ + WhitelistManager      │ clone
          ▼                         │   0xB84f2a39…f317       ▼
   MarketImplA 2.0.0               ▼                   VaultImpl A/B
   0x0a63f881…486bc         MarketImplB 2.0.1         0x9f1882… / 0x4E2fE5…
          │                 0x37dD629c…1625                  │
          └────────┬───────────────┘                         │
                   ▼                                         ▼
            Market clones (45B)                        Vault clones
         FT / XT / GT / Orders                     asset + optional ERC4626 pool
                   │                                         │
                   ├─ Collateral ERC20 ──held──► GT contract │
                   ├─ Debt ERC20 ──pool/liq──► Market/Orders │
                   └─ FT/XT accounting                       └─ User shares
```

Shared user-facing routers (deployment records + on-chain proxies):

- Router V1: `0xC47591F5c023e44931c78D5A993834875b79FB11`
- Router V2 proxy: `0x324596C1682a5675008f6e58F9C4E0A894b079c7` → impl `0xc98a609d…378c` (`2.0.1`)
- Adapters (JSON B generation): Odos / Pendle / Vault / TerminalVault / TermMaxSwap (see `eth-mainnet-core-v2.json`)

Treasury address observed in `config()` word0 on sampled top markets: `0x719e77027952929ed3060dbffc5d43ec50c1cf79`.

---

## 2. Lending / borrowing path

```text
User
  → (optional) Router V1/V2 + adapters
  → Market.clone (Factory A or B impl)
      → mint GT: collateral pulled into GearingToken (ERC20 balance @ GT)
      → debt / FT-XT accounting inside market + orders
  → interest / fixed-rate via FT curve & order books
  → repay (GT Repay events observed on hot markets)
  → removeCollateral / burn paths on GT
```

**Where funds sit (observed):**

| Location | What | Example |
| --- | --- | --- |
| GT contract | Collateral ERC20 | ~14M USPC on B `0x4a64…` GT |
| Market contract | Debt token inventory (AMM/pool residual) | ~200k USDC on A PT-USDat market |
| FT totalSupply | Lender/fixed-rate claim notional | ~11.9M RLUSD-units on B top market |
| Orders | Maker liquidity (not fully inventoried) | created via `createOrder` |

---

## 3. Trading / AMM path

```text
User / Maker
  → Market.createOrder → Order clone
  → curve cuts / virtual XT reserves
  → buy/sell FT-XT against debt token
  → fee ratios from market config
  → settlement updates FT/XT balances + optional swap callback / router adapters
```

Economic note: large FT supplies with **tiny** `debt.balanceOf(market)` (B USPC/RLUSD) imply most matching liquidity / inventory lives in **orders or external holders**, not the market address alone.

---

## 4. Liquidation path

```text
GT position
  → loanInfo / LTV vs oracle price feeds
  → liquidatable flag in loan config
  → liquidate / flashRepay (GearingToken events V1/V2)
  → collateral seized from GT reserve
  → debt repaid; remainder to liquidator / protocol rules
```

Oracles: generation-split aggregators (docs A vs JSON B `0x16110F65…aBC2`); price-feed adapters deployed per asset (Pendle PT, USPC, etc. under `deployments/eth-mainnet/`).

---

## 5. Maturity / expiry path

```text
Market maturity timestamp (config)
  → FT redeem / GT finalization
  → delivery of remaining collateral proportion
  → vault redeemOrder / redeemAll for vault-owned orders
```

Several A markets show FT supply with **GT supply = 0** and debt≈FT at market — consistent with liquidity-only or post-borrow-closed states still redeemable along FT paths.

---

## 6. Vault path (idle funds + curated orders)

```text
User
  → ERC4626 deposit into Vault clone
  → assets held / allocated to ERC4626 `pool` (third-party yield) and/or TermMax orders on markets
  → curator/guardian/timelock controls (V2 params)
  → withdraw/redeem shares
```

Largest live path today is **Factory A vaults** (TMKR-RLUSD, TermMax-USDC-Vault-V2, …), not Factory B vaults.

Legacy docs TMX-USDC/WETH use a **different vault implementation** (`0x6ac78b7d…`) and a non-VA/VB creator (`0x01D8C1e0…`).

---

## 7. Generation split — which code runs which flow?

| Flow | Dominant live generation | Primary impl addresses |
| --- | --- | --- |
| Largest market GT collateral | **B `2.0.1`** | MarketImplB `0x37dD629c…` |
| Largest vault AUM | **A `2.0.0`** | VaultImplA `0x9f1882Ff…` |
| Most recent sampled user repay/xfer | **A market** ynRWAx | MarketImplA `0x0a63f881…` |
| New market creation policy | **B** whitelist | FactoryB + WhitelistManager |
| Router V2 | Shared `2.0.1` impl | `0xc98a609d…` |

---

## 8. Confidence

| Edge | Confidence |
| --- | --- |
| Factory → market/vault clone linkage | HIGH |
| GT holds collateral ERC20 | HIGH (code + `balanceOf`) |
| Exact order-level liquidity map | MEDIUM / incomplete |
| Oracle address per market | MEDIUM (aggregator generation known; per-market feed graph not fully expanded) |
| Adapter usage on each tx | Not traced tx-by-tx in this stage |
