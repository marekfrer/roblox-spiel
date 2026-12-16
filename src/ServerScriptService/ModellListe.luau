-- ModellListe.luau (ModuleScript)
-- Liste der 3D-Modelle, die das Spiel beim Start selbst aus dem Roblox Creator Store lädt.
--
-- Wie es funktioniert:
--   * Links steht der Name, den das Spiel sucht (siehe ideen/3d-modelle-anleitung.md).
--   * Rechts steht die Asset-ID aus dem Creator Store (die Zahl in der Adresse
--     create.roblox.com/store/asset/<ID>).
--   * Liegt in assets/modelle schon eine eigene .rbxm-Datei mit demselben Namen, gewinnt die Datei.
--   * Damit das Laden klappt, muss in Studio eingeschaltet sein:
--     Datei > Spieleinstellungen > Sicherheit > "Laden von Assets Dritter zulassen".
--     Ist es aus (oder fehlt das Modell), baut das Spiel wie bisher aus einfachen Teilen.
--   * Ein Modell gefällt dir nicht? Zeile löschen oder eine andere ID eintragen.
--
-- Alle Modelle unten sind GRATIS, von bestätigten Erstellern, und werden ohne Skripte benutzt
-- (Modelle.luau löscht jedes Skript, Roblox schaltet sie beim Laden zusätzlich ab).
-- Optional: Groesse = Faktor, Drehung = Vector3 in Grad (falls ein Modell schief oder rückwärts steht).

return {
	Monster = {
		-- Gesucht wird zuerst der Monstername, dann die Rolle. Bosse: erst ihr Name, dann "Boss".
		-- Figuren mit Roblox-Gliedern (R15/R6) bewegen Arme und Beine mit, andere wippen nur.

		-- ROLLEN (Rückfall, wenn ein Monster keinen eigenen Eintrag hat)
		Schuetze = { Id = 122791226924662 }, -- "Skeleton Archer" von cube3D
		Rufer = { Id = 117869469646294 }, -- "Zombie necromancer 2.0"
		Schildtraeger = { Id = 1661172793 }, -- "Nomad Knight"
		Boss = { Id = 3128959806 }, -- "Iron Slayer Giant Edition"
		-- (Stuermer liegt als Datei in assets/modelle/Monster/Stuermer.rbxm)

		-- GEBIET 1: Friedhof / Felder
		Knochenschleuderer = { Id = 12453844708 }, -- "Skeleton R15 NPC"
		Grabrufer = { Id = 515039619 }, -- "Grim Reaper" (Kapuze, Sense)
		["Der Erntebrecher"] = { Id = 99694495898453 }, -- "scarecrow demon npc" (gebückter Unhold)

		-- GEBIET 2: Moor
		Moorleiche = { Id = 13433723427 }, -- "Rusher Zombie" (graue Leiche)
		Irrlicht = { Id = 18492639691 }, -- "Halt (Upgraded)" (blau leuchtender Geist)
		["Totenglöckner"] = { Id = 95522665 }, -- dunkle Kapuzengestalt
		["Der Moorfürst"] = { Id = 91057266 }, -- "Swamp Monster"

		-- GEBIET 3: Höhle
		["Höhlengeist"] = { Id = 116747336189954 }, -- "Shadow Wraith"
		Kristallspucker = { Id = 73540370698506 }, -- "Crystal Golem" (violett)
		Schildkriecher = { Id = 140194727263101 }, -- Panzerkäfer
		["Die Höhlenmutter"] = { Id = 3106168039 }, -- "Spider Queen Model"

		-- GEBIET 4: Glutfeste
		["Glutdämon"] = { Id = 117979265315342 }, -- "Fire Demon"
		["Aschenschütze"] = { Id = 1698366439 }, -- "Skeleton (with fire)"
		Glutpriester = { Id = 447249008 }, -- rot verhüllte Gestalt
		["Basaltwächter"] = { Id = 1178243897 }, -- "Lava Golem"
		["Der Glutkönig"] = { Id = 140425344286198 }, -- "lava-demon-overlord"
	},
	Deko = {
		Saeule = { Id = 97347773660840 }, -- "Broken Column" von cube3D
		ToterBaum = { Id = 139664456469994 }, -- "Dead Forest Tree Model"
		Grabstein = { Id = 13809675550 }, -- "Gravestones" von zaragosa126
		Fels = { Id = 9217425479 }, -- "Rock realistic" (bemoost) von omarllollo
		Zelt = { Id = 834305317 }, -- "Medieval Pelt Tent" von UndoneBuilder
		Galgen = { Id = 98518613582138 }, -- "Gallows" von Pedrosa_Return
		Kristall = { Id = 132757970707421 }, -- "Ice Crystal" von cube3D
		Statue = { Id = 4894007428 }, -- "Knight statue" (Steinritter auf Sockel), Mitte des Achteck-Saals
		Brunnen = { Id = 5173083107 }, -- "Medieval Fountain", Vorraum vor dem Boss
		-- Für die Gebiete (GebietBau/GebietDeko). Fehlt ein Modell, wird aus Teilen gebaut.
		Ruine = { Id = 5275398821 }, -- "Stone Ruins", Wahrzeichen an großen Lichtungen
		Zaun = { Id = 9670876396 }, -- "Wooden Fence"
		Kiste = { Id = 182451181 }, -- "Wooden Crate"
		Fass = { Id = 204351788 }, -- "Wooden Barrel"
		Pilz = { Id = 9345982492 }, -- "Giant Mushroom"
		Knochenhaufen = { Id = 15652749783 }, -- "Bone pile"
		Baumstumpf = { Id = 853438298 }, -- "Dead Tree Stump"
		Busch = { Id = 8647777369 }, -- "Bush"
		Banner = { Id = 101002987728788 }, -- "Medieval Banner" von cube3D
		Karren = { Id = 5187741458 }, -- "Wooden Cart"
		Tropfstein = { Id = 10186366587 }, -- "stalagmite 2"
		Basalt = { Id = 220956789 }, -- "Rock pillar"
		Schaedelpfahl = { Id = 3989010 }, -- "Skulls on pikes"
	},
	Waffen = {
		-- Das Schwert liegt schon als Datei in assets/modelle/Waffen/Schwert.rbxm
	},
}
