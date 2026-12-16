-- Items.luau
-- Beschreibt alle Gegenstände (Items): Ausrüstungsplätze, Grundtypen, zufällige
-- Eigenschaften ("Modifikatoren") und Handwerks-Materialien. Dazu Texte für die Anzeige.
-- Liegt in ReplicatedStorage, weil Server (Erzeugen) und Gerät (Anzeigen) es brauchen.
-- Das Würfeln selbst macht nur der Server (ServerScriptService/ItemWuerfel.luau).
--
-- Ein Item sieht so aus:
--   { Id = "a1b2c3d4", Name = "Grabes Krone", Typ = "Helm", Basis = "Runenreif",
--     Seltenheit = 3, Stufe = 2, Qualitaet = 5,
--     Grund = 24, GrundArt = "Schild",
--     Mods = { { A = "Leben", W = 25, T = 2, P = true }, { A = "ResGlut", W = 18, T = 1 } } }
--   Grund/GrundArt = Grundwert des Grundtyps (Schaden, Rüstung, Ausweichen, Schutzschild, Leben)
--   Mods: A = Art, W = Wert, T = Stufe der Eigenschaft (1–3), P = true bei Vorsilben (Präfix)

local Items = {}

-- Ausrüstungsplätze (Reihenfolge = Anzeige-Reihenfolge)
-- "Waffe" = Waffe von Set I, "Waffe2" = Waffe von Set II (Wechsel mit Taste X, siehe Inventar.waffenSet)
Items.Plaetze = { "Waffe", "Waffe2", "Helm", "Ruestung", "Handschuhe", "Stiefel", "Guertel", "Amulett", "Ring1", "Ring2" }
Items.PlatzNamen = {
	Waffe = "Waffe", Waffe2 = "Waffe (Set II)", Helm = "Helm", Ruestung = "Brustpanzer", Handschuhe = "Handschuhe", Stiefel = "Stiefel",
	Guertel = "Gürtel", Amulett = "Amulett", Ring1 = "Ring (links)", Ring2 = "Ring (rechts)", Ring = "Ring",
}
-- Item-Arten (ein Ring passt auf zwei Plätze)
Items.Arten = { "Waffe", "Helm", "Ruestung", "Handschuhe", "Stiefel", "Guertel", "Amulett", "Ring" }

-- Auf welche Plätze passt eine Item-Art?
function Items.plaetzeFuer(typ)
	if typ == "Ring" then
		return { "Ring1", "Ring2" }
	elseif typ == "Waffe" then
		return { "Waffe", "Waffe2" } -- Set I und Set II
	end
	return { typ }
end

-- GRUNDTYPEN: Name, Art des Grundwerts und Spanne in Gebiet 1.
-- Rüstung (Kraft), Ausweichen in % (Gewandtheit), Schutzschild (Geist).
Items.Basen = {
	Waffe = {
		{ "Breitschwert", "Schaden", 4, 8 }, { "Langschwert", "Schaden", 3, 9 },
		{ "Säbel", "Schaden", 3, 7 }, { "Henkersklinge", "Schaden", 5, 9 },
	},
	Helm = { { "Eisenhelm", "Ruestung", 8, 16 }, { "Lederkapuze", "Ausweichen", 2, 4 }, { "Runenreif", "Schild", 10, 20 } },
	Ruestung = { { "Plattenharnisch", "Ruestung", 18, 34 }, { "Schattenwams", "Ausweichen", 4, 8 }, { "Gelehrtenrobe", "Schild", 22, 40 } },
	Handschuhe = { { "Panzerhandschuhe", "Ruestung", 5, 10 }, { "Lederhandschuhe", "Ausweichen", 1, 3 }, { "Seidenhandschuhe", "Schild", 6, 12 } },
	Stiefel = { { "Eisenstiefel", "Ruestung", 5, 10 }, { "Wildlederstiefel", "Ausweichen", 1, 3 }, { "Runensandalen", "Schild", 6, 12 } },
	Guertel = { { "Ledergürtel", "Leben", 10, 20 }, { "Kettengürtel", "Ruestung", 6, 12 } },
	Amulett = { { "Knochenamulett", "Krit", 2, 4 }, { "Bernsteinamulett", "Leben", 8, 16 }, { "Jadeamulett", "Mana", 8, 16 } },
	Ring = { { "Eisenring", "Schaden", 1, 3 }, { "Goldring", "Mana", 5, 10 }, { "Saphirring", "ResFrost", 6, 12 } },
}

-- MODIFIKATOREN
-- Text = Anzeige (%d = Zahl), Min/Max = Wert in Gebiet 1 auf Stufe 1, Arten = wo er vorkommt,
-- P = Vorsilbe (Präfix, eher Schaden und Leben), sonst Nachsilbe (Suffix, eher Widerstände und Tempo).
-- Ein Item hat höchstens 3 Vorsilben und 3 Nachsilben.
local SCHMUCK = { "Ring", "Amulett" }
local function mit(liste, ...)
	local neu = table.clone(liste)
	for _, x in { ... } do
		table.insert(neu, x)
	end
	return neu
