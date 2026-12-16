# Endspiel: Atlas und Karten (Plan)

> 16.12.2026. Mechanik eng an großen Action-RPGs (Vorbild: das Endspiel von PoE2), Namen und Grafik eigen.

## Ziel
Nach Akt I soll es endlos weitergehen: immer neue, zufällige Gebiete, steigende Stufen, ein großes Ziel (Endboss).

## Bausteine
| Teil | Datei | Was es macht |
|---|---|---|
| Atlas | `ReplicatedStorage/Atlas.luau` | 47 Knoten in 11 Spalten, Wege dazwischen, fester Zufall. Landschaft je Ecke (Felder, Moor, Höhle, Glut), Kartenbosse (~jeder 4.), 3 Festungen, Weltenriss. Regeln: offen = Start oder Nachbar eines abgeschlossenen Knotens. |
| Karten | `ReplicatedStorage/Karten.luau` | Karte = Stufe 1–16, Seltenheit (gewöhnlich/magisch/selten), 0–5 Eigenschaften. Jede Eigenschaft macht es gefährlicher und gibt mehr Beutemenge/-seltenheit. Alle Zahlen oben in der Datei. |
| Server | `ServerScriptService/Endspiel.server.luau` | Karte öffnen (nur in der Stadt), Gebiet bauen (GebietBau mit eigenem Zufall und Platz), Monsterpacks mit Karten-Eigenschaften, Ziel, Versuche, Belohnung, Karten-Drops, Verschmelzen, Atlas-Boni. |
| Atlas-Ansicht | `StarterPlayerScripts/AtlasAnsicht.luau` | Reiter „Endspiel“ der Weltkarte (N): Atlas links, Kartenbeutel rechts, Atlas-Boni. |
| Anzeige | `StarterPlayerScripts/KartenHud.client.luau` | Tafel oben rechts in einer Karte: Stufe, Ziel, Versuche, Eigenschaften. |

## Ablauf
1. Glutkönig besiegt → Endspiel-Reiter frei, 3 Karten (Stufe 1) geschenkt.
2. Atlas: Karte wählen, offenen Knoten anklicken, „Karte öffnen“. Die Karte wird verbraucht.
3. Gebiet = Landschaft und Monster des Knotens + zufällige Form/Aufteilung, Stärke nach Kartenstufe.
4. Ziel: normale Knoten = alle markierten seltenen Monster; Totenkopf = Kartenboss; Festung = Wächter (Kernsplitter); Weltenriss = Endboss (braucht 3 Kernsplitter, keine Karte).
5. Geschafft → Knoten abgeschlossen, Nachbarn offen, 1–3 neue Karten, Portal heim. 3 Tode (Versuche) = Karte verloren.
6. Monster und Truhen lassen Karten fallen (gleiche Stufe, manchmal +1; Bosse öfter höher). Nach dem Glutkönig selten auch in Akt I.
7. Verschmelzen: 3 Karten einer Stufe → 1 magische Karte der nächsten Stufe.
8. Atlaspunkte (Kartenboss 1, Festung 2, Endboss 3) → Atlas-Boni (Kartenfund, Stufe hoch, Beute, Gold, Erfahrung, Gruppengröße, +1 Versuch, seltene Karten). Zurücksetzen jederzeit in der Stadt.

## Ideen für später
- Verderben von Karten (Corruption) mit Währungen aus dem Handwerk-Thread.
- Eigene Boss-Abläufe (BossDaten.luau) für Festungswächter und Endboss.
- Mehr Landschaften, sobald Akt II gebaut ist.
