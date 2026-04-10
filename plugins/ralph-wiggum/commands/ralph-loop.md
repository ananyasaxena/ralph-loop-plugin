---
description: "Start an enforced Ralph Wiggum loop in the current session"
argument-hint: "PROMPT [--max-iterations N] [--completion-promise TEXT]"
allowed-tools: ["Bash(${CLAUDE_PLUGIN_ROOT}/scripts/setup-ralph-loop.sh:*)"]
hide-from-slash-command-tool: "true"
---

# Ralph Loop

Run the shared setup script:

```!
"${CLAUDE_PLUGIN_ROOT}/scripts/setup-ralph-loop.sh" --platform claude $ARGUMENTS
```

Then work on the task immediately.

Critical rules:

- The loop state lives at `.ralph/loop-state.md`.
- The default safety cap is 20 iterations unless the user passes `--max-iterations`.
- The default completion promise is `COMPLETE` unless the user passes `--completion-promise`.
- Only output `<promise>TEXT</promise>` when the promise is genuinely true.
- Do not output a false promise to escape the loop.

