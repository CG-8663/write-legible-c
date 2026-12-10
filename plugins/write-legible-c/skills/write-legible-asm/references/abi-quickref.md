# ABI and Register Contract Quick Reference

Normative register, stack, and symbol-export lookup tables for C↔Assembly
interoperability across all supported target architectures.

## 1. Summary matrix

| Target / ABI | Int Args | FP/SIMD Args | Return | Callee-Saved (MUST Preserve) | Stack Align | Special Rules |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **x86-64 SysV** (Linux, BSD, macOS x64) | `rdi, rsi, rdx, rcx, r8, r9` | `xmm0–xmm7` | `rax` (`rdx`), `xmm0` (`xmm1`) | `rbx, rbp, r12–r15`, MXCSR ctrl, x87 CW, `DF=0` | 16B before `call` (`16n+8` at entry) | 128B red zone (leaf user-space only; never in kernel/ISR). `vzeroupper` after YMM/ZMM. |
| **x86-64 Win64** (Windows MSVC/MinGW) | `rcx, rdx, r8, r9` | `xmm0–xmm3` (positional!) | `rax`, `xmm0` | `rbx, rbp, rdi, rsi, r12–r15`, **`xmm6–xmm15`** (128B) | 16B before `call` (`16n+8` at entry) | Caller allocates **32B shadow space** before `call`. Unwind `.seh_*` directives for non-leaf. `vzeroupper` after YMM/ZMM. |
| **AArch64 AAPCS64** (Linux ELF) | `x0–x7` (`w0–w7`) | `v0–v7` (`s0–s7`/`d0–d7`) | `x0–x1`, `v0–v3` | `x19–x28`, `x29` (FP), `x30` (LR), `sp`, **`d8–d15`** (low 64b of `v8–v15`) | **16B ALWAYS** (hardware fault on unaligned SP deref) | `x8` = indirect result ptr; `x9–x15` = scratch; `x16–x17` = IP0/IP1 intra-proc scratch. |
| **AArch64 Darwin** (macOS / iOS Apple Silicon) | `x0–x7` | `v0–v7` | `x0–x1`, `v0–v3` | Same as AAPCS64 | **16B ALWAYS** | **`x18` RESERVED by OS — NEVER touch!** Symbols need leading `_`. Variadic args always passed on stack. |
| **ARM32 AAPCS32** (Linux / Cortex-A / Cortex-M Thumb-2) | `r0–r3` | `s0–s15` / `d0–d7` (hard-float) | `r0–r1`, `s0–s3`/`d0–d1` | `r4–r11`, `sp`, `lr`, `d8–d15` (`s16–s31`) | 8B at public call boundary (4B internal) | `r12` (IP) scratch. Mark Thumb funcs `.thumb_func`; return via `bx lr` or `pop {..., pc}`. |
| **RISC-V RV32/RV64** (Linux / ESP32-C3 / bare-metal) | `a0–a7` (`x10–x17`) | `fa0–fa7` (F/D ext) | `a0–a1`, `fa0–fa1` | `s0–s11` (`x8–x9, x18–x27`), `sp` (`x2`), `fs0–fs11` | **16B** (RV32I/RV64I; 4B on RV32E) | `ra` (`x1`) is caller-saved return addr (save in non-leaf); `gp` (`x3`) and `tp` (`x4`) are reserved — NEVER modify! `zero` (`x0`) hardwired 0. |
| **MIPS32 O32** (Linux / embedded / QtSpim) | `$a0–$a3` | `$f12, $f14` | `$v0–$v1`, `$f0–$f1` | `$s0–$s7`, `$fp` (`$30`), `$sp` (`$29`), `$gp` (`$28`), `$f20–$f30` (even) | **8B** at public call boundary | Caller reserves 16B argument home space (`$a0–$a3`). `$at` (`$1`) assembler temp, `$k0–$k1` OS reserved — NEVER touch. Watch branch delay slots on classic MIPS! |
| **PIC24 / dsPIC** (XC16 C ABI) | `W0–W7` | N/A (soft-FP in `W0–W7`) | `W0` (`W0:W1` 32b, `W0:W3` 64b) | `W8–W14`, `W15` (SP) | 2B (word aligned) | `W14` = frame pointer (`lnk`/`ulnk`), `W15` = stack pointer (grows UPWARD!). |

## 2. x86-64 pitfalls checklist

- **Entry alignment math**: `call` pushes an 8-byte return address, so at the
  first instruction of a function `rsp % 16 == 8`.
  - Pushing 1 register (e.g., `push rbp`) aligns `rsp` to `16n`.
  - Pushing an odd number of 8-byte registers leaves `rsp` 16B aligned;
    pushing an even number requires `sub rsp, 8` (or `+ 16k + 8`) before any
    `call`.
- **Variadic C functions on SysV AMD64** (e.g., `printf`): `al` MUST hold the
  number of vector registers (`0..8`) passing floating-point arguments. Set
  `xor eax, eax` when passing zero FP args.
- **Win64 positional argument slots**: If arg 1 is `int` (`rcx`) and arg 2 is
  `double`, arg 2 goes in **`xmm1`** (NOT `xmm0`)!
- **AVX ↔ SSE penalty**: Any routine touching `ymm0–ymm15` or `zmm0–zmm31`
  MUST execute `vzeroupper` before returning or calling external functions.
