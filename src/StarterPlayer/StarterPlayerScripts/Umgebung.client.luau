-- Umgebung.client.luau
-- Lebendige Luft rund um die Kamera, passend zum Gebiet (nur auf diesem Gerät):
--   * BODENNEBEL: große, fast durchsichtige Schwaden knapp über dem Boden, die langsam treiben
--   * Wetter je Gebiet (Einstellungen.Level[n].Aussehen.Wetter):
--       "Staub"  = schwebende Staubkörner, ab und zu ein Funke (Verfallene Felder)
--       "Regen"  = Nieselregen und grünliche Irrlichter (Nebelmoor)
--       "Hoehle" = Sporen und glitzernder Kristallstaub (Höhle)
--       "Asche"  = fallende Asche und aufsteigende Glut (Glutfeste)
--     In der Lobby: Staub und ein paar Funken vom Lagerfeuer.
--
-- Trick: Die Teilchen entstehen nur in einem Kasten um die Kamera, der mitwandert.
-- So wirkt die ganze Welt voller Teilchen, obwohl es immer nur ein paar hundert sind.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)

local spieler = Players.LocalPlayer
local kamera = workspace.CurrentCamera

local TEX_FUNKE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_RAUCH = "rbxasset://textures/particles/smoke_main.dds"

-- Unsichtbarer Kasten, aus dem die Teilchen kommen
local function kasten(name, groesse)
	local teil = Instance.new("Part")
	teil.Name = name
	teil.Size = groesse
	teil.Transparency = 1
	teil.Anchored = true
	teil.CanCollide = false
	teil.CanQuery = false
	teil.CanTouch = false
	teil.CastShadow = false
	teil.Parent = workspace
	return teil
end

local luft = kasten("UmgebungLuft", Vector3.new(90, 30, 90))
local boden = kasten("UmgebungBoden", Vector3.new(110, 1, 110))

local function emitter(eltern, werte)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Enabled = false
	for name, wert in werte do
		e[name] = wert
	end
	e.Parent = eltern
	return e
end

---------------------------------------------------------------------
-- DIE TEILCHEN-ARTEN
---------------------------------------------------------------------
local nebel = emitter(boden, {
	Texture = TEX_RAUCH,
	Color = ColorSequence.new(Color3.fromRGB(150, 140, 120)),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.86),
		NumberSequenceKeypoint.new(0.7, 0.88),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 10), NumberSequenceKeypoint.new(1, 18) }),
	Lifetime = NumberRange.new(9, 14),
	Rate = 14,
	Speed = NumberRange.new(0.3, 1),
	SpreadAngle = Vector2.new(180, 0),
	EmissionDirection = Enum.NormalId.Top,
	Acceleration = Vector3.new(0.4, 0, 0.2), -- leichter Wind
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-6, 6),
	LightInfluence = 1, -- wird von Laternen und Zaubern angeleuchtet
	LightEmission = 0,
	ZOffset = -1,
})

local staub = emitter(luft, {
	Texture = TEX_FUNKE,
	Color = ColorSequence.new(Color3.fromRGB(220, 205, 170)),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.4),
		NumberSequenceKeypoint.new(0.8, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Size = NumberSequence.new(0.09),
	Lifetime = NumberRange.new(6, 10),
	Rate = 70,
	Speed = NumberRange.new(0.2, 0.8),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0.3, -0.05, 0.1),
	LightEmission = 0.4,
	LightInfluence = 0.6,
})

local funken = emitter(luft, {
	Texture = TEX_FUNKE,
	Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 90, 30)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.05) }),
	Lifetime = NumberRange.new(3, 6),
	Rate = 6,
	Speed = NumberRange.new(0.5, 2),
	SpreadAngle = Vector2.new(30, 30),
	EmissionDirection = Enum.NormalId.Top,
	Acceleration = Vector3.new(0.6, 1.2, 0),
	LightEmission = 1,
	LightInfluence = 0,
})

local regen = emitter(luft, {
	Texture = TEX_FUNKE,
	Color = ColorSequence.new(Color3.fromRGB(170, 190, 200)),
	Transparency = NumberSequence.new(0.55),
	Size = NumberSequence.new(0.12),
	Squash = NumberSequence.new(-4), -- lange, dünne Striche
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Lifetime = NumberRange.new(0.6, 0.8),
	Rate = 450,
	Speed = NumberRange.new(55, 65),
	SpreadAngle = Vector2.new(4, 4),
	EmissionDirection = Enum.NormalId.Bottom,
	LightEmission = 0.2,
	LightInfluence = 0.8,
})

local irrlichter = emitter(luft, {
	Texture = TEX_FUNKE,
	Color = ColorSequence.new(Color3.fromRGB(170, 255, 190), Color3.fromRGB(120, 230, 255)),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.1),
		NumberSequenceKeypoint.new(0.3, 0.7),
		NumberSequenceKeypoint.new(0.45, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Size = NumberSequence.new(0.22),
	Lifetime = NumberRange.new(4, 7),
	Rate = 8,
	Speed = NumberRange.new(0.5, 1.5),
	SpreadAngle = Vector2.new(180, 180),
	LightEmission = 1,
	LightInfluence = 0,
})

