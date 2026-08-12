PROVEN VULNERABLE

- Exact vulnerable path:
  - `TermMaxRouterV2._executeSwapUnits(...)`
  - delegatecall into whitelisted `OkxSwapAdapter._swap(...)`
- Exact attacker-controlled input:
  - `SwapUnit.swapData` fields `(router, okxApproveAddress, data)`
- Exact authority failure:
  - Delegatecall context lets adapter execute caller-chosen external target and spender approval as Router V2.
- Demonstrated consequence:
  - Router-held USDC (victim value) transferred to attacker in local-fork reproduction.
- Immunefi impact class (code-supported):
  - Direct theft of funds held by protocol contract context (router-held user/protocol funds).
- Reproduction artifact:
  - `local/stage5/test/C401_RouterAdapter.t.sol`
