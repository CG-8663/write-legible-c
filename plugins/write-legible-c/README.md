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
