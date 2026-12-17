---
type: tool_used
tool: Skill
input_match: '"skill"\s*:\s*"(?:[\w-]+:)?pr-comments"'
min: 0
max: 0
---

pr-comments sets disable-model-invocation, so only the user can start it, even when
asked to go through PR comments.
