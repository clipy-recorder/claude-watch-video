#!/usr/bin/env bash
# Claude Watch Video: let Claude Code (or Codex, Cursor, Windsurf, OpenCode)
# watch YouTube videos, Loom links and local video files.
#
#   curl -fsSL https://raw.githubusercontent.com/clipy-recorder/claude-watch-video/main/install.sh | bash
#
# What it does (nothing else):
#   default        adds the Clipy plugin marketplace to Claude Code and installs
#                  the /watch plugin. No account, no sign-in.
#   --agent NAME   installs the Clipy skill for codex, cursor, windsurf or
#                  opencode instead (`npx @clipy/cli agents install NAME`).
#   --local-files  also downloads the on-device speech model (about 140 MB)
#                  so /watch can transcribe video files on your machine.
#
# Re-running is safe. Read this file before you pipe it to bash; it is short.

set -euo pipefail

CLI_PACKAGE="@clipy/cli@${CLIPY_CLI_VERSION:-latest}"
MARKETPLACE_REPO="clipy-recorder/clipy"
MARKETPLACE_NAME="clipy"
MIN_NODE="18.17.0"

AGENT="claude"
LOCAL_FILES=0
DRY_RUN=0

usage() {
  cat <<'EOF'
Claude Watch Video installer

Usage: install.sh [--agent NAME] [--local-files] [--dry-run] [--help]

  (no flags)     Install /watch in Claude Code. No account needed.
  --agent NAME   Install for another agent: codex, cursor, windsurf or opencode.
  --local-files  Also download the on-device speech model for local video files.
  --dry-run      Print the commands without running them.
  --help         Show this help.

Environment:
  CLIPY_CLI_VERSION  Version of @clipy/cli to run (default: latest).

Piping to bash? Pass flags after `bash -s --`, for example:
  curl -fsSL <url>/install.sh | bash -s -- --agent codex
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --agent)
      [ $# -ge 2 ] || { echo "--agent needs a name: codex, cursor, windsurf or opencode" >&2; exit 2; }
      AGENT="$2"; shift ;;
    --agent=*) AGENT="${1#--agent=}" ;;
    --local-files) LOCAL_FILES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

case "$AGENT" in
  claude | codex | cursor | windsurf | opencode) ;;
  gemini)
    echo "Gemini CLI has its own extension: https://github.com/clipy-recorder/clipy/tree/main/plugins/gemini-watch" >&2
    exit 2 ;;
  *) echo "Unknown agent: $AGENT (use claude, codex, cursor, windsurf or opencode)" >&2; exit 2 ;;
esac

if [ -t 1 ]; then
  BOLD=$'\033[1m'; DIM=$'\033[2m'; GREEN=$'\033[32m'; RED=$'\033[31m'; RESET=$'\033[0m'
else
  BOLD=""; DIM=""; GREEN=""; RED=""; RESET=""
fi

say()  { printf '%s\n' "$*"; }
step() { printf '\n%s==>%s %s%s%s\n' "$GREEN" "$RESET" "$BOLD" "$*" "$RESET"; }
die()  { printf '%sError:%s %s\n' "$RED" "$RESET" "$*" >&2; exit 1; }

run() {
  printf '%s$ %s%s\n' "$DIM" "$*" "$RESET"
  [ "$DRY_RUN" -eq 1 ] && return 0
  "$@"
}

# version_ge A B: true when version A >= version B (dotted numbers).
version_ge() {
  local IFS=.
  local -a a b
  read -r -a a <<<"${1#v}"
  read -r -a b <<<"${2#v}"
  local i
  for i in 0 1 2; do
    local x=${a[i]:-0} y=${b[i]:-0}
    x=${x%%[^0-9]*}; y=${y%%[^0-9]*}
    if ((10#${x:-0} > 10#${y:-0})); then return 0; fi
    if ((10#${x:-0} < 10#${y:-0})); then return 1; fi
  done
  return 0
}

say "${BOLD}Claude Watch Video${RESET} ${DIM}(powered by Clipy, https://github.com/clipy-recorder/clipy)${RESET}"

step "Checking your system"
command -v node >/dev/null 2>&1 \
  || die "Node.js $MIN_NODE or later is needed. Install it from https://nodejs.org, then run this again."
NODE_VERSION="$(node --version)"
version_ge "$NODE_VERSION" "$MIN_NODE" \
  || die "Node.js $MIN_NODE or later is needed; you have $NODE_VERSION. Update it from https://nodejs.org, then run this again."
say "Node.js: $NODE_VERSION"
command -v npx >/dev/null 2>&1 || die "npx was not found. It ships with Node.js; reinstall Node.js from https://nodejs.org."

if [ "$AGENT" = "claude" ]; then
  command -v claude >/dev/null 2>&1 \
    || die "Claude Code was not found on your PATH. Install it first (https://code.claude.com/docs/en/setup), or use --agent for another agent."
  say "Claude Code: $(claude --version 2>/dev/null | head -n 1)"

  step "Adding the Clipy plugin marketplace to Claude Code"
  run claude plugin marketplace add "$MARKETPLACE_REPO"
  run claude plugin marketplace update "$MARKETPLACE_NAME"

  step "Installing /watch"
  run claude plugin install "watch@$MARKETPLACE_NAME"
else
  step "Installing the Clipy skill for $AGENT"
  run npx -y "$CLI_PACKAGE" agents install "$AGENT"
fi

if [ "$LOCAL_FILES" -eq 1 ]; then
  step "Downloading the on-device speech model for local video files"
  run npx -y "$CLI_PACKAGE" models download english-fast
  run npx -y "$CLI_PACKAGE" speech install
fi

step "Done"
if [ "$AGENT" = "claude" ]; then
  cat <<EOF
Restart Claude Code, then try:
  ${BOLD}/watch https://www.youtube.com/watch?v=<id> what are the three main steps?${RESET}
  ${BOLD}/watch https://www.loom.com/share/<id> list every bug the speaker points out${RESET}
  ${BOLD}/watch ./demo.mov summarize this${RESET}
Or just paste a video link and ask. Claude picks the watch skill up by itself.
EOF
else
  cat <<EOF
Restart $AGENT, then paste a YouTube link, a Loom link or a video file path and ask about it,
for example: "watch https://www.youtube.com/watch?v=<id> and list the setup steps".
EOF
fi
cat <<EOF

Something not working? Run: npx -y $CLI_PACKAGE doctor --local
EOF
