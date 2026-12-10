/* test_vec.c: differential oracle, edge-case, and ABI canary verification. */

#include <assert.h>
#include <math.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include "vec.h"

enum {
    TEST_BUF_ELEMS  = 260,
    TEST_CASE_COUNT = 12
};

static const float TEST_EPSILON = 1e-3f;

/* Calls a 4-arg kernel inside an assembly callee-saved register canary wrapper.
 * Returns 0 if every ABI callee-saved register stayed intact. */
extern uint64_t abi_canary_call4(void *fn, void *a0, void *a1,
                                 void *a2, size_t a3, int32_t *out_ret);

/* Always-active test check (fires in both debug and -DNDEBUG release builds). */
static void test_require(bool ok, const char *label);

/* Populates deterministic test vectors. */
static void test_fill_inputs(float *a, float *b, size_t count);

/* Verifies NULL and size_t wraparound guards on public API. */
static void test_boundary_guards(void);

/* Verifies differential parity for one slice and length. */
static void test_case_parity(const float *a, const float *b, size_t count);

/* Verifies ABI callee-saved registers remain intact across assembly call. */
static void test_abi_canary(const float *a, const float *b, size_t count);

int main(void)
{
    static const size_t lengths[TEST_CASE_COUNT] = {
        0, 1, 3, 4, 7, 8, 9, 15, 16, 17, 33, 257
    };
    float a[TEST_BUF_ELEMS] = {0};
    float b[TEST_BUF_ELEMS] = {0};

    test_fill_inputs(a, b, (size_t)TEST_BUF_ELEMS);
    test_boundary_guards();

    for (size_t idx = 0; idx < (size_t)TEST_CASE_COUNT; idx++) {
        test_case_parity(a, b, lengths[idx]);
        if (lengths[idx] + 1 < (size_t)TEST_BUF_ELEMS)
            test_case_parity(a + 1, b + 1, lengths[idx]);
    }

    test_abi_canary(a, b, lengths[TEST_CASE_COUNT - 1]);
    printf("PASS: vec_dot_f32 differential + ABI canary tests clean.\n");
    return 0;
}

static void test_require(bool ok, const char *label)
{
    assert(label != NULL);
    if (!ok) {
        fprintf(stderr, "FAIL: %s\n", label);
        exit(EXIT_FAILURE);
    }
}

static void test_fill_inputs(float *a, float *b, size_t count)
{
    assert(a != NULL);
    assert(b != NULL);
    for (size_t i = 0; i < count; i++) {
        a[i] = (float)((i % 17) + 1) * 0.25f;
        b[i] = (float)((i % 13) + 1) * 0.5f;
    }
}

static void test_boundary_guards(void)
{
    float sample = 1.0f;
    float out = 0.0f;
    test_require(vec_dot_f32(NULL, &sample, &sample, 1) == VEC_STATUS_ERR_ARG,
                 "NULL out_sum");
    test_require(vec_dot_f32(&out, NULL, &sample, 1) == VEC_STATUS_ERR_ARG,
                 "NULL a");
    test_require(vec_dot_f32(&out, &sample, NULL, 1) == VEC_STATUS_ERR_ARG,
                 "NULL b");
    test_require(vec_dot_f32(&out, &sample, &sample, SIZE_MAX) == VEC_STATUS_ERR_OVERFLOW,
                 "SIZE_MAX overflow");
}

static void test_case_parity(const float *a, const float *b, size_t count)
{
    float ref_sum = -1.0f;
    float got_sum = -2.0f;
    test_require(vec_dot_f32_ref(&ref_sum, a, b, count) == VEC_STATUS_OK,
                 "ref ok");
    test_require(vec_dot_f32(&got_sum, a, b, count) == VEC_STATUS_OK,
                 "dispatch ok");
    test_require(fabsf(ref_sum - got_sum) <= TEST_EPSILON,
                 "differential parity");
}

static void test_abi_canary(const float *a, const float *b, size_t count)
{
    float out = 0.0f;
    int32_t ret = -99;
    /* Deviation: casting function pointer to void* solely for assembly canary trampoline. */
    void *target = (void *)(uintptr_t)vec_dot_f32;
    uint64_t diff = abi_canary_call4(target, &out, (void *)(uintptr_t)a,
                                     (void *)(uintptr_t)b, count, &ret);
    test_require(diff == 0, "callee-saved ABI registers intact");
    test_require(ret == VEC_OK, "canary call returned VEC_OK");
}
