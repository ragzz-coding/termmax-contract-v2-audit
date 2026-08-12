# termmax-contract-v2-audit

Local security-research workspace for an **Immunefi** review of **TermMax V2**.

This outer repository holds research notes and local PoC harnesses. The official TermMax V2 source is included as a **Git submodule** and must remain unmodified.

## Layout

```
termmax-contract-v2-audit/
├── termmax-contract-v2/   # submodule → https://github.com/term-structure/termmax-contract-v2.git
├── research/              # scope, inventory, stage notes
│   ├── OPERATING_RULES.md
│   └── stage1/
├── local/                 # local-fork PoCs only
├── .gitmodules
└── README.md
```

## Official source

- Upstream: https://github.com/term-structure/termmax-contract-v2.git
- Bounty: https://immunefi.com/bug-bounty/termstructurelabs/information/

```bash
git submodule update --init --recursive
```

## Operating rules (summary)

- `termmax-contract-v2/` is **read-only**
- No mainnet / public-testnet testing — **local forks only**
- Research under `research/`; PoCs under `local/`
- See `research/OPERATING_RULES.md`

## Stage status

- **Stage 1 (setup / scope discovery):** in progress artifacts under `research/stage1/`
- **Security audit / PoCs:** not started
