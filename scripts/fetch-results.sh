#!/bin/bash
# Downloads the result artifact (artifact-<name>, name = module with / replaced by -) of every module of a workflow run.
#
# Usage: scripts/fetch-results.sh <run-id> <target-dir> < module-list
#
# The module names are read from stdin, one per line. Each artifact is requested
# by its name, so the 1000 artifact limit of actions/download-artifact (it only
# lists the first 1000 artifacts of a run) does not apply. Needs GH_TOKEN
# (permission actions: read) and GITHUB_REPOSITORY, uses the gh CLI.
#
# Modules without a result are listed at the end, the exit code is 1 then.

set -uo pipefail

RUN_ID="${1:?usage: $0 <run-id> <target-dir>}"
TARGET="${2:?usage: $0 <run-id> <target-dir>}"
: "${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"

mkdir -p "$TARGET"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

missing=()
while read -r module; do
  [ -z "$module" ] && continue
  ok=false
  # a failed API call is retried, the artifact may be listed with a delay
  for attempt in 1 2 3; do
    id=$(gh api "repos/${GITHUB_REPOSITORY}/actions/runs/${RUN_ID}/artifacts?name=artifact-${module}" \
         --jq '[.artifacts[] | select(.expired == false)] | sort_by(.created_at) | last | .id // empty' 2>/dev/null) || id=""
    if [ -n "$id" ] \
       && gh api "repos/${GITHUB_REPOSITORY}/actions/artifacts/${id}/zip" > "$tmp/${module}.zip" 2>/dev/null \
       && unzip -qo "$tmp/${module}.zip" -d "$TARGET"; then
      ok=true
      break
    fi
    sleep $((attempt * 5))
  done
  $ok || missing+=("$module")
done

if [ "${#missing[@]}" -gt 0 ]; then
  echo "::error::Results of ${#missing[@]} module(s) missing: ${missing[*]}"
  exit 1
fi
echo "Downloaded the results of all modules to $TARGET"
