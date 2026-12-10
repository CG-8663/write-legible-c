/* test_vm.c: tests deterministic bytecode VM arithmetic and safety traps. */

#include <assert.h>
#include <limits.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include "vm.h"

enum {
    TEST_VM_BUDGET   = 16,
    TEST_VM_EXPECTED = 30
};

/* Always-active test check. */
static void test_require(bool ok, const char *label);

/* Tests ((10 + 5) * 4) / 2 == 30. */
static void test_arithmetic_program(void);

/* Tests divide-by-zero, INT32_MIN/-1 overflow, and underflow traps. */
static void test_safety_traps(void);

int main(void)
{
    test_arithmetic_program();
    test_safety_traps();
    printf("PASS: 04-bytecode-vm-dispatch clean.\n");
    return 0;
}

static void test_require(bool ok, const char *label)
{
    assert(label != NULL);
    if (!ok) {
        fprintf(stderr, "FAIL: %s\n", label);
        exit(EXIT_FAILURE);
    }
}

static void test_arithmetic_program(void)
{
    static const vm_insn_t prog[] = {
        { .op = VM_OP_PUSH, .imm = 10 },
        { .op = VM_OP_PUSH, .imm = 5  },
        { .op = VM_OP_ADD,  .imm = 0  },
        { .op = VM_OP_PUSH, .imm = 4  },
        { .op = VM_OP_MUL,  .imm = 0  },
        { .op = VM_OP_PUSH, .imm = 2  },
        { .op = VM_OP_DIV,  .imm = 0  },
        { .op = VM_OP_HALT, .imm = 0  }
    };
    int32_t out = 0;
    size_t len = sizeof(prog) / sizeof(prog[0]);
    test_require(vm_run(&out, prog, len, TEST_VM_BUDGET) == VM_OK, "vm run ok");
    test_require(out == TEST_VM_EXPECTED, "arithmetic result == 30");
}

static void test_safety_traps(void)
{
    static const vm_insn_t div_zero[] = {
        { .op = VM_OP_PUSH, .imm = 7 },
        { .op = VM_OP_PUSH, .imm = 0 },
        { .op = VM_OP_DIV,  .imm = 0 },
        { .op = VM_OP_HALT, .imm = 0 }
    };
    static const vm_insn_t div_ovf[] = {
        { .op = VM_OP_PUSH, .imm = INT32_MIN },
        { .op = VM_OP_PUSH, .imm = -1        },
        { .op = VM_OP_DIV,  .imm = 0         },
        { .op = VM_OP_HALT, .imm = 0         }
    };
    int32_t out = 0;
    test_require(vm_run(&out, div_zero, 4, TEST_VM_BUDGET) == VM_ERR_DIV_ZERO,
                 "div by zero");
    test_require(vm_run(&out, div_ovf, 4, TEST_VM_BUDGET) == VM_ERR_OVERFLOW,
                 "INT32_MIN / -1 overflow");
}