end
local RUESTUNGEN = { "Helm", "Ruestung", "Handschuhe", "Stiefel", "Guertel" }

Items.Mods = {
	-- Vorsilben
	Schaden = { Text = "+%d Körperschaden", Min = 2, Max = 6, P = true, Arten = mit(SCHMUCK, "Waffe", "Handschuhe") },
	SchadenProzent = { Text = "%d %% erhöhter Schaden", Min = 6, Max = 14, P = true, Arten = mit(SCHMUCK, "Waffe") },
	GlutSchaden = { Text = "+%d Glutschaden", Min = 2, Max = 6, P = true, Arten = mit(SCHMUCK, "Waffe", "Handschuhe") },
	FrostSchaden = { Text = "+%d Frostschaden", Min = 2, Max = 6, P = true, Arten = mit(SCHMUCK, "Waffe", "Handschuhe") },
	SturmSchaden = { Text = "+%d Sturmschaden", Min = 1, Max = 7, P = true, Arten = mit(SCHMUCK, "Waffe", "Handschuhe") },
	Leben = { Text = "+%d Leben", Min = 10, Max = 25, P = true, Arten = mit(RUESTUNGEN, "Ring", "Amulett") },
	Schild = { Text = "+%d Schutzschild", Min = 8, Max = 20, P = true, Arten = { "Helm", "Ruestung", "Handschuhe", "Stiefel", "Amulett" } },
	Ruestung = { Text = "+%d Rüstung", Min = 8, Max = 22, P = true, Arten = { "Helm", "Ruestung", "Handschuhe", "Stiefel", "Guertel" } },
	Ausweichen = { Text = "+%d %% Ausweichen", Min = 2, Max = 5, P = true, Arten = { "Helm", "Ruestung", "Handschuhe", "Stiefel" } },
	-- Nachsilben
	Angriffstempo = { Text = "+%d %% Angriffstempo", Min = 4, Max = 10, Arten = { "Waffe", "Handschuhe", "Ring" } },
	Krit = { Text = "+%d %% kritische Trefferchance", Min = 2, Max = 5, Arten = { "Waffe", "Helm", "Ring", "Amulett" } },
	KritBonus = { Text = "+%d %% kritischer Bonusschaden", Min = 10, Max = 25, Arten = { "Waffe", "Amulett" } },
	Lebensraub = { Text = "%d %% des Schadens als Leben zurück", Min = 1, Max = 2, Arten = { "Waffe", "Ring", "Handschuhe" } },
	Mana = { Text = "+%d Mana", Min = 8, Max = 20, Arten = { "Helm", "Ring", "Amulett" } },
	ManaReg = { Text = "+%d Mana pro Sekunde", Min = 1, Max = 3, Arten = { "Helm", "Ring", "Amulett" } },
	Tempo = { Text = "+%d %% Laufgeschwindigkeit", Min = 4, Max = 10, Arten = { "Stiefel" } },
	ResGlut = { Text = "+%d %% Glut-Widerstand", Min = 8, Max = 18, Arten = mit(RUESTUNGEN, "Ring", "Amulett") },
	ResFrost = { Text = "+%d %% Frost-Widerstand", Min = 8, Max = 18, Arten = mit(RUESTUNGEN, "Ring", "Amulett") },
	ResSturm = { Text = "+%d %% Sturm-Widerstand", Min = 8, Max = 18, Arten = mit(RUESTUNGEN, "Ring", "Amulett") },
	Kraft = { Text = "+%d Kraft", Min = 4, Max = 10, Arten = { "Helm", "Ruestung", "Guertel", "Ring", "Amulett" } },
	Gewandtheit = { Text = "+%d Gewandtheit", Min = 4, Max = 10, Arten = { "Handschuhe", "Stiefel", "Ring", "Amulett" } },
	Geist = { Text = "+%d Geist", Min = 4, Max = 10, Arten = { "Helm", "Ring", "Amulett" } },
	GlutProzent = { Text = "%d %% erhöhter Glutschaden", Min = 8, Max = 16, Arten = { "Waffe", "Amulett", "Ring" } },
	FrostProzent = { Text = "%d %% erhöhter Frostschaden", Min = 8, Max = 16, Arten = { "Waffe", "Amulett", "Ring" } },
	SturmProzent = { Text = "%d %% erhöhter Sturmschaden", Min = 8, Max = 16, Arten = { "Waffe", "Amulett", "Ring" } },
	-- Nur im Passivbaum oder bei Klassen (kommen nicht auf Items)
	FlaecheProzent = { Text = "%d %% erhöhter Flächenschaden", Min = 0, Max = 0, Arten = {} },
	GeschossProzent = { Text = "%d %% erhöhter Geschossschaden", Min = 0, Max = 0, Arten = {} },
	NahkampfProzent = { Text = "%d %% erhöhter Nahkampfschaden", Min = 0, Max = 0, Arten = {} },
	KoerperProzent = { Text = "%d %% erhöhter Körperschaden", Min = 0, Max = 0, Arten = {} },
	Brandchance = { Text = "+%d %% Chance, Gegner in Brand zu setzen", Min = 0, Max = 0, Arten = {} },
	Schockchance = { Text = "+%d %% Chance, Gegner zu schocken", Min = 0, Max = 0, Arten = {} },
	WuchtProzent = { Text = "%d %% mehr Wucht", Min = 0, Max = 0, Arten = {} },
	SchildLaden = { Text = "Schutzschild lädt %d %% schneller", Min = 0, Max = 0, Arten = {} },
	LebenReg = { Text = "+%d Leben pro Sekunde", Min = 0, Max = 0, Arten = {} },
}

