#!/bin/bash
# Merges the current branch into main through a pull request, after testing it together with the latest main:
#   scripts/merge.sh "<title>" <file with the description>
# Two changes that each work alone can still break main together, such as when both add the same method.
set -euo pipefail
cd "$(dirname "$0")/.."
title=${1:?usage: scripts/merge.sh "<title>" <description file>}; body=$(realpath "${2:?Name the file with the description}")
branch=$(git branch --show-current); repo=$(git remote get-url origin | sed -E 's#^.*[/:]([^/]+/[^/]+)$#\1#; s#\.git$##')
stop() { echo "Not merged: $*" >&2; exit 1; }
[ -s "$body" ] || stop "$body is empty"
[ -n "$branch" ] && [ "$branch" != main ] || stop "switch to a branch of your own first"
[ -z "$(git status --porcelain)" ] || stop "commit your changes first"

# Which parts these files belong to. Folders that are built into one module count as one part.
parts() {
  while read -r file; do
    case $file in
      *.md|test-apps/*|viewer/test/*|LICENSE*|THIRD_PARTY*) ;;
      uikit/*|uikit-bridge/*) echo uikit ;;
      rendering/*|objc-frameworks/*) echo rendering ;;
      scripts/*|tapsim|install.sh|contracts/*) echo setup ;;
      *) echo "${file%%/*}" ;;
    esac
  done | sort -u
}
bring_in_main() {
  git fetch -q origin main
  git merge -q --no-edit origin/main || { git merge --abort; stop "it conflicts with main. Merge origin/main by hand, commit, and run this again"; }
}

for round in 1 2 3 4; do
  bring_in_main
  tested=$(git rev-parse origin/main); mine=$(git diff --name-only origin/main HEAD | parts)
  [ -n "$(git diff --name-only origin/main HEAD)" ] || stop "there is nothing new on $branch"
  if [ -z "$mine" ]; then echo "Only documents or test apps changed, so nothing is built"
  else
    echo "Testing with main at ${tested::7} (changes: $(echo $mine))"
    ./tapsim setup || stop "setup fails on your branch together with main. If main alone fails too, tell the thread that owns the part"
    ./tapsim test 01-hello-uikit 03-contacts-swiftui || stop "the test apps fail on your branch together with main"
    [ -z "$(git status --porcelain)" ] || stop "files changed during the test"
  fi
  # Others may have merged meanwhile. That matters if it touches the same part.
  git fetch -q origin main
  theirs=$(git diff --name-only "$tested" origin/main | parts)
  both=$(comm -12 <(echo "$mine") <(echo "$theirs") | sed '/^$/d')
  [ -n "$both" ] || break
  [ $round -lt 4 ] || stop "main kept changing in the same part: $(echo $both). Run this again"
  echo "Main changed meanwhile in the same part ($(echo $both)), so it is tested again"
done
bring_in_main
git push -q -u origin "$branch"
head=$(git rev-parse HEAD)
number=$(gh api "repos/$repo/pulls" -f title="$title" -f head="$branch" -f base=main -F body=@"$body" --jq .number)
echo "Opened https://github.com/$repo/pull/$number"
for try in 1 2 3 4; do
  sleep 3  # GitHub needs a moment to see that the pull request can be merged
  if gh api -X PUT "repos/$repo/pulls/$number/merge" -f merge_method=merge -f sha="$head" --jq .message; then exit 0; fi
done
stop "GitHub refused to merge pull request $number. See the message above"
