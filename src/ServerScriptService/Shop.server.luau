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

