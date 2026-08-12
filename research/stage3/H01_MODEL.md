# H-01 MODEL (Stage 3)

## Scope
- Hypothesis: **H-01 near-maturity `afterSwap` interest inflation**
- Generation: **A / v2.0.0 only**
- Authorized targets:
  - `OrderManagerA`: `0xAEc65F8F45b93e2De4Cde40CBEF9CAC8E3345b41`
  - Vault surface: `TermMax-USDC-Vault-V2` `0xF488ccdf04079cC03183cDB6A147d12Cf97F9317`
  - Secondary requested surface: `TMKR-RLUSD` `0x7a84fcb839beb377861001c6339a986b9e6d6d68`

## Fork model
- RPC source type: public, unauthenticated mainnet RPC via local Anvil fork
- Fork mode: local-only (`anvil`), **no mainnet tx broadcast**
- Fork block: `25583000`

## Exact path under test
`attacker swap` -> `Order(0x3693...341b).swapExactTokenToToken` ->
`Vault(0xF488...).afterSwap(...)` ->
`OrderManagerA.afterSwap(asset, ftReserve, xtReserve, deltaFt, deltaXt)` ->
`_accruedInterest()` / `_maturityToInterest` / `_annualizedInterest` updates ->
`vault totalAssets/maxWithdraw accounting`

## Concrete production contracts used
- Vault (A): `0xF488ccdf04079cC03183cDB6A147d12Cf97F9317` (`getVersion() = 2.0.0`)
- Vault impl (A): `0x9f1882FfBb007DD275C931ac302CfA97A4cEaa1D`
- OrderManagerA: `0xAEc65F8F45b93e2De4Cde40CBEF9CAC8E3345b41`
- Order used: `0x3693B342e4488b404232B60f4BE57233EE2a341b` (maker == vault)
- Market used: `0x776b9A6200c0F29b6C862E4D8E38a99AC3272110` (`getVersion() = 2.0.0`)
- Market impl (A): `0x0a63f881db0C009272B980Fab80EAf666B6486bc`
- Debt token: USDC `0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48`
- FT token: `0xEC718685623b912eF8C308EA537E2bee61377892`
- Market maturity: `1792116000`

## Attacker-controlled values
- Swap direction (`tokenIn`, `tokenOut`)
- Swap amount (`tokenAmtIn`)
- Timing (`block.timestamp` before maturity)
- Whether attacker is also a vault LP (share holder)

## Non-attacker-controlled values
- Market maturity and fee config
- Existing vault order linkage (`order -> market -> maturity`)
- Vault internal checks (`_checkLockedFt`, APY/negative-interest checks)

## Assumptions recorded
1. Selected order remains usable before maturity at fork block.
2. `deal(...)` in Foundry is used only to model attacker capital availability; this does not bypass protocol auth checks.
3. Economic interpretation is based on measured `maxWithdraw`/share accounting deltas in the same fork state.
4. RLUSD surface was requested, but reliable full RLUSD order sampling was not completed due repeated upstream RPC log-service failures while extending beyond the already-tested USDC A-surface.
