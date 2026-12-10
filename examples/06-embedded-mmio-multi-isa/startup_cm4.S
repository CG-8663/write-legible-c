/*
 * startup_cm4.S: Cortex-M4 Thumb-2 reset handler (.data copy and .bss zero).
 * Target/ABI: ARMv7E-M Thumb-2 / AAPCS32 (bare-metal embedded)
 * Dialect:    GNU Assembler (.syntax unified)
 */

    .syntax unified
    .cpu cortex-m4
    .thumb

    .text
    .p2align 2

/*
 * Reset_Handler
 * C signature : void Reset_Handler(void);
 * Target/ABI  : ARMv7E-M Thumb-2 / AAPCS32
 * Inputs      : none (SP loaded from vector table[0] by hardware)
 * Outputs     : does not return; initializes RAM sections then calls main
 * Clobbered   : r0-r3, flags
 * Preserved   : sp (8-byte aligned from _estack)
 * Stack/Align : 0 bytes allocated
 */
    .globl Reset_Handler
    .type Reset_Handler, %function
    .thumb_func
Reset_Handler:
    .cfi_startproc

    ldr     r0, =_sdata                     /* SRAM .data destination start */
    ldr     r1, =_edata                     /* SRAM .data destination end */
    ldr     r2, =_sidata                    /* Flash .data image source */
    b       .Lreset_copy_check

.Lreset_copy_loop:
    ldr     r3, [r2], #4
    str     r3, [r0], #4

.Lreset_copy_check:
    cmp     r0, r1
    blo     .Lreset_copy_loop               /* bounded by _edata - _sdata */

    ldr     r0, =_sbss
    ldr     r1, =_ebss
    movs    r2, #0
    b       .Lreset_zero_check

.Lreset_zero_loop:
    str     r2, [r0], #4

.Lreset_zero_check:
    cmp     r0, r1
    blo     .Lreset_zero_loop               /* bounded by _ebss - _sbss */

    dsb     sy                              /* ensure RAM init completes */
    bl      main

.Lreset_halt:                               /* intentionally nonterminating post-main trap */
    wfi
    b       .Lreset_halt

    .cfi_endproc
    .size Reset_Handler, .-Reset_Handler
    .ltorg

#if defined(__ELF__)
    .section .note.GNU-stack,"",@progbits
#endif
