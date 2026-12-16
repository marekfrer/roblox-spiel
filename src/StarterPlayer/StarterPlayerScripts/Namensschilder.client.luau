-- Namensschilder.client.luau
-- Gestaltet die Namensschilder über den Monstern im Stil des Spiels um:
--   * eine schwarze Platte hinter dem Namen (wie bei den Schildern in der Lobby)
--   * Elite- und Boss-Monster bekommen einen Rand in ihrer Farbe
--   * der Lebensbalken bekommt einen Rand und einen Glanz-Verlauf
--
-- Warum hier und nicht im Server-Skript MonsterBauer.luau? Das Schild baut der Server,
-- und an MonsterBauer.luau arbeitet gerade ein anderer Teil des Projekts (3D-Modelle).
-- Darum hängen wir hier auf dem Gerät nur ein paar Teile dazu. Was der Server später
-- am Schild ändert (Lebensbalken), funktioniert weiter wie vorher.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local function umgestalten(monster)
	-- Das Schild kommt evtl. erst kurz nach dem Monster an: bis zu 5 Sekunden warten
	local schild
	for _ = 1, 50 do
		schild = monster:FindFirstChild("Namensschild", true)
		if schild or not monster.Parent then
			break
		end
		task.wait(0.1)
	end
	if not schild or schild:GetAttribute("Umgestaltet") then
		return
	end
	schild:SetAttribute("Umgestaltet", true)

	local nameText = schild:FindFirstChild("NameText")
	if nameText then
		nameText.Font = UiStil.Schrift.Schild
		nameText.TextSize = 17
		nameText.TextStrokeTransparency = 0.6
		nameText.ZIndex = 3
		-- Schwarze Platte hinter dem Namen. Ihre Breite folgt der Textbreite.
		local platte = Instance.new("Frame")
		platte.Name = "Platte"
		platte.AnchorPoint = Vector2.new(0.5, 0.5)
		platte.Position = UDim2.new(0.5, 0, 0, nameText.AbsoluteSize.Y / 2)
		platte.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
		platte.BackgroundTransparency = 0.25
		platte.BorderSizePixel = 0
		platte.ZIndex = 2
		platte.Parent = schild
		-- Normale Monster: heller dünner Rand. Elite/Boss: Rand in der Namensfarbe.
		local istBesonders = (monster:GetAttribute("Elite") or 1) > 1 or monster:GetAttribute("Boss")
		local rand = Instance.new("UIStroke")
		rand.Color = if istBesonders then nameText.TextColor3 else Color3.fromRGB(110, 100, 88)
		rand.Thickness = 1
		rand.Transparency = if istBesonders then 0 else 0.25
		rand.Parent = platte
		local function anpassen()
			local b = nameText.TextBounds
			platte.Size = UDim2.fromOffset(b.X + 18, math.max(18, b.Y + 4))
			platte.Position = UDim2.new(0.5, 0, 0, nameText.Size.Y.Offset / 2)
		end
		nameText:GetPropertyChangedSignal("TextBounds"):Connect(anpassen)
		anpassen()
	end

	-- Zeile mit den Elite-Eigenschaften (zweites TextLabel ohne Namen "NameText")
	for _, kind in schild:GetChildren() do
		if kind:IsA("TextLabel") and kind ~= nameText then
			kind.Font = UiStil.Schrift.Schild
			kind.TextColor3 = Color3.fromRGB(150, 175, 255)
			kind.TextStrokeTransparency = 0.4
		end
	end

	-- Lebensbalken: dunkler Rand außen, Glanz-Verlauf auf der Füllung
	local balken = schild:FindFirstChild("Balken")
	if balken then
		balken.Size = UDim2.new(0.62, 0, 0, 6)
		balken.BackgroundColor3 = Color3.fromRGB(14, 8, 8)
		local rand = Instance.new("UIStroke")
		rand.Color = Color3.fromRGB(90, 68, 42)
		rand.Thickness = 1
		rand.Parent = balken
		local fuellung = balken:FindFirstChildOfClass("Frame")
		if fuellung then
			local glanz = Instance.new("UIGradient")
			glanz.Rotation = 90
			glanz.Color = ColorSequence.new(Color3.fromRGB(255, 190, 180), Color3.fromRGB(120, 90, 90))
			glanz.Parent = fuellung
		end
	end
end

CollectionService:GetInstanceAddedSignal("Monster"):Connect(function(monster)
	task.spawn(umgestalten, monster)
end)
for _, monster in CollectionService:GetTagged("Monster") do
	task.spawn(umgestalten, monster)
end
