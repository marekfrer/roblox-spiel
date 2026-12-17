# Gruppenspiel und Handel

## So testest du es in Roblox Studio (2 Spieler auf einem PC)
1. Oben den Reiter **Test** öffnen.
2. Bei **Clients und Server** „2 Spieler“ einstellen und **Start** klicken.
   Es gehen 3 Fenster auf: ein Server und zwei Spieler (Player1, Player2).
3. Im Fenster von Player1 **L** drücken → bei Player2 **Einladen**.
4. Im Fenster von Player2 erscheint oben „… lädt dich in eine Gruppe ein“ → **Annehmen**.
   Links erscheint bei beiden die **Gruppenleiste** (Name, Ort, Leben).
5. Player1 reist per Weltkarte (**N**) in ein Gebiet. Player2 öffnet **L** → **Hinreisen**
   (oder reist per Weltkarte ins gleiche Gebiet) und landet beim Mitspieler.
6. Handeln: **L** → **Handeln** beim anderen Spieler → der andere nimmt an.
   Items anklicken, Gold eintippen (Enter), Währung mit Links-/Rechtsklick. Beide klicken **Einverstanden**.

## Regeln (alle Zahlen in `src/ReplicatedStorage/Gruppenregeln.luau`)
- Bis zu 6 Spieler pro Gruppe. Wer einlädt, ist Anführer (♛). Anführer kann entfernen und die Krone weitergeben.
- Jede Gruppe hat ihre **eigene Kopie** eines Gebiets. Allein = Gruppe aus einer Person.
  Weitere Kopien werden bei Bedarf gebaut (gleiches Aussehen, 2400 Studs versetzt).
- Gesperrte Gebiete: Ist die eigene Gruppe schon dort, darf man mit.
- Monster und Bosse: +70 % Leben und +10 % Schaden pro zusätzlichem Spieler.
- Beute: Jeder bekommt **eigene** Beute (fremde Beute ist unsichtbar). Erfahrung teilt sich mit Bonus
  (2 Spieler je 70 %, 3 Spieler je 60 % …). Reichweite 150 Studs.
- Kontrollpunkte, Truhen, Schreine und Boss-Sieg gelten für die ganze Gruppe; jeder schaltet das nächste Gebiet frei.
- Der Boss setzt sich erst zurück, wenn niemand aus der Gruppe mehr in der Arena lebt.
- Endspiel-Karten: Mitspieler können per „Hinreisen“ nachkommen, ohne eigene Karte. Versuche gelten für alle,
  der Atlas-Fortschritt zählt für den, der die Karte geöffnet hat.
- Handel: Jede Änderung setzt „Einverstanden“ bei beiden zurück, danach 2 Sekunden Sperre.
  Angelegte Items kann man nicht handeln. Der Server prüft alles beim Tausch noch einmal.

## Dateien
| Datei | Aufgabe |
|---|---|
| `ReplicatedStorage/Gruppenregeln.luau` | alle Zahlen |
| `ServerScriptService/Gruppen.luau` | Gruppen verwalten, Beute-Empfänger, Reisen zu Mitspielern |
| `ServerScriptService/GruppenDienst.server.luau` | Remote „Gruppe“ |
| `ServerScriptService/Handel.server.luau` | Remote „Handel“, prüft und tauscht |
| `StarterPlayerScripts/Gruppe.client.luau` | Gruppenleiste, Fenster (L), Einladung, fremde Beute ausblenden |
| `StarterPlayerScripts/Handel.client.luau` | Handelsfenster und Anfrage |
| `Gebiete.server.luau`, `Endspiel.server.luau` | Läufe gehören jetzt einer Gruppe |
