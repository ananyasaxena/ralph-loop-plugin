# Ralph Wiggum Cross-Agent Plugin

Minimal Ralph loop packaging for Claude and Codex.

Ralph is an iterative agent workflow: give the agent one prompt, let it work, then feed the same prompt back on each stop so it can inspect its own files, test results, and partial progress. This repo packages that idea with a shared state file, shared shell scripts, Claude plugin metadata, and Codex skill/plugin metadata.

## What This Adds

Existing Ralph-style solutions are usually one of three things:

- A shell loop that repeatedly invokes an agent from outside the session.
- A Claude-only plugin that uses Claude Code commands and stop hooks.
- A Codex skill that explains the workflow but does not provide a cross-agent repo layout.

This repo keeps the core behavior shared:

- One repo for both Claude and Codex.
- One state path: `.ralph/loop-state.md`.
- One command contract: `/ralph-loop` and `/cancel-ralph`.
- One safety contract: an exact completion promise plus a max iteration cap.
- One dependency model: shell only, no Node, Python, or MCP server.

## Install From GitHub

### Claude Code

Claude gets the native plugin marketplace flow:

```bash
/plugin marketplace add ananyasaxena/ralph-loop-plugin
/plugin install ralph-wiggum@ralph-loop-plugin
```

Restart Claude Code after installing. The plugin exposes:

```bash
/ralph-loop "Build a todo API with tests" --max-iterations 20 --completion-promise COMPLETE
/cancel-ralph
```

### Codex Skill Install

Codex has a reliable GitHub skill install path today. In Codex, use the skill installer with the skill directory URL:

```text
$skill-installer install https://github.com/ananyasaxena/ralph-loop-plugin/tree/main/plugins/ralph-wiggum/skills/ralph-loop
```

Restart Codex after installing. Then use natural language:

```text
Start a Ralph loop for: build a todo API with tests. Use max 20 iterations and completion promise COMPLETE.
```

The skill install is intentionally self-contained. It teaches the shared `.ralph/loop-state.md` contract even when the command and hook scripts are not installed.

### Codex Local Plugin Testing

This repo also includes a Codex plugin bundle at:

```text
plugins/ralph-wiggum/
```

The plugin root is the directory containing `.codex-plugin/plugin.json`. Link or copy that directory into the local plugin source directory used by your Codex build or plugin-development setup, then restart Codex. Codex public plugin distribution is still less uniform than Claude's marketplace flow, so the GitHub skill install above is the supported Codex v1 path.

## Usage

Start a loop:

```bash
/ralph-loop "Fix the flaky auth tests and document the root cause" --max-iterations 10 --completion-promise "AUTH FIXED"
```

The setup script writes `.ralph/loop-state.md`, echoes the prompt, and records the exact promise token:

```text
<promise>AUTH FIXED</promise>
```

The agent may only output that token when it is completely true. Normal prose like "this is complete" or "AUTH FIXED soon" does not stop the loop.

Cancel a loop:

```bash
/cancel-ralph
```

Or run the script directly from a plugin checkout:

```bash
plugins/ralph-wiggum/scripts/cancel-ralph-loop.sh
```

## State File

The shared state file is always:

```text
.ralph/loop-state.md
```

Format:

```markdown
---
active: true
iteration: 1
max_iterations: 20
completion_promise: "COMPLETE"
started_at: "2026-04-09T00:00:00Z"
updated_at: "2026-04-09T00:00:00Z"
platform: "claude"
---

Build a todo API with tests.
```

The prompt body is the original task. Replay turns should feed that same prompt back, prefixed with the current iteration:

```text
[Ralph loop iteration 2.]

Build a todo API with tests.
```

## Safety Rules

- Always keep a max iteration cap. The default is `20`.
- Always keep a completion promise. The default is `COMPLETE`.
- Only the exact token `<promise>TEXT</promise>` ends the loop early.
- Do not start a second loop while `.ralph/loop-state.md` has `active: true`.
- Use `/cancel-ralph` when the operator wants to stop manually.

## Repository Layout

```text
.claude-plugin/marketplace.json
plugins/ralph-wiggum/.claude-plugin/plugin.json
plugins/ralph-wiggum/.codex-plugin/plugin.json
plugins/ralph-wiggum/hooks.json
plugins/ralph-wiggum/commands/ralph-loop.md
plugins/ralph-wiggum/commands/cancel-ralph.md
plugins/ralph-wiggum/skills/ralph-loop/SKILL.md
plugins/ralph-wiggum/scripts/setup-ralph-loop.sh
plugins/ralph-wiggum/scripts/cancel-ralph-loop.sh
plugins/ralph-wiggum/scripts/replay-stop-hook.sh
tests/test_scripts.sh
```

## Development

Run the local verification script:

```bash
bash tests/test_scripts.sh
```

Validate JSON manifests:

```bash
python3 -m json.tool .claude-plugin/marketplace.json >/dev/null
python3 -m json.tool plugins/ralph-wiggum/.claude-plugin/plugin.json >/dev/null
python3 -m json.tool plugins/ralph-wiggum/.codex-plugin/plugin.json >/dev/null
python3 -m json.tool plugins/ralph-wiggum/hooks.json >/dev/null
```

## Repository

GitHub: https://github.com/ananyasaxena/ralph-loop-plugin
