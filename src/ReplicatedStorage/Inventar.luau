-- Inventar.luau
-- Hilfsfunktionen für alles, was ein Spieler besitzt: Inventar, Ausrüstung, Truhe,
-- Handwerks-Materialien, Skills (Runensteine), Leiste und Verstärkungen.
--
-- Alles wird als Text (JSON) in Attributen des Spielers gespeichert, z. B.
--   "Inventar"     = Liste von Items
--   "Ausruestung"  = { Waffe = "a1b2c3d4", Ring1 = "...", ... }
--   "Truhe"        = Liste von Items in der Truhe (Lobby)
--   "Material"     = { Funkenstaub = 3, ... }
--   "Skills"       = { Klingenhieb = { S = 2, E = 40, V = { "Blutdurst" } }, ... }
--   "Leiste"       = { "Klingenhieb", "Glutgeschoss", "", ... }  (6 Plätze)
--   "Verstaerkungen" = { "Blutdurst", "Nachhall", ... } (alle gefundenen)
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

-- Allgemein: JSON-Attribut lesen und schreiben
function Inventar.json(player, attribut)
	return jsonLesen(player:GetAttribute(attribut)) or {}
end
function Inventar.jsonSchreiben(player, attribut, daten)
	player:SetAttribute(attribut, HttpService:JSONEncode(daten))
end

-- Alte Items an das neue Format anpassen
local function itemPruefen(item)
	if not item.Typ then
		item.Typ = "Waffe"
		item.Grund = item.Bonus or 0
	end
	item.Mods = item.Mods or {}
	item.Stufe = item.Stufe or 1
	return item
end

-- Liest die Itemliste des Spielers (immer eine Liste, notfalls leer)
function Inventar.lesen(player)
	local liste = jsonLesen(player:GetAttribute("Inventar")) or {}
	for _, item in liste do
		itemPruefen(item)
	end
	return liste
end

function Inventar.schreiben(player, liste)
	player:SetAttribute("Inventar", HttpService:JSONEncode(liste))
end

-- Truhe (gleiches Format wie das Inventar)
function Inventar.truheLesen(player)
	local liste = jsonLesen(player:GetAttribute("Truhe")) or {}
	for _, item in liste do
		itemPruefen(item)
	end
	return liste
end
function Inventar.truheSchreiben(player, liste)
	player:SetAttribute("Truhe", HttpService:JSONEncode(liste))
end

-- Welche Items sind angelegt? Gibt { Waffe = id, Helm = id, Ring1 = id, ... } zurück
function Inventar.ausruestungIds(player)
	local ids = jsonLesen(player:GetAttribute("Ausruestung")) or {}
	-- Alter Spielstand: nur eine Waffe im Attribut "Ausgeruestet"
	local alt = player:GetAttribute("Ausgeruestet")
	if not ids.Waffe and typeof(alt) == "string" then
		ids.Waffe = alt
	end
	-- Alter Spielstand: nur ein Ringplatz
	if ids.Ring then
		ids.Ring1 = ids.Ring1 or ids.Ring
		ids.Ring = nil
	end
	return ids
end

function Inventar.ausruestungSchreiben(player, ids)
	player:SetAttribute("Ausruestung", HttpService:JSONEncode(ids))
	player:SetAttribute("Ausgeruestet", nil)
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

-- Auf welchem Platz ist dieses Item angelegt? (nil = gar nicht)
function Inventar.platzVon(player, id)
	for platz, angelegtId in Inventar.ausruestungIds(player) do
		if angelegtId == id then
			return platz
		end
	end
	return nil
end

function Inventar.istAngelegt(player, id)
	return Inventar.platzVon(player, id) ~= nil
end

---------------------------------------------------------------------
-- MATERIALIEN
---------------------------------------------------------------------
function Inventar.material(player)
	return Inventar.json(player, "Material")
end
function Inventar.materialAendern(player, name, menge)
	local m = Inventar.material(player)
	m[name] = math.max(0, (m[name] or 0) + menge)
	Inventar.jsonSchreiben(player, "Material", m)
end

---------------------------------------------------------------------
-- SKILLS, LEISTE UND VERSTÄRKUNGEN
---------------------------------------------------------------------
function Inventar.skills(player)
	return Inventar.json(player, "Skills")
end

function Inventar.leiste(player)
	local leiste = Inventar.json(player, "Leiste")
	for i = 1, 6 do
		if typeof(leiste[i]) ~= "string" then
			leiste[i] = ""
		end
	end
	return leiste
end

function Inventar.verstaerkungen(player)
	return Inventar.json(player, "Verstaerkungen")
end

-- In welchem Skill steckt diese Verstärkung gerade? (nil = in keinem)
function Inventar.verstBenutztIn(player, verstId)
	for skillId, daten in Inventar.skills(player) do
		if daten.V and table.find(daten.V, verstId) then
			return skillId
		end
	end
	return nil
end

return Inventar
