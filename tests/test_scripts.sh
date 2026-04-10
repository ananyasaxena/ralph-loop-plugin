#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN_ROOT="$REPO_ROOT/plugins/ralph-wiggum"
SETUP_SCRIPT="$PLUGIN_ROOT/scripts/setup-ralph-loop.sh"
CANCEL_SCRIPT="$PLUGIN_ROOT/scripts/cancel-ralph-loop.sh"
REPLAY_SCRIPT="$PLUGIN_ROOT/scripts/replay-stop-hook.sh"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  if [[ "$haystack" != *"$needle"* ]]; then
    fail "expected output to contain: $needle"
  fi
}

assert_not_contains() {
  local haystack="$1"
  local needle="$2"
  if [[ "$haystack" == *"$needle"* ]]; then
    fail "expected output not to contain: $needle"
  fi
}

assert_file_contains() {
  local file="$1"
  local needle="$2"
  if ! grep -Fq "$needle" "$file"; then
    fail "expected $file to contain: $needle"
  fi
}

run_setup() {
  local workdir="$1"
  shift
  (
    cd "$workdir"
    "$SETUP_SCRIPT" "$@"
  )
}

run_cancel() {
  local workdir="$1"
  (
    cd "$workdir"
    "$CANCEL_SCRIPT"
  )
}

run_replay() {
  local workdir="$1"
  local assistant_output="${2-}"
  (
    cd "$workdir"
    if [[ -n "$assistant_output" ]]; then
      printf "%s" "$assistant_output" | "$REPLAY_SCRIPT"
    else
      "$REPLAY_SCRIPT"
    fi
  )
}

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

workdir="$tmpdir/work"
mkdir -p "$workdir"

echo "1..9"

setup_output="$(run_setup "$workdir" --platform codex "Build a tiny API")"
state_file="$workdir/.ralph/loop-state.md"
[[ -f "$state_file" ]] || fail "state file was not created"
assert_contains "$setup_output" "Ralph loop activated"
assert_file_contains "$state_file" "iteration: 1"
assert_file_contains "$state_file" "max_iterations: 20"
assert_file_contains "$state_file" 'completion_promise: "COMPLETE"'
assert_file_contains "$state_file" 'platform: "codex"'
assert_file_contains "$state_file" "Build a tiny API"
echo "ok 1 - setup creates state with defaults"

if run_setup "$workdir" --platform codex >/dev/null 2>&1; then
  fail "setup without prompt should fail"
fi
echo "ok 2 - setup rejects empty prompts"

second_workdir="$tmpdir/work-invalid"
mkdir -p "$second_workdir"
if run_setup "$second_workdir" --max-iterations nope "Task" >/dev/null 2>&1; then
  fail "setup with invalid max_iterations should fail"
fi
echo "ok 3 - setup rejects invalid iteration count"

if run_setup "$workdir" --platform codex "Another task" >/dev/null 2>&1; then
  fail "setup should reject a second active loop"
fi
echo "ok 4 - setup rejects second active loop"

replay_output="$(run_replay "$workdir")"
assert_contains "$replay_output" "[Ralph loop iteration 2.]"
assert_contains "$replay_output" "Build a tiny API"
assert_file_contains "$state_file" "iteration: 2"
echo "ok 5 - replay increments iteration and replays prompt"

cancel_output="$(run_cancel "$workdir")"
assert_contains "$cancel_output" "Cancelled Ralph loop"
assert_file_contains "$state_file" "active: false"
echo "ok 6 - cancel marks loop inactive"

post_cancel_replay="$(run_replay "$workdir")"
[[ -z "$post_cancel_replay" ]] || fail "inactive loop should not replay"
echo "ok 7 - replay stops when inactive"

cap_workdir="$tmpdir/work-cap"
mkdir -p "$cap_workdir"
run_setup "$cap_workdir" --max-iterations 1 "Cap task" >/dev/null
cap_replay="$(run_replay "$cap_workdir")"
[[ -z "$cap_replay" ]] || fail "capped loop should not replay"
assert_file_contains "$cap_workdir/.ralph/loop-state.md" "active: false"
echo "ok 8 - replay stops at iteration cap"

promise_workdir="$tmpdir/work-promise"
mkdir -p "$promise_workdir"
run_setup "$promise_workdir" --completion-promise "SHIP IT" "Promise task" >/dev/null
plain_output="$(run_replay "$promise_workdir" "We should COMPLETE this soon.")"
assert_contains "$plain_output" "[Ralph loop iteration 2.]"
promise_output="$(run_replay "$promise_workdir" "<promise>SHIP IT</promise>")"
[[ -z "$promise_output" ]] || fail "exact promise should stop replay"
assert_file_contains "$promise_workdir/.ralph/loop-state.md" "active: false"
echo "ok 9 - replay requires exact promise token"
