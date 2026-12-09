# AGENTS.md

Repository guidance for maintaining the `write-legible-c` C11 + Assembly
cross-harness plugin.

## Commands

- Validate Antigravity plugin strictly:
  `agy plugin validate --strict ./plugins/write-legible-c`
- Install locally into Antigravity:
  `./install.sh agy`
- Dry-run any harness installer:
  `./install.sh --dry-run <agy|claude|grok|codex|opencode|project>`
- Run native skeleton + ABI verification tests:
  `./tests/verify_skeletons.sh`

## Boundaries

- Keep `plugins/write-legible-c/plugin.json` compliant with Antigravity's
  strict JSON schema (`https://antigravity.google/schemas/v1/plugin.json`) AND
  compatible with Grok Build. Do not add unknown top-level keys.
- Preserve upstream `references/c-standard.md` verbatim unless deliberately
  updating a rule with provenance; keep Assembly rules in
  `skills/write-legible-asm/references/`.
- Keep `rules/*.md` `globs` frontmatter as a comma-separated string
  (`"**/*.c, **/*.h"`), never a YAML list (Antigravity validator requirement).
- Keep `SKILL.md` frontmatter `name` identical to its parent directory name.
- Any code skeleton added to `c-standard.md` or `asm-standard.md` must compile
  or assemble cleanly under strict warnings (`-Wall -Wextra -Werror`).

## Conventions

| Surface | Source of truth |
| :--- | :--- |
| C11 standard | `plugins/write-legible-c/skills/write-legible-c/references/c-standard.md` |
| Assembly & C-ABI standard | `plugins/write-legible-c/skills/write-legible-asm/references/asm-standard.md` |
| ISA / ABI register tables | `plugins/write-legible-c/skills/write-legible-asm/references/abi-quickref.md` |
| Antigravity custom agent | `plugins/write-legible-c/agents/legible-c-asm.md` |
| Cross-harness installer | `install.sh` |
