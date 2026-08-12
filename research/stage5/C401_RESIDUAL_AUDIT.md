# STAGE 5 — FINAL HISTORICAL RESIDUAL AUDIT (C-4B-01)

**Router V2:** `0x324596C1682a5675008f6e58F9C4E0A894b079c7`  
**Deploy block:** `24,696,192`  
**Audit block range:** deploy → `25,738,686` (latest at query time)  
**Queried:** 2026-08-12 UTC  
**RPC:** `https://gateway.tenderly.co/public/mainnet` (archive `balanceOf` + receipt logs)

**Scope:** Evidence-only. No PoC changes. No live transactions. No exploit attempts. C-4B-01 only.

---

## CLASSIFICATION

# NO THIRD-PARTY RESIDUAL FOUND

---

## Question answered

> Did production Router V2 ever **finish a legitimate transaction** with an asset balance that belonged economically to a user/protocol party and remained available to `useBalanceOnchain`?

**No.** Across all **132** Etherscan-listed inbound Router transactions (the complete production call set), every token that transited the Router during execution had **`balanceOf(Router) == 0` at end-of-block** for that transaction.

Priority assets (USDC, USDT, WETH, DAI, WBTC, RLUSD) and TermMax-native assets (FT, PT, GT, sUSDe, Pendle PT, etc.) all cleared to zero after every sampled legitimate operation including **`flashRepayFromColl`** with live Okx adapter calldata.

---

## Method

### 1. Transaction universe

| Source | Count | Notes |
|---|---|---|
| Etherscan inbound tx list (pages 1–3, cached via WebFetch) | **132** | Complete production Router call set |
| `Transfer` log scan TO Router (deploy → latest, 2000-block chunks) | 159 unique tx hashes | Superset includes non-Router-call spam |
| `Transfer` log scan FROM Router | 90 unique tx hashes | Same |
| Combined analyzed | **179** txs | 132 legitimate + 47 log-only extras |

Log scan completed with **zero RPC chunk errors** on Tenderly (2000-block `eth_getLogs` windows).

### 2. Per-transaction reconstruction (each of 132 + extras)

For every analyzed transaction:

1. **Router balance before** — `balanceOf(Router)` at `block - 1` for each token appearing in receipt `Transfer` logs involving Router
2. **Incoming transfers** — `Transfer` events with `to == Router`
3. **Router execution** — tx `to`, selector, caller (`from`), status
4. **Outgoing transfers** — `Transfer` events with `from == Router`
5. **Router balance after** — `balanceOf(Router)` at `block` end
6. **Remainder / economic owner** — if `after > 0`, trace net in/out and primary inbound source (not inferred from a single transfer alone)

### 3. Lifetime balance sampling

`balanceOf(Router)` for USDC, USDT, WETH, DAI, WBTC, RLUSD sampled at:

- Every **2,000 blocks** from deploy through latest (**570** samples)
- Every block containing a Router tx (**132** additional samples)

**Nonzero priority-token samples: 0**

---

## Results — legitimate production transactions (132/132)

### Method breakdown (inbound Router calls)

| Selector | Method (Etherscan label) | Count |
|---|---|---|
| `0xa3b2baf6` | `swapTokens` | 41 |
| `0x4a8f69be` | `borrowTokenFromCollateral` | 34 |
| `0xc471f59b` | `rolloverGt` | 30 |
| `0xe818cc6d` | `swapAndRepay` | 19 |
| `0x6a209b4e` | `flashRepayFromColl` | 5 |
| `0xf2fde38b` / `0x4f1ef286` / `0x60806040` | admin (ownership / upgrade / deploy) | 3 |

**123/132** txs emitted at least one Router-involved ERC-20 `Transfer`. **9** txs (failed/reverted swaps or GT-only admin paths) had no Router token movements but still showed zero residual by construction.

### Post-transaction residual on legitimate txs

| Metric | Result |
|---|---|
| Txs with any `balance_after > 0` for touched token | **0 / 132** |
| USDC/USDT/WETH/DAI/WBTC/RLUSD residual after any legit tx | **0** |
| TermMax FT/PT/GT residual after any legit tx | **0** |
| Okx-path sample (`flashRepayFromColl` `0xbb822e0d…`) USDC after | **0** (USDC in `70,810,132` → out `51,237,437` + `19,572,695`; net zero on Router) |

### Detailed examples (previously hand-audited + machine-confirmed)

#### `swapTokens` — `0x003edfb0…` (block `25,644,163`)

| Stage | FT:RLUSD/USPC |
|---|---|
| Before | 0 |
| In | `121,912,433,248,224,676` from user `0xb70d15a4…` |
| Out | same amount |
| After | **0** |

#### `flashRepayFromColl` (Okx production) — `0xbb822e0d…` (block `25,615,588`)

