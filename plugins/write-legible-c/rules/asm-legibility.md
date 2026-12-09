---
trigger: glob
globs: "**/*.s, **/*.S, **/*.asm, **/*.inc"
description: Strict Assembly legibility, ABI-safety, and C-FFI guardrails
---

When creating, editing, refactoring, or reviewing Assembly (`.s`, `.S`, `.asm`, `.inc`):

- Load the `write-legible-asm` skill and follow `asm-standard.md` and
  `abi-quickref.md` completely.
- Declare target ISA, OS/ABI, and assembler dialect at the top of the file.
- Include a complete procedure contract comment block above every routine
  (C signature, inputs, outputs, clobbered, preserved, stack/alignment).
- Enforce bounded loops, scoped local labels (`.L<fn>_...` / `.<label>`),
  single unified epilogue after prologue, exact stack alignment (16B pre-call
  on x86-64, 16B ALWAYS on AArch64, 8B at public calls on ARM32), strict
  callee-saved preservation (`xmm6-15` Win64, `d8-15` AArch64, `x18` forbidden
  on Darwin/Win64 ARM64), `vzeroupper` after AVX/AVX2/AVX-512, DWARF `.cfi_*`,
  and ELF `.section .note.GNU-stack,"",@progbits`.
- Pair every computational assembly kernel with a pure-C11 `*_ref` oracle and
  verify with differential + ABI callee-saved canary tests.
