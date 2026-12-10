/* ascii.h: shared C11/Assembly constants and bounded ASCII uppercase API. */
#ifndef ASCII_H
#define ASCII_H

#define ASCII_OK            0
#define ASCII_ERR_ARG      -1

#define ASCII_LOWER_A      0x61
#define ASCII_LOWER_Z      0x7a
#define ASCII_CASE_DELTA   0x20
#define ASCII_NEON_LANES   16
#define ASCII_AVX2_LANES   32

#ifndef __ASSEMBLER__

#include <stddef.h>
#include <stdint.h>

typedef enum {
    ASCII_STATUS_OK      = ASCII_OK,
    ASCII_STATUS_ERR_ARG = ASCII_ERR_ARG
} ascii_status_t;

/* Uppercases ASCII 'a'..'z' in buf[0..len-1] in place. Pure C11 oracle. */
ascii_status_t ascii_upper_ref(uint8_t *buf, size_t len);

#if defined(__aarch64__)
/* Branchless 16-byte-stride AArch64 NEON ASCII uppercase kernel. */
ascii_status_t ascii_upper_neon(uint8_t *buf, size_t len);
#endif

#if defined(__x86_64__)
/* Branchless 32-byte-stride x86-64 AVX2 ASCII uppercase kernel. */
ascii_status_t ascii_upper_avx2(uint8_t *buf, size_t len);
#endif

#endif /* __ASSEMBLER__ */
#endif /* ASCII_H */
