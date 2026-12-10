#!/usr/bin/env python3
"""Static machine-legibility and ABI-safety checker for Assembly files (asm-standard.md)."""

import argparse
import json
import re
import sys
from pathlib import Path

MAX_COLS = 100
MAX_PROC_INSNS = 60

GLOBAL_DIR = re.compile(r"^\s*\.(globl|global)\s+([A-Za-z0-9_()_]+)")
LABEL_LINE = re.compile(r"^([A-Za-z_.$][A-Za-z0-9_.$()]*):\s*(?:$|/\*|#|;|//)")
YMM_ZMM = re.compile(r"\b[yz]mm\d+\b", re.I)
VZEROUPPER = re.compile(r"\bvzeroupper\b", re.I)
AARCH64_X18 = re.compile(r"\b[xw]18\b", re.I)
RISCV_GPTP_DST = re.compile(r"^\s*(?:li|la|mv|add|addi|sub|ld|lw|lui|auipc)\s+(gp|tp)\b", re.I)
MIPS_RESERVED = re.compile(r"\$(?:at|k0|k1)\b", re.I)


def strip_asm_comment(line: str, in_block: bool) -> tuple[str, bool]:
    out = []
    i = 0
    n = len(line)
    while i < n:
        if in_block:
            if line[i : i + 2] == "*/":
                in_block = False
                i += 2
            else:
                i += 1
            continue
        if line[i : i + 2] == "/*":
            in_block = True
            i += 2
            continue
        if line[i : i + 2] == "//" or line[i] == ";":
            break
        if line[i] == "#" and "".join(out).strip() != "":
            # Only treat # as comment when not a preprocessor directive or ARM immediate (#0)
            prev = "".join(out).rstrip()
            if prev.endswith(","):
                out.append(line[i])
                i += 1
                continue
            # On ARM/AArch64/RISC-V #123 is an immediate operand; only strip if preceded by whitespace and followed by space
            if i + 1 < n and line[i + 1] == " ":
                break
        out.append(line[i])
        i += 1
    return "".join(out).rstrip(), in_block


def detect_isa(text: str) -> str:
    low = text.lower()
    if any(k in low for k in ("aarch64", "arm64", "aapcs64", "x29", "x30", "v0.4s")):
        return "aarch64"
    if any(k in low for k in ("riscv", "risc-v", "rv32", "rv64", "esp32-c3")):
        return "riscv"
    if any(k in low for k in ("mips", "$sp", "$ra", "qtspim")):
        return "mips"
    if any(k in low for k in ("thumb", "cortex-m", "aapcs32", "armv7")):
        return "arm32"
    if any(k in low for k in ("x86-64", "x86_64", "amd64", "rdi", "rsp", "rbp", "rax")):
        return "x86_64"
    return "unknown"


