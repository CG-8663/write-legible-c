/*
 * sum_mips32.S: bounded 32-bit integer array sum under MIPS32 O32 ABI.
 * Target/ABI: MIPS32 / O32 (Linux & QtSpim; $at, $k0, $k1, $gp untouched)
 * Dialect:    GNU Assembler (.S preprocessed)
 */

    .equ SUM_OK,      0
    .equ SUM_ERR_ARG, -1
    .equ WORD_BYTES,  4

    .text
    .p2align 2

/*
 * mips_sum_u32
 * C signature : int32_t mips_sum_u32(uint32_t *out_sum, const uint32_t *arr,
 *                                    size_t count);
 * Target/ABI  : MIPS32 / O32
 * Inputs      : $a0 = out_sum (non-NULL), $a1 = arr (non-NULL), $a2 = count
 * Outputs     : $v0 = SUM_OK or SUM_ERR_ARG; *out_sum written on SUM_OK
 * Clobbered   : $v0, $t0, $t1, $a1, $a2
 * Preserved   : $s0-$s7, $fp, $sp, $ra, $gp (leaf; zero stack spills)
 * Stack/Align : leaf, 0 bytes allocated, $sp 8B aligned
 */
    .globl mips_sum_u32
    .ent mips_sum_u32
mips_sum_u32:
    .cfi_startproc

    beq     $a0, $zero, .Lsum_err_arg       /* out_sum == NULL? */
    beq     $a1, $zero, .Lsum_err_arg       /* arr == NULL? */

    move    $t0, $zero                      /* acc = 0 */
    beq     $a2, $zero, .Lsum_store

.Lsum_loop:
    lw      $t1, 0($a1)                     /* load arr[i] */
    addu    $t0, $t0, $t1                   /* wraparound u32 accumulate */
    addiu   $a1, $a1, WORD_BYTES            /* advance arr cursor */
    addiu   $a2, $a2, -1                    /* remaining-- */
    bne     $a2, $zero, .Lsum_loop          /* statically bounded by count */

.Lsum_store:
    sw      $t0, 0($a0)                     /* *out_sum = acc */
    li      $v0, SUM_OK
    jr      $ra

.Lsum_err_arg:
    li      $v0, SUM_ERR_ARG
    jr      $ra

    .cfi_endproc
    .end mips_sum_u32
