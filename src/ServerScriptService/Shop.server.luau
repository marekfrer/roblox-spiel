-- Shop.server.luau
-- Wenn ein Spieler im Shop auf einen Knopf drückt, schickt sein Gerät
-- die Nachricht "UpgradeKaufen" an den Server. Hier prüft der Server,
-- ob genug Gold da ist, und zieht es ab.
--
-- Warum prüft der Server und nicht der Knopf selbst? Weil man dem Gerät
-- eines Spielers nicht trauen kann (Schummler). Der Server hat das letzte Wort.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage.Upgrades)
local Effekte = require(script.Parent.Effekte)

local upgradeKaufen = ReplicatedStorage.Remotes.UpgradeKaufen

upgradeKaufen.OnServerEvent:Connect(function(player, art)
	-- Nur diese zwei Upgrades gibt es
	if art ~= "Schaden" and art ~= "Leben" then
		return
	end
	-- Einkaufen nur in der Lobby, nicht mitten im Kampf
	if player:GetAttribute("ImLevel") then
		return
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	local gold = leaderstats and leaderstats:FindFirstChild("Gold")
	if not gold then
		return
	end

	local attribut = art .. "Stufe" -- "SchadenStufe" oder "LebenStufe"
	local stufe = player:GetAttribute(attribut) or 0
	local preis = Upgrades.preis(art, stufe)

	if gold.Value < preis then
		return -- zu wenig Gold
	end

	gold.Value -= preis
	player:SetAttribute(attribut, stufe + 1)
	Effekte.funkeln(player.Character)
end)


---------------------------------------------------------------------
-- INVENTAR: Item anlegen oder verkaufen
---------------------------------------------------------------------

local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local Passivbaum = require(ReplicatedStorage.Passivbaum)
local Werte = require(ReplicatedStorage.Werte)
local HttpService = game:GetService("HttpService")

-- Item anlegen: kommt auf den Platz, der zu seiner Art passt (Waffe, Helm, …). Geht überall.
ReplicatedStorage.Remotes.Ausruesten.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" then
		return
	end
	local item = Inventar.finden(Inventar.lesen(player), id)
	if item then
		local ids = Inventar.ausruestungIds(player)
		ids[item.Typ] = id
		Inventar.ausruestungSchreiben(player, ids)
		Effekte.funkeln(player.Character)
	end
end)

-- Item verkaufen: gibt Gold, nur in der Lobby
ReplicatedStorage.Remotes.Verkaufen.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or player:GetAttribute("ImLevel") then
		return
	end
	local liste = Inventar.lesen(player)
	local item, position = Inventar.finden(liste, id)
	if not item then
		return
	end
	-- Angelegte Items zuerst ablegen
	local ids = Inventar.ausruestungIds(player)
	for platz, angelegtId in ids do
		if angelegtId == id then
			ids[platz] = nil
		end
	end
	Inventar.ausruestungSchreiben(player, ids)
	table.remove(liste, position)
	Inventar.schreiben(player, liste)
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	if gold then
		gold.Value += Items.wert(item)
	end
end)

---------------------------------------------------------------------
-- KLASSE UND PASSIVBAUM
---------------------------------------------------------------------

-- Klasse wählen (oder in der Lobby wechseln). Beim Wechsel wird der Passivbaum zurückgesetzt,
-- weil jede Klasse an einem anderen Startpunkt beginnt.
ReplicatedStorage.Remotes.KlasseWaehlen.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or not Werte.klasse(id) or player:GetAttribute("ImLevel") then
		return
	end
	if player:GetAttribute("Klasse") ~= id then
		player:SetAttribute("Passiv", "[]")
		player:SetAttribute("Klasse", id)
		Effekte.funkeln(player.Character)
	end
end)

-- Einen Knoten im Passivbaum wählen (nur in der Lobby)
ReplicatedStorage.Remotes.PassivWaehlen.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or player:GetAttribute("ImLevel") then
		return
	end
	if Werte.freiePunkte(player) <= 0 then
		return
	end
	local gewaehlt = Werte.passiv(player)
	if not Passivbaum.erreichbar(id, gewaehlt, player:GetAttribute("Klasse")) then
		return
	end
	gewaehlt[id] = true
	local liste = {}
	for knoten in gewaehlt do
		table.insert(liste, knoten)
	end
	player:SetAttribute("Passiv", HttpService:JSONEncode(liste))
end)

-- Passivbaum zurücksetzen (kostenlos, nur in der Lobby)
ReplicatedStorage.Remotes.PassivZuruecksetzen.OnServerEvent:Connect(function(player)
	if not player:GetAttribute("ImLevel") then
		player:SetAttribute("Passiv", "[]")
	end
end)
