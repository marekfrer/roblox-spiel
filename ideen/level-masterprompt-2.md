# Level-Masterprompt 2: Offene Gebiete wie in großen Action-RPGs

> Stand: 16.12.2026. Nachfolger von `level-masterprompt.md` (Raumkette mit Wellen).
> Mareks Wunsch: Das Leveldesign soll näher an das Gameplay von Path of Exile 2 rücken.
> Videos konnte ich nicht ansehen. Die Grundlage sind Artikel, Layout-Guides und ein Interview mit dem
> Lead Map Designer. Übernommen werden nur **Layout-Prinzipien**. Namen, Formen und Assets sind eigene.

## Was die Recherche zeigt (Prinzipien)

1. **Zonen sind Landschaften, keine Räume.** Wege winden sich durch Gelände, begrenzt von Klippen,
   Felsen, dichtem Bewuchs und Ruinen. Die Begrenzungen sind organisch, es gibt keine geraden Mauern.
2. **Jede Zone hat eine wiedererkennbare Grundform.** Beispiele sind ein gewundener Pfad, ein U, ein Ring
   um eine Mitte und eine Raute mit vier Orten. Der Zufall dreht und spiegelt nur, die Logik bleibt gleich.
3. **Der Ausgang bzw. Boss liegt meist gegenüber dem Eingang.** Vor dem Boss liegt oft ein **enger Trichter**,
   danach eine eigene **Arena** mit erkennbarem Rand. Ein Nebeltor schließt sich beim Betreten.
4. **Nebenziele liegen in Ecken, an Wänden und hinter Landmarken:** Schatztruhen, Schreine,
   Elite-Lager. Sie lohnen den Umweg, sind aber freiwillig.
5. **Monster stehen in Gruppen in der Welt** (Packs aus normalen, magischen, seltenen Gegnern), nicht in Wellen.
   Sie werden aktiv, wenn man näher kommt.
6. **Kontrollpunkte** gliedern die Zone (psychologische Etappen, Rückkehr nach dem Tod).
   Ein **Wegpunkt** am Eingang verbindet mit der Weltkarte.
7. **Lesbarkeit durch Umgebung:** Licht (Laternen, Fackeln, leuchtende Kristalle) entlang des Hauptwegs
   zeigt die Richtung. Nebenwege sind dunkler, haben aber eine eigene Landmarke am Ende.
8. **Nicht zu groß.** Zu lange Zonen fühlen sich zäh an. Ziel: 4–6 Minuten pro Gebiet.
9. **Breite Wege, gut lesbar aus der Schulterkamera.** Klippen sind hoch genug zum Begrenzen,
   aber der Weg ist mindestens 18 Studs breit.

## Umsetzung

**Bauweise:** Das Gebiet ist erst ein massiver Felsblock aus Terrain. Wege und Lichtungen werden
mit „Luft“ herausgeschnitten. So entstehen von selbst unregelmäßige Klippenränder. In der Höhle bleibt
oben Fels stehen, das ergibt eine echte Höhlendecke. Felsvorsprünge in die Wege brechen die Kanten auf,
oben auf den Klippen stehen Bäume, Ruinen und Felszacken.

**Grundformen je Gebiet** (`Einstellungen.Level[n].Form`):

| Gebiet | Form | Ablauf |
|---|---|---|
| Verfallene Felder | **Pfad** | gewundener Weg nach Norden, 2 Nebenpfade zur Seite |
| Nebelmoor | **Ring** | zwei Wege links und rechts um einen Felsen, treffen sich vor dem Boss |
| Dunkle Höhle | **Raute** | Gang zur großen Haupthöhle, von dort drei Abzweige (Westen, Osten, Norden zum Boss) |
| Glutfeste | **U** | links hoch, oben quer, rechts herunter, die Arena liegt nahe am Eingang |

**Bausteine:**
- Lichtung (aus 2–3 überlappenden Kreisen, organisch), Weg (Breite 20, Nebenweg 15, Trichter 11)
- Wegpunkt (grüner Stein) am Start, 2 Kontrollpunkte (Runenstein) auf dem Hauptweg
- Nebenpfad-Enden: **Schatztruhe** (F: Beute), **Schrein** (F: volle Heilung und Tränke),
  **Elite-Lager** (seltener Anführer plus Truhe)
