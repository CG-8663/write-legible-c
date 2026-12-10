/* rb.h: fixed-capacity caller-owned byte ring buffer (C11 machine-legible). */
#ifndef RB_H
#define RB_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef enum {
    RB_OK        =  0,
    RB_ERR_ARG   = -1,
    RB_ERR_ALIGN = -2,
    RB_ERR_FULL  = -3,
    RB_ERR_EMPTY = -4
} rb_status_t;

/* Caller-owned power-of-two ring buffer.
 * Invariant: cap is a power of two >= 2; mask == cap - 1; count <= cap. */
typedef struct {
    uint8_t *buf;   /* borrowed caller storage */
    size_t   cap;
    size_t   mask;
    size_t   head;
    size_t   tail;
    size_t   count;
} rb_t;

/* Initializes rb over caller-owned storage buf[0..cap-1].
 * Fails with RB_ERR_ARG on NULL pointers and RB_ERR_ALIGN if cap is not a
 * power of two >= 2. */
rb_status_t rb_init(rb_t *rb, uint8_t *buf, size_t cap);

/* Resets rb to an empty state without freeing caller storage. */
rb_status_t rb_deinit(rb_t *rb);

/* Appends one byte. Fails with RB_ERR_ARG on NULL or RB_ERR_FULL when full. */
rb_status_t rb_push(rb_t *rb, uint8_t byte);

/* Removes one byte into *out_byte. Fails with RB_ERR_ARG or RB_ERR_EMPTY. */
rb_status_t rb_pop(rb_t *rb, uint8_t *out_byte);

/* True when rb holds zero bytes. Pure. */
bool rb_is_empty(const rb_t *rb);

/* True when rb is at full capacity. Pure. */
bool rb_is_full(const rb_t *rb);

#endif /* RB_H */
