-- Effekte.luau (ModuleScript)
-- Sichtbare Effekte im Kampf. Zwei Arten:
--   1) SPIELWICHTIGE Effekte baut der Server selbst in die Welt (alle sehen genau dasselbe):
--      rote BODENWARNUNGEN vor starken Gegner-Angriffen, Flächen am Boden (brennender Boden, Eis).
--   2) SCHMUCK-Effekte (Funken, Blut, Schockwellen, Steinbrocken, Staub …) schickt der Server
--      nur als kurze Nachricht über das RemoteEvent "Vfx" an alle Geräte. Jedes Gerät baut sie
--      dann selbst (VfxSpieler.client.luau). Das ist viel flüssiger und entlastet den Server,
--      so macht man das auch in großen Roblox-Spielen.
-- Schwebende Schadenszahlen gibt es nach dem Leitfaden nicht (lassen sich in
-- Einstellungen.Schadenszahlen einschalten).

local Debris = game:GetService("Debris") -- räumt Dinge nach einer Zeit automatisch weg
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local vfxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Vfx")

local Effekte = {}

local ordner = Instance.new("Folder")
ordner.Name = "Effekte"
ordner.Parent = workspace

-- Schickt einen Schmuck-Effekt an alle Geräte. name = welcher Effekt, danach seine Angaben.
function Effekte.vfx(name, ...)
	vfxRemote:FireAllClients(name, ...)
end

-- Funken an einer Stelle (z. B. wo ein Geschoss einschlägt). krit = größer und heller.
function Effekte.funken(position, farbe, krit)
	Effekte.vfx("Funken", position, farbe, krit == true)
end

-- Ein Treffer an einem Monster: Funken, Blutspritzer, Element-Effekt.
-- von = Position des Angreifers (für die Richtung der Spritzer), toetlich = der Treffer hat getötet
function Effekte.treffer(position, farbe, krit, element, von, toetlich)
	Effekte.vfx("Treffer", position, farbe, krit == true, element or "Koerper", von, toetlich == true)
end

-- Lässt eine Figur aufleuchten (z. B. nach einem Kauf oder Stufenaufstieg)
function Effekte.funkeln(figur, farbe)
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if wurzel then
		Effekte.vfx("Funkeln", wurzel, farbe or Color3.fromRGB(255, 220, 90))
	end
end

-- Schockwelle, die sich am Boden ausbreitet (Wirbel, Explosionen)
function Effekte.ring(position, radius, farbe)
	Effekte.vfx("Ring", position, radius, farbe)
end

-- Schwerer Einschlag: Schockwelle, Staub, hochfliegende Steinbrocken, glühende Risse, Licht.
-- (Erdstoß, Boss-Stampfer, Sprung-Landungen)
function Effekte.einschlag(position, radius, farbe, element)
	Effekte.vfx("Einschlag", position, radius, farbe, element or "Koerper")
end

-- Explosion eines Zaubers (Glutgeschoss): Feuerball, Rauch, Funken, Licht, kleine Schockwelle
function Effekte.explosion(position, radius, farbe, element)
	Effekte.vfx("Explosion", position, radius, farbe, element or "Glut")
end

-- Leuchtende Schwertbögen eines Spielers (für die ANDEREN Geräte; das eigene Gerät zeigt sie
-- schon sofort selbst). Gebaut wird alles in SchwertVfx.luau.
-- typ = Skill-Typ ("Hieb", "Wirbel", "Stoss", "Sprint"), combo = Schlag-Nummer, w = Skill-Werte
function Effekte.schwung(player, typ, combo, tempo, w)
	Effekte.vfx("Schwung", player, typ, combo, tempo, {
		Aushol = w.Aushol,
		Strecke = w.Strecke,
		Elemente = w.Elemente,
	})
end

-- BODENBRUCH: Der Boden bricht in X-Form in rote und schwarze Scherben auf
-- (mit Staub, Glut, Funken, Lichtblitz, Kamerawackeln). richtung = Blickrichtung des Angreifers.
function Effekte.bodenbruch(position, richtung, groesse, elemente, stark)
	Effekte.vfx("Bodenbruch", position, richtung, groesse, elemente, stark ~= false)
end

-- Felsbrocken brechen nacheinander entlang einer Linie aus dem Boden (Boss-Bodenlinie)
function Effekte.linie(cframe, breite, laenge, element)
	Effekte.vfx("Linie", cframe, breite, laenge, element or "Koerper")
end

