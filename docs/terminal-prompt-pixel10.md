# Terminal-Auftrag: Neues Handy Pixel 10 – Ruckeln + Knöpfe beheben, dann Endtest "fertiges Produkt"

Niklas schreibt Deutsch (Schweiz, "ss"), will sehr einfache Erklärungen. Er hat jetzt ein **Google Pixel 10** (neues Handy).
Dieser Auftrag ersetzt `docs/terminal-prompt-ruckeln-knoepfe.md` (der Inhalt dort gilt weiter, nur jetzt auf dem Pixel 10).
Der Tablet-Test (`docs/terminal-prompt-tablet.md`) kommt erst danach.

## 0. Ziel
1. Die zwei Fehler von Niklas (Build 263) finden und beheben: **Scrollen auf der YouTube-Startseite fühlt sich langsamer/
   ruckelig an** und **Knöpfe unserer Leiste gehen manchmal nicht**.
2. Danach ein **kompletter Endtest** auf dem Pixel 10: Die Leiste muss flüssig sein, jeder Knopf muss gehen, die echte Leiste
   darf man nie sehen, die App (Einrichtung, Paywall, Einstellungen) muss fertig wirken. Am Schluss weisst du und Niklas,
   ob die App bereit für den Play Store ist.

## 1. Neues Handy kennenlernen (nichts ändern, bevor das klar ist)
1. `git pull` auf `claude/intelligent-volta-4lochv` (kein Force-Push, Commits "Terminal: …", klein und sofort pushen).
2. Lies `CLAUDE.md` (vor allem ab "15.11.2026"), `docs/terminal-bericht-scrollen.md`, `docs/terminal-prompt-ruckeln-knoepfe.md`.
3. Welcher PC? Welche Werkzeuge sind da (JDK, Android-SDK, adb, ffmpeg)? Steht im CLAUDE.md für Arbeits-PC und Heim-PC; sonst
   Niklas fragen, bevor du etwas installierst.
4. Pixel 10 aufschreiben: Android-Version, Bildschirm (`wm size`, `wm density`), Bildwiederholrate (60/120 Hz, "Smooth Display"),
   Systemschrift, Benutzer (`pm list users`, aktiver Benutzer), YouTube-Version (`dumpsys package com.google.android.youtube |
   grep versionName`), hell/dunkel, Navigation (Gesten oder 3 Knöpfe), andere Bedienungshilfen.
5. **Ist F\*ck Shorts installiert und an?** Auf einem neuen Handy wahrscheinlich nicht. Installieren ist ok (`adb install`).
   Die Bedienungshilfe einschalten und "Eingeschränkte Einstellungen" erlauben **macht Niklas selbst** oder du fragst ihn vorher
   (keine Berechtigungen ohne Niklas). Freischalten mit Code "Ningeninge" (Settings → Redeem code). Superwalls Test-Fenster:
   "Continue".
6. Prüfe, dass du **unsere** Leiste siehst und nicht die echte. Wie sieht YouTubes echte Leiste auf dem Pixel 10 aus (Lage,
   Höhe, Knöpfe, Glas/durchsichtig, neues Design mit Reitern oben)? Einmal mit `uiautomator dump` holen (nie während einer
   Aufnahme).
7. **Test-Werkzeuge anpassen:** `tools/pixel-test/leon.sh` und `C:\Users\A023985\ptest\sess.sh` haben Koordinaten vom Pixel 9
   (z. B. `rbar` Plus-Kreuz x 675, Profilbild x 900–990, Leiste y 2217–2424). Alle Lagen für das Pixel 10 neu messen, bevor du
   etwas auswertest. Alte Pixel-9-Werte nicht löschen (Variablen je Gerät).
8. Frag Niklas, auf welchem Benutzer getestet werden soll, falls es mehrere gibt.

## 2. Ruckeln beim Scrollen (Verdacht, messen!)
Jede Bedienungshilfen-Abfrage (`refresh()`, Lage lesen, Suchen im Baum) beantwortet YouTube in **seinem Haupt-Thread** – genau dem,
der beim Scrollen die Bilder zeichnet. Seit dem Scroll-Auftrag fragen wir beim Wischen sehr oft: `probeLoop` alle 8 ms
(`DIR_PROBE_STEP_MS`, `EARLY_STEP_MS`) bis 4 s nach dem Finger (`DIR_MAX_MS`), dazu `barCheck` und `startPresenceProbe` alle
16–25 ms. Zusammen bis ~150 Abfragen pro Sekunde.
- **Messen:** `dumpsys gfxinfo com.google.android.youtube reset` → feste Wisch-Reihe (gleiche `input swipe`-Befehle, langsam/
  mittel/schnell) → `dumpsys gfxinfo com.google.android.youtube` (Janky frames, 50/90/99 %, Slow UI thread). Einmal mit unserem
  Dienst, einmal ohne (Dienst still legen wie in `leon.sh` `supp an`, nie `force-stop`), einmal mit Build 254 (Commit d7226f0,
  vor dem Scroll-Auftrag). Dazu Aufnahme: fliegt die Liste bei gleichem Wischer gleich weit? Läuft YouTube mit uns noch mit
  120 Hz?
