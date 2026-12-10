/*
 * safe_div_rv32.S: RISC-V RV32IM safe signed division with explicit guards.
 * Target/ABI: RISC-V RV32IM / ILP32 (ESP32-C3 & QEMU bare-metal/Linux)
 * Dialect:    GNU Assembler (.S preprocessed)
 */

    .equ DIV_OK,           0
    .equ DIV_ERR_ARG,     -1
    .equ DIV_ERR_ZERO,    -2
    .equ DIV_ERR_OVERFLOW,-3
    .equ DIV_INT32_MIN,    0x80000000

    .text
    .p2align 2

/*
 * rv32_safe_div_i32
 * C signature : int32_t rv32_safe_div_i32(int32_t *out_q, int32_t lhs,
 *                                         int32_t rhs);
 * Target/ABI  : RISC-V RV32IM / ILP32 (gp and tp untouched)
 * Inputs      : a0 = out_q (non-NULL), a1 = lhs, a2 = rhs
 * Outputs     : a0 = DIV_OK / DIV_ERR_*; *out_q written on DIV_OK
 * Clobbered   : a0, t0, t1
 * Preserved   : s0-s11, sp, ra, gp, tp (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, SP 16B aligned
 */
    .globl rv32_safe_div_i32
    .type rv32_safe_div_i32, @function
rv32_safe_div_i32:
    .cfi_startproc

    beqz    a0, .Ldiv_err_arg               /* out_q == NULL? */
    beqz    a2, .Ldiv_err_zero              /* RISC-V div does not trap on 0 */

    /* Guard signed INT32_MIN / -1 overflow */
    li      t0, -1
    bne     a2, t0, .Ldiv_exec
    li      t1, DIV_INT32_MIN
    beq     a1, t1, .Ldiv_err_overflow

.Ldiv_exec:
    div     t0, a1, a2                      /* safe signed 32-bit quotient */
    sw      t0, 0(a0)                       /* *out_q = quotient */
    li      a0, DIV_OK
    ret

.Ldiv_err_arg:
    li      a0, DIV_ERR_ARG
    ret

.Ldiv_err_zero:
    li      a0, DIV_ERR_ZERO
    ret

.Ldiv_err_overflow:
    li      a0, DIV_ERR_OVERFLOW
    ret

    .cfi_endproc
    .size rv32_safe_div_i32, .-rv32_safe_div_i32

    .section .note.GNU-stack,"",@progbits
