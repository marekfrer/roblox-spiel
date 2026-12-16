-- Schwert.server.luau
-- Gibt jedem Spieler bei jedem (Wieder-)Erscheinen ein Schwert.
-- Klick = Schlag. Getroffen wird jedes Monster, das kurz vor dem Spieler steht.
-- Mit jeder Schaden-Stufe wird das Schwert länger, goldener und leuchtet stärker.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Upgrades = require(ReplicatedStorage.Upgrades)
local Effekte = require(script.Parent.Effekte)

-- Griff-Position: Die Hand hält das Schwert unten an der Klinge, Spitze nach oben.
-- "kippen" = um wie viel Grad das Schwert nach vorne geneigt ist (für den Schwung).
local function griffBerechnen(laenge, kippen)
	return CFrame.new(0, -(laenge / 2 - 0.5), 0) * CFrame.Angles(math.rad(kippen), 0, 0)
end

-- Passt Länge, Farbe und Leuchten an die Schaden-Stufe an
local function aussehenAnpassen(schwert, stufe)
	local klinge = schwert:FindFirstChild("Handle")
	if not klinge then
		return
	end
	local laenge = math.min(4 + stufe * 0.6, 12) -- jede Stufe ein Stück länger, höchstens 12
	klinge.Size = Vector3.new(0.4 + stufe * 0.03, laenge, 0.4 + stufe * 0.03)
	-- Von Silber langsam zu Gold
	local anteil = math.min(stufe / 8, 1)
	klinge.Color = Color3.fromRGB(200, 200, 210):Lerp(Color3.fromRGB(255, 200, 40), anteil)
	-- Ab Stufe 3 leuchtet die Klinge
	klinge.Material = if stufe >= 3 then Enum.Material.Neon else Enum.Material.Metal
	local licht = klinge:FindFirstChildOfClass("PointLight")
	if licht then
		licht.Brightness = stufe * 0.4
		licht.Color = klinge.Color
	end
	schwert.Grip = griffBerechnen(laenge, 0)
end

-- Baut ein neues Schwert (ein "Tool", also ein Gegenstand, den man in der Hand hält)
local function schwertBauen(stufe)
	local schwert = Instance.new("Tool")
	schwert.Name = "Schwert"
	schwert.CanBeDropped = false -- man soll es nicht aus Versehen fallen lassen

	-- Der "Handle" ist das Teil, das die Figur in der Hand hält (muss so heißen!)
	local klinge = Instance.new("Part")
	klinge.Name = "Handle"
	klinge.CanCollide = false
	klinge.Massless = true
	klinge.Parent = schwert

	local licht = Instance.new("PointLight")
	licht.Range = 8
	licht.Parent = klinge

	aussehenAnpassen(schwert, stufe)
	return schwert
end

-- Prüft, ob vor dem Spieler Monster stehen, und zieht ihnen Leben ab
local function zuschlagen(player, figur)
	local wurzel = figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return
	end

	local schaden = Upgrades.schaden(player:GetAttribute("SchadenStufe") or 0)

	-- Alle Dinge mit dem Etikett "Monster" durchgehen
	for _, monster in CollectionService:GetTagged("Monster") do
		local humanoid = monster:FindFirstChildOfClass("Humanoid")
		local monsterWurzel = monster:FindFirstChild("HumanoidRootPart")
		if humanoid and monsterWurzel and humanoid.Health > 0 then
			local richtung = monsterWurzel.Position - wurzel.Position
			local abstand = richtung.Magnitude
			-- "Vor dem Spieler" heißt: Blickrichtung und Richtung zum Monster zeigen ungefähr gleich
			local vorne = abstand < 3 or wurzel.CFrame.LookVector:Dot(richtung.Unit) > 0.3
			if abstand <= Einstellungen.SchwertReichweite + monsterWurzel.Size.X / 2 and vorne then
				monster:SetAttribute("LetzterAngreifer", player.UserId) -- merken, wer zugeschlagen hat (für das Gold)
				humanoid:TakeDamage(schaden)
				local kopf = monster:FindFirstChild("Head") or monsterWurzel
				Effekte.schadenszahl(kopf, schaden)
			end
		end
	end
end

-- Gibt dem Spieler ein Schwert in den Rucksack (die Leiste unten am Bildschirm)
local function schwertGeben(player, figur)
	local schwert = schwertBauen(player:GetAttribute("SchadenStufe") or 0)
	local bereit = true -- darf gerade zugeschlagen werden?

	-- "Activated" passiert, wenn der Spieler mit dem Schwert in der Hand klickt
	schwert.Activated:Connect(function()
		if not bereit then
			return
		end
		bereit = false

		-- Schwung: Schwert kurz nach vorne kippen, zuschlagen, wieder aufrichten
		local laenge = schwert.Handle.Size.Y
		schwert.Grip = griffBerechnen(laenge, 70)
		zuschlagen(player, figur)
		task.wait(0.15)
		schwert.Grip = griffBerechnen(laenge, 0)

		task.wait(Einstellungen.SchwertAbklingzeit)
		bereit = true
	end)

	schwert.Parent = player:WaitForChild("Backpack")
end

-- Sucht das Schwert des Spielers (in der Hand oder im Rucksack)
local function schwertFinden(player)
	local figur = player.Character
	local backpack = player:FindFirstChild("Backpack")
	return (figur and figur:FindFirstChild("Schwert")) or (backpack and backpack:FindFirstChild("Schwert"))
end

local function spielerVorbereiten(player)
	-- Jedes Mal, wenn die Figur erscheint (auch nach dem Sterben), ein neues Schwert
	player.CharacterAdded:Connect(function(figur)
		schwertGeben(player, figur)
	end)
	if player.Character then
		schwertGeben(player, player.Character)
	end

	-- Schaden-Upgrade gekauft (oder Spielstand geladen)? Dann wächst das Schwert sofort.
	player:GetAttributeChangedSignal("SchadenStufe"):Connect(function()
		local schwert = schwertFinden(player)
		if schwert then
			aussehenAnpassen(schwert, player:GetAttribute("SchadenStufe") or 0)
		end
	end)
end

Players.PlayerAdded:Connect(spielerVorbereiten)
for _, player in Players:GetPlayers() do
	spielerVorbereiten(player)
end
