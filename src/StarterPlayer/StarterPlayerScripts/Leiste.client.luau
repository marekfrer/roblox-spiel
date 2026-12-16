-- Leiste.client.luau
-- Die Fähigkeiten-Leiste unten in der Mitte und die Tasten dazu:
--   Q = Wirbelschlag (trifft alle Monster ringsum)
--   E = Sprung nach vorne (zum Ausweichen oder Hinstürmen)
--   R = Heiltrank (Ladungen füllen sich durch besiegte Monster)
-- Jedes Feld zeigt mit einem dunklen Schleier, wie lange die Fähigkeit noch lädt.
-- (Taste 1 benutzt Roblox schon für das Schwert, deshalb R für den Trank.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Leiste"
gui.ResetOnSpawn = false
gui.Parent = spieler:WaitForChild("PlayerGui")

local leiste = Instance.new("Frame")
leiste.AnchorPoint = Vector2.new(0.5, 1)
leiste.Position = UDim2.new(0.5, 0, 1, -70) -- über der Roblox-Werkzeugleiste
leiste.Size = UDim2.fromOffset(3 * 74 + 2 * 8, 74)
leiste.BackgroundTransparency = 1
leiste.Parent = gui
local anordnung = Instance.new("UIListLayout")
anordnung.FillDirection = Enum.FillDirection.Horizontal
anordnung.Padding = UDim.new(0, 8)
anordnung.Parent = leiste

-- Baut ein Feld der Leiste und gibt die wichtigen Teile zurück
local function feldBauen(taste, name, farbe)
	local feld = Instance.new("Frame")
	feld.Size = UDim2.fromOffset(74, 74)
	feld.BackgroundColor3 = Color3.fromRGB(25, 20, 18)
	feld.Parent = leiste
	local ecke = Instance.new("UICorner")
	ecke.CornerRadius = UDim.new(0, 10)
	ecke.Parent = feld
	local rahmen = Instance.new("UIStroke")
	rahmen.Color = farbe
	rahmen.Thickness = 2
	rahmen.Parent = feld

	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(1, 0, 0.6, 0)
	text.Position = UDim2.fromScale(0, 0.25)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Fantasy
	text.TextSize = 16
	text.TextColor3 = Color3.fromRGB(230, 210, 170)
	text.TextWrapped = true
	text.Text = name
	text.Parent = feld

	local tastenText = Instance.new("TextLabel")
	tastenText.Size = UDim2.fromOffset(22, 22)
	tastenText.Position = UDim2.fromOffset(4, 2)
	tastenText.BackgroundTransparency = 1
	tastenText.Font = Enum.Font.GothamBold
	tastenText.TextSize = 16
	tastenText.TextColor3 = farbe
	tastenText.Text = taste
	tastenText.Parent = feld

	-- Dunkler Schleier von unten: so hoch, wie noch Abklingzeit übrig ist
	local schleier = Instance.new("Frame")
	schleier.AnchorPoint = Vector2.new(0, 1)
	schleier.Position = UDim2.fromScale(0, 1)
	schleier.Size = UDim2.fromScale(1, 0)
	schleier.BackgroundColor3 = Color3.new(0, 0, 0)
	schleier.BackgroundTransparency = 0.35
	schleier.BorderSizePixel = 0
	schleier.Parent = feld
	local schleierEcke = ecke:Clone()
	schleierEcke.Parent = schleier

	return { feld = feld, text = text, schleier = schleier, bereitAb = 0, dauer = 1 }
end

local felder = {
	Wirbel = feldBauen("Q", "Wirbel-\nschlag", Color3.fromRGB(255, 190, 90)),
	Sprung = feldBauen("E", "Sprung", Color3.fromRGB(120, 200, 255)),
	Trank = feldBauen("R", "Heiltrank", Color3.fromRGB(220, 50, 50)),
}

local function abklingenStarten(name, dauer)
	felder[name].bereitAb = os.clock() + dauer
	felder[name].dauer = dauer
end

local function istBereit(name)
	return os.clock() >= felder[name].bereitAb
end

-- Töne (in Roblox eingebaut)
local function ton(id, tempo)
	local t = Instance.new("Sound")
	t.SoundId = id
	t.Volume = 0.6
	t.PlaybackSpeed = tempo or 1
	t.Parent = gui
	SoundService:PlayLocalSound(t)
	Debris:AddItem(t, 3)
end

-- Gibt Figur, Humanoid und Mittelpunkt zurück, wenn der Spieler lebt
local function lebendeFigur()
	local figur = spieler.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if humanoid and wurzel and humanoid.Health > 0 then
		return figur, humanoid, wurzel
	end
	return nil
end

-- Leuchtspur des Schwerts kurz einschalten (sieht beim Wirbeln und Springen gut aus)
local function spurAufblitzen(figur, dauer)
	local schwert = figur:FindFirstChild("Schwert")
	local spur = schwert and schwert:FindFirstChild("Handle") and schwert.Handle:FindFirstChild("Spur")
	if spur then
		spur.Enabled = true
		task.delay(dauer, function()
			spur.Enabled = false
		end)
	end
end

local function wirbel()
	local figur = lebendeFigur()
	if not figur or not istBereit("Wirbel") then
		return
	end
	abklingenStarten("Wirbel", Einstellungen.WirbelAbklingzeit)
	Remotes.Faehigkeit:FireServer("Wirbel") -- den Schaden macht der Server
	ton("rbxasset://sounds/swordlunge.wav", 0.8)
	spurAufblitzen(figur, 0.4)
end

local function sprung()
	local figur, _, wurzel = lebendeFigur()
	if not figur or not istBereit("Sprung") then
		return
	end
	abklingenStarten("Sprung", Einstellungen.SprungAbklingzeit)

	-- Für einen kurzen Moment eine feste Geschwindigkeit nach vorne erzwingen
	local blick = wurzel.CFrame.LookVector
	local richtung = Vector3.new(blick.X, 0, blick.Z).Unit
	local punkt = Instance.new("Attachment")
	punkt.Parent = wurzel
	local schub = Instance.new("LinearVelocity")
	schub.Attachment0 = punkt
	schub.MaxForce = math.huge
	schub.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	schub.RelativeTo = Enum.ActuatorRelativeTo.World
	schub.VectorVelocity = richtung * Einstellungen.SprungTempo + Vector3.new(0, 10, 0)
	schub.Parent = wurzel
	Debris:AddItem(schub, 0.18)
	Debris:AddItem(punkt, 0.18)

	ton("rbxasset://sounds/swoosh.wav", 1.2)
	spurAufblitzen(figur, 0.3)
end

local function trank()
	local figur = lebendeFigur()
	if not figur or not istBereit("Trank") or (spieler:GetAttribute("Traenke") or 0) <= 0 then
		return
	end
	abklingenStarten("Trank", Einstellungen.TrankAbklingzeit)
	Remotes.Faehigkeit:FireServer("Trank") -- heilen macht der Server
	ton("rbxasset://sounds/electronicpingshort.wav", 0.6)
end

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if schonBenutzt then
		return -- z. B. wenn man gerade im Chat tippt
	end
	if eingabe.KeyCode == Enum.KeyCode.Q then
		wirbel()
	elseif eingabe.KeyCode == Enum.KeyCode.E then
		sprung()
	elseif eingabe.KeyCode == Enum.KeyCode.R then
		trank()
	end
end)

-- Jedes Bild: Schleier und Trank-Anzeige aktualisieren
RunService.RenderStepped:Connect(function()
	local jetzt = os.clock()
	for _, f in felder do
		local rest = math.max(0, f.bereitAb - jetzt)
		f.schleier.Size = UDim2.fromScale(1, rest / f.dauer)
	end
	local ladungen = spieler:GetAttribute("Traenke") or 0
	felder.Trank.text.Text = "Heiltrank\n" .. string.rep("●", ladungen) .. string.rep("○", Einstellungen.TrankMax - ladungen)
end)
