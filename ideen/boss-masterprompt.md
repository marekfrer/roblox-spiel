# Bosskämpfe – Plan

Ziel: Jeder Boss fühlt sich an wie ein eigener, lesbarer Kampf (Vorbild: große Action-RPGs; Mechaniken als
Genre-Idee übernommen, Namen, Grafik und Angriffe selbst gebaut).

## Regeln für alle Bosse
1. **Intro** (3,2 s): Kinobalken, Kamera schwenkt auf den Boss, Name + Titel groß. Boss ist unverwundbar.
2. **Boss-Leiste oben**: Name, Titel, Lebensbalken mit Phasen-Marken (66 % / 33 %), Wucht-Leiste,
   Phase (I–III), Zustand (Erschöpft / Betäubt / Unverwundbar) und Zeit bis zur Raserei.
3. **Bodenwarnungen** für jeden großen Angriff: Kreis, Linie, Fächer (Kegel), Ring (Donut), halbe Arena.
4. **Ausweichen lohnt sich**: Wer mit der Rolle durch einen Einschlag rollt, wird nicht getroffen und bekommt
   **Konter** (4 s, +25 % Schaden). Nach großen Angriffen ist der Boss **erschöpft** (+30 % Schaden).
5. **Phasen** bei 66 % und 33 %: Brüllen, kurz unverwundbar, Phasenangriff, Gehilfen. Jede Phase hat eigene Angriffe.
6. **Raserei** nach 150–240 s: schneller, kürzere Pausen, mehr Schaden, hängt Angriffe aneinander.
7. **Eigene Beute**: 2 einzigartige Items je Boss (feste Eigenschaften, Spruch). Erster Sieg pro Sitzung = sicher, sonst 40 %.

## Die vier Bosse
| Boss | Titel | Phase I | Phase II (neu) | Phase III (neu) | Gehilfen |
|---|---|---|---|---|---|
| Der Erntebrecher | Schnitter der verdorrten Felder | Doppelschnitt, Fächerschnitt, Sprung | Erntekreis (nah ran, dann raus) | Feldbrand (eine Lücke sicher) | Strohknechte |
| Der Moorfürst | Herr der ertrunkenen Toten | Salve, Sumpfblasen, Stampfer | Moorgriff, Abtauchen | Flutwelle (Hälfte, dann andere Hälfte) | Moorleichen |
| Die Höhlenmutter | Brutkönigin der Tiefe | Netzschuss, Kristallregen, Eiablage, Sprung | Deckenflucht, Kristallstern | mehr Eier, Kristallstern | Spinnlinge (aus Eiern) |
| Der Glutkönig | Herrscher der Esse | Glutspalt, Meteorschauer, Stampfer, Feuerfläche | Lavawelle, Glutsäulen | Hammerschlag (halbe Arena brennt) | Glutbrut |

## Einstellen
`Einstellungen.luau`: BossIntro, BossWutStandard, BossWutSchaden, BossEinzigartigChance, KonterDauer, KonterBonus.
Neue Angriffe/Reihenfolge je Boss: `BossDaten.luau`. Bosse ohne Eintrag (z. B. Endspiel) nutzen `def.Angriffe`.

## Noch offen / Ideen
- Boss-eigene Arena-Gefahren (z. B. Säulen, hinter denen man Schutz sucht).
- Echte Animationen für einzelne Angriffe (jetzt: vorhandene Aushol-Posen Schlag/Stampfer/Wurf/Ruf/Sprung).
- Siege dauerhaft speichern (erster Sieg zählt im Moment nur pro Sitzung).