-- Macht ein fliegendes Geschoss hübsch: Lichtschweif, Glutfunken / Frostnebel / Blitzfunken.
-- Die Teilchen hängen am Geschoss selbst, das der Server bewegt.
function Effekte.geschossSchmuck(kugel, farbe, element)
	local laenge = math.max(kugel.Size.X, kugel.Size.Y, kugel.Size.Z)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, laenge * 0.3, 0)
	a0.Parent = kugel
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -laenge * 0.3, 0)
	a1.Parent = kugel
	local schweif = Instance.new("Trail")
	schweif.Attachment0 = a0
	schweif.Attachment1 = a1
	schweif.Color = ColorSequence.new(farbe:Lerp(Color3.new(1, 1, 1), 0.5), farbe)
	schweif.LightEmission = 1
	schweif.LightInfluence = 0
	schweif.Lifetime = 0.22
	schweif.MinLength = 0.05
	schweif.WidthScale = NumberSequence.new(1, 0)
	schweif.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	schweif.FaceCamera = true
	schweif.Parent = kugel

	-- Heller Kern (leuchtet über "Bloom" weich nach)
	local mitte = Instance.new("Attachment")
	mitte.Parent = kugel
	local kern = Instance.new("ParticleEmitter")
	kern.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	kern.Color = ColorSequence.new(Color3.new(1, 1, 1), farbe)
	kern.LightEmission = 1
	kern.LightInfluence = 0
	kern.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, laenge * 1.6), NumberSequenceKeypoint.new(1, laenge * 0.4) })
	kern.Transparency = NumberSequence.new(0.2, 1)
	kern.Lifetime = NumberRange.new(0.08, 0.12)
	kern.Rate = 50
	kern.Speed = NumberRange.new(0)
	kern.LockedToPart = true
	kern.Parent = mitte

	local spur = Instance.new("ParticleEmitter")
	spur.LightEmission = 1
	spur.LightInfluence = 0
	spur.Rate = 45
	spur.SpreadAngle = Vector2.new(180, 180)
	if element == "Glut" then
		spur.Texture = "rbxasset://textures/particles/fire_main.dds"
		spur.Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(200, 50, 10))
		spur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, laenge * 1.1), NumberSequenceKeypoint.new(1, 0) })
		spur.Lifetime = NumberRange.new(0.2, 0.35)
		spur.Speed = NumberRange.new(1, 3)
		spur.Acceleration = Vector3.new(0, 6, 0)
	elseif element == "Frost" then
		spur.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spur.Color = ColorSequence.new(Color3.fromRGB(220, 250, 255))
		spur.Transparency = NumberSequence.new(0.5, 1)
		spur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, laenge * 0.6), NumberSequenceKeypoint.new(1, laenge * 1.6) })
		spur.Lifetime = NumberRange.new(0.3, 0.5)
		spur.Speed = NumberRange.new(0.5, 1.5)
		spur.LightEmission = 0.3
	else
		spur.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spur.Color = ColorSequence.new(farbe:Lerp(Color3.new(1, 1, 1), 0.3))
		spur.Size = NumberSequence.new(laenge * 0.35, 0)
		spur.Lifetime = NumberRange.new(0.1, 0.25)
		spur.Speed = NumberRange.new(4, 9)
		spur.Drag = 4
	end
	spur.Parent = mitte
end

-- Flache Scheibe auf dem Boden (Zylinder liegt auf der Seite, um 90° gedreht)
local function scheibe(position, durchmesser, farbe, transparenz)
	local teil = Instance.new("Part")
	teil.Shape = Enum.PartType.Cylinder
	teil.Anchored = true
	teil.CanCollide = false
	teil.CanTouch = false
	teil.CanQuery = false
	teil.Material = Enum.Material.Neon
	teil.Color = farbe
	teil.Transparency = transparenz
	teil.Size = Vector3.new(0.15, durchmesser, durchmesser)
	teil.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	teil.Parent = ordner
	return teil
end

