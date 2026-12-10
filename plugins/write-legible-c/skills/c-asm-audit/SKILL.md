---
name: c-asm-audit
description: >-
  Adversarial C11, Assembly, ABI, and binary security auditor. Use when
  reviewing diffs, hunting undefined behavior (UB), buffer/integer overflows,
  calling-convention violations, stack misalignment, executable stacks,
  format-string bugs, struct-padding drift, or running section-16/17 near-miss
  audits and sanitizer/disassembly verification.
  Triggers: /c-asm-audit, audit C, audit assembly, ABI audit, binary check,
  UB audit, sanitizer check, review C diff, disassembly audit.
metadata:
  short-description: "Audit C11/ASM code & binaries for ABI, UB, and legibility defects"
---

# C & Assembly Adversarial Audit

Perform a rigorous, evidence-backed audit of C11 source, Assembly files,
C↔Assembly boundaries, and compiled object/binary artifacts.

## Prerequisites

Read [references/audit-checklist.md](references/audit-checklist.md) and load
`write-legible-c` / `write-legible-asm` for the normative rule numbers cited
in every finding.

## Audit workflow

1. **Automated static pass (run bundled linters first)**:
   - Run `../../scripts/check_c_legibility.py <files...>` on touched `.c`/`.h`.
   - Run `../../scripts/check_asm_legibility.py <files...>` on touched
     `.s`/`.S`/`.asm`.
   - If compiled `.o` or executables exist, run
     `../../scripts/check_binary_abi.sh <binary_or_obj>`.
2. **Manual C11 defect & UB sweep (Seacord / Gustedt / Erickson)**:
   - Integer overflow (`count * sizeof(T)` wraparound before `malloc`/FFI,
     signed overflow UB, shift by >= width or negative).
   - Memory safety: unvalidated NULL, out-of-bounds indexing, dangling
     pointers / use-after-free, uninitialized reads, missing `const`, strict
     aliasing violations, format-string injection (`printf(user_str)`).
   - Error handling & leaks: unchecked return status, `MODULE_TRY` inside an
     acquiring function, missing cleanup on failure.
   - Section-16 near-miss audit: duplicated mutation, data encoded as control
     flow, interleaved altitudes, declarations before first valid value.
3. **Manual Assembly & ABI sweep**:
   - Callee-saved register preservation (`rbx/rbp/r12–r15`, Win64 `xmm6–15`,
     AArch64 `x19–x28/d8–d15` + `x18` forbidden on Darwin/Win64, RISC-V
     `s0–s11` + `gp`/`tp` forbidden, MIPS `$s0–$s7` + `$at`/`$k0–$k1`).
   - Stack alignment at every `call`/`bl` (x86-64 16B, AArch64 16B ALWAYS,
     ARM32 8B) and exact push/pop symmetry across all exit paths.
   - Loop termination bounds (no unbounded NUL scans), vector tail over-reads,
     `vzeroupper` after YMM/ZMM, `.cfi_*`, `.note.GNU-stack` NX marker.
   - C↔ASM struct-offset `_Static_assert(offsetof(...))` + `sizeof(...)`
     coverage.
4. **Dynamic & sanitizer verification (when buildable)**:
   - Build & test both debug (`-O0 -g -fsanitize=address,undefined`) and
     release (`-O2 -DNDEBUG`) configurations.
   - Inspect disassembly (`objdump -d` / `otool -tV`) on hot/ABI boundaries.
5. **Report findings by severity**:
   - Group into **Critical (UB / memory safety / ABI corruption)**,
     **Major (contract / leak / missing check / near-miss)**, and
     **Minor (layout / naming / comments)** with exact `file:line`, rule
     reference, and minimal concrete fix. Never fabricate unchecked passes.
