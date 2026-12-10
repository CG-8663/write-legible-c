# C11, Assembly & Binary Audit Checklist

Structured defect catalog grounded in CERT C (*Effective C 2e*), *Modern C 3e*,
*Hacking: The Art of Exploitation 2e*, *Reverse Engineering for Beginners*,
and `c-standard.md` / `asm-standard.md`.

## 1. Critical Defects (Ship Blockers)

| Class | What to hunt | Verification |
| :--- | :--- | :--- |
| **ABI Register Clobber** | Modified callee-saved GPR/SIMD without save/restore; `x18` touched on Darwin ARM64; `xmm6–15` clobbered on Win64; `gp`/`tp` written on RISC-V | Callee-saved canary harness + manual register map check |
| **Stack Misalignment / Imbalance** | Odd/even push mismatch before x86-64 `call`; non-16B `sp` deref on AArch64; mismatched push/pop on error branch | Track cumulative SP delta per basic block; verify unified epilogue |
| **Buffer / Integer Overflow** | `count * sizeof(T)` wraparound; unbounded NUL scan in asm; SIMD load/store reading past `buf + count`; off-by-one loop bound | ASan + boundary tests (`0`, `1`, `LANES-1`, `LANES+1`, `SIZE_MAX`) |
| **Undefined Behavior (C11)** | Signed integer overflow; shift >= bit-width; strict-aliasing pointer punning; use-after-free / double-free; NULL deref; side effects in `assert()` | `-fsanitize=address,undefined` + debug vs `-O2 -DNDEBUG` |
| **Executable Stack / NX Hazard** | Missing `.section .note.GNU-stack,"",@progbits` in ELF `.S`/`.s` | `readelf -lW` confirms `GNU_STACK` is `RW` (not `RWE`) |
| **Struct Layout Drift** | Hardcoded numeric offsets in `.S`/`.asm` with no C `_Static_assert(offsetof(...))` & `sizeof(...)` | Grep immediate offsets in asm; cross-check C header |
| **Inline ASM Clobber Bug** | Missing early-clobber (`=&`), omitted `"cc"`/`"memory"`, or missing `volatile` on side-effecting primitive | Inspect disassembly at `-O2` and `-O3` |
| **ISR / Concurrency Hazard** | Unsaved caller-saved reg in ISR, unacknowledged interrupt flag, missing `dmb`/`dsb`/`fence` before DMA, non-`volatile` MMIO | Review ISR prologue/epilogue + peripheral ack sequence |

## 2. Compiler & Sanitizer Verification Matrix

```bash
# Strict C11 compile gate
cc -std=c11 -Wall -Wextra -Werror -Wconversion -Wshadow -Wpedantic

# Debug + sanitizers (Linux / macOS)
cc -std=c11 -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined

# Release parity gate (catches side effects hidden inside assert())
cc -std=c11 -O2 -DNDEBUG -Wall -Wextra -Werror -Wconversion -Wshadow

# Assembly warnings-as-errors (GNU as / Clang integrated assembler)
cc -Wall -Wextra -Werror -Wa,--fatal-warnings -c kernel.S

# Binary / ELF / Mach-O inspection
nm -gU kernel.o                 # macOS exported symbols
readelf -sW -lW binary          # Linux symbols & GNU_STACK (must be RW)
objdump -d -M intel kernel.o    # x86-64 disassembly
otool -tV kernel.o              # macOS AArch64/x86-64 disassembly
```
