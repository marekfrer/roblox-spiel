-- Aktionshinweise.client.luau
-- Ersetzt die graue Roblox-Standardanzeige "F drücken" an Händler, Truhe und Amboss
-- durch eine Plakette im Stil des Spiels:
--
--      [F]  HANDELN
--           Händler
--
-- Wie das geht: Jedes "ProximityPrompt" (Nähe-Auslöser) bekommt den Stil "Custom".
-- Dann zeigt Roblox nichts mehr selbst an, sondern meldet nur "jetzt sichtbar" (PromptShown)
-- und "jetzt unsichtbar" (PromptHidden). Wir bauen in dem Moment unsere eigene Anzeige.
-- Die Taste F funktioniert weiter von allein. Zusätzlich kann man die Plakette anklicken.
-- Das passiert nur auf DEINEM Gerät; der Server merkt davon nichts.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local F = UiStil.Farben

-- Die Plaketten liegen direkt im PlayerGui (nur dort reagieren Knöpfe auf Klicks)
local ablage = spieler:WaitForChild("PlayerGui")

-- Jeden Nähe-Auslöser auf "Custom" stellen (auch solche, die später erst gebaut werden)
local function umstellen(ding)
	if ding:IsA("ProximityPrompt") then
		ding.Style = Enum.ProximityPromptStyle.Custom
	end
end
for _, ding in workspace:GetDescendants() do
	umstellen(ding)
end
workspace.DescendantAdded:Connect(umstellen)

-- Welche Taste steht auf der Plakette? (Tastatur oder Gamepad)
local function tastenText(prompt, eingabeArt)
	if eingabeArt == Enum.ProximityPromptInputType.Gamepad then
		return string.gsub(prompt.GamepadKeyCode.Name, "Button", "")
	elseif eingabeArt == Enum.ProximityPromptInputType.Touch then
		return "●"
	end
	return prompt.KeyboardKeyCode.Name
end

local offen = {} -- offen[prompt] = die Plakette dazu

local function zeigen(prompt, eingabeArt)
	if offen[prompt] then
		offen[prompt]:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Aktionshinweis"
	gui.Adornee = prompt.Parent
	gui.Size = UDim2.fromOffset(320, 60)
	gui.StudsOffset = Vector3.new(0, 0.8, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Active = true
	gui.Parent = ablage

	local reihe = Instance.new("Frame")
	reihe.AnchorPoint = Vector2.new(0.5, 0.5)
	reihe.Position = UDim2.fromScale(0.5, 0.5)
	reihe.Size = UDim2.fromOffset(0, 44)
	reihe.AutomaticSize = Enum.AutomaticSize.X
	reihe.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
	reihe.BackgroundTransparency = 0.12
	reihe.Parent = gui
	UiStil.ecken(reihe, 3)
	UiStil.rahmen(reihe, Color3.fromRGB(120, 110, 95), 1)
	local liste = Instance.new("UIListLayout")
	liste.FillDirection = Enum.FillDirection.Horizontal
	liste.VerticalAlignment = Enum.VerticalAlignment.Center
	liste.Padding = UDim.new(0, 10)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = reihe
	local polster = Instance.new("UIPadding")
	polster.PaddingLeft = UDim.new(0, 7)
	polster.PaddingRight = UDim.new(0, 14)
	polster.Parent = reihe

	-- Die Taste als goldumrandetes Kästchen. Anklicken = wie die Taste drücken.
	local taste = Instance.new("TextButton")
	taste.Size = UDim2.fromOffset(30, 30)
	taste.BackgroundColor3 = Color3.fromRGB(34, 27, 21)
	taste.AutoButtonColor = true
	taste.Font = UiStil.Schrift.Fett
	taste.TextSize = 16
	taste.TextColor3 = F.GoldHell
	taste.Text = tastenText(prompt, eingabeArt)
	taste.LayoutOrder = 1
	taste.Parent = reihe
	UiStil.ecken(taste, 4)
	UiStil.rahmen(taste, F.Gold, 1.5)
	taste.InputBegan:Connect(function(eingabe)
		if eingabe.UserInputType == Enum.UserInputType.MouseButton1 or eingabe.UserInputType == Enum.UserInputType.Touch then
			prompt:InputHoldBegin()
		end
	end)
	taste.InputEnded:Connect(function(eingabe)
		if eingabe.UserInputType == Enum.UserInputType.MouseButton1 or eingabe.UserInputType == Enum.UserInputType.Touch then
			prompt:InputHoldEnd()
		end
	end)

	-- Rechts daneben: was passiert (groß) und an welchem Ding (klein)
	local texte = Instance.new("Frame")
	texte.Size = UDim2.fromOffset(0, 36)
	texte.AutomaticSize = Enum.AutomaticSize.X
	texte.BackgroundTransparency = 1
	texte.LayoutOrder = 2
	texte.Parent = reihe
	local aktion = UiStil.text(texte, {
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		TextWrapped = false,
		Font = UiStil.Schrift.Schild,
		TextSize = 18,
		TextColor3 = F.GoldHell,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = UiStil.gross(prompt.ActionText),
	})
	if prompt.ObjectText ~= "" then
		UiStil.text(texte, {
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.fromOffset(0, 15),
			AutomaticSize = Enum.AutomaticSize.X,
			TextWrapped = false,
			TextSize = 12,
			TextColor3 = F.TextLeise,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = prompt.ObjectText,
		})
	else
		aktion.Position = UDim2.fromOffset(0, 8)
	end

	-- Kurz aufploppen
	local skala = Instance.new("UIScale")
	skala.Scale = 0.7
	skala.Parent = reihe
	TweenService:Create(skala, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	offen[prompt] = gui
end

local function verstecken(prompt)
	local gui = offen[prompt]
	offen[prompt] = nil
	if gui then
		gui:Destroy()
	end
end

ProximityPromptService.PromptShown:Connect(function(prompt, eingabeArt)
	if prompt.Style == Enum.ProximityPromptStyle.Custom then
		zeigen(prompt, eingabeArt)
	end
end)
ProximityPromptService.PromptHidden:Connect(verstecken)

-- Beim Auslösen kurz golden aufleuchten lassen
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local gui = offen[prompt]
	local reihe = gui and gui:FindFirstChildOfClass("Frame")
	local rand = reihe and reihe:FindFirstChild("Rand")
	if rand then
		rand.Color = F.GoldHell
		TweenService:Create(rand, TweenInfo.new(0.4), { Color = Color3.fromRGB(120, 110, 95) }):Play()
	end
end)
