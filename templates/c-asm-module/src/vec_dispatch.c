/* vec_dispatch.c: runtime ISA feature selection via static const table. */

#include <assert.h>
#include <stddef.h>
#include <stdint.h>

#include "vec.h"

typedef enum {
    VEC_KERNEL_REF  = 0,
    VEC_KERNEL_SIMD = 1,
    VEC_KERNEL_NUM  = 2
} vec_kernel_id_t;

typedef vec_status_t (*vec_dot_fn_t)(float *restrict out_sum,
                                     const float *restrict a,
                                     const float *restrict b, size_t count);

static const vec_dot_fn_t VEC_DOT_DISPATCH[VEC_KERNEL_NUM] = {
    [VEC_KERNEL_REF]  = vec_dot_f32_ref,
#if defined(__aarch64__)
    [VEC_KERNEL_SIMD] = vec_dot_f32_neon
#elif defined(__x86_64__)
    [VEC_KERNEL_SIMD] = vec_dot_f32_avx2
#else
    [VEC_KERNEL_SIMD] = vec_dot_f32_ref
#endif
};

/* Selects the fastest safe kernel for the active CPU. Pure. */
static vec_kernel_id_t vec_select_kernel(void);

vec_status_t vec_dot_f32(float *restrict out_sum, const float *restrict a,
                         const float *restrict b, size_t count)
{
    if (count > SIZE_MAX / (size_t)VEC_F32_BYTES)
        return VEC_STATUS_ERR_OVERFLOW;

    vec_kernel_id_t id = vec_select_kernel();
    assert((size_t)id < (size_t)VEC_KERNEL_NUM);
    return VEC_DOT_DISPATCH[id](out_sum, a, b, count);
}

static vec_kernel_id_t vec_select_kernel(void)
{
#if defined(__aarch64__)
    return VEC_KERNEL_SIMD;
#elif defined(__x86_64__) && (defined(__GNUC__) || defined(__clang__))
    if (__builtin_cpu_supports("avx2") && __builtin_cpu_supports("fma"))
        return VEC_KERNEL_SIMD;
    return VEC_KERNEL_REF;
#else
    return VEC_KERNEL_REF;
#endif
}
