---
trigger: glob
globs: "**/*.c, **/*.h"
description: Strict C11 machine-legibility guardrails for C source and header files
---

When creating, editing, refactoring, or reviewing C code (`.c` / `.h`):

- Load the `write-legible-c` skill and follow its full 18-section `c-standard.md`
  checklist (file layout, named constants, module-prefixed naming, orchestrator /
  leaf / adapter altitudes, depth <= 2, bounded loops, no recursion, status
  enums + `MODULE_TRY` only on non-acquiring paths, `const`, fixed-width types,
  context/outputs/inputs parameter order, assertion density on mutating leaves).
- Run the section-16 near-miss test on existing C before accepting it as clean.
- Compile clean under `-std=c11 -Wall -Wextra -Werror -Wconversion -Wshadow`
  and verify tests in both debug (assertions active) and release (`-O2 -DNDEBUG`)
  configurations; guard `count * sizeof(T)` against `size_t` wraparound before
  allocating or passing byte sizes across FFI boundaries.
- If a C header is shared with Assembly (`.S`), guard C-only declarations with
  `#ifndef __ASSEMBLER__` and assert every shared struct offset and total size
  with `_Static_assert(offsetof(...))` and `_Static_assert(sizeof(...))`.
