/* bitops.h: safe 1-instruction symbolic inline __asm__ primitives + C11 oracle. */
#ifndef BITOPS_H
#define BITOPS_H

#include <stddef.h>
#include <stdint.h>

typedef enum {
    BITOPS_OK      =  0,
    BITOPS_ERR_ARG = -1
} bitops_status_t;

/* Reverses byte order of a 32-bit word using a single architectural instruction
 * (bswap on x86-64, rev on AArch64) with a portable C11 fallback. Pure. */
static inline uint32_t bitops_bswap32_hw(uint32_t val)
{
#if defined(__aarch64__) && (defined(__GNUC__) || defined(__clang__))
    uint32_t out = 0;
    __asm__("rev %w[dst], %w[src]" : [dst] "=r"(out) : [src] "r"(val));
    return out;
#elif defined(__x86_64__) && (defined(__GNUC__) || defined(__clang__))
    uint32_t out = val;
    __asm__("bswap %[reg]" : [reg] "+r"(out));
    return out;
#else
    return ((val & 0x000000FFU) << 24) | ((val & 0x0000FF00U) << 8) |
           ((val & 0x00FF0000U) >> 8)  | ((val & 0xFF000000U) >> 24);
#endif
}

/* Portable C11 IEEE CRC32 reference oracle over buf[0..len-1]. */
bitops_status_t bitops_crc32_ref(uint32_t *out_crc, const uint8_t *buf,
                                 size_t len);

/* Portable C11 byte-swap oracle for differential parity checks. Pure. */
uint32_t bitops_bswap32_ref(uint32_t val);

#endif /* BITOPS_H */
