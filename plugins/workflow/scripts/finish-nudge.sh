#!/usr/bin/env bash
# PostToolUse hook on ExitPlanMode: once the user approves a plan, tell the agent to run
# the finish skill when the implementation is done. Any internal failure exits 0 with no
# output.
set -uo pipefail

[ "${ZERODAHERO_FINISH_NUDGE:-on}" != "off" ] || exit 0

payload=$(cat)
cwd=$(jq -r '.cwd // empty' <<<"$payload" 2>/dev/null) || exit 0
[ -n "$cwd" ] || cwd=$PWD
root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || root=$cwd

context="The user approved this plan. When the implementation is done and its checks pass, invoke the zerodahero-skills:finish skill. It runs the code review, the glossary check, the test-plan decision, and the PR description draft, then hands off to the user once."
if [ -e "$root/.claude/plan/current.md" ]; then
  context="$context The approved plan is at .claude/plan/current.md."
fi

jq -n --arg context "$context" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: $context
  }
}'
exit 0
