/* bitops.c: owns IEEE CRC32 and byte-swap C11 reference implementations. */

#include <assert.h>
#include <stddef.h>
#include <stdint.h>

#include "bitops.h"

enum {
    CRC32_BITS_PER_BYTE = 8,
    CRC32_INIT_MASK     = 0xFFFFFFFFU,
    CRC32_POLY_REV      = 0xEDB88320U,
    BSWAP_SHIFT_8       = 8,
    BSWAP_SHIFT_24      = 24
};

/* Updates running CRC32 state with one byte. Pure. */
static uint32_t bitops_crc32_byte(uint32_t crc, uint8_t byte);

bitops_status_t bitops_crc32_ref(uint32_t *out_crc, const uint8_t *buf,
                                 size_t len)
{
    if (out_crc == NULL)
        return BITOPS_ERR_ARG;
    if (buf == NULL && len > 0)
        return BITOPS_ERR_ARG;

    uint32_t crc = (uint32_t)CRC32_INIT_MASK;
    for (size_t i = 0; i < len; i++) {
        crc = bitops_crc32_byte(crc, buf[i]);
    }
    *out_crc = crc ^ (uint32_t)CRC32_INIT_MASK;
    return BITOPS_OK;
}

uint32_t bitops_bswap32_ref(uint32_t val)
{
    uint32_t b0 = (val & 0x000000FFU) << (unsigned)BSWAP_SHIFT_24;
    uint32_t b1 = (val & 0x0000FF00U) << (unsigned)BSWAP_SHIFT_8;
    uint32_t b2 = (val & 0x00FF0000U) >> (unsigned)BSWAP_SHIFT_8;
    uint32_t b3 = (val & 0xFF000000U) >> (unsigned)BSWAP_SHIFT_24;
    return b0 | b1 | b2 | b3;
}

static uint32_t bitops_crc32_byte(uint32_t crc, uint8_t byte)
{
    uint32_t state = crc ^ (uint32_t)byte;
    for (size_t bit = 0; bit < (size_t)CRC32_BITS_PER_BYTE; bit++) {
        uint32_t mask = (uint32_t)-(int32_t)(state & 1U);
        state = (state >> 1U) ^ ((uint32_t)CRC32_POLY_REV & mask);
    }
    return state;
}
