#!/usr/bin/env python3
"""Static machine-legibility checker for C11 files (c-standard.md)."""

import argparse
import json
import re
import sys
from pathlib import Path

MAX_COLS = 100
MAX_FN_LINES = 40
MAX_NESTING = 2
BANNED_NAMES = re.compile(r"\b(tmp|data2|do_stuff)\b")
TRY_MACRO = re.compile(r"\b[A-Z][A-Z0-9_]*_TRY\s*\(")
ACQUIRE_CALL = re.compile(
    r"\b([a-z][a-z0-9_]*_(create|init|open)|malloc|calloc|realloc|aligned_alloc|fopen)\s*\("
)
IF_ASSIGN = re.compile(r"\bif\s*\([^;{}]*[^=!<>]=(?!=)[^;{}]*\)")
FUNC_HEADER = re.compile(
    r"^(?:static\s+)?(?:inline\s+)?[A-Za-z_][A-Za-z0-9_\s\*]+\b([A-Za-z_][A-Za-z0-9_]*)\s*\([^;]*\)\s*$"
)


def strip_comments_and_strings(line: str, in_block: bool) -> tuple[str, bool]:
    out = []
    i = 0
    n = len(line)
    in_str = False
    quote = ""
    while i < n:
        if in_block:
            if line[i : i + 2] == "*/":
                in_block = False
                i += 2
            else:
                i += 1
            continue
        if in_str:
            if line[i] == "\\" and i + 1 < n:
                i += 2
                continue
            if line[i] == quote:
                in_str = False
            i += 1
            continue
        if line[i : i + 2] == "/*":
            in_block = True
            i += 2
            continue
        if line[i : i + 2] == "//":
            break
        if line[i] in ('"', "'"):
            in_str = True
            quote = line[i]
            out.append('""')
            i += 1
            continue
        out.append(line[i])
        i += 1
    return "".join(out), in_block


def check_file(path: Path) -> list[dict]:
    findings = []
    lines = path.read_text(encoding="utf-8", errors="ignore").splitlines()
    in_block = False
    clean_lines = []

    for idx, raw in enumerate(lines, 1):
        if "\t" in raw:
            findings.append({
                "file": str(path), "line": idx, "rule": "C-12",
                "severity": "major", "msg": "Tab character found (use 4 spaces)",
            })
        if len(raw) > MAX_COLS:
            findings.append({
                "file": str(path), "line": idx, "rule": "C-12",
                "severity": "minor", "msg": f"Line length {len(raw)} exceeds {MAX_COLS} cols",
            })
        clean, in_block = strip_comments_and_strings(raw, in_block)
        clean_lines.append(clean)

        if BANNED_NAMES.search(clean):
            m = BANNED_NAMES.search(clean)
            findings.append({
                "file": str(path), "line": idx, "rule": "C-3",
                "severity": "major", "msg": f"Banned identifier '{m.group(1)}'",
            })
        if IF_ASSIGN.search(clean):
            findings.append({
                "file": str(path), "line": idx, "rule": "C-5",
                "severity": "major", "msg": "Assignment inside if() condition",
            })
        if re.search(r"\bgoto\b", clean):
            has_comment = ("/*" in raw or "//" in raw)
            if not has_comment:
                findings.append({
                    "file": str(path), "line": idx, "rule": "C-5",
                    "severity": "major", "msg": "Unjustified goto (decompose or justify narrow cleanup exception)",
                })

    # Function-level checks (length, nesting depth, TRY+acquire, switch default)
    i = 0
    total = len(clean_lines)
    while i < total:
        # Detect function opening brace at column 0
        if clean_lines[i].strip() == "{" and i > 0:
            sig_line = clean_lines[i - 1].strip()
            # Walk back up to 3 lines for wrapped prototypes
            sig_start = i - 1
            while sig_start > 0 and "(" not in sig_line and clean_lines[sig_start - 1].strip():
                sig_start -= 1
                sig_line = clean_lines[sig_start].strip() + " " + sig_line
            if "(" in sig_line and ")" in sig_line and not re.match(r"^(if|for|while|switch|else|do|struct|enum|union)\b", sig_line):
                fn_start = i + 1
                depth = 1
                max_depth = 0
                j = i + 1
                body_lines = []
                switch_depths = []
                while j < total and depth > 0:
                    cl = clean_lines[j]
                    body_lines.append((j + 1, cl))
                    if re.search(r"\bswitch\s*\(", cl):
                        switch_depths.append([depth + 1, j + 1, False])
                    if re.search(r"\bdefault\s*:", cl) and switch_depths:
                        switch_depths[-1][2] = True
                    opens = cl.count("{")
                    closes = cl.count("}")
                    depth += opens - closes
                    # Track control-flow nesting inside function (depth - 1)
                    if depth - 1 > max_depth:
                        max_depth = depth - 1
                    while switch_depths and depth < switch_depths[-1][0]:
                        _, sw_line, has_def = switch_depths.pop()
                        if not has_def:
                            findings.append({
                                "file": str(path), "line": sw_line, "rule": "C-5",
                                "severity": "major", "msg": "switch statement missing default: branch",
                            })
                    j += 1

                fn_len = j - i
                if fn_len > MAX_FN_LINES:
                    findings.append({
                        "file": str(path), "line": fn_start, "rule": "C-4",
                        "severity": "major",
                        "msg": f"Function spans {fn_len} lines (hard cap {MAX_FN_LINES})",
                    })
                if max_depth > MAX_NESTING:
                    findings.append({
                        "file": str(path), "line": fn_start, "rule": "C-4",
                        "severity": "major",
                        "msg": f"Nesting depth {max_depth} exceeds max {MAX_NESTING}",
                    })

                body_text = "\n".join(c for _, c in body_lines)
                if TRY_MACRO.search(body_text) and ACQUIRE_CALL.search(body_text):
                    findings.append({
                        "file": str(path), "line": fn_start, "rule": "C-9",
                        "severity": "critical",
                        "msg": "MODULE_TRY used inside function calling an acquiring routine (risk of resource leak)",
                    })
                i = j
                continue
        i += 1

    return findings


def main() -> int:
    ap = argparse.ArgumentParser(description="Check C11 files against c-standard.md")
    ap.add_argument("paths", nargs="+", help="C/H files or directories to scan")
    ap.add_argument("--json", action="store_true", help="Emit JSON findings")
    args = ap.parse_args()

    files: list[Path] = []
    for raw in args.paths:
        p = Path(raw)
        if p.is_dir():
            files.extend(sorted(p.rglob("*.c")))
            files.extend(sorted(p.rglob("*.h")))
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
            print(f"PASS: {len(files)} C/H file(s) clean.")

    return 1 if all_findings else 0


if __name__ == "__main__":
    sys.exit(main())
