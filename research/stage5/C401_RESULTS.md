# C-4B-01 Results

## Validation mode
- Local fork only (Foundry)
- No mainnet/testnet transactions
- Production contracts read from forked state

## Artifact
- Test: `local/stage5/test/C401_RouterAdapter.t.sol`
- Command: `forge test -vvv --match-contract C401_RouterAdapter`
- Result: **PASS**

## Fork and target details
- Fork RPC source type: public unauthenticated endpoint (`https://rpc.mevblocker.io`)
- Fork block: `25_730_000`
- Router V2 proxy: `0x324596C1682a5675008f6e58F9C4E0A894b079c7`
- OKX adapter (whitelisted): `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63`
- Tokens: USDC (`tokenIn`), USDT (`tokenOut` placeholder)

## Tested sequence (minimal)
1. Seed a victim USDC balance and transfer `500,000 USDC` to Router V2 (router-held funds).
2. Attacker calls `RouterV2.swapTokens` with:
   - `useBalanceOnchain = true` (router uses its own token balance as input)
   - adapter = production-whitelisted `okxSwapAdapter`
   - `swapData` crafted with attacker-controlled `router` and `okxApproveAddress` pointing to a malicious contract
   - malicious payload uses a selector accepted by `OKXScaleHelper`.
3. In delegatecall context, adapter approves attacker-controlled spender and calls attacker-controlled router target.
4. Malicious target pulls approved USDC from Router V2.

## Measured before/after
- Router USDC before attack: `500,000 USDC`
- Attacker USDC before attack: `0`
- Attacker USDC after attack: `500,000 USDC`
- Router USDC after attack: `0`

## Distinctions required by scope
- Reachable delegatecall: **yes** (public router path + whitelisted adapter).
- Unusual but intended behavior: adapters are intended to execute swaps, but intended scope is bounded swap authority.
- Unintended router-state authority: **yes** (caller controls external call target + approval target inside delegatecall context).
- Attacker-controlled transfer authority: **yes** (malicious target uses router-granted allowance to transfer router-held funds).
- Economic consequence: **yes** (router-held USDC transferred to attacker-controlled recipient).

## Invariant outcome
Invariant from `C401_MODEL.md` was violated for `okxSwapAdapter`:
- user-controlled swap input yielded router-context token-approval + arbitrary external call capability beyond bounded swap semantics.
