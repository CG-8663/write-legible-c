/*
 * ct_eq_aarch64.S: branchless constant-time byte-slice equality kernel.
 * Target/ABI: AArch64 / AAPCS64 (Linux ELF & Apple Silicon Darwin)
 * Dialect:    GNU Assembler (.S preprocessed)
 */

#include "ct_eq.h"

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .text
    .p2align 4

/*
 * ct_eq_aarch64
 * C signature : ct_status_t ct_eq_aarch64(uint32_t *out_equal,
 *                                         const uint8_t *a,
 *                                         const uint8_t *b, size_t len);
 * Target/ABI  : AArch64 / AAPCS64 (Linux & Apple Darwin; x18 untouched)
 * Inputs      : x0 = out_equal, x1 = a, x2 = b, x3 = len
 * Outputs     : w0 = CT_OK or CT_ERR_ARG; *out_equal = 1 (equal) or 0 (diff)
 * Clobbered   : x0-x6, flags
 * Preserved   : x19-x30, sp, d8-d15, x18 (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, SP untouched (16B aligned)
 */
    .globl SYM(ct_eq_aarch64)
#if defined(__ELF__)
    .type SYM(ct_eq_aarch64), %function
#endif
SYM(ct_eq_aarch64):
    .cfi_startproc

    cbz     x0, .Lct_err_arg
    cbz     x1, .Lct_err_arg
    cbz     x2, .Lct_err_arg

    mov     w4, #0                          /* diff accumulator */
    cbz     x3, .Lct_finish

    .p2align 4
.Lct_loop:
    ldrb    w5, [x1], #1                    /* load a[i] */
    ldrb    w6, [x2], #1                    /* load b[i] */
    eor     w5, w5, w6                      /* a[i] ^ b[i] */
    orr     w4, w4, w5                      /* accumulate without branching */
    subs    x3, x3, #1
    b.ne    .Lct_loop                       /* loop depends ONLY on public len */

.Lct_finish:
    cmp     w4, #0
    cset    w4, eq                          /* 1 if diff == 0 else 0 (branchless) */
    str     w4, [x0]
    mov     w0, #CT_OK
    ret

.Lct_err_arg:
    mov     w0, #CT_ERR_ARG
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(ct_eq_aarch64), .-SYM(ct_eq_aarch64)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
