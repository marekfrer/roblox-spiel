# Aufstiegsklassen (Plan und Anleitung)

Mechanik eng angelehnt an große Action-RPGs, alle Namen, Knoten und Grafiken eigen.

## Ablauf für den Spieler
1. **Klasse wählen** (neuer Bildschirm): Figur auf dem Sockel, 4 Medaillons, rechts Werte, Start-Skill und die zwei späteren Aufstiegsklassen.
2. **Prüfung der Ahnen** (Taste **U** → rechts „Betreten“, nur in der Stadt):
   - runde Ahnenhalle, 3–5 Monsterwellen, vor jeder Welle ein neuer **Fluch** (schneller, mehr Leben, Glutboden …)
   - **Ehre** (Leiste oben): jeder Treffer kostet Ehre, leer = verloren. Nach jeder Welle +20 Ehre.
   - am Ende der Boss **Der Ahnenwächter** (3 Phasen, rote Bodenwarnungen)
   - erstes Mal geschafft = **+2 Aufstiegspunkte**
3. Nach der ersten Prüfung **Aufstiegsklasse wählen** (das Fenster öffnet sich von selbst in der Stadt).
4. **Aufstiegsbaum**: Start + 3 Zweige mit je 4 Knoten (klein → bedeutend → klein → bedeutend). Höchstens 8 Punkte, also nie alles.

| Prüfung | Bedingung | Wellen |
|---|---|---|
| I | Boss des Nebelmoors besiegt | 3 |
| II | Glutkönig besiegt | 3 |
| III | Stufe 25 | 4 |
| IV | Stufe 35 | 5 |

## Die acht Aufstiegsklassen
| Klasse | Aufstieg A | Aufstieg B |
|---|---|---|
| Wächter | Koloss (Leben, Rüstung, schwere Treffer, Block) | Kriegsherold (Kriegsruf, Siegesrausch, Explosionen) |
| Klingentänzer | Schattenklinge (Krit, Hinrichten, Ausweichen) | Sturmläufer (Kettenblitz, Tempo, Abklingzeit) |
| Runenwirker | Frostweber (Einfrieren, Eispanzer) | Zeitbieger (Abklingzeit, Manakosten, Zeitumkehr) |
| Aschenrufer | Glutfürst (Brand, Glutexplosion) | Aschenpriester (Blutmagie, Lebensraub, Blutrausch) |

## Dateien
- `src/ReplicatedStorage/Aufstieg.luau` – alle Daten und Regeln (Bäume, Mechaniken, Prüfungen, Flüche, Ehre)
- `src/ServerScriptService/Aufstieg.server.luau` – wählen, Knoten nehmen, zurücksetzen
- `src/ServerScriptService/Pruefung.server.luau` – Ahnenhalle, Wellen, Flüche, Ehre, Wächter
- `src/StarterPlayer/StarterPlayerScripts/Aufstieg.client.luau` – Fenster (Taste U)
- `src/StarterPlayer/StarterPlayerScripts/PruefungHud.client.luau` – Ehre-Leiste und Wellen
- `src/StarterPlayer/StarterPlayerScripts/Klassenwahl.client.luau` – neue Klassenwahl
- Mechaniken wirken in `Werte.luau` (A_…-Werte), `Kampf.luau` (mehr Schaden, Siege, Block, Zeitumkehr), `SkillDienst` und `Leiste` (Manakosten, Abklingzeit, Blutmagie)
- Gespeichert: `Aufstieg`, `AufstiegPassiv`, `Pruefungen` in `Spielstand.FELDER`
- Test: `tests/test_aufstieg.luau`

## Neue Aufstiegsklasse oder Knoten?
In `Aufstieg.Liste` eintragen. Neue Mechanik: Namen in `Aufstieg.Mechaniken` ergänzen und in `Kampf.luau` mit `a(player, "Name")` benutzen.
