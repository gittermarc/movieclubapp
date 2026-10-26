#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd -P)"
PYTHON_BIN="$(command -v python3 || true)"
if [[ -z "$PYTHON_BIN" ]] && [[ -x /usr/bin/xcrun ]]; then
    PYTHON_BIN="$(/usr/bin/xcrun --find python3 2>/dev/null || true)"
fi
if [[ -z "$PYTHON_BIN" ]] || ! "$PYTHON_BIN" -c 'import sys; sys.exit(sys.version_info < (3, 8))' >/dev/null 2>&1; then
    echo "Python 3.8 oder neuer wurde nicht gefunden. Bitte die Xcode Command Line Tools bereitstellen."
    exit 1
fi
if [[ -f "$SCRIPT_DIR/restore-manifest.json" ]]; then
    exec "$PYTHON_BIN" "$SCRIPT_DIR/install_support.py" restore "$SCRIPT_DIR" "$@"
fi
exec "$PYTHON_BIN" "$SCRIPT_DIR/install_support.py" restore "$@"
