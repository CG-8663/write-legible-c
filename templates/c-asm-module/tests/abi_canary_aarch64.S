/*
 * abi_canary_aarch64.S: hardware callee-saved register canary harness.
 * Target/ABI: AArch64 / AAPCS64 (Linux ELF & Apple Silicon Darwin)
 * Dialect:    GNU Assembler (.S preprocessed)
 */

#if defined(__APPLE__)
#define SYM(name) _##name
#else
#define SYM(name) name
#endif

    .equ CANARY_FRAME_BYTES, 176
    .equ CANARY_SEED_HI,     0xCAFE
    .equ CANARY_SEED_LO,     0xBEEF

    .text
    .p2align 4

/*
 * abi_canary_call4
 * C signature : uint64_t abi_canary_call4(void *fn, void *a0, void *a1,
 *                                         void *a2, size_t a3,
 *                                         int32_t *out_ret);
 * Target/ABI  : AArch64 / AAPCS64 (platform reg x18 untouched)
 * Inputs      : x0=fn, x1=a0, x2=a1, x3=a2, x4=a3, x5=out_ret
 * Outputs     : x0 = 0 if all callee-saved x19-x28 & d8-d15 intact, else
 *               nonzero diff; *out_ret receives target's w0 return value
 * Clobbered   : x0-x17, v0-v7, v16-v31, flags
 * Preserved   : x19-x30, sp, d8-d15, x18
 * Stack/Align : 176 bytes allocated (16B aligned throughout)
 */
    .globl SYM(abi_canary_call4)
#if defined(__ELF__)
    .type SYM(abi_canary_call4), %function
#endif
SYM(abi_canary_call4):
    .cfi_startproc

    sub     sp, sp, #CANARY_FRAME_BYTES     /* sp -= 176 (16B aligned) */
    .cfi_def_cfa_offset CANARY_FRAME_BYTES
    stp     x29, x30, [sp, #0]
    mov     x29, sp
    stp     x19, x20, [sp, #16]
    stp     x21, x22, [sp, #32]
    stp     x23, x24, [sp, #48]
    stp     x25, x26, [sp, #64]
    stp     x27, x28, [sp, #80]
    stp     d8,  d9,  [sp, #96]
    stp     d10, d11, [sp, #112]
    stp     d12, d13, [sp, #128]
    stp     d14, d15, [sp, #144]
    str     x5,       [sp, #160]            /* save out_ret across call */

    bl      abi_canary_seed_regs

    /* Shift arguments into ABI positions and invoke target kernel */
    mov     x9, x0                          /* target fn pointer */
    mov     x0, x1
    mov     x1, x2
    mov     x2, x3
    mov     x3, x4
    blr     x9

    /* Store target's return status */
    ldr     x5, [sp, #160]
    cbz     x5, .Lcanary_check
    str     w0, [x5]

.Lcanary_check:
    bl      abi_canary_verify_regs          /* returns 0 in x0 if all intact */

    /* Unified epilogue: restore caller's callee-saved state */
    ldp     d14, d15, [sp, #144]
    ldp     d12, d13, [sp, #128]
    ldp     d10, d11, [sp, #112]
    ldp     d8,  d9,  [sp, #96]
    ldp     x27, x28, [sp, #80]
    ldp     x25, x26, [sp, #64]
    ldp     x23, x24, [sp, #48]
    ldp     x21, x22, [sp, #32]
    ldp     x19, x20, [sp, #16]
    ldp     x29, x30, [sp, #0]
    add     sp, sp, #CANARY_FRAME_BYTES     /* sp restored */
    ret

    .cfi_endproc
#if defined(__ELF__)
    .size SYM(abi_canary_call4), .-SYM(abi_canary_call4)
#endif

/*
 * abi_canary_seed_regs
 * C signature : internal asm helper (non-C ABI)
 * Target/ABI  : AArch64 / internal leaf helper
 * Inputs      : none (preserves x0-x5 caller args)
 * Outputs     : x19-x28 and d8-d15 seeded with CANARY_SEED
 * Clobbered   : x19-x28, d8-d15
 * Preserved   : x0-x5, x29, x30, sp, x18
 * Stack/Align : leaf, 0 bytes allocated
 */
abi_canary_seed_regs:
    movz    x19, #CANARY_SEED_LO
    movk    x19, #CANARY_SEED_HI, lsl #16
    mov     x20, x19
    mov     x21, x19
    mov     x22, x19
    mov     x23, x19
    mov     x24, x19
    mov     x25, x19
    mov     x26, x19
    mov     x27, x19
    mov     x28, x19
    fmov    d8,  x19
    fmov    d9,  x19
    fmov    d10, x19
    fmov    d11, x19
    fmov    d12, x19
    fmov    d13, x19
    fmov    d14, x19
    fmov    d15, x19
    ret

/*
 * abi_canary_verify_regs
 * C signature : internal asm helper (non-C ABI)
 * Target/ABI  : AArch64 / internal leaf helper
 * Inputs      : x19-x28, d8-d15
 * Outputs     : x0 = 0 if every register matches CANARY_SEED, else nonzero
 * Clobbered   : x0, x9-x11
 * Preserved   : x19-x30, sp, d8-d15, x18
 * Stack/Align : leaf, 0 bytes allocated
 */
abi_canary_verify_regs:
    movz    x9,  #CANARY_SEED_LO
    movk    x9,  #CANARY_SEED_HI, lsl #16
    mov     x0,  #0
    eor     x11, x19, x9
    orr     x0,  x0,  x11
    eor     x11, x20, x9
    orr     x0,  x0,  x11
    eor     x11, x21, x9
    orr     x0,  x0,  x11
    eor     x11, x22, x9
    orr     x0,  x0,  x11
    eor     x11, x23, x9
    orr     x0,  x0,  x11
    eor     x11, x24, x9
    orr     x0,  x0,  x11
    eor     x11, x25, x9
    orr     x0,  x0,  x11
    eor     x11, x26, x9
    orr     x0,  x0,  x11
    eor     x11, x27, x9
    orr     x0,  x0,  x11
    eor     x11, x28, x9
    orr     x0,  x0,  x11
    fmov    x11, d8
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    fmov    x11, d9
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    fmov    x11, d10
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    fmov    x11, d11
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    fmov    x11, d12
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    fmov    x11, d13
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    fmov    x11, d14
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    fmov    x11, d15
    eor     x11, x11, x9
    orr     x0,  x0,  x11
    ret

#if defined(__linux__) && defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
