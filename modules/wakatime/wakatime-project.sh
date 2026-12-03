#!/bin/bash
# Claude Code SessionStart hook: make sure the repo has a .wakatime-project, so
# WakaTime files time under one project per repo instead of one per checkout
# folder (myapp-0006-hosting, myapp-0011-p1-marker, ...).
#
# Project name: group/repo from the origin remote (e.g. acme/webapp); without
# an origin, the main checkout's folder name. Never overwrites an existing file.
# Silent, and always exits 0 so it can't get in the way of a session.

input="$(cat)"
dir="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
[ -n "$dir" ] || dir="${CLAUDE_PROJECT_DIR:-$PWD}"

top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || exit 0

# Already has one, at the repo root or between here and there
d="$dir"
while :; do
  [ -e "$d/.wakatime-project" ] && exit 0
  [ "$d" = "$top" ] || [ "$d" = "/" ] && break
  d="$(dirname "$d")"
done

name=""
url="$(git -C "$top" remote get-url origin 2>/dev/null)"
case "$url" in
  *://*) name="${url#*://}"; name="${name#*/}" ;;   # https://host/group/repo, ssh://git@host:22/group/repo
  /*|.*) name="" ;;                                 # a local path, not a hosted repo
  *:*)   name="${url#*:}" ;;                        # git@host:group/repo
esac
name="${name%/}"; name="${name%.git}"

if [ -z "$name" ]; then
  common="$(git -C "$top" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
  name="$(basename "$(dirname "$common")")"
fi

[ -n "$name" ] && printf '%s\n' "$name" > "$top/.wakatime-project" 2>/dev/null
exit 0
