# Stage 2 — A vs B Differential (Security-Relevant)

**Caveat:** B behavior below mixes (1) live `2.0.1` version strings / addresses, (2) explorer-verified factory constructor shape, (3) HEAD `e314f3f8` as **architectural reference**. Exact B bytecode ≠ HEAD. Commit `82afc5cf…` **not** used.

---

## 1. Summary table

| Area | Generation A (2.0.0) | Generation B (2.0.1) | Security relevance |
| --- | --- | --- | --- |
| Factory ctor | 2-arg; no WL | 3-arg + WhitelistManager | Creation ACL |
| Market create | Admin/owner path | `MARKET_ROLE` + auto MARKET register | Who can spawn markets |
| Vault create | Historically open / factory A | `VAULT_DEPLOYER_ROLE` + ORDER_CALLBACK register | Malicious vault spam |
| Vault protocol WL | **Absent** on live priority vaults (`whitelistManager` reverts) | Present (MARKET/POOL checks) | Curator still powerful on A |
| Router market gate | Older / docs Router V1 shared | V2 `onlyWhitelisted(market)` on core flows | UX safety; bypass via direct market |
| Order expiry | Confirm per impl | HEAD has `orderExpiryTimestamp` in `onlyOpen` | DoS / early close by maker |
| Version strings | Market/Vault `2.0.0` | Market/Vault/Factory `2.0.1`; GT may still report `2.0.0` | Provenance only |
| OrderManager singleton | `0xAEc65F8F…` | `0xf2F2898D…` | **Different code bodies** — must not assume identical accounting fixes |
| Economic weight | Vault AUM dominant | Market GT collateral dominant | Prioritize different bugs |

---

## 2. Do **not** assume B is safer

Whitelist layers reduce **unauthorized integration** risk (router/vault pointing at random markets). They do **not**:

- Fix vault virtual-interest solvency  
- Fix redeem/delivery math  
- Fix GT liquidation sizing  
- Prevent permissionless `createOrder` on a listed market  
- Prevent maker-set malicious pools on maker-owned orders  

An accounting bug in MarketImpl/OrderManager can be **worse on B** if B holds larger market TVL (USPC/RLUSD).

---

## 3. Changes introduced in whitelist era (git, for auditor orientation)

From public history (not claiming live B equals these commits):

| Theme | Commits / notes |
| --- | --- |
| WhitelistManager + factory register | `ce6387b`, PR #24 `c2adff6` |
| Vault 2-arg + WL checks | `5347758` |
| Router market WL | `fd63cc0` |
| AccessManager roles on factories | `174a363` |
| Version bump 2.0.1 | `0bebdc5`, `d6f0b1e` |
| Order expiry | `44b955c` |
| Later HEAD-only: virtualXt APR + half-liq decimals | `66f7942` — **may be absent on live B** |

---

## 4. Differential attack questions

1. Can an attacker exploit **A vaults** lacking protocol WL more easily than B vaults? (Only if curator path bypasses timelock or local list is insufficient.)  
2. Can **B markets** be used safely via Router while still attacked via **direct** market entry?  
3. Did half-liquidation / APR fixes land on live MarketImplB / OrderManagerB? (Bytecode compare required before assuming fix.)  
4. Are OrderManagerA and OrderManagerB both vulnerable to near-maturity interest inflation?  
5. Does B factory auto-whitelist create a trust dependency such that `MARKET_ROLE` compromise lists attacker markets for Router users?

---

## 5. Production mapping

| Risk class | Primary gen to stress |
| --- | --- |
| Vault share/interest solvency | **A** (TMKR-RLUSD, USDC V2) |
| GT collateral / liquidations / redeem | **B** (USPC/RLUSD) then A large markets |
| Whitelist bypass / router deputy | **B** |
| Permissionless createOrder footguns | Both |
| Legacy TMX vault impl | Neither VA/VB — separate |
