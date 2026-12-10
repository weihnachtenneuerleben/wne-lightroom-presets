#!/bin/sh
# Prüft das Paket, so wie das Plugin es braucht (lokal oder in GitHub Actions).
# Aufruf aus dem Repo-Ordner: sh tools/check.sh [Tag]
# Mit Tag wird auch dessen Form geprüft: Jahr.Monat.Nummer, z. B. 2026.12.1
cd "$(dirname "$0")/.."
FAIL=0
err() { echo "FEHLER: $*"; FAIL=1; }

if [ -n "$1" ]; then
	echo "$1" | grep -Eq '^[0-9]{4}\.[0-9]{1,2}\.[0-9]+$' || err "Tag $1 hat nicht die Form Jahr.Monat.Nummer (z. B. 2026.12.1)"
fi

[ -f manifest.txt ] || { echo "FEHLER: manifest.txt fehlt"; exit 1; }
N=0
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
grep -v '^[[:space:]]*#' manifest.txt | grep -v '^[[:space:]]*$' > "$TMP"
while IFS='|' read -r kind file name rest; do
	kind=$(echo "$kind" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'); file=$(echo "$file" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'); name=$(echo "$name" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
	N=$((N + 1))
	if [ -z "$name" ] || [ -n "$rest" ]; then err "manifest.txt: Zeile \"$kind | $file\" braucht genau drei Felder"; continue; fi
	case "$kind" in
		develop) ext=xmp ;;
		export|filter) ext=lrtemplate ;;
		*) err "manifest.txt: unbekannte Art \"$kind\""; continue ;;
	esac
	case "$file" in
		"$kind"/*."$ext") ;;
		*) err "manifest.txt: $file muss in $kind/ liegen und auf .$ext enden"; continue ;;
	esac
	case "$file" in */*/*|*..*) err "manifest.txt: $file darf keinen Unterordner und kein .. enthalten"; continue ;; esac
	[ -f "$file" ] || { err "$file fehlt"; continue; }
	if [ "$kind" = develop ]; then
		grep -Eq 'crs:UUID="[0-9A-Fa-f-]+"' "$file" || err "$file: keine Kennung crs:UUID"
	else
		grep -Eq '^[[:space:]]id = "[^"]+"' "$file" || err "$file: keine Kennung id"
	fi
	if [ "$kind" = export ]; then
		grep -q 'tokenCustomString = "VornameNachname"' "$file" || err "$file: Dateiname muss den Platzhalter VornameNachname enthalten"
	fi
	echo "ok: $file ($name)"
done < "$TMP"
[ "$N" -gt 0 ] || err "manifest.txt ist leer"

# Jede Preset-Datei gehört ins Manifest
for f in develop/*.xmp export/*.lrtemplate filter/*.lrtemplate; do
	[ -f "$f" ] || continue
	grep -Fq "$f" manifest.txt || err "$f steht nicht in manifest.txt"
done

# keine Pfade eines bestimmten Rechners
if grep -rnE '/Users/|/Volumes/|C:\\\\Users|/home/' --include='*.xmp' --include='*.lrtemplate' --exclude-dir=.git .; then
	err "lokale Pfade gefunden (siehe oben), bitte aus dem Preset entfernen"
fi

# Kennungen nur einmal
if cat develop/*.xmp 2>/dev/null | grep -oE 'crs:UUID="[^"]+"' | sort | uniq -d | grep .; then err "doppelte crs:UUID"; fi

[ "$FAIL" = 0 ] && echo "ok: Paket in Ordnung ($N Presets)"
exit $FAIL
