/*
 * ct_eq_x86_64.S: branchless constant-time byte-slice equality kernel.
 * Target/ABI: x86-64 / System V AMD64 (Linux ELF & macOS Mach-O)
 * Dialect:    GNU Assembler, Intel syntax (noprefix)
 */

    .intel_syntax noprefix

#include "ct_eq.h"

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .text
    .p2align 4

/*
 * ct_eq_x86_64
 * C signature : ct_status_t ct_eq_x86_64(uint32_t *out_equal,
 *                                        const uint8_t *a,
 *                                        const uint8_t *b, size_t len);
 * Target/ABI  : x86-64 / System V AMD64
 * Inputs      : rdi = out_equal, rsi = a, rdx = b, rcx = len
 * Outputs     : eax = CT_OK or CT_ERR_ARG; *out_equal = 1 (equal) or 0 (diff)
 * Clobbered   : rax, rcx, rsi, rdx, r8, r9, flags
 * Preserved   : rbx, rbp, r12-r15 (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, no calls
 */
    .globl SYM(ct_eq_x86_64)
#if defined(__ELF__)
    .type SYM(ct_eq_x86_64), @function
#endif
SYM(ct_eq_x86_64):
    .cfi_startproc

    test    rdi, rdi
    jz      .Lct_err_arg
    test    rsi, rsi
    jz      .Lct_err_arg
    test    rdx, rdx
    jz      .Lct_err_arg

    xor     r8d, r8d                        /* diff accumulator */
    test    rcx, rcx
    jz      .Lct_finish

    .p2align 4
.Lct_loop:
    movzx   eax, byte ptr [rsi]
    movzx   r9d, byte ptr [rdx]
    xor     eax, r9d                        /* a[i] ^ b[i] */
    or      r8d, eax                        /* accumulate without branching */
    add     rsi, 1
    add     rdx, 1
    sub     rcx, 1
    jnz     .Lct_loop                       /* loop depends ONLY on public len */

.Lct_finish:
    xor     eax, eax
    test    r8d, r8d
    sete    al                              /* 1 if diff == 0 else 0 (branchless) */
    mov     dword ptr [rdi], eax
    xor     eax, eax                        /* return CT_OK (0) */
    ret

.Lct_err_arg:
    mov     eax, CT_ERR_ARG
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(ct_eq_x86_64), .-SYM(ct_eq_x86_64)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
