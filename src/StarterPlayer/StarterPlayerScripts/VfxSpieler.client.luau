-- VfxSpieler.client.luau
-- Baut die SCHMUCK-EFFEKTE, die der Server über das RemoteEvent "Vfx" ankündigt
-- (siehe ServerScriptService/Effekte.luau). Alles hier existiert nur auf diesem Gerät,
-- deshalb darf es reichlich Teilchen, Licht und kleine Steinchen geben.
--
-- Effekte:
--   Treffer    Funkenstreifen, Blutnebel und -tropfen, je Element: Flammen / Eissplitter / Blitz
--   Funken     kleine Funkenwolke (Geschoss trifft Wand oder Spieler)
--   Ring       Schockwelle am Boden mit Staub
--   Einschlag  Schockwelle, Staubwolke, Steinbrocken, glühende Risse, Lichtblitz, Kamerawackeln
--   Explosion  Feuerball, Rauch, Funken, Brandfleck
--   Linie      Felsbrocken brechen nacheinander entlang einer Linie aus dem Boden
--   Funkeln    goldenes Glitzern um eine Figur (Kauf, Handwerk)
--   Stufe      Lichtsäule und Funkenregen beim Stufenaufstieg
--
-- Tipp für später: Die Töne stehen oben in TOENE. Wenn du eigene Töne hochlädst, trag hier
-- einfach die neue "rbxassetid://..."-Nummer ein.
--
-- Technik-Ideen (eigene Umsetzung): ParticleEmitter mit LightEmission = 1 zum Leuchten,
-- "Squash" + VelocityParallel für Funkenstreifen, Emit(n) für einmalige Ausbrüche statt Rate.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Spielgefuehl = require(script.Parent:WaitForChild("Spielgefuehl"))
local SchwertVfx = require(script.Parent:WaitForChild("SchwertVfx")) -- Schwertbögen, Bodenbruch, Schnitt
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer

local TEX = {
	funke = "rbxasset://textures/particles/sparkles_main.dds",
	rauch = "rbxasset://textures/particles/smoke_main.dds",
	feuer = "rbxasset://textures/particles/fire_main.dds",
}

local TOENE = {
	treffer = "rbxasset://sounds/hit.wav",
	blut = "rbxasset://sounds/splat.wav",
	eis = "rbxasset://sounds/glassbreak.wav",
	einschlag = "rbxasset://sounds/collide.wav",
	explosion = "rbxasset://sounds/impact_explosion_03.mp3",
	blitz = "rbxasset://sounds/snap.wav",
	stufe = "rbxasset://sounds/electronicpingshort.wav",
}

local ELEMENT_FARBE = {
	Koerper = Color3.fromRGB(230, 220, 200),
	Glut = Color3.fromRGB(255, 138, 43),
	Frost = Color3.fromRGB(127, 227, 240),
	Sturm = Color3.fromRGB(191, 227, 255),
}
local BLUT = Color3.fromRGB(110, 15, 15)

local ordner = Instance.new("Folder")
ordner.Name = "VfxLokal"
ordner.Parent = workspace

---------------------------------------------------------------------
-- WERKZEUGE
---------------------------------------------------------------------

-- Unsichtbares Hilfsteil, an dem Teilchen, Licht und Ton hängen
local function anker(position, lebensdauer)
	local teil = Instance.new("Part")
	teil.Size = Vector3.new(0.2, 0.2, 0.2)
	teil.Transparency = 1
	teil.Anchored = true
	teil.CanCollide = false
	teil.CanQuery = false
	teil.CanTouch = false
	teil.CastShadow = false
	teil.CFrame = if typeof(position) == "CFrame" then position else CFrame.new(position)
	teil.Parent = ordner
	Debris:AddItem(teil, lebensdauer or 3)
	return teil
end

