# Top-level Makefile for all 6 C11 + Assembly acceleration examples.

CC      ?= cc
ARCH    := $(shell uname -m)
OS      := $(shell uname -s)
CFLAGS  := -std=c11 -Wall -Wextra -Werror -Wconversion -Wshadow
SCRIPTS := ../plugins/write-legible-c/scripts

ifeq ($(ARCH),arm64)
    ASCII_ASM := 02-simd-ascii-upper/ascii_aarch64.S
    CT_ASM    := 03-constant-time-crypto/ct_eq_aarch64.S
    SIMD_FLAG :=
else ifeq ($(ARCH),aarch64)
    ASCII_ASM := 02-simd-ascii-upper/ascii_aarch64.S
    CT_ASM    := 03-constant-time-crypto/ct_eq_aarch64.S
    SIMD_FLAG :=
else ifeq ($(ARCH),x86_64)
    ASCII_ASM := 02-simd-ascii-upper/ascii_x86_64.S
    CT_ASM    := 03-constant-time-crypto/ct_eq_x86_64.S
    SIMD_FLAG := -mavx2
else
    $(error Unsupported host architecture: $(ARCH))
endif

BINS := bin_rb bin_ascii bin_ct bin_vm bin_bitops bin_uart

.PHONY: all test test-debug test-release sanitize lint clean

all: test

test: test-debug test-release

test-debug:
	$(CC) $(CFLAGS) -O0 -g -I01-ring-buffer-c11 01-ring-buffer-c11/rb.c 01-ring-buffer-c11/test_rb.c -o bin_rb && ./bin_rb
	$(CC) $(CFLAGS) -O0 -g $(SIMD_FLAG) -I02-simd-ascii-upper 02-simd-ascii-upper/ascii_ref.c $(ASCII_ASM) 02-simd-ascii-upper/test_ascii.c -o bin_ascii && ./bin_ascii
	$(CC) $(CFLAGS) -O0 -g -I03-constant-time-crypto 03-constant-time-crypto/ct_eq_ref.c $(CT_ASM) 03-constant-time-crypto/test_ct_eq.c -o bin_ct && ./bin_ct
	$(CC) $(CFLAGS) -O0 -g -I04-bytecode-vm-dispatch 04-bytecode-vm-dispatch/vm.c 04-bytecode-vm-dispatch/test_vm.c -o bin_vm && ./bin_vm
	$(CC) $(CFLAGS) -O0 -g -I05-crc32-bitops-inline-asm 05-crc32-bitops-inline-asm/bitops.c 05-crc32-bitops-inline-asm/test_bitops.c -o bin_bitops && ./bin_bitops
	$(CC) $(CFLAGS) -O0 -g -I06-embedded-mmio-multi-isa 06-embedded-mmio-multi-isa/mmio_uart.c 06-embedded-mmio-multi-isa/test_mmio_uart.c -o bin_uart && ./bin_uart

test-release:
	$(CC) $(CFLAGS) -O2 -DNDEBUG -I01-ring-buffer-c11 01-ring-buffer-c11/rb.c 01-ring-buffer-c11/test_rb.c -o bin_rb && ./bin_rb
	$(CC) $(CFLAGS) -O2 -DNDEBUG $(SIMD_FLAG) -I02-simd-ascii-upper 02-simd-ascii-upper/ascii_ref.c $(ASCII_ASM) 02-simd-ascii-upper/test_ascii.c -o bin_ascii && ./bin_ascii
	$(CC) $(CFLAGS) -O2 -DNDEBUG -I03-constant-time-crypto 03-constant-time-crypto/ct_eq_ref.c $(CT_ASM) 03-constant-time-crypto/test_ct_eq.c -o bin_ct && ./bin_ct
	$(CC) $(CFLAGS) -O2 -DNDEBUG -I04-bytecode-vm-dispatch 04-bytecode-vm-dispatch/vm.c 04-bytecode-vm-dispatch/test_vm.c -o bin_vm && ./bin_vm
	$(CC) $(CFLAGS) -O2 -DNDEBUG -I05-crc32-bitops-inline-asm 05-crc32-bitops-inline-asm/bitops.c 05-crc32-bitops-inline-asm/test_bitops.c -o bin_bitops && ./bin_bitops
	$(CC) $(CFLAGS) -O2 -DNDEBUG -I06-embedded-mmio-multi-isa 06-embedded-mmio-multi-isa/mmio_uart.c 06-embedded-mmio-multi-isa/test_mmio_uart.c -o bin_uart && ./bin_uart

sanitize:
	$(CC) $(CFLAGS) -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -I01-ring-buffer-c11 01-ring-buffer-c11/rb.c 01-ring-buffer-c11/test_rb.c -o bin_rb_san && ./bin_rb_san
	$(CC) $(CFLAGS) -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined $(SIMD_FLAG) -I02-simd-ascii-upper 02-simd-ascii-upper/ascii_ref.c $(ASCII_ASM) 02-simd-ascii-upper/test_ascii.c -o bin_ascii_san && ./bin_ascii_san
	$(CC) $(CFLAGS) -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -I03-constant-time-crypto 03-constant-time-crypto/ct_eq_ref.c $(CT_ASM) 03-constant-time-crypto/test_ct_eq.c -o bin_ct_san && ./bin_ct_san
	$(CC) $(CFLAGS) -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -I04-bytecode-vm-dispatch 04-bytecode-vm-dispatch/vm.c 04-bytecode-vm-dispatch/test_vm.c -o bin_vm_san && ./bin_vm_san
	$(CC) $(CFLAGS) -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -I05-crc32-bitops-inline-asm 05-crc32-bitops-inline-asm/bitops.c 05-crc32-bitops-inline-asm/test_bitops.c -o bin_bitops_san && ./bin_bitops_san
	$(CC) $(CFLAGS) -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined -I06-embedded-mmio-multi-isa 06-embedded-mmio-multi-isa/mmio_uart.c 06-embedded-mmio-multi-isa/test_mmio_uart.c -o bin_uart_san && ./bin_uart_san

lint: test-release
	python3 $(SCRIPTS)/check_c_legibility.py .
	python3 $(SCRIPTS)/check_asm_legibility.py .
	$(SCRIPTS)/check_binary_abi.sh $(BINS)
ifeq ($(OS)_$(ARCH),Darwin_arm64)
	$(CC) -arch x86_64 -mavx2 -I02-simd-ascii-upper -c 02-simd-ascii-upper/ascii_x86_64.S -o ascii_x86_64.o
	$(CC) -arch x86_64 -I03-constant-time-crypto -c 03-constant-time-crypto/ct_eq_x86_64.S -o ct_eq_x86_64.o
	$(SCRIPTS)/check_binary_abi.sh ascii_x86_64.o ct_eq_x86_64.o
	rm -f ascii_x86_64.o ct_eq_x86_64.o
endif

clean:
	rm -rf $(BINS) $(addsuffix _san,$(BINS)) *.o *.dSYM
