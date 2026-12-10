# Write Legible C & Assembly (v3.0.0)

C11 and Assembly systems engineering superpower for **Antigravity (`agy`)** and
cross-harness AI coding agents covering **x86-64 (SysV/Win64)**, **AArch64
(Linux/Apple Silicon)**, **AVX2/AVX-512/NEON SIMD**, **ARM32/Thumb-2**,
**RISC-V (RV32/RV64)**, **MIPS32 O32**, and **PIC24**.

## Included components

- **2 Custom Agents**:
  - `legible-c-asm` — Primary C11 + Assembly systems engineer (`agy --agent legible-c-asm`).
  - `c-asm-auditor` — Read-only adversarial ABI, UB, and security reviewer (`agy --agent c-asm-auditor`).
- **5 Progressive-Disclosure Skills**:
  - `/write-legible-c` — 18-section C11 standard (upstream `7etsuo/write-legible-c`).
  - `/write-legible-asm` — 18-section Assembly & C-ABI standard + 7-ISA ABI quick reference.
  - `/c-asm-simd` — Profile-justified AVX2/AVX-512/NEON vectorization & runtime dispatch playbook.
  - `/c-asm-audit` — Adversarial UB, memory-safety, ABI, sanitizer, and disassembly audit workflow.
  - `/c-asm-embedded` — Deterministic Cortex-M, RISC-V, and PIC24 bare-metal, MMIO, barrier & ISR patterns.
- **2 Glob Rules**: `c-legibility` (`**/*.c, **/*.h`) and `asm-legibility` (`**/*.s, **/*.S, **/*.asm, **/*.inc`).
- **3 Executable Linters (`scripts/`)**: `check_c_legibility.py`, `check_asm_legibility.py`, and `check_binary_abi.sh`.

## Example complex workflows

1. **SIMD kernel + ABI canary**: Ask `legible-c-asm` to build a 2×-unrolled
   AVX2/NEON kernel paired with a conforming C11 `*_ref` oracle, `static const`
   runtime CPU dispatch, `_Static_assert` struct-offset checks, and a hardware
   callee-saved register canary test.
2. **Adversarial diff & binary audit**: Delegate to `c-asm-auditor` to run the
   bundled C/ASM/binary linters, ASan+UBSan, `-O2 -DNDEBUG` release parity, and
   `otool`/`objdump` checks for `x18`, `vzeroupper`, and NX stack safety.
3. **Bare-metal firmware bring-up**: Invoke `/c-asm-embedded` for Thumb-2
   startup handlers, typed `volatile` MMIO accessors, bounded timeout polling,
   and DMA memory barriers (`dsb`/`dmb`/`isb`/`fence`).
