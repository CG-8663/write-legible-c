/* vec.h: shared C11/Assembly constants, status enum, and dot-product API. */
#ifndef VEC_H
#define VEC_H

#define VEC_OK            0
#define VEC_ERR_ARG      -1
#define VEC_ERR_OVERFLOW -2

#define VEC_F32_BYTES     4
#define VEC_AVX2_LANES    8
#define VEC_NEON_LANES    4

/* Shared struct ABI layout constants (verified via _Static_assert in C). */
#define VEC_SPAN_OFF_DATA 0
#define VEC_SPAN_OFF_LEN  8
#define VEC_SPAN_SIZEOF   16

#ifndef __ASSEMBLER__

#include <stddef.h>
#include <stdint.h>

typedef enum {
    VEC_STATUS_OK           = VEC_OK,
    VEC_STATUS_ERR_ARG      = VEC_ERR_ARG,
    VEC_STATUS_ERR_OVERFLOW = VEC_ERR_OVERFLOW
} vec_status_t;

/* Non-owning read-only float slice. Invariant: data != NULL when len > 0. */
typedef struct {
    const float *data;
    size_t       len;
} vec_f32_span_t;

/* Computes dot product using the best runtime-supported ISA kernel.
 * Writes *out_sum (0.0f when count == 0). Fails with VEC_STATUS_ERR_ARG on
 * NULL pointers or VEC_STATUS_ERR_OVERFLOW on byte-size wraparound. */
vec_status_t vec_dot_f32(float *restrict out_sum, const float *restrict a,
                         const float *restrict b, size_t count);

/* Portable conforming C11 reference oracle for differential verification. */
vec_status_t vec_dot_f32_ref(float *restrict out_sum, const float *restrict a,
                             const float *restrict b, size_t count);

#if defined(__x86_64__)
/* x86-64 System V AVX2+FMA kernel matching vec_dot_f32_ref contract. */
vec_status_t vec_dot_f32_avx2(float *restrict out_sum, const float *restrict a,
                              const float *restrict b, size_t count);
#endif

#if defined(__aarch64__)
/* AArch64 AAPCS64 NEON kernel matching vec_dot_f32_ref contract. */
vec_status_t vec_dot_f32_neon(float *restrict out_sum, const float *restrict a,
                              const float *restrict b, size_t count);
#endif

#endif /* __ASSEMBLER__ */
#endif /* VEC_H */
