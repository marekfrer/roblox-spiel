-- Beutefilter.server.luau
-- Speichert die Einstellungen des Beutefilters (Fenster mit Taste O auf dem Gerät).
-- Das Gerät schickt eine Tabelle, der Server prüft sie (Waehrung.filterPruefen)
-- und legt sie als Text ins Spieler-Attribut "Beutefilter". Spielerdaten.server.luau speichert es.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Waehrung = require(ReplicatedStorage.Waehrung)

ReplicatedStorage.Remotes.Beutefilter.OnServerEvent:Connect(function(player, daten)
	if typeof(daten) ~= "table" then
		return
	end
	local sauber = Waehrung.filterPruefen(daten)
	player:SetAttribute("Beutefilter", HttpService:JSONEncode(sauber))
end)
