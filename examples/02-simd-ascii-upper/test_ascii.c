/* test_ascii.c: exhaustive differential tests for SIMD ASCII uppercase. */

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ascii.h"

enum {
    TEST_ALL_BYTES  = 256,
    TEST_CASE_COUNT = 10
};

/* Dispatches to the native host SIMD kernel or falls back to ref. */
static ascii_status_t ascii_upper_native(uint8_t *buf, size_t len);

/* Always-active test check. */
static void test_require(bool ok, const char *label);

/* Tests all 256 byte values including '`' (0x60) and '{' (0x7B) boundaries. */
static void test_all_byte_values(void);

/* Tests edge, unaligned, exact-vector, and odd-tail lengths. */
static void test_length_matrix(void);

int main(void)
{
    test_require(ascii_upper_native(NULL, 1) == ASCII_STATUS_ERR_ARG, "NULL buf");
    test_all_byte_values();
    test_length_matrix();
    printf("PASS: 02-simd-ascii-upper clean.\n");
    return 0;
}

static ascii_status_t ascii_upper_native(uint8_t *buf, size_t len)
{
#if defined(__aarch64__)
    return ascii_upper_neon(buf, len);
#elif defined(__x86_64__)
    if (__builtin_cpu_supports("avx2"))
        return ascii_upper_avx2(buf, len);
    return ascii_upper_ref(buf, len);
#else
    return ascii_upper_ref(buf, len);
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

static void test_all_byte_values(void)
{
    uint8_t ref_buf[TEST_ALL_BYTES] = {0};
    uint8_t got_buf[TEST_ALL_BYTES] = {0};
    for (size_t i = 0; i < (size_t)TEST_ALL_BYTES; i++) {
        ref_buf[i] = (uint8_t)i;
        got_buf[i] = (uint8_t)i;
    }
    test_require(ascii_upper_ref(ref_buf, TEST_ALL_BYTES) == ASCII_STATUS_OK, "ref ok");
    test_require(ascii_upper_native(got_buf, TEST_ALL_BYTES) == ASCII_STATUS_OK, "simd ok");
    test_require(memcmp(ref_buf, got_buf, TEST_ALL_BYTES) == 0, "all 256 bytes match");
}

static void test_length_matrix(void)
{
    static const size_t lengths[TEST_CASE_COUNT] = {
        0, 1, 7, 15, 16, 17, 31, 32, 33, 131
    };
    uint8_t src[TEST_ALL_BYTES] = {0};
    for (size_t i = 0; i < (size_t)TEST_ALL_BYTES; i++) {
        src[i] = (uint8_t)((i * 7U + 33U) & 0xFFU);
    }
    for (size_t idx = 0; idx < (size_t)TEST_CASE_COUNT; idx++) {
        uint8_t ref_buf[TEST_ALL_BYTES] = {0};
        uint8_t got_buf[TEST_ALL_BYTES] = {0};
        memcpy(ref_buf, src, TEST_ALL_BYTES);
        memcpy(got_buf, src, TEST_ALL_BYTES);
        /* Offset by +1 to test unaligned SIMD loads/stores and guard trailing bytes. */
        test_require(ascii_upper_ref(ref_buf + 1, lengths[idx]) == ASCII_STATUS_OK, "ref len");
        test_require(ascii_upper_native(got_buf + 1, lengths[idx]) == ASCII_STATUS_OK, "simd len");
        test_require(memcmp(ref_buf, got_buf, TEST_ALL_BYTES) == 0, "exact slice + no overwrite");
    }
}
