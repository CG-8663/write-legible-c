# C11 & Assembly Acceleration Examples

Six original, MIT-licensed, strictly conforming examples covering the core
systems domains taught across modern C11 and Assembly engineering literature.
Every example compiles clean under `-std=c11 -Wall -Wextra -Werror -Wconversion
-Wshadow`, passes Debug + Release (`-O2 -DNDEBUG`) + ASan/UBSan, and passes all
three bundled static/binary linters with zero findings.

## Run everything in one command

```bash
make -C examples test sanitize lint clean
```

## Curriculum index

| # | Directory | Concepts & Patterns Demonstrated | Target ISAs |
| :--- | :--- | :--- | :--- |
| 01 | `01-ring-buffer-c11/` | Caller-owned `_init`/`_deinit` (zero heap), `RB_TRY`, power-of-two mask, single-producer status enum, assert density | Portable C11 |
| 02 | `02-simd-ascii-upper/` | Branchless 16B NEON & 32B AVX2 vectorization, shared `#ifndef __ASSEMBLER__` header, unaligned + odd-tail safety, `vzeroupper`, C11 oracle | C11 + AArch64 NEON + x86-64 AVX2 |
| 03 | `03-constant-time-crypto/` | Zero secret-dependent branches (`eor`/`orr`/`cset` & `xor`/`or`/`sete`), exhaustive single-bit-flip differential verification | C11 + AArch64 + x86-64 |
| 04 | `04-bytecode-vm-dispatch/` | `static const` opcode dispatch table (C11 Section 7), bounded step budget, signed overflow & `INT32_MIN / -1` traps | Portable C11 |
| 05 | `05-crc32-bitops-inline-asm/` | Safe 1-instruction symbolic inline `__asm__` (`%[dst]`, `%[src]` — `rev`/`bswap`) + branchless IEEE 802.3 CRC32 reference oracle | C11 + AArch64 / x86-64 inline asm |
| 06 | `06-embedded-mmio-multi-isa/` | Typed `volatile` MMIO UART driver + bounded polling timeout (`UART_ERR_TIMEOUT`) + Cortex-M4 Thumb-2 startup, RISC-V RV32 safe div, MIPS32 O32 sum | C11 + ARMv7E-M Thumb-2 + RISC-V RV32 + MIPS32 O32 |

See also [`../templates/c-asm-module/`](../templates/c-asm-module/) for the
2×-accumulated FMA dot-product template with hardware 18-register ABI canary
harnesses.