| Token | Before | In | Out | After |
|---|---|---|---|---|
| USDC | 0 | 70,810,132 | 51,237,437 + 19,572,695 | **0** |
| sUSDe / PT / GT | 0 | matched in/out | matched in/out | **0** |

Calldata includes production Okx adapter `0x8fE56ef6…`. Router exercised real user collateral/debt tokens; **no stealable remainder**.

#### `swapAndRepay` — `0x10e96646…` (block `25,669,046`)

USDC and FT:USDC/ynRWAx transited Router; **after = 0** for both.

---

## Results — log-scan superset (47 non-Router-call extras)

The Transfer log scan surfaced **7** transactions with **`balance_after > 0`** on Router for obscure ERC-20s. **None are legitimate Router operations:**

| Tx | Calls Router? | In Etherscan 132? | Residual token | Residual amount | Assessment |
|---|---|---|---|---|---|
| `0x0985908d…` | **No** (`to_router=false`) | No | `0x2b591e99…` | `100,000,000` | Spam airdrop to Router address |
| `0x3d6333f4…` | **No** | No | `0xc80b4457…` | `10^29` | Spam (fixed vanity magnitude) |
| `0x43b55112…` | **No** | No | `0xc80b4457…` | `10^29` | Spam |
| `0x8fc6bf6c…` | **No** | No | `0xc80b4457…` | `10^29` | Spam |
| `0xad61d855…` | **No** | No | `0xc80b4457…` | `10^29` | Spam |
| `0xca38bd7c…` | **No** | No | `0xc80b4457…` | `10^29` | Spam |
| `0xe866fed9…` | **No** | No | `0xc80b4457…` | `10^29` | Spam |

These txs emit `Transfer(to=Router)` from **unrelated contracts** (selectors `0xa9dfb838`, `0xc73a2d60`) without invoking Router entrypoints. They are **not** user/protocol flows through TermMax Router execution. They do **not** satisfy the audit question.

**No priority asset or TermMax-native token** appeared in any end-of-block residual anywhere in the reconstructed history.

---

## Lifetime block-end balances (priority tokens)

| Token | Samples | Nonzero samples |
|---|---|---|
| USDC | 702 | **0** |
| USDT | 702 | **0** |
| WETH | 702 | **0** |
| DAI | 702 | **0** |
| WBTC | 702 | **0** |
| RLUSD | 702 | **0** |

Consistent with prior `_c401_historical_balance_samples.json` and `_c401_mainnet_balances.json` ($0 current holdings).

---

## `useBalanceOnchain` reachability

The code path allows a **later** caller to spend Router-held ERC-20 via `useBalanceOnchain=true` + Okx delegatecall (C-4B-01 mechanism, proven in fork PoC).

**Production history shows no durable Router inventory** from legitimate txs for any economically meaningful token. Therefore:

- There is **no observed production state** where a stranger could drain **another user's leftover** without artificial seeding.
- In-flight user funds during a victim's own tx remain protected by `nonReentrant` (separate finding; unchanged).

---

## Evidence gaps (documented, not blocking)

| Gap | Impact on classification |
|---|---|
| Etherscan direct API/curl blocked (403); tx list from WebFetch cache | **132/132** txs recovered and analyzed — full inbound set |
| Mid-block transient balance (intra-tx only) | Cannot persist to `useBalanceOnchain` in a **later** tx; not eligible Immunefi "at-rest" impact |
| Obscure/spam ERC-20 not in priority list | 7 spam residuals found; **zero value**, not user/protocol assets |
| Internal ETH balance | Router ETH always 0 in samples |

**Not classified as INSUFFICIENT HISTORICAL EVIDENCE** because the complete 132-tx production call set was reconstructed with archive balances and receipt logs, supplemented by full-range log scan and 702 block-end samples per priority token.

---

## Artifacts

| File | Description |
|---|---|
| `research/stage5/C401_RESIDUAL_AUDIT.md` | This report |
| `research/stage5/_c401_residual_audit_data.json` | Machine-readable per-tx accounting + classification |
| `research/stage5/_c401_etherscan_tx_hashes.json` | Complete 132 inbound tx hash list |

---

## Decision input (for Immunefi fee)

| Outcome | Implication |
|---|---|
| **NO THIRD-PARTY RESIDUAL FOUND** ← **this audit** | Do **not** pay submission fee on current economic-impact theory. C-4B-01 primitive remains real in code/PoC, but production has not left attacker-reachable third-party balances. |
| REAL THIRD-PARTY RESIDUAL FOUND | Would rebuild economic proof around observed production state |
| INSUFFICIENT HISTORICAL EVIDENCE | Risk decision only |

---

## Integrity

```
git status      → clean after commit (PoC/submodule untouched)
git diff        → research/stage5 artifacts only
git submodule   → termmax-contract-v2 @ e314f3f (unchanged)
```

No mainnet/testnet transactions sent. No PoC modification. Investigation complete — **stop here**.
