-- Gemeinsame Werte, die Server UND Client lesen können.
-- Verwenden mit: local Einstellungen = require(game.ReplicatedStorage.Einstellungen)
--
-- Tipp: Hier kannst du gefahrlos Zahlen ändern, um das Spiel leichter
-- oder schwerer zu machen. Speichern, und Rojo schickt es nach Studio.

local Einstellungen = {
	StartLeben = 100,
	SpielName = "Mein erstes Spiel",

	-- Gold, mit dem jeder Spieler startet
	StartGold = 0,

	-- SCHWERT
	SchwertSchaden = 25, -- Schaden pro Schlag (100 Leben / 25 = 4 Schläge pro Monster)
	SchwertReichweite = 7, -- wie weit das Schwert reicht (in Studs, 1 Stud ≈ Breite eines Legosteins)
	SchwertAbklingzeit = 0.35, -- Sekunden Pause zwischen zwei Schlägen

	-- MONSTER
	MonsterLeben = 100, -- Lebenspunkte eines Monsters
	MonsterSchaden = 10, -- Schaden, wenn es dich berührt
	MonsterAbklingzeit = 1, -- Sekunden zwischen zwei Treffern des Monsters
	MonsterTempo = 10, -- Laufgeschwindigkeit (ein Spieler läuft 16)
	MonsterSichtweite = 60, -- ab dieser Entfernung bemerkt es dich
	GoldProMonster = 5, -- Gold für ein besiegtes Monster
}

return Einstellungen
