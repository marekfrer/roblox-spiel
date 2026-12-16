-- Inventar.luau
-- Hilfsfunktionen für Inventar und Ausrüstung eines Spielers.
--
-- Das Inventar ist eine Liste von Items (siehe Items.luau). Gespeichert wird sie als
-- Text (JSON) im Attribut "Inventar" des Spielers. Welche Items angelegt sind, steht im
-- Attribut "Ausruestung", z. B. { Waffe = "a1b2c3d4", Helm = "e5f6..." }.
-- Attribute sieht auch das Gerät des Spielers, so kann die Oberfläche alles anzeigen.

local HttpService = game:GetService("HttpService") -- wandelt Tabellen in Text (JSON) und zurück

local Inventar = {}

local function jsonLesen(text)
	if typeof(text) ~= "string" or text == "" then
		return nil
	end
	local ok, daten = pcall(HttpService.JSONDecode, HttpService, text)
	return if ok and typeof(daten) == "table" then daten else nil
end

-- Liest die Itemliste des Spielers (immer eine Liste, notfalls leer)
function Inventar.lesen(player)
	local liste = jsonLesen(player:GetAttribute("Inventar")) or {}
	-- Alte Spielstände: Waffen hatten nur "Bonus". Wir machen daraus neue Items.
	for _, item in liste do
		if not item.Typ then
			item.Typ = "Waffe"
			item.Grund = item.Bonus or 0
			item.Mods = {}
		end
		item.Mods = item.Mods or {}
	end
	return liste
end

-- Schreibt die Itemliste zurück (nur auf dem Server)
function Inventar.schreiben(player, liste)
	player:SetAttribute("Inventar", HttpService:JSONEncode(liste))
end

-- Welche Items sind angelegt? Gibt { Waffe = id, Helm = id, ... } zurück
function Inventar.ausruestungIds(player)
	local ids = jsonLesen(player:GetAttribute("Ausruestung")) or {}
	-- Alter Spielstand: nur eine Waffe im Attribut "Ausgeruestet"
	local alt = player:GetAttribute("Ausgeruestet")
	if not ids.Waffe and typeof(alt) == "string" then
		ids.Waffe = alt
	end
	return ids
end

function Inventar.ausruestungSchreiben(player, ids)
	player:SetAttribute("Ausruestung", HttpService:JSONEncode(ids))
	player:SetAttribute("Ausgeruestet", nil) -- altes Attribut nicht mehr nötig
end

-- Sucht ein Item per Id. Gibt (item, position) zurück oder nil.
function Inventar.finden(liste, id)
	for i, item in liste do
		if item.Id == id then
			return item, i
		end
	end
	return nil
end

-- Alle angelegten Items als Tabelle { Waffe = item, Helm = item, ... }
function Inventar.angelegt(player)
	local liste = Inventar.lesen(player)
	local ergebnis = {}
	for platz, id in Inventar.ausruestungIds(player) do
		local item = Inventar.finden(liste, id)
		if item then
			ergebnis[platz] = item
		end
	end
	return ergebnis
end

-- Ist dieses Item gerade angelegt?
function Inventar.istAngelegt(player, id)
	for _, angelegtId in Inventar.ausruestungIds(player) do
		if angelegtId == id then
			return true
		end
	end
	return false
end

return Inventar