- Monster-Packs auf Lichtungen und Wegstücken, erwachen in 70 Studs Nähe
- Boss-Arena: runder Platz mit Säulenring, Feuern und Nebeltor am Trichter

**Anzeige:** Die Leiste oben rechts zeigt jetzt Kontrollpunkte ◆◆, den Boss ☠ und „Nebenpfade 1/2“.

## Regeln
- `Modelle.luau`, `MonsterBauer.luau`, Sound- und UI-Dateien nicht anfassen.
- Deko weiter über `Modelle.dekoAufstellen` (echte Modelle, wenn vorhanden).
- Zahlen zum Feintunen in `Einstellungen.luau` (`Form`, `PackGroesse`, `PackAktivierung`, `Nebenpfade`).

## Ausbau 2: Was PoE2 ausmacht (Recherche) und was wir davon übernehmen

Quellen: Entwickler-Interviews und Artikel zu Kampf- und Bossdesign (PC Gamer, Maxroll, Epic-Store-Artikel), Monster-Datenbanken.

- **Bewusster Kampf statt Bildschirm leerfegen:** Monster halten ein paar Treffer aus, Angriffe werden angekündigt, Ausweichrolle ohne Abklingzeit. Bei uns: Ausholzeit der Monster, Rolle, Boss-Bodenwarnungen (gab es schon).
- **Seltenheit der Monster:** normal (weiß), magisch (blau, 1 Eigenschaft), selten (gelb, bis 4 Eigenschaften, eigener Name). Magische kommen oft als ganze Gruppe. Bei uns: Elite-Stufe 2 und 3 aus MonsterBauer.
- **Bosse:** lesbare Muster, mehrere Phasen, „hart aber fair“, eine eigene Arena. Bei uns: 3 Phasen in Bosse.luau, Nebeltor-Arena.
- **Zonen:** Form erkennbar, Wahrzeichen zum Orientieren, Lager, in denen Monster „wohnen“, Nebenwege mit Belohnung.

### Umsetzung
- **Pack-Arten** (`Einstellungen.PackArten`, Anteile je Gebiet in `Level[i].Packs`): Horde, Gemischt (Schützen hinten), Magisch, Selten (Anführer + Gefolge), Rufer (mit Leibwache). Aufstellung: Nahkämpfer zum Spieler hin, Fernkämpfer dahinter.
- **Schwierigkeit:** `Einstellungen.Schwierigkeit` = Leicht/Normal/Schwer. Werte je Gebiet geglättet (Leben 70 → 170 → 330 → 640). Pro Kontrollpunkt +7 % Leben/Schaden und mehr Elite. Jeder Boss hat eigene Stärke (erster Boss = Lehrmeister).
- **Glaubwürdige Landschaft:** Monsterlager mit Lagerfeuer und Dingen je Thema (Bauern, Gruft, Mine, Kriegslager), Wahrzeichen an großen Lichtungen (Mühle, Gruft, Kristallherz, Stollen, Esse, Ruine, Bogen), Deko an allen Wegrändern, doppelt so viel Deko in Lichtungen und auf den Klippen. Neue Stücke in `GebietDeko.luau`; echte Modelle mit gleichem Namen in `ModellListe.Deko` ersetzen die Bausteine automatisch.

### Balancing-Rechnung (Schätzung, nicht im Spiel gemessen)
| Gebiet | Spielerstufe beim Betreten | Schaden ca. | Treffer pro normalem Monster | Boss-Leben | Bosskampf ca. |
|---|---|---|---|---|---|
| Felder | 1 | 25–30 | 2–3 | 700 | 40–60 s |
| Nebelmoor | 5–6 | 45 | 4 | 2 210 | 60–80 s |
| Dunkle Höhle | 9–10 | 70 | 4–5 | 4 950 | 80–100 s |
| Glutfeste | 12–13 | 110 | 5–6 | 10 240 | 100–140 s |

Erfahrung: ca. 100–130 Monster pro Gebiet (13–24 Lager). Pro Kontrollpunkt werden Monster 7 % stärker.
Zu schwer oder zu leicht? Zuerst `Schwierigkeit` in Einstellungen umstellen, dann `MonsterLeben` des Gebiets.

### Leistung
Gemessen mit einer Test-Attrappe (ohne Studio): je Gebiet 770–1 330 Teile, 39–63 Lichter (fast alle ohne Schatten).
Gebiete, in denen niemand spielt, liegen im ServerStorage und kosten den Geräten nichts.
