-- Leiste.client.luau
-- Die Fähigkeiten-Leiste unten in der Mitte und die Tasten dazu:
--   Q                 = Wirbelschlag (trifft alle Monster ringsum, kostet Mana)
--   Rechtsklick oder F = Glutgeschoss (fliegt in Blickrichtung, explodiert, kostet Mana)
--   E                 = Ausweichrolle (schneller Satz nach vorne, kurz unverwundbar)
--   R                 = Heiltrank (Ladungen füllen sich durch besiegte Monster)
-- Jedes Feld zeigt mit einem dunklen Schleier, wie lange die Fähigkeit noch lädt,
-- und wird rötlich, wenn das Mana nicht reicht.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local UiStil = require(ReplicatedStorage.UiStil)
local Werte = require(ReplicatedStorage.Werte)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local kamera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "Leiste"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = spieler:WaitForChild("PlayerGui")

local FELD = 68
local leiste = Instance.new("Frame")
leiste.AnchorPoint = Vector2.new(0.5, 1)
leiste.Position = UDim2.new(0.5, 0, 1, -26) -- über der Erfahrungsleiste
leiste.Size = UDim2.fromOffset(4 * FELD + 3 * 8, FELD)
leiste.BackgroundTransparency = 1
leiste.Parent = gui
local anordnung = Instance.new("UIListLayout")
anordnung.FillDirection = Enum.FillDirection.Horizontal
anordnung.Padding = UDim.new(0, 8)
anordnung.SortOrder = Enum.SortOrder.LayoutOrder
anordnung.Parent = leiste

