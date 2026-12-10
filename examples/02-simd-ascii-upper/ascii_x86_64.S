/*
 * ascii_x86_64.S: branchless 32-byte-stride x86-64 AVX2 ASCII uppercase.
 * Target/ABI: x86-64 / System V AMD64 (Linux ELF & macOS Mach-O)
 * Dialect:    GNU Assembler, Intel syntax (noprefix)
 */

    .intel_syntax noprefix

#include "ascii.h"

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .equ ASCII_SPAN,       (ASCII_LOWER_Z - ASCII_LOWER_A)
    .equ ASCII_BIAS_LOWER, (0x80 - ASCII_LOWER_A)
    .equ ASCII_SIGNED_LIM, (0x80 + ASCII_SPAN + 1)

    .text
    .p2align 4

/*
 * ascii_upper_avx2
 * C signature : ascii_status_t ascii_upper_avx2(uint8_t *buf, size_t len);
 * Target/ABI  : x86-64 / System V AMD64 (requires AVX2)
 * Inputs      : rdi = buf (non-NULL), rsi = len (bytes)
 * Outputs     : eax = ASCII_OK or ASCII_ERR_ARG; buf[0..len-1] uppercased
 * Clobbered   : rax, rcx, rdx, rdi, rsi, ymm0-ymm4, flags
 * Preserved   : rbx, rbp, r12-r15 (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, no calls
 */
    .globl SYM(ascii_upper_avx2)
#if defined(__ELF__)
    .type SYM(ascii_upper_avx2), @function
#endif
SYM(ascii_upper_avx2):
    .cfi_startproc

    test    rdi, rdi                        /* buf == NULL? */
    jz      .Lupper_err_arg
    test    rsi, rsi                        /* len == 0? */
    jz      .Lupper_ok

    cmp     rsi, ASCII_AVX2_LANES
    jb      .Lupper_tail

    /* Map unsigned 'a'..'z' into signed [-128..-103] for signed vpcmpgtb */
    mov     eax, ASCII_BIAS_LOWER
    vmovd   xmm2, eax
    vpbroadcastb ymm2, xmm2                 /* bias = 0x80 - 'a' */

    mov     eax, ASCII_SIGNED_LIM
    vmovd   xmm3, eax
    vpbroadcastb ymm3, xmm3                 /* limit = -128 + 26 = -102 */

    mov     eax, ASCII_CASE_DELTA
    vmovd   xmm4, eax
    vpbroadcastb ymm4, xmm4                 /* delta = 0x20 */

    .p2align 4
.Lupper_vec_loop:
    vmovdqu ymm0, [rdi]                     /* load 32 bytes (unaligned-safe) */
    vpaddb  ymm1, ymm0, ymm2                /* shift 'a'..'z' -> -128..-103 */
    vpcmpgtb ymm1, ymm3, ymm1               /* 0xFF iff shifted < -102 */
    vpand   ymm1, ymm1, ymm4                /* mask &= 0x20 */
    vpsubb  ymm0, ymm0, ymm1                /* clear lowercase bit branchlessly */
    vmovdqu [rdi], ymm0                     /* store 32 bytes */
    add     rdi, ASCII_AVX2_LANES
    sub     rsi, ASCII_AVX2_LANES
    cmp     rsi, ASCII_AVX2_LANES
    jae     .Lupper_vec_loop                /* bounded by initial len / 32 */

    vzeroupper                              /* prevent AVX->SSE transition stall */
    test    rsi, rsi
    jz      .Lupper_ok

.Lupper_tail:
    movzx   eax, byte ptr [rdi]
    lea     ecx, [eax - ASCII_LOWER_A]
    lea     edx, [eax - ASCII_CASE_DELTA]
    cmp     ecx, ASCII_SPAN
    cmovbe  eax, edx                        /* branchless scalar select */
    mov     byte ptr [rdi], al
    add     rdi, 1
    sub     rsi, 1
    jnz     .Lupper_tail                    /* bounded by len % 32 < 32 */

.Lupper_ok:
    xor     eax, eax                        /* return ASCII_OK (0) */
    ret

.Lupper_err_arg:
    mov     eax, ASCII_ERR_ARG
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(ascii_upper_avx2), .-SYM(ascii_upper_avx2)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
