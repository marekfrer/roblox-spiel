-- BossDaten.luau (ModuleScript)
-- Beschreibt den ABLAUF jedes Bosskampfs: Titel, Angriffe je Phase, was beim Phasenwechsel passiert,
-- Gehilfen, Raserei und die einzigartige Beute. Gesteuert wird alles von ServerScriptService/Bosse.luau,
-- die große Boss-Leiste oben und das Intro baut StarterPlayerScripts/Bosskampf.client.luau.
-- Liegt in ReplicatedStorage, weil Server (Kampf) und Gerät (Titel, Farben) es brauchen.
--
-- So ist ein Bosskampf aufgebaut (Vorbild: große Action-RPGs, Namen und Ideen hier eigen):
--   * INTRO: Kamera zeigt den Boss, Name und Titel erscheinen groß. Der Boss ist dabei unverwundbar.
--   * 3 PHASEN (100–66 %, 66–33 %, unter 33 %). Jede Phase hat ihre eigene Angriffsliste.
--     Beim Wechsel brüllt der Boss, ist kurz unverwundbar und macht seinen PHASENANGRIFF.
--   * Jeder große Angriff wird mit einer ROTEN BODENWARNUNG angekündigt (Kreis, Linie, Fächer, Ring).
--     Wer mit der Rolle (Leertaste) mitten durch den Einschlag rollt, wird nicht getroffen
--     und bekommt KONTER (kurz mehr Schaden). Nach großen Angriffen ist der Boss ERSCHÖPFT.
--   * GEHILFEN: Der Boss ruft Diener (beim Phasenwechsel und mit dem Angriff "Gehilfen").
--   * RASEREI: Dauert der Kampf zu lange (Wut Sekunden), wird der Boss schneller und härter.
--
-- ANGRIFFE (Namen für die Listen unten; jeder Boss kann jeden benutzen):
--   Stampfer      Kreis um den Boss                   Sprung        springt auf deine Stelle
--   Bodenlinie    Schockwelle in einer Linie           Salve         Fächer aus Geschossen
--   Feuerflaeche  vier Kreise, danach brennt es         Gehilfen      ruft Diener ("Adds" geht auch)
--   Doppelschnitt Fächer vorne, dann hinten            Faecherschnitt drei Linien im Fächer
--   Erntekreis    Ring: nur nah am Boss sicher, danach sofort raus (Kreis um den Boss)
--   Feldbrand     Streifen über die ganze Arena, EINE Lücke ist sicher
--   Sumpfblasen   Kreise folgen dir (in Bewegung bleiben!)
--   Moorgriff     Kreise unter dir und daneben, danach rutschiger Frostboden
--   Abtauchen     taucht ab (unverwundbar), Kreise folgen dir, taucht mit Schlag wieder auf
--   Flutwelle     erst die eine Hälfte der Arena, dann die andere
--   Netzschuss    langsame Geschosse und ein Netz am Boden, das bremst
--   Eiablage      legt Eier: zerschlag sie, sonst schlüpfen Spinnlinge
--   Kristallregen viele kleine Kreise überall in der Arena
--   Deckenflucht  klettert an die Decke (unverwundbar), Kristallregen, stürzt auf dich herab
--   Kristallstern 8 Linien vom Boss aus, dann gedreht noch einmal
--   Glutspalt     drei Linien nacheinander auf dich
--   Meteorschauer Meteore fallen auf dich, danach brennt der Boden
--   Lavawelle     Ringe laufen vom Boss nach außen (durchrollen oder Abstand)
--   Glutsaeulen   Kreuz aus Linien, das sich dreht
--   Hammerschlag  trifft die Hälfte der Arena, auf der du stehst, und lässt sie brennen
-- Für Bosse ohne Eintrag hier (z. B. Endspiel-Bosse) gilt def.Angriffe in allen Phasen.

local BossDaten = {}

