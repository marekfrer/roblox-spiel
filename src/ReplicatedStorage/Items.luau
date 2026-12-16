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
--   Mods: A = Art, W = Wert, T = Stufe der Eigenschaft (1 = schwach … 6 = stark), P = true bei Vorsilben (Präfix),
--         F = true: gebannt (Bannkristall), K = true: verderbte Zusatz-Eigenschaft (Blutopal)
--   IL = Item-Level (bestimmt mögliche Stufen), V = true: verderbt (nicht mehr veränderbar)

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

-- Wie viele Modifikatoren hat ein Item je Seltenheit? (Min, Max) beim FALLEN (Handwerk hat eigene Regeln)
Items.ModAnzahl = {
	{ 0, 0 }, -- Gewöhnlich
	{ 1, 2 }, -- Magisch (höchstens 1 Vorsilbe und 1 Nachsilbe)
	{ 4, 6 }, -- Selten (höchstens 3 Vorsilben und 3 Nachsilben)
	{ 5, 6 }, -- Legendär (dazu höhere Werte)
}
Items.MaxVorsilben = { 0, 1, 3, 3 }
Items.MaxNachsilben = { 0, 1, 3, 3 }
Items.MaxQualitaet = 20

---------------------------------------------------------------------
-- ITEM-LEVEL UND EIGENSCHAFTS-STUFEN ("Tiers")
---------------------------------------------------------------------
-- Jedes Item hat ein ITEM-LEVEL (Feld "IL"). Es kommt vom Gebiet, in dem es gefallen ist.
-- Das Item-Level bestimmt, welche Stufen einer Eigenschaft möglich sind: Die starken Stufen
-- gibt es nur auf Items mit hohem Item-Level. Darum lohnt es sich, Items aus späteren
-- Gebieten zu verbessern.
--
-- Intern zählt die Stufe T von 1 (schwach) bis 6 (stark). ANGEZEIGT wird sie andersherum,
-- wie in großen Action-RPGs üblich: "T1" ist die BESTE Stufe.
Items.TierAb = { 1, 8, 16, 26, 38, 50 } -- ab diesem Item-Level ist Stufe T möglich
Items.TierFaktor = { 1, 1.45, 1.95, 2.55, 3.25, 4.1 } -- Wert-Faktor je Stufe (mal Min/Max)
Items.TierGewicht = { 100, 85, 65, 45, 28, 14 } -- starke Stufen fallen seltener
Items.MaxIL = 80

-- Item-Level aus der Gebietsstufe (1–4, später mehr). Boss-Beute liegt etwas höher.
function Items.itemLevel(gebietStufe, boss, zufall)
	local grund = 1 + (gebietStufe - 1) * 12
	local streuung = if zufall then zufall:NextInteger(0, 8) else 4
	return math.clamp(grund + streuung + (if boss then 4 else 0), 1, Items.MaxIL)
end

-- Item-Level eines Items (alte Items ohne "IL" bekommen es aus ihrer Gebietsstufe)
function Items.il(item)
	return item.IL or (1 + ((item.Stufe or 1) - 1) * 12 + 4)
end

-- Wie viele Stufen hat eine Eigenschaft? (kleine Prozentwerte haben weniger Stufen)
function Items.tierAnzahl(art)
	local def = Items.Mods[art]
	return def and def.Tiers or #Items.TierAb
end

-- Höchste Stufe, die bei diesem Item-Level möglich ist
function Items.maxTier(art, il)
	local hoechste = 1
	for t = 1, Items.tierAnzahl(art) do
		if il >= Items.TierAb[t] then
			hoechste = t
		end
	end
	return hoechste
end

-- Spanne (kleinster und größter Wert) einer Eigenschaft auf Stufe T
function Items.tierSpanne(art, tier, legendaer)
	local def = Items.Mods[art]
	if not def then
		return 0, 0
	end
	local f = (Items.TierFaktor[tier] or 1) * (if legendaer then 1.3 else 1)
	local klein = math.max(1, math.floor(def.Min * f))
	local gross = math.max(klein, math.floor(def.Max * f))
	return klein, gross
end

-- Angezeigter Name der Stufe: "T1" = beste
function Items.tierText(mod)
	local anzahl = Items.tierAnzahl(mod.A)
	return "T" .. math.max(1, anzahl - (mod.T or 1) + 1)
end

-- Kurze Stufen für kleine Prozentwerte (sonst würden sie viel zu groß)
for art, anzahl in { Krit = 4, KritBonus = 5, Lebensraub = 3, ManaReg = 4, Tempo = 4, Angriffstempo = 4, Ausweichen = 4 } do
	Items.Mods[art].Tiers = anzahl
end

-- Zählt Vorsilben und Nachsilben (verderbte Zusatz-Eigenschaften zählen nicht mit)
function Items.zaehlen(item)
	local vor, nach = 0, 0
	for _, mod in item.Mods or {} do
		if not mod.K then
			if mod.P then
				vor += 1
			else
				nach += 1
			end
		end
	end
	return vor, nach
end

-- Welche Eigenschaften dürfen noch auf dieses Item? (passend zur Art, noch nicht vorhanden,
-- Vorsilben/Nachsilben noch frei). seite = "P" (nur Vorsilben), "S" (nur Nachsilben) oder nil.
function Items.moeglicheMods(item, seite)
	local s = item.Seltenheit
	local vor, nach = Items.zaehlen(item)
	local vorhanden = {}
	for _, mod in item.Mods do
		vorhanden[mod.A] = true
	end
	local moeglich = {}
	for art, def in Items.Mods do
		if not vorhanden[art] and table.find(def.Arten, item.Typ) then
			local istVor = def.P == true
			if (seite == "P" and not istVor) or (seite == "S" and istVor) then
				continue
			end
			if (istVor and vor < Items.MaxVorsilben[s]) or (not istVor and nach < Items.MaxNachsilben[s]) then
				table.insert(moeglich, art)
			end
		end
	end
	table.sort(moeglich) -- feste Reihenfolge, dann ist das Würfeln fair
	return moeglich
end

---------------------------------------------------------------------
-- WÄHRUNG (früher "Handwerks-Materialien"): steht jetzt in ReplicatedStorage/Waehrung.luau.
-- Die alten Namen hier zeigen auf die neue Liste, damit ältere Skripte weiter laufen.
---------------------------------------------------------------------
local Waehrung = require(script.Parent.Waehrung)
Items.Materialien = Waehrung.Liste
Items.MaterialReihenfolge = Waehrung.Reihenfolge
Items.MaterialPreise = Waehrung.Preise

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
	return 3 + (item.Grund or 0) + #(item.Mods or {}) * 4 * (item.Seltenheit or 1) + math.floor(Items.il(item) / 6) * 2
end

-- Welche Qualitäts-Währung passt? ("Haerteoel" für Waffen, "Nietblech" für Rüstungsteile, nil für Schmuck)
function Items.qualitaetsWaehrung(item)
	if item.Typ == "Waffe" then
		return "Haerteoel"
	elseif item.Typ == "Helm" or item.Typ == "Ruestung" or item.Typ == "Handschuhe" or item.Typ == "Stiefel" or item.Typ == "Guertel" then
		return "Nietblech"
	end
	return nil
end

return Items
