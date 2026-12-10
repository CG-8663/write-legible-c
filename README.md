# write-legible-c — C11 & Assembly Superpower Repo

[![CI](https://github.com/CG-8663/write-legible-c/actions/workflows/ci.yml/badge.svg)](https://github.com/CG-8663/write-legible-c/actions/workflows/ci.yml)
[![Version](https://img.shields.io/badge/version-v3.1.0-38bdf8.svg)](https://github.com/CG-8663/write-legible-c/releases/tag/v3.1.0)
[![ISAs](https://img.shields.io/badge/ISAs-x86--64%20%7C%20AArch64%20%7C%20ARM32%20%7C%20RISC--V%20%7C%20MIPS32%20%7C%20PIC24-6366f1.svg)](#7-isa--abi-coverage)
[![License: MIT](https://img.shields.io/badge/license-MIT-22c55e.svg)](LICENSE)

> **Live Project Index:** https://cg-8663.github.io/write-legible-c/

**Cross-harness systems engineering agent pack, 5 progressive-disclosure skills,
executable C/Assembly/binary ABI linters, and a verified C11↔Assembly starter
template** — built natively for **Google Antigravity (`agy`)** and packaged for
**Claude Code, Grok Build, OpenAI Codex, OpenCode, Cursor, and Windsurf**.

Forked from [7etsuo/write-legible-c](https://github.com/7etsuo/write-legible-c),
preserving its full 18-section C11 machine-legibility standard verbatim and
extending it into a complete C11 + Assembly engineering platform grounded in
official ABI specifications and 24 systems/assembly engineering reference texts.

---

## What Changed From Upstream (`v1.0.0` → `v3.0.0`)

| Capability | Upstream `v1.0.0` | This Fork `v3.0.0` |
| :--- | :--- | :--- |
| **Target Harnesses** | Grok Build (+ partial Claude manifest) | **Antigravity (`agy`) native** + Claude Code, Grok Build, Codex, OpenCode, Cursor, Windsurf, universal `.agents/` |
| **Custom Agents** | None | **2 agents**: `legible-c-asm` (builder/engineer) + `c-asm-auditor` (read-only adversarial UB/ABI/binary auditor) |
| **Skills** | 1 (`/write-legible-c`) | **5 progressive-disclosure skills**: `/write-legible-c`, `/write-legible-asm`, `/c-asm-simd`, `/c-asm-audit`, `/c-asm-embedded` |
| **Auto-Trigger Rules** | None | **2 glob rules**: `c-legibility` (`**/*.c, **/*.h`) & `asm-legibility` (`**/*.s, **/*.S, **/*.asm, **/*.inc`) |
| **Assembly & ABI Coverage** | None | **18-section Assembly standard** + **7-ISA ABI quickref**: x86-64 (SysV & Win64), AArch64 (Linux & Apple Silicon Darwin), ARM32/Thumb-2, RISC-V (RV32/RV64), MIPS32 O32, PIC24 |
| **Automated Static & Binary Linters** | None | **3 zero-dependency tools**: `check_c_legibility.py`, `check_asm_legibility.py`, `check_binary_abi.sh` (NX stack, `vzeroupper`, `x18`, symbols) |
| **Verified Starter Template** | None | `templates/c-asm-module/`: `_Static_assert` ABI header, C11 oracle, `static const` runtime CPU dispatch, 2×-unrolled AVX2/NEON kernels, **hardware callee-saved ABI canary tests** |
| **Runnable Examples Library** | None | `examples/` (**6 complete, tested C11 + Assembly projects** — 18 C/H files + 7 ASM files across ARM64, x86-64, Thumb-2, RISC-V, MIPS32 — one-shot `make -C examples test sanitize lint clean`) |
| **Continuous Integration** | None | GitHub Actions matrix on **`ubuntu-latest` (x86-64 ELF)** + **`macos-latest` (ARM64 Mach-O)**: debug, `-O2 -DNDEBUG` release, ASan+UBSan, linters, and cross-arch assembly |

---

## Quickstart

### Antigravity (`agy` — recommended)

```bash
git clone https://github.com/CG-8663/write-legible-c.git
cd write-legible-c
./install.sh agy
```

Launch either dedicated agent immediately:

```bash
# Primary C11 & Assembly engineering session
agy --agent legible-c-asm

# Read-only adversarial UB, ABI & binary audit session
agy --agent c-asm-auditor
```

Inside any `agy` session:
- Switch agents via `/agents` (`legible-c-asm` or `c-asm-auditor`) or delegate via `invoke_subagent`.
- Invoke skills explicitly via `/write-legible-c`, `/write-legible-asm`, `/c-asm-simd`, `/c-asm-audit`, or `/c-asm-embedded`.
- Glob rules activate automatically whenever `.c`, `.h`, `.s`, `.S`, `.asm`, or `.inc` files enter context.

### Any other AI harness

```bash
./install.sh claude               # ~/.claude/skills + ~/.claude/agents
./install.sh codex                # ~/.codex/skills + ~/.agents/skills
./install.sh opencode             # ~/.config/opencode/skills + agent
./install.sh grok                 # Grok Build marketplace + plugin
./install.sh cursor /path/repo    # .cursor/rules/*.mdc + 5 skills
./install.sh windsurf /path/repo  # .windsurf/rules + universal .agents/
./install.sh project /path/repo   # Universal .agents/{skills,agents,rules,scripts}
./install.sh all-local            # Auto-detect and install for all local harnesses
```

Pass `--dry-run` before any target to inspect actions first.

---

## Runnable Acceleration Examples (`examples/`)

Every example is original, MIT-licensed, compiled clean under `-std=c11 -Wall
-Wextra -Werror -Wconversion -Wshadow` (Debug + `-O2 -DNDEBUG` Release +
ASan/UBSan), and verified with zero findings by all three bundled linters:

```bash
make -C examples test sanitize lint clean
```

| # | Example | Systems Patterns & Accelerated Skills | Target ISAs |
| :--- | :--- | :--- | :--- |
| 01 | [`01-ring-buffer-c11/`](examples/01-ring-buffer-c11/) | Caller-owned `_init`/`_deinit` (zero heap), `RB_TRY`, power-of-two mask, single-producer status enum, assert density | Portable C11 |
| 02 | [`02-simd-ascii-upper/`](examples/02-simd-ascii-upper/) | Branchless 16B NEON & 32B AVX2 vectorization, shared `#ifndef __ASSEMBLER__` header, unaligned + odd-tail safety, `vzeroupper` | C11 + AArch64 NEON + x86-64 AVX2 |
| 03 | [`03-constant-time-crypto/`](examples/03-constant-time-crypto/) | Zero secret-dependent branches (`eor`/`orr`/`cset` & `xor`/`or`/`sete`), exhaustive 256-bit flip differential verification | C11 + AArch64 + x86-64 |
| 04 | [`04-bytecode-vm-dispatch/`](examples/04-bytecode-vm-dispatch/) | `static const` opcode dispatch table (C11 Section 7), bounded step budget, signed overflow & `INT32_MIN / -1` traps | Portable C11 |
| 05 | [`05-crc32-bitops-inline-asm/`](examples/05-crc32-bitops-inline-asm/) | Safe 1-instruction symbolic inline `__asm__` (`rev`/`bswap`) + branchless IEEE 802.3 CRC32 reference oracle | C11 + AArch64 / x86-64 inline asm |
| 06 | [`06-embedded-mmio-multi-isa/`](examples/06-embedded-mmio-multi-isa/) | Typed `volatile` MMIO UART driver + bounded polling timeout + Cortex-M4 Thumb-2 startup, RISC-V RV32 safe div, MIPS32 O32 sum | C11 + ARMv7E-M + RISC-V + MIPS32 |

---

## Examples of Complex Work

These four end-to-end patterns show what the agents, skills, templates, and
linters enforce on real systems code.

### 1. Dual-Accumulator SIMD FMA Kernel + Runtime CPU Dispatch + Hardware ABI Canary

**Problem:** Write a portable float32 dot product that hits near-peak FMA
throughput on both x86-64 AVX2 and Apple Silicon / Linux AArch64 NEON, never
drifts from its C header, handles unaligned pointers and odd tails safely, and
proves at the hardware register level that no callee-saved register is clobbered.

**How `legible-c-asm` + `/c-asm-simd` solves it** (live in [`templates/c-asm-module/`](templates/c-asm-module/)):

1. **Single-source C / `.S` header (`include/vec.h`)** guarded by
   `#ifndef __ASSEMBLER__`, verified at compile time in `src/vec_ref.c`:
   ```c
   _Static_assert(offsetof(vec_f32_span_t, data) == VEC_SPAN_OFF_DATA,
                  "vec_f32_span_t.data offset drift");
   _Static_assert(offsetof(vec_f32_span_t, len)  == VEC_SPAN_OFF_LEN,
                  "vec_f32_span_t.len offset drift");
   _Static_assert(sizeof(vec_f32_span_t)         == VEC_SPAN_SIZEOF,
                  "vec_f32_span_t padding or size drift");
   ```
2. **Runtime CPU feature dispatch via `static const` table (`src/vec_dispatch.c`)**
   (C11 Section 7 — zero loose function pointers, `size_t` multiplication
   overflow check before calling into assembly):
   ```c
   vec_status_t vec_dot_f32(float *restrict out_sum, const float *restrict a,
                            const float *restrict b, size_t count)
   {
       if (count > SIZE_MAX / (size_t)VEC_F32_BYTES)
           return VEC_STATUS_ERR_OVERFLOW;

       vec_kernel_id_t id = vec_select_kernel();
       assert((size_t)id < (size_t)VEC_KERNEL_NUM);
       return VEC_DOT_DISPATCH[id](out_sum, a, b, count);
   }
   ```
3. **2×-unrolled FMA kernels (`src/vec_aarch64.S` & `src/vec_x86_64.S`)** hiding
   4–5 cycle FMA latency with independent accumulators (`v0`/`v1` or `ymm0`/`ymm1`),
   handling `count == 0`, `< LANES`, exact multiples, and odd scalar tails with
   zero out-of-bounds reads, emitting `vzeroupper` on x86-64, leaving `x18`
   untouched on Apple Darwin ARM64, and shipping `.cfi_*` + `.note.GNU-stack`.
4. **Hardware callee-saved ABI canary (`tests/abi_canary_aarch64.S` / `abi_canary_x86_64.S`)**:
   Seeds `0xCAFEBEEF` into every ABI callee-saved register (`x19–x28` & `d8–d15`
   on AArch64; `rbx` & `r12–r15` on SysV x86-64), invokes `vec_dot_f32`, and
   XOR-verifies every single register upon return.

**Verified live output (`make -C templates/c-asm-module test sanitize lint clean`):**

```text
./test_vec_debug    -> PASS: vec_dot_f32 differential + ABI canary tests clean.
./test_vec_release  -> PASS: vec_dot_f32 differential + ABI canary tests clean.
./test_vec_san      -> PASS: vec_dot_f32 differential + ABI canary tests clean.
check_c_legibility.py    -> PASS: 4 C/H file(s) clean.
check_asm_legibility.py  -> PASS: 4 Assembly file(s) clean.
check_binary_abi.sh      -> [OK] Mach-O arm64 disassembly does not touch x18
                         -> [OK] Mach-O x86_64 AVX/vzeroupper check clean
```

---

### 2. Adversarial Audit: Catching Subtle ABI, Leak, and Near-Miss Bugs

**Problem:** Code that compiles and passes a happy-path unit test still fails in
production — e.g., an acquiring C function using `MODULE_TRY` (leaking memory
on early return), an unbounded NUL-scanning assembly routine clobbering `rbx`,
or an AVX2 routine forgetting `vzeroupper`.

**How `c-asm-auditor` + `/c-asm-audit` catches it automatically:**

```bash
# Static C11 & Assembly lint pass
python3 plugins/write-legible-c/scripts/check_c_legibility.py src/
python3 plugins/write-legible-c/scripts/check_asm_legibility.py asm/

# Binary / object ABI & NX-stack audit
plugins/write-legible-c/scripts/check_binary_abi.sh build/libkernel.a build/app
```

Sample findings caught before code review:
```text
bad.c:3:  [MAJOR C-3]      Banned identifier 'tmp'
bad.c:2:  [CRITICAL C-9]   MODULE_TRY used inside function calling an acquiring routine (risk of resource leak)
bad.c:6:  [MAJOR C-5]      Unjustified goto (decompose or justify narrow cleanup exception)
bad_arm64.S:4: [CRITICAL ASM-7]  AArch64 platform register x18/w18 referenced (reserved on macOS Darwin & Windows ARM64)
bad_avx.S:1:   [CRITICAL ASM-10] YMM/ZMM AVX registers used without vzeroupper (causes AVX->SSE transition penalty)
bad_avx.S:6:   [MAJOR ASM-14]    Missing ELF non-executable stack note (.section .note.GNU-stack,"",@progbits)
```

Then `legible-c-asm` refactors the routine using Section 16 (C) and Section 17
(Assembly) — replacing unbounded NUL scans with bounded `len` loops, turning
2-branch ASCII range checks into single-branch unsigned `lea ecx, [eax - 'a']`,
eliminating unnecessary callee-saved spills so the routine becomes a true
zero-frame leaf, and scoping all internal labels to `.L<fn>_*`.

---

### 3. Bare-Metal Cortex-M4 Thumb-2 Startup, Bounded MMIO & DMA Barriers

**Problem:** Bring up an ARM Cortex-M4 (or RISC-V ESP32-C3 / PIC24) target with
deterministic `.data` copy / `.bss` zeroing, zero heap allocation, no infinite
hardware polling hangs, and architecturally sound MMIO barriers.

**How `legible-c-asm` + `/c-asm-embedded` structures it** (see [`embedded-patterns.md`](plugins/write-legible-c/skills/c-asm-embedded/references/embedded-patterns.md)):

- **Thumb-2 Reset Handler (`startup_cm4.S`)**: `.syntax unified`, `.thumb`,
  `.thumb_func`, `.type Reset_Handler, %function`, bounded end-pointer loops
  (`cmp r0, r1; blo`) over `_sdata.._edata` and `_sbss.._ebss`, explicit
  `.ltorg` literal pool, and documented nonterminating post-`main` `wfi` trap.
- **Typed volatile MMIO accessors (`mmio.h`)**: No compiler-dependent C
  bitfields on peripheral registers; fixed-width `volatile uint32_t *` helpers
  plus bounded timeout loops returning `UART_ERR_TIMEOUT`.
- **Barrier discipline**: `dsb sy` before starting DMA and after clearing IRQ
  pending bits (preventing spurious double-entry on fast cores); `dsb sy; isb`
  after modifying MPU/VTOR; `fence rw, rw` on RISC-V.

---

### 4. Two-Agent Build + Adversarial Audit Pipeline in Antigravity

In Antigravity (`agy`), you can split implementation and verification cleanly
between the two bundled agents:

1. **Build** with `agy --agent legible-c-asm`:
   > *"Implement a constant-time 32-byte digest compare in C11 (`ct_eq_ref`) and AArch64/x86-64 assembly (`ct_eq_neon`, `ct_eq_x86_64`) with a shared header, branchless accumulator, and ABI canary test."*
2. **Audit** independently with `agy --agent c-asm-auditor` (read-only — cannot edit source files):
   > *"Audit the diff and compiled binary for secret-dependent branches, ABI clobbers, stack alignment, UB, and section-16/17 near-misses. Run the linters, ASan/UBSan, `-O2 -DNDEBUG`, and `otool`/`objdump` disassembly checks."*

---

## 7-ISA & ABI Coverage

| Target / ABI | Key Enforced Invariants |
| :--- | :--- |
| **x86-64 System V AMD64** (Linux, BSD, macOS x64) | `rdi, rsi, rdx, rcx, r8, r9`, `xmm0–7`; preserve `rbx, rbp, r12–r15`, `DF=0`; 16B align before `call`; `al` = XMM count for variadics; `vzeroupper` after YMM/ZMM; ELF `.note.GNU-stack` |
| **x86-64 Windows x64** | `rcx, rdx, r8, r9`, positional `xmm0–3`; 32B caller shadow space; preserve **`xmm6–xmm15`** (128b) + `rdi, rsi, rbx, rbp, r12–r15`; `.seh_*` unwind |
| **AArch64 AAPCS64** (Linux & Apple Silicon Darwin) | `x0–x7`, `v0–v7`; **hardware 16B `sp` alignment ALWAYS**; preserve `x19–x28, x29, x30, d8–d15`; **`x18` FORBIDDEN on Darwin/Win64**; `SYM()` Mach-O `_` prefix |
| **ARM32 / Thumb-2** (Linux & Cortex-M) | `r0–r3`; preserve `r4–r11, sp, lr, d8–d15`; 8B public call alignment; `.thumb_func` + `bx lr` interworking; `.ltorg` literal pools |
| **RISC-V RV32I / RV64I** (Linux & ESP32-C3) | `a0–a7`, `fa0–fa7`; preserve `s0–s11, sp, fs0–fs11`; save `ra` in non-leaf; **`gp` (`x3`) and `tp` (`x4`) FORBIDDEN**; explicit divide-by-zero guards (non-trapping `div`/`rem`) |
| **MIPS32 O32** (Linux / embedded / QtSpim) | `$a0–$a3`, `$v0–$v1`; preserve `$s0–$s7, $fp, $sp, $gp, $f20–$f30`; **`$at`/`$k0–$k1` FORBIDDEN**; 16B caller arg home space; branch delay-slot discipline |
| **PIC24 / dsPIC** (XC16) | `W0–W7` caller-saved/args; `W8–W14` callee-saved; `W15` stack grows **UPWARD**; `retfie` ISR return |

---

## Repository Layout

```text
write-legible-c/
├── AGENTS.md                                # Concise repo maintenance rules (Section 17)
├── install.sh                               # Universal installer (agy, claude, codex, opencode, grok, cursor, windsurf, project)
├── docs/index.html                          # GitHub Pages showcase site
├── .github/workflows/ci.yml                 # Matrix CI: Ubuntu x86-64 ELF + macOS ARM64 Mach-O
├── .claude-plugin/ & .grok-plugin/          # Cross-harness catalogs
├── plugins/write-legible-c/                 # Native Antigravity plugin root (v3.0.0)
│   ├── plugin.json
│   ├── README.md
│   ├── assets/logo.svg
│   ├── agents/
│   │   ├── legible-c-asm.md                 # Primary builder + subagent
│   │   └── c-asm-auditor.md                 # Read-only adversarial auditor + subagent
│   ├── rules/
│   │   ├── c-legibility.md                  # Glob: **/*.c, **/*.h
│   │   └── asm-legibility.md                # Glob: **/*.s, **/*.S, **/*.asm, **/*.inc
│   ├── scripts/
│   │   ├── check_c_legibility.py            # Static C11 rule checker
│   │   ├── check_asm_legibility.py          # Static ASM + ABI hazard checker
│   │   └── check_binary_abi.sh              # ELF/Mach-O NX stack, vzeroupper, x18 inspector
│   └── skills/
│       ├── write-legible-c/                 # 18-section C11 standard (7etsuo)
│       ├── write-legible-asm/               # 18-section ASM standard + 7-ISA ABI quickref
│       ├── c-asm-simd/                      # AVX2/AVX-512/NEON + runtime dispatch playbook
│       ├── c-asm-audit/                     # Adversarial UB/ABI/sanitizer checklist
│       └── c-asm-embedded/                  # Cortex-M/RISC-V/PIC24 MMIO/ISR/barrier guide
├── examples/                                # 6 runnable, tested C11 + multi-ISA Assembly examples
├── templates/c-asm-module/                  # Copy-ready verified C11 + AVX2/NEON + ABI canary kit
└── tests/verify_skeletons.sh                # Skeleton, cross-arch asm & linter self-tests
```

## Validate & Test Locally

```bash
# Strict plugin manifest + skeleton compile/assemble + positive/negative linter self-tests
./tests/verify_skeletons.sh

# Full starter template: debug, release (-O2 -DNDEBUG), ASan+UBSan, ABI canary, all 3 linters
make -C templates/c-asm-module test sanitize lint clean

# All 6 C11 + multi-ISA Assembly acceleration examples (18 C/H + 7 ASM files)
make -C examples test sanitize lint clean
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
