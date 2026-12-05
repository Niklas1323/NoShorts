# Terminal-Auftrag: Scrollen ruckelt/langsamer + Knöpfe gehen manchmal nicht (Pixel 9) – VOR dem Tablet-Test

Niklas schreibt Deutsch (Schweiz, "ss"), will sehr einfache Erklärungen. Rückmeldung von Niklas mit Build 263 (Commit
20cd7d7, Stand nach `docs/terminal-prompt-scrollen.md`):
1. **"Auf der YouTube-Startseite scrollt es viel langsamer"** (fühlt sich träge/ruckelig an).
2. **"Manchmal gehen die Knöpfe nicht"** (unsere Leiste: Tipp tut nichts).
Er ist nicht sicher, ob es am Handy liegt. Zuerst herausfinden, OB und WARUM, dann beheben. Nichts am Aussehen und
nichts an den Scroll-Animationen ändern, die Niklas abgenommen hat – ausser es ist nachweislich die Ursache.

## 1. Vorbereitung
- `git pull` auf `claude/intelligent-volta-4lochv` (kein Force-Push, Commits "Terminal: …", klein und sofort pushen).
- Lies in `CLAUDE.md` den Abschnitt "19.–30.11.2026 … Scrollen wie das Original" und `docs/terminal-bericht-scrollen.md`.
- Pixel 9, Benutzer Leon (u0), nie `am switch-user`. Frag Niklas, ob er die Fehler auf **Leon oder Niklas (u10)** gesehen hat
  und bei welchen Knöpfen / auf welcher Seite. Er hat Build 263 von GitHub installiert.

## 2. Verdacht 1: Unsere Abfragen bremsen YouTube beim Scrollen
Jede Bedienungshilfen-Abfrage (`refresh()`, `getBoundsInScreen` über IPC, `findAccessibilityNodeInfosBy…`, Baum lesen) wird in
**YouTubes Haupt-Thread** beantwortet – genau der Thread, der beim Scrollen die Bilder zeichnet. Seit dem Scroll-Auftrag fragen
wir beim Wischen sehr oft:
- `probeLoop` (`runDirectionProbe`): alle `DIR_PROBE_STEP_MS` = **8 ms** / `EARLY_STEP_MS` 8 ms ein `refresh()` + Lage, dazu
  `barCheck` (alle 16–60 ms), bis `DIR_MAX_MS` 4 s nach dem Finger.
- `startPresenceProbe`: alle `PRESENCE_BUSY_STEP_MS` 16 ms / 25 ms, 1,5 s bzw. 10 s nach Berührung.
- Zusammen bis ~150 Abfragen pro Sekunde an YouTube, während YouTube 60–120 Bilder/s zeichnen muss.

**Messen (Pflicht, Zahlen festhalten):**
- `adb shell dumpsys gfxinfo com.google.android.youtube reset`, dann eine feste Wisch-Reihe auf der Startseite
  (z. B. 20 Wischer, langsam/mittel/schnell gemischt, gleiche `input swipe`-Befehle), dann
  `adb shell dumpsys gfxinfo com.google.android.youtube` → "Janky frames", 50th/90th/99th percentile, "Slow UI thread".
  Dazu `framestats` wenn nötig.
- Dasselbe **ohne unseren Dienst** (`supp an` aus `tools/pixel-test/leon.sh` bzw. Dienst kurz aus und danach mit exakt
  gleicher Liste wieder an – nie `force-stop`), und mit dem Stand **vor** dem Scroll-Auftrag (z. B. Build 254 / Commit d7226f0)
  als Vergleich.
- Dazu Bildschirmaufnahme: wie weit fliegt die Liste bei gleichem Wischer (Fling-Weg) mit/ohne unseren Dienst? "Scrollt
  langsamer" kann auch heissen, dass Flings kürzer werden.
- Bildwiederholrate prüfen (Pixel 9 hat 120 Hz / "Smooth Display"): läuft YouTube mit uns noch mit 120 Hz?

**Wenn wir die Ursache sind:** Abfragen beim Wischen stark reduzieren, ohne dass die echte Leiste sichtbar wird. Ideen (messen,
nicht raten): Takt an die Bildrate koppeln statt 8 ms (höchstens 1 Abfrage pro Bild, besser jedes 2.), Presence-Probe während
`probeLoop` aus (beide fragen gleichzeitig), nach erkannter Richtung/Entscheidung sofort aufhören statt bis 4 s weiterzufragen,
`TYPE_VIEW_SCROLLED` (scrollDeltaY) wo möglich statt Abfragen, gemessene Liste nicht jedes Mal `refresh()`. Danach jank-Zahlen
mit/ohne Dienst gleich (Ziel: kein messbarer Unterschied) UND die Scroll-Tests aus dem letzten Auftrag wiederholen (echte nie
sichtbar, Hereinfahren/Wegfahren wie vorher).

## 3. Verdacht 2: Knöpfe gehen manchmal nicht
- Mögliche Ursachen (prüfen, nicht raten): Tipp kommt, während die Leiste gerade weg-/hereinfährt (`scrollAway`, `scrollRise`,
  `pendingRise`, `sunk`) und nicht berührbar ist; Tipp wartet auf `scanHoldUntil`/`drawPending`/`yieldIfScrolling` und wird
  verworfen; `TouchWatcher` (eigener Thread) hält einen Tipp für den Anfang eines Wischers; Klick über Bedienungshilfen schlägt
  fehl, weil YouTube gerade beschäftigt ist, und der Ersatz-Tipp fehlt; Tipp direkt nach dem Scrollen (Liste noch in Bewegung,
  YouTube schluckt den ersten Tipp – passiert auch im Original!).
- Messen: viele Tipps unter echten Bedingungen – direkt nach einem Wischer (0, 100, 300, 600 ms danach), während die Liste noch
  ausrollt, während unsere Leiste hereinfährt, mit Mini-Player, auf Startseite/Abos/Du, klassisch und modern. Jeder Tipp: hat
  sich die Seite geändert? Protokoll `adb logcat -s FuckShorts` + `FShortsTrace` pro Tipp (Tipp angekommen? Klick geschickt?
  Ergebnis?). Zum Vergleich dasselbe beim Original (Dienst aus): schluckt YouTube den ersten Tipp nach einem Fling auch?
- Beheben so, dass jeder Tipp auf unsere Leiste ankommt, mindestens so zuverlässig wie beim Original.

## 4. Regeln (unverändert)
- Nie `am force-stop app.fshorts`, kein `pm clear`, nichts löschen/posten/kaufen/melden, keine Berechtigungen ohne Niklas.
  Nie blind tippen (vorher prüfen, was vorne ist; Wischer am Rand x 120–300). Nie auf Werbung oder einen Mini-Player mit
  Werbung tippen. `uiautomator dump` nie während einer Aufnahme. Mess-Schalter am Ende wieder `INFO`.

## 5. Am Schluss
- CLAUDE.md-Eintrag mit Tabelle (Messung | ohne Dienst | Build 263 | nachher), Ursache in einfachen Worten.
- Kurzer Regressionstest: Scrollen (echte nie sichtbar), Tabs, Video öffnen/verlassen, Plus, Suche, ⋮, Benachrichtigungen.
- Bericht `docs/terminal-bericht-ruckeln.md` (Build-Nummer, Commit). Fertigen Build auf dem Pixel lassen, alles gepusht.
- Niklas kurz und einfach erklären: lag es an der App, was wurde geändert, mit Zahlen.
