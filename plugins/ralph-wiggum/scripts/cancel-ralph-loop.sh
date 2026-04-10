#!/usr/bin/env bash

set -euo pipefail

STATE_FILE=".ralph/loop-state.md"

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

prompt_body() {
  local file="$1"
  awk '
    BEGIN { separators = 0 }
    $0 == "---" { separators++; next }
    separators >= 2 { print }
  ' "$file"
}

write_state() {
  local active="$1"
  local iteration="$2"
  local max_iterations="$3"
  local completion_promise="$4"
  local started_at="$5"
  local updated_at="$6"
  local platform="$7"
  local prompt="$8"

  {
    printf '%s\n' "---"
    printf 'active: %s\n' "$active"
    printf 'iteration: %s\n' "$iteration"
    printf 'max_iterations: %s\n' "$max_iterations"
    printf 'completion_promise: "%s"\n' "$(yaml_escape "$completion_promise")"
    printf 'started_at: "%s"\n' "$(yaml_escape "$started_at")"
    printf 'updated_at: "%s"\n' "$(yaml_escape "$updated_at")"
    printf 'platform: "%s"\n' "$(yaml_escape "$platform")"
    printf '%s\n\n' "---"
    printf '%s\n' "$prompt"
  } > "$STATE_FILE"
}

if [[ ! -f "$STATE_FILE" ]]; then
  echo "No active Ralph loop found."
  exit 0
fi

active="$(strip_quotes "$(frontmatter_value active "$STATE_FILE")")"
if [[ "$active" != "true" ]]; then
  echo "No active Ralph loop found."
  exit 0
fi

iteration="$(strip_quotes "$(frontmatter_value iteration "$STATE_FILE")")"
max_iterations="$(strip_quotes "$(frontmatter_value max_iterations "$STATE_FILE")")"
completion_promise="$(strip_quotes "$(frontmatter_value completion_promise "$STATE_FILE")")"
started_at="$(strip_quotes "$(frontmatter_value started_at "$STATE_FILE")")"
platform="$(strip_quotes "$(frontmatter_value platform "$STATE_FILE")")"
prompt="$(prompt_body "$STATE_FILE")"

write_state false "$iteration" "$max_iterations" "$completion_promise" "$started_at" "$(now_utc)" "$platform" "$prompt"

echo "Cancelled Ralph loop at iteration $iteration."
echo "State file: $STATE_FILE"

