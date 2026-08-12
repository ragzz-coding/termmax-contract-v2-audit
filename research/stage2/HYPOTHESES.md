# Stage 2 — Hypotheses

Confidence: HIGH / MEDIUM / LOW — not inflated.  
Kill aggressively when no Immunefi-eligible path.

Source labels used in evidence: `LIVE`, `EXPLORER`, `HEAD_REF`, `GIT_HISTORY`, `INFERRED_A`.

---

## Surviving candidates (need Stage 3 to confirm/refute)

### H-01 — Near-maturity vault interest inflation → share-price / solvency fault

| Field | Content |
| --- | --- |
| **ID** | H-01 |
| **Title** | Vault `afterSwap` annualized interest explodes as `maturity - block.timestamp` → 1 |
| **Affected generation** | **A primary** (OrderManagerA on TMKR-RLUSD / USDC V2); B vaults secondary (low TVL) |
| **Affected contract** | `OrderManagerV2.afterSwap` (LIVE OrderManagerA `0xAEc65F8F…`); VaultImplA |
| **Attacker capability** | Unprivileged taker swapping against a vault-owned order near market maturity; possibly combined with depositor role |
| **Attack sequence** | 1) Vault has open order nearing maturity 2) Attacker executes large swap with `deltaFt > 0` 3) `deltaAnnualizedInterest = ftChanges * 365 days / (maturity - now)` becomes huge 4) Subsequent accrual increases `_accretingPrincipal` / `totalAssets` 5) Attacker redeems shares for assets exceeding economic claim, or remaining LPs cannot withdraw |
| **Violated invariant** | I-VAULT-INTEREST, I-VAULT-SOLVENCY |
| **Economic impact** | Theft of vault assets / yield from other LPs; or temporary/permanent freeze of remaining funds |
| **Immunefi category** | Direct theft of user funds; theft of unclaimed yield; temporary/permanent freezing |
| **Required assumptions** | Vault order still swappable sufficiently close to maturity; OrderManagerA implements same division as HEAD_REF; liquid assets exist to pay inflated redeemers; minApy/locked checks do not fully block |
| **Evidence** | HEAD_REF `OrderManagerV2.sol` lines ~292–327; LIVE vaults use OrderManagerA; Stage 1C vault TVL HIGH |
| **Counterarguments** | `onlyOpen`/market `isOpen` may prevent swaps too close; `_checkLockedFt` / `_checkApy` may revert; interest may not realize into withdrawable assets before maturity pop; OrderManagerA bytecode may differ from HEAD |
| **Kill condition** | Show OrderManagerA lacks this formula; or prove swaps impossible when denominator small; or prove principal cannot exceed redeemable assets under all paths |
| **PoC requirement** | Local fork: warp near maturity, swap on vault order, compare `totalAssets` vs liquid assets vs redeem success |
| **Confidence** | **MEDIUM** |

---

### H-02 — Vault virtual `totalAssets` exceeds liquid assets → temporary freezing of LP funds

| Field | Content |
| --- | --- |
| **ID** | H-02 |
| **Title** | ERC4626 withdraw reverts while share price implies solvency (funds stuck until curator acts) |
| **Affected generation** | **A** (high vault TVL) |
| **Affected contract** | VaultImplA / OrderManagerA |
| **Attacker capability** | Passive (grief) or none (emergent after normal trading); unprivileged depositor as victim |
| **Attack sequence** | Assets locked in orders/FT; accrued virtual interest raises `totalAssets`; `withdraw`/`redeem` attempts pool/idle transfer and reverts; users cannot exit |
| **Violated invariant** | I-VAULT-SOLVENCY (availability form) |
| **Economic impact** | Temporary freezing of funds (possibly prolonged) |
| **Immunefi category** | Temporary freezing of funds |
| **Required assumptions** | Protocol considers this a bug rather than designed illiquidity; `maxWithdraw` does not correctly reflect liquidity |
| **Evidence** | `totalAssets` uses preview principal not liquid balance (HEAD_REF Vault); Morpho-style vault design |
| **Counterarguments** | Likely **design** (curator manages liquidity); `withdrawFts` escape hatch; Immunefi may reject “illiquid by design” |
| **Kill condition** | Confirm maxWithdraw/liquidity design intent in docs + no false solvency signaling exploitable for theft |
| **PoC requirement** | Fork showing user cannot exit while UI/totalAssets shows balances, without curator |
| **Confidence** | **LOW–MEDIUM** (impact real; eligibility uncertain) |

