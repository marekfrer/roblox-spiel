-- HandwerkRegeln.luau
-- Prüft, ob eine Währung auf ein Item wirken KANN (ohne etwas zu verändern).
-- Liegt in ReplicatedStorage, weil beide es brauchen:
--   * der Server (Handwerkskunst.luau) prüft vor dem Anwenden
--   * das Gerät (Amboss-Fenster) färbt damit die Währungen: nutzbar = heller Rand, sonst blass

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Items)
local Waehrung = require(ReplicatedStorage.Waehrung)

local HandwerkRegeln = {}

-- Eigenschaften, die man entfernen darf (nicht gebannt, nicht verderbt)
function HandwerkRegeln.entfernbar(item)
	local liste = {}
	for i, mod in item.Mods do
		if not mod.F and not mod.K then
			table.insert(liste, i)
		end
	end
	return liste
end

function HandwerkRegeln.hatGebannte(item)
	for _, mod in item.Mods do
		if mod.F then
			return true
		end
	end
	return false
end

-- Eigene (nicht verderbte) Eigenschaften zählen
function HandwerkRegeln.anzahlMods(item)
	local vor, nach = Items.zaehlen(item)
	return vor + nach
end

-- Prüft, ob eine Währung auf dieses Item wirken kann. Gibt nil zurück, wenn ja,
-- sonst einen kurzen Grund (wird im Amboss angezeigt und als Nachricht geschickt).
function HandwerkRegeln.pruefen(item, id)
	local def = Waehrung.Liste[id]
	if not def or def.Splitter then
		return "Das kann man nicht anwenden."
	end
	if item.V then
		return "Verderbte Items lassen sich nicht mehr verändern."
	end
	-- Einzigartige Boss-Items (BossBeute.luau) haben feste Eigenschaften: nur die Qualität lässt sich verbessern
	if item.Einzigartig and id ~= "Haerteoel" and id ~= "Nietblech" then
		return "Einzigartige Items lassen sich nicht umwandeln (nur Härteöl und Nietblech wirken)."
	end
	local s = item.Seltenheit or 1
	local vor, nach = Items.zaehlen(item)

	if id == "Funkenstaub" or id == "Wandelsand" or id == "Schicksalsmuenze" then
		if s ~= 1 then
			return def.Name .. " wirkt nur auf gewöhnliche Items."
		end
	elseif id == "Glimmsplitter" then
		if s ~= 2 then
			return "Glimmsplitter wirkt nur auf magische Items."
		end
		if #Items.moeglicheMods(item) == 0 then
			return "Das magische Item hat schon 1 Vorsilbe und 1 Nachsilbe."
		end
	elseif id == "Kronsiegel" then
		if s ~= 2 then
			return "Kronsiegel wirkt nur auf magische Items."
		end
	elseif def.Essenz then
		if s ~= 2 then
			return "Essenzen wirken nur auf magische Items."
		end
		if not table.find(Items.Mods[def.Essenz].Arten, item.Typ) then
			return "Diese Essenz passt nicht zu " .. (Items.PlatzNamen[item.Typ] or item.Typ) .. "."
		end
	elseif id == "Sterntraene" then
		if s ~= 3 then
			return "Sternträne wirkt nur auf seltene Items."
		end
		if #Items.moeglicheMods(item) == 0 then
			return "Kein Platz mehr: " .. vor .. " Vorsilben und " .. nach .. " Nachsilben."
		end
	elseif id == "Runenkern" then
		if s ~= 3 then
			return "Runenkern wirkt nur auf seltene Items."
		end
		if #HandwerkRegeln.entfernbar(item) == 0 then
			return "Keine Eigenschaft, die man tauschen kann."
		end
	elseif id == "Leerenasche" then
		if s ~= 2 and s ~= 3 then
			return "Leerenasche wirkt nur auf magische und seltene Items."
		end
		if #HandwerkRegeln.entfernbar(item) == 0 then
			return "Keine Eigenschaft, die man entfernen kann."
		end
	elseif id == "Segensperle" then
		if s < 2 or #item.Mods == 0 then
			return "Segensperle braucht ein Item mit Eigenschaften."
		end
	elseif id == "Bannkristall" then
		if s ~= 3 then
			return "Bannkristall wirkt nur auf seltene Items."
		end
		if HandwerkRegeln.anzahlMods(item) < 4 then
			return "Das Item braucht mindestens 4 Eigenschaften."
		end
		if HandwerkRegeln.hatGebannte(item) then
			return "Auf diesem Item ist schon eine Eigenschaft gebannt."
		end
	elseif id == "Haerteoel" or id == "Nietblech" then
		if Items.qualitaetsWaehrung(item) ~= id then
			return if id == "Haerteoel" then "Härteöl wirkt nur auf Waffen." else "Nietblech wirkt nur auf Rüstungsteile."
		end
		if (item.Qualitaet or 0) >= Items.MaxQualitaet then
			return "Die Qualität ist schon am Maximum (" .. Items.MaxQualitaet .. " %)."
		end
	elseif id == "Blutopal" then
		-- geht auf jedes unverderbte Item
	else
		return "Unbekannte Währung."
	end
	if s == 4 and id ~= "Segensperle" and id ~= "Blutopal" and id ~= "Haerteoel" and id ~= "Nietblech" then
		return "Legendäre Items lassen sich nur mit Segensperle, Blutopal und Qualität verändern."
	end
	return nil
end

return HandwerkRegeln
