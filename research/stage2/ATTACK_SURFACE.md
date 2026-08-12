# Stage 2 — Attack Surface

Ranked by combination of **reachability** (unprivileged) × **fund proximity** (Stage 1C TVL) × **mechanism danger**.

---

## P0 — Highest

### P0-1 Vault virtual accounting (Gen A OrderManager)
- Contracts: VaultImplA, OrderManagerA, TMKR-RLUSD, TermMax-USDC-Vault-V2  
- Entry: deposit/withdraw/swap-triggered `afterSwap`  
- Danger: `totalAssets` virtual; near-maturity `/ (maturity - ts)` interest; locked FT checks  
- Impact classes: temporary freeze, insolvency, theft of yield  

### P0-2 GT collateral + liquidation + redeem delivery (Gen B markets)
- Contracts: MarketImplB, GT clones, USPC/RLUSD markets  
- Entry: liquidate, repay, redeem, flashRepay  
- Danger: balance-based delivery; liquidation reward math; FT-vs-debt repay  
- Impact: theft of collateral, unfair liquidation, redeem insolvency  

### P0-3 Flash leverage / flash repay callbacks
- Contracts: MarketImpl A/B, GT, RouterV2  
- Entry: `leverageByXt`, `flashRepay`, router wrappers  
- Danger: funds leave before callback completes; external reentrancy to sibling contracts  
- Impact: theft if accounting finalized unsafely (need concrete break)

### P0-4 Router adapter delegatecall
- Contracts: RouterV2 impl, whitelisted adapters  
- Entry: `swapTokens` / flash paths  
- Danger: adapter runs with router storage/balance authority  
- Impact: direct theft if adapter validation insufficient  

---

## P1 — High

### P1-1 Order pool / swapTrigger (maker-controlled)
- Permissionless createOrder; raw `setPool` without WL  
- Self-harm unless victims route through malicious order  

### P1-2 Vault bad-debt claiming
- `dealBadDebt` proportional to vault collateral balance  
- Donation / ordering games  

### P1-3 Redeem reserve burn mechanics
- Correctness vs preview; multi-redeemer rounding  

### P1-4 Dual whitelist confusion (B)
- Protocol vs vault-local lists; Router assumes listed markets safe  

---

## P2 — Medium / contextual

### P2-1 Fee FT mint breaking FT/XT symmetry (design)  
### P2-2 Permissionless createOrder spam (availability / UX)  
### P2-3 Oracle mis-configuration (only with TermMax integration bug)  
### P2-4 Privileged AccessManager / curator rug (likely OOS)  
### P2-5 Legacy TMX vault different impl (secondary TVL)  

---

## Explicitly de-prioritized

- Dead empty markets (FT=0)  
- Pure documentation mismatches  
- “Admin can pause” without unexpected bypass  
- Third-party oracle reporting wrong price **without** TermMax code defect  
- Missing commit archaeology as a vulnerability
