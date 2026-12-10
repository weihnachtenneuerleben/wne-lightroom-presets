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

# Regeln für die Rauschreduzierung nach ISO (gleiche Regeln wie im Plugin, IsoRules.lua)
if [ -f iso-regeln.txt ]; then
	awk -F'|' '
		function t(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
		function bad(m) { printf "FEHLER: iso-regeln.txt Zeile %d: %s\n", NR, m; fail = 1 }
		/^[ \t]*(#|$)/ { next }
		NF == 2 && tolower(t($1)) == "stichwort" {
			if (t($2) !~ /^[A-Za-z0-9_ -]+$/) bad("Stichwort nur aus Buchstaben, Ziffern, - und _")
			next
		}
		NF != 8 { bad("braucht 8 Felder (oder \"Stichwort | ...\")"); next }
		{
			k = tolower(t($1)); gsub(/[ \t]+/, " ", k)
			art = tolower(t($2))
			if (k == "") bad("Kamera fehlt")
			if (art != "luminanz" && art != "farbe") bad("Art muss Luminanz oder Farbe sein")
			if ((k "|" art) in seen) bad(t($1) " / " t($2) " steht doppelt"); seen[k "|" art] = 1
			if (k == "standard") std = 1
			if (t($3) !~ /^[0-9]+ *- *[0-9]+$/) bad("ISO von-bis ungültig (z. B. 1600-3200)")
			else { split(t($3), a, "-"); if (a[1] + 0 < 1 || a[1] + 0 >= a[2] + 0) bad("ISO von-bis ungültig (z. B. 1600-3200)") }
			if (t($4) !~ /^[0-9]+ *- *[0-9]+$/) bad("Wert von-bis ungültig")
			else { split(t($4), a, "-"); if (a[1] + 0 > 100 || a[2] + 0 > 100) bad("Wert von-bis ungültig (0 bis 100)") }
			if (t($5) !~ /^\+?[0-9]+$/ || t($5) + 0 > 100) bad("je +1 EV ungültig (z. B. +10)")
			v = t($6); sub(/^\+/, "", v)
			if (v !~ /^[0-9]+ *%?$/ || v + 0 > 100) bad("je +10 Tiefen ungültig (z. B. +10% oder +10)")
			if (t($7) !~ /^\+?[0-9]+$/ || t($7) + 0 > 100) bad("höchstens ungültig (0 bis 100)")
			if (tolower(t($8)) != "ja" && tolower(t($8)) != "nein") bad("nur bei Standard muss ja oder nein sein")
			n++
		}
		END {
			if (n == 0) { print "FEHLER: iso-regeln.txt enthält keine Regel"; fail = 1 }
			else if (!std) print "Hinweis: iso-regeln.txt ohne Zeile Standard, Kameras ohne eigene Zeile bleiben unverändert"
			if (!fail) printf "ok: iso-regeln.txt (%d Regeln)\n", n
			exit fail
		}' iso-regeln.txt || FAIL=1
fi

[ "$FAIL" = 0 ] && echo "ok: Paket in Ordnung ($N Presets)"
exit $FAIL
