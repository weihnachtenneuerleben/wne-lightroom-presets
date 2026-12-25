# WNE Lightroom Presets

Die gemeinsamen Lightroom-Classic-Presets des Fototeams von [Weihnachten neu erleben](https://weihnachten-neu-erleben.de/).

Verteilt werden sie mit dem [WNE Lightroom Plugin](https://github.com/weihnachtenneuerleben/wne-lightroom-plugin). Das Plugin lädt das **neueste Release** dieses Repos, legt die Presets in die Unterordner `WNE` und setzt in den Export-Presets den Namen des Fotografen ein.

## Inhalt

![Entwicklungs-Presets im Vergleich: ohne Preset, farbe, 0 b&w neu (schematisch)](bilder/entwicklung.svg)

![Export-Presets: WNE Social Media, WNE jpg-orig, WNE raw](bilder/export.svg)

| Art | Datei | In Lightroom |
| --- | --- | --- |
| Entwicklung | `develop/WNE farbe.xmp` | farbe |
| Entwicklung | `develop/WNE b&w 2025.xmp` | 0 b&w neu |
| Export | `export/WNE Social Media.lrtemplate` | WNE Social Media (kurze Kante 2400 px, JPEG 80, Datumsstichwort über das Plugin) |
| Export | `export/WNE jpg-orig.lrtemplate` | WNE jpg-orig (volle Auflösung) |
| Export | `export/WNE raw.lrtemplate` | WNE raw (Original) |

`manifest.txt` listet, was zum Paket gehört. Dazu kommt `iso-regeln.txt`: die Team-Vorauswahl für die Rauschreduzierung nach ISO (im Plugin unter Plug-in-Extras > **Rauschreduzierung nach ISO**).

## Dateinamen

Alle Export-Presets benennen nach dem Muster

```
JJJJMMTT-hhmmss-VornameNachname-Originalname
```

![Beispiel: Datum, Uhrzeit, Name, Originalname](bilder/dateiname.svg)

Im Repo steht als Platzhalter `VornameNachname`. Das Plugin ersetzt ihn beim Installieren durch den Namen, den der Fotograf im Plugin einträgt.

## Ein Preset ändern (nur Teamleitung)

1. Preset in Lightroom anpassen und über das Vorgaben-Menü **Exportieren**.
2. Die Datei hier **unter gleichem Namen** ersetzen. Die Kennung (`crs:UUID` bzw. `id`) muss gleich bleiben, sonst erkennt das Plugin das Preset als neu.
3. Bei Export-Presets den Namen wieder auf `VornameNachname` setzen.
4. Neues Preset: Datei ablegen und eine Zeile in `manifest.txt` ergänzen.
   ISO-Regeln: `iso-regeln.txt` direkt bearbeiten, der Aufbau steht oben in der Datei. Für eine neue Kamera eine Zeile mit Hersteller oder Modell ergänzen; den genauen Namen zeigt das Plugin vor dem Ändern an.
5. `sh tools/check.sh` prüft das Paket (läuft auch bei jedem Pull Request auf GitHub).
6. Die Änderung über einen Pull Request nach `main` bringen. `main` ist geschützt: Direkt pushen geht nicht, und die Prüfung muss grün sein.
7. Auf dem neuen Stand von `main` einen Tag nach dem Muster `2026.12.2` (Jahr.Monat.laufende Nummer) setzen. Die Nachricht wird zum Release-Text:

   ```
   git tag -a 2026.12.2 -m "Was sich geändert hat"
   git push origin 2026.12.2
   ```

   GitHub prüft das Paket und legt das **Release** an. Schlägt die Prüfung fehl, entsteht kein Release; den Fehler zeigt der Reiter **Actions**.

Erst mit dem Release kommt die Änderung bei den Fotografen an. Entwicklungs-Presets erscheinen nach einem Neustart von Lightroom, Export-Presets sofort beim nächsten Öffnen des Export-Dialogs.

## Nutzung

© Weihnachten neu erleben e.V. – alle Rechte vorbehalten. Die Presets sind für das Fototeam von Weihnachten neu erleben bestimmt.
