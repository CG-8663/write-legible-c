/* vec_ref.c: conforming C11 reference oracle and ABI layout assertions. */

#include <assert.h>
#include <stddef.h>
#include <stdint.h>

#include "vec.h"

_Static_assert(offsetof(vec_f32_span_t, data) == VEC_SPAN_OFF_DATA,
               "vec_f32_span_t.data offset drift");
_Static_assert(offsetof(vec_f32_span_t, len) == VEC_SPAN_OFF_LEN,
               "vec_f32_span_t.len offset drift");
_Static_assert(sizeof(vec_f32_span_t) == VEC_SPAN_SIZEOF,
               "vec_f32_span_t padding or size drift");

/* Propagates any non-OK status to caller. Permitted only in non-acquiring
 * functions. Sole macro allowed to return. */
#define VEC_TRY(expr)                          \
    do {                                       \
        vec_status_t vec_try_s_ = (expr);      \
        if (vec_try_s_ != VEC_STATUS_OK)       \
            return vec_try_s_;                 \
    } while (0)

/* Rejects NULL pointers. Fails with VEC_STATUS_ERR_ARG. */
static vec_status_t vec_validate_ptrs(const float *out_sum, const float *a,
                                      const float *b);

/* Rejects counts whose byte size would wrap size_t. Fails with
 * VEC_STATUS_ERR_OVERFLOW. */
static vec_status_t vec_validate_count(size_t count);

/* Computes scalar dot product over validated non-NULL slices. Pure. */
static float vec_dot_scalar_leaf(const float *restrict a,
                                 const float *restrict b, size_t count);

vec_status_t vec_dot_f32_ref(float *restrict out_sum, const float *restrict a,
                             const float *restrict b, size_t count)
{
    VEC_TRY(vec_validate_ptrs(out_sum, a, b));
    VEC_TRY(vec_validate_count(count));

    *out_sum = vec_dot_scalar_leaf(a, b, count);
    return VEC_STATUS_OK;
}

static vec_status_t vec_validate_ptrs(const float *out_sum, const float *a,
                                      const float *b)
{
    if (out_sum == NULL)
        return VEC_STATUS_ERR_ARG;
    if (a == NULL)
        return VEC_STATUS_ERR_ARG;
    if (b == NULL)
        return VEC_STATUS_ERR_ARG;
    return VEC_STATUS_OK;
}

static vec_status_t vec_validate_count(size_t count)
{
    if (count > SIZE_MAX / (size_t)VEC_F32_BYTES)
        return VEC_STATUS_ERR_OVERFLOW;
    return VEC_STATUS_OK;
}

static float vec_dot_scalar_leaf(const float *restrict a,
                                 const float *restrict b, size_t count)
{
    assert(a != NULL);
    assert(b != NULL);
    float acc = 0.0f;
    for (size_t i = 0; i < count; i++) {
        acc += a[i] * b[i];
    }
    return acc;
}
