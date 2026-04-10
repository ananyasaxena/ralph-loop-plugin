#!/usr/bin/env bash

set -euo pipefail

STATE_DIR=".ralph"
STATE_FILE="$STATE_DIR/loop-state.md"
DEFAULT_MAX_ITERATIONS=20
DEFAULT_COMPLETION_PROMISE="COMPLETE"

usage() {
  cat <<'EOF'
Ralph Loop

USAGE:
  setup-ralph-loop.sh [OPTIONS] PROMPT...

OPTIONS:
  --platform <claude|codex>       Platform writing the state file (default: codex)
  --max-iterations <n>            Positive integer iteration cap (default: 20)
  --completion-promise <text>     Exact promise text for <promise>TEXT</promise> (default: COMPLETE)
  -h, --help                      Show this help
EOF
}

now_utc() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

yaml_escape() {
  printf "%s" "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

frontmatter_value() {
  local key="$1"
  local file="$2"
  awk -v key="$key" '
    BEGIN { in_frontmatter = 0 }
    NR == 1 && $0 == "---" { in_frontmatter = 1; next }
    in_frontmatter && $0 == "---" { exit }
    in_frontmatter && index($0, key ":") == 1 {
      sub("^" key ":[[:space:]]*", "", $0)
      print
      exit
    }
  ' "$file"
}

strip_quotes() {
  local value="$1"
  value="${value#\"}"
  value="${value%\"}"
  printf "%s" "$value"
}

platform="codex"
max_iterations="$DEFAULT_MAX_ITERATIONS"
completion_promise="$DEFAULT_COMPLETION_PROMISE"
prompt_parts=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --platform)
      if [[ -z "${2:-}" ]]; then
        echo "Error: --platform requires claude or codex" >&2
        exit 1
      fi
      platform="$2"
      shift 2
      ;;
    --max-iterations)
      if [[ -z "${2:-}" ]]; then
        echo "Error: --max-iterations requires a positive integer" >&2
        exit 1
      fi
      max_iterations="$2"
      shift 2
      ;;
    --completion-promise)
      if [[ -z "${2:-}" ]]; then
        echo "Error: --completion-promise requires text" >&2
        exit 1
      fi
      completion_promise="$2"
      shift 2
      ;;
    --)
      shift
      while [[ $# -gt 0 ]]; do
        prompt_parts+=("$1")
        shift
      done
      ;;
    -*)
      echo "Error: unknown option $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      prompt_parts+=("$1")
      shift
      ;;
  esac
done

if [[ "$platform" != "claude" && "$platform" != "codex" ]]; then
  echo "Error: --platform must be claude or codex" >&2
  exit 1
fi

if ! [[ "$max_iterations" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: --max-iterations must be a positive integer" >&2
  exit 1
fi

if [[ ${#prompt_parts[@]} -eq 0 ]]; then
  echo "Error: Ralph needs a prompt to loop on" >&2
  usage >&2
  exit 1
fi

prompt="${prompt_parts[*]}"

if [[ -f "$STATE_FILE" ]]; then
  active="$(strip_quotes "$(frontmatter_value active "$STATE_FILE")")"
  if [[ "$active" == "true" ]]; then
    iteration="$(strip_quotes "$(frontmatter_value iteration "$STATE_FILE")")"
    echo "Error: an active Ralph loop already exists at $STATE_FILE (iteration ${iteration:-unknown})." >&2
    echo "Run /cancel-ralph or scripts/cancel-ralph-loop.sh before starting another loop." >&2
    exit 1
  fi
fi

mkdir -p "$STATE_DIR"
timestamp="$(now_utc)"
escaped_promise="$(yaml_escape "$completion_promise")"

{
  printf '%s\n' "---"
  printf 'active: true\n'
  printf 'iteration: 1\n'
  printf 'max_iterations: %s\n' "$max_iterations"
  printf 'completion_promise: "%s"\n' "$escaped_promise"
  printf 'started_at: "%s"\n' "$timestamp"
  printf 'updated_at: "%s"\n' "$timestamp"
  printf 'platform: "%s"\n' "$(yaml_escape "$platform")"
  printf '%s\n\n' "---"
  printf '%s\n' "$prompt"
} > "$STATE_FILE"

cat <<EOF
Ralph loop activated.

State file: $STATE_FILE
Platform: $platform
Iteration: 1
Max iterations: $max_iterations
Completion promise: <promise>$completion_promise</promise>

The loop may only stop early when the promise token is genuinely true.
EOF

printf '\n%s\n' "$prompt"