-- Ein Teilchen-Ausbruch: eigenschaften = Tabelle mit ParticleEmitter-Werten
local function ausbruch(eltern, anzahl, eigenschaften)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	-- Leuchtendes (Funken, Feuer) ignoriert das Umgebungslicht, Rauch und Staub werden angeleuchtet
	-- (sonst würde heller Staub in der dunklen Höhle "glühen")
	e.LightInfluence = if eigenschaften.Texture == TEX.rauch then 0.85 else 0
	for name, wert in eigenschaften do
		e[name] = wert
	end
	e.Parent = eltern
	e:Emit(anzahl)
	return e
end

local function licht(eltern, farbe, reichweite, helligkeit, dauer)
	local l = Instance.new("PointLight")
	l.Color = farbe
	l.Range = reichweite
	l.Brightness = helligkeit
	l.Shadows = false
	l.Parent = eltern
	TweenService:Create(l, TweenInfo.new(dauer, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	return l
end

-- 3D-Ton an einer Stelle (wird mit Abstand leiser)
local function ton(eltern, id, lautstaerke, hoehe)
	local t = Instance.new("Sound")
	t.SoundId = id
	t.Volume = lautstaerke or 0.5
	t.PlaybackSpeed = (hoehe or 1) * (0.92 + math.random() * 0.16) -- etwas Abwechslung
	t.RollOffMinDistance = 10
	t.RollOffMaxDistance = 120
	t.Parent = eltern
	t:Play()
	Debris:AddItem(t, 3)
end

-- Was liegt unter einer Stelle? Gibt Bodenpunkt, Farbe und Material zurück.
local bodenFilter = RaycastParams.new()
bodenFilter.FilterType = Enum.RaycastFilterType.Exclude
local function bodenUnter(position)
	local liste = { ordner }
	for _, name in { "Effekte", "Geschosse", "LokaleEffekte", "Beute" } do
		local o = workspace:FindFirstChild(name)
		if o then
			table.insert(liste, o)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(liste, p.Character)
		end
	end
	bodenFilter.FilterDescendantsInstances = liste
	local treffer = workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -16, 0), bodenFilter)
	if not treffer then
		return position, Color3.fromRGB(70, 64, 56), Enum.Material.Rock
	end
	local farbe = if treffer.Instance:IsA("Terrain")
		then workspace.Terrain:GetMaterialColor(treffer.Material)
		else treffer.Instance.Color
	return treffer.Position, farbe, treffer.Material
end

-- Wie weit ist eine Stelle von MEINER Figur weg? (für Kamerawackeln in der Nähe)
local function abstandZuMir(position)
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	return if wurzel then (wurzel.Position - position).Magnitude else math.huge
end

