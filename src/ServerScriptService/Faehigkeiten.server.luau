-- Faehigkeiten.server.luau
-- Führt Fähigkeiten aus, die der Spieler per Taste auslöst (siehe Leiste.client.luau):
--   Q = Wirbelschlag: trifft alle Monster ringsum
--   R = Heiltrank: heilt die Hälfte der Lebenspunkte. Ladungen kommen durch besiegte Monster zurück.
-- (E = Sprung läuft nur auf dem Spieler-Gerät, weil die Figur dort bewegt wird.)
--
-- Der Server prüft die Abklingzeiten selbst, damit niemand schummeln kann.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Kampf = require(script.Parent.Kampf)
local Effekte = require(script.Parent.Effekte)

local faehigkeit = ReplicatedStorage.Remotes.Faehigkeit

local zuletzt = {} -- zuletzt[player][name] = Zeitpunkt der letzten Benutzung

-- Ist die Fähigkeit wieder bereit? Wenn ja, merken wir uns die Zeit.
local function bereit(player, name, abklingzeit)
	zuletzt[player] = zuletzt[player] or {}
	local jetzt = os.clock()
	if jetzt - (zuletzt[player][name] or -999) < abklingzeit - 0.1 then
		return false
	end
	zuletzt[player][name] = jetzt
	return true
end

local function wirbelschlag(player, wurzel)
	local schaden = Kampf.schaden(player) * Einstellungen.WirbelSchadenFaktor
	for _, monster in CollectionService:GetTagged("Monster") do
		local monsterWurzel = monster:FindFirstChild("HumanoidRootPart")
		if monsterWurzel and (monsterWurzel.Position - wurzel.Position).Magnitude <= Einstellungen.WirbelRadius then
			Kampf.treffen(player, monster, schaden, wurzel.Position, 45)
		end
	end
	Effekte.ring(wurzel.Position - Vector3.new(0, 2.5, 0), Einstellungen.WirbelRadius, Color3.fromRGB(255, 190, 90))
end

local function heiltrank(player, humanoid)
	local ladungen = player:GetAttribute("Traenke") or 0
	if ladungen <= 0 or humanoid.Health >= humanoid.MaxHealth then
		return
	end
	player:SetAttribute("Traenke", ladungen - 1)
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * Einstellungen.TrankHeilung)
	Effekte.funkeln(player.Character)
end

faehigkeit.OnServerEvent:Connect(function(player, name)
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		return
	end

	if name == "Wirbel" and bereit(player, name, Einstellungen.WirbelAbklingzeit) then
		wirbelschlag(player, wurzel)
	elseif name == "Trank" and bereit(player, name, Einstellungen.TrankAbklingzeit) then
		heiltrank(player, humanoid)
	end
end)

-- Ladungen zurückgeben: alle "KillsProTrank" besiegten Monster eine Ladung
local function spielerVorbereiten(player)
	player:SetAttribute("Traenke", Einstellungen.TrankMax)
	player:GetAttributeChangedSignal("Kills"):Connect(function()
		local kills = player:GetAttribute("Kills") or 0
		local ladungen = player:GetAttribute("Traenke") or 0
		if kills % Einstellungen.KillsProTrank == 0 and ladungen < Einstellungen.TrankMax then
			player:SetAttribute("Traenke", ladungen + 1)
		end
	end)
end

Players.PlayerAdded:Connect(spielerVorbereiten)
for _, player in Players:GetPlayers() do
	spielerVorbereiten(player)
end
Players.PlayerRemoving:Connect(function(player)
	zuletzt[player] = nil
end)
