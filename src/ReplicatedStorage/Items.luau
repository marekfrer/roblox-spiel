-- Items.luau
-- Beschreibt alle Gegenstände (Items): welche Arten es gibt, welche zufälligen
-- Eigenschaften ("Modifikatoren") sie haben können und wie man sie als Text anzeigt.
-- Liegt in ReplicatedStorage, weil Server (Erzeugen) und Gerät (Anzeigen) es brauchen.
--
-- Ein Item sieht so aus:
--   { Id = "a1b2c3d4", Name = "Sturmgeschmiedete Klinge", Typ = "Waffe", Seltenheit = 3,
--     Grund = 9, Mods = { { A = "Leben", W = 25 }, { A = "Krit", W = 4 } } }
-- "Grund" ist der Grundwert: Schaden bei Waffen, Rüstung bei Helm und Brustpanzer.

local Items = {}

-- Ausrüstungsplätze (die Reihenfolge ist auch die Anzeige-Reihenfolge)
Items.Plaetze = { "Waffe", "Helm", "Ruestung", "Ring" }

-- Anzeigenamen der Plätze
Items.PlatzNamen = { Waffe = "Waffe", Helm = "Helm", Ruestung = "Brustpanzer", Ring = "Ring" }

-- Grundnamen je Item-Art
Items.Grundnamen = {
	Waffe = { "Klinge", "Schwert", "Säbel", "Breitschwert", "Langschwert" },
	Helm = { "Haube", "Helm", "Kappe", "Visier" },
	Ruestung = { "Kettenhemd", "Harnisch", "Wams", "Plattenrock" },
	Ring = { "Ring", "Reif", "Siegel" },
}

-- Grundwert je Item-Art (in Level 1, wird mit dem Level stärker)
Items.Grundwert = {
	Waffe = { 3, 7 }, -- Schaden
	Helm = { 6, 14 }, -- Rüstung
	Ruestung = { 14, 30 }, -- Rüstung
	Ring = { 0, 0 },
}

-- Alle möglichen Modifikatoren.
-- Text = so wird er angezeigt (%d = Zahl), Min/Max = Wert in Level 1,
-- Arten = auf welchen Items er vorkommen kann.
Items.Mods = {
	Schaden = { Text = "+%d Schaden", Min = 2, Max = 6, Arten = { "Waffe", "Ring" } },
	SchadenProzent = { Text = "+%d %% Schaden", Min = 5, Max = 15, Arten = { "Waffe", "Ring", "Helm" } },
	Angriffstempo = { Text = "+%d %% Angriffstempo", Min = 4, Max = 12, Arten = { "Waffe", "Ring" } },
	Krit = { Text = "+%d %% kritische Trefferchance", Min = 2, Max = 6, Arten = { "Waffe", "Helm", "Ring" } },
	Lebensraub = { Text = "%d %% des Schadens als Leben zurück", Min = 1, Max = 3, Arten = { "Waffe", "Ring" } },
	Leben = { Text = "+%d Leben", Min = 10, Max = 30, Arten = { "Helm", "Ruestung", "Ring" } },
	Mana = { Text = "+%d Mana", Min = 8, Max = 20, Arten = { "Helm", "Ring" } },
	ManaReg = { Text = "+%d Mana pro Sekunde", Min = 1, Max = 3, Arten = { "Helm", "Ring" } },
	Ruestung = { Text = "+%d Rüstung", Min = 8, Max = 25, Arten = { "Helm", "Ruestung" } },
	Tempo = { Text = "+%d %% Laufgeschwindigkeit", Min = 3, Max = 8, Arten = { "Ruestung", "Ring" } },
}

-- Wie viele Modifikatoren hat ein Item je Seltenheit? (Min, Max)
Items.ModAnzahl = {
	{ 0, 0 }, -- Gewöhnlich
	{ 1, 2 }, -- Magisch
	{ 3, 4 }, -- Selten
	{ 4, 5 }, -- Legendär (dazu höhere Werte)
}

-- Text für einen Modifikator, z. B. "+25 Leben"
function Items.modText(mod)
	local def = Items.Mods[mod.A]
	if not def then
		return "?"
	end
	return string.format(def.Text, mod.W)
end

-- Text für den Grundwert, z. B. "12 Schaden" oder "20 Rüstung"
function Items.grundText(item)
	if item.Typ == "Waffe" then
		return item.Grund .. " Schaden"
	elseif item.Typ == "Helm" or item.Typ == "Ruestung" then
		return item.Grund .. " Rüstung"
	end
	return ""
end

-- Verkaufswert in Gold
function Items.wert(item)
	return 3 + (item.Grund or 0) + #(item.Mods or {}) * 4 * (item.Seltenheit or 1)
end

return Items