---

### H-03 — GT `delivery` uses ERC20 balance enabling redeem/liquidation imbalance under shortfall

| Field | Content |
| --- | --- |
| **ID** | H-03 |
| **Title** | Post-maturity delivery ignores loanMapping; shortfall/donation changes FT holder claims |
| **Affected generation** | **B primary** (large USPC collateral on GT); A also |
| **Affected contract** | `GearingTokenWithERC20V2._delivery`; Market `redeem` |
| **Attacker capability** | FT holder at redeem; optional donor |
| **Attack sequence** | If GT ERC20 balance &lt; sum(loans) due to prior bug/exploit, redeemers race for remaining; if balance &gt; sum(loans) via donation, FT holders receive donation (not theft) |
| **Violated invariant** | I-GT-COL, I-REDEEM |
| **Economic impact** | Theft only if shortfall created by attacker; otherwise grief/race |
| **Immunefi category** | Direct theft **if** attacker can force shortfall; else likely invalid |
| **Required assumptions** | Reachable path to make balance &lt; accounting without already owning the collateral |
| **Evidence** | HEAD_REF `_delivery` uses `balanceOf(this)` |
| **Counterarguments** | Without a shortfall bug, donation is gift; design may intentionally pool collateral for FT holders after maturity |
| **Kill condition** | No unprivileged path to create unbacked GT accounting |
| **PoC requirement** | Only if paired with a shortfall-creating bug |
| **Confidence** | **LOW** standalone; **MEDIUM** if combined with another GT accounting flaw |

---

### H-04 — Liquidation sizing / half-threshold decimals mismatch (A vs B drift)

| Field | Content |
| --- | --- |
| **ID** | H-04 |
| **Title** | Incorrect maxRepayAmt / collateral seizure due to decimal scaling in liquidation |
| **Affected generation** | Possibly **A** and/or **B** depending on whether `66f7942`-class fix is present |
| **Affected contract** | GT impl used by market clones |
| **Attacker capability** | Unprivileged liquidator |
| **Attack sequence** | Trigger liquidation; repayAmt/collateral math overpays liquidator |
| **Violated invariant** | I-LIQ |
| **Economic impact** | Theft of borrower collateral |
| **Immunefi category** | Direct theft of user funds |
| **Required assumptions** | Live GT bytecode still has flawed scaling; profitable after fees |
| **Evidence** | GIT_HISTORY `66f7942` “adjust half liquidation logic”; HEAD_REF comments say collateralValue in base decimals |
| **Counterarguments** | Fix may already be on live impls; rewards capped by `min(collateralAmt * repay/debt)` |
| **Kill condition** | Bytecode/source compare shows safe math on live GT for priority markets |
| **PoC requirement** | Fork liquidate on B USPC market or A PT market with controlled prices **only if** TermMax pricing path defective — avoid pure oracle-manipulation claims |
| **Confidence** | **LOW–MEDIUM** |

---

### H-05 — Router adapter delegatecall privilege escalation