- **Zero-extension rule**: Writing a 32-bit register (`mov eax, 1`, `xor eax, eax`)
  automatically zeroes the upper 32 bits of `rax`. Writing 8-bit or 16-bit
  sub-registers (`mov al, 1`) does NOT zero upper bits and can cause partial
  register stalls — prefer `movzx eax, byte ptr [...]`.

## 3. AArch64 (ARM64) pitfalls checklist

- **16-byte SP invariant**: Unlike x86-64, AArch64 hardware raises an
  alignment fault (`SIGBUS`) if `sp` is not 16-byte aligned when used as a
  base address. Push/pop pairs (`stp x29, x30, [sp, #-16]!` /
  `ldp x29, x30, [sp], #16`) or allocate stack frames in multiples of 16.
- **Zero-extension rule**: Writing `w0` zeroes the upper 32 bits of `x0`.
- **Platform register `x18`**: Reserved on macOS/iOS (Darwin) and Windows
  ARM64. Treat `x18` as forbidden in all portable AArch64 code.
- **NEON callee-saved nuance**: Only the bottom 64 bits (`d8–d15`) of
  `v8–v15` are callee-saved; the upper 64 bits are caller-saved. Prefer
  `v0–v7` and `v16–v31` (all caller-saved!) in leaf SIMD kernels to avoid
  saving any vector registers at all.
- **Darwin Mach-O quirks**:
  - Exported C symbols carry a leading underscore (`_my_func`).
  - Use `adrp x8, _sym@PAGE` + `add x8, x8, _sym@PAGEOFF` on Darwin vs
    `adrp x8, sym` + `add x8, x8, :lo12:sym` on ELF Linux.
  - Omit `.type`, `.size`, and `.note.GNU-stack` on Mach-O (guard with
    `#if defined(__ELF__)`).

## 4. ARM32 / Thumb-2 & Embedded pitfalls checklist

- **Thumb interworking**: Always emit `.syntax unified`, `.thumb`,
  `.thumb_func`, and `.type fn, %function` for Thumb-2 functions (Cortex-M).
  Never overwrite `pc` from `lr` via `mov pc, lr` on interworking targets —
  always use `bx lr` (or `pop {r4-r7, pc}`).
- **Cortex-M hardware ISR stacking**: On exception entry, Cortex-M hardware
  automatically stacks `{r0-r3, r12, lr, pc, xpsr}` (and lazy-stacks FP
  `s0-s15, fpscr` when FPU is enabled). The ISR MUST still preserve `r4-r11`
  (and `s16-s31` if used) and return via `bx lr` with the `EXC_RETURN` magic
  value preserved in `lr`.
- **PIC24 stack direction**: Unlike x86 and ARM, the PIC24 stack grows toward
  **higher** addresses (`W15` increments on push, decrements on pop).

## 5. RISC-V (RV32I / RV64I) pitfalls checklist

- **Reserved registers**: NEVER modify `gp` (`x3`, global pointer) or `tp`
  (`x4`, thread pointer) in C-callable functions.
- **Return address `ra` (`x1`)**: Caller-saved! Non-leaf functions MUST save
  `ra` to the 16-byte-aligned stack frame on entry and restore it before `ret`.
- **No divide-by-zero trap**: RISC-V `div`/`rem` silently returns `-1` (div
  by 0) or `INT_MIN` (`INT_MIN / -1`) without raising an exception — check
  divisors explicitly before dividing.
- **Natural alignment for atomics**: Misaligned memory accesses are slow or
  trap on embedded cores (e.g., ESP32-C3) and are never atomic.

## 6. MIPS32 (O32) pitfalls checklist

- **Reserved registers**: NEVER modify `$at` (`$1`, assembler temporary),
  `$k0–$k1` (`$26–$27`, kernel/exception handlers), or `$gp` (`$28`, global
  pointer); `$zero` (`$0`) is hardwired 0.
- **Branch delay slot**: Classic MIPS executes the single instruction
  immediately following a branch/jump (`beq`, `jal`, `jr $ra`) before taking
  the jump. Under `.set noreorder`, place an explicit `nop` or verified safe
  instruction in every delay slot.
- **16-byte argument home area**: Under O32, callers MUST reserve at least 16
  bytes on the stack for `$a0–$a3` before `jal` even when all arguments fit
  in registers, and keep `$sp` 8-byte aligned.
- **Procedure metadata**: Wrap procedures in `.ent fn` / `.end fn` and
  `.frame` directives for GAS/ELF unwind metadata.

## 7. C ↔ Assembly struct-offset & ABI verification pattern

Always place compile-time offset assertions in the companion `.c` file:

```c
#include <stddef.h>
#include "ring_abi.h"

_Static_assert(offsetof(ring_t, head) == RING_OFF_HEAD, "ring_t.head drift");
_Static_assert(offsetof(ring_t, tail) == RING_OFF_TAIL, "ring_t.tail drift");
_Static_assert(sizeof(ring_t)         == RING_SIZEOF,   "ring_t size drift");
```

And test every C-callable assembly kernel against:
1. A pure-C11 reference implementation (`*_ref`) for bit-exact parity.
2. An ABI canary wrapper verifying callee-saved GPRs, SIMD regs, and `sp`.
