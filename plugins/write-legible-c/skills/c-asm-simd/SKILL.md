---
name: c-asm-simd
description: >-
  High-performance SIMD and vectorization engineering for C11 and Assembly
  (x86-64 SSE/AVX2/AVX-512 and AArch64 NEON). Use when writing, optimizing,
  or reviewing vectorized hot kernels, runtime CPU feature dispatch tables,
  alignment peeling, masked/scalar tails, FMA reductions, branchless
  algorithms, or benchmarking hand-written SIMD against compiler auto-vectorization.
  Triggers: /c-asm-simd, SIMD, AVX2, AVX-512, NEON, vectorize, CPUID dispatch,
  vzeroupper, FMA kernel, branchless.
metadata:
  short-description: "Build & verify AVX2/AVX-512/NEON SIMD kernels with C11 dispatch"
---

# C & Assembly SIMD Engineering

Apply disciplined, profile-justified vectorization that preserves C11 and
Assembly legibility, ABI safety, and bit-exact or bounded-ULP parity with a
scalar C11 reference oracle.

## Prerequisites

Load `write-legible-c` and `write-legible-asm` standards, and read
[references/simd-playbook.md](references/simd-playbook.md) before authoring
any vectorized kernel.

## Workflow

1. **Prove SIMD is earned (Kusswurm rule)**:
   - Write a clean, conforming C11 scalar reference (`*_ref`) with `restrict`
     pointers and compile at `-O2`/`-O3`.
   - Inspect compiler output (`objdump -d` / `otool -tV` / `-fopt-info-vec`)
     and benchmark. Drop to explicit SIMD assembly or intrinsics ONLY when
     profiling proves a meaningful bottleneck the compiler misses.
2. **Choose the right implementation tier**:
   - Portable hot math: C11 + `restrict` (let compiler auto-vectorize) →
     explicit SIMD intrinsics → standalone `.S` assembly kernel (for exact
     register scheduling, FMA accumulator unrolling, or masked tails).
3. **Design the kernel contract**:
   - Declare exact lane width, element type, wraparound vs. saturated integer
     semantics, FMA rounding tolerance, and pointer aliasing (`restrict`).
   - Handle ALL four length regimes with zero out-of-bounds reads:
     `count == 0`, `0 < count < LANES`, exact multiples of `LANES`, and odd
     tails (`count % LANES != 0`).
   - Default to unaligned vector loads/stores (`vmovups`/`vmovdqu`/`ldr q`)
     unless the C header enforces `_Alignas` AND the entry guard verifies
     alignment.
4. **Enforce micro-architectural & ABI hygiene**:
   - **x86-64 AVX/AVX2/AVX-512**: Emit `vzeroupper` before returning or
     calling external code. Never mix legacy non-VEX SSE with VEX/EVEX.
     Align hot loop targets (`.p2align 4`). Avoid excessive unrolling that
     overflows the uop cache; use 2×–4× independent accumulators to hide FMA
     latency.
   - **AArch64 NEON**: Specify explicit lane arrangements (`.4s`, `.2d`,
     `.16b`, `.8h`). Prefer caller-saved `v0–v7` and `v16–v31` to avoid
     saving `d8–d15`. Never touch `x18`.
   - **Branchless inner loops**: Replace unpredictable data-dependent branches
     with vector blends (`vpblendvb`, `vblendvps`, `bsl`/`bit`) or scalar
     `cmovcc`/`csel`.
5. **Wire runtime CPU feature dispatch in C11**:
   - Probe ISA extensions once (`__builtin_cpu_supports` / `cpuid`+`xgetbv`
     on x86-64; `getauxval(AT_HWCAP)` on Linux ARM64; `sysctlbyname` on
     macOS) and select an entry from a `static const` dispatch table (C11
     section 7). Always keep `*_ref` as the baseline fallback.
6. **Verify thoroughly**:
   - Run differential tests against `*_ref` on `count` in
     `{0, 1, 3, 4, 7, 8, 15, 16, 17, 31, 33, 1025}` with unaligned pointer
     offsets (`ptr + 1`, `ptr + 3`) in BOTH debug and release (`-O2 -DNDEBUG`)
     builds.
   - Run an ABI callee-saved register canary harness verifying `rbx`/`r12–r15`
     (SysV), `xmm6–15` (Win64), or `x19–x28`/`d8–d15` (AArch64) are untouched.
   - Run `../../scripts/check_asm_legibility.py` and
     `../../scripts/check_binary_abi.sh` on the built object/binary.
