# Assembly standard for machine-written code

Rules for Assembly that is maximally legible, ABI-safe, and verifiable for
language models and humans, designed as the direct companion to
`c-standard.md`. Every rule exists to make register state, stack alignment,
calling conventions, memory bounds, and C↔Assembly interfaces explicit at the
point of reading so no reader has to simulate hidden machine state across
screens. Follow the rules mechanically. Deviation requires a comment at the
deviation site explaining why.

## Contents

1. [File layout and section discipline](#1-file-layout-and-section-discipline)
2. [Constants and shared C headers](#2-constants-and-shared-c-headers)
3. [Naming and label scoping](#3-naming-and-label-scoping)
4. [Procedures, altitudes, and contract headers](#4-procedures-altitudes-and-contract-headers)
5. [Control flow and bounded loops](#5-control-flow-and-bounded-loops)
6. [Errors and status propagation](#6-errors-and-status-propagation)
7. [Register discipline and data layout](#7-register-discipline-and-data-layout)
8. [Stack frames, alignment, and boundary discipline](#8-stack-frames-alignment-and-boundary-discipline)
9. [C-to-Assembly boundary and inline assembly](#9-c-to-assembly-boundary-and-inline-assembly)
10. [SIMD and vectorization rules](#10-simd-and-vectorization-rules)
11. [Embedded, bare-metal, and ISR rules](#11-embedded-bare-metal-and-isr-rules)
12. [Macros and duplication](#12-macros-and-duplication)
13. [Comments and formatting mechanics](#13-comments-and-formatting-mechanics)
14. [Build hygiene and verification](#14-build-hygiene-and-verification)
15. [Pre-delivery checklist](#15-pre-delivery-checklist)
16. [Skeletons (x86-64 AVX2 and AArch64 NEON)](#16-skeletons-x86-64-avx2-and-aarch64-neon)
17. [Worked example: good but not good enough](#17-worked-example-good-but-not-good-enough)
18. [Provenance](#18-provenance)

## 1. File layout and section discipline

Every `.S`, `.s`, or `.asm` file has this exact top-to-bottom order:

1. File header comment: one to three lines stating what this module owns, the
   target ISA, the ABI, and the assembler dialect.
2. Assembler dialect and target directives (`.intel_syntax noprefix`,
   `.arch`, `.syntax unified`, `default rel`, `bits 64`).
3. Preprocessor `#include` directives (in `.S` files) pulling shared C
   constant/status/offset headers, followed by file-local equates (`.equ` /
   `equ`) and minimal portability macros (such as `SYM(name)`).
4. Read-only data section (`.rodata` / `__TEXT,__const` / `section .rodata`),
   with explicit `.p2align` / `align` directives for vector and lookup tables.
5. Mutable data sections (`.data`, `.bss`) only when strictly required;
   prefer caller-owned state passed via context pointers (mirroring C section
   4).
6. Text section (`.text` / `section .text`): exported C-callable procedures
   first, in the exact order they appear in the companion `.h` file.
7. File-local helper routines, in call order.
8. ELF non-executable stack note at EOF (`.section .note.GNU-stack,"",@progbits`
   guarded by `#if defined(__linux__) && defined(__ELF__)`).

Why: a reader (human or model) learns the target architecture, ABI, syntax
dialect, constants, and data alignment in the first screen before meeting a
single instruction. Explicit section discipline prevents accidental writable
code or executable stacks.

## 2. Constants and shared C headers

- No naked magic numbers in instructions. The only bare numbers allowed in
  logic are `0`, `1`, and self-evident power-of-two shift/scale factors tied
  directly to an element width documented in the register map (e.g., `lsl #2`
  for `uint32_t`). Every other immediate — status codes, struct offsets,
  bitmasks, syscall numbers, lane counts, alignment masks — must be named.
- Prefer `.S` (uppercase S, C-preprocessed GAS) so assembly files `#include`
  the same C header that defines status codes, limits, and struct field
  offsets. Guard C declarations in shared headers with `#ifndef __ASSEMBLER__`.
- Verify every struct offset and total size shared between C and Assembly with
  `_Static_assert(offsetof(struct foo, bar) == FOO_OFF_BAR, "offset drift")`
  and `_Static_assert(sizeof(struct foo) == FOO_SIZEOF, "padding drift")` on
  the C side so silent compiler padding never corrupts assembly loads.
- Put units in constant names: `VEC_LANE_BYTES`, `RING_ALIGN_MASK`,
  `ISR_STACK_BYTES`, `UART_REG_TX_OFF`.
- Derived constants are computed by the assembler, never restated by hand.

Why: hardcoded struct offsets and status integers are the #1 source of silent
memory corruption in mixed C/Assembly codebases. Single-sourcing them via
shared headers and `_Static_assert` makes drift a compile-time error.

## 3. Naming and label scoping

- Every exported symbol carries the same module prefix as its companion C
  header: `vec_dot_f32_avx2`, `rb_copy_neon`, `aes_round_arm64`.
- Include the ISA or dispatch suffix on architecture-specific kernels when a
  module ships multiple implementations: `_scalar`, `_avx2`, `_avx512`,
  `_neon`, `_thumb2`.
- Handle platform symbol-prefix differences (Mach-O leading `_` on macOS vs
  no prefix on ELF Linux) through a single `SYM(name)` macro rather than
  duplicating files.
- Internal branch targets inside a procedure MUST be local labels scoped to
  that procedure: `.L<short_fn>_<purpose>` in GAS (e.g., `.Ldot_loop`,
  `.Ldot_tail`, `.Ldot_done`) or `.<purpose>` in NASM.
- Never emit bare global labels for jump targets inside a procedure body, and
  never jump into the middle of another procedure. Every procedure has
  strictly one entry point.
- Name labels for what happens there (`loop_vec`, `tail_scalar`, `err_arg`,
  `epilogue`), never numbered labels like `L1`, `L2`, `loop2` unless using
  GAS directional labels (`1:`/`1b`/`1f`) inside a 3-line local idiom.

Why: global labels pollute the symbol table and invite cross-procedure jumps.
Descriptive local labels make control-flow graphs readable without tracing
instruction addresses.

## 4. Procedures, altitudes, and contract headers

Every procedure — exported or local — begins with a fixed contract comment
block immediately above its entry label:

```asm
/*
 * vec_dot_f32_avx2
 * C signature : vec_status_t vec_dot_f32_avx2(float *out_sum,
 *                                             const float *a,
 *                                             const float *b,
 *                                             size_t count);
 * Target/ABI  : x86-64 / System V AMD64 (AVX2 + FMA)
 * Inputs      : rdi = out_sum (non-NULL), rsi = a (non-NULL),
 *               rdx = b (non-NULL), rcx = count
 * Outputs     : eax = vec_status_t (VEC_OK / VEC_ERR_ARG); *out_sum written
 * Clobbered   : rax, rcx, r8, ymm0-ymm3, flags
 * Preserved   : rbx, rbp, r12-r15 (leaf; no stack frame)
 * Stack/Align : leaf, 0 bytes allocated, no calls
 */
```

- Every procedure has one job. Target 20–35 instructions; hard cap 60
  instructions (excluding comments and `.rodata` tables). If a kernel exceeds
  60 instructions, split setup/validation from the inner loop or factor out a
  sub-kernel.
- Separate **ABI boundary / validation shims** (argument guards, alignment
  checks, prologue/epilogue) from **pure computation kernels** (tight
  straight-line or vector loops). Do not interleave error-handling branches
  inside hot inner loops.
- Match C section 4 parameter order on every C-callable entry point: context
  pointer first, output pointers next, pure inputs last; buffer pointer
  immediately followed by its element/byte length.
- Maximum 4 parameters for C-callable assembly routines (6 on SysV / 4 on
  Win64 / 4 on ARM32 fit entirely in registers — keeping <=4 guarantees zero
  stack-passed parameters across EVERY supported ABI!). More than 4 parameters
  belongs in a C struct passed by pointer.

Why: keeping C-callable assembly routines to <=4 parameters eliminates
ABI-specific stack argument offsets across SysV AMD64, Win64, AAPCS64, and
AAPCS32 simultaneously. The contract block turns register liveness from a
mental-simulation puzzle into a lookup table.

## 5. Control flow and bounded loops

- **Fast-path guard clauses first**: Validate NULL pointers, zero lengths,
  and bounds at the top of the procedure *before* pushing callee-saved
  registers or allocating a stack frame whenever possible. Early return from
  guards is clean and cheap.
- **Single unified epilogue after frame setup**: Once a procedure allocates
  stack space or pushes callee-saved registers, ALL exit paths MUST converge
  on a single `.L<fn>_done` / `.L<fn>_epilogue` label that restores state in
  strict reverse order. (Unlike C, duplicating epilogues in assembly is a
  prime source of mismatched pushes/pops and stack corruption.)
- **Every loop has a statically evident upper bound**: Drive loops with a
  caller-supplied count decremented to zero (`sub`/`jnz`, `subs`/`b.ne`,
  `cbnz`) or an explicit end pointer (`cmp ptr, end; jb`). Never scan
  null-terminated strings or linked structures in assembly without a
  `max_len` bound.
- **No recursion**, direct or indirect. Convert recursive shapes to an
  explicit bounded worklist in C, and call assembly only for the leaf kernel.
- **Intentional fallthrough** from one labeled block into the next MUST carry
  an explicit `; fallthrough` or `// fallthrough` comment.
- **Branchless hot paths**: Prefer conditional moves/selects (`cmovcc`/`setcc`
  on x86-64, `csel`/`cset` on AArch64) over unpredictable data-dependent
  branches inside inner loops. Align hot loop entry labels (`.p2align 4`)
  and avoid excessive unrolling that evicts the decoded uop cache.
- **No self-modifying code**, no computed jumps except through a named,
  bounds-checked `.rodata` jump table.

Why: unbounded loops in assembly turn missing terminators into arbitrary
memory reads or stack smashes. Unified epilogues guarantee stack and register
symmetry on every exit path.

## 6. Errors and status propagation

- C-callable fallible assembly functions return the companion C module's
  status enum (`0` = `MODULE_OK`, negative values = `MODULE_ERR_*`) in the
  standard integer return register (`eax` on x86-64, `w0` on AArch64, `r0` on
  ARM32, `w0` on PIC24).
- Share the enum values with C via a `.S`-includable header (section 2).
- Never signal errors across a C boundary via `errno`, carry flags, or
  sentinel output values when multiple failure modes exist.
- Internal assembly-only helpers may communicate via status registers or
  condition flags ONLY when documented explicitly in their contract block.
- Keep error-return paths cold and out of line (at the bottom of the function
  or via top-of-function guard branches) so the happy path reads straight
  downward.

Why: C callers can wrap assembly calls in `MODULE_TRY(...)` seamlessly when
assembly returns the exact same status enum type and values.

## 7. Register discipline and data layout

- Every register used in a procedure is assigned one logical role in the
  contract block. Do not silently repurpose a register mid-function; if a
  register changes role between phases (e.g., setup vs tail), add an explicit
  comment at the transition line.
- Keep architectural register names visible in instructions. Use register
  aliases (`.req` on ARM32) sparingly and always `.unreq` them immediately
  after the procedure so aliases never leak across functions.
- Respect ABI register preservation **with zero exceptions** (see
  [abi-quickref.md](abi-quickref.md) for full tables):
  - **x86-64 SysV AMD64**: preserve `rbx, rbp, r12–r15`, MXCSR control bits,
    x87 control word, and `DF = 0`. Never rely on the 128-byte red zone in
    non-leaf functions, kernel code, or signal handlers.
  - **x86-64 Windows x64**: preserve `rbx, rbp, rdi, rsi, r12–r15` AND
    **`xmm6–xmm15`** (128-bit); callers must allocate 32-byte shadow space
    before every `call`.
  - **AArch64 (AAPCS64)**: preserve `x19–x28`, `x29` (FP), `x30` (LR), `sp`,
    and the **lower 64 bits of `v8–v15` (`d8–d15`)**. On Apple Darwin
    (macOS/iOS) and Windows ARM64, **`x18` is reserved by the platform —
    never read or write `x18`**.
  - **ARM32 (AAPCS32 / Thumb-2)**: preserve `r4–r11`, `sp`, `lr`, and
    VFP/NEON `d8–d15` (`s16–s31`). Return via `bx lr` or `pop {..., pc}`.
  - **RISC-V (RV32I/RV64I)**: preserve `s0–s11`, `sp`, and `fs0–fs11`; save
    `ra` (`x1`) in non-leaf routines; **never modify `gp` (`x3`) or `tp`
    (`x4`)**; maintain 16-byte stack alignment (`4B` on RV32E).
  - **MIPS32 (O32)**: preserve `$s0–$s7`, `$fp`, `$sp`, `$gp`, and even FP
    `$f20–$f30`; save `$ra` in non-leaf routines; **never touch `$at` (`$1`)
    or `$k0–$k1`**; account for classic branch delay slots and 16-byte caller
    argument home space.
  - **PIC24**: preserve `W8–W14` and `W15` (SP); `W0–W7` are caller-saved.
- Always state explicit operand widths on memory accesses (`dword ptr`,
  `qword ptr`, `ldrb`, `ldrh`, `ldr w0`, `ldr x0`). Never leave width
  ambiguous.
- Prefer RIP-relative / PC-relative addressing (`[rip + sym]` in Intel
  syntax, `sym(%rip)` in AT&T, `adrp`+`add` on AArch64) so every object file
  is Position-Independent Code (PIC/PIE) by default.
- State endianness assumptions explicitly whenever a routine performs wide
  loads/stores over byte arrays or wire/protocol structs, and enforce natural
  alignment on any word accessed atomically (misaligned loads/stores on
  RISC-V and cache-line-split accesses on x86/ARM are not atomic).
- Guard integer division by zero and signed `INT_MIN / -1` explicitly:
  x86-64 traps (`#DE`), whereas RISC-V `div`/`rem` silently returns `-1` or
  `INT_MIN` without trapping.

Why: one clobbered callee-saved register (`xmm6` on Win64, `d8` on AArch64,
`x18` on macOS, or `rbx` on Linux) corrupts a caller frames away and produces
heisenbugs that vanish under debug builds.

## 8. Stack frames, alignment, and boundary discipline

- **Hardware and ABI alignment invariants**:
  - **x86-64 (SysV & Win64)**: `rsp` is `16n + 8` on function entry (because
    `call` pushed the 8-byte return address). Before issuing any `call`, `rsp`
    MUST be 16-byte aligned (`16n`).
  - **AArch64**: `sp` MUST be 16-byte aligned at **every** memory access
    using `sp` as base (hardware generates an alignment fault otherwise!).
    Always push/pop in pairs (`stp`/`ldp`) or adjust `sp` by multiples of 16.
  - **ARM32 (AAPCS32)**: `sp` MUST be 8-byte aligned at every public call
    boundary (push an even number of 32-bit registers, e.g., `push {r4, lr}`).
- **Annotate stack delta**: Comment the cumulative stack adjustment next to
  every instruction that modifies `sp`/`rsp` (`sub rsp, 24 ; sp aligned 16B`).
- **Emit DWARF CFI directives** in GAS (`.cfi_startproc`,
  `.cfi_def_cfa_offset`, `.cfi_offset`, `.cfi_restore`, `.cfi_endproc`) on
  every non-trivial function so `gdb`/`lldb`, sanitizers, and profilers can
  unwind stack frames cleanly.
- **Boundary validation matches C section 8**:
  - Public C-callable assembly entry points either validate pointers/counts
    and return `MODULE_ERR_ARG`, OR explicitly declare a thin C wrapper in
    the companion `.c` file as the sole public boundary (recommended! Keep
    complex validation in C11 and document `Precondition: validated by
    <c_wrapper>` on the internal assembly symbol).
- **Zero uninitialized stack leaks**: Never return pointers to stack slots,
  and scrub stack buffers holding secrets (keys, nonces) before epilogue
  return.

Why: misaligned stacks cause immediate SIGBUS on AArch64 and SIGSEGV on
aligned SSE/AVX instructions (`movaps`/`vmovdqa`) inside libc functions like
`printf`.

## 9. C-to-Assembly boundary and inline assembly

- **C first, Assembly earned**: Write the module in conforming C11 first.
  Write assembly ONLY when justified by:
  1. Measured hot-path performance (explicit SIMD, crypto, DSP) that beats
     `-O2`/`-O3` compiler output, OR
  2. Architectural operations C cannot express (CPU barriers, special
     registers, context switches, boot/ISR vectors, constant-time primitives).
- **Standalone `.S`/`.asm` files over inline assembly**: Anything over ~5
  instructions, anything with a loop, or anything using vector registers
  belongs in a standalone `.S`/`.asm` file with a C prototype in the module
  header — never inside a giant inline `asm(...)` block.
- **Extended inline `asm` rules** (when a 1–5 instruction hardware primitive
  truly belongs in C):
  - Isolate it inside a single-purpose `static inline` C function with a
    contract comment.
  - Declare EVERY input, output, early-clobber (`=&r`), and clobber (`"cc"`,
    `"memory"`) accurately. Never lie to the compiler's register allocator.
  - Use `__asm__ volatile` (C11 strict-ISO keyword, not bare `asm`, so
    `-std=c11 -pedantic` compiles clean) whenever side effects or ordering
    matter.
  - Prefer symbolic operand names (`%[out]`, `%[in]`) over positional `%0`/`%1`
    so readers never count operand indices.
  - Never hardcode physical registers when constraints (`+r`, `=r`, `r`, `x`)
    can express the operand.
- **Explicit aliasing and overflow contracts**: Mark non-overlapping output
  and input buffers `restrict` on C prototypes (and document overlap rules in
  the assembly contract header). Validate `count <= SIZE_MAX / elem_size` in
  C before multiplying counts into byte offsets passed to assembly.
- **Mandatory pure-C reference oracle**: Every computational assembly kernel
  (`foo_kernel_avx2`, `foo_kernel_neon`) MUST have a companion conforming C11
  reference implementation (`foo_kernel_ref`) behind the exact same signature
  so tests verify bit-exact parity on every platform and provide a portable
  fallback.

Why: inline assembly with wrong clobbers silently breaks only at `-O2`/`-O3`
when the compiler reuses registers. Pairing every kernel with a pure-C
reference turns verification into automated differential testing.

## 10. SIMD and vectorization rules

- **x86-64 AVX/AVX2/AVX-512 transition hygiene**:
  - Emit `vzeroupper` before returning (and before calling any external
    function) whenever `ymm` or `zmm` registers were written, to avoid severe
    AVX↔SSE transition stalls in callers.
  - Never mix legacy non-VEX SSE instructions (`addps`, `movaps`) with
    VEX/EVEX AVX instructions (`vaddps`, `vmovaps`) inside the same function.
- **Alignment and tail handling**:
  - Default to unaligned vector loads/stores (`vmovups`, `vmovdqu`, `ld1`)
    unless the C API explicitly mandates alignment (`_Alignas(32)` /
    `_Alignas(64)`) AND the entry boundary verifies alignment before taking
    the aligned path.
  - Every vectorized loop MUST handle all four length regimes cleanly:
    `count == 0`, `0 < count < LANES`, exact multiples of `LANES`, and
    arbitrary tails (`count % LANES != 0`) — never reading or writing a
    single byte past `buf + count`.
  - On AVX-512, prefer opmask (`k1`–`k7`) predicated loads/stores for tail
    elements over verbose scalar fallback ladders.
- **AArch64 NEON**:
  - Always write explicit lane specifiers (`.4s`, `.2d`, `.16b`, `.8h`) and
    document the lane layout in the register map.
  - Remember AAPCS64 preserves only the lower 64 bits (`d8`–`d15`) of
    `v8`–`v15`; avoid `v8`–`v15` in short kernels or save/restore `d8`–`d15`.
- **Wraparound vs. saturated arithmetic**: Explicitly state in the procedure
  contract block whether packed integer SIMD operations wrap (`vpaddw`,
  `add`) or saturate (`vpaddsw`/`vpaddusw`, `sqadd`/`uqadd`).
- **Runtime CPU feature dispatch**:
  - Never execute optional ISA extensions (AVX2, FMA, AVX-512, ARMv8.2 FP16,
    NEON Crypto, SVE) without a C-level runtime probe (`cpuid`/`xgetbv`,
    `getauxval(AT_HWCAP)`, `sysctlbyname`) selecting a `static const`
    dispatch table entry (matching C section 7!).

Why: missing `vzeroupper`, unguarded aligned loads, and off-by-one vector
over-reads are the three most common production failures in hand-written SIMD.

## 11. Embedded, bare-metal, and ISR rules

- **Interrupt Service Routines (ISRs)**:
  - Save and restore EVERY register modified by the ISR (including caller-
    saved registers and status/flags if the CPU does not auto-stack them).
  - Clear/acknowledge the peripheral interrupt flag before returning so the
    interrupt does not re-fire in an infinite storm.
  - Keep ISRs bounded and short: capture hardware state into a volatile
    buffer or set a flag, then defer processing to the main loop.
  - Return using the exact architectural exception-return instruction
    (`bx lr` with `EXC_RETURN` on Cortex-M, `eret` on AArch64, `iretq` on
    x86-64, `retfie` on PIC24) — never a plain `ret`.
- **MMIO and memory ordering**:
  - Emit explicit memory barriers (`dmb`, `dsb`, `isb` on ARM;
    `mfence`/`sfence`/`lfence` on x86) around DMA descriptors, peripheral
    register writes, and page-table/cache maintenance.
  - Never cache an MMIO register read in a general-purpose register across a
    polling loop.
- **ARM32 / Thumb-2 interworking**:
  - Mark every Thumb routine with `.thumb_func` and `.type sym, %function` so
    the linker sets bit 0 of function pointers and veneer targets.
  - Keep `.ltorg` literal pools within PC-relative load range (`±4 KB` on
    ARM/Thumb-2, `±1 KB` on 16-bit Thumb) in large files.
- **Stack budget visibility**:
  - Document worst-case static stack usage (`Stack: 32 bytes, leaf`) in the
    contract block of every embedded routine so total call-tree stack depth
    remains statically analyzable.

Why: in embedded and bare-metal systems there is no OS safety net. One
unsaved register in an ISR or missing barrier before DMA corrupts unrelated
tasks hours later.

## 12. Macros and duplication

- Use assembler macros ONLY for mechanical, register-explicit boilerplate:
  - Platform symbol export (`SYM(name)`, `FUNC_BEGIN`/`FUNC_END`)
  - Matched prologue/epilogue pairs
  - Bounded lane-unrolling steps where every input/output register is passed
    explicitly as a macro argument.
- **No hidden control flow**: No macro may contain `ret`, or branch to labels
  outside its own local scope.
- **No hidden clobbers**: Document every register and condition-flag effect
  above every macro definition. Never invoke a flag-clobbering macro between
  a compare (`cmp`/`tst`) and its conditional branch.
- Cap macros at ~12 instructions and <=4 arguments. Anything larger becomes a
  named helper procedure or moves to C.
- Never duplicate a non-trivial instruction sequence across two routines;
  extract a local helper or explicit macro once it appears twice.

Why: assembly macros that silently clobber flags or registers invalidate the
reader's local liveness model.

## 13. Comments and formatting mechanics

- **File header**: purpose, target ISA, ABI, assembler syntax.
- **Procedure header**: complete contract block (section 4).
- **Inline comments**: explain *why* and map registers back to domain concepts
  (`sub rcx, 8 ; 8 floats remaining in vector stride`). Banned: restating the
  mnemonic (`add rdi, 4 ; add 4 to rdi`).
- **Layout**:
  - 4-space indent, no tabs, 100-column hard line limit.
  - Labels flush left (column 0), on their own line (never code on the same
    line as a label).
  - Mnemonics at column 4; operands aligned cleanly (typically column 12–16);
    inline comments aligned at a consistent column (typically column 44–48).
  - One instruction per line. No semicolon-separated multi-instruction lines.
  - Blank line between logical phases (guards, prologue, vector loop, scalar
    tail, epilogue).
  - No commented-out dead instructions. Version control remembers.

Why: consistent columns let humans and models scan opcodes vertically,
operands vertically, and semantic annotations vertically without visual noise.

## 14. Build hygiene and verification

- Assemble GAS `.S` files via the C compiler driver (`cc -Wall -Wextra -Werror`)
  with `-Wa,--fatal-warnings` (GNU `as`) so assembler warnings fail the build
  from commit one. For NASM, use `nasm -w+all -w+error`.
- Always mark ELF objects non-executable-stack
  (`.section .note.GNU-stack,"",@progbits`) and verify with `readelf -lW`
  that `GNU_STACK` is `RW` (never `RWE`).
- Emit ELF symbol type and size (`.type sym, @function` and
  `.size sym, .-sym`) so linkers, debuggers, and profilers know exact
  function bounds.
- Every assembly module MUST ship with a C test suite that verifies:
  1. **Differential parity**: bit-exact match against `*_ref` C11 oracle on
     empty, 1-element, sub-vector, exact-vector, unaligned-pointer, odd-tail,
     overflow/edge, and NULL-argument cases.
  2. **ABI callee-saved canary test**: verifies all callee-saved GPRs,
     callee-saved SIMD registers (`xmm6–15` on Win64, `d8–15` on AArch64),
     and `sp` are untouched across the call.
  3. **Disassembly inspection**: spot-check `objdump -d` / `otool -tV` to
     confirm expected encoding, alignment, and absence of unintended
     relocations or literal-pool stalls.
  4. **Debug + release parity**: run the C+Assembly test suite in both debug
     mode (assertions enabled) and release mode (`-O2 -DNDEBUG`) to verify no
     side effects hide inside `assert()` and optimizer reordering preserves
     all ABI contracts.

## 15. Pre-delivery checklist

Before presenting any Assembly code (file or snippet), verify every item:

1. Target ISA, ABI, and assembler dialect declared at the top of the file?
2. Any naked magic number (status code, offset, mask, syscall, lane width)?
   Name it or share it via a `.S`-included C header.
3. Every procedure has the full contract block (C signature, inputs, outputs,
   clobbered, preserved, stack/alignment)?
4. Any procedure over 60 instructions? Split setup from kernel or factor a
   helper.
5. Any C-callable routine taking >4 parameters? Pass a C struct pointer.
6. Every internal jump label scoped locally (`.L<fn>_...` or `.<label>`) with
   a single entry point per procedure?
7. Every loop has a statically evident upper bound (no unbounded scans)?
8. Any recursion? Remove it.
9. All exit paths after prologue converge on a single unified epilogue with
   exact reverse push/pop symmetry?
10. Stack pointer alignment maintained (`16B` before `call` on x86-64, `16B`
    always on AArch64, `8B` at public calls on ARM32) and annotated?
11. Callee-saved registers strictly preserved (including `xmm6–15` on Win64,
    `d8–15` on AArch64, `x18` untouched on Darwin/Win64 ARM64)?
12. `vzeroupper` emitted on x86-64 AVX/AVX2/AVX-512 exit paths, and no
    legacy SSE/VEX mixing?
13. Vector loops handle `count == 0`, `< LANES`, unaligned pointers, and odd
    tails without reading past the buffer?
14. C-callable fallible routines return the shared C status enum (not `errno`
    or flags) and pair with a pure-C `*_ref` oracle?
15. Inline `asm` avoided beyond ~5-instruction hardware primitives, and uses
    `__asm__ volatile` with complete clobbers when used?
16. DWARF `.cfi_*` directives, `.type`/`.size`, and `.note.GNU-stack` present
    on ELF targets?
17. ISRs save/restore all modified state, clear the interrupt source, emit
    required barriers, and use architectural exception return?
18. Comments state *why* and semantic variable roles (never restating opcodes),
    columns aligned, <=100 cols, 4-space indent?

## 16. Skeletons (x86-64 AVX2 and AArch64 NEON)

### Shared C / Assembly header (`vec.h`)

```c
/* vec.h: shared status codes, constants, and API for vector dot product. */
#ifndef VEC_H
#define VEC_H

#define VEC_OK          0
#define VEC_ERR_ARG    -1

#define VEC_F32_BYTES   4
#define VEC_AVX2_LANES  8
#define VEC_NEON_LANES  4

#ifndef __ASSEMBLER__

#include <stddef.h>

typedef enum {
    VEC_STATUS_OK      = VEC_OK,
    VEC_STATUS_ERR_ARG = VEC_ERR_ARG
} vec_status_t;

/* Computes dot product of a[0..count-1] and b[0..count-1]. Writes *out_sum
 * (0.0f when count == 0). Fails with VEC_STATUS_ERR_ARG on NULL pointers. */
vec_status_t vec_dot_f32_ref(float *out_sum, const float *a,
                             const float *b, size_t count);

/* x86-64 AVX2+FMA kernel with identical contract to vec_dot_f32_ref. */
vec_status_t vec_dot_f32_avx2(float *out_sum, const float *a,
                              const float *b, size_t count);

/* AArch64 NEON kernel with identical contract to vec_dot_f32_ref. */
vec_status_t vec_dot_f32_neon(float *out_sum, const float *a,
                              const float *b, size_t count);

#endif /* __ASSEMBLER__ */
#endif /* VEC_H */
```

### Skeleton A: x86-64 System V AMD64 AVX2 (`vec_dot_x86_64.S`)

```asm
/*
 * vec_dot_x86_64.S: AVX2+FMA f32 dot-product kernel.
 * Target/ABI: x86-64 / System V AMD64 (Linux ELF & macOS Mach-O)
 * Dialect:    GNU Assembler, Intel syntax (noprefix)
 */

    .intel_syntax noprefix

#include "vec.h"

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .equ VEC_AVX2_STRIDE_BYTES, (VEC_AVX2_LANES * VEC_F32_BYTES)

    .text
    .p2align 4

/*
 * vec_dot_f32_avx2
 * C signature : vec_status_t vec_dot_f32_avx2(float *out_sum,
 *                                             const float *a,
 *                                             const float *b,
 *                                             size_t count);
 * Target/ABI  : x86-64 / System V AMD64 (requires AVX2 + FMA)
 * Inputs      : rdi = out_sum, rsi = a, rdx = b, rcx = count
 * Outputs     : eax = VEC_OK or VEC_ERR_ARG; *out_sum written on VEC_OK
 * Clobbered   : rax, rsi, rdx, rcx, ymm0-ymm2, flags
 * Preserved   : rbx, rbp, r12-r15 (leaf, no callee-saved regs touched)
 * Stack/Align : leaf, 0 bytes allocated, no calls
 */
    .globl SYM(vec_dot_f32_avx2)
#if defined(__ELF__)
    .type SYM(vec_dot_f32_avx2), @function
#endif
SYM(vec_dot_f32_avx2):
    .cfi_startproc

    /* Boundary validation before touching vector state */
    test    rdi, rdi                        /* out_sum == NULL? */
    jz      .Ldot_err_arg
    test    rsi, rsi                        /* a == NULL? */
    jz      .Ldot_err_arg
    test    rdx, rdx                        /* b == NULL? */
    jz      .Ldot_err_arg

    vxorps  ymm0, ymm0, ymm0                /* acc_vec[0..7] = 0.0f */
    cmp     rcx, VEC_AVX2_LANES
    jb      .Ldot_reduce                    /* skip vector loop if count < 8 */

    .p2align 4
.Ldot_vec_loop:
    vmovups ymm1, [rsi]                     /* load 8 floats from a */
    vmovups ymm2, [rdx]                     /* load 8 floats from b */
    vfmadd231ps ymm0, ymm1, ymm2            /* acc_vec += a[i..i+7] * b[i..i+7] */
    add     rsi, VEC_AVX2_STRIDE_BYTES      /* advance a by 32 bytes */
    add     rdx, VEC_AVX2_STRIDE_BYTES      /* advance b by 32 bytes */
    sub     rcx, VEC_AVX2_LANES             /* count -= 8 */
    cmp     rcx, VEC_AVX2_LANES
    jae     .Ldot_vec_loop                  /* bounded by initial count / 8 */

.Ldot_reduce:
    vextractf128 xmm1, ymm0, 1              /* upper 4 lanes */
    vaddps  xmm0, xmm0, xmm1                /* fold 8 lanes -> 4 */
    vhaddps xmm0, xmm0, xmm0                /* fold 4 lanes -> 2 */
    vhaddps xmm0, xmm0, xmm0                /* fold 2 lanes -> scalar in xmm0[0] */
    test    rcx, rcx
    jz      .Ldot_store

.Ldot_tail_loop:
    vmovss  xmm1, [rsi]                     /* load remaining scalar a[i] */
    vmovss  xmm2, [rdx]                     /* load remaining scalar b[i] */
    vfmadd231ss xmm0, xmm1, xmm2            /* acc += a[i] * b[i] */
    add     rsi, VEC_F32_BYTES
    add     rdx, VEC_F32_BYTES
    sub     rcx, 1
    jnz     .Ldot_tail_loop                 /* bounded by count % 8 < 8 */

.Ldot_store:
    vmovss  [rdi], xmm0                     /* *out_sum = acc */
    vzeroupper                              /* prevent AVX->SSE stall in caller */
    xor     eax, eax                        /* return VEC_OK (0) */
    ret

.Ldot_err_arg:
    mov     eax, VEC_ERR_ARG
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(vec_dot_f32_avx2), .-SYM(vec_dot_f32_avx2)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
```

### Skeleton B: AArch64 AAPCS64 NEON (`vec_dot_aarch64.S`)

```asm
/*
 * vec_dot_aarch64.S: AArch64 NEON f32 dot-product kernel.
 * Target/ABI: AArch64 / AAPCS64 (Linux ELF & Apple Silicon Darwin)
 * Dialect:    GNU Assembler (.S preprocessed)
 */

#include "vec.h"

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .equ VEC_NEON_STRIDE_BYTES, (VEC_NEON_LANES * VEC_F32_BYTES)

    .text
    .p2align 4

/*
 * vec_dot_f32_neon
 * C signature : vec_status_t vec_dot_f32_neon(float *out_sum,
 *                                             const float *a,
 *                                             const float *b,
 *                                             size_t count);
 * Target/ABI  : AArch64 / AAPCS64 (Linux & Apple Darwin; x18 untouched)
 * Inputs      : x0 = out_sum, x1 = a, x2 = b, x3 = count
 * Outputs     : w0 = VEC_OK or VEC_ERR_ARG; *out_sum written on VEC_OK
 * Clobbered   : x0-x3, v0-v2, flags
 * Preserved   : x19-x30, sp, d8-d15, x18 (leaf; no stack frame)
 * Stack/Align : leaf, 0 bytes allocated, SP untouched (16B aligned)
 */
    .globl SYM(vec_dot_f32_neon)
#if defined(__ELF__)
    .type SYM(vec_dot_f32_neon), %function
#endif
SYM(vec_dot_f32_neon):
    .cfi_startproc

    /* Boundary validation */
    cbz     x0, .Ldot_err_arg               /* out_sum == NULL? */
    cbz     x1, .Ldot_err_arg               /* a == NULL? */
    cbz     x2, .Ldot_err_arg               /* b == NULL? */

    movi    v0.4s, #0                       /* acc_vec[0..3] = 0.0f */
    cmp     x3, #VEC_NEON_LANES
    b.lo    .Ldot_reduce                    /* skip vector loop if count < 4 */

    .p2align 4
.Ldot_vec_loop:
    ldr     q1, [x1], #VEC_NEON_STRIDE_BYTES /* load 4 floats from a, advance 16B */
    ldr     q2, [x2], #VEC_NEON_STRIDE_BYTES /* load 4 floats from b, advance 16B */
    fmla    v0.4s, v1.4s, v2.4s             /* acc_vec += a * b (fused) */
    sub     x3, x3, #VEC_NEON_LANES         /* count -= 4 */
    cmp     x3, #VEC_NEON_LANES
    b.hs    .Ldot_vec_loop                  /* bounded by initial count / 4 */

.Ldot_reduce:
    faddp   v0.4s, v0.4s, v0.4s             /* pairwise fold 4 -> 2 lanes */
    faddp   s0, v0.2s                       /* fold 2 -> scalar in s0 */
    cbz     x3, .Ldot_store

.Ldot_tail_loop:
    ldr     s1, [x1], #VEC_F32_BYTES        /* load remaining a[i], advance 4B */
    ldr     s2, [x2], #VEC_F32_BYTES        /* load remaining b[i], advance 4B */
    fmadd   s0, s1, s2, s0                  /* acc += a[i] * b[i] */
    subs    x3, x3, #1
    b.ne    .Ldot_tail_loop                 /* bounded by count % 4 < 4 */

.Ldot_store:
    str     s0, [x0]                        /* *out_sum = acc */
    mov     w0, #VEC_OK
    ret

.Ldot_err_arg:
    mov     w0, #VEC_ERR_ARG
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(vec_dot_f32_neon), .-SYM(vec_dot_f32_neon)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
```

## 17. Worked example: good but not good enough

Most machine-written assembly looks short and clean on a happy-path test, yet
hides ABI hazards, memory-safety flaws, and maintenance traps.

```asm
/* Looks clean, passes a single happy-path test, fails this standard. */
.global to_upper
to_upper:
    push rbx
    mov rbx, rdi
loop:
    mov al, [rdi]
    test al, al
    jz done
    cmp al, 97
    jb next
    cmp al, 122
    ja next
    sub al, 32
    mov [rdi], al
next:
    inc rdi
    jmp loop
done:
    mov rax, rdi
    sub rax, rbx
    pop rbx
    ret
```

The tells, in order of weight:

1. **Unbounded loop / buffer-overrun hazard** (section 5): scans until a NUL
   byte with no `max_len` parameter. A missing NUL reads/writes past the
   buffer indefinitely (Smith Ch. 16, Erickson).
2. **Unnecessary callee-saved register spill** (section 7): uses `rbx` only
   to remember the start pointer when caller-saved `rdx` or `rcx` is free —
   paying push/pop cost and creating a stack-frame invariant for no gain.
3. **No NULL guard or status separation** (sections 6, 8): crashes on NULL
   `buf`, and conflates length with failure instead of returning a status enum
   with an output pointer.
4. **Global internal labels** (section 3): `loop`, `next`, and `done` are
   unscoped global symbols that collide across translation units or pollute
   profiles.
5. **Magic numbers** (section 2): `97`, `122`, and `32` have no names
   (`ASCII_LOWER_A`, `ASCII_LOWER_Z`, `ASCII_CASE_DELTA`).
6. **Missing contract header, dialect directive, CFI, `.type`/`.size`, and
   `GNU-stack` note** (sections 1, 4, 8, 14): silently forces an executable
   stack on older linkers and breaks stack unwinding.

The conforming refactor (bounded, leaf, zero spills, C-status parity):

```asm
/*
 * ascii_upper_x86_64.S: bounded in-place ASCII uppercasing kernel.
 * Target/ABI: x86-64 / System V AMD64 (Linux ELF & macOS Mach-O)
 * Dialect:    GNU Assembler, Intel syntax (noprefix)
 */

    .intel_syntax noprefix

#include "ascii.h"

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .equ ASCII_LOWER_A,    0x61             /* 'a' */
    .equ ASCII_LOWER_Z,    0x7a             /* 'z' */
    .equ ASCII_CASE_DELTA, 0x20             /* 'a' - 'A' */

    .text
    .p2align 4

/*
 * ascii_to_upper_x86_64
 * C signature : ascii_status_t ascii_to_upper_x86_64(uint8_t *buf, size_t len);
 * Target/ABI  : x86-64 / System V AMD64
 * Inputs      : rdi = buf (non-NULL when len > 0), rsi = len (bytes)
 * Outputs     : eax = ASCII_OK or ASCII_ERR_ARG; buf[0..len-1] uppercased
 * Clobbered   : rax, rdi, rsi, rcx, flags
 * Preserved   : rbx, rbp, r12-r15 (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, no calls
 */
    .globl SYM(ascii_to_upper_x86_64)
#if defined(__ELF__)
    .type SYM(ascii_to_upper_x86_64), @function
#endif
SYM(ascii_to_upper_x86_64):
    .cfi_startproc

    test    rdi, rdi                        /* buf == NULL? */
    jz      .Lupper_err_arg
    test    rsi, rsi                        /* len == 0? nothing to do */
    jz      .Lupper_ok

    .p2align 4
.Lupper_loop:
    movzx   eax, byte ptr [rdi]             /* load current byte zero-extended */
    lea     ecx, [eax - ASCII_LOWER_A]      /* unsigned range check: c - 'a' <= 25 */
    cmp     ecx, (ASCII_LOWER_Z - ASCII_LOWER_A)
    ja      .Lupper_next
    sub     eax, ASCII_CASE_DELTA           /* clear lowercase bit */
    mov     byte ptr [rdi], al              /* store uppercased byte */

.Lupper_next:
    add     rdi, 1                          /* advance buf cursor */
    sub     rsi, 1                          /* remaining-- */
    jnz     .Lupper_loop                    /* statically bounded by initial len */

.Lupper_ok:
    xor     eax, eax                        /* return ASCII_OK (0) */
    ret

.Lupper_err_arg:
    mov     eax, ASCII_ERR_ARG
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(ascii_to_upper_x86_64), .-SYM(ascii_to_upper_x86_64)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
```

What the refactor bought: zero stack spills (true leaf), statically bounded
iteration (`len`), single-branch unsigned range check (`c - 'a' <= 25`,
eliminating one branch inside the hot loop), scoped `.Lupper_*` labels,
shared C status enum, explicit byte operand width, CFI metadata, and
non-executable stack annotation.

## 18. Provenance

Every rule here is grounded in architectural ABI specifications, companion C
legibility principles, and established systems/assembly engineering texts:

- `7etsuo/write-legible-c` (`c-standard.md`). The machine-legibility premise,
  fixed file layout, status-enum error discipline, bounded loops, recursion
  ban, parameter ordering, and section-16 near-miss discipline adapted directly
  to Assembly.
- Daniel Kusswurm, *Modern Parallel Programming with C++ and Assembly
  Language* (Apress, 2022) and *Modern X86 Assembly Language Programming,
  3rd Ed.* (Apress, 2023). Explicit SIMD discipline: C/C++ first and SIMD
  only where justified by profiling, AVX/AVX2/AVX-512 three-operand scalar
  and vector idioms, `vzeroupper` hygiene, Windows x64 volatile vs
  nonvolatile XMM registers, and clean C↔Assembly header boundaries.
- Randall Hyde, *The Art of 64-Bit Assembly, Volume 1* (No Starch Press,
  2021). Single-entry procedure discipline, local vs global label scoping,
  named constants, structured macro rules, and x86-64 ABI stack-frame rigor.
- Jeff Duntemann, *x64 Assembly Language Step-by-Step: Programming with
  Linux* (Wiley, 2023) and Ray Seyfarth, *Introduction to 64 Bit Assembly
  Language Programming for Linux and OS X*. Complexity management via
  procedures and macros, System V AMD64 C-library interfacing, Linux ELF vs
  macOS Mach-O symbol/section portability, and GAS vs NASM syntax legibility.
- Stephen Smith, *Programming with 64-Bit ARM Assembly Language* (Apress,
  2020) and *Raspberry Pi Assembly Language Programming* (Apress, 2019).
  AArch64 hardware 16-byte `SP` alignment enforcement, `.S` C-preprocessed
  headers to eliminate magic numbers, NEON lane notation, Linux kernel
  `arch/arm64/lib` patterns, flag-clobber hazards in debug macros, and buffer
  overrun defense via bounded loops.
- William Hohl & Christopher Hinds, *ARM Assembly Language: Fundamentals and
  Techniques, 2nd Ed.* (CRC Press, 2014). ARM32/Thumb-2 interworking
  (`.thumb_func`, `bx`), `ldm`/`stm` stack constraints, exception vectors,
  literal-pool placement, and embedded C/Assembly integration.
- Warren Gay, *RISC-V Assembly Language Programming Using ESP32-C3 and QEMU*
  (Apress). RV32I/RV64I register discipline (`a0–a7`, `s0–s11`, `gp`/`tp`
  reservation, 16-byte stack alignment) and embedded RISC-V C↔Assembly rules.
- Ed Jorgensen, *MIPS Assembly Language Programming Using QtSpim* (UNLV).
  MIPS32 O32 calling conventions (`$a0–$a3`, `$v0–$v1`, `$s0–$s7`, `$at`/`$k0–$k1`
  reservation, `.ent`/`.end` framing, and branch delay-slot discipline).
- Robert B. Reese, *Microcontrollers: From Assembly Language to C Using the
  PIC24 Family* (Cengage). Direct C↔Assembly correspondence, microcontroller
  calling conventions (`W0–W7` caller-saved, `W8–W14` callee-saved), ISR
  latency/acknowledgment discipline, and hardware register safety.
- Richard C. Detmer, *Introduction to 80x86 Assembly Language and Computer
  Architecture* (Jones & Bartlett). Stack-frame layout, procedure parameters,
  status flags, and 64-bit shadow-space conventions.
- Dennis Yurichev, *Reverse Engineering for Beginners: Understanding Assembly
  Language* and Andrew W. Appel, *Modern Compiler Implementation in C*
  (Cambridge). Compiler activation records, multi-ISA calling-convention
  lowering, register allocation, and disassembly-level legibility.
- Jon Erickson, *Hacking: The Art of Exploitation, 2nd Ed.* (No Starch Press,
  2008). Memory segmentation, stack-frame anatomy, buffer/format-string
  exploitation mechanics motivating strict bounds checking and non-executable
  stacks (`.note.GNU-stack`).
- Brian W. Kernighan & Dennis M. Ritchie, *The C Programming Language, 2nd
  Ed.* (Prentice Hall, 1988), Robert C. Seacord, *Effective C, 2nd Ed.* (No
  Starch Press, 2024), Jens Gustedt, *Modern C* (Manning), and Peter Prinz &
  Tony Crawford, *C in a Nutshell* (O'Reilly). C11/C17/C23 type safety,
  alignment, storage duration, undefined-behavior avoidance, and portable ABI
  foundations.
- Official ISA & ABI specifications: System V AMD64 psABI, Microsoft x64
  Calling Convention, Arm Procedure Call Standard for Arm 64-bit (AAPCS64)
  and Apple Darwin ARM64 ABI addendum, Arm AAPCS32, RISC-V ELF psABI, Intel
  64 and IA-32 SDM, and Arm Architecture Reference Manual.