-- Wie viele Modifikatoren hat ein Item je Seltenheit? (Min, Max)
Items.ModAnzahl = {
	{ 0, 0 }, -- Gewöhnlich
	{ 1, 2 }, -- Magisch (höchstens 1 Vorsilbe und 1 Nachsilbe)
	{ 3, 5 }, -- Selten
	{ 5, 6 }, -- Legendär (dazu höhere Werte)
}
Items.MaxVorsilben = { 0, 1, 3, 3 }
Items.MaxNachsilben = { 0, 1, 3, 3 }
Items.MaxQualitaet = 20

-- HANDWERKS-MATERIALIEN (eigene Erfindung). Verwendet am Amboss in der Lobby.
Items.Materialien = {
	Funkenstaub = { Name = "Funkenstaub", Farbe = Color3.fromRGB(255, 200, 90),
		Text = "Hebt die Seltenheit um eine Stufe (Gewöhnlich → Magisch → Selten) und fügt Eigenschaften hinzu." },
	Wandelsand = { Name = "Wandelsand", Farbe = Color3.fromRGB(200, 170, 120),
		Text = "Würfelt alle Eigenschaften eines magischen oder seltenen Items neu." },
	Runenkern = { Name = "Runenkern", Farbe = Color3.fromRGB(150, 110, 255),
		Text = "Ersetzt die schwächste Eigenschaft durch eine neue, zufällige." },
	Haerteoel = { Name = "Härteöl", Farbe = Color3.fromRGB(160, 200, 220),
		Text = "+5 % Qualität (verstärkt den Grundwert, höchstens 20 %)." },
}
Items.MaterialReihenfolge = { "Funkenstaub", "Wandelsand", "Runenkern", "Haerteoel" }
-- Was der Händler verlangt (Gold)
Items.MaterialPreise = { Funkenstaub = 25, Wandelsand = 40, Runenkern = 60, Haerteoel = 15 }

-- Text für einen Modifikator, z. B. "+25 Leben"
function Items.modText(mod)
	local def = Items.Mods[mod.A]
	if not def then
		return "?"
	end
	-- Negative Werte (Nachteile auf einzigartigen Items) ohne "+-" anzeigen
	return (string.gsub(string.format(def.Text, mod.W), "%+%-", "-"))
end

local GRUND_TEXTE = {
	Schaden = "%d Körperschaden", Ruestung = "%d Rüstung", Ausweichen = "%d %% Ausweichen",
	Schild = "%d Schutzschild", Leben = "+%d Leben", Mana = "+%d Mana", Krit = "+%d %% kritische Trefferchance",
	ResFrost = "+%d %% Frost-Widerstand",
}

-- Grundwert mit Qualität
function Items.grundWert(item)
	return math.floor((item.Grund or 0) * (1 + (item.Qualitaet or 0) / 100))
end

-- Art des Grundwerts (alte Items kennen das Feld noch nicht)
function Items.grundArt(item)
	if item.GrundArt then
		return item.GrundArt
	end
	if item.Typ == "Waffe" then
		return "Schaden"
	elseif item.Typ == "Ring" then
		return nil
	end
	return "Ruestung"
end

-- Text für den Grundwert, z. B. "12 Körperschaden" oder "20 Rüstung"
function Items.grundText(item)
	local art = Items.grundArt(item)
	if not art or (item.Grund or 0) <= 0 then
		return ""
	end
	return string.format(GRUND_TEXTE[art] or ("%d " .. art), Items.grundWert(item))
end

-- Verkaufswert in Gold
function Items.wert(item)
	return 3 + (item.Grund or 0) + #(item.Mods or {}) * 4 * (item.Seltenheit or 1) + (item.Stufe or 1) * 2
end

return Items
