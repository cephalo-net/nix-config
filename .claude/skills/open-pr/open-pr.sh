#!/usr/bin/env bash
# Open a pull request and turn on auto-merge in one step. Use this instead of
# `gh pr create`. Arguments go to `gh pr create` (for example --title, --body).
#
# Auto-merge must be turned on with a user token: when the github-actions bot
# turned it on, the pull request never joined the merge queue.
set -euo pipefail
url=$(gh pr create "$@")
echo "$url"
gh pr merge --auto --squash "$url"
