#!/usr/bin/env bash
# Releases both plugins and the opencode package in one run. It sets every manifest to
# the new version, prepends the git-cliff changelog entry, commits and tags the release
# on main, then pushes main and the tag when you confirm. The tag starts release.yml,
# which publishes the opencode plugin to npm and creates the GitHub release.
# Takes the version as 0.8.0, v0.8.0, or an old-style zerodahero-skills--v0.8.0.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() {
  echo "error: $*" >&2
  exit 1
}

version=${1:?usage: release.sh <version>}
version=${version#zerodahero-skills--}
version=${version#v}
tag="v$version"
package=$(node -p 'require("./package.json").name')

[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "$version is not a semver version like 0.8.0."

# The release commit goes on what main holds on GitHub.
[ "$(git branch --show-current)" = main ] || fail "check out main first."
[ -z "$(git status --porcelain)" ] || fail "the working tree has uncommitted changes."
git fetch --quiet origin main --tags
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] \
  || fail "main differs from origin/main. Run git pull --ff-only."

# A version ships once: no existing tag, local or remote, and nothing on npm.
if git rev-parse --quiet --verify "refs/tags/$tag" >/dev/null; then
  fail "tag $tag already exists."
fi
if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then
  fail "tag $tag already exists on origin."
fi
if npm view "$package@$version" version >/dev/null 2>&1; then
  fail "$package@$version is already on npm, and npm never republishes a version."
fi
grep -qF "## [$version]" CHANGELOG.md && fail "CHANGELOG.md already has a $version entry."

# release.yml takes the GitHub release notes from this version's entry. git-cliff writes
# none when the last tag has no commits after it, other than chore(release) ones.
git-cliff --unreleased --tag "$tag" 2>/dev/null | grep -qF "## [$version]" \
  || fail "no commits to release since the last tag."

manifests=(package.json .claude-plugin/plugin.json plugins/plan-capture/.claude-plugin/plugin.json)
for manifest in "${manifests[@]}"; do
  # Replace the first "version" value only, so the file keeps its layout. The JS template
  # literal is meant for node, not the shell.
  # shellcheck disable=SC2016
  VERSION=$version node -e '
    const fs = require("fs")
    const file = process.argv[1]
    const text = fs.readFileSync(file, "utf8")
    fs.writeFileSync(file, text.replace(/"version": "[^"]*"/, `"version": "${process.env.VERSION}"`))
  ' "$manifest"
done
scripts/check-versions.sh

git-cliff --unreleased --tag "$tag" --prepend CHANGELOG.md
rumdl fmt --quiet CHANGELOG.md

git --no-pager diff --stat
git add "${manifests[@]}" CHANGELOG.md
git commit --quiet -m "chore(release): $version"
git tag -a "$tag" -m "agent-kit $version"
echo "Committed and tagged $tag."

read -r -p "Push main and $tag to origin? [y/N] " answer
if [ "$answer" = y ]; then
  git push --atomic origin main "$tag"
  echo "Pushed $tag. Watch the publish with: gh run watch"
else
  echo "Not pushed. Push later with: git push --atomic origin main $tag"
  echo "Or undo it with: git tag -d $tag && git reset --hard HEAD~1"
fi
