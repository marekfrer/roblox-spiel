-- Charakter.luau (ModuleScript)
-- Charakterwerte anwenden und Erfahrung verbuchen.
-- Benutzt von Spielerdaten.server.luau, MonsterBauer.luau und Shop.server.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Werte = require(ReplicatedStorage.Werte)
local nachricht = ReplicatedStorage.Remotes.Nachricht

local Charakter = {}

-- Rechnet alle Werte neu aus und wendet sie auf die Figur an.
-- heilen = true: Leben und Mana ganz auffüllen (z. B. bei Stufenaufstieg)
function Charakter.werteAnwenden(player, heilen)
	local w = Werte.berechnen(player)
	for name, wert in w do
		player:SetAttribute("W_" .. name, wert)
	end
	-- Mana darf nicht über dem Maximum liegen
	local mana = player:GetAttribute("Mana") or w.Mana
	player:SetAttribute("Mana", if heilen then w.Mana else math.min(mana, w.Mana))

	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local anteil = if humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 1
		humanoid.MaxHealth = w.Leben
		-- Prozentual gleich viel Leben behalten (oder voll heilen)
		humanoid.Health = if heilen then w.Leben else math.max(1, w.Leben * anteil)
		humanoid.WalkSpeed = w.Tempo
	end
end

-- Erfahrung geben (MonsterBauer ruft das auf, wenn ein Monster besiegt wird)
function Charakter.erfahrungGeben(player, menge)
	local stufe = player:GetAttribute("Stufe") or 1
	local erfahrung = (player:GetAttribute("Erfahrung") or 0) + menge
	local aufgestiegen = false
	while stufe < Einstellungen.MaxStufe and erfahrung >= Werte.erfahrungFuer(stufe) do
		erfahrung -= Werte.erfahrungFuer(stufe)
		stufe += 1
		aufgestiegen = true
	end
	player:SetAttribute("Erfahrung", erfahrung)
	if aufgestiegen then
		player:SetAttribute("Stufe", stufe)
		Charakter.werteAnwenden(player, true)
		nachricht:FireClient(player, "STUFE " .. stufe .. "!\nNeuer Passivpunkt (Taste P in der Lobby)")
	end
end

return Charakter
