/* test_bitops.c: verifies symbolic inline __asm__ bswap32 and IEEE CRC32. */

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include "bitops.h"

enum {
    TEST_CHECK_LEN   = 9,
    TEST_CRC32_CHECK = 0xCBF43926U,
    TEST_BSWAP_COUNT = 4
};

/* Always-active test check. */
static void test_require(bool ok, const char *label);

/* Compares symbolic inline __asm__ bswap32 against C11 reference oracle. */
static void test_bswap_parity(void);

/* Verifies IEEE 802.3 CRC32 standard vector ("123456789" -> 0xCBF43926). */
static void test_crc32_vector(void);

int main(void)
{
    test_bswap_parity();
    test_crc32_vector();
    printf("PASS: 05-crc32-bitops-inline-asm clean.\n");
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

static void test_bswap_parity(void)
{
    static const uint32_t cases[TEST_BSWAP_COUNT] = {
        0x00000000U, 0x12345678U, 0xDEADBEEFU, 0xFFFFFFFFU
    };
    for (size_t i = 0; i < (size_t)TEST_BSWAP_COUNT; i++) {
        uint32_t ref = bitops_bswap32_ref(cases[i]);
        uint32_t hw = bitops_bswap32_hw(cases[i]);
        test_require(hw == ref, "bswap32 hw == ref");
    }
}

static void test_crc32_vector(void)
{
    static const uint8_t check[TEST_CHECK_LEN] = {
        '1', '2', '3', '4', '5', '6', '7', '8', '9'
    };
    uint32_t crc = 0;
    test_require(bitops_crc32_ref(NULL, check, TEST_CHECK_LEN) == BITOPS_ERR_ARG,
                 "NULL out_crc");
    test_require(bitops_crc32_ref(&crc, check, TEST_CHECK_LEN) == BITOPS_OK,
                 "crc32 ok");
    test_require(crc == (uint32_t)TEST_CRC32_CHECK, "IEEE CRC32 check vector");
}
