/* vm.h: deterministic stack bytecode VM with static const opcode dispatch. */
#ifndef VM_H
#define VM_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

enum {
    VM_STACK_CAP = 32
};

typedef enum {
    VM_OK            =  0,
    VM_ERR_ARG       = -1,
    VM_ERR_OPCODE    = -2,
    VM_ERR_OVERFLOW  = -3,
    VM_ERR_UNDERFLOW = -4,
    VM_ERR_DIV_ZERO  = -5,
    VM_ERR_BUDGET    = -6
} vm_status_t;

typedef enum {
    VM_OP_HALT = 0,
    VM_OP_PUSH = 1,
    VM_OP_ADD  = 2,
    VM_OP_SUB  = 3,
    VM_OP_MUL  = 4,
    VM_OP_DIV  = 5,
    VM_OP_COUNT
} vm_opcode_t;

typedef struct {
    vm_opcode_t op;
    int32_t     imm;
} vm_insn_t;

/* Caller-owned VM state. Invariant: sp <= VM_STACK_CAP. */
typedef struct {
    int32_t stack[VM_STACK_CAP];
    size_t  sp;
    size_t  pc;
    bool    halted;
} vm_t;

/* Executes prog[0..prog_len-1] for at most max_steps instructions.
 * Writes top-of-stack to *out_result on VM_OK. */
vm_status_t vm_run(int32_t *out_result, const vm_insn_t *prog,
                   size_t prog_len, size_t max_steps);

#endif /* VM_H */
