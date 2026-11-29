# Bericht Terminal-Sitzung 19.–30.11.2026: Scrollen wie das Original (an Claude Code Web)

Bitte zuerst `git pull` auf `claude/intelligent-volta-4lochv`. Alle Messwerte und Tabellen: `CLAUDE.md`, Abschnitt
"19.–30.11.2026 … Scrollen wie das Original (YouTube 21.45 und 21.46)".

## Stand
- Code-Stand: Commit `ddc5341` (letzter Code-Commit; danach nur Doku). GitHub baut daraus die nächste Test-APK
  (Release nach `build-260`, also `build-261` oder höher – die neuste nehmen).
- Am Pixel (Benutzer Leon) ist genau dieser Stand lokal installiert, Dienst an, freigeschaltet, klassische Leiste.
- YouTube am Pixel: 21.46.522 (hat sich am 20.11. aktualisiert und dabei das Verhalten der Leiste geändert).

## Was jetzt gleich ist wie das Original
- **Zeitpunkt:** Unsere Leiste entscheidet nach YouTubes Regel. 21.45: ein Bild mit > 23 px Listenbewegung. 21.46: Weg in einer
  Richtung ≥ ~460 px und ein schnelles Bild (die App liest YouTubes Version und nimmt die passende Regel).
- **Hereinfahren:** gleiche Kurve (von ganz unten, abbremsend), Knöpfe fahren nur die halbe Strecke und "ploppen" wie bei YouTube
  (0,46 → 0,70 → 0,89 → 1,0), Profilbild wird oben aufgedeckt statt kleiner. Gemessen: gleiches Bild wie die echte (±1 Bild).
- **Wegfahren:** gleiche Kurve, startet bewusst 1–4 Bilder nach der echten (früher würde die echte sichtbar).
- **Gleiche Entscheidung:** langsames Hoch-/Runterscrollen bewegt beide nicht; Mein YouTube und Suchergebnisse blenden nie aus;
  Richtungswechsel, Finger liegen lassen, Liste oben angestossen wie YouTube.
- **Echte Leiste nie sichtbar:** alle Vergleichsreihen, je 65 s Startseite/Abos/Mein YouTube/hell/modern/Mini-Player und die
  Regression (Tabs, Plus, Suche, ⋮, Benachrichtigungen, App wechseln, App-Übersicht, Home, Video, Drehen): 0 Bilder.

## Zwei Fehler, die Niklas gemeldet hat (behoben)
- **Schnelleinstellungen/Benachrichtigungen runterziehen:** Beim Hochwischen sah man 5 Bilder die echte Leiste. Jetzt liegt
  während des Schleiers nur der Spiegel in YouTubes Fenster – verwischt wird unsere Leiste, und sie kommt beim Zuklappen nahtlos
  hervor.
- **App verlassen / wieder öffnen:** Beim Zurückkehren sah man manchmal 8–10 Bilder die echte Leiste (mit Shorts), weil YouTubes
  Hauptfenster fälschlich als "Fenster ohne Leiste" gemerkt war. Behoben; über dem Startbildschirm bleibt nichts stehen (geprüft:
  Home-Geste, Home-Taste, Zurück, App-Wechsel-Geste, auch mitten im Scrollen).

## Was nicht 1:1 geht (und warum)
- Wegfahren 1–4 Bilder später als YouTube: Unsere misst die Liste über die Bedienungshilfe (1–2 Bilder Verzögerung). Früher
  wegfahren hiesse, man sähe die echte. Das Ende der Animation liegt meist nur 1–2 Bilder hinter der echten.
- Sehr ruckartiges Zurück-Runterwischen gleich nach dem Hereinfahren (in derselben Berührung): unsere bleibt oben, YouTubes fährt
  weg (sicher, aber nicht gleich). Bei normalem Tempo fährt unsere mit.
- 21.46, mittleres Tempo (2 px/ms) hoch: unsere kommt ~50 ms früher (lieber zu früh als die echte sehen).

## Hinweise
- Tablet ist der nächste Auftrag (`docs/terminal-prompt-tablet.md`), dort ist das neue Scrollen nicht aktiv (nur Handy).
- Test-Hilfen: `tools/pixel-test/scroll-sess.sh` und `tools/pixel-test/Trk.java` (Bild-für-Bild-Messung).