- **Wenn wir die Ursache sind:** viel weniger fragen, ohne dass die echte Leiste sichtbar wird (höchstens 1 Abfrage pro Bild oder
  weniger, Presence-Probe nicht gleichzeitig mit `probeLoop`, nach der Entscheidung aufhören statt 4 s weiterfragen, wo möglich
  `TYPE_VIEW_SCROLLED`/scrollDeltaY statt Abfragen). Ziel: Jank-Zahlen mit und ohne unseren Dienst praktisch gleich.
- Danach die Scroll-Tests aus dem letzten Auftrag wiederholen (echte nie sichtbar, Hereinfahren/Wegfahren wie vorher, wie das
  Original). Gilt die Weg-Regel von YouTube 21.46 auch für die YouTube-Version auf dem Pixel 10? Neu messen (`FShortsGhost`).

## 3. Knöpfe gehen manchmal nicht
Mögliche Ursachen (prüfen, nicht raten): Tipp während die Leiste weg-/hereinfährt (nicht berührbar?), Tipp wartet auf
`scanHoldUntil`/`drawPending`/`yieldIfScrolling` und geht verloren, `TouchWatcher` hält einen Tipp für einen Wischer,
Klick über Bedienungshilfen schlägt fehl (YouTube beschäftigt) und der Ersatz-Tipp fehlt, YouTube schluckt den ersten Tipp nach
einem Fling (auch beim Original – vergleichen!).
- Viele Tipps messen: 0/100/300/600 ms nach einem Wischer, während die Liste ausrollt, während unsere hereinfährt, mit
  Mini-Player, auf Startseite/Abos/Du, klassisch und modern. Jeder Tipp: Seite gewechselt? Protokoll (`FuckShorts`,
  `FShortsTrace`): Tipp angekommen, Klick geschickt, Ergebnis.
- Ziel: **jeder Tipp kommt an**, mindestens so zuverlässig wie beim Original.

## 4. Endtest "fertiges Produkt" (Pixel 10, hell UND dunkel, klassisch UND modern)
Jede Aufnahme Bild für Bild auswerten, Treffer immer ansehen (Fehlalarme kommen vor). Für jeden Punkt: echte sichtbar? flüssig?
Knöpfe gehen? Zahlen in die Tabelle.
- **Leiste:** Lage/Höhe/Farben/Profilbild passen zum Pixel 10 (falls nicht: anpassen); Scrollen lang (≥ 60 s) auf Startseite,
  Abos, Du, mit Mini-Player; Tabs je 10×; Abos von Startseite und Du; Video öffnen/verlassen (Zurück-Taste, Geste, Runterwischen,
  mit Werbung); Mini-Player auf/zu/schliessen; Plus → Kamera → X/Zurück (Fotos-Frage nur mit Zurück); Suche (Lupe, Text,
  Suchen, Zurück); Suchfilter; ⋮-Menü; Werbe-⋮; Werbung → Google Play/Chrome (nichts installieren); Benachrichtigungen und
  Schnelleinstellungen auf/zu; Home und zurück; App wechseln; App-Übersicht; Drehen; Bildschirm aus/an; Short antippen
  (geht sofort zu); Short per Link + Weiterwischen; Abos-Regal; App-Update auf gescrollter Seite; Schutz pausieren und wieder
  an (Code "Ningeningetimer").
- **Startseiten-Regal** (⋮ → "Kein Interesse") ist noch NIE geprüft: wenn eins kommt, unbedingt testen.
- **App selbst (Design V2):** Einrichtung von vorne ("Run setup again"), Hinweis/Details, Paywall (Testmodus, nichts echt
  kaufen), Startseite, Einstellungen (Sprache wechseln, hell/dunkel, Leisten-Wahl, Support-ID), Code-Feld, Ausschalt-Fenster.
  Systemschrift gross (z. B. 130 %) – nichts abgeschnitten. Liste alles auf, was unfertig oder hässlich wirkt.
- Neues Pixel-10-Verhalten (andere Android-Version) gesondert aufschreiben.

## 5. Regeln (unverändert)
- Nie `am force-stop app.fshorts`, kein `pm clear`, nichts löschen/posten/kaufen/melden/installieren (ausser unserer App),
  keine Berechtigungen ohne Niklas, nie `am switch-user`. Nie blind tippen (vorher prüfen, was vorne ist; Wischer am Rand).
  Nie auf Werbung oder einen Mini-Player mit Werbung tippen, ausser genau dafür (dann nur schliessen). In der Kamera nichts
  speichern. `uiautomator dump` nie während einer Aufnahme. Mess-Schalter am Ende wieder `INFO`.
- Handy-Einstellungen (Drehen, Wachbleiben, Schrift) am Ende zurückstellen.

## 6. Am Schluss
- CLAUDE.md: Abschnitt "Pixel 10 (Datum)" mit Gerätedaten, Ursachen in einfachen Worten, Tabellen (Messung | ohne Dienst |
  Build 263 | nachher) und (Test | Ergebnis | behoben?).
- Bericht `docs/terminal-bericht-pixel10.md`: Build-Nummer, Commit, Ergebnis, was offen ist, und eine klare Antwort:
  **"Leiste bereit für den Play Store: ja / nein, weil …"**.
- Fertigen Build auf dem Pixel 10 lassen (Dienst an, freigeschaltet), alles gepusht.
- Niklas kurz und einfach erklären, mit Zahlen.
