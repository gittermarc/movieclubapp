#!/bin/bash
set -u
package_dir="$(cd -- "$(dirname -- "$0")" && pwd -P)"
python_bin="$(command -v python3 || true)"
if [[ -z "$python_bin" ]]; then
    echo "Python 3 fehlt. Bitte zuerst die vorhandenen Xcode Command Line Tools bereitstellen."
    exit 1
fi
if [[ $# -gt 0 ]]; then
    project_dir="$1"
else
    project_dir="$(/usr/bin/osascript -e 'POSIX path of (choose folder with prompt "Projektordner für den PR-02-Rollback auswählen")')" || exit 1
fi
"$python_bin" "$package_dir/installer/main.py" rollback "$package_dir" "$project_dir"
result=$?
if [[ -t 0 ]]; then
    echo "Zum Schließen Eingabetaste drücken."
    read -r answer
fi
exit "$result"
