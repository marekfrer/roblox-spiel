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
		-- Fernkämpfer (Knochenschleuderer, Irrlicht, Kristallspucker, Aschenschütze)
		Schuetze = { Id = 122791226924662 }, -- "Skeleton Archer" von cube3D
		-- Beschwörer (Grabrufer, Totenglöckner, Glutpriester)
		Rufer = { Id = 117869469646294 }, -- "Zombie necromancer 2.0" von jankobrzo123
		-- Schildträger (Schildkriecher, Basaltwächter)
		Schildtraeger = { Id = 1661172793 }, -- "Nomad Knight" von CallMeChekko
		-- Alle Bosse (werden vom Spiel ohnehin groß gemacht)
		Boss = { Id = 3128959806 }, -- "Iron Slayer Giant Edition" von Mario5697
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
