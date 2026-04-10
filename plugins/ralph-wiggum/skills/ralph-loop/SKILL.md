---
name: ralph-loop
description: Start an enforced Ralph Wiggum loop for iterative self-referential development. Use when the user asks to run a Ralph loop, start an iterative loop, keep working until a completion promise is true, or wants repeated autonomous iteration on a task.
---

# Ralph Loop

## Trigger

Use this skill when the user asks for a Ralph loop, Wiggum loop, iterative loop, autonomous loop, repeated self-improvement, or "keep going until complete" behavior.

## Contract

A Ralph loop repeats the same original prompt across turns. The agent sees the previous work in files and uses each iteration to verify, fix, and improve until a strict stop condition is reached.

This implementation is enforced by two stop conditions:

- Completion promise: the exact token `<promise>TEXT</promise>` may be emitted only when the promise is genuinely true.
- Iteration cap: the loop stops when `iteration` reaches `max_iterations`.

Default values:

- `max_iterations`: `20`
- `completion_promise`: `COMPLETE`

## State File

Always use the repo-local state file `.ralph/loop-state.md`. Do not use `.claude/`, `.cursor/`, or any other loop state path for this plugin.

The state file format is:

```markdown
---
active: true
iteration: 1
max_iterations: 20
completion_promise: "COMPLETE"
started_at: "YYYY-MM-DDTHH:MM:SSZ"
updated_at: "YYYY-MM-DDTHH:MM:SSZ"
platform: "codex"
---

<the original user prompt>
```

## Workflow

1. Determine the original task prompt, `max_iterations`, and `completion_promise`.
2. If plugin commands are available, prefer `/ralph-loop <prompt> --max-iterations N --completion-promise TEXT`.
3. If only this skill is installed, create `.ralph/loop-state.md` manually using the state format above.
4. Confirm the loop is active, including the promise token and iteration cap.
5. Begin work immediately.
6. On each follow-up message prefixed with `[Ralph loop iteration N.]`, continue working on the same original prompt.
7. If the promise is not yet true, do not emit the promise token.
8. If the task is genuinely complete, emit exactly `<promise>TEXT</promise>`.

## Guardrails

- Never lie with a completion promise to escape the loop.
- Always keep an iteration cap; use 20 when the user does not provide one.
- Do not start a second loop when `.ralph/loop-state.md` says `active: true`.
- If the user asks to cancel, mark `active: false` in `.ralph/loop-state.md` or run `/cancel-ralph` when available.
- If the cap is reached before completion, stop looping and summarize what remains blocked.

## Output

When starting, say the loop is active and include:

- the state path
- the current iteration
- the max iteration cap
- the exact promise token

Then start the task immediately.
