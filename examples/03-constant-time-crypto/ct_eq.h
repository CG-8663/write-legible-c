/* ct_eq.h: shared C11/Assembly constant-time byte-slice comparison API. */
#ifndef CT_EQ_H
#define CT_EQ_H

#define CT_OK      0
#define CT_ERR_ARG -1

#ifndef __ASSEMBLER__

#include <stddef.h>
#include <stdint.h>

typedef enum {
    CT_STATUS_OK      = CT_OK,
    CT_STATUS_ERR_ARG = CT_ERR_ARG
} ct_status_t;

/* Constant-time comparison of a[0..len-1] and b[0..len-1].
 * Writes *out_equal = 1 if equal, 0 otherwise. Zero secret-dependent branches. */
ct_status_t ct_eq_ref(uint32_t *out_equal, const uint8_t *a,
                      const uint8_t *b, size_t len);

#if defined(__aarch64__)
ct_status_t ct_eq_aarch64(uint32_t *out_equal, const uint8_t *a,
                          const uint8_t *b, size_t len);
#endif

#if defined(__x86_64__)
ct_status_t ct_eq_x86_64(uint32_t *out_equal, const uint8_t *a,
                         const uint8_t *b, size_t len);
#endif

#endif /* __ASSEMBLER__ */
#endif /* CT_EQ_H */