BossDaten.Bosse = {
	["Der Erntebrecher"] = {
		Titel = "Schnitter der verdorrten Felder",
		Spruch = "Die Ernte ist eingebracht. Nur du fehlst noch.",
		Farbe = Color3.fromRGB(255, 120, 50),
		Wut = 150,
		Angriffe = {
			{ "Doppelschnitt", "Faecherschnitt", "Sprung" },
			{ "Doppelschnitt", "Erntekreis", "Faecherschnitt", "Sprung" },
			{ "Erntekreis", "Feldbrand", "Doppelschnitt", "Faecherschnitt", "Sprung" },
		},
		Phasen = {
			[2] = { Text = "Der Erntebrecher wetzt seine Sense!", Angriff = "Erntekreis", Gehilfen = 3 },
			[3] = { Text = "Die Felder fangen Feuer!", Angriff = "Feldbrand", Gehilfen = 2 },
		},
		Gehilfe = { Name = "Strohknecht", Rolle = "Stuermer", Farbe = Color3.fromRGB(150, 120, 60), Augen = Color3.fromRGB(255, 120, 30), Tempo = 13 },
		Beute = {
			{ Name = "Witwenmacher", Typ = "Waffe", Basis = "Henkersklinge", Spruch = "Jede Ernte endet mit einem Schnitt.",
				Mods = { { "Schaden", 7, true }, { "Lebensraub", 2 }, { "Angriffstempo", 10 }, { "KritBonus", 30 } } },
			{ Name = "Strohherz", Typ = "Guertel", Basis = "Ledergürtel", Spruch = "Es brennt gut. Es hält trotzdem.",
				Mods = { { "Leben", 40, true }, { "Ruestung", 20, true }, { "Gewandtheit", 10 }, { "ResGlut", -20 } } },
		},
	},

	["Der Moorfürst"] = {
		Titel = "Herr der ertrunkenen Toten",
		Spruch = "Das Moor gibt nichts zurück.",
		Farbe = Color3.fromRGB(140, 230, 170),
		Wut = 180,
		Angriffe = {
			{ "Salve", "Sumpfblasen", "Stampfer" },
			{ "Sumpfblasen", "Moorgriff", "Abtauchen", "Salve" },
			{ "Flutwelle", "Abtauchen", "Moorgriff", "Sumpfblasen", "Salve" },
		},
		Phasen = {
			[2] = { Text = "Der Moorfürst versinkt im Schlamm …", Angriff = "Abtauchen", Gehilfen = 4 },
			[3] = { Text = "Das Moor steigt!", Angriff = "Flutwelle", Gehilfen = 2 },
		},
		Gehilfe = { Name = "Moorleiche", Rolle = "Stuermer", Farbe = Color3.fromRGB(70, 85, 65), Augen = Color3.fromRGB(160, 255, 140), Tempo = 11 },
		Beute = {
			{ Name = "Krone der Ertrunkenen", Typ = "Helm", Basis = "Runenreif", Spruch = "Unter dem Moor ist es still.",
				Mods = { { "Schild", 40, true }, { "ResFrost", 30 }, { "ManaReg", 3 }, { "Geist", 12 } } },
			{ Name = "Moorgänger", Typ = "Stiefel", Basis = "Wildlederstiefel", Spruch = "Wer nicht stehen bleibt, versinkt nicht.",
				Mods = { { "Tempo", 15 }, { "Ausweichen", 6, true }, { "Leben", 25, true }, { "ResFrost", 15 } } },
		},
	},

	["Die Höhlenmutter"] = {
		Titel = "Brutkönigin der Tiefe",
		Spruch = "Meine Kinder sind hungrig.",
		Farbe = Color3.fromRGB(120, 220, 255),
		Wut = 210,
		Angriffe = {
			{ "Netzschuss", "Kristallregen", "Eiablage", "Sprung" },
			{ "Netzschuss", "Eiablage", "Kristallregen", "Kristallstern", "Sprung" },
			{ "Kristallstern", "Kristallregen", "Eiablage", "Sprung", "Netzschuss" },
		},
		Phasen = {
			[2] = { Text = "Die Höhlenmutter flieht an die Decke!", Angriff = "Deckenflucht" },
			[3] = { Text = "Die Kristalle singen!", Angriff = "Kristallstern", Gehilfen = 3 },
		},
		Gehilfe = { Name = "Spinnling", Rolle = "Stuermer", Farbe = Color3.fromRGB(60, 45, 75), Augen = Color3.fromRGB(100, 230, 255), Tempo = 15, Groesse = 0.6 },
		Beute = {
			{ Name = "Brutfaden", Typ = "Handschuhe", Basis = "Seidenhandschuhe", Spruch = "Sie webt, solange du atmest.",
				Mods = { { "Angriffstempo", 12 }, { "FrostSchaden", 6, true }, { "Krit", 4 }, { "Gewandtheit", 12 } } },
			{ Name = "Auge der Tiefe", Typ = "Amulett", Basis = "Jadeamulett", Spruch = "Es blinzelt nie.",
				Mods = { { "Krit", 5 }, { "FrostProzent", 25 }, { "Mana", 30, true }, { "ResSturm", 15 } } },
		},
	},

	["Der Glutkönig"] = {
		Titel = "Herrscher der Esse",
		Spruch = "Alles, was brennt, gehört mir.",
		Farbe = Color3.fromRGB(255, 160, 50),
		Wut = 240,
		Angriffe = {
			{ "Glutspalt", "Meteorschauer", "Stampfer", "Feuerflaeche" },
			{ "Glutspalt", "Lavawelle", "Meteorschauer", "Glutsaeulen" },
			{ "Hammerschlag", "Lavawelle", "Glutsaeulen", "Meteorschauer", "Glutspalt" },
		},
		Phasen = {
			[2] = { Text = "Die Esse lodert auf!", Angriff = "Lavawelle", Gehilfen = 3 },
			[3] = { Text = "Der Glutkönig hebt seinen Hammer!", Angriff = "Hammerschlag", Gehilfen = 2 },
		},
		Gehilfe = { Name = "Glutbrut", Rolle = "Stuermer", Farbe = Color3.fromRGB(110, 35, 20), Augen = Color3.fromRGB(255, 200, 60), Tempo = 14, Element = "Glut" },
		Beute = {
			{ Name = "Essenherz", Typ = "Ruestung", Basis = "Plattenharnisch", Spruch = "Ein Herz aus Schlacke schlägt langsam, aber ewig.",
				Mods = { { "Leben", 60, true }, { "Ruestung", 50, true }, { "ResGlut", 35 }, { "Kraft", 15 } } },
			{ Name = "Glutsiegel", Typ = "Ring", Basis = "Eisenring", Spruch = "Trag es, und du frierst nie wieder.",
				Mods = { { "GlutSchaden", 8, true }, { "GlutProzent", 25 }, { "ResGlut", 20 }, { "ResFrost", -15 } } },
		},
	},

	-- Wächter am Ende jeder Prüfung der Ahnen (Pruefung.server.luau). Wird mit jeder Prüfung stärker.
	["Der Ahnenwächter"] = {
		Titel = "Hüter der Prüfung",
		Spruch = "Nur wer besteht, darf aufsteigen.",
		Farbe = Color3.fromRGB(120, 210, 255),
		Wut = 180,
		Angriffe = {
			{ "Stampfer", "Bodenlinie", "Sprung" },
			{ "Faecherschnitt", "Kristallstern", "Sprung", "Bodenlinie" },
			{ "Kristallstern", "Erntekreis", "Faecherschnitt", "Kristallregen", "Sprung" },
		},
		Phasen = {
			[2] = { Text = "Die Ahnen erheben sich!", Angriff = "Kristallstern", Gehilfen = 3 },
			[3] = { Text = "Der Wächter zeigt seine wahre Kraft!", Angriff = "Kristallregen", Gehilfen = 2 },
		},
		Gehilfe = { Name = "Ahnengeist", Rolle = "Stuermer", Farbe = Color3.fromRGB(90, 110, 130), Augen = Color3.fromRGB(150, 230, 255), Tempo = 14 },
		Beute = {
			{ Name = "Ahnenkrone", Typ = "Helm", Basis = "Runenreif", Spruch = "Sie flüstern dir die alten Wege zu.",
				Mods = { { "Leben", 35, true }, { "Schild", 30, true }, { "Krit", 3 }, { "ManaReg", 3 } } },
			{ Name = "Siegel der Prüfung", Typ = "Amulett", Basis = "Bernsteinamulett", Spruch = "Bestanden. Noch nicht vergessen.",
				Mods = { { "SchadenProzent", 20 }, { "Leben", 30, true }, { "ResGlut", 12 }, { "ResFrost", 12 } } },
		},
	},
}

-- Daten eines Bosses (oder nil, wenn er keinen eigenen Eintrag hat)
function BossDaten.finden(name)
	return BossDaten.Bosse[name]
end

return BossDaten
