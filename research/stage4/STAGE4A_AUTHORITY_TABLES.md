# Stage 4A — Asset/Authority Tables (Externally Callable Money Surfaces)

## Legend
- Caller classes: `anyone`, `share-owner/approved`, `gt-owner/delegate`, `order-owner`, `vault-curator/owner`, `router-user`
- Auth gate shorthand: `onlyOwner`, `onlyProxy`, `onlyWhitelisted`, `nonReentrant`, `isOpen/onlyOpen`, `isOwnerOrDelegate`

## A) Deposit / entry surfaces

| Contract.Function | Caller class | State modified | Asset affected | Authorization |
|---|---|---|---|---|
| MarketV2.mint | anyone | FT/XT supply | debt token in | `isOpen` |
| MarketV2.issueFt | anyone | GT debt + FT supply | collateral in, FT out | `isOpen` |
| MarketV2.leverageByXt | anyone | GT debt + XT burn + FT fee mint | debt out then collateral in via callback | `isOpen` + callback |
| VaultV2.deposit (via `_deposit`) | anyone | vault shares, `_totalFt`, `_accretingPrincipal` | vault asset in | ERC4626 + delegated `onlyProxy` manager call |
| RouterV2.borrowTokenFromCollateral* | router-user | GT created, swap path state | collateral/xt/debt flows | `onlyWhitelisted(market)` |
| OrderV2.addLiquidity | order-owner | order/pool reserves | chosen asset in | `onlyOwner` |

## B) Withdrawal / redemption / settlement surfaces

| Contract.Function | Caller class | State modified | Asset affected | Authorization |
|---|---|---|---|---|
| MarketV2.burn | FT+XT holder/approved | FT/XT burn | debt token out | `isOpen` |
| MarketV2.redeem | FT holder/approved | FT burn + GT delivery | debt token + collateral delivery out | post-deadline check |
| VaultV2.withdraw/redeem (via `_withdraw`) | share-owner/approved | shares burn, vault accounting reduce | vault asset out | ERC4626 allowance + delegated manager logic |
| VaultV2.withdrawFts | share-owner/approved | shares burn, accounting reduce | FT out from order | allowance + `onlyProxy` delegated manager |
| VaultV2.dealBadDebt | share-owner/approved | shares burn, badDebt reduce | collateral out | allowance + delegated manager |
| OrderV2.redeemAll | order-owner | order config clear | debt/collateral/pool assets out | `onlyOwner` |
| OrderV2.withdrawAllAssetsBeforeMaturity | order-owner | local reserve changes | debt/FT/XT/pool assets out | `onlyOwner` |
| GT.repay / repayAndRemoveCollateral | gt-owner/delegate | debt down (or close) | debt/FT in, collateral out | `isOwnerOrDelegate`, maturity gate |
| GT.flashRepay | gt-owner/delegate | debt/collateral mutate | collateral temp out, repay token in | callback + `isOwnerOrDelegate` |
| RouterV2.flashRepay* | router-user + gt ownership path | callback-driven repay flow | output token out | `onlyWhitelisted(market)` |

## C) Debt creation / reduction surfaces

| Contract.Function | Debt direction | Primary controls | Notes |
|---|---|---|---|
| MarketV2.issueFt | debt up | caller debt amount, collateralData | GT mint path |
| MarketV2.issueFtByExistedGt | debt up | gtId + debt amount | `augmentDebt` path |
| MarketV2.leverageByXt | debt up | xt amount + callback behavior | flash callback dependence |
| GT.repay | debt down | repayAmt + token mode | transfer to market |
| GT.flashRepay | debt down | repayAmt + callback + collateral selection | callback then transferFrom |
| GT.liquidate | debt down on victim | liquidator repay choices | collateral redistribution path |

## D) External callbacks and delegatecalls

| Surface | Trigger | Callee trust boundary | Potentially affected state |
|---|---|---|---|
| MarketV2 -> IFlashLoanReceiver.executeOperation | leverageByXt | user-provided loanReceiver | collateral acquisition + downstream GT mint viability |
| OrderV2 -> swapTrigger.afterSwap | swap* | configurable callback (vault for vault-owned orders) | reserve-adjacent accounting hooks |
| GT -> IFlashRepayer.executeOperation | flashRepay | caller callback contract | repay fulfillment with collateral temporarily moved |
| RouterV2.executeOperation (callbacks) | market/gt callbacks | only callback-address checked | router transient balances + path execution |
| VaultV2 -> OrderManager singleton `delegatecall` | many vault ops | singleton code in vault storage | principal/interest/badDebt/order mappings |
| RouterV2 -> adapter `delegatecall` | swap path unit | whitelisted adapter in router storage | router balance flows and delegate context |

## E) User-controlled parameters that bridge to asset transfer

| Category | Parameters |
|---|---|
| Swap operations | tokenIn/tokenOut, amountIn/amountOut, min/max bounds, deadline, recipient |
| Router paths | adapter address, swapData calldata, unit ordering, recipient, useBalanceOnchain |
| Debt operations | debt amount, repay amount, byDebtToken flag, gtId |
| Callback-driven flows | callbackData blobs for leverage/flashRepay/rollover |
| Vault share operations | owner/receiver/recipient/order selection for share-burn exits |

## F) Authority-confusion candidate boundaries for Stage 4B
(Recorded only as mapping targets, not findings)

1. Router user input -> adapter delegatecall context
2. Vault external calls -> OrderManager delegatecall context
3. Order swap caller -> swapTrigger callback authority assumptions
4. GT flash repay callback -> repay token fulfillment assumptions
