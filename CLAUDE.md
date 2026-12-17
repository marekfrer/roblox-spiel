# Hinweise für Claude

- Roblox-Spiel, Skripte in Luau, synchronisiert mit Rojo (`default.project.json`).
- Marek ist Einsteiger: Code kommentieren (auf Deutsch), Schritte einfach erklären.
- Dateiendungen: `.server.luau` = Script, `.client.luau` = LocalScript, `.luau` = ModuleScript.
- Spielidee steht in `ideen/konzept.md`, Recherche in `recherche/notizen.md`.
- Speichern: Alles, was dauerhaft bleiben soll, als Attribut am Spieler ablegen und in `Spielstand.FELDER` (src/ServerScriptService/Spielstand.luau) eintragen. Formatänderung → `VERSION` erhöhen + Migration. Test: `tests/test_spielstand.luau`.
- Aufstiegsklassen: Daten in `src/ReplicatedStorage/Aufstieg.luau`, Plan `ideen/aufstieg-masterprompt.md`. Neue Mechanik = Name in `Aufstieg.Mechaniken` + Wirkung in `Kampf.luau`. Test: `tests/test_aufstieg.luau`.
