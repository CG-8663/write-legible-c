/* ascii_ref.c: conforming C11 reference oracle for bounded ASCII uppercase. */

#include <assert.h>
#include <stddef.h>
#include <stdint.h>

#include "ascii.h"

/* Uppercases one byte if in 'a'..'z'. Branchless, pure. */
static uint8_t ascii_upper_byte(uint8_t ch);

ascii_status_t ascii_upper_ref(uint8_t *buf, size_t len)
{
    if (buf == NULL)
        return ASCII_STATUS_ERR_ARG;

    for (size_t i = 0; i < len; i++) {
        buf[i] = ascii_upper_byte(buf[i]);
    }
    return ASCII_STATUS_OK;
}

static uint8_t ascii_upper_byte(uint8_t ch)
{
    uint8_t delta = (uint8_t)(ch - (uint8_t)ASCII_LOWER_A);
    uint8_t span = (uint8_t)(ASCII_LOWER_Z - ASCII_LOWER_A);
    uint8_t is_lower = (uint8_t)(delta <= span);
    return (uint8_t)(ch - (uint8_t)(is_lower * (uint8_t)ASCII_CASE_DELTA));
}
