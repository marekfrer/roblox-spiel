# UI-Masterprompt: „Eisen & Bronze“

> Stand: 16.12.2026. Diesen Plan hat Claude für sich selbst geschrieben und danach Punkt für Punkt umgesetzt.
> Stimmungsvorbild: die Städte und Menüs großer Action-RPGs (dunkel, verziert, Gold/Bronze, kleine schwarze
> Namensschilder über Dingen). **Nur Inspiration:** keine fremden Bilder, Logos, Namen oder 1:1-Layouts.
> Alles ist aus einfachen Roblox-Bausteinen (Frame, UIStroke, UIGradient, BillboardGui) selbst gebaut,
> es braucht keine hochgeladenen Bilder.

## Auftrag (so habe ich ihn mir gestellt)

Du bist UI-Designer und Luau-Entwickler für „Aschenwacht“, ein düsteres Action-RPG in Roblox (Rojo).
Überarbeite die **gesamte** Oberfläche so, dass sie wie aus einem Guss wirkt: schwer, ornamental und dunkel
in Menüs, aber im Kampf schlank und gut lesbar. Halte dich an diese Regeln:

1. **Ein Stil-Modul für alles.** Jede Farbe, Schrift und jedes Zierelement kommt aus
   `ReplicatedStorage/UiStil.luau`. Kein Skript baut eigene Rahmen „von Hand“.
2. **Alte Funktionen bleiben benutzbar.** `UiStil.fenster`, `knopf`, `text`, `rahmen`, `infoKasten`,
   `menueKnopf` … behalten ihre Namen und Parameter, damit nichts kaputtgeht. Neues kommt dazu.
3. **Spiel-Logik nicht anfassen.** Nur Aussehen ändern. Kampf, Server-Werte, Remotes bleiben gleich.
4. **Dateien des 3D-Modell-Threads meiden** (`Modelle.luau`, `MonsterBauer.luau`, `Schwert.server.luau`,
   `Animationen.luau`, `MonsterAnimation.client.luau`). Monster-Namensschilder werden deshalb auf dem
   Gerät des Spielers umgestaltet statt im Server-Skript.
5. **Lesbarkeit vor Schmuck.** Text hat immer genug Kontrast (heller Text auf fast schwarzem Grund).
6. **Kleine Bildschirme.** HUD und Fenster schrumpfen automatisch (UIScale), damit auch 1366 × 768 passt.
7. **Kommentare auf Deutsch**, einsteigerfreundlich, jede Datei beginnt mit einer kurzen Erklärung.

## Stilbibel

**Farben**

| Name | Farbe | Wofür |
|---|---|---|
| Eisen | `#141210` | Fensterhintergrund |
| Eisen hell | `#26221F` | Felder, Einsätze |
| Bronze | `#7A5C34` | Rahmen |
| Gold (matt) | `#B8975A` | Titel, Zierrauten, aktive Ränder |
| Gold hell | `#E6C88C` | Hover, wichtige Zahlen |
| Pergament | `#D6CCB8` | normaler Text |
| Grau | `#968C80` | leiser Text |
| Blau | `#8CAAFF` | Eigenschaften/Werte |
| Rot | `#C8463C` | Warnungen |

**Schriften:** Titel `Fantasy`, Namensschilder und Überschriften `Garamond` (in GROSSBUCHSTABEN),
Fließtext und Zahlen `Merriweather`.

**Zierelemente (alle aus Frames gebaut)**

- *Dreifacher Rahmen:* außen dunkle Eisenkante, Mitte Bronze, innen eine feine Goldlinie.
- *Eckbeschläge:* in jeder Ecke eine goldene Raute mit zwei kurzen Goldleisten entlang der Kanten und
  einer Niete. Wirkt wie beschlagenes Metall.
- *Kopfleiste:* dunkles Band oben im Fenster, Titel in gesperrten Großbuchstaben, links und rechts
  auslaufende Goldlinien mit Rauten, darunter eine Trennlinie.
- *Trenner:* Goldlinie, die zu den Seiten ausblendet, Raute in der Mitte.
- *Namensschild:* kleines, fast schwarzes Rechteck mit dünnem hellem Rand und heller Großbuchstaben-
  Schrift. Größe bleibt auf dem Bildschirm gleich, egal wie weit weg.

