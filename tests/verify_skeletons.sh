#!/usr/bin/env bash
# verify_skeletons.sh: extract the normative C/Assembly skeletons from
# asm-standard.md, assemble/compile them under strict C11 warnings, and verify
# differential parity against a conforming C11 reference oracle.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ASM_STD="${REPO_ROOT}/plugins/write-legible-c/skills/write-legible-asm/references/asm-standard.md"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

if command -v agy >/dev/null 2>&1; then
    echo "==> Validating Antigravity plugin strictly..."
    agy plugin validate --strict "${REPO_ROOT}/plugins/write-legible-c"
fi

echo "==> Extracting skeletons from asm-standard.md..."
python3 - "${ASM_STD}" "${TMP_DIR}" <<'PY'
import re, sys
from pathlib import Path

text = Path(sys.argv[1]).read_text(encoding="utf-8")
out = Path(sys.argv[2])

blocks = re.findall(r"```(c|asm)\n(.*?)```", text, re.S)
extracted = {}
for lang, code in blocks:
    first = code.splitlines()[0] if code.splitlines() else ""
    if "vec.h" in first:
        extracted["vec.h"] = code
    elif "vec_dot_x86_64.S" in code[:200]:
        extracted["vec_dot_x86_64.S"] = code
    elif "vec_dot_aarch64.S" in code[:200]:
        extracted["vec_dot_aarch64.S"] = code
    elif "ascii_upper_x86_64.S" in code[:200]:
        extracted["ascii_upper_x86_64.S"] = code

for name in ("vec.h", "vec_dot_x86_64.S", "vec_dot_aarch64.S", "ascii_upper_x86_64.S"):
    if name not in extracted:
        raise SystemExit(f"missing skeleton: {name}")
    (out / name).write_text(extracted[name], encoding="utf-8")
(out / "ascii.h").write_text("#define ASCII_OK 0\n#define ASCII_ERR_ARG -1\n", encoding="utf-8")
print("Extracted:", ", ".join(sorted(extracted)))
PY

ARCH="$(uname -m)"
if [[ "${ARCH}" == "arm64" || "${ARCH}" == "aarch64" ]]; then
    ASM_FILE="${TMP_DIR}/vec_dot_aarch64.S"
    ASM_FN="vec_dot_f32_neon"
    EXTRA_FLAGS=()
elif [[ "${ARCH}" == "x86_64" ]]; then
    ASM_FILE="${TMP_DIR}/vec_dot_x86_64.S"
    ASM_FN="vec_dot_f32_avx2"
    EXTRA_FLAGS=(-mavx2 -mfma)
else
    echo "Skipping native assembly run on unsupported host arch: ${ARCH}"
    exit 0
fi

cat > "${TMP_DIR}/test_vec.c" <<EOF
/* test_vec.c: conforming C11 oracle and differential harness for ${ASM_FN}. */

#include <assert.h>
#include <math.h>
#include <stddef.h>
#include <stdio.h>

#include "vec.h"

enum {
    TEST_MAX_ELEMS = 33,
    TEST_CASE_COUNT = 8
};

static const float TEST_EPSILON = 1e-4f;

/* Validates dot-product pointers. Fails with VEC_STATUS_ERR_ARG. */
static vec_status_t vec_validate_args(const float *out_sum, const float *a,
                                      const float *b);

/* Reference scalar dot product. Pure. */
static float vec_dot_scalar(const float *a, const float *b, size_t count);

/* Asserts NULL argument guards on target kernel. */
static void test_null_guards(void);

/* Asserts differential parity for one length and slice offset. */
static void test_case_parity(const float *a, const float *b, size_t count);

vec_status_t vec_dot_f32_ref(float *out_sum, const float *a,
                             const float *b, size_t count)
{
    vec_status_t status = vec_validate_args(out_sum, a, b);
    if (status != VEC_STATUS_OK)
        return status;

    *out_sum = vec_dot_scalar(a, b, count);
    return VEC_STATUS_OK;
}

