/* mmio_uart.c: owns deterministic bounded-polling MMIO UART transmission. */

#include <assert.h>
#include <stddef.h>
#include <stdint.h>

#include "mmio_uart.h"

/* Propagates any non-OK status. Permitted only in non-acquiring functions. */
#define UART_TRY(expr)                          \
    do {                                        \
        uart_status_t uart_try_s_ = (expr);     \
        if (uart_try_s_ != UART_OK)             \
            return uart_try_s_;                 \
    } while (0)

/* Validates public write arguments. Fails with UART_ERR_ARG. */
static uart_status_t uart_validate_write(const uart_regs_t *regs,
                                         const uint8_t *buf, size_t len,
                                         uint32_t max_polls);

/* Polls TX_READY up to max_polls iterations. Fails with UART_ERR_TIMEOUT. */
static uart_status_t uart_wait_tx_ready(const uart_regs_t *regs,
                                        uint32_t max_polls);

/* Writes one byte to MMIO TX register. */
static void uart_emit_byte(uart_regs_t *regs, uint8_t byte);

uart_status_t uart_write_bytes(uart_regs_t *regs, const uint8_t *buf,
                               size_t len, uint32_t max_polls)
{
    UART_TRY(uart_validate_write(regs, buf, len, max_polls));

    for (size_t i = 0; i < len; i++) {
        UART_TRY(uart_wait_tx_ready(regs, max_polls));
        uart_emit_byte(regs, buf[i]);
    }
    return UART_OK;
}

static uart_status_t uart_validate_write(const uart_regs_t *regs,
                                         const uint8_t *buf, size_t len,
                                         uint32_t max_polls)
{
    if (regs == NULL)
        return UART_ERR_ARG;
    if (buf == NULL && len > 0)
        return UART_ERR_ARG;
    if (max_polls == 0)
        return UART_ERR_ARG;
    return UART_OK;
}

static uart_status_t uart_wait_tx_ready(const uart_regs_t *regs,
                                        uint32_t max_polls)
{
    assert(regs != NULL);
    for (uint32_t poll = 0; poll < max_polls; poll++) {
        if ((regs->status & (uint32_t)UART_STAT_TX_READY) != 0U)
            return UART_OK;
    }
    return UART_ERR_TIMEOUT;
}

static void uart_emit_byte(uart_regs_t *regs, uint8_t byte)
{
    assert(regs != NULL);
    assert((regs->status & (uint32_t)UART_STAT_TX_READY) != 0U);
    regs->tx_data = (uint32_t)byte;
}
