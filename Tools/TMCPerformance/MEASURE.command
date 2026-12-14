#!/bin/bash
set -eu
umask 077
here=$(cd -P -- "$(dirname -- "$0")" && pwd)
if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 ab Version 3.9 wird benötigt." >&2
    exit 1
fi
if [ "$#" -gt 0 ] || [ ! -t 0 ]; then
    exec python3 -B "$here/measure.py" "$@"
fi
result=0
python3 -B "$here/measure.py" || result=$?
read -r -p "Zum Schließen die Eingabetaste drücken. " reply || true
exit "$result"
