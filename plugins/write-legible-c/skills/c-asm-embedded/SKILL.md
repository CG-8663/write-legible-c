---
name: c-asm-embedded
description: >-
  Bare-metal, microcontroller, and firmware systems engineering in C11 and
  Assembly (ARM Cortex-M / ARM32 Thumb-2, RISC-V ESP32-C3/RV32, PIC24/dsPIC).
  Use when writing startup code, interrupt service routines (ISRs), memory-mapped
  I/O (MMIO) drivers, DMA/cache barrier sequences, linker-script symbols, or
  static-stack-budgeted embedded modules.
  Triggers: /c-asm-embedded, embedded C, bare metal, ISR, interrupt handler,
  Cortex-M, Thumb-2, ESP32-C3, RISC-V embedded, PIC24, MMIO, volatile barrier,
  linker script, startup.S.
metadata:
  short-description: "Build deterministic bare-metal C11/ASM, ISRs, MMIO & startup code"
---

# Embedded & Bare-Metal C11 / Assembly

Enforce deterministic timing, hardware-safe register/barrier usage, static
memory budgets, and clean C↔Assembly startup/ISR boundaries on constrained
microcontrollers and bare-metal targets.

## Prerequisites

Load `write-legible-c`, `write-legible-asm`, and
[references/embedded-patterns.md](references/embedded-patterns.md).

## Core embedded rules

1. **Deterministic resources & static stack budgets**:
   - No heap allocation after startup (`malloc`/`free` banned in runtime
     loops and ISRs); use caller-owned or statically allocated fixed pools.
   - No recursion; bound every polling loop with a hardware tick/cycle timeout
     returning `MODULE_ERR_TIMEOUT` (never infinite `while (!(REG & BIT));`
     without an explicit fault/watchdog justification).
   - Document worst-case frame size (`Stack: N bytes`) in every assembly
     contract block and compile C with `-fstack-usage` when supported.
2. **Interrupt Service Routines (ISRs)**:
   - Save/restore EVERY modified register not auto-stacked by hardware.
   - Acknowledge/clear the peripheral interrupt pending bit before exit.
   - Keep ISRs ultra-short: read/clear hardware, push into a lock-free SPSC
     ring buffer or set an atomic/`volatile sig_atomic_t` flag, defer work
     to the main loop.
   - Use the exact architectural exception return (`bx lr` with `EXC_RETURN`
     on Cortex-M, `eret` on AArch64, `mret` on RISC-V M-mode, `retfie` on
     PIC24).
3. **MMIO & memory barriers**:
   - Access every memory-mapped peripheral register through explicit
     fixed-width `volatile uint32_t *` (or `uint16_t *` on PIC24) helper
     accessors (`reg_read32` / `reg_write32`), never raw casts or C bitfields
     whose layout/access width is implementation-defined.
   - Emit explicit architectural barriers (`dsb sy` / `dmb sy` / `isb` on
     ARM; `fence rw, rw` on RISC-V) before triggering DMA, after clearing
     interrupts (to avoid tail-chaining double entry), and after updating
     system control registers.
4. **Architecture-specific invariants**:
   - **ARM32 / Cortex-M Thumb-2**: `.syntax unified`, `.thumb`, `.thumb_func`,
     `.type sym, %function`; return via `bx lr` / `pop {..., pc}`; keep
     `.ltorg` literal pools within PC-relative range; maintain 8-byte SP
     alignment at public C boundaries.
   - **RISC-V RV32/ESP32-C3**: Never modify `gp`/`tp`; keep `sp` 16-byte
     aligned (4B on RV32E); guard division by zero explicitly (no hardware
     trap); align atomic/MMIO accesses naturally.
   - **PIC24**: `W0–W7` caller-saved, `W8–W14` callee-saved, `W15` stack
     grows UPWARD; use `disi` / IPL priority masking rather than global lock
     abuse.
5. **Startup & linker-script safety**:
   - Share linker symbols (`_sidata`, `_sdata`, `_edata`, `_sbss`, `_ebss`,
     `_estack`) via clear extern declarations, zero `.bss` and copy `.data`
     using bounded end-pointer loops (`cmp r0, r1; blo`), and verify vector
     table alignment before branching to `main`.
