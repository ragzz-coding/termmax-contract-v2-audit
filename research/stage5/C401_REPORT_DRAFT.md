# Title
Router V2 delegatecall boundary bypass via production-whitelisted OkxSwapAdapter user-controlled approval/call targets

# Severity
**Critical (impact classification)** — Direct theft of user funds via unauthorized router-context token transfer.

**Payout note (separate from severity):** Verified Router V2 on-chain balances at submission were **$0** across priority tokens (block ~25,738,288). PoC uses fork-seeded funds to prove exploitability, not measured production loss. Per program rules, Critical payout is 10% of funds directly affected at submission (cap $50,000; minimum $10,000 if Critical accepted).

# Affected contract(s)
- `TermMaxRouterV2` (`_executeSwapUnits` delegatecall path)
- `OkxSwapAdapter` (`_swap` user-controlled `(router, okxApproveAddress, data)` handling)

# Affected deployment(s)
- Ethereum mainnet Router V2 proxy: `0x324596C1682a5675008f6e58F9C4E0A894b079c7`
- Ethereum mainnet whitelisted OkxSwapAdapter: `0x8fE56ef6fD4f64dd2A0eB21FB634391890455f63`
- WhitelistManager: `0xB84f2a39b271D92586c61232a73ee1F7adFBf317`

# Root cause
Router executes adapters via `delegatecall`, but `OkxSwapAdapter` accepts attacker-controlled external call target (`router`) and approval target (`okxApproveAddress`) from `swapData`. Under delegatecall context, these operations execute as router authority.

# Attack preconditions
1. Unprivileged caller can invoke public router entry (`swapTokens`).
2. Chosen adapter is production-whitelisted (true for Okx adapter).
3. Router holds transferable token balance (demonstrated with router-held USDC in local fork).

# Attack path
1. Attacker submits `swapTokens` path with adapter = whitelisted Okx adapter.
2. Attacker controls `swapData` fields: `(router, okxApproveAddress, data)`.
3. Router delegatecalls adapter.
4. Adapter executes:
   - `safeApprove(okxApproveAddress, amount)` as router,
   - `router.call(data)` with attacker-specified call target/data.
5. Attacker-controlled target uses granted allowance to transfer router-held USDC.

# Summary (canonical wording)
An unprivileged caller can cause Router V2 to approve and call attacker-selected targets through the production-whitelisted OkxSwapAdapter delegatecall path, resulting in unauthorized transfer of router-held USDC.

# Demonstrated impact
The local-fork PoC demonstrated transfer of `500,000 USDC` from the Router-held balance to the attacker-controlled recipient.

# Demonstrated vs production implication
**Demonstrated (local fork):**
- `500,000 USDC` moved from Router V2 balance to attacker-controlled recipient via public `swapTokens` path.
- PoC uses test-seeded router-held USDC; this establishes exploitability of the authority boundary, not a measured historical user loss.

**Production implication (not quantified in this report):**
- Any assets actually held by the vulnerable Router V2 and reachable through the same delegatecall/approval boundary may be exposed.
- Real-world severity depends on whether and how much value sits on the Router at exploit time; this report does not claim `$500,000` of user loss occurred in production.

# Why the attacker is unprivileged
Exploit path uses public router function and does not require owner, admin, whitelist-management, or privileged role access by attacker.

# Why delegatecall changes the security boundary
`delegatecall` causes adapter code to run in router context, so approvals/calls initiated by adapter operate with router authority over router-held assets.

# Minimal reproduction description
Use a forked mainnet state, fund router with USDC in test setup, call `swapTokens` with:
- `useBalanceOnchain = true`,
- adapter = production-whitelisted Okx adapter,
- crafted `swapData` setting malicious approval target and external call target.
Observe attacker USDC increase and router USDC decrease by same amount.

# Immunefi impact classification
**Demonstrated:** unauthorized transfer of router-held funds via smart-contract logic.  
**Program mapping (from recorded scope):** can map to direct theft if router-held balances represent user/protocol funds at-rest or in-motion.

# Recommended remediation
1. Remove caller control over external call target and approval spender in adapter execution path.
2. Derive swap router/spender from immutable trusted adapter configuration, not user payload.
3. Restrict adapter calldata to validated schema with strict selector/target allowlists.
4. Re-evaluate use of `delegatecall` for adapters; prefer isolation patterns that do not expose router authority/storage directly.
5. Add invariant checks: user-supplied path must not create arbitrary approval/call authority over router-held assets.

# Evidence references
- `research/stage5/C401_EVIDENCE_LOCK.md`
- `research/stage5/C401_MODEL.md`
- `research/stage5/C401_RESULTS.md`
- `research/stage5/C401_VERDICT.md`
- `research/stage5/_c401_live_adapter_map.json`
- `local/stage5/test/C401_RouterAdapter.t.sol`

# Production balances at submission (2026-08-12)
Verified Ethereum mainnet Router V2 balances for priority audit tokens (USDC, USDT, WETH, DAI, WBTC, RLUSD, XAUt, USD0, and all Stage-1C market/vault assets): **all zero** at block ~25,738,288.

**Maximum directly affected balance at submission:** **$0** (verified).  
**Repeatability:** attacker may re-invoke the same path whenever router-held balances exist.

See `research/stage5/C401_EVIDENCE_HARDENING.md` and `research/stage5/_c401_mainnet_balances.json`.
- FACT: adapter is production-whitelisted and reachable by unprivileged caller.
- FACT: local-fork PoC demonstrates unauthorized transfer of router-held USDC.
- ASSUMPTION: real production router-held balances of user/protocol economic value are present during exploit window.
- Therefore report intentionally does not claim protocol-wide TVL drain without additional evidence.

# FACT / INFERENCE / ASSUMPTION labels
- **FACT:** code paths, whitelist status, and local-fork balance deltas above.
- **INFERENCE:** boundary failure indicates real risk wherever router holds transferable balances.
- **ASSUMPTION:** prevalence/size/timing of such balances in production operations.
