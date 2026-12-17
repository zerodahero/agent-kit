#!/usr/bin/env bash
# PreToolUse hook on ExitPlanMode. First the plan gate: deny a plan that has neither a
# closed plan-review ledger nor a "Plan review: skipped — <reason>" line. Then copy the
# plan into <repo>/.claude/plan/NNN.md and current.md. A denied plan is not copied.
# Any internal failure exits 0 with no output, so a broken hook never blocks a plan.
set -uo pipefail

payload=$(cat)
plan=$(jq -r '.tool_input.plan // empty' <<<"$payload" 2>/dev/null) || exit 0
[ -n "$plan" ] || exit 0

# The ledger's header line sits under "## Review ledger"; LEDGER-FORMAT.md in the
# plan-review skill defines its statuses. converged and escalated close a review.
gate_passes() {
  grep -Eq '^Plan review: skipped [—-]+ .+' <<<"$plan" && return 0
  awk '
    /^## Review ledger[[:space:]]*$/ { inside = 1; next }
    inside && /^## / { exit }
    inside && /Status: (converged|escalated)([[:space:]]|$)/ { found = 1; exit }
    END { exit !found }
  ' <<<"$plan"
}

if [ "${ZERODAHERO_PLAN_GATE:-on}" != "off" ] && ! gate_passes; then
  reason='Plan gate: this plan has no closed plan review. Do one of these, then call ExitPlanMode again:
- Run the plan-review skill until the ledger status is converged or escalated.
- When the plan settles no architecture, data model, external contract, or scope boundary, add a line at the end: "Plan review: skipped — <reason>".'
  jq -n --arg reason "$reason" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
fi

cwd=$(jq -r '.cwd // empty' <<<"$payload")
[ -n "$cwd" ] || cwd=$PWD
root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || root=$cwd
dir="$root/.claude/plan"
mkdir -p "$dir" || exit 0
[ -e "$dir/.gitignore" ] || printf '*\n' >"$dir/.gitignore"

# Highest existing number plus one, so a deleted file never causes an overwrite.
last=0
for f in "$dir"/[0-9][0-9][0-9].md; do
  [ -e "$f" ] || continue
  n=$(basename "$f" .md)
  n=$((10#$n))
  [ "$n" -gt "$last" ] && last=$n
done
file=$(printf '%s/%03d.md' "$dir" $((last + 1)))

printf '%s\n' "$plan" >"$file" && cp "$file" "$dir/current.md"
exit 0
