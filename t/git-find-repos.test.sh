#!/usr/bin/env bash
set -euo pipefail

# This file is AI-generated.

# Use a predictable sort order and ignore system and user Git configuration.
export LC_ALL=C GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
# Prevent inherited shell and Git settings from redirecting commands outside the test directory.
unset CDPATH GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_INDEX_FILE
cd -- "$( dirname -- "${BASH_SOURCE[0]}" )"/..

tmp="$( mktemp --directory )"
trap 'rm -rf -- "$tmp"' EXIT
root=$(cd -P -- "$tmp" && pwd)

# Create a checkout with a space in its name to check that paths stay intact.
git init -q "$root/work tree"
# Give the linked worktree a commit to check out, using a temporary Git identity.
git -C "$root/work tree" -c user.name=Test -c user.email=test@example.org commit -qm init --allow-empty
# Create a conventional bare repository with core.bare explicitly set to true.
git clone -q --bare "$root/work tree" "$root/bare.git"
# Add a linked worktree whose .git file points to metadata inside the bare repository.
git -C "$root/bare.git" worktree add -q --detach "$root/linked"

# Without core.bare, the checkout's .git directory must still be excluded from the results.
git -C "$root/work tree" config --unset core.bare
# Nest a bare repository inside the checkout to check that the search continues below its root.
git init -q --bare "$root/work tree/nested"
# Check that the nested bare repository is still found when core.bare is unset.
git -C "$root/work tree/nested" config --unset core.bare

# List the four expected roots in sorted order, excluding all internal Git directories.
printf '%s\n' "$root/bare.git" "$root/linked" "$root/work tree" "$root/work tree/nested" > "$root/expected"
# Compare the full result with the expected paths regardless of filesystem traversal order.
scripts/git-find-repos "$root" | sort | diff -u "$root/expected" -
# Check byte for byte that -0 prints just the linked worktree's path followed by a single NUL.
scripts/git-find-repos -0 "$root/linked" | cmp - <(printf '%s\0' "$root/linked")
