#!/usr/bin/env bash
# Runs once when the Codespace / dev container is created.
set -euo pipefail
echo "Installing R dependencies (binary packages from Posit Package Manager)..."
make install
echo "Building the synthetic example so you can open the outputs straight away..."
bin/tsa demo tsa-demo >/dev/null 2>&1 || true
bin/tsa doctor || true
cat <<'MSG'

  Ready. Try:
    tsa demo my-first-tsa         # synthetic oncology example, end to end
    tsa init myreview --outcome survival
    make test                     # full test suite
  Tutorial: docs/tutorial.md
MSG
