# write-legible-c — C11 & Assembly Superpower Repo (v3.0.0)

**Cross-harness systems engineering agent, skill pack, executable linter suite,
and verified C11↔Assembly template library** — built first for **Google
Antigravity (`agy`)** and packaged for **Claude Code, Grok Build, OpenAI Codex,
OpenCode, Cursor, and Windsurf**.

Forked from [7etsuo/write-legible-c](https://github.com/7etsuo/write-legible-c)
and expanded with full Assembly, 7-ISA ABI safety, SIMD vectorization,
adversarial auditing, embedded bare-metal patterns, executable static/binary
linters, and hardware callee-saved register canary tests.

## Superpowers included

| Layer | Components |
| :--- | :--- |
| **2 Custom Agents** | `legible-c-asm` (builder/engineer) · `c-asm-auditor` (read-only adversarial UB/ABI/security reviewer) |
| **5 Progressive Skills** | `/write-legible-c` · `/write-legible-asm` · `/c-asm-simd` · `/c-asm-audit` · `/c-asm-embedded` |
| **7 Target ISAs / ABIs** | x86-64 SysV AMD64 · x86-64 Win64 · AArch64 (Linux & Apple Silicon Darwin) · ARM32/Thumb-2 · RISC-V (RV32/RV64) · MIPS32 O32 · PIC24 |
| **2 Auto Glob Rules** | `c-legibility` (`**/*.c, **/*.h`) · `asm-legibility` (`**/*.s, **/*.S, **/*.asm, **/*.inc`) |
| **3 Executable Linters** | `check_c_legibility.py` · `check_asm_legibility.py` · `check_binary_abi.sh` (NX stack, `vzeroupper`, `x18`, symbols) |
| **Runnable Starter Kit** | `templates/c-asm-module/` — C11 oracle + `_Static_assert` ABI header + runtime dispatch + 2×-unrolled AVX2/NEON kernels + **hardware callee-saved ABI canary tests** |

## Quickstart

### Antigravity (`agy` — native plugin)

```bash
git clone https://github.com/CG-8663/write-legible-c.git
cd write-legible-c
./install.sh agy
```

Launch either dedicated agent immediately:

```bash
# Build & refactor C11 + Assembly
agy --agent legible-c-asm

# Read-only adversarial ABI, UB & binary audit
agy --agent c-asm-auditor
```

Inside any `agy` session, invoke `/write-legible-c`, `/write-legible-asm`,
`/c-asm-simd`, `/c-asm-audit`, or `/c-asm-embedded`, or switch agents via
`/agents`.

### Every other AI harness

```bash
./install.sh claude               # ~/.claude/{skills,agents}
./install.sh codex                # ~/.codex/skills + ~/.agents/skills
./install.sh opencode             # ~/.config/opencode/{skills,agent}
./install.sh grok                 # Grok Build marketplace + plugin
./install.sh cursor /path/repo    # .cursor/rules/*.mdc + 5 skills
./install.sh windsurf /path/repo  # .windsurf/rules + universal .agents/
./install.sh project /path/repo   # Universal .agents/{skills,agents,rules,scripts}
./install.sh all-local            # Auto-detect and install for all local harnesses
```

Pass `--dry-run` before any target to preview changes first.

## Repository layout

```text
write-legible-c/
├── AGENTS.md
├── install.sh
├── .github/workflows/ci.yml                 # Matrix CI: Ubuntu x86-64 + macOS ARM64
├── .claude-plugin/ & .grok-plugin/          # Cross-harness catalogs
├── plugins/write-legible-c/                 # Native Antigravity plugin root
│   ├── plugin.json
│   ├── README.md
│   ├── assets/logo.svg
│   ├── agents/
│   │   ├── legible-c-asm.md                 # Primary builder + subagent
│   │   └── c-asm-auditor.md                 # Read-only auditor + subagent
│   ├── rules/
│   │   ├── c-legibility.md                  # **/*.c, **/*.h
│   │   └── asm-legibility.md                # **/*.s, **/*.S, **/*.asm, **/*.inc
│   ├── scripts/
│   │   ├── check_c_legibility.py            # Static C11 rule checker
│   │   ├── check_asm_legibility.py          # Static ASM + ABI hazard checker
│   │   └── check_binary_abi.sh              # ELF/Mach-O NX stack, vzeroupper, x18
│   └── skills/
│       ├── write-legible-c/                 # 18-section C11 standard (7etsuo)
│       ├── write-legible-asm/               # 18-section ASM standard + 7-ISA ABI quickref
│       ├── c-asm-simd/                      # AVX2/AVX-512/NEON + runtime dispatch playbook
│       ├── c-asm-audit/                     # Adversarial UB/ABI/sanitizer checklist
│       └── c-asm-embedded/                  # Cortex-M/RISC-V/PIC24 MMIO/ISR/barrier guide
├── templates/c-asm-module/                  # Copy-ready verified C11 + AVX2/NEON + ABI canary kit
└── tests/verify_skeletons.sh                # Skeleton, cross-arch asm & linter self-tests
```

## Validate & test locally

```bash
# Strict plugin manifest + skeleton compile/assemble + linter self-tests
./tests/verify_skeletons.sh

# Full starter template: debug, release (-O2 -DNDEBUG), ASan+UBSan, C/ASM/binary linters
make -C templates/c-asm-module test sanitize lint clean
```

## Provenance

Upstream C11 standard by [7etsuo/write-legible-c](https://github.com/7etsuo/write-legible-c).
Assembly, ABI, SIMD, compiler, embedded, and security rules synthesized from
official ISA/ABI specs (System V AMD64 psABI, Microsoft x64, AAPCS64/Darwin,
AAPCS32, RISC-V ELF psABI, MIPS O32, Intel SDM, Arm ARM) and systems literature:
Kusswurm (*Modern Parallel Programming with C++ and Assembly Language*; *Modern
X86 Assembly Language Programming, 3e*), Hyde (*The Art of 64-Bit Assembly,
Vol. 1*), Duntemann (*x64 Assembly Language Step-by-Step*), Seyfarth
(*Introduction to 64 Bit Assembly Language Programming for Linux and OS X*),
Smith (*Programming with 64-Bit ARM Assembly Language*; *Raspberry Pi Assembly
Language Programming*), Hohl & Hinds (*ARM Assembly Language Fundamentals and
Techniques, 2e*), Gay (*RISC-V Assembly Language Programming Using ESP32-C3 and
QEMU*), Jorgensen (*MIPS Assembly Language Programming Using QtSpim*), Reese
(*Microcontrollers: From Assembly Language to C Using the PIC24 Family*),
Detmer (*Introduction to 80x86 Assembly Language*), Yurichev (*Reverse
Engineering for Beginners*), Appel (*Modern Compiler Implementation in C*),
Erickson (*Hacking: The Art of Exploitation, 2e*), Kernighan & Ritchie (*The C
Programming Language, 2e*), Seacord (*Effective C, 2e*), Gustedt (*Modern C,
3e*), and Prinz & Crawford (*C in a Nutshell*).

## License

MIT. See [LICENSE](LICENSE).
