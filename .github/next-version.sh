#!/usr/bin/env bash
# Prints the version the checked-out commit is released as, or nothing when
# there is nothing to release. Needs the full history with its tags.
#
#   next-version.sh <other commits: patch|none> <first version> <path>...
#
# Only commits that touch the paths count. Their messages decide the number:
# "feat!:" or "breaking:" raises the first, "feat:" the second, "fix:" the
# third. The first argument says what any other message does.
set -euo pipefail

other=$1 first=$2
shift 2

latest=$(git tag --list 'v*' --sort=-v:refname | sed -nE '/^v[0-9]+\.[0-9]+\.[0-9]+$/p' | sed -n 1p)
if [ -z "$latest" ]; then
  echo "$first"
  exit
fi

messages=$(git log --no-merges --full-history --format=%s "$latest..HEAD" -- "$@")
[ -n "$messages" ] || exit 0

has() { grep -qiE "$1" <<< "$messages"; }

IFS=. read -r major minor patch <<< "${latest#v}"
if has '^breaking(\([^)]*\))?!?:|^[a-z]+(\([^)]*\))?!:'; then
  echo "v$((major + 1)).0.0"
elif has '^feat(\([^)]*\))?:'; then
  echo "v$major.$((minor + 1)).0"
elif [ "$other" = patch ] || has '^fix(\([^)]*\))?:'; then
  echo "v$major.$minor.$((patch + 1))"
fi
