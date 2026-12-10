/* rb.c: owns fixed-capacity power-of-two ring buffer storage and indexing. */

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "rb.h"

enum {
    RB_MIN_CAP = 2
};

/* Propagates any non-OK status. Permitted only in non-acquiring functions. */
#define RB_TRY(expr)                        \
    do {                                    \
        rb_status_t rb_try_s_ = (expr);     \
        if (rb_try_s_ != RB_OK)             \
            return rb_try_s_;               \
    } while (0)

/* True when cap is a power of two >= RB_MIN_CAP. Pure. */
static bool rb_cap_is_pow2(size_t cap);

/* Rejects NULL ring pointer. Fails with RB_ERR_ARG. */
static rb_status_t rb_validate_ctx(const rb_t *rb);

/* Rejects invalid init arguments. Fails with RB_ERR_ARG or RB_ERR_ALIGN. */
static rb_status_t rb_validate_init_args(const rb_t *rb, const uint8_t *buf,
                                         size_t cap);

/* Rejects push on full buffer. Fails with RB_ERR_FULL. */
static rb_status_t rb_require_space(const rb_t *rb);

/* Rejects pop on empty buffer. Fails with RB_ERR_EMPTY. */
static rb_status_t rb_require_data(const rb_t *rb);

/* Writes byte at head and advances head/count. */
static void rb_store_byte(rb_t *rb, uint8_t byte);

/* Reads byte at tail and advances tail/count. */
static uint8_t rb_take_byte(rb_t *rb);

rb_status_t rb_init(rb_t *rb, uint8_t *buf, size_t cap)
{
    RB_TRY(rb_validate_init_args(rb, buf, cap));

    *rb = (rb_t){
        .buf   = buf,
        .cap   = cap,
        .mask  = cap - 1U,
        .head  = 0,
        .tail  = 0,
        .count = 0
    };
    return RB_OK;
}

rb_status_t rb_deinit(rb_t *rb)
{
    RB_TRY(rb_validate_ctx(rb));

    *rb = (rb_t){0};
    return RB_OK;
}

rb_status_t rb_push(rb_t *rb, uint8_t byte)
{
    RB_TRY(rb_validate_ctx(rb));
    RB_TRY(rb_require_space(rb));

    rb_store_byte(rb, byte);
    return RB_OK;
}

rb_status_t rb_pop(rb_t *rb, uint8_t *out_byte)
{
    RB_TRY(rb_validate_ctx(rb));
    if (out_byte == NULL)
        return RB_ERR_ARG;
    RB_TRY(rb_require_data(rb));

    *out_byte = rb_take_byte(rb);
    return RB_OK;
}

bool rb_is_empty(const rb_t *rb)
{
    if (rb == NULL)
        return true;
    return rb->count == 0;
}

bool rb_is_full(const rb_t *rb)
{
    if (rb == NULL)
        return false;
    return rb->count == rb->cap;
}

static bool rb_cap_is_pow2(size_t cap)
{
    return cap >= (size_t)RB_MIN_CAP && (cap & (cap - 1U)) == 0U;
}

static rb_status_t rb_validate_ctx(const rb_t *rb)
{
    if (rb == NULL)
        return RB_ERR_ARG;
    if (rb->buf == NULL)
        return RB_ERR_ARG;
    return RB_OK;
}

static rb_status_t rb_validate_init_args(const rb_t *rb, const uint8_t *buf,
                                         size_t cap)
{
    if (rb == NULL || buf == NULL)
        return RB_ERR_ARG;
    if (!rb_cap_is_pow2(cap))
        return RB_ERR_ALIGN;
    return RB_OK;
}

static rb_status_t rb_require_space(const rb_t *rb)
{
    if (rb->count >= rb->cap)
        return RB_ERR_FULL;
    return RB_OK;
}

static rb_status_t rb_require_data(const rb_t *rb)
{
    if (rb->count == 0)
        return RB_ERR_EMPTY;
    return RB_OK;
}

static void rb_store_byte(rb_t *rb, uint8_t byte)
{
    assert(rb != NULL);
    assert(rb->count < rb->cap);
    rb->buf[rb->head] = byte;
    rb->head = (rb->head + 1U) & rb->mask;
    rb->count++;
}

static uint8_t rb_take_byte(rb_t *rb)
{
    assert(rb != NULL);
    assert(rb->count > 0);
    uint8_t byte = rb->buf[rb->tail];
    rb->tail = (rb->tail + 1U) & rb->mask;
    rb->count--;
    return byte;
}
