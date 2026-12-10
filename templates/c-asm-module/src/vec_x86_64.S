/*
 * vec_x86_64.S: 2x-accumulated x86-64 AVX2+FMA f32 dot-product kernel.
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
    .equ VEC_AVX2_UNROLL_LANES, (VEC_AVX2_LANES * 2)

    .text
    .p2align 4

/*
 * vec_dot_f32_avx2
 * C signature : vec_status_t vec_dot_f32_avx2(float *restrict out_sum,
 *                                             const float *restrict a,
 *                                             const float *restrict b,
 *                                             size_t count);
 * Target/ABI  : x86-64 / System V AMD64 (requires AVX2 + FMA)
 * Inputs      : rdi = out_sum, rsi = a, rdx = b, rcx = count
 * Outputs     : eax = VEC_OK or VEC_ERR_ARG; *out_sum written on VEC_OK
 * Clobbered   : rax, rsi, rdx, rcx, ymm0-ymm5, flags
 * Preserved   : rbx, rbp, r12-r15 (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, no calls
 */
    .globl SYM(vec_dot_f32_avx2)
#if defined(__ELF__)
    .type SYM(vec_dot_f32_avx2), @function
#endif
SYM(vec_dot_f32_avx2):
    .cfi_startproc

    test    rdi, rdi                        /* out_sum == NULL? */
    jz      .Ldot_err_arg
    test    rsi, rsi                        /* a == NULL? */
    jz      .Ldot_err_arg
    test    rdx, rdx                        /* b == NULL? */
    jz      .Ldot_err_arg

    vxorps  ymm0, ymm0, ymm0                /* acc0[0..7] = 0.0f */
    vxorps  ymm1, ymm1, ymm1                /* acc1[0..7] = 0.0f (hides FMA latency) */
    cmp     rcx, VEC_AVX2_UNROLL_LANES
    jb      .Ldot_vec8_check

    .p2align 4
.Ldot_vec16_loop:
    vmovups ymm2, [rsi]
    vmovups ymm3, [rsi + VEC_AVX2_STRIDE_BYTES]
    vmovups ymm4, [rdx]
    vmovups ymm5, [rdx + VEC_AVX2_STRIDE_BYTES]
    vfmadd231ps ymm0, ymm2, ymm4            /* acc0 += a[0..7] * b[0..7] */
    vfmadd231ps ymm1, ymm3, ymm5            /* acc1 += a[8..15] * b[8..15] */
    add     rsi, (VEC_AVX2_STRIDE_BYTES * 2)
    add     rdx, (VEC_AVX2_STRIDE_BYTES * 2)
    sub     rcx, VEC_AVX2_UNROLL_LANES
    cmp     rcx, VEC_AVX2_UNROLL_LANES
    jae     .Ldot_vec16_loop                /* bounded by count / 16 */

.Ldot_vec8_check:
    vaddps  ymm0, ymm0, ymm1                /* merge dual accumulators */
    cmp     rcx, VEC_AVX2_LANES
    jb      .Ldot_reduce

    vmovups ymm2, [rsi]
    vmovups ymm4, [rdx]
    vfmadd231ps ymm0, ymm2, ymm4            /* handle remaining 8-lane chunk */
    add     rsi, VEC_AVX2_STRIDE_BYTES
    add     rdx, VEC_AVX2_STRIDE_BYTES
    sub     rcx, VEC_AVX2_LANES

.Ldot_reduce:
    vextractf128 xmm1, ymm0, 1
    vaddps  xmm0, xmm0, xmm1
    vhaddps xmm0, xmm0, xmm0
    vhaddps xmm0, xmm0, xmm0
    test    rcx, rcx
    jz      .Ldot_store

.Ldot_tail_loop:
    vmovss  xmm2, [rsi]
    vmovss  xmm4, [rdx]
    vfmadd231ss xmm0, xmm2, xmm4
    add     rsi, VEC_F32_BYTES
    add     rdx, VEC_F32_BYTES
    sub     rcx, 1
    jnz     .Ldot_tail_loop                 /* bounded by count % 8 < 8 */

.Ldot_store:
    vmovss  [rdi], xmm0
    vzeroupper                              /* prevent AVX->SSE transition penalty */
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
