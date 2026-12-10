# Makefile for C11 + Assembly module template (debug, release, sanitizers, linters)

CC       ?= cc
ARCH     := $(shell uname -m)
CFLAGS   := -std=c11 -Wall -Wextra -Werror -Wconversion -Wshadow -Iinclude
LDFLAGS  := -lm
SCRIPTS  := ../../plugins/write-legible-c/scripts

ifeq ($(ARCH),arm64)
    ASM_SRC    := src/vec_aarch64.S
    CANARY_SRC := tests/abi_canary_aarch64.S
    ASM_FLAGS  :=
else ifeq ($(ARCH),aarch64)
    ASM_SRC    := src/vec_aarch64.S
    CANARY_SRC := tests/abi_canary_aarch64.S
    ASM_FLAGS  :=
else ifeq ($(ARCH),x86_64)
    ASM_SRC    := src/vec_x86_64.S
    CANARY_SRC := tests/abi_canary_x86_64.S
    ASM_FLAGS  := -mavx2 -mfma
else
    $(error Unsupported host architecture: $(ARCH))
endif

C_SRCS := src/vec_ref.c src/vec_dispatch.c tests/test_vec.c

.PHONY: all test test-debug test-release sanitize lint clean

all: test

test: test-debug test-release

test-debug:
	$(CC) $(CFLAGS) -O0 -g $(ASM_FLAGS) $(C_SRCS) $(ASM_SRC) $(CANARY_SRC) $(LDFLAGS) -o test_vec_debug
	./test_vec_debug

test-release:
	$(CC) $(CFLAGS) -O2 -DNDEBUG $(ASM_FLAGS) $(C_SRCS) $(ASM_SRC) $(CANARY_SRC) $(LDFLAGS) -o test_vec_release
	./test_vec_release

sanitize:
	$(CC) $(CFLAGS) -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined $(ASM_FLAGS) \
		$(C_SRCS) $(ASM_SRC) $(CANARY_SRC) $(LDFLAGS) -o test_vec_san
	./test_vec_san

lint: test-release
	python3 $(SCRIPTS)/check_c_legibility.py include src tests
	python3 $(SCRIPTS)/check_asm_legibility.py src tests
	$(SCRIPTS)/check_binary_abi.sh test_vec_release

clean:
	rm -rf test_vec_debug test_vec_release test_vec_san *.o *.dSYM