---------------------------------------------------------------------
-- STEINBROCKEN mit eigener kleiner "Physik" (Bogenflug, einmal aufprallen, liegen, verblassen).
-- Keine echte Physik, damit Brocken niemals Spieler wegschubsen und es billig bleibt.
---------------------------------------------------------------------
local brocken = {}
local function brockenWerfen(position, anzahl, farbe, material, kraft, groesse, glueht)
	for _ = 1, anzahl do
		local teil = Instance.new("Part")
		local s = (0.35 + math.random() * 0.75) * (groesse or 1)
		teil.Size = Vector3.new(s, s * (0.6 + math.random() * 0.5), s * (0.7 + math.random() * 0.5))
		teil.Color = farbe:Lerp(Color3.new(0, 0, 0), math.random() * 0.35)
		teil.Material = if material == Enum.Material.Air then Enum.Material.Rock else material
		teil.Anchored = true
		teil.CanCollide = false
		teil.CanQuery = false
		teil.CanTouch = false
		teil.CFrame = CFrame.new(position + Vector3.new(0, 0.4, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		teil.Parent = ordner
		if glueht then
			-- Glühender Kern (z. B. bei Feuer-Einschlägen)
			teil.Material = Enum.Material.Neon
			teil.Color = glueht
			TweenService:Create(teil, TweenInfo.new(1.2), { Color = Color3.fromRGB(40, 30, 25) }):Play()
		end
		local winkel = math.random() * math.pi * 2
		local seitlich = (0.3 + math.random() * 0.7) * kraft
		table.insert(brocken, {
			teil = teil,
			tempo = Vector3.new(math.cos(winkel) * seitlich, kraft * (0.8 + math.random() * 0.7), math.sin(winkel) * seitlich),
			drehung = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 18,
			boden = position.Y + s * 0.3,
			geboren = os.clock(),
			sprung = 0,
		})
	end
end

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.05)
	local jetzt = os.clock()
	for i = #brocken, 1, -1 do
		local b = brocken[i]
		local alter = jetzt - b.geboren
		if not b.teil.Parent or alter > 3 then
			b.teil:Destroy()
			table.remove(brocken, i)
			continue
		end
		if b.sprung < 2 then
			b.tempo += Vector3.new(0, -workspace.Gravity * 0.6, 0) * dt
			local neu = b.teil.Position + b.tempo * dt
			if neu.Y < b.boden and b.tempo.Y < 0 then
				-- Aufprall: einmal hochhüpfen, dann liegen bleiben
				neu = Vector3.new(neu.X, b.boden, neu.Z)
				b.tempo = Vector3.new(b.tempo.X * 0.4, -b.tempo.Y * 0.3, b.tempo.Z * 0.4)
				b.drehung *= 0.4
				b.sprung += 1
			end
			local d = b.drehung * dt
			b.teil.CFrame = CFrame.new(neu) * (b.teil.CFrame - b.teil.Position) * CFrame.Angles(d.X, d.Y, d.Z)
		end
		if alter > 2 then
			-- In den Boden sinken und verblassen
			b.teil.Transparency = (alter - 2)
			b.teil.CFrame -= Vector3.new(0, dt * 0.6, 0)
		end
	end
end)

---------------------------------------------------------------------
-- BLUTFLECKEN am Boden (höchstens 30, die ältesten verschwinden)
---------------------------------------------------------------------
local flecken = {}
local function blutfleck(position, groesse)
	local boden, _, material = bodenUnter(position)
	if material == Enum.Material.Water then
		return
	end
	local fleck = Instance.new("Part")
	fleck.Shape = Enum.PartType.Cylinder
	fleck.Size = Vector3.new(0.05, groesse, groesse * (0.7 + math.random() * 0.5))
	fleck.CFrame = CFrame.new(boden + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, math.random() * 6, math.rad(90))
	fleck.Color = Color3.fromRGB(70, 8, 8)
	fleck.Material = Enum.Material.Glass -- glänzt leicht nass
	fleck.Transparency = 0.25
	fleck.Anchored = true
	fleck.CanCollide = false
	fleck.CanQuery = false
	fleck.CanTouch = false
	fleck.CastShadow = false
	fleck.Parent = ordner
	TweenService:Create(fleck, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 6), { Transparency = 1 }):Play()
	Debris:AddItem(fleck, 10.5)
	table.insert(flecken, fleck)
	if #flecken > 30 then
		local alt = table.remove(flecken, 1)
		alt:Destroy()
	end
end

---------------------------------------------------------------------
-- ZACKIGER BLITZ von oben (Sturm-Treffer)
---------------------------------------------------------------------
local function blitz(von, bis, farbe, dicke)
	local punkte = { von }
	local teile = 6
	for i = 1, teile - 1 do
		local p = von:Lerp(bis, i / teile)
		table.insert(punkte, p + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.6)
	end
	table.insert(punkte, bis)
	for i = 1, #punkte - 1 do
		local a, b = punkte[i], punkte[i + 1]
		local stueck = Instance.new("Part")
		stueck.Anchored = true
		stueck.CanCollide = false
		stueck.CanQuery = false
		stueck.CanTouch = false
		stueck.CastShadow = false
		stueck.Material = Enum.Material.Neon
		stueck.Color = farbe
		stueck.Size = Vector3.new(dicke, dicke, (b - a).Magnitude)
		stueck.CFrame = CFrame.lookAt((a + b) / 2, b)
		stueck.Parent = ordner
		TweenService:Create(stueck, TweenInfo.new(0.18), { Transparency = 1, Size = Vector3.new(0.02, 0.02, stueck.Size.Z) }):Play()
		Debris:AddItem(stueck, 0.2)
	end
