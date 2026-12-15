-- Läuft auf dem Server (einmal für das ganze Spiel).
-- Hier kommt Spiellogik hin, die alle Spieler betrifft: Punkte, Runden, Spawns.

local Players = game:GetService("Players")

Players.PlayerAdded:Connect(function(player)
	print(player.Name .. " ist dem Spiel beigetreten!")
end)
