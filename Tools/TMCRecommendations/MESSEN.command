#!/bin/bash
set -eu
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
if [ -L "$0" ]; then
    echo "Bitte den Messstarter direkt im Projekt öffnen." >&2
    exit 1
fi
here=$(cd -P -- "$(dirname -- "$0")" && pwd)
if [ ! -f "$here/messen.py" ] || [ -L "$here/messen.py" ]; then
    echo "messen.py fehlt oder ist verlinkt." >&2
    exit 1
fi
if [ "$#" -gt 0 ] || [ ! -t 0 ]; then
    exec /usr/bin/python3 -I -B -S "$here/messen.py" "$@"
fi
result=0
/usr/bin/python3 -I -B -S "$here/messen.py" || result=$?
read -r -p "Zum Schließen die Eingabetaste drücken. " reply || true
exit "$result"