-- BODENWARNUNG: zeigt, wo gleich ein starker Angriff einschlägt.
-- form = "Kreis" (groesse = Radius) oder "Linie" (groesse = Vector2: Breite, Länge; cframe zeigt in Laufrichtung)
-- Ein dunkelroter Umriss erscheint sofort, eine hellere Füllung wächst bis zum Einschlag.
function Effekte.warnung(cframe, form, groesse, dauer)
	local rot = Color3.fromRGB(200, 30, 20)
	local boden = cframe.Position
	if form == "Kreis" then
		local umriss = scheibe(boden + Vector3.new(0, 0.05, 0), groesse * 2, rot, 0.65)
		local fuellung = scheibe(boden + Vector3.new(0, 0.1, 0), 0.5, Color3.fromRGB(255, 80, 40), 0.45)
		TweenService:Create(fuellung, TweenInfo.new(dauer, Enum.EasingStyle.Linear), { Size = Vector3.new(0.15, groesse * 2, groesse * 2) }):Play()
		Debris:AddItem(umriss, dauer + 0.05)
		Debris:AddItem(fuellung, dauer + 0.05)
	else
		local breite, laenge = groesse.X, groesse.Y
		local flach = CFrame.lookAt(boden, boden + Vector3.new(cframe.LookVector.X, 0, cframe.LookVector.Z))
		local function streifen(l, transparenz, farbe, hoehe)
			local teil = Instance.new("Part")
			teil.Anchored = true
			teil.CanCollide = false
			teil.CanQuery = false
			teil.CanTouch = false
			teil.Material = Enum.Material.Neon
			teil.Color = farbe
			teil.Transparency = transparenz
			teil.Size = Vector3.new(breite, 0.15, l)
			teil.CFrame = flach * CFrame.new(0, hoehe, -l / 2)
			teil.Parent = ordner
			return teil
		end
		local umriss = streifen(laenge, 0.65, rot, 0.05)
		local fuellung = streifen(0.5, 0.45, Color3.fromRGB(255, 80, 40), 0.1)
		TweenService:Create(fuellung, TweenInfo.new(dauer, Enum.EasingStyle.Linear), {
			Size = Vector3.new(breite, 0.15, laenge), CFrame = flach * CFrame.new(0, 0.1, -laenge / 2),
		}):Play()
		Debris:AddItem(umriss, dauer + 0.05)
		Debris:AddItem(fuellung, dauer + 0.05)
	end
end

-- FLÄCHE AM BODEN: brennender Boden (Glut), Eisfläche (Frost) …
-- Gibt das Teil zurück, damit der Aufrufer prüfen kann, wer darin steht.
function Effekte.bodenFlaeche(cframe, groesse, element, dauer)
	local farben = {
		Glut = Color3.fromRGB(255, 110, 30),
		Frost = Color3.fromRGB(127, 227, 240),
		Sturm = Color3.fromRGB(191, 227, 255),
	}
	local farbe = farben[element] or Color3.fromRGB(150, 150, 150)
	local teil = Instance.new("Part")
	teil.Name = "Flaeche_" .. element
	teil.Anchored = true
	teil.CanCollide = false
	teil.CanQuery = false
	teil.CanTouch = false
	teil.Material = if element == "Frost" then Enum.Material.Ice else Enum.Material.Neon
	teil.Color = farbe
	teil.Transparency = 0.45
	teil.Size = groesse
	teil.CFrame = cframe
	teil.Parent = ordner
	if element == "Glut" then
		local flammen = Instance.new("ParticleEmitter")
		flammen.Texture = "rbxasset://textures/particles/fire_main.dds"
		flammen.Color = ColorSequence.new(farbe, Color3.fromRGB(255, 200, 80))
		flammen.LightEmission = 1
		flammen.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 0) })
		flammen.Lifetime = NumberRange.new(0.5, 0.9)
		flammen.Speed = NumberRange.new(2, 5)
		flammen.Rate = math.clamp(groesse.X * groesse.Z * 0.6, 10, 120)
		flammen.EmissionDirection = Enum.NormalId.Top
		flammen.Parent = teil
	end
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = math.max(groesse.X, groesse.Z)
	licht.Brightness = 1.5
	licht.Parent = teil
	task.delay(dauer - 0.4, function()
		if teil.Parent then
			TweenService:Create(teil, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			TweenService:Create(licht, TweenInfo.new(0.4), { Brightness = 0 }):Play()
		end
	end)
	Debris:AddItem(teil, dauer)
	return teil
end

-- Steht ein Punkt in einer Fläche? (nur waagerecht geprüft)
function Effekte.inFlaeche(teil, position)
	local lokal = teil.CFrame:PointToObjectSpace(position)
	return math.abs(lokal.X) <= teil.Size.X / 2 and math.abs(lokal.Z) <= teil.Size.Z / 2
end

-- Kleiner schwebender Text (z. B. "Ausgewichen" oder "Geblockt"), nur kurz
function Effekte.hinweis(teil, text, farbe)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 30)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = teil
	gui.Parent = teil
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Garamond
	label.TextScaled = true
	label.Text = string.upper(text) -- Großbuchstaben wie die Namensschilder
	label.TextColor3 = farbe or Color3.fromRGB(220, 220, 220)
	label.TextStrokeColor3 = Color3.fromRGB(20, 10, 5)
	label.TextStrokeTransparency = 0.1
	label.Parent = gui
	TweenService:Create(gui, TweenInfo.new(0.7), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 0.75)
end

return Effekte
