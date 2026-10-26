#!/bin/bash
set -eu
cd -- "$(dirname -- "$0")"
if ! command -v python3 >/dev/null 2>&1; then
  echo "ABBRUCH: python3 fehlt. Keine Datei geändert."
  read -r -p "Enter zum Schließen " unused
  exit 1
fi
status=0
python3 ./package_tool.py rollback "$@" || status=$?
if [ "$#" -eq 0 ]; then
  read -r -p "Enter zum Schließen " unused
fi
exit "$status"
