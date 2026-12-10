#!/usr/bin/env bash
# install.sh: install the write-legible-c (C11 + Assembly Superpower) plugin,
# 5 skills, 2 agents, glob rules, and executable linters into Antigravity (agy)
# or any supported AI coding harness.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_DIR="${SCRIPT_DIR}/plugins/write-legible-c"
DRY_RUN=0

SKILLS=(
    write-legible-c
    write-legible-asm
    c-asm-simd
    c-asm-audit
    c-asm-embedded
)

AGENTS=(
    legible-c-asm.md
    c-asm-auditor.md
)

usage() {
    cat <<'EOF'
Usage: ./install.sh [--dry-run] <target> [project-dir]

Targets:
  agy                Validate, install & enable native plugin in Antigravity
  claude             Install all 5 skills + 2 agents into ~/.claude/
  grok               Install plugin via Grok Build CLI
  codex              Install all 5 skills into ~/.codex/skills/ and ~/.agents/skills/
  opencode           Install all 5 skills + 2 agents into ~/.config/opencode/
  cursor <dir>       Install .mdc glob rules + all 5 skills into <dir>
  windsurf <dir>     Install .windsurfrules + .agents/ bundle into <dir>
  project <dir>      Install universal .agents/{skills,agents,rules,scripts} into <dir>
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

install_skills_into() {
    local dst_root="$1"
    for sk in "${SKILLS[@]}"; do
        copy_dir "${PLUGIN_DIR}/skills/${sk}" "${dst_root}/${sk}"
    done
}

install_agents_into() {
    local dst_root="$1"
    run_cmd mkdir -p "${dst_root}"
    for ag in "${AGENTS[@]}"; do
        run_cmd cp "${PLUGIN_DIR}/agents/${ag}" "${dst_root}/${ag}"
    done
}

install_agy() {
    if ! command -v agy >/dev/null 2>&1; then
        echo "error: agy CLI not found in PATH" >&2
        exit 1
    fi
    run_cmd agy plugin validate --strict "${PLUGIN_DIR}"
    run_cmd agy plugin install "${PLUGIN_DIR}"
    run_cmd agy plugin enable write-legible-c
    echo "Installed write-legible-c v3.0.0 plugin for Antigravity."
    echo "  Agents : agy --agent legible-c-asm | agy --agent c-asm-auditor"
    echo "  Skills : /write-legible-c /write-legible-asm /c-asm-simd /c-asm-audit /c-asm-embedded"
}

install_claude() {
    install_skills_into "${HOME}/.claude/skills"
    install_agents_into "${HOME}/.claude/agents"
    echo "Installed 5 skills and 2 agents to ~/.claude/."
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
        install_skills_into "${base}"
    done
    echo "Installed 5 skills to ~/.codex/skills/ and ~/.agents/skills/."
}

install_opencode() {
    install_skills_into "${HOME}/.config/opencode/skills"
    install_agents_into "${HOME}/.config/opencode/agent"
    echo "Installed 5 skills and 2 agents to ~/.config/opencode/."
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
    install_skills_into "${dir}/.agents/skills"
    echo "Installed Cursor .mdc rules and 5 skills into ${dir}."
}

install_windsurf() {
    local dir="${1:-}"
    if [[ -z "${dir}" ]]; then
        echo "error: windsurf target requires <project-dir>" >&2
        exit 1
    fi
    install_project "${dir}"
    run_cmd mkdir -p "${dir}/.windsurf/rules"
    run_cmd cp "${PLUGIN_DIR}/rules/c-legibility.md" "${dir}/.windsurf/rules/c-legibility.md"
    run_cmd cp "${PLUGIN_DIR}/rules/asm-legibility.md" "${dir}/.windsurf/rules/asm-legibility.md"
    echo "Installed Windsurf rules and .agents/ bundle into ${dir}."
}

install_project() {
    local dir="${1:-}"
    if [[ -z "${dir}" ]]; then
        echo "error: project target requires <project-dir>" >&2
        exit 1
    fi
    install_skills_into "${dir}/.agents/skills"
    install_agents_into "${dir}/.agents/agents"
    run_cmd mkdir -p "${dir}/.agents/rules"
    run_cmd cp "${PLUGIN_DIR}/rules/c-legibility.md" "${dir}/.agents/rules/c-legibility.md"
    run_cmd cp "${PLUGIN_DIR}/rules/asm-legibility.md" "${dir}/.agents/rules/asm-legibility.md"
    copy_dir "${PLUGIN_DIR}/scripts" "${dir}/.agents/scripts"
    echo "Installed universal .agents/ bundle (5 skills, 2 agents, 2 rules, 3 linters) into ${dir}."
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
    windsurf)  install_windsurf "${1:-}" ;;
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