static vec_status_t vec_validate_args(const float *out_sum, const float *a,
                                      const float *b)
{
    if (out_sum == NULL)
        return VEC_STATUS_ERR_ARG;
    if (a == NULL)
        return VEC_STATUS_ERR_ARG;
    if (b == NULL)
        return VEC_STATUS_ERR_ARG;
    return VEC_STATUS_OK;
}

static float vec_dot_scalar(const float *a, const float *b, size_t count)
{
    assert(a != NULL);
    assert(b != NULL);
    float acc = 0.0f;
    for (size_t i = 0; i < count; i++) {
        acc += a[i] * b[i];
    }
    return acc;
}

static void test_null_guards(void)
{
    float dummy = 0.0f;
    float out = 0.0f;
    assert(${ASM_FN}(NULL, &dummy, &dummy, 1) == VEC_STATUS_ERR_ARG);
    assert(${ASM_FN}(&out, NULL, &dummy, 1) == VEC_STATUS_ERR_ARG);
    assert(${ASM_FN}(&out, &dummy, NULL, 1) == VEC_STATUS_ERR_ARG);
}

static void test_case_parity(const float *a, const float *b, size_t count)
{
    float ref_sum = -1.0f;
    float asm_sum = -2.0f;
    assert(vec_dot_f32_ref(&ref_sum, a, b, count) == VEC_STATUS_OK);
    assert(${ASM_FN}(&asm_sum, a, b, count) == VEC_STATUS_OK);
    assert(fabsf(ref_sum - asm_sum) <= TEST_EPSILON);
}

int main(void)
{
    static const size_t lengths[TEST_CASE_COUNT] = {0, 1, 3, 4, 5, 8, 13, 31};
    float a[TEST_MAX_ELEMS] = {0};
    float b[TEST_MAX_ELEMS] = {0};

    for (size_t i = 0; i < TEST_MAX_ELEMS; i++) {
        a[i] = (float)(i + 1) * 0.5f;
        b[i] = (float)(TEST_MAX_ELEMS - i) * 0.25f;
    }

    test_null_guards();

    for (size_t idx = 0; idx < TEST_CASE_COUNT; idx++) {
        test_case_parity(a, b, lengths[idx]);
        if (lengths[idx] + 1 <= TEST_MAX_ELEMS) {
            /* Unaligned pointer offset test */
            test_case_parity(a + 1, b + 1, lengths[idx]);
        }
    }

    printf("PASS: ${ASM_FN} matched vec_dot_f32_ref across all edge/tail/unaligned cases.\n");
    return 0;
}
EOF

echo "==> Compiling C11 oracle + assembling ${ASM_FILE##*/} on ${ARCH}..."
cc -std=c11 -Wall -Wextra -Werror -Wconversion -Wshadow -O2 \
    -I"${TMP_DIR}" ${EXTRA_FLAGS[@]+"${EXTRA_FLAGS[@]}"} \
    "${TMP_DIR}/test_vec.c" "${ASM_FILE}" -lm -o "${TMP_DIR}/test_vec"

echo "==> Running differential test..."
"${TMP_DIR}/test_vec"

# On macOS, Apple clang also ships the x86_64 assembler — syntax/assemble-check x86_64 too!
if [[ "$(uname -s)" == "Darwin" && "${ARCH}" == "arm64" ]]; then
    echo "==> Cross-assembling x86_64 skeletons via Apple clang -arch x86_64..."
    cc -arch x86_64 -mavx2 -mfma -I"${TMP_DIR}" -c "${TMP_DIR}/vec_dot_x86_64.S" -o "${TMP_DIR}/vec_dot_x86_64.o"
    cc -arch x86_64 -I"${TMP_DIR}" -c "${TMP_DIR}/ascii_upper_x86_64.S" -o "${TMP_DIR}/ascii_upper_x86_64.o"
    echo "PASS: vec_dot_x86_64.S and ascii_upper_x86_64.S assembled cleanly for x86_64."
fi
