/* test_mmio_uart.c: host-side verification of bounded MMIO UART driver. */

#include <assert.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#include "mmio_uart.h"

enum {
    TEST_MAX_POLLS = 16,
    TEST_MSG_LEN   = 3
};

/* Always-active test check. */
static void test_require(bool ok, const char *label);

int main(void)
{
    static const uint8_t msg[TEST_MSG_LEN] = { 'A', 'S', 'M' };
    uart_regs_t regs = { .status = 0U, .tx_data = 0U, .rx_data = 0U };

    test_require(uart_write_bytes(NULL, msg, TEST_MSG_LEN, TEST_MAX_POLLS) == UART_ERR_ARG,
                 "NULL regs");
    test_require(uart_write_bytes(&regs, msg, TEST_MSG_LEN, TEST_MAX_POLLS) == UART_ERR_TIMEOUT,
                 "stalled peripheral returns timeout");

    regs.status = (uint32_t)UART_STAT_TX_READY;
    test_require(uart_write_bytes(&regs, msg, TEST_MSG_LEN, TEST_MAX_POLLS) == UART_OK,
                 "ready peripheral succeeds");
    test_require(regs.tx_data == (uint32_t)'M', "last byte emitted");
    printf("PASS: 06-embedded-mmio-multi-isa clean.\n");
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
