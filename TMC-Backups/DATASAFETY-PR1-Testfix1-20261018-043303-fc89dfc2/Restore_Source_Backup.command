#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
python3 "$SCRIPT_DIR/restore_patch.py" --restore "$SCRIPT_DIR"
read -r -p "Zum Schließen Eingabetaste drücken. " _answer
