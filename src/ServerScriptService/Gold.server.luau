-- Gold.server.luau
-- Gibt jedem Spieler beim Beitreten ein Gold-Konto.
--
-- Trick: Roblox zeigt alles, was in einem Ordner namens "leaderstats"
-- im Spieler liegt, automatisch oben rechts in der Spielerliste an.
-- So bekommen wir die Gold-Anzeige, ohne selbst eine Oberfläche zu bauen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Gemeinsame Werte (z. B. wie viel Gold man am Anfang hat)
local Einstellungen = require(ReplicatedStorage.Einstellungen)

-- Diese Funktion läuft einmal für jeden Spieler, der beitritt
local function goldKontoAnlegen(player)
	-- Ordner "leaderstats" anlegen (der Name muss genau so geschrieben sein!)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	-- Eine Zahl namens "Gold" in den Ordner legen
	local gold = Instance.new("IntValue") -- IntValue = ganze Zahl
	gold.Name = "Gold"
	gold.Value = Einstellungen.StartGold
	gold.Parent = leaderstats
end

-- Bei jedem neuen Spieler ausführen
Players.PlayerAdded:Connect(goldKontoAnlegen)

-- Sicherheitsnetz: Falls ein Spieler schon da war, bevor dieses Skript lief
-- (passiert manchmal beim Testen in Studio), bekommt er sein Konto trotzdem.
for _, player in Players:GetPlayers() do
	goldKontoAnlegen(player)
end
