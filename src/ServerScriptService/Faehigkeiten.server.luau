-- Faehigkeiten.server.luau
-- Führt Fähigkeiten aus, die der Spieler per Taste auslöst (siehe Leiste.client.luau):
--   Q          = Wirbelschlag: trifft alle Monster ringsum (kostet Mana)
--   Rechtsklick / F = Glutgeschoss: fliegt geradeaus und explodiert (kostet Mana)
--   E          = Ausweichrolle: kurz unverwundbar (die Bewegung macht das Gerät)
--   R          = Heiltrank: Ladungen kommen durch besiegte Monster zurück
--
-- Der Server prüft Abklingzeiten und Mana selbst, damit niemand schummeln kann.
-- Jede Klasse ist bei einer Fähigkeit besonders stark (siehe Einstellungen.Klassen).

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Werte = require(ReplicatedStorage.Werte)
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

-- Zieht Mana ab. Gibt false zurück, wenn nicht genug da ist.
local function manaBezahlen(player, kosten)
	local mana = player:GetAttribute("Mana") or 0
	if mana < kosten then
		return false
	end
	player:SetAttribute("Mana", mana - kosten)
	return true
end

-- Ein Wert der Klasse des Spielers (z. B. "WirbelFaktor"), sonst 1
local function klassenFaktor(player, name)
	local klasse = Werte.klasse(player:GetAttribute("Klasse"))
	return (klasse and klasse[name]) or 1
end

local function wirbelschlag(player, wurzel)
	local faktor = klassenFaktor(player, "WirbelFaktor")
	local radius = Einstellungen.WirbelRadius * faktor
	local schaden = Kampf.schaden(player) * Einstellungen.WirbelSchadenFaktor * faktor
	for _, monster in CollectionService:GetTagged("Monster") do
		local monsterWurzel = monster:FindFirstChild("HumanoidRootPart")
		if monsterWurzel then
			-- Abstand bis zum RAND des Monsters (große Monster trifft man früher)
			local abstand = (monsterWurzel.Position - wurzel.Position).Magnitude - monsterWurzel.Size.X / 2
			if abstand <= radius then
				Kampf.treffen(player, monster, schaden, wurzel.Position, 45)
			end
		end
	end
	Effekte.ring(wurzel.Position - Vector3.new(0, 2.5, 0), radius, Color3.fromRGB(255, 190, 90))
end

-- Glutgeschoss: eine leuchtende Kugel, die geradeaus fliegt. Trifft sie etwas
-- (Monster oder Wand) oder ist sie zu weit geflogen, explodiert sie.
local function glutgeschoss(player, wurzel, richtung)
	local faktor = klassenFaktor(player, "GeschossFaktor")
	local schaden = Kampf.schaden(player) * Einstellungen.GeschossSchadenFaktor * faktor
	local explosionsRadius = 6 * faktor
	local farbe = Color3.fromRGB(255, 120, 30)

	local kugel = Instance.new("Part")
	kugel.Shape = Enum.PartType.Ball
	kugel.Size = Vector3.new(1.2, 1.2, 1.2) * faktor
	kugel.Material = Enum.Material.Neon
	kugel.Color = farbe
	kugel.Anchored = true
	kugel.CanCollide = false
	kugel.CanQuery = false
	kugel.CanTouch = false
	kugel.CFrame = CFrame.new(wurzel.Position + richtung * 3 + Vector3.new(0, 1, 0))
	kugel.Parent = workspace
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = 12
	licht.Brightness = 3
	licht.Parent = kugel
	local feuer = Instance.new("Fire")
	feuer.Size = 3 * faktor
	feuer.Heat = 0
	feuer.Color = farbe
	feuer.Parent = kugel

	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances = { player.Character, kugel }

	local function explodieren(punkt)
		kugel:Destroy()
		Effekte.ring(punkt, explosionsRadius, farbe)
		for _, monster in CollectionService:GetTagged("Monster") do
			local monsterWurzel = monster:FindFirstChild("HumanoidRootPart")
			if monsterWurzel and (monsterWurzel.Position - punkt).Magnitude - monsterWurzel.Size.X / 2 <= explosionsRadius then
				Kampf.treffen(player, monster, schaden, punkt, 35)
			end
		end
	end

	-- Jedes Physik-Bild ein Stück weiterfliegen und per Strahl ("Raycast") prüfen, ob etwas im Weg ist
	local geflogen = 0
	local verbindung
	verbindung = RunService.Heartbeat:Connect(function(dt)
		if not kugel.Parent then
			verbindung:Disconnect()
			return
		end
		local schritt = richtung * Einstellungen.GeschossTempo * dt
		local treffer = workspace:Raycast(kugel.Position, schritt, filter)
		if treffer or geflogen > 120 then
			verbindung:Disconnect()
			explodieren(if treffer then treffer.Position else kugel.Position)
			return
		end
		kugel.CFrame += schritt
		geflogen += schritt.Magnitude
	end)
	Debris:AddItem(kugel, 5)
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

faehigkeit.OnServerEvent:Connect(function(player, name, richtung)
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		return
	end

	if name == "Wirbel" then
		if bereit(player, name, Einstellungen.WirbelAbklingzeit) and manaBezahlen(player, Einstellungen.WirbelMana) then
			wirbelschlag(player, wurzel)
		end
	elseif name == "Geschoss" then
		-- Richtung kommt vom Gerät (Blickrichtung der Kamera). Prüfen, ob sie sinnvoll ist.
		if typeof(richtung) ~= "Vector3" or richtung.Magnitude < 0.5 then
			return
		end
		if bereit(player, name, Einstellungen.GeschossAbklingzeit) and manaBezahlen(player, Einstellungen.GeschossMana) then
			glutgeschoss(player, wurzel, richtung.Unit)
		end
	elseif name == "Rolle" then
		local abkling = Einstellungen.SprungAbklingzeit * klassenFaktor(player, "RolleAbklingFaktor")
		if bereit(player, name, abkling) then
			player:SetAttribute("UnverwundbarBis", workspace:GetServerTimeNow() + Einstellungen.RolleUnverwundbar)
		end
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
