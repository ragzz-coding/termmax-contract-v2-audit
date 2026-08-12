// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

import "forge-std/Test.sol";

interface IERC20Like {
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
}

interface IOrderLike {
    function maker() external view returns (address);
    function market() external view returns (address);
    function tokenReserves() external view returns (uint256 ftReserve, uint256 xtReserve);
    function swapExactTokenToToken(
        address tokenIn,
        address tokenOut,
        address recipient,
        uint128 tokenAmtIn,
        uint128 minTokenOut,
        uint256 deadline
    ) external returns (uint256 netOut);
}

interface IVaultLike {
    function asset() external view returns (address);
    function deposit(uint256 assets, address receiver) external returns (uint256 shares);
    function totalAssets() external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function maxWithdraw(address owner) external view returns (uint256);
    function convertToAssets(uint256 shares) external view returns (uint256);
    function totalFt() external view returns (uint256);
    function accretingPrincipal() external view returns (uint256);
    function annualizedInterest() external view returns (uint256);
    function performanceFee() external view returns (uint256);
    function orderMaturity(address order) external view returns (uint256);
    function getVersion() external view returns (string memory);
}

interface IMarketLike {
    struct FeeConfig {
        uint32 lendTakerFeeRatio;
        uint32 lendMakerFeeRatio;
        uint32 borrowTakerFeeRatio;
        uint32 borrowMakerFeeRatio;
        uint32 mintGtFeeRatio;
        uint32 mintGtFeeRef;
    }
    struct MarketConfig {
        address treasurer;
        uint64 maturity;
        FeeConfig feeConfig;
    }

    function getVersion() external view returns (string memory);
    function config() external view returns (MarketConfig memory);
    function tokens() external view returns (address ft, address xt, address gt, address collateral, address debt);
}

