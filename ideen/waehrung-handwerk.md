# Währung, Handwerk und Beutefilter

> Stand 16.12.2026. Mechanik angelehnt an große Action-RPGs, aber mit eigenen Namen und eigenen Symbolen.
> Gold bleibt für Händler und Ausbildung. Die eigentliche Beute-Währung verändert Items.

## Seltenheit, Item-Level und Stufen

- **Seltenheiten:** Gewöhnlich (weiß, 0 Eigenschaften), Magisch (blau, höchstens 1 Vorsilbe + 1 Nachsilbe),
  Selten (gelb, höchstens 3 + 3), Legendär (orange, 5–6 starke Eigenschaften). Dazu einzigartige Boss-Items.
- **Item-Level** (Zahl unten rechts im Kästchen): kommt vom Gebiet (Gebiet 1 ≈ 1–9, Gebiet 2 ≈ 13–21, Gebiet 3 ≈ 25–33,
  Gebiet 4 ≈ 37–45, Bosse +4). Es entscheidet, welche **Stufen** einer Eigenschaft möglich sind.
- **Stufen T6 … T1** (T1 = beste): T1 gibt es erst ab Item-Level 50. Kleine Prozentwerte (z. B. kritische Trefferchance)
  haben weniger Stufen. Zahlen in `Items.TierAb`, `Items.TierFaktor`, `Items.TierGewicht`.

## Die Währung

| Währung | Wirkung |
|---|---|
| Funkenstaub | Gewöhnlich → Magisch (1 Eigenschaft) |
| Glimmsplitter | Magisch: + 1 Eigenschaft |
| Kronsiegel | Magisch → Selten, + 1 Eigenschaft |
| Wandelsand | Gewöhnlich → Selten mit 4 Eigenschaften |
| Runenkern | Selten: eine zufällige Eigenschaft raus, eine neue rein |
| Sternträne | Selten: + 1 Eigenschaft |
| Leerenasche | Magisch/Selten: eine zufällige Eigenschaft raus |
| Segensperle | Zahlen aller Eigenschaften neu (in ihrer Stufe) |
| Blutopal | Verderben: Zufall (nichts / eine stärker / alle Zahlen neu / Zusatz-Eigenschaft), danach unveränderbar |
| Schicksalsmünze | Gewöhnlich: 15 % Legendär, sonst zerfällt das Item |
| Bannkristall | Selten (4+ Eigenschaften): eine Eigenschaft wird gebannt und bleibt für immer |
| Essenzen (6 Sorten) | Magisch → Selten mit einer sicheren Eigenschaft (Leben, Glut, Frost, Sturm, Krit, Rüstung) |
| Härteöl / Nietblech | Qualität für Waffen / Rüstungsteile (+5 / +2 / +1 % je nach Seltenheit, höchstens 20 %) |
| Splitter | Aus dem Zerlegen. 10 Stück werden von selbst zu 1 Funkenstaub, Kronsiegel oder Schicksalsmünze |

- **Drops:** Chance und Häufigkeit oben in `Waehrung.luau` (`DropChance`, `Gewicht`, `AbStufe`).
- **Händler** verkauft nur die einfachen Sorten (alles mit `Preis`).
- **Amboss** (Lobby, F): links Item wählen, Mitte alle Details mit Spannen, rechts Währung anklicken.
  Heller Rand = passt gerade, Maus drauf erklärt, warum nicht.
- **Inventar:** Reiter „Währung“ zeigt alles, der Gürtel die 6 wichtigsten.

## Beutefilter (Taste O, oder Knopf „Filter“ im Inventar)

- Voreinstellungen: Alles, Normal, Streng (ohne weiße Items, Gold ab 15), Sehr streng (nur Seltenes und Wertvolles).
- Einzeln: jede Seltenheit, häufige Währung, Splitter, Gold-Mindestmenge, Mindest-Item-Level für weiße/blaue Items,
  Lichtsäulen, eigene Klänge.
- Ausgeblendetes bleibt liegen (drüberlaufen hebt es auf), mit **Alt** sieht man seinen Namen blass.
- Klänge: Je kostbarer, desto heller (Wert 1–5 der Währung, Seltenheit der Items).

## Testen ohne Studio

`python3 tests/handwerk_buendeln.py . > /tmp/handwerk.luau && luau /tmp/handwerk.luau`