end

---------------------------------------------------------------------
-- SCHOCKWELLE: ein Ring aus leuchtenden Stücken, der sich ausbreitet, plus Staub
---------------------------------------------------------------------
local function schockwelle(mitte, radius, farbe, staubFarbe, dauer)
	dauer = dauer or 0.35
	local stuecke = 28
	for i = 1, stuecke do
		local w = i / stuecke * math.pi * 2
		local richtung = Vector3.new(math.cos(w), 0, math.sin(w))
		local teil = Instance.new("Part")
		teil.Anchored = true
		teil.CanCollide = false
		teil.CanQuery = false
		teil.CanTouch = false
		teil.CastShadow = false
		teil.Material = Enum.Material.Neon
		teil.Color = farbe
		teil.Transparency = 0.15
		local bogen = 2 * math.pi * 1 / stuecke * 1.15
		teil.Size = Vector3.new(bogen, 0.25, 0.35)
		teil.CFrame = CFrame.lookAt(mitte + richtung * 1, mitte + richtung * 2) * CFrame.new(0, 0.15, 0)
		teil.Parent = ordner
		local ziel = CFrame.lookAt(mitte + richtung * radius, mitte + richtung * (radius + 1)) * CFrame.new(0, 0.15, 0)
		local bogenZiel = 2 * math.pi * radius / stuecke * 1.15
		TweenService:Create(teil, TweenInfo.new(dauer, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CFrame = ziel, Size = Vector3.new(bogenZiel, 0.08, 0.9), Transparency = 1,
		}):Play()
		Debris:AddItem(teil, dauer + 0.05)
	end
	-- Staub wird nach außen gedrückt: 12 Quellen im Kreis, jede zeigt nach außen und etwas hoch
	if staubFarbe then
		for i = 1, 12 do
			local w = i / 12 * math.pi * 2
			local richtung = Vector3.new(math.cos(w), 0, math.sin(w))
			local quelle = anker(CFrame.lookAt(mitte + richtung * radius * 0.25, mitte + richtung * 10 + Vector3.new(0, 3, 0)), 2.5)
			ausbruch(quelle, 3, {
				Texture = TEX.rauch,
				Color = ColorSequence.new(staubFarbe),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, radius * 0.45 + 2) }),
				Lifetime = NumberRange.new(0.9, 1.6),
				Speed = NumberRange.new(radius * 1.2, radius * 2),
				Drag = 5,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(15, 15),
				RotSpeed = NumberRange.new(-40, 40),
				Rotation = NumberRange.new(0, 360),
			})
		end
	end
end

---------------------------------------------------------------------
-- DIE EFFEKTE
---------------------------------------------------------------------
local Arten = {}

function Arten.Funken(position, farbe, krit)
	local a = anker(position, 1)
	ausbruch(a, if krit then 22 else 10, {
		Texture = TEX.funke,
		Color = ColorSequence.new(Color3.new(1, 1, 1), farbe),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if krit then 0.5 else 0.35), NumberSequenceKeypoint.new(1, 0) }),
		Squash = NumberSequence.new(-1.5), -- langgezogene Streifen
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.15, 0.35),
		Speed = NumberRange.new(14, 28),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 6,
		Acceleration = Vector3.new(0, -30, 0),
	})
	licht(a, farbe, if krit then 12 else 7, 2.5, 0.2)
end