def check_file(path: Path) -> list[dict]:
    findings = []
    text = path.read_text(encoding="utf-8", errors="ignore")
    lines = text.splitlines()
    isa = detect_isa(text)
    is_gas = path.suffix in (".S", ".s")

    # 1. File header must declare ISA/ABI in top 15 lines
    top = "\n".join(lines[:15]).lower()
    if not any(k in top for k in ("abi", "target", "sysv", "win64", "aapcs", "riscv", "mips", "pic24", "x86-64", "aarch64", "thumb")):
        findings.append({
            "file": str(path), "line": 1, "rule": "ASM-1",
            "severity": "major", "msg": "Top-of-file header missing Target ISA / ABI declaration",
        })

    # 2. Check line formatting, ISA hazards, labels, and procedure lengths
    exported = set()
    in_proc = False
    proc_name = ""
    proc_start = 1
    proc_insns = 0
    has_ymm_zmm = False
    has_vzeroupper = False
    has_cfi_start = False
    has_gnu_stack = ".note.GNU-stack" in text
    in_block = False

    for idx, raw in enumerate(lines, 1):
        if "\t" in raw:
            findings.append({
                "file": str(path), "line": idx, "rule": "ASM-13",
                "severity": "major", "msg": "Tab character found (use 4 spaces)",
            })
        if len(raw) > MAX_COLS:
            findings.append({
                "file": str(path), "line": idx, "rule": "ASM-13",
                "severity": "minor", "msg": f"Line length {len(raw)} exceeds {MAX_COLS} cols",
            })

        code, in_block = strip_asm_comment(raw, in_block)
        stripped = code.strip()
        if not stripped or stripped.startswith("#"):
            continue

        if ".cfi_startproc" in stripped:
            has_cfi_start = True

        gm = GLOBAL_DIR.match(code)
        if gm:
            exported.add(gm.group(2))
            continue

        lm = LABEL_LINE.match(code)
        if lm:
            lbl = lm.group(1)
            is_local = lbl.startswith(".") or lbl.isdigit()
            if not is_local:
                # Entering a new procedure label
                if in_proc and proc_insns > MAX_PROC_INSNS:
                    findings.append({
                        "file": str(path), "line": proc_start, "rule": "ASM-4",
                        "severity": "major",
                        "msg": f"Procedure '{proc_name}' has {proc_insns} instructions (hard cap {MAX_PROC_INSNS})",
                    })
                if in_proc and lbl not in exported and not any(lbl.startswith(e) for e in exported):
                    # Could be a file-local helper procedure (acceptable) OR an unscoped jump label
                    # Flag if it lacks a contract comment in the 8 lines above it
                    above = "\n".join(lines[max(0, idx - 12) : idx - 1]).lower()
                    if "inputs" not in above and "target/abi" not in above and "c signature" not in above:
                        findings.append({
                            "file": str(path), "line": idx, "rule": "ASM-3",
                            "severity": "major",
                            "msg": f"Global label '{lbl}:' inside/between procedures lacks local prefix (.L...) or procedure contract block",
                        })
                in_proc = True
                proc_name = lbl
                proc_start = idx
                proc_insns = 0
            continue

        # Count instructions (non-directive lines inside a procedure)
        if in_proc and not stripped.startswith(".") and not stripped.endswith(":"):
            proc_insns += 1

        if YMM_ZMM.search(code):
            has_ymm_zmm = True
        if VZEROUPPER.search(code):
            has_vzeroupper = True

        if isa == "aarch64" and AARCH64_X18.search(code):
            findings.append({
                "file": str(path), "line": idx, "rule": "ASM-7",
                "severity": "critical",
                "msg": "AArch64 platform register x18/w18 referenced (reserved on macOS Darwin & Windows ARM64)",
            })
        if isa == "riscv" and RISCV_GPTP_DST.match(code):
            findings.append({
                "file": str(path), "line": idx, "rule": "ASM-7",
                "severity": "critical",
                "msg": "RISC-V reserved register gp/tp modified",
            })
        if isa == "mips" and MIPS_RESERVED.search(code):
            findings.append({
                "file": str(path), "line": idx, "rule": "ASM-7",
                "severity": "critical",
                "msg": "MIPS reserved register ($at/$k0/$k1) referenced",
            })

    if in_proc and proc_insns > MAX_PROC_INSNS:
        findings.append({
            "file": str(path), "line": proc_start, "rule": "ASM-4",
            "severity": "major",
            "msg": f"Procedure '{proc_name}' has {proc_insns} instructions (hard cap {MAX_PROC_INSNS})",
        })

    if has_ymm_zmm and not has_vzeroupper:
        findings.append({
            "file": str(path), "line": 1, "rule": "ASM-10",
            "severity": "critical",
            "msg": "YMM/ZMM AVX registers used without vzeroupper (causes AVX->SSE transition penalty)",
        })

    if is_gas and exported and not has_cfi_start:
        findings.append({
            "file": str(path), "line": 1, "rule": "ASM-8",
            "severity": "minor",
            "msg": "Exported GAS procedure missing .cfi_startproc/.cfi_endproc unwind metadata",
        })

    if is_gas and isa in ("x86_64", "aarch64", "riscv", "arm32") and not has_gnu_stack:
        findings.append({
            "file": str(path), "line": len(lines), "rule": "ASM-14",
            "severity": "major",
            "msg": "Missing ELF non-executable stack note (.section .note.GNU-stack,\"\",@progbits)",
        })

    return findings


def main() -> int:
    ap = argparse.ArgumentParser(description="Check Assembly files against asm-standard.md")
    ap.add_argument("paths", nargs="+", help="Assembly files (.s/.S/.asm) or directories to scan")
    ap.add_argument("--json", action="store_true", help="Emit JSON findings")
    args = ap.parse_args()

    files: list[Path] = []
    for raw in args.paths:
        p = Path(raw)
        if p.is_dir():
            for ext in ("*.S", "*.s", "*.asm"):
                files.extend(sorted(p.rglob(ext)))
        elif p.is_file():
            files.append(p)

    all_findings = []
    for f in files:
        all_findings.extend(check_file(f))

    if args.json:
        print(json.dumps({"files": len(files), "findings": all_findings}, indent=2))
    else:
        for item in all_findings:
            print(f"{item['file']}:{item['line']}: [{item['severity'].upper()} {item['rule']}] {item['msg']}")
        if not all_findings:
            print(f"PASS: {len(files)} Assembly file(s) clean.")

    return 1 if all_findings else 0


if __name__ == "__main__":
    sys.exit(main())
