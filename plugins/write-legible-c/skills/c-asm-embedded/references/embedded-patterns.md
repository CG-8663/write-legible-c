# Embedded, Bare-Metal & ISR Reference Patterns

Synthesized from Hohl & Hinds (*ARM Assembly Language 2e*), Smith (*Raspberry
Pi Assembly*), Gay (*RISC-V ESP32-C3*), and Reese (*PIC24*).

## 1. Safe MMIO Accessor Pattern (C11)

Never use C bitfields for hardware registers (ordering, padding, and read-modify-
write width are compiler-dependent). Use explicit fixed-width `volatile`
accessors and named bit masks:

```c
/* mmio.h: typed volatile register accessors with explicit widths. */
#ifndef MMIO_H
#define MMIO_H

#include <stdint.h>

static inline uint32_t mmio_read32(uintptr_t addr)
{
    return *(const volatile uint32_t *)addr;
}

static inline void mmio_write32(uintptr_t addr, uint32_t val)
{
    *(volatile uint32_t *)addr = val;
}

#endif /* MMIO_H */
```

## 2. Bounded Hardware Polling Loop (No Infinite Hangs)

```c
/* Waits for status bit mask to assert within max_iters polls.
 * Fails with UART_ERR_TIMEOUT if hardware does not respond. */
static uart_status_t uart_wait_flag(uintptr_t reg_addr, uint32_t mask,
                                    uint32_t max_iters)
{
    for (uint32_t i = 0; i < max_iters; i++) {
        if ((mmio_read32(reg_addr) & mask) != 0U)
            return UART_OK;
    }
    return UART_ERR_TIMEOUT;
}
```

## 3. Barrier Quick Reference

| Event | ARM / Cortex-M / AArch64 | RISC-V (RV32/RV64) | x86-64 |
| :--- | :--- | :--- | :--- |
| **Before starting DMA (RAM → device)** | `dsb sy` | `fence ow, ow` / `fence rw, rw` | `sfence` |
| **After DMA completes (device → RAM)** | `dmb sy` (+ cache invalidate if non-coherent) | `fence ir, ir` / `fence rw, rw` | `lfence` |
| **After clearing IRQ flag in ISR** | `dsb sy` (prevents spurious re-entry on fast cores) | `fence rw, io` | N/A (MMIO read-back) |
| **After modifying MPU / VTOR / CSR / system regs** | `dsb sy` then `isb` | `fence.i` / CSR serialize | `cpuid` / `iretq` |

## 4. Cortex-M Thumb-2 Reset & ISR Skeleton

```asm
/*
 * startup_cm4.S: minimal Cortex-M4 Thumb-2 reset handler (.data copy, .bss zero).
 * Target/ABI: ARMv7E-M Thumb-2 / AAPCS32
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
 * Outputs     : does not return; branches to main then traps
 * Clobbered   : r0-r3, flags
 * Preserved   : sp (8-byte aligned from _estack)
 * Stack/Align : 0 bytes allocated
 */
    .globl Reset_Handler
    .type Reset_Handler, %function
    .thumb_func
Reset_Handler:
    /* Copy initialized .data from flash (_sidata) to SRAM (_sdata.._edata) */
    ldr     r0, =_sdata                     /* dst cursor */
    ldr     r1, =_edata                     /* dst end */
    ldr     r2, =_sidata                    /* src cursor in flash */
    b       .Lreset_copy_check

.Lreset_copy_loop:
    ldr     r3, [r2], #4
    str     r3, [r0], #4

.Lreset_copy_check:
    cmp     r0, r1
    blo     .Lreset_copy_loop               /* bounded by _edata - _sdata */

    /* Zero .bss (_sbss.._ebss) */
    ldr     r0, =_sbss
    ldr     r1, =_ebss
    movs    r2, #0
    b       .Lreset_zero_check

.Lreset_zero_loop:
    str     r2, [r0], #4

.Lreset_zero_check:
    cmp     r0, r1
    blo     .Lreset_zero_loop               /* bounded by _ebss - _sbss */

    bl      main

.Lreset_halt:                               /* intentionally nonterminating post-main trap */
    wfi
    b       .Lreset_halt

    .size Reset_Handler, .-Reset_Handler
    .ltorg
```