local sporen = emitter(luft, {
	Texture = TEX_FUNKE,
	Color = ColorSequence.new(Color3.fromRGB(140, 200, 255), Color3.fromRGB(190, 140, 255)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	Size = NumberSequence.new(0.12),
	Lifetime = NumberRange.new(5, 9),
	Rate = 40,
	Speed = NumberRange.new(0.1, 0.5),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 0.25, 0),
	LightEmission = 1,
	LightInfluence = 0,
})

local asche = emitter(luft, {
	Texture = TEX_RAUCH,
	Color = ColorSequence.new(Color3.fromRGB(70, 66, 64)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 1) }),
	Size = NumberSequence.new(0.18),
	Lifetime = NumberRange.new(5, 8),
	Rate = 90,
	Speed = NumberRange.new(1, 2.5),
	SpreadAngle = Vector2.new(30, 30),
	EmissionDirection = Enum.NormalId.Bottom,
	Acceleration = Vector3.new(0.8, 0, 0.3),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-90, 90),
	LightEmission = 0,
	LightInfluence = 1,
})

local alle = { nebel, staub, funken, regen, irrlichter, sporen, asche }

-- Welche Teilchen gehören zu welchem Wetter? (Rate = wie viele pro Sekunde)
local WETTER = {
	Lobby = { [staub] = 50, [funken] = 4, [nebel] = 10 },
	Staub = { [staub] = 80, [funken] = 3, [nebel] = 14 },
	Regen = { [regen] = 450, [irrlichter] = 8, [nebel] = 22, [staub] = 15 },
	Hoehle = { [sporen] = 45, [staub] = 30, [nebel] = 10 },
	Asche = { [asche] = 90, [funken] = 18, [nebel] = 10 },
}

local function wetterSetzen()
	local n = spieler:GetAttribute("Gebiet") or 0
	local level = Einstellungen.Level[n]
	local imLevel = spieler:GetAttribute("ImLevel") == true
	local art = if imLevel and level and level.Aussehen and level.Aussehen.Wetter then level.Aussehen.Wetter else "Lobby"
	local plan = WETTER[art] or WETTER.Lobby
	for _, e in alle do
		local rate = plan[e]
		e.Enabled = rate ~= nil
		if rate then
			e.Rate = rate
		end
	end
	-- Bodennebel in der Farbe des Gebiets
	local farbe = if imLevel and level and level.Licht and level.Licht.Bodennebel then level.Licht.Bodennebel else Color3.fromRGB(150, 140, 120)
	nebel.Color = ColorSequence.new(farbe)
	-- Staubfarbe passt sich dem Gebiet an
	if imLevel and level and level.Aussehen and level.Aussehen.Teilchen then
		staub.Color = ColorSequence.new(level.Aussehen.Teilchen)
	else
		staub.Color = ColorSequence.new(Color3.fromRGB(220, 205, 170))
	end
	-- Höhle: Kasten flacher, damit nichts aus der Decke schneit
	luft.Size = if art == "Hoehle" then Vector3.new(90, 16, 90) else Vector3.new(90, 30, 90)
end
spieler:GetAttributeChangedSignal("Gebiet"):Connect(wetterSetzen)
spieler:GetAttributeChangedSignal("ImLevel"):Connect(wetterSetzen)
wetterSetzen()

---------------------------------------------------------------------
-- JEDES BILD: Kästen mit der Kamera mitführen
---------------------------------------------------------------------
local filter = RaycastParams.new()
filter.FilterType = Enum.RaycastFilterType.Exclude
local bodenHoehe = 0
local naechsteMessung = 0

RunService.RenderStepped:Connect(function()
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	local mitte = if wurzel then wurzel.Position else kamera.CFrame.Position
	-- Ab und zu messen, wo der Boden ist (für den Bodennebel)
	if os.clock() > naechsteMessung then
		naechsteMessung = os.clock() + 0.4
		local ohne = { luft, boden }
		if figur then
			table.insert(ohne, figur)
		end
		filter.FilterDescendantsInstances = ohne
		local treffer = workspace:Raycast(mitte + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), filter)
		bodenHoehe = if treffer then treffer.Position.Y else mitte.Y - 3
	end
	-- Regen fällt von oben, Asche auch: der Kasten sitzt etwas über der Kamera
	local blick = kamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	local vorne = if blick.Magnitude > 0.01 then blick.Unit * 20 else Vector3.zero
	luft.CFrame = CFrame.new(mitte + vorne + Vector3.new(0, 10, 0))
	boden.CFrame = CFrame.new(Vector3.new(mitte.X, bodenHoehe + 1.2, mitte.Z) + vorne)
end)
