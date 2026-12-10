#!/usr/bin/env bash
# check_binary_abi.sh: inspect compiled ELF or Mach-O objects/binaries for
# non-executable stack, exported symbols, AVX vzeroupper hygiene, and ARM64 x18 safety.

set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "Usage: $0 <object-or-binary> [...]" >&2
    exit 2
fi

FAIL=0

inspect_one() {
    local target="$1"
    if [[ ! -f "${target}" ]]; then
        echo "FAIL: file not found: ${target}" >&2
        FAIL=1
        return
    fi

    local desc
    desc="$(file -b "${target}")"
    echo "==> Inspecting ${target} (${desc})"

    if [[ "${desc}" == *"ELF"* ]]; then
        if command -v readelf >/dev/null 2>&1; then
            if readelf -lW "${target}" 2>/dev/null | grep -E 'GNU_STACK.*RWE' >/dev/null; then
                echo "  [CRITICAL] Executable GNU_STACK (RWE) detected! Add .section .note.GNU-stack,\"\",@progbits"
                FAIL=1
            else
                echo "  [OK] ELF GNU_STACK is not executable (or relocatable object)"
            fi
        fi
        if command -v objdump >/dev/null 2>&1; then
            local dis
            dis="$(objdump -d --no-show-raw-insn "${target}" 2>/dev/null || true)"
            if [[ "${desc}" == *"x86-64"* ]] && echo "${dis}" | grep -qiE '(^|[,[:space:]%])[yz]mm[0-9]+\b'; then
                if ! echo "${dis}" | grep -qi 'vzeroupper'; then
                    echo "  [CRITICAL] x86-64 disassembly uses YMM/ZMM without vzeroupper"
                    FAIL=1
                else
                    echo "  [OK] x86-64 YMM/ZMM code contains vzeroupper"
                fi
            fi
        fi
    elif [[ "${desc}" == *"Mach-O"* ]]; then
        if command -v otool >/dev/null 2>&1; then
            local dis
            dis="$(otool -tV "${target}" 2>/dev/null || true)"
            if [[ "${desc}" == *"arm64"* ]]; then
                if echo "${dis}" | grep -qiE '\b[xw]18\b'; then
                    echo "  [CRITICAL] Mach-O arm64 disassembly touches reserved platform register x18"
                    FAIL=1
                else
                    echo "  [OK] Mach-O arm64 disassembly does not touch x18"
                fi
            elif [[ "${desc}" == *"x86_64"* ]]; then
                if echo "${dis}" | grep -qiE '\b[yz]mm[0-9]+\b' && ! echo "${dis}" | grep -qi 'vzeroupper'; then
                    echo "  [CRITICAL] Mach-O x86_64 disassembly uses YMM/ZMM without vzeroupper"
                    FAIL=1
                else
                    echo "  [OK] Mach-O x86_64 AVX/vzeroupper check clean"
                fi
            fi
        fi
    fi

    if command -v nm >/dev/null 2>&1; then
        echo "  Exported globals:"
        nm -gU "${target}" 2>/dev/null | head -n 12 | sed 's/^/    /' || nm -g --defined-only "${target}" 2>/dev/null | head -n 12 | sed 's/^/    /' || true
    fi
}

for f in "$@"; do
    inspect_one "$f"
done

exit "${FAIL}"
