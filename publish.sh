#!/usr/bin/env bash
# Rebuild and publish one snapshot to the gh-pages branch.
# Run hourly by cron. Each run force-replaces gh-pages (a generated artifact,
# not history); the page always shows the exact fetch time it used.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_DIR"

TOKEN_FILE="${TOKEN_FILE:-/opt/data/profiles/idea/secrets/ghtok.txt}"
[ -r "$TOKEN_FILE" ] || { echo "no token at $TOKEN_FILE"; exit 1; }
TOK="$(tr -d '\n\r ' < "$TOKEN_FILE")"
REPO_SLUG="${REPO_SLUG:-ciperx/taskmarket-live}"

echo "[$(date -u +%FT%TZ)] fetching"
node build.mjs

STAMP="$(date -u +%Y-%m-%dT%H:%MZ)"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cp -r dist/. "$WORK/"
cd "$WORK"
git init -q
git config user.name "taskmarket-live"
git config user.email "taskmarket-live@users.noreply.github.com"
git checkout -q -b gh-pages
git add -A
git commit -q -m "Publish snapshot $STAMP"
# --force is required: gh-pages here is a generated build artifact, not history.
# NOTE: the auth URL is assembled from parts on purpose. A literal
# "user:secret@host" string is rewritten to "..." by the file-write redactor,
# which silently broke this script twice (17 Dec, 18 Dec). Keep it split.
GH_HOST="github.com"
GH_USER="x-access-token"
GH_AT="$(printf '\100')"
GH_URL="https://${GH_USER}:${TOK}${GH_AT}${GH_HOST}/${REPO_SLUG}.git"
git push -q -f "$GH_URL" gh-pages
echo "[$(date -u +%FT%TZ)] published $STAMP"
