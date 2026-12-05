#!/usr/bin/env bash
# shellcheck disable=SC2016,SC2034  # conditions are single-quoted on purpose: check() evals them
# Tests for install.sh. Runs it against stub `node`, `npx` and `claude`
# commands that only log how they were called, so nothing is installed.
#
#   bash tests/install.test.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER="$ROOT/install.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0

make_stubs() {
  local dir="$1" node_version="$2" with_claude="${3:-yes}"
  mkdir -p "$dir"
  cat >"$dir/node" <<EOF
#!/usr/bin/env bash
[ "\$1" = "--version" ] && echo "$node_version"
EOF
  cat >"$dir/npx" <<'EOF'
#!/usr/bin/env bash
echo "npx $*" >>"$CALLS"
EOF
  if [ "$with_claude" = "yes" ]; then
    cat >"$dir/claude" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = "--version" ]; then echo "2.1.337 (Claude Code)"; exit 0; fi
echo "claude $*" >>"$CALLS"
EOF
  fi
  chmod +x "$dir"/*
}

run_installer() {
  local stubs="$1"; shift
  CALLS="$WORK/calls.$RANDOM"
  : >"$CALLS"
  set +e
  OUT="$(env -i HOME="$WORK" CALLS="$CALLS" PATH="$stubs:/usr/bin:/bin" bash "$INSTALLER" "$@" </dev/null 2>&1)"
  CODE=$?
  set -e
}

check() {
  local name="$1" cond="$2"
  if eval "$cond"; then
    PASS=$((PASS + 1)); printf 'ok   %s\n' "$name"
  else
    FAIL=$((FAIL + 1)); printf 'FAIL %s\n     condition: %s\n' "$name" "$cond"
    printf '     output:\n%s\n' "$OUT" | sed 's/^/       /'
    printf '     calls:\n%s\n' "$(cat "$CALLS")" | sed 's/^/       /'
  fi
}

GOOD="$WORK/good"; make_stubs "$GOOD" "v22.11.0"
OLD="$WORK/old"; make_stubs "$OLD" "v18.16.1"
NOCLAUDE="$WORK/noclaude"; make_stubs "$NOCLAUDE" "v22.11.0" no

run_installer "$GOOD"
check "default exits 0" '[ "$CODE" -eq 0 ]'
check "default adds the marketplace" 'grep -qx "claude plugin marketplace add clipy-recorder/clipy" "$CALLS"'
check "default refreshes the marketplace" 'grep -qx "claude plugin marketplace update clipy" "$CALLS"'
check "default installs watch" 'grep -qx "claude plugin install watch@clipy" "$CALLS"'
check "default installs only watch" '[ "$(grep -c "plugin install" "$CALLS")" -eq 1 ]'
check "default needs no sign-in" '! grep -q "setup\|login" "$CALLS"'
check "default downloads no model" '! grep -q "models download" "$CALLS"'

for a in codex cursor windsurf opencode; do
  run_installer "$NOCLAUDE" --agent "$a"
  check "--agent $a works without Claude Code" '[ "$CODE" -eq 0 ]'
  check "--agent $a installs its skill" "grep -qx 'npx -y @clipy/cli@latest agents install $a' \"\$CALLS\""
done

run_installer "$NOCLAUDE" --agent=codex
check "--agent=codex form works" 'grep -qx "npx -y @clipy/cli@latest agents install codex" "$CALLS"'

run_installer "$GOOD" --local-files
check "--local-files downloads the model" 'grep -qx "npx -y @clipy/cli@latest models download english-fast" "$CALLS"'
check "--local-files installs the speech engine" 'grep -qx "npx -y @clipy/cli@latest speech install" "$CALLS"'

run_installer "$GOOD" --dry-run --local-files
check "--dry-run prints commands" 'grep -q "claude plugin install watch@clipy" <<<"$OUT"'
check "--dry-run runs nothing" '[ ! -s "$CALLS" ]'

run_installer "$GOOD" --agent gemini
check "--agent gemini points to the Gemini extension" '[ "$CODE" -eq 2 ] && grep -q "gemini-watch" <<<"$OUT"'

run_installer "$GOOD" --agent bogus
check "unknown agent exits 2" '[ "$CODE" -eq 2 ]'

run_installer "$GOOD" --agent
check "--agent without a name exits 2" '[ "$CODE" -eq 2 ]'

run_installer "$OLD"
check "old Node.js is refused" '[ "$CODE" -ne 0 ] && grep -q "18.17.0 or later" <<<"$OUT"'
check "old Node.js installs nothing" '[ ! -s "$CALLS" ]'

run_installer "$NOCLAUDE"
check "missing Claude Code is refused" '[ "$CODE" -ne 0 ] && grep -q "Claude Code was not found" <<<"$OUT"'

run_installer "$GOOD" --bogus
check "unknown flag exits 2" '[ "$CODE" -eq 2 ]'

run_installer "$GOOD" --help
check "--help exits 0 and shows usage" '[ "$CODE" -eq 0 ] && grep -q "Usage: install.sh" <<<"$OUT"'

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
