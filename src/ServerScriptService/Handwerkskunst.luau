-- Handwerkskunst.luau (ModuleScript, nur Server)
-- Was jede Währung mit einem Item MACHT. Die Liste der Währungen (Namen, Texte, Farben)
-- steht in ReplicatedStorage/Waehrung.luau.
--
-- Handwerkskunst.pruefen(item, id)   -> nil, wenn es geht, sonst ein Text, warum nicht
--                                       (steht in ReplicatedStorage/HandwerkRegeln.luau, das Gerät braucht es auch)
-- Handwerkskunst.anwenden(item, id)  -> (geklappt, Text, zerstoert)
--     zerstoert = true: das Item ist weg (Schicksalsmünze ohne Glück)
--
-- Regeln wie in großen Action-RPGs:
--   Gewöhnlich → Magisch: Funkenstaub        Magisch: + Eigenschaft: Glimmsplitter
--   Magisch → Selten:     Kronsiegel, Essenzen  Gewöhnlich → Selten: Wandelsand
--   Selten: + Eigenschaft: Sternträne         Selten: eine tauschen: Runenkern
--   Eigenschaft weg:      Leerenasche         Zahlen neu: Segensperle
--   Verderben:            Blutopal            Glücksspiel: Schicksalsmünze
--   Eigenschaft bannen:   Bannkristall        Qualität: Härteöl (Waffen), Nietblech (Rüstung)
-- Verderbte Items (V = true) lassen sich gar nicht mehr verändern.
-- Legendäre Items: nur Segensperle, Blutopal und Qualität.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Items = require(ReplicatedStorage.Items)
local Waehrung = require(ReplicatedStorage.Waehrung)
local HandwerkRegeln = require(ReplicatedStorage.HandwerkRegeln)
local ItemWuerfel = require(script.Parent.ItemWuerfel)

local Handwerkskunst = {}
Handwerkskunst.pruefen = HandwerkRegeln.pruefen

local zufall = Random.new()

local function seltenheitName(s)
	return Einstellungen.Seltenheiten[s].Name
end

-- Namen nach einer Seltenheits-Änderung neu vergeben
local function neuBenennen(item)
	item.Name = ItemWuerfel.name(item.Seltenheit, item.Basis or Items.PlatzNamen[item.Typ] or "Gegenstand")
end

local entfernbar = HandwerkRegeln.entfernbar
local anzahlMods = HandwerkRegeln.anzahlMods

