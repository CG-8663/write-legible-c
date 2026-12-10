/* test_ct_eq.c: exhaustive single-bit flip tests for constant-time compare. */

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ct_eq.h"

enum {
    TEST_DIGEST_BYTES = 32,
    TEST_BITS_PER_BYTE = 8
};

/* Dispatches to native assembly kernel. */
static ct_status_t ct_eq_native(uint32_t *out_equal, const uint8_t *a,
                                const uint8_t *b, size_t len);

/* Always-active test check. */
static void test_require(bool ok, const char *label);

/* Flips every individual bit in a 32-byte digest and checks mismatch. */
static void test_single_bit_flips(const uint8_t *a);

int main(void)
{
    uint8_t digest[TEST_DIGEST_BYTES] = {0};
    for (size_t i = 0; i < (size_t)TEST_DIGEST_BYTES; i++) {
        digest[i] = (uint8_t)(i * 11U + 5U);
    }

    uint32_t eq = 0;
    test_require(ct_eq_native(NULL, digest, digest, TEST_DIGEST_BYTES) == CT_STATUS_ERR_ARG,
                 "NULL out_equal");
    test_require(ct_eq_native(&eq, digest, digest, 0) == CT_STATUS_OK && eq == 1U,
                 "zero-len equal");
    test_require(ct_eq_native(&eq, digest, digest, TEST_DIGEST_BYTES) == CT_STATUS_OK && eq == 1U,
                 "identical digest equal");
    test_single_bit_flips(digest);
    printf("PASS: 03-constant-time-crypto clean.\n");
    return 0;
}

static ct_status_t ct_eq_native(uint32_t *out_equal, const uint8_t *a,
                                const uint8_t *b, size_t len)
{
#if defined(__aarch64__)
    return ct_eq_aarch64(out_equal, a, b, len);
#elif defined(__x86_64__)
    return ct_eq_x86_64(out_equal, a, b, len);
#else
    return ct_eq_ref(out_equal, a, b, len);
#endif
}

static void test_require(bool ok, const char *label)
{
    assert(label != NULL);
    if (!ok) {
        fprintf(stderr, "FAIL: %s\n", label);
        exit(EXIT_FAILURE);
    }
}

static void test_single_bit_flips(const uint8_t *a)
{
    uint8_t b[TEST_DIGEST_BYTES] = {0};
    for (size_t byte = 0; byte < (size_t)TEST_DIGEST_BYTES; byte++) {
        for (size_t bit = 0; bit < (size_t)TEST_BITS_PER_BYTE; bit++) {
            memcpy(b, a, TEST_DIGEST_BYTES);
            b[byte] ^= (uint8_t)(1U << bit);
            uint32_t eq_ref = 1U;
            uint32_t eq_asm = 1U;
            test_require(ct_eq_ref(&eq_ref, a, b, TEST_DIGEST_BYTES) == CT_STATUS_OK, "ref");
            test_require(ct_eq_native(&eq_asm, a, b, TEST_DIGEST_BYTES) == CT_STATUS_OK, "asm");
            test_require(eq_ref == 0U && eq_asm == 0U, "single-bit diff detected");
        }
    }
}