function Arten.Treffer(position, farbe, krit, element, von, toetlich)
	-- Richtung der Spritzer: vom Angreifer weg
	local weg = Vector3.new(0, 0, 0)
	if typeof(von) == "Vector3" then
		local d = position - von
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then
			weg = d.Unit
		end
	end
	local cf = if weg.Magnitude > 0 then CFrame.lookAt(position, position + weg + Vector3.new(0, 0.35, 0)) else CFrame.new(position)
	local a = anker(cf, 2)
	local nah = abstandZuMir(position) < 80

	-- 0) Nahkampf-Treffer (Angreifer steht nah dran): leuchtender Sichel-Schnitt am Monster
	if typeof(von) == "Vector3" and (position - von).Magnitude < 14 then
		SchwertVfx.schnitt(position, von, krit or toetlich, SchwertVfx.palette({ [element or "Koerper"] = 1 }))
	end

	-- 1) Funkenstreifen (helles Aufblitzen am Trefferpunkt)
	ausbruch(a, if krit then 26 else 12, {
		Texture = TEX.funke,
		Color = ColorSequence.new(Color3.new(1, 1, 1), farbe),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if krit then 0.55 else 0.4), NumberSequenceKeypoint.new(1, 0) }),
		Squash = NumberSequence.new(-1.6),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.12, 0.3),
		Speed = NumberRange.new(18, 34),
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Front,
		Drag = 7,
		Acceleration = Vector3.new(0, -35, 0),
	})
	-- Ein heller "Stern" genau am Trefferpunkt (sehr kurz, wirkt wie ein Aufprall-Blitz)
	ausbruch(a, 1, {
		Texture = TEX.funke,
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if krit then 5 else 3.2), NumberSequenceKeypoint.new(1, 0.5) }),
		Transparency = NumberSequence.new(0, 1),
		Lifetime = NumberRange.new(0.08),
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
	})
	licht(a, farbe, if krit then 14 else 9, if krit then 4 else 2.5, 0.22)

	-- 2) Blut: dunkler Nebel und Tropfen, die in Schlagrichtung spritzen und fallen
	if element == "Koerper" or element == "Glut" or toetlich then
		ausbruch(a, if krit or toetlich then 6 else 3, {
			Texture = TEX.rauch,
			Color = ColorSequence.new(BLUT),
			Transparency = NumberSequence.new(0.35, 1),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4) }),
			Lifetime = NumberRange.new(0.35, 0.6),
			Speed = NumberRange.new(3, 7),
			SpreadAngle = Vector2.new(40, 40),
			EmissionDirection = Enum.NormalId.Front,
			Drag = 5,
			LightEmission = 0,
			Rotation = NumberRange.new(0, 360),
		})
		ausbruch(a, if krit or toetlich then 16 else 8, {
			Texture = TEX.funke,
			Color = ColorSequence.new(Color3.fromRGB(150, 20, 20), Color3.fromRGB(70, 5, 5)),
			LightEmission = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.15) }),
			Lifetime = NumberRange.new(0.4, 0.7),
			Speed = NumberRange.new(10, 20),
			SpreadAngle = Vector2.new(35, 35),
			EmissionDirection = Enum.NormalId.Front,
			Acceleration = Vector3.new(0, -60, 0),
		})
		if nah and (krit or toetlich or math.random() < 0.35) then
			task.delay(0.35, blutfleck, position + weg * (2 + math.random() * 2), 1.2 + math.random() * 1.6)
		end
		if toetlich then
			ton(a, TOENE.blut, 0.45, 0.9)
		end
	end

	-- 3) Element-Effekt
	if element == "Glut" then
		ausbruch(a, 14, {
			Texture = TEX.feuer,
			Color = ColorSequence.new(Color3.fromRGB(255, 210, 110), Color3.fromRGB(200, 50, 10)),
			LightEmission = 1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) }),
			Lifetime = NumberRange.new(0.25, 0.45),
			Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 12, 0),
			Rotation = NumberRange.new(0, 360),
		})
	elseif element == "Frost" then
		ausbruch(a, 16, {
			Texture = TEX.funke,
			Color = ColorSequence.new(Color3.fromRGB(230, 255, 255), ELEMENT_FARBE.Frost),
			LightEmission = 0.6,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }),
			Squash = NumberSequence.new(1.2), -- breite Splitter
			Lifetime = NumberRange.new(0.3, 0.55),
			Speed = NumberRange.new(10, 20),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -40, 0),
			RotSpeed = NumberRange.new(-300, 300),
		})
		ausbruch(a, 4, {
			Texture = TEX.rauch,
			Color = ColorSequence.new(Color3.fromRGB(220, 250, 255)),
			Transparency = NumberSequence.new(0.4, 1),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.5) }),
			Lifetime = NumberRange.new(0.5, 0.8),
			Speed = NumberRange.new(2, 4),
			SpreadAngle = Vector2.new(180, 180),
			LightEmission = 0.3,
		})
		if nah then
			ton(a, TOENE.eis, 0.25, 1.4)
		end
	elseif element == "Sturm" then
		blitz(position + Vector3.new((math.random() - 0.5) * 3, 7, (math.random() - 0.5) * 3), position, ELEMENT_FARBE.Sturm, 0.22)
		ausbruch(a, 18, {
			Texture = TEX.funke,
			Color = ColorSequence.new(Color3.new(1, 1, 1), ELEMENT_FARBE.Sturm),
			LightEmission = 1,
			Size = NumberSequence.new(0.3, 0),
			Squash = NumberSequence.new(-2),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.08, 0.18),
			Speed = NumberRange.new(20, 40),
			SpreadAngle = Vector2.new(180, 180),
		})
		licht(a, ELEMENT_FARBE.Sturm, 18, 5, 0.15)
		if nah then
			ton(a, TOENE.blitz, 0.35, 0.8)
		end
	end
