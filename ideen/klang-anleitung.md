# Sound und Musik: so funktioniert es

Alle Töne und die Musik stehen in **einer** Datei: `src/ReplicatedStorage/Klaenge.luau`.

## Woher kommen die Töne?

Aus der Audio-Bibliothek, die Roblox selbst für **alle** Spiele freigegeben hat (Creator Store → Audio):

- Geräusche von **ProSoundEffects** (Namen enden auf „(SFX)“)
- Musik von **APMOfficial**

Diese Töne darf jedes Roblox-Spiel kostenlos benutzen. Beim Start prüft das Spiel jede Nummer.
Lädt eine nicht, steht im Ausgabe-Fenster (Output) `[Klaenge] Nicht ladbar: …`, und das Spiel nimmt
einen eingebauten Ersatz-Ton. Kaputt geht dabei nichts.
Wenn alles klappt, steht dort `[Klaenge] Alle … Töne und Musikstücke geladen.`

## Die Dateien

| Datei | Was sie macht |
|---|---|
| `src/ReplicatedStorage/Klaenge.luau` | Liste aller Töne (Name → Nummern), Musik pro Gebiet, Lautstärken, Prüfung beim Start |
| `src/StarterPlayer/StarterPlayerScripts/Musik.client.luau` | Spielt Lobby-, Gebiets- und Boss-Musik mit Überblenden. **Taste M** = Musik an/aus |
| `src/StarterPlayer/StarterPlayerScripts/Klangwelt.client.luau` | Monster (Knurren, Grummeln, Tod), Boss (Brüllen, Phasen, Tod), Gold, Portal, eigener Tod |

Kampf-, Skill-, Beute- und Fenster-Töne werden von den bisherigen Skripten über ihre Namen abgespielt
(`Animationen`, `Trefferfeedback`, `VfxSpieler`, `SchwertVfx`, `Beute`, `Oberflaeche`, `UiStil`).

## Wann klingt was?

| Name | Wann |
|---|---|
| Schwerthieb, Schwung, Wucht | Schwert-Combo und Skills |
| Treffer, Kritisch, Blut | du triffst ein Monster (kritisch: heller Metallklang dazu) |
| SpielerGetroffen | ein Monster trifft dich |
| Einschlag, Splitter | Bodenbruch, Stampfer |
| Zauber, Eis, Blitz, Explosion | Zauber und Element-Treffer |
| Rolle, Trank | Ausweichrolle (Leertaste), Trank trinken (1/2) |
| MonsterAngriff, MonsterLaut, MonsterTod, Koerperfall | Monster holen aus, grummeln, sterben |
| BossBruellen, BossAngriff, BossTod | Boss erscheint/neue Phase, Angriff, Tod |
| Gold, Beute, BeuteSelten, Jubel, Stufe | Gold, Beute fällt, Kauf, Stufenaufstieg |
| Portal, SpielerTod | Gebiet wechseln, eigene Figur stirbt |
| UiKlick, UiOeffnen | Knöpfe und Fenster |

## Einen Ton oder ein Musikstück tauschen

1. In Studio: **Ansicht → Werkzeugkasten (Toolbox)**, oben **Audio** wählen und suchen.
2. Rechtsklick auf einen Ton → **Asset-ID kopieren**.
3. In `Klaenge.luau` beim passenden Namen die Nummer in `ids` ersetzen (oder dazuschreiben:
   mehrere Nummern = zufällige Abwechslung). Musik steht weiter unten unter `Klaenge.Musik`.

## Lautstärke

Ganz oben in `Klaenge.luau`: `Gesamt`, `Effekte`, `Musik`, `Oberflaeche` (0 = stumm, 1 = normal).
`NurEingebaut = true` spielt zum Vergleich nur die alten eingebauten Roblox-Töne.
