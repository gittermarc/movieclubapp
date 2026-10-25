#!/bin/sh
set -eu
set -f
umask 077
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH
PATCH='TMC-PLANUNG-PR04-Testbuild-Fix02'
STATE_NAME='.tmc-planung-pr04-testbuild-fix02-state'
MANIFEST_SHA='c6c18f70beea0105fe8a874cc4250a35af14c76bfc8d11d59a73b10a0902dae0'
SCRIPT_DIR=$(CDPATH= cd -P -- "$(dirname "$0")" && pwd)
fail() { printf '\nAbbruch: %s\n' "$*" >&2; exit 1; }
hash() { shasum -a 256 "$1" | awk '{print $1}'; }
if [ "$#" -gt 0 ]; then
    chosen=$1
elif [ "$(basename "$SCRIPT_DIR")" = "$STATE_NAME" ]; then
    chosen=$(dirname "$SCRIPT_DIR")
elif [ -d "$SCRIPT_DIR/filmfreaks.xcodeproj" ]; then
    chosen=$SCRIPT_DIR
elif [ -d "$(dirname "$SCRIPT_DIR")/filmfreaks.xcodeproj" ]; then
    chosen=$(dirname "$SCRIPT_DIR")
elif command -v osascript >/dev/null 2>&1; then
    chosen=$(osascript -e 'POSIX path of (choose folder with prompt "Projektordner für den Rollback von TMC-PLANUNG-PR04-Testbuild-Fix02 wählen:")') || fail 'Keine Projektwurzel gewählt.'
else
    fail 'Projektwurzel als erstes Argument angeben.'
fi
[ -d "$chosen" ] && [ ! -L "${chosen%/}" ] || fail 'Projektwurzel ist kein normaler Ordner.'
ROOT=$(CDPATH= cd -P -- "$chosen" && pwd)
[ -d "$ROOT/filmfreaks" ] && [ -f "$ROOT/filmfreaks.xcodeproj/project.pbxproj" ] || fail 'Falsche Projektwurzel.'
STATE="$ROOT/$STATE_NAME"
[ -d "$STATE" ] && [ ! -L "$STATE" ] || fail 'Kein passender Installationszustand vorhanden.'
[ -f "$STATE/PATCH_ID" ] && [ "$(cat "$STATE/PATCH_ID")" = "$PATCH" ] || fail 'Backup gehört zu einem anderen Patch.'
MANIFEST="$STATE/MANIFEST.tsv"
[ -f "$MANIFEST" ] && [ ! -L "$MANIFEST" ] && [ "$(hash "$MANIFEST")" = "$MANIFEST_SHA" ] || fail 'Backupmanifest ist verändert oder fehlt.'
TAB=$(printf '\t')
check_path() {
    rel=$1
    case "$rel" in ''|/*|../*|*/../*|*/..|..|./*|*/./*) fail "Ungültiger Manifestpfad: $rel";; esac
    cursor=$ROOT
    previous_ifs=$IFS
    IFS='/'; set -- $rel; IFS=$previous_ifs
    for part do
        cursor="$cursor/$part"
        [ ! -L "$cursor" ] || fail "Symbolischer Link im Zielpfad: $rel"
    done
}
# Validate every current and backup file before touching any project file.
while IFS="$TAB" read -r expected installed rel; do
    check_path "$rel"
    target="$ROOT/$rel"
    if [ "$expected" != '-' ]; then
        backup="$STATE/original/$rel"
        [ -f "$backup" ] && [ ! -L "$backup" ] && [ "$(hash "$backup")" = "$expected" ] || fail "Originalbackup fehlt oder ist verändert: $rel"
        [ -f "$target" ] || fail "Zieldatei fehlt: $rel. Fremde Änderungen zuerst sichern und prüfen."
        actual=$(hash "$target")
        [ "$actual" = "$expected" ] || [ "$actual" = "$installed" ] || fail "Datei wurde nach Installation verändert: $rel. Rollback überschreibt keine fremden Änderungen."
    elif [ -e "$target" ]; then
        [ -f "$target" ] && [ "$(hash "$target")" = "$installed" ] || fail "Neue Datei wurde verändert: $rel. Sie wird nicht entfernt."
    fi
done < "$MANIFEST"
while IFS="$TAB" read -r expected installed rel; do
    check_path "$rel"
    target="$ROOT/$rel"
    if [ "$expected" = '-' ]; then
        if [ -f "$target" ]; then
            [ "$(hash "$target")" = "$installed" ] || fail "Datei wurde während des Rollbacks verändert: $rel"
            rm "$target"
        fi
    elif [ "$(hash "$target")" = "$installed" ]; then
        temporary=$(mktemp "$(dirname "$target")/.tmc-pr04-testbuild-fix02-rollback.XXXXXX") || fail "Original kann nicht vorbereitet werden: $rel"
        cp -p "$STATE/original/$rel" "$temporary" || fail "Original kann nicht kopiert werden: $rel"
        [ "$(hash "$temporary")" = "$expected" ] || fail "Originalprüfung fehlgeschlagen: $rel"
        check_path "$rel"
        [ "$(hash "$target")" = "$installed" ] || fail "Datei wurde inzwischen geändert: $rel"
        mv -f "$temporary" "$target" || fail "Original kann nicht wiederhergestellt werden: $rel"
    else
        [ "$(hash "$target")" = "$expected" ] || fail "Datei wurde während des Rollbacks verändert: $rel"
    fi
done < "$MANIFEST"
printf '%s\n' 'rolled-back' > "$STATE/STATUS"
ARCHIVE="$ROOT/.tmc-planung-pr04-testbuild-fix02-rolled-back-$(date '+%Y%m%d-%H%M%S')-$$"
mv "$STATE" "$ARCHIVE" || fail 'Dateien wiederhergestellt, Backup konnte nicht archiviert werden.'
printf '\n%s wurde zurückgenommen.\nOriginalbackup bleibt erhalten: %s\nKeine Appdaten wurden verändert.\n' "$PATCH" "$ARCHIVE"