end

function Arten.Ring(position, radius, farbe)
	local _, bodenFarbe = bodenUnter(position)
	schockwelle(position, radius, farbe, bodenFarbe:Lerp(Color3.fromRGB(150, 140, 125), 0.4), 0.35)
	local a = anker(position + Vector3.new(0, 1, 0), 1)
	licht(a, farbe, radius * 1.5, 2, 0.35)
end

function Arten.Einschlag(position, radius, farbe, element)
	local boden, bodenFarbe, material = bodenUnter(position)
	local staub = bodenFarbe:Lerp(Color3.fromRGB(150, 140, 125), 0.35)
	schockwelle(boden, radius, farbe, staub, 0.4)
	-- Große Staubwolke in der Mitte, die langsam hochsteigt
	local mitte = anker(boden + Vector3.new(0, 0.5, 0), 4)
	ausbruch(mitte, 10, {
		Texture = TEX.rauch,
		Color = ColorSequence.new(staub),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, radius * 0.8 + 3) }),
		Lifetime = NumberRange.new(1.4, 2.4),
		Speed = NumberRange.new(4, 9),
		Drag = 3,
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 1.5, 0),
		RotSpeed = NumberRange.new(-30, 30),
		Rotation = NumberRange.new(0, 360),
	})
	-- Steinbrocken (mit Feuer glühend)
	local glueht = if element == "Glut" then Color3.fromRGB(255, 120, 40) else nil
	brockenWerfen(boden, math.clamp(math.floor(radius * 1.4), 6, 16), bodenFarbe, material, 18 + radius, math.clamp(radius / 6, 0.8, 1.6), glueht)
	-- Glühende Risse, die zackig vom Einschlag weglaufen
	local rissFarbe = if element == "Frost" then ELEMENT_FARBE.Frost else farbe
	for i = 1, 7 do
		local winkel = i / 7 * math.pi * 2 + math.random() * 0.5
		local p = boden + Vector3.new(0, 0.06, 0)
		local laenge = radius * (0.5 + math.random() * 0.4)
		local stuecke = 4
		for _ = 1, stuecke do
			winkel += (math.random() - 0.5) * 0.9
			local schritt = Vector3.new(math.cos(winkel), 0, math.sin(winkel)) * (laenge / stuecke)
			local riss = Instance.new("Part")
			riss.Anchored = true
			riss.CanCollide = false
			riss.CanQuery = false
			riss.CanTouch = false
			riss.CastShadow = false
			riss.Material = Enum.Material.Neon
			riss.Color = rissFarbe
			riss.Size = Vector3.new(0.3, 0.05, schritt.Magnitude + 0.2)
			riss.CFrame = CFrame.lookAt(p + schritt / 2, p + schritt)
			riss.Parent = ordner
			TweenService:Create(riss, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.25), {
				Transparency = 1, Color = Color3.fromRGB(40, 20, 10), Size = Vector3.new(0.12, 0.05, riss.Size.Z),
			}):Play()
			Debris:AddItem(riss, 1.5)
			p += schritt
		end
	end
	licht(mitte, farbe, radius * 2.2, 5, 0.5)
	ton(mitte, TOENE.einschlag, 0.8, 0.55)
	-- Kamera wackelt, wenn man nah dran ist
	local abstand = abstandZuMir(boden)
	if abstand < radius * 4 then
		Spielgefuehl.wackeln(math.clamp(0.55 - abstand / (radius * 8), 0.15, 0.55))
	end
