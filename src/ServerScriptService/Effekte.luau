-- Effekte.luau (ModuleScript)
-- Sichtbare Effekte, die der Server in die Welt setzt (alle Spieler sehen sie):
--   * Funken bei Treffern (Farbe je nach Schadensart)
--   * leuchtende Ringe (Wirbel, Explosionen)
--   * rote BODENWARNUNGEN vor starken Gegner-Angriffen (Kreis oder Linie, füllt sich bis zum Einschlag)
--   * Flächen am Boden (brennender Boden, Eis)
-- Schwebende Schadenszahlen gibt es bewusst nicht: Treffer spürt man an Funken, Zucken und Ton.

local Debris = game:GetService("Debris") -- räumt Dinge nach einer Zeit automatisch weg
local TweenService = game:GetService("TweenService")

local Effekte = {}

local ordner = Instance.new("Folder")
ordner.Name = "Effekte"
ordner.Parent = workspace

-- Ein unsichtbares Hilfsteil, an dem Teilchen hängen können
local function anker(position)
	local teil = Instance.new("Part")
	teil.Size = Vector3.new(0.2, 0.2, 0.2)
	teil.Transparency = 1
	teil.Anchored = true
	teil.CanCollide = false
	teil.CanQuery = false
	teil.CanTouch = false
	teil.Position = position
	teil.Parent = ordner
	return teil
end

-- Funken an einer Stelle (z. B. wo ein Schwert trifft). krit = größer und heller.
function Effekte.funken(position, farbe, krit)
	local teil = anker(position)
	local funken = Instance.new("ParticleEmitter")
	funken.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	funken.Color = ColorSequence.new(farbe)
	funken.LightEmission = 1
	funken.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, if krit then 0.7 else 0.45), NumberSequenceKeypoint.new(1, 0) })
	funken.Lifetime = NumberRange.new(0.2, 0.45)
	funken.Speed = NumberRange.new(14, 26)
	funken.SpreadAngle = Vector2.new(180, 180)
	funken.Drag = 6
	funken.Rate = 0
	funken.Parent = teil
	funken:Emit(if krit then 26 else 12)
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = if krit then 14 else 8
	licht.Brightness = 3
	licht.Parent = teil
	TweenService:Create(licht, TweenInfo.new(0.25), { Brightness = 0 }):Play()
	Debris:AddItem(teil, 0.6)
end

-- Lässt eine Figur kurz funkeln (z. B. nach einem Kauf)
function Effekte.funkeln(figur)
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if wurzel then
		local funken = Instance.new("Sparkles")
		funken.SparkleColor = Color3.fromRGB(255, 220, 60)
		funken.Parent = wurzel
		Debris:AddItem(funken, 1.5)
	end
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

-- Ein leuchtender Ring, der sich vom Boden aus ausbreitet (z. B. beim Wirbelschlag)
function Effekte.ring(position, radius, farbe)
	local ring = scheibe(position, 1, farbe, 0.3)
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, info, { Size = Vector3.new(0.15, radius * 2, radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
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
	label.Text = text
	label.TextColor3 = farbe or Color3.fromRGB(220, 220, 220)
	label.TextStrokeTransparency = 0.2
	label.Parent = gui
	TweenService:Create(gui, TweenInfo.new(0.7), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 0.75)
end

return Effekte
