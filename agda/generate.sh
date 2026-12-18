#!/usr/bin/env bash
# Typecheck the Agda sources and generate Haskell into ./gen with agda2hs.
# Also checks that the modules in ./should-fail are rejected.
set -euo pipefail
cd "$(dirname "$0")"

# Point Agda at the base library that ships with agda2hs, without touching
# the user's ~/.agda/libraries.
libs=$(mktemp)
trap 'rm -f "$libs"' EXIT
agda2hs locate > "$libs"

rm -rf gen
for m in Examples NormalForm; do
    agda2hs --library-file="$libs" -o gen "src/UoM/$m.agda"
done

# The proofs are not compiled, only checked.
for m in Laws Canonical Solve Fresh; do
    agda2hs --library-file="$libs" -o "$(mktemp -d)" "src/UoM/NormalForm/$m.agda"
done

for f in should-fail/*.agda; do
    if agda2hs --library-file="$libs" -i should-fail -o "$(mktemp -d)" "$f" > /dev/null 2>&1; then
        echo "ERROR: $f typechecked but should have been rejected" >&2
        exit 1
    else
        echo "rejected as expected: $f"
    fi
done
