# Write Legible C & Assembly

Enforces strict machine-legibility and ABI-safety standards across **C11** and
**Assembly** (`x86-64`, `AArch64/ARM64`, `AVX2/AVX-512/NEON` SIMD, and
`ARM32/Thumb-2/PIC24` embedded).

## Included components

- **Agent (`legible-c-asm`)**: Run `agy --agent legible-c-asm` or pick it in
  `/agents` for a dedicated C11 & Assembly systems engineer, or delegate to it
  as a background subagent.
- **Skills**:
  - `/write-legible-c` — 18-section C11 machine-legibility standard (upstream
    `7etsuo/write-legible-c`).
  - `/write-legible-asm` — 18-section Assembly & C-ABI standard plus a compact
    multi-ISA ABI quick reference.
- **Glob Rules**:
  - `c-legibility` (`**/*.c, **/*.h`)
  - `asm-legibility` (`**/*.s, **/*.S, **/*.asm, **/*.inc`)
