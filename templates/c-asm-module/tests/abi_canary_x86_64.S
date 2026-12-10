/*
 * abi_canary_x86_64.S: hardware callee-saved register canary harness.
 * Target/ABI: x86-64 / System V AMD64 (Linux ELF & macOS Mach-O)
 * Dialect:    GNU Assembler, Intel syntax (noprefix)
 */

    .intel_syntax noprefix

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .equ CANARY_MAGIC, 0x0CAFEBEEF

    .text
    .p2align 4

/*
 * abi_canary_call4
 * C signature : uint64_t abi_canary_call4(void *fn, void *a0, void *a1,
 *                                         void *a2, size_t a3,
 *                                         int32_t *out_ret);
 * Target/ABI  : x86-64 / System V AMD64
 * Inputs      : rdi=fn, rsi=a0, rdx=a1, rcx=a2, r8=a3, r9=out_ret
 * Outputs     : rax = 0 if all callee-saved rbx/r12-r15 intact, else nonzero
 * Clobbered   : rax, rcx, rdx, rsi, rdi, r8-r11, flags
 * Preserved   : rbx, rbp, r12-r15, rsp
 * Stack/Align : 56B pushed/allocated -> 16B aligned before indirect call
 */
    .globl SYM(abi_canary_call4)
#if defined(__ELF__)
    .type SYM(abi_canary_call4), @function
#endif
SYM(abi_canary_call4):
    .cfi_startproc

    push    rbp                             /* sp aligned 16B (entry 16n+8 -> 16n) */
    .cfi_def_cfa_offset 16
    mov     rbp, rsp
    push    rbx                             /* -8 */
    push    r12                             /* -16 */
    push    r13                             /* -24 */
    push    r14                             /* -32 */
    push    r15                             /* -40 */
    push    r9                              /* -48: save out_ret & re-align 16B */

    /* Load canary pattern into every SysV callee-saved GPR */
    mov     ebx, CANARY_MAGIC
    mov     r12, rbx
    mov     r13, rbx
    mov     r14, rbx
    mov     r15, rbx

    /* Shift arguments into ABI positions and call target */
    mov     r10, rdi                        /* target fn pointer */
    mov     rdi, rsi
    mov     rsi, rdx
    mov     rdx, rcx
    mov     rcx, r8
    call    r10

    /* Store target's return status */
    pop     r9                              /* restore out_ret (-40) */
    test    r9, r9
    jz      .Lcanary_verify
    mov     dword ptr [r9], eax

.Lcanary_verify:
    /* XOR-accumulate callee-saved GPRs against expected canary */
    mov     r10d, CANARY_MAGIC
    xor     eax, eax
    mov     r11, rbx
    xor     r11, r10
    or      rax, r11
    mov     r11, r12
    xor     r11, r10
    or      rax, r11
    mov     r11, r13
    xor     r11, r10
    or      rax, r11
    mov     r11, r14
    xor     r11, r10
    or      rax, r11
    mov     r11, r15
    xor     r11, r10
    or      rax, r11

    /* Unified epilogue: restore caller's callee-saved state */
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(abi_canary_call4), .-SYM(abi_canary_call4)
#endif

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
