-- Schwert.server.luau
-- Gibt jedem Spieler bei jedem (Wieder-)Erscheinen ein Schwert.
-- Klick = Schlag. Getroffen wird jedes Monster, das kurz vor dem Spieler steht.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Einstellungen = require(ReplicatedStorage.Einstellungen)

-- Baut ein neues Schwert (ein "Tool", also ein Gegenstand, den man in der Hand hält)
local function schwertBauen()
	local schwert = Instance.new("Tool")
	schwert.Name = "Schwert"
	schwert.CanBeDropped = false -- man soll es nicht aus Versehen fallen lassen

	-- Der "Handle" ist das Teil, das die Figur in der Hand hält (muss so heißen!)
	local klinge = Instance.new("Part")
	klinge.Name = "Handle"
	klinge.Size = Vector3.new(0.4, 4, 0.4)
	klinge.Color = Color3.fromRGB(200, 200, 210)
	klinge.Material = Enum.Material.Metal
	klinge.CanCollide = false
	klinge.Massless = true
	klinge.Parent = schwert

	-- Griff-Position: so hält die Hand das Schwert (nach vorne zeigend)
	schwert.Grip = CFrame.new(0, -1.5, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	return schwert
end

-- Prüft, ob vor dem Spieler Monster stehen, und zieht ihnen Leben ab
local function zuschlagen(player, figur)
	local wurzel = figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return
	end

	-- Schaden kommt aus den Einstellungen. Später machen Upgrades ihn größer.
	local schaden = player:GetAttribute("Schaden") or Einstellungen.SchwertSchaden

	for _, ding in workspace:GetChildren() do
		local humanoid = ding:FindFirstChildOfClass("Humanoid")
		local monsterWurzel = ding:FindFirstChild("HumanoidRootPart")
		-- Nur Monster treffen, keine Spieler
		if humanoid and monsterWurzel and humanoid.Health > 0 and not Players:GetPlayerFromCharacter(ding) then
			local richtung = monsterWurzel.Position - wurzel.Position
			local abstand = richtung.Magnitude
			-- "Vor dem Spieler" heißt: Blickrichtung und Richtung zum Monster zeigen ungefähr gleich
			local vorne = wurzel.CFrame.LookVector:Dot(richtung.Unit) > 0.3
			if abstand <= Einstellungen.SchwertReichweite and vorne then
				ding:SetAttribute("LetzterAngreifer", player.UserId) -- merken, wer zugeschlagen hat (für das Gold)
				humanoid:TakeDamage(schaden)
			end
		end
	end
end

-- Gibt dem Spieler ein Schwert in den Rucksack (die Leiste unten am Bildschirm)
local function schwertGeben(player, figur)
	local schwert = schwertBauen()
	local bereit = true -- darf gerade zugeschlagen werden?

	-- "Activated" passiert, wenn der Spieler mit dem Schwert in der Hand klickt
	schwert.Activated:Connect(function()
		if not bereit then
			return
		end
		bereit = false

		-- Kleine Schwung-Bewegung: Schwert kurz nach vorne kippen
		local normalerGriff = schwert.Grip
		schwert.Grip = normalerGriff * CFrame.Angles(math.rad(-70), 0, 0)
		zuschlagen(player, figur)
		task.wait(0.15)
		schwert.Grip = normalerGriff

		task.wait(Einstellungen.SchwertAbklingzeit)
		bereit = true
	end)

	schwert.Parent = player:WaitForChild("Backpack")
end

local function spielerVorbereiten(player)
	-- Jedes Mal, wenn die Figur erscheint (auch nach dem Sterben), ein neues Schwert
	player.CharacterAdded:Connect(function(figur)
		schwertGeben(player, figur)
	end)
	if player.Character then
		schwertGeben(player, player.Character)
	end
end

Players.PlayerAdded:Connect(spielerVorbereiten)
for _, player in Players:GetPlayers() do
	spielerVorbereiten(player)
end