## Arbeitspakete

### A. Stil-Modul `UiStil.luau` (Grundlage)
- Neue Farbpalette (alte Namen bleiben als Verweis erhalten).
- `zierrahmen(element)` mit dreifachem Rahmen und Eckbeschlägen; `verzieren` ruft das auf.
- `kopfleiste(fenster, titel)` mit gesperrtem Titel und Ornamenten.
- `fenster(gui, titel, breite, hoehe, seite)`: neu mit `seite` = `"mitte"`, `"links"` oder `"rechts"`
  (Panels am Rand wie in ARPGs), automatischer Verkleinerung, Aufgleit-Animation und leisem Klang.
  Schließen-Knopf als goldene Raute mit X.
- `knopf`: Metallplatte mit heller Oberkante, Rand glüht bei Maus golden, drückt sich beim Klick ein.
  `rahmen()` merkt sich die Wunschfarbe, damit Hover sie nicht überschreibt.
- `einsatz(element)`: vertiefte dunkle Fläche (für Listen, Raster, Werte).
- `infoKasten`: Kopfband in Seltenheitsfarbe, Eckrauten, dritter Parameter `kopf`.
- `namensschild(teil, text, optionen)`: Namensschild für die 3D-Welt (Server und Gerät).
- `hudSkala(element)`: verkleinert HUD-Teile auf kleinen Bildschirmen.
- `menueKnopf`: Knöpfe in einer verzierten **Menüleiste unten in der Mitte** (Lobby) mit Tasten-Plakette.

### B. HUD unten (`Kugeln.client.luau`, `Leiste.client.luau`)
- Größere Kugeln (148 px) in einer Fassung: Bronze-Ring, dunkler Außenring, Nieten, eine
  Zierkrone oben. Zahlen auf einer kleinen Plakette über der Kugel.
- **Sockelleiste:** dunkles Metallband zwischen den Kugeln mit Goldkante und Nieten, darauf die
  Erfahrungsleiste über die ganze Breite und die Stufe.
- Tränke als Fläschchen in beschlagenen Fassungen auf dem Sockel.
- Skill-Plätze als vertiefte Fassungen, Taste als kleine Plakette unten, Abklingzeit-Schleier mit
  goldener Kante, gedrückte Taste leuchtet.

### C. HUD oben (`Hud.client.luau`)
- Gebietsname oben rechts auf einer verzierten Tafel.
- Zielanzeige oben Mitte: Namensplatte, Lebensbalken mit Bronzefassung und Rauten an den Enden,
  Wucht-Leiste darunter. Bosse bekommen eine breitere, prächtigere Leiste.
- Wirkungen oben links als kleine beschlagene Kästchen mit Anfangsbuchstaben und ablaufendem Schleier.
- Titelkarte beim Gebietswechsel mit Ornamenten links und rechts.

### D. Nachrichten (`Oberflaeche.client.luau`)
- Nachrichten als Banner: dunkles Band, das zu den Seiten ausläuft, Goldlinien darüber und darunter.
- Jubel (Upgrade, neues Level) als großes goldenes Banner.
- Lobby-Menü wandert von links in die verzierte Menüleiste unten.

### E. Fenster
- Inventar: Panel **rechts**, Ausrüstungs-„Puppe“ und Werte in Einsätzen.
- Händler: Panel **links** (so kann man gleichzeitig ins Inventar schauen).
- Truhe, Amboss, Fertigkeiten, Passivbaum: Mitte, alle mit dem neuen Rahmen.
- Item-Felder: vertieft, Seltenheitsschimmer, Rand in Seltenheitsfarbe.
- Item-Infokasten: Kopfband in Seltenheitsfarbe (wie ein Siegel), Werte darunter.
- Klassenwahl: Karten mit Zierrahmen und Kopfband in Klassenfarbe.

### F. Welt-Beschriftungen
- `Bauhelfer.schild` (Händler, Truhe, Amboss, Portale, Rückweg) → schwarze Namensschilder.
- **Aktionshinweise** (`Aktionshinweise.client.luau`, neu): statt der Roblox-Standardanzeige
  erscheint am Objekt eine Plakette `[F] Handeln · Händler`. Klicken geht auch.