-- Wendet eine Währung an. Vorher Handwerkskunst.pruefen benutzen (macht anwenden aber auch selbst).
function Handwerkskunst.anwenden(item, id)
	local grund = HandwerkRegeln.pruefen(item, id)
	if grund then
		return false, grund
	end
	local def = Waehrung.Liste[id]

	if id == "Funkenstaub" then
		item.Seltenheit = 2
		item.Mods = {}
		ItemWuerfel.modHinzufuegen(item)
		neuBenennen(item)
		return true, item.Name .. " ist jetzt magisch."

	elseif id == "Glimmsplitter" then
		ItemWuerfel.modHinzufuegen(item)
		return true, "Neue Eigenschaft: " .. Items.modText(item.Mods[#item.Mods])

	elseif id == "Kronsiegel" then
		item.Seltenheit = 3
		ItemWuerfel.modHinzufuegen(item)
		neuBenennen(item)
		return true, item.Name .. " ist jetzt selten!"

	elseif def.Essenz then
		item.Seltenheit = 3
		local art = def.Essenz
		-- gleiche Eigenschaft schon da? Dann wird sie ersetzt.
		for i = #item.Mods, 1, -1 do
			if item.Mods[i].A == art then
				table.remove(item.Mods, i)
			end
		end
		-- Essenzen geben eine GUTE Stufe: höchstens 1 unter dem, was das Item-Level erlaubt
		local hoechste = Items.maxTier(art, Items.il(item))
		local mod = ItemWuerfel.mod(item, art, hoechste - 1)
		table.insert(item.Mods, mod)
		-- auffüllen auf mindestens 4 Eigenschaften (wie ein frisch gefallenes seltenes Item)
		while anzahlMods(item) < 4 and ItemWuerfel.modHinzufuegen(item) do
		end
		neuBenennen(item)
		return true, item.Name .. " ist jetzt selten, mit " .. Items.modText(mod) .. "."

	elseif id == "Wandelsand" then
		item.Seltenheit = 3
		ItemWuerfel.modsNeu(item, 4)
		neuBenennen(item)
		return true, item.Name .. " ist jetzt selten!"

	elseif id == "Sterntraene" then
		ItemWuerfel.modHinzufuegen(item)
		return true, "Neue Eigenschaft: " .. Items.modText(item.Mods[#item.Mods])

	elseif id == "Runenkern" then
		local liste = entfernbar(item)
		local weg = table.remove(item.Mods, liste[zufall:NextInteger(1, #liste)])
		ItemWuerfel.modHinzufuegen(item)
		return true, "Weg: " .. Items.modText(weg) .. "\nNeu: " .. Items.modText(item.Mods[#item.Mods])

	elseif id == "Leerenasche" then
		local liste = entfernbar(item)
		local weg = table.remove(item.Mods, liste[zufall:NextInteger(1, #liste)])
		return true, "Entfernt: " .. Items.modText(weg)

	elseif id == "Segensperle" then
		ItemWuerfel.zahlenNeu(item)
		return true, "Alle Zahlen neu gewürfelt."

	elseif id == "Bannkristall" then
		local liste = entfernbar(item)
		local mod = item.Mods[liste[zufall:NextInteger(1, #liste)]]
		mod.F = true
		return true, "Gebannt: " .. Items.modText(mod)

	elseif id == "Haerteoel" or id == "Nietblech" then
		local plus = ({ 5, 2, 1, 1 })[item.Seltenheit] or 1
		item.Qualitaet = math.min(Items.MaxQualitaet, (item.Qualitaet or 0) + plus)
		return true, "Qualität jetzt " .. item.Qualitaet .. " %."

	elseif id == "Schicksalsmuenze" then
		if zufall:NextNumber() < 0.15 then
			item.Seltenheit = 4
			ItemWuerfel.modsNeu(item)
			neuBenennen(item)
			return true, "GLÜCK! " .. item.Name .. " ist jetzt " .. seltenheitName(4) .. "!"
		end
		return true, "Pech! Das Item ist zu Staub zerfallen.", true

	elseif id == "Blutopal" then
		item.V = true
		local wurf = zufall:NextInteger(1, 4)
		if wurf == 1 then
			return true, "Verderbt. Nichts weiter ist passiert."
		elseif wurf == 2 and #item.Mods > 0 then
			-- eine Eigenschaft wird stärker (eine Stufe über das Normale hinaus möglich)
			local mod = item.Mods[zufall:NextInteger(1, #item.Mods)]
			mod.W = math.floor(mod.W * 1.25) + 1
			mod.T = math.min((mod.T or 1) + 1, Items.tierAnzahl(mod.A))
			return true, "Verderbt! Stärker: " .. Items.modText(mod)
		elseif wurf == 3 and #item.Mods > 0 then
			for _, mod in item.Mods do
				-- wie Segensperle, aber mit Ausschlag nach oben und unten
				local klein, gross = Items.tierSpanne(mod.A, mod.T or 1, item.Seltenheit == 4)
				mod.W = math.max(1, math.floor(zufall:NextInteger(klein, gross) * zufall:NextNumber(0.85, 1.25)))
			end
			return true, "Verderbt! Alle Zahlen neu, manche über dem Normalen."
		end
		-- verderbte Zusatz-Eigenschaft (zählt nicht zu den Vorsilben/Nachsilben)
		local moeglich = {}
		local vorhanden = {}
		for _, mod in item.Mods do
			vorhanden[mod.A] = true
		end
		for art, d in Items.Mods do
			if not vorhanden[art] and table.find(d.Arten, item.Typ) then
				table.insert(moeglich, art)
			end
		end
		table.sort(moeglich)
		if #moeglich == 0 then
			return true, "Verderbt. Nichts weiter ist passiert."
		end
		local mod = ItemWuerfel.mod(item, moeglich[zufall:NextInteger(1, #moeglich)])
		mod.K = true
		mod.P = nil
		table.insert(item.Mods, mod)
		return true, "Verderbt! Zusatz-Eigenschaft: " .. Items.modText(mod)
	end
	return false, "Unbekannte Währung."
end

-- ZERLEGEN: was ein Item zurückgibt (Splitter und Qualitäts-Währung). Gibt { id = menge } zurück.
function Handwerkskunst.zerlegen(item)
	local beute = {}
	local function dazu(id, menge)
		if menge > 0 then
			beute[id] = (beute[id] or 0) + menge
		end
	end
	local s = item.Seltenheit or 1
	local q = Items.qualitaetsWaehrung(item)
	if s == 1 then
		if q then
			dazu(q, 1)
		else
			dazu("Funkensplitter", 2)
		end
	elseif s == 2 then
		dazu("Funkensplitter", zufall:NextInteger(3, 5))
	elseif s == 3 then
		dazu("Funkensplitter", zufall:NextInteger(2, 4))
		dazu("Kronsplitter", zufall:NextInteger(2, 3))
	else
		dazu("Kronsplitter", zufall:NextInteger(3, 5))
		dazu("Schicksalssplitter", zufall:NextInteger(3, 5))
	end
	-- Qualität kommt teilweise zurück
	if q and (item.Qualitaet or 0) >= 5 then
		dazu(q, math.floor(item.Qualitaet / 5))
	end
	return beute
end

return Handwerkskunst
