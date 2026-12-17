-- Wegpunkt.server.luau
-- Baut den WEGPUNKT in der Stadt: eine runde Marmorplatte mit Goldrand, vier Bronzekrallen
-- und einer grün leuchtenden Scheibe in der Mitte. Wer davorsteht und [F] drückt,
-- öffnet die Weltkarte (das Fenster baut Weltkarte.client.luau, gereist wird über
-- das Remote "Reisen" in Gebiete.server.luau).
-- Platz: im Norden der Stadt am Ende des roten Hauptteppichs. Er ist der EINZIGE Weg in die Gebiete
-- (früher gab es zusätzlich Portale, die hat Marek am 16.12. abgeschafft).

local Bauhelfer = require(script.Parent.Bauhelfer)
local block = Bauhelfer.block

local BODEN = 0.7 -- Oberkante des Marmorbodens der Stadt
local MITTE = Vector3.new(0, BODEN, -44)

local GRUEN = Color3.fromRGB(80, 235, 100)
local GOLD = Color3.fromRGB(212, 172, 88)
local BRONZE = Color3.fromRGB(140, 104, 58)
local MARMOR_DUNKEL = Color3.fromRGB(128, 118, 106)

local modell = Instance.new("Model")
modell.Name = "Wegpunkt"

-- Liegende Zylinder: Roblox-Zylinder liegen auf der Seite, darum um 90° kippen
local function scheibe(name, durchmesser, dicke, hoehe, farbe, material)
	return block({
		Name = name, Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(dicke, durchmesser, durchmesser),
		CFrame = CFrame.new(MITTE + Vector3.new(0, hoehe, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = farbe, Material = material,
	}, modell)
end

scheibe("Sockel", 13, 0.6, 0.3, MARMOR_DUNKEL, Enum.Material.Marble)
scheibe("Goldrand", 11.4, 0.7, 0.4, GOLD, Enum.Material.Metal)
scheibe("Ring", 10, 0.8, 0.5, BRONZE, Enum.Material.Metal)
local licht = scheibe("Licht", 6.4, 0.9, 0.55, GRUEN, Enum.Material.Neon)
licht.CanCollide = false

-- Vier gebogene Krallen, die die Scheibe halten (schräge Bronzeblöcke)
for i = 0, 3 do
	local w = math.rad(45 + i * 90)
	local position = MITTE + Vector3.new(math.cos(w) * 4.2, 1.2, math.sin(w) * 4.2)
	block({
		Name = "Kralle", Size = Vector3.new(0.7, 2.2, 1.4),
		CFrame = CFrame.lookAt(position, MITTE + Vector3.new(0, 1.2, 0)) * CFrame.Angles(math.rad(-35), 0, 0),
		Color = BRONZE, Material = Enum.Material.Metal,
	}, modell)
end

-- Grünes Leuchten und aufsteigende Funken
local lampe = Instance.new("PointLight")
lampe.Color = GRUEN
lampe.Range = 14
lampe.Brightness = 1.5
lampe.Parent = licht
local funken = Instance.new("ParticleEmitter")
funken.Texture = "rbxasset://textures/particles/sparkles_main.dds"
funken.Color = ColorSequence.new(GRUEN, Color3.fromRGB(220, 255, 220))
funken.LightEmission = 1
funken.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
funken.Lifetime = NumberRange.new(1.2, 2)
funken.Rate = 14
funken.Speed = NumberRange.new(1.5, 3)
funken.EmissionDirection = Enum.NormalId.Right -- "Right" zeigt beim gekippten Zylinder nach oben
funken.SpreadAngle = Vector2.new(20, 20)
funken.Parent = licht

-- Unsichtbarer Pfosten für Schild und [F]-Hinweis (in Augenhöhe)
local pfosten = block({ Name = "Pfosten", Size = Vector3.new(1, 1, 1), Position = MITTE + Vector3.new(0, 3, 0), Transparency = 1, CanCollide = false }, modell)
Bauhelfer.schild(pfosten, "Wegpunkt", 3)

local prompt = Instance.new("ProximityPrompt")
prompt.Name = "WegpunktPrompt"
prompt.ActionText = "Weltkarte"
prompt.ObjectText = "Wegpunkt"
prompt.KeyboardKeyCode = Enum.KeyCode.F
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false
prompt.Parent = pfosten

modell.Parent = workspace:WaitForChild("Lobby")
