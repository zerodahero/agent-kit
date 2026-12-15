#!/usr/bin/env bash
# Every shipped skill is in the plugin's skills list, every list entry is a skill, and
# every skill directory, drafts included, has agents/openai.yaml with a display name and
# a short description under 60 characters. A skill with disable-model-invocation: true
# also turns off implicit invocation there. README.md's ## Index has a row for every
# plugin, skill, agent, output style, opencode agent, and the npm package. Reports every
# failure, then exits 1.
set -euo pipefail
cd "$(dirname "$0")/.."

manifest=.claude-plugin/plugin.json
failed=0

fail() {
  echo "error: $*" >&2
  failed=1
}

# The value of one key under interface: in an openai.yaml, without surrounding quotes.
field() {
  awk -v key="$2" '
    /^[^[:space:]#]/ { in_interface = ($0 ~ /^interface:[[:space:]]*$/); next }
    in_interface && $0 ~ "^[[:space:]]+" key ":" {
      sub("^[[:space:]]+" key ":[[:space:]]*", "")
      sub(/[[:space:]]+$/, "")
      if ($0 ~ /^".*"$/ || $0 ~ /^'\''.*'\''$/) $0 = substr($0, 2, length($0) - 2)
      print
      exit
    }
  ' "$1"
}

# Whether an openai.yaml turns off implicit invocation: a top-level policy: block with a
# direct child line `  allow_implicit_invocation: false`, unquoted. Codex reads this, not
# the SKILL.md frontmatter's disable-model-invocation.
implicit_off() {
  awk '
    /^[^[:space:]#]/ { in_policy = ($0 ~ /^policy:[[:space:]]*$/); next }
    in_policy && /^  allow_implicit_invocation: false[[:space:]]*$/ { found = 1 }
    END { exit !found }
  ' "$1"
}

# The skills list, as paths without the leading ./ or a trailing slash.
listed=$(node -p "require('./$manifest').skills.map(s => s.replace(/^\.\//, '').replace(/\/$/, '')).join('\n')")

while IFS= read -r entry; do
  [ -f "$entry/SKILL.md" ] \
    || fail "$manifest lists $entry, which has no SKILL.md. Remove the entry or add the skill."
done <<<"$listed"

while IFS= read -r skill_md; do
  dir=${skill_md%/SKILL.md}

  case $dir in
  skills/drafts/*) ;;
  *)
    grep -qxF "$dir" <<<"$listed" \
      || fail "$dir is not in the skills list of $manifest. Add \"./$dir\", or move the skill to skills/drafts/."
    ;;
  esac

  yaml=$dir/agents/openai.yaml
  if [ ! -f "$yaml" ]; then
    fail "$yaml is missing. Add it with interface.display_name and interface.short_description."
    continue
  fi

  [ -n "$(field "$yaml" display_name)" ] || fail "$yaml has no interface.display_name."

  short=$(field "$yaml" short_description)
  if [ -z "$short" ]; then
    fail "$yaml has no interface.short_description."
  elif [ "${#short}" -ge 60 ]; then
    fail "$yaml has a short_description of ${#short} characters. Shorten it to under 60."
  fi

  if grep -qx 'disable-model-invocation: true' "$skill_md" && ! implicit_off "$yaml"; then
    fail "$skill_md sets disable-model-invocation: true, but $yaml does not turn off implicit invocation. Add a top-level policy: block with the line '  allow_implicit_invocation: false'."
  fi
done < <(find skills -name SKILL.md | sort)

# The first cell of every table row under README.md's ## Index, up to the next ## heading.
index_names=$(awk '
  /^## / { in_index = ($0 == "## Index"); next }
  in_index && /^\|/ { split($0, cell, "|"); print cell[2] }
' README.md)

# Every name the index must hold, as "<name> <source path>" lines.
required=$(
  node -p "require('./.claude-plugin/marketplace.json').plugins.map(p => p.name + ' .claude-plugin/marketplace.json').join('\n')"
  while IFS= read -r entry; do echo "${entry##*/} $manifest"; done <<<"$listed"
  for file in agents/*.md output-styles/*.md opencode/agents/*.md; do
    name=${file##*/}
    echo "${name%.md} $file"
  done
  echo "$(node -p "require('./package.json').name") package.json"
)

while read -r name source; do
  grep -qF "\`$name\`" <<<"$index_names" \
    || fail "README.md ## Index has no row for $name ($source). Add one."
done <<<"$required"

exit "$failed"