-- Baut ein Feld der Leiste
local function feldBauen(reihenfolge, taste, name, farbe, mana)
	local feld = Instance.new("Frame")
	feld.Size = UDim2.fromOffset(FELD, FELD)
	feld.BackgroundColor3 = Color3.fromRGB(25, 20, 18)
	feld.LayoutOrder = reihenfolge
	feld.Parent = leiste
	UiStil.ecken(feld, 10)
	UiStil.rahmen(feld, farbe, 2)

	local text = UiStil.text(feld, {
		Size = UDim2.new(1, -4, 0.6, 0),
		Position = UDim2.new(0, 2, 0.22, 0),
		Font = Enum.Font.Fantasy,
		TextSize = 14,
		Text = name,
	})
	UiStil.text(feld, {
		Size = UDim2.fromOffset(40, 18),
		Position = UDim2.fromOffset(4, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = farbe,
		Text = taste,
	})
	if mana then
		UiStil.text(feld, {
			AnchorPoint = Vector2.new(1, 1),
			Size = UDim2.fromOffset(30, 16),
			Position = UDim2.new(1, -4, 1, -1),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Color3.fromRGB(110, 150, 255),
			Text = tostring(mana),
		})
	end

	-- Dunkler Schleier von unten: so hoch, wie noch Abklingzeit übrig ist
	local schleier = Instance.new("Frame")
	schleier.AnchorPoint = Vector2.new(0, 1)
	schleier.Position = UDim2.fromScale(0, 1)
	schleier.Size = UDim2.fromScale(1, 0)
	schleier.BackgroundColor3 = Color3.new(0, 0, 0)
	schleier.BackgroundTransparency = 0.35
	schleier.BorderSizePixel = 0
	schleier.Parent = feld
	UiStil.ecken(schleier, 10)

	return { feld = feld, text = text, schleier = schleier, bereitAb = 0, dauer = 1, mana = mana }
end

local felder = {
	Wirbel = feldBauen(1, "Q", "Wirbel-\nschlag", Color3.fromRGB(255, 190, 90), Einstellungen.WirbelMana),
	Geschoss = feldBauen(2, "RMT/F", "Glut-\ngeschoss", Color3.fromRGB(255, 110, 40), Einstellungen.GeschossMana),
	Rolle = feldBauen(3, "E", "Rolle", Color3.fromRGB(120, 200, 255)),
	Trank = feldBauen(4, "R", "Heiltrank", Color3.fromRGB(220, 50, 50)),
}

local function abklingenStarten(name, dauer)
	felder[name].bereitAb = os.clock() + dauer
	felder[name].dauer = dauer
end

local function istBereit(name)
	local f = felder[name]
	if os.clock() < f.bereitAb then
		return false
	end
	if f.mana and (spieler:GetAttribute("Mana") or 0) < f.mana then
		return false
	end
	return true
end

-- Ein Wert der eigenen Klasse (z. B. "RolleAbklingFaktor"), sonst 1
local function klassenFaktor(name)
	local klasse = Werte.klasse(spieler:GetAttribute("Klasse"))
	return (klasse and klasse[name]) or 1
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

-- Leuchtspur des Schwerts kurz einschalten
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
	-- Figur dreht sich einmal schnell im Kreis (über das Gelenk zwischen Körper und Beinen)
	local unterkoerper = figur:FindFirstChild("LowerTorso")
	local gelenk = unterkoerper and unterkoerper:FindFirstChild("Root")
	if gelenk then
		local start = os.clock()
		local verbindung
		verbindung = RunService.Stepped:Connect(function()
			local t = (os.clock() - start) / 0.35
			if t >= 1 or not gelenk.Parent then
				verbindung:Disconnect()
				gelenk.Transform = CFrame.new() -- wieder gerade
				return
			end
			gelenk.Transform = CFrame.Angles(0, t * math.pi * 2, 0)
		end)
	end
end

local function geschoss()
	local figur = lebendeFigur()
	if not figur or not istBereit("Geschoss") then
		return
	end
	abklingenStarten("Geschoss", Einstellungen.GeschossAbklingzeit)
	-- Richtung: dahin, wo die Kamera hinschaut (dort ist das Fadenkreuz)
	Remotes.Faehigkeit:FireServer("Geschoss", kamera.CFrame.LookVector)
	ton("rbxasset://sounds/swoosh.wav", 0.7)
end

local function rolle()
	local figur, humanoid, wurzel = lebendeFigur()
	if not figur or not istBereit("Rolle") then
		return
	end
	abklingenStarten("Rolle", Einstellungen.SprungAbklingzeit * klassenFaktor("RolleAbklingFaktor"))
	Remotes.Faehigkeit:FireServer("Rolle") -- der Server macht uns kurz unverwundbar

	-- Richtung: in Laufrichtung, oder nach vorne, wenn man steht
	local richtung = humanoid.MoveDirection
	if richtung.Magnitude < 0.1 then
		local blick = wurzel.CFrame.LookVector
		richtung = Vector3.new(blick.X, 0, blick.Z)
	end
	richtung = richtung.Unit

	-- Für einen kurzen Moment eine feste Geschwindigkeit erzwingen
	local punkt = Instance.new("Attachment")
	punkt.Parent = wurzel
	local schub = Instance.new("LinearVelocity")
	schub.Attachment0 = punkt
	schub.MaxForce = math.huge
	schub.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	schub.RelativeTo = Enum.ActuatorRelativeTo.World
	schub.VectorVelocity = richtung * Einstellungen.SprungTempo
	schub.Parent = wurzel
	Debris:AddItem(schub, 0.2)
	Debris:AddItem(punkt, 0.2)

	-- Figur macht eine Rolle (Drehung nach vorne über das Körpergelenk)
	local unterkoerper = figur:FindFirstChild("LowerTorso")
	local gelenk = unterkoerper and unterkoerper:FindFirstChild("Root")
	if gelenk then
		local start = os.clock()
		local verbindung
		verbindung = RunService.Stepped:Connect(function()
			local t = (os.clock() - start) / 0.3
			if t >= 1 or not gelenk.Parent then
				verbindung:Disconnect()
				gelenk.Transform = CFrame.new() -- wieder gerade
				return
			end
			gelenk.Transform = CFrame.new(0, -math.sin(t * math.pi) * 1.2, 0) * CFrame.Angles(-t * math.pi * 2, 0, 0)
		end)
	end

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
	elseif eingabe.KeyCode == Enum.KeyCode.F then
		geschoss()
	elseif eingabe.UserInputType == Enum.UserInputType.MouseButton2 and spieler:GetAttribute("ImLevel") then
		geschoss() -- Rechtsklick nur im Level (in der Lobby dreht man damit die Kamera)
	elseif eingabe.KeyCode == Enum.KeyCode.E then
		rolle()
	elseif eingabe.KeyCode == Enum.KeyCode.R then
		trank()
	end
end)

-- Jedes Bild: Schleier, Mana-Färbung und Trank-Anzeige aktualisieren
RunService.RenderStepped:Connect(function()
	local jetzt = os.clock()
	local mana = spieler:GetAttribute("Mana") or 0
	for _, f in felder do
		local rest = math.max(0, f.bereitAb - jetzt)
		f.schleier.Size = UDim2.fromScale(1, rest / f.dauer)
		local zuWenigMana = f.mana and mana < f.mana
		f.feld.BackgroundColor3 = if zuWenigMana then Color3.fromRGB(60, 15, 15) else Color3.fromRGB(25, 20, 18)
	end
	local ladungen = spieler:GetAttribute("Traenke") or 0
	felder.Trank.text.Text = "Heiltrank\n" .. string.rep("●", ladungen) .. string.rep("○", Einstellungen.TrankMax - ladungen)
end)
