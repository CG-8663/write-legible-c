/* test_rb.c: unit tests for caller-owned ring buffer invariants. */

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include "rb.h"

enum {
    TEST_RB_CAP     = 8,
    TEST_RB_BAD_CAP = 6,
    TEST_WRAP_ROUNDS = 24
};

/* Always-active assertion helper (fires in debug and -DNDEBUG release). */
static void test_require(bool ok, const char *label);

/* Tests NULL and non-power-of-two init validation. */
static void test_init_guards(void);

/* Tests full/empty wraparound FIFO ordering. */
static void test_wraparound_fifo(void);

int main(void)
{
    test_init_guards();
    test_wraparound_fifo();
    printf("PASS: 01-ring-buffer-c11 clean.\n");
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

static void test_init_guards(void)
{
    rb_t rb = {0};
    uint8_t storage[TEST_RB_CAP] = {0};
    test_require(rb_init(NULL, storage, TEST_RB_CAP) == RB_ERR_ARG, "NULL rb");
    test_require(rb_init(&rb, NULL, TEST_RB_CAP) == RB_ERR_ARG, "NULL buf");
    test_require(rb_init(&rb, storage, TEST_RB_BAD_CAP) == RB_ERR_ALIGN, "non-pow2");
}

static void test_wraparound_fifo(void)
{
    rb_t rb = {0};
    uint8_t storage[TEST_RB_CAP] = {0};
    uint8_t out = 0;

    test_require(rb_init(&rb, storage, TEST_RB_CAP) == RB_OK, "init ok");
    test_require(rb_is_empty(&rb), "initially empty");
    test_require(rb_pop(&rb, &out) == RB_ERR_EMPTY, "pop empty");

    for (uint8_t i = 0; i < (uint8_t)TEST_RB_CAP; i++) {
        test_require(rb_push(&rb, i) == RB_OK, "fill push");
    }
    test_require(rb_is_full(&rb), "now full");
    test_require(rb_push(&rb, 0) == RB_ERR_FULL, "push full");

    for (uint8_t r = 0; r < (uint8_t)TEST_WRAP_ROUNDS; r++) {
        test_require(rb_pop(&rb, &out) == RB_OK, "wrap pop");
        test_require(out == r, "fifo order");
        test_require(rb_push(&rb, (uint8_t)(r + (uint8_t)TEST_RB_CAP)) == RB_OK,
                     "wrap push");
    }
    test_require(rb_deinit(&rb) == RB_OK, "deinit ok");
}
