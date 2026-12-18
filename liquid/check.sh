#!/usr/bin/env bash
# Check the specifications and proofs in this package with LiquidHaskell.
#
# usage: check.sh [CABAL-OPTIONS]
#
# Any options are passed on to cabal, such as --project-file. The check uses
# its own build directory so that it does not disturb the ordinary build,
# which has the liquid flag off.
set -euo pipefail
cd "$(dirname "$0")/.."

cabal build uom-liquid -f liquid --builddir=dist-newstyle/liquid "$@"
echo "uom-liquid: specifications and proofs checked"
