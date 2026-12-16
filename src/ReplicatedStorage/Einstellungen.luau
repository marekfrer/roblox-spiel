-- Einstellungen.luau
-- Alle wichtigen Zahlen des Spiels an EINER Stelle.
-- Server und Spieler-Geräte lesen sie mit:
--   local Einstellungen = require(game.ReplicatedStorage.Einstellungen)
--
-- Tipp: Hier kannst du gefahrlos Zahlen ändern, um das Spiel leichter
-- oder schwerer zu machen. Speichern, und Rojo schickt es nach Studio.

local Einstellungen = {
	SpielName = "Mein erstes Spiel",

	-- SPIELER
	StartLeben = 100, -- Lebenspunkte ohne Upgrades
	StartGold = 0, -- Gold, mit dem ein neuer Spieler startet

	-- CHARAKTERWERTE (Grundwerte ohne Ausrüstung und Passivbaum)
	StartMana = 50, -- Mana für Fähigkeiten
	ManaProSekunde = 4, -- so schnell lädt sich Mana wieder auf
	LebenProCharakterStufe = 6, -- jede Charakterstufe gibt etwas Leben ...
	ManaProCharakterStufe = 3, -- ... und Mana
	GrundKrit = 5, -- 5 % Chance auf einen kritischen Treffer
	KritFaktor = 1.5, -- kritische Treffer machen 1,5-mal so viel Schaden
	RuestungsKonstante = 120, -- Rüstung R verringert Schaden um R / (R + 120), höchstens 75 %
	LaufTempo = 16, -- normale Laufgeschwindigkeit in Roblox

	-- KLASSEN: Jede Klasse hat eigene Grundwerte, eine Stärke bei den Fähigkeiten
	-- und einen eigenen Startpunkt im Passivbaum.
	Klassen = {
		{
			Id = "Klingentaenzer",
			Name = "Klingentänzer",
			Beschreibung = "Schnell und tödlich. Schlägt schneller zu, trifft öfter kritisch, rollt öfter.",
			Farbe = Color3.fromRGB(220, 70, 60),
			Werte = { Angriffstempo = 10, Krit = 5, Tempo = 5 },
			RolleAbklingFaktor = 0.5, -- Ausweichrolle lädt doppelt so schnell
		},
		{
			Id = "Waechter",
			Name = "Wächter",
			Beschreibung = "Ein Bollwerk. Viel Leben und Rüstung, sein Wirbelschlag ist größer und stärker.",
			Farbe = Color3.fromRGB(210, 170, 80),
			Werte = { Leben = 40, Ruestung = 30 },
			WirbelFaktor = 1.4, -- Wirbelschlag: mehr Schaden und Reichweite
		},
		{
			Id = "Runenwirker",
			Name = "Runenwirker",
			Beschreibung = "Meister der Runen. Viel Mana, seine Glutgeschosse sind stark und explodieren größer.",
			Farbe = Color3.fromRGB(90, 150, 255),
			Werte = { Mana = 50, ManaReg = 3 },
			GeschossFaktor = 1.6, -- Glutgeschoss: mehr Schaden und Explosion
		},
	},

	-- ERFAHRUNG UND STUFEN
	-- Benötigte Erfahrung für die nächste Stufe = ErfahrungsBasis * Stufe ^ ErfahrungsKurve
	ErfahrungsBasis = 40,
	ErfahrungsKurve = 1.6,
	MaxStufe = 40,

	-- SCHWERT
	SchwertSchaden = 25, -- Schaden pro Schlag ohne Upgrades (100 Leben / 25 = 4 Schläge)
	SchwertReichweite = 7, -- wie weit das Schwert reicht (in Studs, 1 Stud ≈ Breite eines Legosteins)
	SchwertAbklingzeit = 0.35, -- Sekunden Pause zwischen zwei Schlägen

	-- UPGRADES (im Shop in der Lobby)
	SchadenProStufe = 10, -- so viel mehr Schaden bringt jede Schaden-Stufe
	LebenProStufe = 25, -- so viel mehr Leben bringt jede Leben-Stufe
	SchadenPreisStart = 10, -- Preis der ersten Schaden-Stufe (nach 2 Monstern bezahlbar)
	LebenPreisStart = 10, -- Preis der ersten Leben-Stufe
	PreisFaktor = 1.5, -- jede Stufe kostet so viel mal mehr als die davor

	-- MONSTER (gilt für alle Level)
	MonsterAbklingzeit = 1, -- Sekunden zwischen zwei Treffern eines Monsters
	MonsterSichtweite = 90, -- ab dieser Entfernung bemerkt es dich

	-- WELLEN
	WellenProLevel = 3, -- so viele Wellen muss man schaffen
	PauseZwischenWellen = 3, -- Sekunden Pause nach einer Welle

	-- COMBO: Schläge kurz hintereinander bilden eine Kette, der 3. Schlag ist stärker
	ComboZeit = 1.0, -- so viele Sekunden darf zwischen zwei Schlägen liegen
	ComboFinaleFaktor = 1.6, -- der 3. Schlag macht 1,6-mal so viel Schaden

	-- MONSTER-ANGRIFF: Monster holen sichtbar aus, bevor sie zuschlagen (man kann ausweichen!)
	MonsterAusholZeit = 0.4,

	-- FÄHIGKEITEN
	WirbelMana = 20, -- Mana-Kosten
	GeschossMana = 12,
	GeschossSchadenFaktor = 1.3,
	GeschossTempo = 90,
	GeschossAbklingzeit = 0.6,
	RolleUnverwundbar = 0.35, -- Sekunden ohne Schaden während der Ausweichrolle
	WirbelSchadenFaktor = 1.5, -- Wirbelschlag (Q) macht 1,5-mal so viel Schaden wie ein Schlag
	WirbelRadius = 12, -- trifft alle Monster in diesem Umkreis
	WirbelAbklingzeit = 6, -- Sekunden, bis man ihn wieder benutzen kann
	SprungTempo = 75, -- Sprung nach vorne (E): wie schnell
	SprungAbklingzeit = 4,
	-- HEILTRANK (Taste R)
	TrankHeilung = 0.5, -- heilt die Hälfte der Lebenspunkte
	TrankMax = 3, -- so viele Ladungen passen in die Flasche
	KillsProTrank = 4, -- nach so vielen besiegten Monstern gibt es eine Ladung zurück
	TrankAbklingzeit = 1,

	-- BEUTE (Loot): Waffen, die Monster fallen lassen
	BeuteChance = 0.25, -- 25 % der Monster lassen etwas fallen (Bosse immer)
	BeuteLebensdauer = 60, -- Sekunden, bis Beute am Boden verschwindet
	InventarPlaetze = 30, -- so viele Waffen passen ins Inventar
	-- Seltenheiten: Chance = wie oft (Anteile), Bonus = zusätzlicher Schaden der Waffe (in Level 1)
	Seltenheiten = {
		{ Name = "Gewöhnlich", Farbe = Color3.fromRGB(200, 200, 200), Chance = 60, BonusMin = 2, BonusMax = 6 },
		{ Name = "Magisch", Farbe = Color3.fromRGB(90, 130, 255), Chance = 28, BonusMin = 7, BonusMax = 14 },
		{ Name = "Selten", Farbe = Color3.fromRGB(255, 220, 70), Chance = 10, BonusMin = 15, BonusMax = 25 },
		{ Name = "Legendär", Farbe = Color3.fromRGB(255, 120, 30), Chance = 2, BonusMin = 30, BonusMax = 45 },
	},
	BeuteBonusProLevel = 0.6, -- in Level 2 gibt es 60 % mehr Bonus, in Level 3 120 % mehr …

	-- ELITE-MONSTER: magische (1 Eigenschaft) und seltene (2 Eigenschaften) Monster
	MagischChance = 0.12, -- pro Monster, steigt mit Welle und Level
	SeltenChance = 0.04,
	EliteBonusProWelle = 0.03,

	-- MONSTERARTEN: Abwandlungen der normalen Monster eines Levels.
	-- Faktor = mal so viel wie normal, Plus = so viel mehr.
	MonsterArten = {
		Flink = { Vorsilbe = "Flinker ", LebenFaktor = 0.6, SchadenFaktor = 0.7, TempoPlus = 7, Groesse = 0.8, GoldFaktor = 1 },
		Brocken = { Vorsilbe = "Schwerer ", LebenFaktor = 2.5, SchadenFaktor = 1.8, TempoPlus = -3, Groesse = 1.4, GoldFaktor = 2.5 },
	},
	-- Ab welcher Welle kommen sie, und wie oft (0.25 = jedes vierte Monster)?
	FlinkAbWelle = 2,
	FlinkAnteil = 0.25,
	BrockenAbWelle = 3,
	BrockenAnteil = 0.2,

	-- BOSS am Ende jedes Levels (nach der letzten Welle)
	BossLebenFaktor = 12,
	BossSchadenFaktor = 2,
	BossGoldFaktor = 15,
	BossGroesse = 2.2,

	-- LEVEL
	-- Jedes Level hat eigene Monster-Werte. Ein neues Level = ein neuer Eintrag hier
	-- (und in Level.server.luau ein Aussehen dafür).
	Level = {
		{
			Name = "Verfallene Felder",
			MonsterName = "Moderling",
			MonsterLeben = 100,
			MonsterSchaden = 10,
			MonsterTempo = 10, -- ein Spieler läuft 16
			MonsterFarbe = Color3.fromRGB(110, 70, 55),
			AugenFarbe = Color3.fromRGB(255, 90, 30), -- glühende Augen
			PortalFarbe = Color3.fromRGB(255, 140, 50), -- Farbe des Portals in der Lobby
			MonsterProWelle = 3, -- Welle 1 = 3 Monster, Welle 2 = 4, Welle 3 = 5
			GoldProMonster = 5,
			BonusGold = 20, -- Extra-Gold, wenn man das Level schafft
			BossName = "Der Moorfürst",
		},
		{
			Name = "Dunkle Höhle",
			MonsterName = "Höhlengeist",
			MonsterLeben = 300,
			MonsterSchaden = 20,
			MonsterTempo = 12,
			MonsterFarbe = Color3.fromRGB(75, 55, 95),
			AugenFarbe = Color3.fromRGB(80, 220, 255),
			PortalFarbe = Color3.fromRGB(110, 90, 255),
			MonsterProWelle = 4,
			GoldProMonster = 15,
			BonusGold = 75,
			BossName = "Die Höhlenmutter",
		},
		{
			Name = "Glutfeste",
			MonsterName = "Glutdämon",
			MonsterLeben = 800,
			MonsterSchaden = 35,
			MonsterTempo = 13,
			MonsterFarbe = Color3.fromRGB(90, 30, 25),
			AugenFarbe = Color3.fromRGB(255, 200, 50),
			PortalFarbe = Color3.fromRGB(255, 50, 30),
			MonsterProWelle = 5,
			GoldProMonster = 40,
			BonusGold = 250,
			BossName = "Der Glutkönig",
		},
	},
}

return Einstellungen
