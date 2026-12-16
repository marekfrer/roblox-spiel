# Mein erstes Roblox-Spiel

Die Skripte liegen hier als normale Dateien. So kann Claude sie direkt lesen und schreiben,
und **Rojo** überträgt sie automatisch in Roblox Studio.

## Was liegt wo?

| Ordner / Datei | Wofür |
|---|---|
| `src/ServerScriptService/` | Skripte, die auf dem **Server** laufen (Spielregeln, Punkte, Runden). |
| `src/StarterPlayer/StarterPlayerScripts/` | Skripte, die bei **jedem Spieler** laufen (Steuerung, Anzeigen). |
| `src/ReplicatedStorage/` | **Gemeinsamer** Code und Einstellungen für Server und Spieler. |
| `src/Workspace/` | Objekte in der **Spielwelt**, z. B. `Wiese.model.json` (die grüne Wiese, auf der die Lobby steht). Den Startpunkt der Stadt und die Gebiete baut `Gebiete.server.luau` beim Start. Gereist wird über den Wegpunkt in der Stadt bzw. die Weltkarte (Taste N). |
| `default.project.json` | Sagt Rojo, welcher Ordner wohin in Roblox Studio gehört. Nur ändern, wenn ein neuer Bereich dazukommt. |
| `ideen/` | Spielkonzept und Ideensammlung. Start: `konzept.md`. |
| `recherche/` | Links, Tutorials, Notizen. |
| `assets/` | Eigene Bilder, Sounds und Modelle (Originale, bevor du sie in Roblox hochlädst). |
| `CLAUDE.md` | Kurze Hinweise, damit Claude sofort weiß, wie das Projekt aufgebaut ist. |

**Dateinamen merken:**
- `Name.server.luau` → wird zu einem *Script* (Server)
- `Name.client.luau` → wird zu einem *LocalScript* (Spieler)
- `Name.luau` → wird zu einem *ModuleScript* (Baustein, den andere Skripte mit `require` laden)
- `Name.model.json` → wird zu einem *Objekt* (z. B. ein Part). Darin stehen seine Eigenschaften: Größe, Position, Farbe, Material.

Karte, Gebäude und Objekte kannst du weiterhin ganz normal in Roblox Studio bauen. Rojo lässt alles in Ordnung, was nicht in `src/` steht
(die Baseplate und alles, was du selbst in Studio baust, bleibt also erhalten).

> Achtung: Objekte, die aus `src/Workspace/` kommen (wie die Wiese), änderst du in der Datei, nicht in Studio.

## Steuerung im Spiel

Linke/rechte Maustaste und Q, E, R, F = Skills · Leertaste = Rolle · 1/2 = Tränke · T = zurück in die Lobby ·
I = Inventar · G = Fertigkeiten · P = Passivbaum · N = Weltkarte · Tab = Gebietskarte (im Gebiet) · F = Händler/Truhe/Amboss/Wegpunkt in der Lobby · Alt = Beute-Namen · Esc = Fenster zu.
Mehr dazu in `ideen/konzept.md`.

## Rojo mit Roblox Studio verbinden (einmalig)

1. **Roblox Studio** installieren: https://create.roblox.com
2. **Visual Studio Code** installieren: https://code.visualstudio.com
3. In VS Code links auf *Extensions* klicken und **„Rojo“** (von evaera) installieren.
4. Diesen Ordner `roblox-spiel` in VS Code öffnen (*Datei → Ordner öffnen*).
5. Unten in der Statusleiste auf **Rojo** klicken. Beim ersten Mal installiert die Erweiterung
   Rojo und das **Roblox-Studio-Plugin** für dich. Danach `default.project.json` auswählen und starten.
6. In Roblox Studio eine neue leere Baseplate öffnen, oben den Reiter **Plugins → Rojo** öffnen
   und auf **Connect** klicken.

Ausführliche offizielle Anleitung: https://create.roblox.com/docs/projects/rojo

Fertig. Jede Änderung an einer Datei in `src/` erscheint jetzt sofort in Studio.
Drück in Studio auf **Play**: Im Output-Fenster sollte „… ist dem Spiel beigetreten!“ stehen.

> Wichtig: Skripte nur in den Dateien ändern, nicht in Studio. Sonst überschreibt Rojo deine Änderung.
> Speichere das Spiel in Studio trotzdem regelmäßig (*Datei → Speichern unter Roblox*), damit deine gebaute Karte erhalten bleibt.

## Mit Claude arbeiten

- Sag einfach, was passieren soll („Gib Spielern beim Beitreten 100 Münzen“). Claude schreibt oder ändert die passende Datei in `src/`.
- Neue Ideen in `ideen/konzept.md` eintragen. So weiß Claude immer, worauf das Spiel hinausläuft.
- Fehlermeldungen aus dem Output-Fenster von Studio einfach reinkopieren.
