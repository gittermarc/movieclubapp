#!/bin/sh
set -eu
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
if [ -L "$0" ]; then
    echo "Den unverlinkten Messstarter im Projekt öffnen." >&2
    exit 1
fi
dir=$(cd -P -- "$(dirname -- "$0")" && pwd)
if [ ! -f "$dir/messen.py" ] || [ -L "$dir/messen.py" ]; then
    echo "messen.py fehlt oder ist verlinkt." >&2
    exit 1
fi
if [ "$#" -gt 0 ] || [ ! -t 0 ]; then
    exec /usr/bin/python3 -I -S -B "$dir/messen.py" "$@"
fi
status=0
/usr/bin/python3 -I -S -B "$dir/messen.py" || status=$?
printf "Zum Schließen die Eingabetaste drücken. "
read -r reply || true
exit "$status"
