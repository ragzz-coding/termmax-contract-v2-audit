# Toolchain and Build Baseline

Captured: 2026-08-11

## Host toolchain

| Tool | Result |
| --- | --- |
| forge | `forge Version: 1.7.1` |
| cast | `cast Version: 1.7.1` |
| node | `v22.14.0` |
| npm | `10.9.7` |
| pnpm | `10.33.3` |
| yarn | `1.22.22` |
| solc (system) | NOT INSTALLED (Foundry downloads Solc as needed) |

Foundry was not initially present; installed via official `foundryup` to run the project’s documented commands. Version: forge 1.7.1 (4072e48705 2026-05-08).

## Project toolchain (from repo files)

- **Foundry** primary (`foundry.toml`, `forge` scripts/tests)
- **Soldeer** for Solidity deps (`forge soldeer update`, `soldeer.lock`)
- **npm** for Prettier / TypeScript helpers (`package-lock.json`, `packageManager: npm@10.9.2`)
- **Not observed:** Hardhat, pnpm lock, yarn lock
- Compiler: Solc **0.8.35** selected by Foundry for `^0.8.27` sources; `viaIR=true`, optimizer runs 200, EVM cancun

## Commands executed

### 1. `forge soldeer update`

- **Result:** PASS
- Dependencies installed under `dependencies/` (gitignored in upstream)

### 2. `forge build`

- **Result:** FAIL
- **Error:** missing import path due to case mismatch
  - Import: `contracts/v2/factory/TermMaxPricefeedFactoryV2.sol`
  - Actual file: `contracts/v2/factory/TermMaxPriceFeedFactoryV2.sol`
  - File: `test/v2/integration/ForkXauePriceFeedAdapter.t.sol:12`
- **Classification:** upstream repository issue (case-sensitive filesystem). Source was **not** modified.

### 3. `forge build --contracts contracts --skip test --skip script`

- **Result:** PASS (contracts compile)
- Warnings only (lint-style divide-before-multiply / block.timestamp notes)

### 4. `forge test --skip '*/ForkXaue*' --skip Fork --isolate`

- **Result:** FAIL during compilation
- **Error:** Solc 0.8.35 internal compiler error with viaIR:
  - `Assembly exception for bytecode: Tag too large for reserved space.`
- **Classification:** environment/compiler interaction with full test compilation; contracts-only build succeeds. Source was **not** modified.

## Baseline conclusion

Clean upstream **contracts compile** with Foundry 1.7.1 + Solc 0.8.35 after Soldeer install. Default full `forge build` / non-fork `forge test` do **not** succeed out of the box in this environment without upstream fixes or alternate compiler settings (not applied).