- **Monster-Namensschilder** (`Namensschilder.client.luau`, neu): Platte hinter dem Namen,
  Lebensbalken mit Rand und Verlauf. Nur auf dem Gerät, Server-Skript bleibt unverändert.
- **Beute-Labels** (`Beute.luau`): Namensschild mit Rand in Seltenheitsfarbe.

### G. Schadenszahlen (`Trefferfeedback.client.luau`)
- Standardmäßig **an** (Schalter `Einstellungen.Schadenszahlen`).
- Farbe nach Element, kritische Treffer groß und golden mit kurzem Wackeln, tödliche Treffer etwas größer.
- Zahlen fliegen im Bogen leicht zur Seite, damit sich viele Zahlen nicht stapeln.
- Eigener erlittener Schaden als kleine rote Zahl über der Figur.

## Teil H: Inventar und HUD nach Mareks Vorlage (zweiter Durchgang)

Vorlage: Screenshots von Inventar und HUD aus PoE2. Mechanik und Aufteilung eng daran,
Grafik und Namen eigen (nur Frames, keine Bilder, keine CanvasGroups).

**Inventar** (Panel rechts, Reiter „Ausrüstung“ / „Charakterwerte“):
1. Oben die Ausrüstungsfigur vor einem dunklen Relief (Nische mit Säulen, Wächterin mit Flügeln).
   Waffe links = Set I, Waffe rechts = Set II, darüber Reiter I / II. Dazwischen Helm, Amulett,
   Brust, zwei Ringe, Handschuhe, Gürtel, Stiefel. Die Waffe des inaktiven Sets ist abgedunkelt.
2. Darunter der Gürtel: Lebens- und Manatrank mit Ladungsstrichen, daneben eigene Fächer
   für die Verbrauchsgüter mit Stückzahl (nicht mehr im Raster), rechts das Gold.
3. Darunter das Beute-Raster (12 × 5), ganz unten die Aktionsleiste.
4. Waffen-Sets: Platz `Waffe2`, aktives Set als `_Set` in der Ausrüstung, Remote `WaffenWechsel`,
   Taste X. `Inventar.angelegt` liefert unter „Waffe“ immer die aktive Waffe.

**HUD**:
1. Größere Kugeln (168 px) in einer Prunkfassung mit vier Zacken.
2. Aus jeder Fassung ragt ein Metallarm zur Mitte. Links darauf die zwei Tränke mit
   Ladungsstrichen und das Menü (3 × 2 kleine Knöpfe; Händler und Klasse nur in der Lobby).
3. Rechts die Skill-Leiste in zwei Reihen (oben Q E R, unten Maustasten und F), darüber
   die Waffen-Set-Anzeige I / II mit Taste X.
4. Die Mitte unten bleibt frei: nur eine dünne Erfahrungsleiste ganz unten, die Stufe klein darüber.

## Abnahme (Checkliste zum Testen in Studio)

1. Lobby: Menü links unten neben den Tränken, Namensschilder über Händler/Truhe/Amboss/Portalen.
2. Vor dem Händler: Plakette „[F] Handeln“. F oder Klick öffnet das Händler-Panel links.
3. I öffnet das Inventar rechts. Maus auf ein Item: Infokasten mit farbigem Kopfband.
4. Im Gebiet: Kugeln mit Prunkfassung und Armen, zweireihige Skill-Leiste, Tränke mit Ladungen, X wechselt das Waffen-Set. Treffer zeigen Zahlen.
5. Monster: Namensplatte und Lebensbalken. Boss: große Leiste oben.
6. Kleines Fenster (z. B. 1366 × 768 in Studio-Geräteansicht): nichts überlappt.

## Mögliche nächste Schritte (nicht in diesem Paket)

- Echte gemalte Rahmen-Texturen als 9-Slice-Bilder. Dafür müssten Bilder erzeugt und in Roblox
  hochgeladen werden (Asset-Manager in Studio). Der Code ist so gebaut, dass man sie später in
  `UiStil` an einer Stelle einsetzen kann.
- Minikarte oben rechts, Symbole für Skills und Items statt Textkürzel.
