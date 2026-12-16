# Runensteine, Verstärkungen und Fassungen

Unser Skill-Edelstein-System (Mechanik eng an großen Action-RPGs, eigene Namen). Fenster: **Taste G**.

## So funktioniert es
| Ding | Woher | Wofür |
|---|---|---|
| Roher Runenstein (Stufe 1–20) | Monster (höhere Gebiete = höhere Stufe), Händler (Stufe 1) | Zu einem neuen Skill schleifen **oder** einen Skill um 1 Stufe heben |
| Roher Verstärkungsstein (Rang I–III) | Monster, Händler (Rang I) | Zu einer Verstärkung dieses Rangs oder darunter schleifen |
| Kleiner / Großer / Meisterhafter Fassungsmeißel | Monster (Groß ab Gebietsstufe 3, Meisterhaft ab 6) | Fassungen eines Skills 2→3, 3→4, 4→5 |
| Schleifstaub | Monster | +5 % Qualität (max. 20 %), je 1 % = 1 % mehr Schaden |

## Regeln
- Jeder Skill startet mit **2 Fassungen**. In jeder Fassung steckt eine Verstärkung.
- Jede Verstärkung steckt nur in **einem** Skill. Aus einer **Familie** (z. B. Mehrfachgeschoss I/II/III, Weiter Radius/Verdichtung) nur eine pro Skill.
- **Stufe +1** verbraucht den kleinsten rohen Runenstein, dessen Stufe mindestens so hoch ist wie die neue Stufe.
- Skill-Stufe braucht Charakterstufe: (Stufe − 1) × 3, also Stufe 20 = Charakterstufe 57.
- Skills haben eine Mindeststufe zum Schleifen: Eisdorn ab 3, Glutatem ab 5, Donnerschlag ab 8, Funkenschwarm ab 11.
- Skills bekommen keine Erfahrung mehr. Alte Spielstände behalten ihre Stufe und bekommen 2 oder 3 Fassungen.

## Dateien
- `src/ReplicatedStorage/Skills.luau` – Skills, Verstärkungen (mit Rang und Familie), Werte-Rechnung
- `src/ReplicatedStorage/Edelsteine.luau` – rohe Steine, Meißel, Schleifstaub, alle Regeln, Drop-Würfel
- `src/ServerScriptService/Edelsteine.server.luau` – nimmt die Knöpfe entgegen (Remote `Edelstein`)
- `src/StarterPlayer/StarterPlayerScripts/Fertigkeiten.client.luau` – das Fenster
- Test: `tests/test_edelsteine.luau`
