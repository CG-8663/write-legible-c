/*
 * ascii_aarch64.S: branchless 16-byte-stride AArch64 NEON ASCII uppercase.
 * Target/ABI: AArch64 / AAPCS64 (Linux ELF & Apple Silicon Darwin)
 * Dialect:    GNU Assembler (.S preprocessed)
 */

#include "ascii.h"

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .equ ASCII_SPAN, (ASCII_LOWER_Z - ASCII_LOWER_A)

    .text
    .p2align 4

/*
 * ascii_upper_neon
 * C signature : ascii_status_t ascii_upper_neon(uint8_t *buf, size_t len);
 * Target/ABI  : AArch64 / AAPCS64 (Linux & Apple Darwin; x18 untouched)
 * Inputs      : x0 = buf (non-NULL), x1 = len (bytes)
 * Outputs     : w0 = ASCII_OK or ASCII_ERR_ARG; buf[0..len-1] uppercased
 * Clobbered   : x0-x3, v0-v4, flags
 * Preserved   : x19-x30, sp, d8-d15, x18 (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, SP untouched (16B aligned)
 */
    .globl SYM(ascii_upper_neon)
#if defined(__ELF__)
    .type SYM(ascii_upper_neon), %function
#endif
SYM(ascii_upper_neon):
    .cfi_startproc

    cbz     x0, .Lupper_err_arg             /* buf == NULL? */
    cbz     x1, .Lupper_ok                  /* len == 0? */

    cmp     x1, #ASCII_NEON_LANES
    b.lo    .Lupper_tail

    movi    v2.16b, #ASCII_LOWER_A          /* broadcast 'a' */
    movi    v3.16b, #ASCII_SPAN             /* broadcast 25 */
    movi    v4.16b, #ASCII_CASE_DELTA       /* broadcast 0x20 */

    .p2align 4
.Lupper_vec_loop:
    ldr     q0, [x0]                        /* load 16 bytes (unaligned-safe) */
    sub     v1.16b, v0.16b, v2.16b          /* delta = ch - 'a' (mod 256) */
    cmhs    v1.16b, v3.16b, v1.16b          /* mask = 0xFF iff delta <= 25 */
    and     v1.16b, v1.16b, v4.16b          /* mask &= 0x20 */
    sub     v0.16b, v0.16b, v1.16b          /* clear lowercase bit branchlessly */
    str     q0, [x0], #ASCII_NEON_LANES     /* store 16 bytes & advance ptr */
    sub     x1, x1, #ASCII_NEON_LANES
    cmp     x1, #ASCII_NEON_LANES
    b.hs    .Lupper_vec_loop                /* bounded by initial len / 16 */

    cbz     x1, .Lupper_ok

.Lupper_tail:
    ldrb    w2, [x0]
    sub     w3, w2, #ASCII_LOWER_A
    and     w3, w3, #0xff
    cmp     w3, #ASCII_SPAN
    sub     w3, w2, #ASCII_CASE_DELTA
    csel    w2, w3, w2, ls                  /* branchless scalar select */
    strb    w2, [x0], #1
    subs    x1, x1, #1
    b.ne    .Lupper_tail                    /* bounded by len % 16 < 16 */

.Lupper_ok:
    mov     w0, #ASCII_OK
    ret

.Lupper_err_arg:
    mov     w0, #ASCII_ERR_ARG
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(ascii_upper_neon), .-SYM(ascii_upper_neon)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
