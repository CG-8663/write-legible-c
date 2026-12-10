# SIMD & Vectorization Playbook

Dense engineering reference for x86-64 (SSE/AVX2/AVX-512) and AArch64 NEON
kernels called from conforming C11.

## 1. Lane Geometry & Register Budgets

| ISA | Register Width | Caller-Saved Vector Regs | Callee-Saved Vector Regs | Lanes (`u8` / `i16` / `f32` / `f64`) |
| :--- | :--- | :--- | :--- | :--- |
| **x86-64 SysV (AVX2)** | 256-bit (`ymm0–ymm15`) | All 16 (`ymm0–ymm15`) | None | 32 / 16 / 8 / 4 |
| **x86-64 Win64 (AVX2)** | 256-bit (`ymm0–ymm15`) | `ymm0–ymm5` | **`xmm6–xmm15`** (low 128b) | 32 / 16 / 8 / 4 |
| **x86-64 SysV (AVX-512)** | 512-bit (`zmm0–zmm31`) | All 32 (`zmm0–zmm31`), `k1–k7` | None | 64 / 32 / 16 / 8 |
| **AArch64 NEON (AAPCS64)** | 128-bit (`v0–v31`) | `v0–v7`, `v16–v31` (24 regs!) | **`d8–d15`** (low 64b of `v8–v15`) | 16 / 8 / 4 / 2 |

## 2. Multi-Accumulator Latency Hiding

FMA instructions (`vfmadd231ps`, `fmla`) typically have 4–5 cycle latency and
0.5 cycle reciprocal throughput (2 per cycle). A single accumulator chain
stalls ~8× below peak hardware throughput.

- Unroll the inner loop **2× or 4× with independent accumulator registers**
  (`ymm0..ymm3` or `v0..v3`), then fold them together once in the reduction
  epilogue (`vaddps ymm0, ymm0, ymm1`, etc.).
- Stop at 4× unrolling unless profiling proves a gain; deeper unrolling
  increases code size and can evict the loop from the decoded uop cache.

## 3. Safe Tail-Handling Decision Table

| Scenario | Recommended Pattern | Why |
| :--- | :--- | :--- |
| **AVX-512** | Opmask tail (`k1 = (1 << rem) - 1`, `vmovups zmm1{k1}{z}, [rsi]`) | Single predicated pass, zero scalar ladder, zero over-read. |
| **AVX2 / NEON (general)** | Main vector loop → horizontal fold → bounded scalar tail loop (`rem < LANES`) | Simple, exact bounds, never touches memory past `buf + count`. |
| **AVX2 / NEON (read-only, `count >= LANES`)** | Final overlapping unaligned vector load at `buf + count - LANES` (idempotent ops only: min/max/search/copy) | Eliminates scalar tail completely; **NEVER** use for accumulating ops (sum/dot) without masking overlap! |

## 4. Runtime CPU Feature Dispatch Pattern (C11 Section 7)

Keep dispatch tables `static const`, initialized once via an explicit init or
atomic/once guard — never scatter loose function pointers across structs:

```c
typedef enum {
    VEC_ISA_REF  = 0,
    VEC_ISA_SIMD = 1
} vec_isa_t;

typedef vec_status_t (*vec_dot_fn_t)(float *restrict out_sum,
                                     const float *restrict a,
                                     const float *restrict b,
                                     size_t count);

static const vec_dot_fn_t VEC_DOT_TABLE[] = {
    [VEC_ISA_REF]  = vec_dot_f32_ref,
#if defined(__aarch64__)
    [VEC_ISA_SIMD] = vec_dot_f32_neon
#elif defined(__x86_64__)
    [VEC_ISA_SIMD] = vec_dot_f32_avx2
#else
    [VEC_ISA_SIMD] = vec_dot_f32_ref
#endif
};
```

- On **x86-64**, AVX2 requires checking BOTH CPUID AVX2/FMA bits AND OSXSAVE +
  `XCR0[2:1] == 0b11` (OS saves YMM state on context switch). On GCC/Clang,
  `__builtin_cpu_supports("avx2") && __builtin_cpu_supports("fma")` performs
  the complete OSXSAVE + feature check safely.
- On **AArch64**, baseline NEON/AdvSIMD is mandatory in ARMv8-A; optional
  extensions (`fp16`, `dotprod`, `sve`, `aes`/`sha2`) require `getauxval`
  (Linux) or `sysctlbyname("hw.optional.arm.FEAT_...")` (macOS).

## 5. Numerical & Safety Pitfalls

- **FMA vs. non-FMA parity**: Fused multiply-add rounds once instead of twice;
  differential tests against `a[i] * b[i] + acc` must allow a documented ULP
  or relative epsilon (or use `fmaf()` in the C11 oracle for bit-exact tests).
- **Integer wraparound vs. saturation**: State explicitly in the procedure
  contract whether packed integer kernels wrap (`vpaddw`/`add`) or saturate
  (`vpaddsw`/`sqadd`).
- **AVX ↔ SSE penalty**: Any x86-64 routine that writes `ymm` or `zmm` MUST
  execute `vzeroupper` on every exit path before returning to C/SSE code.