end

function Arten.Explosion(position, radius, farbe, element)
	local a = anker(position, 3)
	-- Feuerball: leuchtende Kugel, die schnell wächst und verblasst
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.Neon
	ball.Color = farbe:Lerp(Color3.new(1, 1, 1), 0.35)
	ball.Size = Vector3.new(1, 1, 1)
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	ball.CFrame = CFrame.new(position)
	ball.Parent = ordner
	TweenService:Create(ball, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.one * radius * 1.6, Transparency = 1, Color = farbe,
	}):Play()
	Debris:AddItem(ball, 0.3)
	ausbruch(a, 22, {
		Texture = TEX.feuer,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 230, 160)),
			ColorSequenceKeypoint.new(0.4, farbe),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 20, 10)),
		}),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.5), NumberSequenceKeypoint.new(1, radius * 0.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.3, 0.55),
		Speed = NumberRange.new(radius * 2, radius * 4),
		Drag = 8,
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-90, 90),
	})
	-- Dunkler Rauch, der hinterher aufsteigt
	ausbruch(a, 8, {
		Texture = TEX.rauch,
		Color = ColorSequence.new(Color3.fromRGB(45, 38, 34)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.4), NumberSequenceKeypoint.new(1, radius * 1.3) }),
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 4, 0),
		Drag = 2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
	})
	ausbruch(a, 20, {
		Texture = TEX.funke,
		Color = ColorSequence.new(Color3.fromRGB(255, 220, 140), farbe),
		LightEmission = 1,
		Size = NumberSequence.new(0.3, 0),
		Squash = NumberSequence.new(-1.5),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.4, 0.9),
		Speed = NumberRange.new(20, 40),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -40, 0),
		Drag = 2,
	})
	licht(a, farbe, radius * 3, 6, 0.45)
	local boden = bodenUnter(position)
	if (boden - position).Magnitude < 4 then
		schockwelle(boden, radius * 1.1, farbe, nil, 0.25)
	end
	ton(a, TOENE.explosion, 0.5, 1.2)
	local abstand = abstandZuMir(position)
	if abstand < 30 then
		Spielgefuehl.wackeln(0.18)
	end
end

