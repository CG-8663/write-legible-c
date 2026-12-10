/*
 * vec_aarch64.S: 2x-accumulated AArch64 NEON f32 dot-product kernel.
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
    .equ VEC_NEON_UNROLL_LANES, (VEC_NEON_LANES * 2)

    .text
    .p2align 4

/*
 * vec_dot_f32_neon
 * C signature : vec_status_t vec_dot_f32_neon(float *restrict out_sum,
 *                                             const float *restrict a,
 *                                             const float *restrict b,
 *                                             size_t count);
 * Target/ABI  : AArch64 / AAPCS64 (Linux & Apple Darwin; x18 untouched)
 * Inputs      : x0 = out_sum, x1 = a, x2 = b, x3 = count
 * Outputs     : w0 = VEC_OK or VEC_ERR_ARG; *out_sum written on VEC_OK
 * Clobbered   : x0-x3, v0-v5, flags
 * Preserved   : x19-x30, sp, d8-d15, x18 (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, SP untouched (16B aligned)
 */
    .globl SYM(vec_dot_f32_neon)
#if defined(__ELF__)
    .type SYM(vec_dot_f32_neon), %function
#endif
SYM(vec_dot_f32_neon):
    .cfi_startproc

    cbz     x0, .Ldot_err_arg               /* out_sum == NULL? */
    cbz     x1, .Ldot_err_arg               /* a == NULL? */
    cbz     x2, .Ldot_err_arg               /* b == NULL? */

    movi    v0.4s, #0                       /* acc0[0..3] = 0.0f */
    movi    v1.4s, #0                       /* acc1[0..3] = 0.0f (hides FMA latency) */
    cmp     x3, #VEC_NEON_UNROLL_LANES
    b.lo    .Ldot_vec4_check

    .p2align 4
.Ldot_vec8_loop:
    ldp     q2, q3, [x1], #(VEC_NEON_STRIDE_BYTES * 2)
    ldp     q4, q5, [x2], #(VEC_NEON_STRIDE_BYTES * 2)
    fmla    v0.4s, v2.4s, v4.4s             /* acc0 += a[0..3] * b[0..3] */
    fmla    v1.4s, v3.4s, v5.4s             /* acc1 += a[4..7] * b[4..7] */
    sub     x3, x3, #VEC_NEON_UNROLL_LANES
    cmp     x3, #VEC_NEON_UNROLL_LANES
    b.hs    .Ldot_vec8_loop                 /* bounded by count / 8 */

.Ldot_vec4_check:
    fadd    v0.4s, v0.4s, v1.4s             /* merge dual accumulators */
    cmp     x3, #VEC_NEON_LANES
    b.lo    .Ldot_reduce

    ldr     q2, [x1], #VEC_NEON_STRIDE_BYTES
    ldr     q4, [x2], #VEC_NEON_STRIDE_BYTES
    fmla    v0.4s, v2.4s, v4.4s             /* handle remaining 4-lane chunk */
    sub     x3, x3, #VEC_NEON_LANES

.Ldot_reduce:
    faddp   v0.4s, v0.4s, v0.4s             /* fold 4 -> 2 lanes */
    faddp   s0, v0.2s                       /* fold 2 -> scalar s0 */
    cbz     x3, .Ldot_store

.Ldot_tail_loop:
    ldr     s2, [x1], #VEC_F32_BYTES
    ldr     s4, [x2], #VEC_F32_BYTES
    fmadd   s0, s2, s4, s0                  /* acc += a[i] * b[i] */
    subs    x3, x3, #1
    b.ne    .Ldot_tail_loop                 /* bounded by count % 4 < 4 */

.Ldot_store:
    str     s0, [x0]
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
