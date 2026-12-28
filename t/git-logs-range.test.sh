#!/usr/bin/env bash
set -euo pipefail

# This file is AI-generated.

# Isolate Git from the caller's repository, configuration and identity.
export LC_ALL=C GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
unset CDPATH GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_INDEX_FILE
export GIT_AUTHOR_NAME=Test GIT_COMMITTER_NAME=Test GIT_AUTHOR_EMAIL=test@example.org GIT_COMMITTER_EMAIL=test@example.org
cd -- "$( dirname -- "${BASH_SOURCE[0]}" )"/..

tmp="$( mktemp --directory )"
trap 'rm -rf -- "$tmp"' EXIT
after='2020-01-01 00:00:00 +0000'
before='2022-01-01T00:00:00Z'
log_opts=(--stat --summary --decorate --find-renames --find-copies --find-copies-harder --minimal --ignore-all-space)

# Require a date bound even when reading an empty list from stdin.
status=0
scripts/git-logs-range -0 </dev/null 2> "$tmp/usage" || status=$?
[[ $status == 2 ]]
grep -q '^Usage:' "$tmp/usage"

# Create a checkout with a space in its name and a commit before the range.
work="$tmp/work tree"
git init -q "$work"
echo 'one two' > "$work/file"
git -C "$work" add file
GIT_COMMITTER_DATE=2019-01-01T00:00:00Z git -C "$work" commit -qm old
# Neither repository should produce a heading or separator when filtering with -a.
git clone -q --bare "$work" "$tmp/old.git"
git init -q "$tmp/empty"

# Copy an unmodified file inside the range to exercise --find-copies-harder.
cp "$work/file" "$work/copy"
git -C "$work" add copy
GIT_COMMITTER_DATE=2021-01-01T00:00:00Z git -C "$work" commit -qm copy
# Rename the copy and make a whitespace-only change after the range.
git -C "$work" mv copy renamed
echo 'one   two' > "$work/file"
GIT_COMMITTER_DATE=2023-01-01T00:00:00Z git -C "$work" commit -qam rename

# Select the expected commits by revision so the checks are independent of Git's date filters.
{
    printf '# Git Logs for Repository "work tree"\n\n'
    git --no-pager -C "$work" log "${log_opts[@]}" HEAD^
} > "$tmp/expected"
# With only -b, include the two oldest commits.
scripts/git-logs-range -b "$before" "$work" | diff -u "$tmp/expected" -
# With both bounds, include only the middle commit.
{
    printf '# Git Logs for Repository "work tree"\n\n'
    git --no-pager -C "$work" log "${log_opts[@]}" -1 HEAD^
} > "$tmp/expected"
scripts/git-logs-range -b "$before" -a "$after" "$work" | diff -u "$tmp/expected" -
# An empty range must not print even a heading.
scripts/git-logs-range -a "$after" -b 2020-12-01 "$work" | cmp - /dev/null

# With only -a, include the two newest commits regardless of repository discovery order.
{
    printf '# Git Logs for Repository "work tree"\n\n'
    git --no-pager -C "$work" log "${log_opts[@]}" -2
} > "$tmp/expected"
scripts/git-find-repos "$tmp" | scripts/git-logs-range -a "$after" | diff -u "$tmp/expected" -
# Accept a final line without a newline and skip a subdirectory inside a checkout.
mkdir "$work/subdir"
printf '%s\n%s' "$work/subdir" "$work" | scripts/git-logs-range -a "$after" | diff -u "$tmp/expected" -

# Check that whitespace survives both arguments and NUL-delimited input.
# Windows disallows newlines in filenames, so use a space there.
case $OSTYPE in
    msys|cygwin) bare_name='z bare.git' ;;
    *) bare_name=$'z\nbare.git' ;;
esac
bare="$tmp/$bare_name"
git clone -q --bare "$work" "$bare"
# Insert exactly one separator between the two matching repositories.
{
    printf '\n%s\n\n' '--------------------------------------------------------------------------------'
    printf '# Git Logs for Repository "%s"\n\n' "$bare_name"
    git --no-pager -C "$bare" log "${log_opts[@]}" -2
} >> "$tmp/expected"
# Relative arguments refer to the starting directory and take precedence over stdin.
(
    script=$PWD/scripts/git-logs-range
    cd -- "$work"
    "$script" -a "$after" . ../empty ../old.git "../$bare_name///" <<< .
) | diff -u "$tmp/expected" -
# Sort the discovered paths to reproduce the same order without splitting names.
scripts/git-find-repos -0 "$tmp" | sort -z | scripts/git-logs-range -0 -a "$after" | diff -u "$tmp/expected" -
# Accept -0 after the date option when reading paths directly from find.
find "$work" "$bare" -maxdepth 0 -print0 | scripts/git-logs-range -a "$after" -0 | diff -u "$tmp/expected" -
