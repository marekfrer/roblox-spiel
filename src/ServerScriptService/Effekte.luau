-- Effekte.luau (ModuleScript)
-- Kleine Hingucker, damit man spürt, wie stark man ist.

local Debris = game:GetService("Debris") -- räumt Dinge nach einer Zeit automatisch weg
local TweenService = game:GetService("TweenService") -- lässt Werte weich ineinander übergehen

local Effekte = {}

-- Lässt eine Schadenszahl (z. B. "-25") über einem Teil hochfliegen.
-- Je mehr Schaden, desto größer die Zahl. Kritische Treffer: orange, größer, mit "!".
function Effekte.schadenszahl(teil, zahl, krit)
	local gui = Instance.new("BillboardGui") -- ein Schild, das immer zur Kamera zeigt
	local groesse = math.clamp(36 + zahl * 0.4, 36, 120) * (if krit then 1.5 else 1)
	gui.Size = UDim2.fromOffset(groesse * 2, groesse)
	gui.StudsOffset = Vector3.new(math.random(-15, 15) / 10, 2, 0) -- etwas zufällig verschieben
	gui.AlwaysOnTop = true
	gui.Adornee = teil
	gui.Parent = teil

	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = if krit then zahl .. "!" else tostring(zahl)
	text.TextScaled = true
	text.Font = Enum.Font.Fantasy
	text.TextColor3 = if krit then Color3.fromRGB(255, 130, 30) else Color3.fromRGB(255, 235, 200)
	text.TextStrokeTransparency = 0
	text.Parent = gui

	-- In 0,8 Sekunden nach oben schweben und unsichtbar werden
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffset = gui.StudsOffset + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(text, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 0.9)
end

-- Lässt eine Figur kurz funkeln (z. B. nach einem Upgrade-Kauf)
function Effekte.funkeln(figur)
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if wurzel then
		local funken = Instance.new("Sparkles")
		funken.SparkleColor = Color3.fromRGB(255, 220, 60)
		funken.Parent = wurzel
		Debris:AddItem(funken, 1.5)
	end
end

-- Ein leuchtender Ring, der sich vom Boden aus ausbreitet (z. B. beim Wirbelschlag)
function Effekte.ring(position, radius, farbe)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = farbe
	ring.Transparency = 0.3
	-- Zylinder liegt auf der Seite, um 90° drehen = flache Scheibe auf dem Boden
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Size = Vector3.new(0.2, 1, 1)
	ring.Parent = workspace

	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, info, { Size = Vector3.new(0.2, radius * 2, radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
end

return Effekte