contract H01_AfterSwapInterest is Test {
    string internal constant RPC_URL = "https://rpc.mevblocker.io";
    uint256 internal constant FORK_BLOCK = 25_583_000;

    // Generation A vault/order target
    address internal constant VAULT = 0xF488ccdf04079cC03183cDB6A147d12Cf97F9317; // TermMax-USDC-Vault-V2
    address internal constant ORDER = 0x3693B342e4488b404232B60f4BE57233EE2a341b; // vault-owned order on 2.0.0 market

    address internal attacker = makeAddr("attacker");
    address internal victim = makeAddr("victim");

    IVaultLike internal vault = IVaultLike(VAULT);
    IOrderLike internal order = IOrderLike(ORDER);
    IMarketLike internal market;

    address internal debtToken;
    address internal ftToken;
    uint256 internal maturity;

    struct Snapshot {
        uint256 ts;
        uint256 attackerDebt;
        uint256 attackerFt;
        uint256 attackerMaxWithdraw;
        uint256 victimMaxWithdraw;
        uint256 vaultTotalAssets;
        uint256 vaultTotalSupply;
        uint256 vaultTotalFt;
        uint256 vaultAccretingPrincipal;
        uint256 vaultAnnualizedInterest;
        uint256 vaultPerformanceFee;
        uint256 orderFtReserve;
        uint256 orderXtReserve;
    }

    function setUp() public {
        vm.createSelectFork(RPC_URL, FORK_BLOCK);

        address marketAddr = order.market();
        market = IMarketLike(marketAddr);
        IMarketLike.MarketConfig memory cfg = market.config();
        maturity = uint256(cfg.maturity);

        (address ft,, , , address debt) = market.tokens();
        ftToken = ft;
        debtToken = debt;

        // sanity: target path is vault-owned order
        assertEq(order.maker(), VAULT, "order maker mismatch");
        assertEq(vault.orderMaturity(ORDER), maturity, "vault order maturity mismatch");
        assertEq(keccak256(bytes(vault.getVersion())), keccak256(bytes("2.0.0")), "vault version not 2.0.0");
        assertEq(keccak256(bytes(market.getVersion())), keccak256(bytes("2.0.0")), "market version not 2.0.0");
    }

    function _seedPositions(uint256 victimDeposit, uint256 attackerDeposit) internal {
        deal(debtToken, victim, victimDeposit);
        vm.startPrank(victim);
        IERC20Like(debtToken).approve(VAULT, type(uint256).max);
        vault.deposit(victimDeposit, victim);
        vm.stopPrank();

        if (attackerDeposit > 0) {
            deal(debtToken, attacker, attackerDeposit);
            vm.startPrank(attacker);
            IERC20Like(debtToken).approve(VAULT, type(uint256).max);
            vault.deposit(attackerDeposit, attacker);
            vm.stopPrank();
        }
    }

    function _snapshot() internal view returns (Snapshot memory s) {
        (uint256 ftR, uint256 xtR) = order.tokenReserves();
        s.ts = block.timestamp;
        s.attackerDebt = IERC20Like(debtToken).balanceOf(attacker);
        s.attackerFt = IERC20Like(ftToken).balanceOf(attacker);
        s.attackerMaxWithdraw = vault.maxWithdraw(attacker);
        s.victimMaxWithdraw = vault.maxWithdraw(victim);
        s.vaultTotalAssets = vault.totalAssets();
        s.vaultTotalSupply = vault.totalSupply();
        s.vaultTotalFt = vault.totalFt();
        s.vaultAccretingPrincipal = vault.accretingPrincipal();
        s.vaultAnnualizedInterest = vault.annualizedInterest();
        s.vaultPerformanceFee = vault.performanceFee();
        s.orderFtReserve = ftR;
        s.orderXtReserve = xtR;
    }

    function _doSwapFtToDebtFromAttacker(uint256 amountInFt) internal returns (uint256 outDebt) {
        deal(ftToken, attacker, IERC20Like(ftToken).balanceOf(attacker) + amountInFt);
        vm.startPrank(attacker);
        IERC20Like(ftToken).approve(ORDER, type(uint256).max);
        outDebt = order.swapExactTokenToToken(
            ftToken,
            debtToken,
            attacker,
            uint128(amountInFt),
            0,
            block.timestamp + 3600
        );
        vm.stopPrank();
    }

    function _assertLockedInvariant(Snapshot memory s) internal pure {
        assertLe(
            s.vaultAccretingPrincipal + s.vaultPerformanceFee,
            s.vaultTotalFt,
            "locked invariant broken: principal+fee > totalFt"
        );
    }

    /// CASE A: same operation sufficiently before maturity
    function test_H01_caseA_beforeMaturity() public {
        _seedPositions(400_000e6, 40_000e6);
        vm.warp(maturity - 30 days);

        Snapshot memory pre = _snapshot();
        uint256 outDebt = _doSwapFtToDebtFromAttacker(100e6);
        Snapshot memory post = _snapshot();

        emit log_named_uint("A_pre_ts", pre.ts);
        emit log_named_uint("A_post_ts", post.ts);
        emit log_named_uint("A_out_debt", outDebt);
        emit log_named_uint("A_annualized_pre", pre.vaultAnnualizedInterest);
        emit log_named_uint("A_annualized_post", post.vaultAnnualizedInterest);

        _assertLockedInvariant(post);
        assertGt(post.vaultAnnualizedInterest, 0, "annualized interest should stay non-zero");
    }

    /// CASE B: same operation very near maturity
    function test_H01_caseB_nearMaturity() public {
        _seedPositions(400_000e6, 40_000e6);
        vm.warp(maturity - 2);

        uint256 snap = vm.snapshot();
        // Control branch: no adversarial swap, just pass 1 second
        vm.warp(maturity - 1);
        Snapshot memory ctlPost = _snapshot();
        vm.revertTo(snap);

        // Attack branch: perform same-size near-maturity swap then pass 1 second
        Snapshot memory pre = _snapshot();
        uint256 outDebt = _doSwapFtToDebtFromAttacker(100e6);
        Snapshot memory postSwap = _snapshot();
        vm.warp(maturity - 1);
        Snapshot memory post = _snapshot();

        emit log_named_uint("B_pre_ts", pre.ts);
        emit log_named_uint("B_postSwap_ts", postSwap.ts);
        emit log_named_uint("B_post_ts", post.ts);
        emit log_named_uint("B_out_debt", outDebt);
        emit log_named_uint("B_annualized_pre", pre.vaultAnnualizedInterest);
        emit log_named_uint("B_annualized_postSwap", postSwap.vaultAnnualizedInterest);
        emit log_named_uint("B_annualized_post", post.vaultAnnualizedInterest);
        emit log_named_uint("B_attacker_withdrawable_pre", pre.attackerMaxWithdraw);
        emit log_named_uint("B_attacker_withdrawable_control", ctlPost.attackerMaxWithdraw);
        emit log_named_uint("B_attacker_withdrawable_post", post.attackerMaxWithdraw);
        emit log_named_uint("B_victim_withdrawable_control", ctlPost.victimMaxWithdraw);
        emit log_named_uint("B_victim_withdrawable_post", post.victimMaxWithdraw);

        _assertLockedInvariant(post);
        // if near-maturity amplification exists, this should be >= before state
        assertGe(postSwap.vaultAnnualizedInterest, pre.vaultAnnualizedInterest, "near maturity should not lower annualized");
        // Economic control: compare against no-swap branch.
        uint256 extraAttacker = post.attackerMaxWithdraw - ctlPost.attackerMaxWithdraw;
        uint256 extraVictim = post.victimMaxWithdraw - ctlPost.victimMaxWithdraw;
        emit log_named_uint("B_extra_attacker_withdrawable", extraAttacker);
        emit log_named_uint("B_extra_victim_withdrawable", extraVictim);
        // With victim:attacker deposits 10:1, deltas should remain proportional (no selective extraction).
        assertApproxEqAbs(extraVictim, extraAttacker * 10, 5, "extra withdrawables not pro-rata");
        // Any extra should be tiny vs swap notional (100e6 debt precision units).
        assertLe(extraAttacker, 1_000, "attacker extra too large");
    }

    /// CASE C: maturity boundary; same operation should fail or remain safe
    function test_H01_caseC_atMaturityBoundary() public {
        _seedPositions(400_000e6, 40_000e6);
        vm.warp(maturity);
        vm.startPrank(attacker);
        deal(ftToken, attacker, 1_000e6);
        IERC20Like(ftToken).approve(ORDER, type(uint256).max);
        vm.expectRevert();
        order.swapExactTokenToToken(ftToken, debtToken, attacker, uint128(1_000e6), 0, block.timestamp + 3600);
        vm.stopPrank();
    }

    /// CASE D: same operation but attacker has no vault position
    function test_H01_caseD_noAttackerVaultState() public {
        _seedPositions(400_000e6, 0);
        vm.warp(maturity - 2);

        Snapshot memory pre = _snapshot();
        vm.startPrank(attacker);
        IERC20Like(ftToken).approve(ORDER, type(uint256).max);
        vm.expectRevert();
        order.swapExactTokenToToken(ftToken, debtToken, attacker, uint128(100e6), 0, block.timestamp + 3600);
        vm.stopPrank();
        Snapshot memory post = _snapshot();

        emit log_named_uint("D_annualized_pre", pre.vaultAnnualizedInterest);
        emit log_named_uint("D_annualized_post", post.vaultAnnualizedInterest);
        emit log_named_uint("D_attacker_withdrawable_pre", pre.attackerMaxWithdraw);
        emit log_named_uint("D_attacker_withdrawable_post", post.attackerMaxWithdraw);

        _assertLockedInvariant(post);
        assertEq(post.attackerMaxWithdraw, 0, "attacker without shares should not gain withdraw rights");
    }
}

