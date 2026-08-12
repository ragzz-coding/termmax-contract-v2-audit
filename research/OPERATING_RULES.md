# Operating Rules — TermMax V2 Immunefi Research

These rules govern all work in this outer research repository.

## Source integrity

1. **`termmax-contract-v2/` is read-only.** It is a Git submodule pointing at the official Term Structure Labs repository. Do not modify production source inside the submodule.
2. **No production source modifications.** Do not edit, reformat, “fix,” or refactor upstream contracts for research convenience. If a local change is required for a PoC, copy or wrap code under `local/` instead.
3. **Official provenance only.** Acquire source only from `https://github.com/term-structure/termmax-contract-v2.git`. Do not substitute forks or mirrors.

## Testing constraints

4. **No mainnet testing.** Do not send transactions against production deployments.
5. **No public testnet testing.** Do not interact with live public testnets for exploit validation.
6. **Local forks only.** All PoC and exploit validation must run on local forks (e.g., Foundry `forge test` / `anvil` forks).

## Artifact placement

7. **Research artifacts belong under `research/`.** Notes, scope files, inventories, and stage reports go here.
8. **Local PoCs belong under `local/`.** Scratch Foundry projects, exploit harnesses, and temporary forks go here — never inside the submodule.

## Validity / bounty-grade criteria

9. **No privileged attacker assumptions.** Do not treat admin, guardian, curator, allocator, or other privileged roles as the attacker unless the path to that privilege is itself attacker-controlled and in scope.
10. **No leaked keys.** Impacts requiring leaked private keys or credentials are out of scope.
11. **No governance compromise.** Impacts requiring governance takeover without an additional privilege-escalation bug are out of scope.
12. **No social engineering.** Phishing and social attacks against employees or users are prohibited and out of scope.
13. **No third-party dependency failure as the sole exploit condition.** Incorrect data from third-party oracles is out of scope (oracle manipulation / flash-loan attacks are not excluded by that rule — follow Immunefi wording carefully).
14. **No vulnerability is considered valid without an attacker-controlled path.** Speculative “if admin is malicious” findings are not valid.
15. **No vulnerability is considered bounty-grade without an in-scope impact.** Map every claim to Immunefi Critical/High (or other listed) impacts for this program.
16. **Do not manufacture findings from code smells.** Style issues, missing events, gas inefficiencies, and “best practice” notes are not vulnerabilities.
17. **Every claimed vulnerability requires reproducible evidence.** A PoC is required for this Immunefi program. Claims without a reproducible local-fork PoC are incomplete.

## Push / remote safety

18. Push only to the outer research repository (`ragzz-coding/termmax-contract-v2-audit`).
19. Never push to `term-structure/termmax-contract-v2`.
EOF