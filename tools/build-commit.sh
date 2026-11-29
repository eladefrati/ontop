#!/bin/sh
# Prints HEAD's short commit, with -dirty when the tree has changes, untracked files
# included. Prints nothing outside a git checkout.
commit=$(git rev-parse --short HEAD 2>/dev/null) || exit 0
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  commit="$commit-dirty"
fi
echo "$commit"