| Field | Content |
| --- | --- |
| **ID** | H-05 |
| **Title** | Whitelisted adapter allows arbitrary call/storage write stealing router-held tokens |
| **Affected generation** | B-tagged Router V2 (shared) |
| **Affected contract** | RouterV2 impl `0xc98a609d…`; adapters (Odos/Pendle/Vault/…) |
| **Attacker capability** | User crafting `SwapUnit` data |
| **Attack sequence** | Enter router flow; adapter delegatecall trusts user `swapData`; bypass selector/amount binding; drain router or approve attacker |
| **Violated invariant** | I-AUTH |
| **Economic impact** | Direct theft (in-flight user funds; possibly approvals) |
| **Immunefi category** | Direct theft of user funds |
| **Required assumptions** | Specific adapter insufficiently validates token/amount/recipient; adapter is whitelisted |
| **Evidence** | HEAD_REF `_executeSwapUnits` delegatecall; adapters decode user bytes (e.g. OdosV2AdapterV2) |
| **Counterarguments** | V2 adapters scale amounts and force recipient; selector allowlists on some adapters; prior audits fixed many issues |
| **Kill condition** | Per-adapter review shows hard binding of tokenIn/amountIn/recipient with no free call surface |
| **PoC requirement** | Unit/fork PoC against a concrete adapter |
| **Confidence** | **MEDIUM** as a class; **LOW** until a concrete adapter gap is named |

---

### H-06 — Flash callback reentrancy across markets/vaults

| Field | Content |
| --- | --- |
| **ID** | H-06 |
| **Title** | `leverageByXt` / `flashRepay` callback mutates sibling protocol state unsafely |
| **Affected generation** | Both |
| **Affected contract** | Market, GT, Vault, Router |
| **Attacker capability** | Flash receiver contract |
| **Attack sequence** | During callback, interact with another market/vault/order to desync accounting before outer function completes |
| **Violated invariant** | Depends on concrete desync |
| **Economic impact** | Theft / insolvency if found |
| **Immunefi category** | Direct theft / freezing |
| **Required assumptions** | `nonReentrant` is per-contract not cross-contract; profitable desync exists |
| **Evidence** | Callbacks before final pulls; cross-contract reentrancy classic |
| **Counterarguments** | OZ reentrancy per contract; many state finalizations revert on failure; prior audits |
| **Kill condition** | No profitable cross-contract state break under reentrancy |
| **PoC requirement** | Explicit multi-contract PoC |
| **Confidence** | **LOW** until concrete path |

---

## Killed / rejected hypotheses

### K-01 — “Whitelist missing on A means anyone can steal vault funds”
**Kill reason:** A vaults still have curator/timelock/local market list. Missing protocol WL ≠ unprivileged drain. Privileged curator abuse is not automatically in-scope.

### K-02 — “Permissionless `createOrder` steals market funds”
**Kill reason:** Maker controls own order liquidity. Victims must choose the order. No direct market escrow theft shown.

### K-03 — “Oracle price wrong ⇒ instant Critical”
**Kill reason:** Immunefi excludes incorrect third-party oracle data. Survives only with TermMax integration defect (stale heartbeat ignored, decimal bug, etc.). Not pursued as standalone.

### K-04 — “HEAD bytecode bugs apply unchanged to live B”
**Kill reason:** Violates source discipline; B ≠ HEAD; `82afc5cf` unresolved.

### K-05 — “Factory B auto-whitelist alone is a vuln”
**Kill reason:** Requires compromised `MARKET_ROLE` / factory role — privileged.

### K-06 — “FT fee mint is insolvency”
**Kill reason:** Designed protocol fee; treasurer holds FT; dilutes intentionally.

### K-07 — “Donation to GT/vault is theft”
**Kill reason:** Attacker loses value; may enable grief, not theft of others without further bug.

### K-08 — “Admin UUPS upgrade is the bug”
**Kill reason:** Trusted upgrade path unless auth broken.

---

## Ranking for Stage 3 authorization

| Priority | ID | Confidence | Why |
| --- | --- | --- | --- |
| 1 | H-01 | MEDIUM | Clear formula risk + A vault TVL |
| 2 | H-05 | MEDIUM (class) | Historic adapter critical class; needs concrete target |
| 3 | H-02 | LOW–MEDIUM | Freeze eligibility ambiguous |
| 4 | H-04 | LOW–MEDIUM | Needs live bytecode confirmation |
| 5 | H-03/H-06 | LOW | Need companion bugs |

**No hypothesis is HIGH confidence.** None is authorized for Stage 3 automatically without an explicit go-ahead; strongest analytical survivors are **H-01** and **H-05 (concrete adapter TBD)**.
