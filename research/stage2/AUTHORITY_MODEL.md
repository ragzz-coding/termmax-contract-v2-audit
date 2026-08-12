# Stage 2 — Authority Model

---

## 1. Generation A (2.0.0) — observed live shape

| Component | Auth model (live / history) |
| --- | --- |
| Factory A | Admin/Ownable-style creation; **no** `WithWhitelistCheck` |
| MarketImpl A | `onlyOwner` config; permissionless user mint/burn/issue/redeem/createOrder while open |
| VaultImpl A | Curator/guardian/timelock; **`whitelistManager()` reverts`** on priority vaults |
| OrderManager A | `0xAEc65F8F…4b41` via vault immutable |
| Protocol whitelist | **Not** enforced on A vault path |

Implication: A vault market/pool safety depends on **vault-local** whitelist + curator/timelock, not WhitelistManager.

---

## 2. Generation B (2.0.1) — HEAD reference + live version strings

| Component | Auth model |
| --- | --- |
| Factory B | `hasRole(MARKET_ROLE)`; ctor binds WhitelistManager; `_registerAddress` → MARKET |
| VaultFactory B | `VAULT_DEPLOYER_ROLE`; registers vaults as **ORDER_CALLBACK** |
| VaultImpl B | Protocol `WhitelistManager` checks **and** local `_marketWhitelist` |
| OrderManager B | `0xf2F2898D…Ad24` |
| Router V2 | `onlyWhitelisted(market)` on leverage/borrow/flash/rollover; adapters ADAPTER module |
| MakerHelper | Market whitelist on placeOrder; POOL + ORDER_CALLBACK validation |
| WhitelistManager | `WHITELIST_ROLE` / AccessManager; UUPS owner upgrades |

---

## 3. Roles (B / HEAD `Roles.sol`)

- `WHITELIST_ROLE`
- `MARKET_ROLE`
- `VAULT_DEPLOYER_ROLE`
- `POOL_DEPLOYER_ROLE`
- `TERMMAX_*_FACTORY_ROLE`
- Stable ERC4626 deployer roles

`WithAccessManagerRole`: `msg.sender == ACCESS_MANAGER` bypasses role check (intended governance path).

---

## 4. What whitelist does **not** gate

Even on B:

- Direct `TermMaxMarket` / `TermMaxOrder` / GT user functions  
- Permissionless `market.createOrder`  
- MakerHelper `mint`/`burn` (no market whitelist)  
- Router `swapTokens` (adapters checked; market not always)  
- Order `setPool` / `setGeneralConfig(swapTrigger)` by maker (MakerHelper path checks; raw order owner path does not)

---

## 5. Confused-deputy candidates

| Pattern | Deputy | Principal risk |
| --- | --- | --- |
| Router `adapter.delegatecall` | Router | Malicious/buggy whitelisted adapter |
| Order `swapTrigger.afterSwap` | Order/vault | Hostile trigger if maker sets arbitrarily |
| Vault as maker on permissionless createOrder | Vault ownership of unexpected order | Mitigated by `_orderMaturityMapping` on `afterSwap` |
| Factory `_registerAddress` auto-whitelist | WhitelistManager | Compromised factory role ⇒ silent MARKET approval |
| GT `repay` by anyone | GT | Griefing repay / fee dynamics (usually not theft) |

---

## 6. Privileged vs unprivileged attacker

Stage 2 **Immunefi-eligible** focus: **unprivileged** or economically realistic actors (users, liquidators, makers of their own orders, flash-loan armed EOAs).

Privileged assumptions (out of scope unless broken timelock/ACL bug):

- AccessManager admin compromise  
- Curator + guardian collusion through timelock as designed  
- Honest whitelist misconfiguration without code defect  

---

## 7. msg.sender-sensitive surfaces (checklist)

- GT: `isOwnerOrDelegate` on flashRepay/removeCollateral/merge  
- Market: `burn(owner,…)`, `redeem(ftOwner,…)`, `leverageByXt(xtOwner,…)` allowance burns  
- Vault: ERC4626 owner/allowance; curator-only order ops  
- Order: `onlyOwner` maker ops; swaps permissionless  
- Router: callback transient store `onlyCallbackAddress`
