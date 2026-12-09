---
name: write-legible-asm
description: >
  Apply a strict machine-legibility, ABI-safety, and C-interoperability
  standard when creating, modifying, refactoring, debugging, auditing, or
  reviewing Assembly code (x86-64, AArch64/ARM64, SIMD AVX2/AVX-512/NEON,
  ARM32/Thumb-2, and embedded/ISR assembly). Use for .s, .S, .asm, and .inc
  files, C-to-Assembly FFI boundaries, inline assembly primitives, and
  assembly test harnesses. Triggers: /write-legible-asm, write legible
  assembly, legible asm, x86-64 assembly, aarch64 assembly, arm64 assembly,
  SIMD kernel, AVX2, AVX-512, NEON, inline asm, calling convention, ABI audit.
  Do not use for high-level application code that has no assembly or ABI
  surface.
metadata:
  short-description: "Enforce legible, ABI-safe Assembly and C-FFI standards"
---

# Write Legible Assembly

Apply the machine-legibility and ABI-safety standard to every Assembly file,
inline-assembly primitive, and C↔Assembly interface created, modified,
reviewed, or presented.

## Load the standard

1. Read [references/asm-standard.md](references/asm-standard.md) completely
   before writing or auditing any Assembly change. Treat it as the normative
   implementation and review checklist.
2. Consult [references/abi-quickref.md](references/abi-quickref.md) to verify
   exact argument registers, callee-saved registers, stack alignment, and
   OS-specific rules (System V AMD64, Win64, AAPCS64 Linux/Darwin, AAPCS32 /
   Thumb-2, PIC24).
3. Whenever the task touches C headers, C wrappers, `_Static_assert` offset
   checks, or a C reference oracle (`*_ref`), also activate and follow the
   companion `write-legible-c` skill (`../write-legible-c/SKILL.md`).

## Workflow

1. **Justify assembly before writing it**: Confirm that C11 cannot express
   the hardware operation or that a measured hot kernel (SIMD, crypto, DSP,
   ISR/boot) justifies dropping to assembly. Prefer standalone `.S`/`.asm`
   files over multi-instruction inline `asm`.
2. **Lock the target contract first**: Identify ISA, OS/ABI, assembler
   dialect (GAS `.S` Intel/ARM64 vs NASM), symbol-prefix convention
   (`SYM()`), and the exact C prototype (`<= 4` parameters; context, outputs,
   inputs order; shared status enum).
3. **Design before emitting instructions**:
   - Share constants, status enums, and struct offsets via a `.S`-includable
     C header guarded with `#ifndef __ASSEMBLER__`, backed by
     `_Static_assert(offsetof(...))` on the C side.
   - Write the procedure contract comment block first (C signature, inputs,
     outputs, clobbered, preserved, stack/alignment).
   - Separate fast-path argument/length guard clauses from the prologue and
     hot kernel loop. Ensure all post-prologue exits converge on one unified
     epilogue.
4. **Implement cleanly**:
   - Keep procedures under 60 instructions (target 20–35).
   - Scope every internal jump target locally (`.L<fn>_...` or `.<label>`).
   - Bound every loop statically by an explicit count or end pointer.
   - For SIMD: handle `count == 0`, `< LANES`, unaligned pointers, and odd
     tails without reading past the buffer; emit `vzeroupper` on x86-64
     AVX/AVX2/AVX-512 exit paths; keep `x18` untouched on AArch64 Darwin.
   - For embedded/ISRs: save/restore all modified state, clear the interrupt
     flag, emit required memory barriers (`dmb`/`dsb`/`isb`), mark Thumb
     functions `.thumb_func`, and use architectural exception return.
   - Emit `.cfi_startproc`/`.cfi_endproc`, `.type`/`.size`, and ELF
     `.section .note.GNU-stack,"",@progbits`.
5. **Verify against a C11 reference oracle**:
   - Assemble with warnings-as-errors (`cc -Wall -Wextra -Werror
     -Wa,--fatal-warnings` or `nasm -w+all -w+error`).
   - Run differential tests comparing the assembly kernel against a
     conforming C11 `*_ref` implementation across edge cases (NULL, 0, 1,
     sub-vector, exact-vector, unaligned, odd tail) plus an ABI callee-saved
     register canary check.
   - Audit every item in Section 15 (Pre-delivery checklist) and run the
     Section 17 near-miss check on any existing assembly before accepting it.

## Resolve constraints

- Follow higher-priority user, ABI, kernel, linker-script, hardware-errata,
  and platform constraints when they conflict with this skill.
- When a constraint forces a deviation (e.g., frozen legacy signature or
  custom register convention in a boot stub), document the exact reason in a
  comment immediately above the affected instruction or procedure.
- Never claim compliance for an assembler, target architecture, or test
  harness you could not execute; report what was verified vs. unverified.

## Deliver

Report the target ISA/ABI, the C↔Assembly contract and register/stack
guarantees, the verification performed (assembler flags, reference-oracle
tests, ABI canary checks), and any documented deviations.
