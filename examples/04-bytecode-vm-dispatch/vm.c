/* vm.c: owns deterministic bytecode execution via static const dispatch. */

#include <assert.h>
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "vm.h"

/* Propagates any non-OK status. Permitted only in non-acquiring functions. */
#define VM_TRY(expr)                        \
    do {                                    \
        vm_status_t vm_try_s_ = (expr);     \
        if (vm_try_s_ != VM_OK)             \
            return vm_try_s_;               \
    } while (0)

typedef vm_status_t (*vm_op_fn_t)(vm_t *vm, int32_t imm);

/* Rejects NULL args or zero length/budget. Fails with VM_ERR_ARG. */
static vm_status_t vm_validate_run(const int32_t *out_result,
                                   const vm_insn_t *prog, size_t prog_len,
                                   size_t max_steps);

/* Executes one instruction via static const dispatch table. */
static vm_status_t vm_step(vm_t *vm, vm_insn_t insn);

/* Pushes value onto VM stack. Fails with VM_ERR_OVERFLOW. */
static vm_status_t vm_push_val(vm_t *vm, int32_t val);

/* Pops value from VM stack. Fails with VM_ERR_UNDERFLOW. */
static vm_status_t vm_pop_val(vm_t *vm, int32_t *out_val);

/* Pops two operands (lhs, rhs) in stack order. Fails with VM_ERR_UNDERFLOW. */
static vm_status_t vm_pop_pair(vm_t *vm, int32_t *out_lhs, int32_t *out_rhs);

/* Opcode handlers registered in VM_DISPATCH. */
static vm_status_t vm_op_halt(vm_t *vm, int32_t imm);
static vm_status_t vm_op_push(vm_t *vm, int32_t imm);
static vm_status_t vm_op_add(vm_t *vm, int32_t imm);
static vm_status_t vm_op_sub(vm_t *vm, int32_t imm);
static vm_status_t vm_op_mul(vm_t *vm, int32_t imm);
static vm_status_t vm_op_div(vm_t *vm, int32_t imm);

static const vm_op_fn_t VM_DISPATCH[VM_OP_COUNT] = {
    [VM_OP_HALT] = vm_op_halt,
    [VM_OP_PUSH] = vm_op_push,
    [VM_OP_ADD]  = vm_op_add,
    [VM_OP_SUB]  = vm_op_sub,
    [VM_OP_MUL]  = vm_op_mul,
    [VM_OP_DIV]  = vm_op_div
};

vm_status_t vm_run(int32_t *out_result, const vm_insn_t *prog,
                   size_t prog_len, size_t max_steps)
{
    VM_TRY(vm_validate_run(out_result, prog, prog_len, max_steps));

    vm_t vm = {0};
    for (size_t step = 0; step < max_steps; step++) {
        if (vm.pc >= prog_len)
            return VM_ERR_BUDGET;
        VM_TRY(vm_step(&vm, prog[vm.pc]));
        vm.pc++;
        if (vm.halted)
            return vm_pop_val(&vm, out_result);
    }
    return VM_ERR_BUDGET;
}

static vm_status_t vm_validate_run(const int32_t *out_result,
                                   const vm_insn_t *prog, size_t prog_len,
                                   size_t max_steps)
{
    if (out_result == NULL || prog == NULL)
        return VM_ERR_ARG;
    if (prog_len == 0 || max_steps == 0)
        return VM_ERR_ARG;
    return VM_OK;
}

static vm_status_t vm_step(vm_t *vm, vm_insn_t insn)
{
    assert(vm != NULL);
    if ((size_t)insn.op >= (size_t)VM_OP_COUNT)
        return VM_ERR_OPCODE;
    return VM_DISPATCH[insn.op](vm, insn.imm);
}

static vm_status_t vm_push_val(vm_t *vm, int32_t val)
{
    assert(vm != NULL);
    if (vm->sp >= (size_t)VM_STACK_CAP)
        return VM_ERR_OVERFLOW;
    vm->stack[vm->sp] = val;
    vm->sp++;
    return VM_OK;
}

static vm_status_t vm_pop_val(vm_t *vm, int32_t *out_val)
{
    assert(vm != NULL);
    assert(out_val != NULL);
    if (vm->sp == 0)
        return VM_ERR_UNDERFLOW;
    vm->sp--;
    *out_val = vm->stack[vm->sp];
    return VM_OK;
}

static vm_status_t vm_pop_pair(vm_t *vm, int32_t *out_lhs, int32_t *out_rhs)
{
    VM_TRY(vm_pop_val(vm, out_rhs));
    VM_TRY(vm_pop_val(vm, out_lhs));
    return VM_OK;
}

static vm_status_t vm_op_halt(vm_t *vm, int32_t imm)
{
    assert(vm != NULL);
    (void)imm;
    vm->halted = true;
    return VM_OK;
}

static vm_status_t vm_op_push(vm_t *vm, int32_t imm)
{
    return vm_push_val(vm, imm);
}

static vm_status_t vm_op_add(vm_t *vm, int32_t imm)
{
    (void)imm;
    int32_t lhs = 0;
    int32_t rhs = 0;
    VM_TRY(vm_pop_pair(vm, &lhs, &rhs));
    int64_t sum = (int64_t)lhs + (int64_t)rhs;
    if (sum < INT32_MIN || sum > INT32_MAX)
        return VM_ERR_OVERFLOW;
    return vm_push_val(vm, (int32_t)sum);
}

static vm_status_t vm_op_sub(vm_t *vm, int32_t imm)
{
    (void)imm;
    int32_t lhs = 0;
    int32_t rhs = 0;
    VM_TRY(vm_pop_pair(vm, &lhs, &rhs));
    int64_t diff = (int64_t)lhs - (int64_t)rhs;
    if (diff < INT32_MIN || diff > INT32_MAX)
        return VM_ERR_OVERFLOW;
    return vm_push_val(vm, (int32_t)diff);
}

static vm_status_t vm_op_mul(vm_t *vm, int32_t imm)
{
    (void)imm;
    int32_t lhs = 0;
    int32_t rhs = 0;
    VM_TRY(vm_pop_pair(vm, &lhs, &rhs));
    int64_t prod = (int64_t)lhs * (int64_t)rhs;
    if (prod < INT32_MIN || prod > INT32_MAX)
        return VM_ERR_OVERFLOW;
    return vm_push_val(vm, (int32_t)prod);
}

static vm_status_t vm_op_div(vm_t *vm, int32_t imm)
{
    (void)imm;
    int32_t lhs = 0;
    int32_t rhs = 0;
    VM_TRY(vm_pop_pair(vm, &lhs, &rhs));
    if (rhs == 0)
        return VM_ERR_DIV_ZERO;
    if (lhs == INT32_MIN && rhs == -1)
        return VM_ERR_OVERFLOW;
    return vm_push_val(vm, lhs / rhs);
}
