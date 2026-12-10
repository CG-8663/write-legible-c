/* mmio_uart.h: typed volatile MMIO UART driver with bounded timeout polling. */
#ifndef MMIO_UART_H
#define MMIO_UART_H

#include <stddef.h>
#include <stdint.h>

enum {
    UART_STAT_TX_READY = 0x01U,
    UART_STAT_RX_READY = 0x02U
};

typedef enum {
    UART_OK          =  0,
    UART_ERR_ARG     = -1,
    UART_ERR_TIMEOUT = -2
} uart_status_t;

/* Simulated or hardware-mapped UART register block.
 * Invariant: base points to volatile 32-bit status/tx/rx registers. */
typedef struct {
    volatile uint32_t status;
    volatile uint32_t tx_data;
    volatile uint32_t rx_data;
} uart_regs_t;

/* Transmits buf[0..len-1], polling TX_READY up to max_polls per byte.
 * Fails with UART_ERR_ARG on NULL or UART_ERR_TIMEOUT if peripheral stalls. */
uart_status_t uart_write_bytes(uart_regs_t *regs, const uint8_t *buf,
                               size_t len, uint32_t max_polls);

#endif /* MMIO_UART_H */
