-- Handwerk.server.luau
-- Amboss und Truhe in der Lobby:
--   * HANDWERK: ein Material auf ein Item anwenden (siehe Items.Materialien) oder ein Item ZERLEGEN
--     (gibt Materialien zurück, je seltener das Item, desto mehr)
--   * TRUHE: Items einlagern und wieder herausholen (gespeichert wie das Inventar)
-- Alles nur in der Lobby. Der Server prüft, ob der Spieler genug Material hat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local ItemWuerfel = require(script.Parent.ItemWuerfel)
local Effekte = require(script.Parent.Effekte)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht

-- Was ein zerlegtes Item zurückgibt (je Seltenheit)
local ZERLEGEN = {
	{ Haerteoel = 1 },
	{ Funkenstaub = 1, Haerteoel = 1 },
	{ Funkenstaub = 2, Wandelsand = 1 },
	{ Funkenstaub = 3, Wandelsand = 1, Runenkern = 1 },
}

-- Namen nach einer Seltenheits-Änderung neu vergeben
local function neuBenennen(item)
	item.Name = ItemWuerfel.name(item.Seltenheit, item.Basis or Items.PlatzNamen[item.Typ] or "Gegenstand")
end

-- Wendet ein Material an. Gibt (geklappt, Text) zurück.
local function anwenden(item, material)
	-- Einzigartige Boss-Items haben feste Eigenschaften: nur die Qualität lässt sich verbessern
	if item.Einzigartig and material ~= "Haerteoel" then
		return false, "Einzigartige Items lassen sich nicht umwandeln (nur Härteöl wirkt)."
	end
	if material == "Funkenstaub" then
		if item.Seltenheit >= 3 then
			return false, "Funkenstaub wirkt nur auf gewöhnliche und magische Items."
		end
		item.Seltenheit += 1
		if item.Seltenheit == 2 then
			ItemWuerfel.modsNeu(item, math.random(1, 2))
		else
			-- Magisch → Selten: Eigenschaften bleiben, mindestens 3 werden es
			repeat
				local ok = ItemWuerfel.modHinzufuegen(item)
			until not ok or #item.Mods >= 3
		end
		neuBenennen(item)
		return true, item.Name .. " ist jetzt " .. Einstellungen.Seltenheiten[item.Seltenheit].Name .. "!"
	elseif material == "Wandelsand" then
		if item.Seltenheit < 2 then
			return false, "Wandelsand wirkt nur auf magische und seltene Items."
		end
		ItemWuerfel.modsNeu(item)
		return true, "Eigenschaften neu gewürfelt."
	elseif material == "Runenkern" then
		if #item.Mods == 0 then
			return false, "Das Item hat keine Eigenschaften."
		end
		-- Schwächste Eigenschaft = die mit dem kleinsten Wert im Verhältnis zu ihrem Höchstwert
		local schwaechste, kleinster = 1, math.huge
		for i, mod in item.Mods do
			local def = Items.Mods[mod.A]
			local anteil = mod.W / math.max(1, def and def.Max or 1)
			if anteil < kleinster then
				schwaechste, kleinster = i, anteil
			end
		end
		table.remove(item.Mods, schwaechste)
		ItemWuerfel.modHinzufuegen(item)
		return true, "Schwächste Eigenschaft ersetzt."
	elseif material == "Haerteoel" then
		if (item.Qualitaet or 0) >= Items.MaxQualitaet then
			return false, "Qualität ist schon am Maximum."
		end
		item.Qualitaet = math.min(Items.MaxQualitaet, (item.Qualitaet or 0) + 5)
		return true, "Qualität jetzt " .. item.Qualitaet .. " %."
	end
	return false, "Unbekanntes Material."
end

Remotes.Handwerk.OnServerEvent:Connect(function(player, itemId, material)
	if player:GetAttribute("ImLevel") or typeof(itemId) ~= "string" or typeof(material) ~= "string" then
		return
	end
	local liste = Inventar.lesen(player)
	local item, position = Inventar.finden(liste, itemId)
	if not item then
		return
	end

	if material == "Zerlegen" then
		if Inventar.istAngelegt(player, itemId) then
			nachricht:FireClient(player, "Lege das Item zuerst ab.")
			return
		end
		table.remove(liste, position)
		Inventar.schreiben(player, liste)
		local text = {}
		for name, menge in ZERLEGEN[item.Seltenheit] or ZERLEGEN[1] do
			Inventar.materialAendern(player, name, menge)
			table.insert(text, menge .. "× " .. Items.Materialien[name].Name)
		end
		nachricht:FireClient(player, "Zerlegt: " .. table.concat(text, ", "))
		return
	end

	if not Items.Materialien[material] then
		return
	end
	if (Inventar.material(player)[material] or 0) < 1 then
		nachricht:FireClient(player, "Du hast kein " .. Items.Materialien[material].Name .. ".")
		return
	end
	local ok, text = anwenden(item, material)
	if ok then
		Inventar.materialAendern(player, material, -1)
		Inventar.schreiben(player, liste)
		Effekte.funkeln(player.Character)
	end
	nachricht:FireClient(player, text)
end)

Remotes.Truhe.OnServerEvent:Connect(function(player, aktion, itemId)
	if player:GetAttribute("ImLevel") or typeof(itemId) ~= "string" then
		return
	end
	local inventar = Inventar.lesen(player)
	local truhe = Inventar.truheLesen(player)
	if aktion == "einlagern" then
		local item, position = Inventar.finden(inventar, itemId)
		if not item or #truhe >= Einstellungen.TruhePlaetze then
			return
		end
		local platz = Inventar.platzVon(player, itemId)
		if platz then
			local ids = Inventar.ausruestungIds(player)
			ids[platz] = nil
			Inventar.ausruestungSchreiben(player, ids)
		end
		table.remove(inventar, position)
		table.insert(truhe, item)
	elseif aktion == "holen" then
		local item, position = Inventar.finden(truhe, itemId)
		if not item or #inventar >= Einstellungen.InventarPlaetze then
			return
		end
		table.remove(truhe, position)
		table.insert(inventar, item)
	else
		return
	end
	Inventar.schreiben(player, inventar)
	Inventar.truheSchreiben(player, truhe)
end)
