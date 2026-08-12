# Immunefi Report Body — Copy/Paste Ready

**Title:** Router V2 delegatecall boundary bypass via production-whitelisted OkxSwapAdapter user-controlled approval/call targets

**Severity:** Critical (Direct theft of user funds)

**Payout note:** Verified router balances at submission were $0. Classification and payout are separate per Immunefi rules.

---

## Summary

An unprivileged caller can cause Router V2 to approve and call attacker-selected targets through the production-whitelisted OkxSwapAdapter delegatecall path, resulting in unauthorized transfer of router-held USDC.

The local-fork PoC demonstrated transfer of 500,000 USDC from the Router-held balance to the attacker-controlled recipient.

---

## Affected Contracts

- `TermMaxRouterV2` — `_executeSwapUnits` delegatecall path
- `OkxSwapAdapter` — `_swap` accepts user-controlled `(router, okxApproveAddress, data)` from `swapData`

## Affected Deployments (Ethereum mainnet)

- Router V2 proxy: `0x324596C1682a5675008f6e58F9C4E0A894b079c7`
- OkxSwapAdapter (whitelisted): `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63`
- WhitelistManager: `0xB84f2a39b271D92586c61232a73ee1F7adFBf317`

---

## Root Cause

Router V2 executes swap adapters via `delegatecall`, running adapter logic in the router's execution context. The production-whitelisted `OkxSwapAdapter` decodes attacker-controlled fields from `swapData`:

- `router` — external call target
- `okxApproveAddress` — ERC20 approval spender
- `data` — calldata for external call

The adapter then executes:

1. `tokenIn.safeApprove(okxApproveAddress, amount)` — as Router V2
2. `router.call(data)` — as Router V2

Because both targets are caller-controlled and execution is via delegatecall, an unprivileged user can grant arbitrary approval and invoke arbitrary external calls with Router-level token authority.

---

## Attack Path

1. Attacker calls public `RouterV2.swapTokens(...)`.
2. Path uses whitelisted `OkxSwapAdapter` and attacker-crafted `swapData`.
3. Router delegatecalls adapter in `_executeSwapUnits`.
4. Adapter approves attacker-controlled spender and calls attacker-controlled contract.
5. Attacker contract uses router-granted allowance to transfer router-held tokens.

**Attacker privilege required:** None. Public router entry + whitelisted adapter selection only.

---

## Demonstrated Impact (local fork)

| Metric | Before | After |
|---|---|---|
| Router USDC | 500,000 | 0 |
| Attacker USDC | 0 | 500,000 |

PoC: `local/stage5/test/C401_RouterAdapter.t.sol`  
Reproduction: see `research/stage5/C401_REPRODUCTION.md`

Run:
```bash
cd local/stage5
forge test --match-test test_C401 -vv
```

**Important:** The 500,000 USDC was test-seeded onto the Router in the fork to demonstrate the primitive. This establishes exploitability, not a measured historical production loss.

---

## Production Balances at Submission

Queried 2026-08-12 at block ~25,738,288. Router V2 held **$0** across all priority tokens checked (USDC, USDT, WETH, DAI, WBTC, RLUSD, market debt/collateral tokens, vault assets).

**Funds directly affected at submission:** $0 verified on-chain.  
**Repeatability:** Yes — each call with `useBalanceOnchain=true` can drain the router's full `tokenIn` balance.  
**Victim transaction at exploit time:** Not required for at-rest router balances; router must already hold tokens.

Evidence: `research/stage5/C401_EVIDENCE_HARDENING.md`

---

## Production Implication (not quantified)

Any assets actually held by Router V2 and reachable through the same delegatecall/approval boundary may be exposed. Real-world impact depends on router-held balances at exploit time. This report does not claim $500,000 of user funds were stolen in production.

---

## Immunefi Impact Classification

Unauthorized transfer of router-held funds via smart contract logic. Maps to direct theft if router-held balances represent user/protocol funds at-rest or in-motion per program scope.

---

## Recommended Remediation

1. Remove caller control over external call target and approval spender in adapter execution.
2. Derive swap router/spender from immutable trusted adapter configuration, not user payload.
3. Restrict adapter calldata to validated schema with strict selector/target allowlists.
4. Re-evaluate delegatecall for adapters; prefer isolation that does not expose router authority.
5. Add invariant: user-supplied paths must not create arbitrary approval/call authority over router-held assets.

---

## Evidence References

- `research/stage5/C401_EVIDENCE_LOCK.md`
- `research/stage5/C401_VERDICT.md` — `PROVEN VULNERABLE`
- `research/stage5/_c401_live_adapter_map.json`
- `local/stage5/test/C401_RouterAdapter.t.sol`

---

## Testing Compliance

- Local mainnet fork only (Foundry `vm.createSelectFork`)
- No mainnet or public testnet transactions executed
- Production contracts read from forked state only
- Official `termmax-contract-v2` submodule not modified
