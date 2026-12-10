/* ct_eq_ref.c: conforming C11 constant-time comparison reference oracle. */

#include <stddef.h>
#include <stdint.h>

#include "ct_eq.h"

ct_status_t ct_eq_ref(uint32_t *out_equal, const uint8_t *a,
                      const uint8_t *b, size_t len)
{
    if (out_equal == NULL || a == NULL || b == NULL)
        return CT_STATUS_ERR_ARG;

    uint32_t diff = 0;
    for (size_t i = 0; i < len; i++) {
        diff |= (uint32_t)(a[i] ^ b[i]);
    }
    *out_equal = (uint32_t)(diff == 0U);
    return CT_STATUS_OK;
}
