#!/bin/bash
# PreToolUse on Bash, Read, Grep and Glob: deny a call that names harness-evals' held-out tasks.
# The permissions.deny rule on tasks/held-out/ stops only the file tools, not a Bash `cat`.
# This catches accidents; a path built at run time or a recursive grep from the repo root gets past it.

input=$(cat)
cwd=$(jq -r '.cwd // empty' <<<"$input")
# Every string in the tool input: command, file_path, path, pattern, glob.
text=$(jq -r '[.tool_input | .. | strings] | join(" ")' <<<"$input")

case "$text" in *held-out*) ;; *) exit 0 ;; esac
case "$cwd/ $text" in
  */harness-evals/* | *harness-evals*) ;;
  *) exit 0 ;;
esac

jq -n '{hookSpecificOutput: {
  hookEventName: "PreToolUse",
  permissionDecision: "deny",
  permissionDecisionReason: "harness-evals held-out tasks are off limits to every session, so they can still give a fair verdict. Use tasks/dev/ instead."
}}'
exit 0
