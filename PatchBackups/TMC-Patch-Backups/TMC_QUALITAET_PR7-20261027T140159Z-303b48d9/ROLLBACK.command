#!/bin/bash
set -euo pipefail
backup_dir="$(cd "$(dirname "$0")" && pwd -P)"
result=0
if ! command -v python3 >/dev/null 2>&1; then
    printf '%s\n' 'Python 3 fehlt; Rollback kann nicht ausgeführt werden.'
    result=1
elif [ -f "$backup_dir/rollback.json" ]; then
    python3 "$backup_dir/patch_manager.py" --rollback "$backup_dir" || result=$?
elif [ "$#" -eq 1 ]; then
    python3 "$backup_dir/patch_manager.py" --rollback "$1" || result=$?
else
    printf '%s\n' 'ROLLBACK.command im erzeugten Projekt-Backup doppelklicken oder Backupordner als Argument angeben.'
    result=1
fi
if [ -t 0 ]; then
    printf '\n%s' 'Zum Schließen Eingabetaste drücken. '
    read -r _ || true
fi
exit "$result"
