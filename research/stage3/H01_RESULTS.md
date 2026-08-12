# H-01 RESULTS (Fork Evidence)

## Repro artifact
- Test: `local/stage3/test/H01_AfterSwapInterest.t.sol`
- Command: `forge test -vvv --match-contract H01_AfterSwapInterest`
- Result: **4 passed, 0 failed**

## Fork / contracts
- Fork block: `25583000`
- OrderManagerA: `0xAEc65F8F45b93e2De4Cde40CBEF9CAC8E3345b41`
- Vault: `0xF488ccdf04079cC03183cDB6A147d12Cf97F9317`
- Order: `0x3693B342e4488b404232B60f4BE57233EE2a341b`
- Market: `0x776b9A6200c0F29b6C862E4D8E38a99AC3272110`
- Maturity: `1792116000`

## Exact attack sequence tested
1. Seed victim and attacker vault LP positions.
2. Warp near maturity (`maturity - 2`).
3. Execute attacker swap against vault-owned order.
4. Measure immediate and +1 second accounting state.
5. Compare against no-swap control branch from identical snapshot.

## Before/after highlights
### Control 1 (before maturity: `maturity - 30d`)
- `annualizedInterest`: `49,695,861,580 -> 24,933,479,873`
- swap output debt: `99,224,728`
- no immediate abnormal extraction signal.

### Control 2 (near maturity: `maturity - 2`)
- `annualizedInterest` jump on swap: `49,695,861,580 -> 415,545,169,289`
- confirms **attacker-triggerable accounting amplification in annualized metric**.

### Control branch comparison (+1 second, same prestate)
- attacker maxWithdraw control: `40,070,813,370`
- attacker maxWithdraw post-swap: `40,070,813,473`
- attacker extra vs control: `+103`
- victim maxWithdraw control: `400,708,133,711`
- victim maxWithdraw post-swap: `400,708,134,736`
- victim extra vs control: `+1,025`
- ratio is pro-rata to LP weights (~10:1 victim:attacker), not attacker-selective extraction.

### Control 3 (no attacker-owned vault state)
- attacker maxWithdraw remains `0 -> 0`
- no emergent withdraw rights.

### Control 4 (economic input vs output)
- attacker swap input: `100e6` FT units
- attacker output: `99,973,963` debt units
- measured incremental withdrawable (`+103`) is tiny relative to notional and does not offset principal swap economics.

### Control 5 (normal vs adversarial mechanics)
- At maturity boundary, swap reverts (market/order closure behavior), constraining boundary abuse.
- Near-maturity effect materially changes annualized accounting variable but observed withdrawable deltas remained pro-rata.

## Invariant checks observed
- `accretingPrincipal + performanceFee <= totalFt` held in all passing cases.
- No tested path demonstrated attacker-only withdrawal rights creation.

## Reproducibility
- Deterministic under the given fork block/address set.
- Full run output captured by forge test logs.

## Required assumptions / limitations
- Evidence here is strong for the tested **USDC A-generation surface**.
- Full TMKR-RLUSD surface replay was not completed in this run due repeated upstream RPC log availability failures during broader order enumeration, so complete two-surface closure remains pending.
