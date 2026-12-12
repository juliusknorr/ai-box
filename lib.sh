#!/usr/bin/env bash
# Shared runner: ai_box_run <tool> [args...]
set -euo pipefail

AIBOX_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
AIBOX_DATA="${AIBOX_DATA:-${XDG_DATA_HOME:-$HOME/.local/share}/ai-box}"

ai_box_build() {
  local tool="$1"; shift
  docker build --target "$tool" -t "ai-box/$tool" "$@" "$AIBOX_DIR"
}

ai_box_run() {
  local tool="$1"; shift
  local image="ai-box/$tool"
  docker image inspect "$image" >/dev/null 2>&1 || ai_box_build "$tool"

  # Persistent, per-tool home (config, auth tokens, sessions). Nothing else of $HOME is visible.
  local home="$AIBOX_DATA/$tool"
  mkdir -p "$home"

  local workdir; workdir="$(pwd -P)"
  local args=(
    --rm
    --name "ai-box-$tool-$$"
    --user "$(id -u):$(id -g)"
    --cap-drop ALL --security-opt no-new-privileges
    -e HOME=/home/agent -e TERM="${TERM:-xterm-256color}" -e COLORTERM="${COLORTERM:-}"
    -v "$home:/home/agent"
    -v "$workdir:$workdir"   # same path inside, so paths in output match the host
    -w "$workdir"
  )

  # Inside a git repo: also mount the repo root, and the shared .git dir when it lives
  # elsewhere (git worktrees, e.g. T3 Code threads), so git works in the container.
  local top common
  if top="$(git -C "$workdir" rev-parse --show-toplevel 2>/dev/null)"; then
    common="$(git -C "$workdir" rev-parse --path-format=absolute --git-common-dir)"
    [[ "$top" != "$workdir" ]] && args+=(-v "$top:$top")
    case "$common/" in "$top"/*) ;; *) args+=(-v "$common:$common") ;; esac
  fi
  [[ -t 0 && -t 1 ]] && args+=(-it) || args+=(-i)

  # Forward API keys only if they're set on the host.
  local v
  for v in ANTHROPIC_API_KEY OPENAI_API_KEY GEMINI_API_KEY GOOGLE_API_KEY \
           OPENROUTER_API_KEY GROQ_API_KEY MISTRAL_API_KEY XAI_API_KEY DEEPSEEK_API_KEY; do
    [[ -n "${!v:-}" ]] && args+=(-e "$v")
  done

  # AIBOX_NET=host is useful for OAuth logins whose callback listens on localhost.
  [[ -n "${AIBOX_NET:-}" ]] && args+=(--network "$AIBOX_NET")
  # Extra docker flags, e.g. AIBOX_DOCKER_ARGS="-v $HOME/other:/other:ro"
  # shellcheck disable=SC2206
  [[ -n "${AIBOX_DOCKER_ARGS:-}" ]] && args+=($AIBOX_DOCKER_ARGS)

  exec docker run "${args[@]}" "$image" "$@"
}
