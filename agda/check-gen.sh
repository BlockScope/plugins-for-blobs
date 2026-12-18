#!/usr/bin/env bash
# Check that the committed Haskell in ./gen is what the Agda sources generate.
# Fails if the two differ, which means generate.sh needs to be run again.
set -euo pipefail
cd "$(dirname "$0")"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

./generate.sh "$tmp/gen" > "$tmp/generate.log" 2>&1 || {
    cat "$tmp/generate.log" >&2
    echo "ERROR: generate.sh failed" >&2
    exit 1
}

if diff -r gen "$tmp/gen"; then
    echo "gen is up to date"
else
    echo "ERROR: gen is out of date, run agda/generate.sh" >&2
    exit 1
fi
