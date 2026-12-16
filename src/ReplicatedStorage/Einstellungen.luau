-- Gemeinsame Werte, die Server UND Client lesen können.
-- Verwenden mit: local Einstellungen = require(game.ReplicatedStorage.Einstellungen)

local Einstellungen = {
	StartLeben = 100,
	SpielName = "Mein erstes Spiel",

	-- Gold, mit dem jeder Spieler startet
	StartGold = 0,

	-- Lebenspunkte eines Monsters
	MonsterLeben = 100,
}

return Einstellungen
