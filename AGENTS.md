# AGENTS.md

Repository guidance for maintaining the `write-legible-c` C11 + Assembly
superpower repository (v3.0.0).

## Commands

- Validate Antigravity plugin strictly:
  `agy plugin validate --strict ./plugins/write-legible-c`
- Install locally into Antigravity:
  `./install.sh agy`
- Run full skeleton + linter self-test suite:
  `./tests/verify_skeletons.sh`
- Build, test (debug + release), sanitize (ASan/UBSan), and lint starter template:
  `make -C templates/c-asm-module test sanitize lint clean`
- Build, test, sanitize, and lint all 6 runnable C11 + Assembly examples:
  `make -C examples test sanitize lint clean`
- Dry-run any cross-harness installer:
  `./install.sh --dry-run <agy|claude|grok|codex|opencode|cursor|windsurf|project|all-local>`

## Boundaries

- Keep `plugins/write-legible-c/plugin.json` strictly valid against
  `https://antigravity.google/schemas/v1/plugin.json` and compatible with Grok Build.
- Preserve upstream `skills/write-legible-c/references/c-standard.md` verbatim.
- Keep `rules/*.md` `globs` frontmatter as a comma-separated string, never a YAML array.
- Keep `SKILL.md` frontmatter `name` identical to its parent directory name.
- Every script in `plugins/write-legible-c/scripts/` must stay executable (`0755`)
  and zero-dependency (Python 3 stdlib or POSIX bash).
- Every code skeleton in `asm-standard.md` and `templates/c-asm-module/` must
  compile/assemble cleanly under `-Wall -Wextra -Werror` and pass the linters.

## Architecture Map

| Component | Source of truth |
| :--- | :--- |
| Primary builder agent | `plugins/write-legible-c/agents/legible-c-asm.md` |
| Read-only auditor agent | `plugins/write-legible-c/agents/c-asm-auditor.md` |
| C11 standard | `plugins/write-legible-c/skills/write-legible-c/references/c-standard.md` |
| Assembly & 7-ISA ABI standard | `plugins/write-legible-c/skills/write-legible-asm/references/` |
| SIMD / Audit / Embedded skills | `plugins/write-legible-c/skills/c-asm-{simd,audit,embedded}/` |
| Static & binary linters | `plugins/write-legible-c/scripts/` |
| Runnable C11+ASM+ABI-canary starter | `templates/c-asm-module/` |
| Cross-harness installer & CI | `install.sh`, `.github/workflows/ci.yml` |
