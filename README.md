# write-legible-c (C11 + Assembly)

**Cross-harness agent & plugin** (Antigravity `agy` first, plus Claude Code,
Grok Build, Codex, OpenCode, and Cursor) that enforces strict machine-legibility
and ABI-safety standards when writing, refactoring, auditing, or debugging
**C11** and **Assembly** (`x86-64`, `AArch64/ARM64`, `AVX2/AVX-512/NEON` SIMD,
and `ARM32/Thumb-2/PIC24` embedded).

Forked from [7etsuo/write-legible-c](https://github.com/7etsuo/write-legible-c),
preserving the full 18-section C11 standard and extending it with:

- A dedicated **Antigravity custom agent** (`legible-c-asm`, usable via
  `agy --agent legible-c-asm`, `/agents`, or `invoke_subagent`)
- A companion **`/write-legible-asm` skill** with an 18-section normative
  Assembly & C-ABI standard (`references/asm-standard.md`) and a multi-ISA
  ABI quick reference (`references/abi-quickref.md`)
- **Glob-scoped rules** (`rules/c-legibility.md` and `rules/asm-legibility.md`)
  for automatic enforcement on `.c/.h` and `.s/.S/.asm/.inc` files
- A **universal harness installer** (`install.sh`) and executable C11 +
  Assembly skeleton verification harness (`tests/verify_skeletons.sh`)

## Install

### Antigravity (`agy` — recommended)

```bash
git clone https://github.com/CG-8663/write-legible-c.git
cd write-legible-c
./install.sh agy
```

Or install directly with `agy`:

```bash
agy plugin validate --strict ./plugins/write-legible-c
agy plugin install ./plugins/write-legible-c
agy plugin enable write-legible-c
```

Use immediately:

```bash
# Launch a dedicated C11 + Assembly engineering session
agy --agent legible-c-asm

# Or list available agents & skills
agy agents
```

Inside any `agy` session:
- Switch to the custom agent via `/agents` → **legible-c-asm**
- Invoke skills explicitly via `/write-legible-c` or `/write-legible-asm`
- Glob rules activate automatically whenever `.c`, `.h`, `.s`, `.S`, `.asm`, or
  `.inc` files enter context

### Other harnesses

```bash
./install.sh claude             # ~/.claude/skills + ~/.claude/agents
./install.sh codex              # ~/.codex/skills + ~/.agents/skills
./install.sh opencode           # ~/.config/opencode/skills + agent
./install.sh grok               # Grok Build marketplace + plugin
./install.sh cursor /path/repo  # .cursor/rules/*.mdc + .agents/skills
./install.sh project /path/repo # Universal .agents/{skills,agents,rules}
./install.sh all-local          # Auto-detect and install for local harnesses
```

Pass `--dry-run` before any target to inspect actions first.

## What you get

```text
plugins/write-legible-c/
├── plugin.json                              # Antigravity + Grok manifest
├── .claude-plugin/plugin.json               # Claude Code manifest
├── README.md                                # Plugin card documentation
├── assets/logo.svg                          # 128x128 light/dark icon
├── agents/
│   └── legible-c-asm.md                     # Custom agy mainAgent + subagent
├── rules/
│   ├── c-legibility.md                      # Glob: **/*.c, **/*.h
│   └── asm-legibility.md                    # Glob: **/*.s, **/*.S, **/*.asm, **/*.inc
└── skills/
    ├── write-legible-c/
    │   ├── SKILL.md                         # Strict C11 skill
    │   └── references/c-standard.md         # 18-section C11 standard (7etsuo)
    └── write-legible-asm/
        ├── SKILL.md                         # Strict Assembly + C-ABI skill
        └── references/
            ├── asm-standard.md              # 18-section Assembly standard
            └── abi-quickref.md              # SysV/Win64/AAPCS64/ARM32/PIC24 tables
```

## Standard highlights

### C11 (`write-legible-c`)
- Fixed file layout and greppable module prefixes
- Status enums, boundary validation, `MODULE_TRY` only on non-acquiring paths
- Orchestrator / leaf / adapter function altitudes, cognitive complexity budget
- Named constants, fixed-width types, `const`, designated initializers
- Bounded loops, no recursion, early returns, >=2 asserts/function floor
- Section-16 near-miss diagnosis before accepting "already clean" C

### Assembly & C-ABI (`write-legible-asm`)
- C11 first, Assembly earned; every computational kernel pairs with a pure-C11
  `*_ref` reference oracle and ABI callee-saved canary test
- Shared C/`.S` headers (`#ifndef __ASSEMBLER__`) + `_Static_assert(offsetof(...))`
  so status codes and struct offsets never drift
- Mandatory procedure contract blocks (C signature, ISA/ABI, inputs, outputs,
  clobbered, preserved, stack/alignment), <=4 C-callable parameters, <=60
  instructions per routine
- Scoped local labels (`.L<fn>_...` / `.<label>`), single entry point, bounded
  loops, unified epilogue after prologue
- First-class ABI rigor:
  - **x86-64**: System V AMD64 & Windows x64 (`xmm6–15` + 32B shadow space),
    `vzeroupper` after AVX/AVX2/AVX-512, unaligned & odd-tail SIMD safety
  - **AArch64**: AAPCS64 Linux & Apple Silicon Darwin (`SP` 16B hardware
    alignment, `d8–d15` preservation, `x18` forbidden on Darwin/Win64, NEON
    lane notation, `SYM()` Mach-O underscore macro)
  - **Embedded**: ARM32/Thumb-2 (`.thumb_func`, `bx lr`, literal pools), PIC24
    (`W0–W7`/`W8–W14`, upward stack), ISRs, and explicit memory barriers
- DWARF `.cfi_*` directives, `.type`/`.size`, and ELF `.note.GNU-stack` (NX)

## Validate & test (maintainers)

```bash
agy plugin validate --strict ./plugins/write-legible-c
./tests/verify_skeletons.sh
```

## Provenance

Upstream C11 standard by [7etsuo/write-legible-c](https://github.com/7etsuo/write-legible-c).
Assembly & C-ABI standard synthesized from official ABI specifications (System V
AMD64 psABI, Microsoft x64, AAPCS64/Darwin, AAPCS32, Intel SDM, Arm ARM) and
systems engineering literature including Kusswurm (*Modern Parallel Programming
with C++ and Assembly Language*), Hyde (*The Art of 64-Bit Assembly, Vol. 1*),
Duntemann (*x64 Assembly Language Step-by-Step*), Smith (*Programming with
64-Bit ARM Assembly Language* & *Raspberry Pi Assembly Language Programming*),
Hohl & Hinds (*ARM Assembly Language Fundamentals and Techniques*), Reese
(*Microcontrollers: From Assembly Language to C Using the PIC24 Family*),
Detmer (*Introduction to 80x86 Assembly Language*), Kernighan & Ritchie (*The C
Programming Language, 2nd Ed.*), Prinz & Crawford (*C in a Nutshell*), and
Erickson (*Hacking: The Art of Exploitation, 2nd Ed.*).

## License

MIT. See [LICENSE](LICENSE).