function Arten.Linie(cframe, breite, laenge, element)
	local glut = element == "Glut"
	local _, bodenFarbe, material = bodenUnter(cframe.Position)
	local anzahl = math.floor(laenge / 3)
	task.spawn(function()
		for i = 1, anzahl do
			local p = (cframe * CFrame.new((math.random() - 0.5) * breite * 0.6, 0, -i * 3)).Position
			local s = (1.4 + math.random() * 1.2) * math.clamp(breite / 6, 0.8, 1.6)
			local fels = Instance.new("Part")
			fels.Anchored = true
			fels.CanCollide = false
			fels.CanQuery = false
			fels.CanTouch = false
			fels.Size = Vector3.new(s, s * 1.8, s)
			fels.Color = if glut then Color3.fromRGB(255, 110, 30) else bodenFarbe:Lerp(Color3.new(0, 0, 0), 0.2)
			fels.Material = if glut then Enum.Material.Neon else (if material == Enum.Material.Air then Enum.Material.Rock else material)
			local schief = CFrame.Angles((math.random() - 0.5) * 0.8, math.random() * 3, (math.random() - 0.5) * 0.8)
			fels.CFrame = CFrame.new(p - Vector3.new(0, s, 0)) * schief
			fels.Parent = ordner
			TweenService:Create(fels, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = CFrame.new(p + Vector3.new(0, s * 0.5, 0)) * schief }):Play()
			task.delay(0.5, function()
				TweenService:Create(fels, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(p - Vector3.new(0, s, 0)) * schief, Transparency = 0.5 }):Play()
			end)
			Debris:AddItem(fels, 1.1)
			local a = anker(p, 2)
			ausbruch(a, 3, {
				Texture = TEX.rauch,
				Color = ColorSequence.new(bodenFarbe:Lerp(Color3.fromRGB(150, 140, 125), 0.4)),
				Transparency = NumberSequence.new(0.5, 1),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) }),
				Lifetime = NumberRange.new(0.6, 1),
				Speed = NumberRange.new(3, 6),
				SpreadAngle = Vector2.new(50, 50),
				EmissionDirection = Enum.NormalId.Top,
				Drag = 3,
			})
			brockenWerfen(p, 2, bodenFarbe, material, 14, 0.6, if glut then Color3.fromRGB(255, 120, 40) else nil)
			if i % 3 == 1 then
				ton(a, TOENE.einschlag, 0.4, 0.7)
			end
			task.wait(0.025)
		end
	end)
	if abstandZuMir(cframe.Position) < laenge + 10 then
		Spielgefuehl.wackeln(0.3)
	end
end

function Arten.Funkeln(wurzel, farbe)
	if typeof(wurzel) ~= "Instance" or not wurzel.Parent then
		return
	end
	local a = Instance.new("Attachment")
	a.Parent = wurzel
	ausbruch(a, 30, {
		Texture = TEX.funke,
		Color = ColorSequence.new(Color3.new(1, 1, 1), farbe),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 4, 0),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	})
	licht(a, farbe, 12, 2, 0.8)
	Debris:AddItem(a, 1.5)
end

function Arten.Stufe(wurzel)
	if typeof(wurzel) ~= "Instance" or not wurzel.Parent then
		return
	end
	local gold = Color3.fromRGB(255, 214, 120)
	local boden = bodenUnter(wurzel.Position)
	-- Lichtsäule: ein hoher, leuchtender Zylinder, der schmaler wird und verblasst
	local saeule = Instance.new("Part")
	saeule.Shape = Enum.PartType.Cylinder
	saeule.Material = Enum.Material.Neon
	saeule.Color = gold
	saeule.Transparency = 0.3
	saeule.Size = Vector3.new(40, 4, 4)
	saeule.CFrame = CFrame.new(boden + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.rad(90))
	saeule.Anchored = true
	saeule.CanCollide = false
	saeule.CanQuery = false
	saeule.CanTouch = false
	saeule.CastShadow = false
	saeule.Parent = ordner
	TweenService:Create(saeule, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(40, 0.3, 0.3), Transparency = 1 }):Play()
	Debris:AddItem(saeule, 1.3)
	schockwelle(boden, 12, gold, Color3.fromRGB(200, 180, 140), 0.5)
	Arten.Funkeln(wurzel, gold)
	local a = anker(boden + Vector3.new(0, 4, 0), 3)
	licht(a, gold, 30, 4, 1.5)
	ton(a, TOENE.stufe, 0.7, 0.7)
end

---------------------------------------------------------------------
-- Nachrichten vom Server annehmen
---------------------------------------------------------------------
Remotes:WaitForChild("Vfx").OnClientEvent:Connect(function(name, ...)
	local art = Arten[name] or SchwertVfx.Arten[name]
	if art then
		-- Ein fehlerhafter Effekt soll niemals das ganze Skript anhalten
		local ok, fehler = pcall(art, ...)
		if not ok then
			warn("Effekt " .. tostring(name) .. " ging schief: " .. tostring(fehler))
		end
	end
end)
