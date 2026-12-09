#!/usr/bin/env bash
# install.sh: install the write-legible-c (C11 + Assembly) plugin, skills,
# rules, and custom agent into Antigravity (agy) or any supported AI harness.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_DIR="${SCRIPT_DIR}/plugins/write-legible-c"
DRY_RUN=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [--dry-run] <target> [project-dir]

Targets:
  agy                Install & enable native plugin in Antigravity (CLI/App/IDE)
  claude             Install skills + agent into ~/.claude/
  grok               Install plugin via Grok Build CLI
  codex              Install skills into ~/.codex/skills/ and ~/.agents/skills/
  opencode           Install skills + agent into ~/.config/opencode/
  cursor <dir>       Install .mdc glob rules + skills into <dir>/.cursor/
  project <dir>      Install .agents/{skills,agents,rules} into <dir>
  all-local          Install for every detected local harness (agy, claude, codex, opencode)

Options:
  --dry-run          Print actions without writing files
  -h, --help         Show this help
EOF
}

run_cmd() {
    if [[ "${DRY_RUN}" -eq 1 ]]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

copy_dir() {
    local src="$1"
    local dst="$2"
    run_cmd mkdir -p "$(dirname "${dst}")"
    run_cmd rm -rf "${dst}"
    run_cmd cp -R "${src}" "${dst}"
}

install_agy() {
    if ! command -v agy >/dev/null 2>&1; then
        echo "error: agy CLI not found in PATH" >&2
        exit 1
    fi
    run_cmd agy plugin validate --strict "${PLUGIN_DIR}"
    run_cmd agy plugin install "${PLUGIN_DIR}"
    run_cmd agy plugin enable write-legible-c
    echo "Installed write-legible-c plugin for Antigravity."
    echo "  Agent  : agy --agent legible-c-asm   (or /agents)"
    echo "  Skills : /write-legible-c  /write-legible-asm"
}

install_claude() {
    copy_dir "${PLUGIN_DIR}/skills/write-legible-c" "${HOME}/.claude/skills/write-legible-c"
    copy_dir "${PLUGIN_DIR}/skills/write-legible-asm" "${HOME}/.claude/skills/write-legible-asm"
    run_cmd mkdir -p "${HOME}/.claude/agents"
    run_cmd cp "${PLUGIN_DIR}/agents/legible-c-asm.md" "${HOME}/.claude/agents/legible-c-asm.md"
    echo "Installed skills and agent to ~/.claude/."
}

install_grok() {
    if ! command -v grok >/dev/null 2>&1; then
        echo "error: grok CLI not found in PATH" >&2
        exit 1
    fi
    run_cmd grok plugin marketplace add "${SCRIPT_DIR}"
    run_cmd grok plugin install write-legible-c --trust
    run_cmd grok plugin enable write-legible-c
    echo "Installed write-legible-c plugin for Grok Build."
}

install_codex() {
    for base in "${HOME}/.codex/skills" "${HOME}/.agents/skills"; do
        copy_dir "${PLUGIN_DIR}/skills/write-legible-c" "${base}/write-legible-c"
        copy_dir "${PLUGIN_DIR}/skills/write-legible-asm" "${base}/write-legible-asm"
    done
    echo "Installed skills to ~/.codex/skills/ and ~/.agents/skills/."
}

install_opencode() {
    copy_dir "${PLUGIN_DIR}/skills/write-legible-c" "${HOME}/.config/opencode/skills/write-legible-c"
    copy_dir "${PLUGIN_DIR}/skills/write-legible-asm" "${HOME}/.config/opencode/skills/write-legible-asm"
    run_cmd mkdir -p "${HOME}/.config/opencode/agent"
    run_cmd cp "${PLUGIN_DIR}/agents/legible-c-asm.md" "${HOME}/.config/opencode/agent/legible-c-asm.md"
    echo "Installed skills and agent to ~/.config/opencode/."
}

install_cursor() {
    local dir="${1:-}"
    if [[ -z "${dir}" ]]; then
        echo "error: cursor target requires <project-dir>" >&2
        exit 1
    fi
    run_cmd mkdir -p "${dir}/.cursor/rules"
    for rule in c-legibility asm-legibility; do
        run_cmd cp "${PLUGIN_DIR}/rules/${rule}.md" "${dir}/.cursor/rules/${rule}.mdc"
    done
    copy_dir "${PLUGIN_DIR}/skills/write-legible-c" "${dir}/.agents/skills/write-legible-c"
    copy_dir "${PLUGIN_DIR}/skills/write-legible-asm" "${dir}/.agents/skills/write-legible-asm"
    echo "Installed Cursor .mdc rules and .agents/skills into ${dir}."
}

install_project() {
    local dir="${1:-}"
    if [[ -z "${dir}" ]]; then
        echo "error: project target requires <project-dir>" >&2
        exit 1
    fi
    copy_dir "${PLUGIN_DIR}/skills/write-legible-c" "${dir}/.agents/skills/write-legible-c"
    copy_dir "${PLUGIN_DIR}/skills/write-legible-asm" "${dir}/.agents/skills/write-legible-asm"
    run_cmd mkdir -p "${dir}/.agents/agents" "${dir}/.agents/rules"
    run_cmd cp "${PLUGIN_DIR}/agents/legible-c-asm.md" "${dir}/.agents/agents/legible-c-asm.md"
    run_cmd cp "${PLUGIN_DIR}/rules/c-legibility.md" "${dir}/.agents/rules/c-legibility.md"
    run_cmd cp "${PLUGIN_DIR}/rules/asm-legibility.md" "${dir}/.agents/rules/asm-legibility.md"
    echo "Installed universal .agents/ bundle into ${dir}."
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            break
            ;;
    esac
done

TARGET="${1:-}"
shift || true

case "${TARGET}" in
    agy)       install_agy ;;
    claude)    install_claude ;;
    grok)      install_grok ;;
    codex)     install_codex ;;
    opencode)  install_opencode ;;
    cursor)    install_cursor "${1:-}" ;;
    project)   install_project "${1:-}" ;;
    all-local)
        command -v agy >/dev/null 2>&1 && install_agy || true
        [[ -d "${HOME}/.claude" ]] && install_claude || true
        [[ -d "${HOME}/.codex" || -d "${HOME}/.agents" ]] && install_codex || true
        [[ -d "${HOME}/.config/opencode" ]] && install_opencode || true
        ;;
    *)
        usage >&2
        exit 1
        ;;
esac
