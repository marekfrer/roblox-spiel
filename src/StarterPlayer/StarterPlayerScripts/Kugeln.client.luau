-- Kugeln.client.luau
-- Die Anzeige unten am Bildschirm:
--   * links eine rote Lebenskugel, rechts eine blaue Manakugel (füllen sich von unten)
--   * dazwischen die Erfahrungsleiste mit der Charakterstufe
--   * ein roter Rand blitzt auf, wenn man getroffen wird
-- Die normale Roblox-Lebensanzeige wird dafür ausgeblendet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local UiStil = require(ReplicatedStorage.UiStil)
local Werte = require(ReplicatedStorage.Werte)

local spieler = Players.LocalPlayer

-- Roblox-eigene Lebensanzeige und Werkzeugleiste aus (wir haben Kugeln und eigene Leiste;
-- das Schwert hat man automatisch in der Hand). pcall, falls es zu früh ist.
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Kugeln"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = spieler:WaitForChild("PlayerGui")

-- Baut eine Kugel. Eine "CanvasGroup" schneidet alles Innere rund ab,
-- so wird die Füllung von unten zu einer runden Flüssigkeit.
local function kugelBauen(seite, farbe)
	local kugel = Instance.new("CanvasGroup")
	kugel.AnchorPoint = Vector2.new(if seite == "links" then 0 else 1, 1)
	kugel.Position = if seite == "links" then UDim2.new(0, 20, 1, -16) else UDim2.new(1, -20, 1, -16)
	kugel.Size = UDim2.fromOffset(130, 130)
	kugel.BackgroundColor3 = Color3.fromRGB(15, 10, 10)
	kugel.Parent = gui
	UiStil.ecken(kugel, 65)

	local fuellung = Instance.new("Frame")
	fuellung.AnchorPoint = Vector2.new(0, 1)
	fuellung.Position = UDim2.fromScale(0, 1)
	fuellung.Size = UDim2.fromScale(1, 1)
	fuellung.BackgroundColor3 = farbe
	fuellung.BorderSizePixel = 0
	fuellung.Parent = kugel
	-- Heller Verlauf oben, damit es wie Glas wirkt
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 90
	verlauf.Color = ColorSequence.new(farbe:Lerp(Color3.new(1, 1, 1), 0.25), farbe:Lerp(Color3.new(0, 0, 0), 0.4))
	verlauf.Parent = fuellung

	-- Rahmen außen (eigenes Element, damit die CanvasGroup ihn nicht abschneidet)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = kugel.AnchorPoint
	ring.Position = kugel.Position
	ring.Size = kugel.Size
	ring.BackgroundTransparency = 1
	ring.Parent = gui
	UiStil.ecken(ring, 65)
	UiStil.rahmen(ring, UiStil.Farben.Rahmen, 3)

	local zahl = UiStil.text(ring, {
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		TextStrokeTransparency = 0.2,
	})
	return fuellung, zahl
end

local lebenFuellung, lebenText = kugelBauen("links", Color3.fromRGB(170, 20, 25))
local manaFuellung, manaText = kugelBauen("rechts", Color3.fromRGB(30, 70, 190))

-- Erfahrungsleiste ganz unten zwischen den Kugeln
local leiste = Instance.new("Frame")
leiste.AnchorPoint = Vector2.new(0.5, 1)
leiste.Position = UDim2.new(0.5, 0, 1, -6)
leiste.Size = UDim2.new(1, -340, 0, 12)
leiste.BackgroundColor3 = Color3.fromRGB(15, 12, 10)
leiste.Parent = gui
UiStil.ecken(leiste, 6)
UiStil.rahmen(leiste, UiStil.Farben.Rahmen, 1)
local erfahrungsFuellung = Instance.new("Frame")
erfahrungsFuellung.Size = UDim2.fromScale(0, 1)
erfahrungsFuellung.BackgroundColor3 = Color3.fromRGB(200, 160, 60)
erfahrungsFuellung.BorderSizePixel = 0
erfahrungsFuellung.Parent = leiste
UiStil.ecken(erfahrungsFuellung, 6)
local stufenText = UiStil.text(gui, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -112),
	Size = UDim2.fromOffset(600, 18),
	Font = Enum.Font.Fantasy,
	TextSize = 16,
	TextColor3 = UiStil.Farben.Titel,
	TextStrokeTransparency = 0.3,
})

-- Roter Rand bei Treffern: ein roter Schleier, der in der Mitte durchsichtig ist
local trefferRand = Instance.new("Frame")
trefferRand.Size = UDim2.fromScale(1, 1)
trefferRand.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
trefferRand.BackgroundTransparency = 1
trefferRand.BorderSizePixel = 0
trefferRand.Parent = gui
local randVerlauf = Instance.new("UIGradient") -- links und rechts rot, Mitte durchsichtig
randVerlauf.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.2),
	NumberSequenceKeypoint.new(0.2, 1),
	NumberSequenceKeypoint.new(0.8, 1),
	NumberSequenceKeypoint.new(1, 0.2),
})
randVerlauf.Parent = trefferRand

local letztesLeben = nil
local function figurBeobachten(figur)
	local humanoid = figur:WaitForChild("Humanoid")
	letztesLeben = humanoid.Health
	humanoid.HealthChanged:Connect(function(leben)
		if letztesLeben and leben < letztesLeben - 0.5 then
			trefferRand.BackgroundTransparency = 0.3
			TweenService:Create(trefferRand, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		end
		letztesLeben = leben
	end)
end
spieler.CharacterAdded:Connect(figurBeobachten)
if spieler.Character then
	task.spawn(figurBeobachten, spieler.Character)
end

-- Jedes Bild die Füllstände weich nachziehen
RunService.RenderStepped:Connect(function()
	local figur = spieler.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local anteil = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
		lebenFuellung.Size = lebenFuellung.Size:Lerp(UDim2.fromScale(1, anteil), 0.2)
		lebenText.Text = math.ceil(humanoid.Health) .. " / " .. math.floor(humanoid.MaxHealth)
	end

	local mana = spieler:GetAttribute("Mana") or 0
	local manaMax = spieler:GetAttribute("W_Mana") or 1
	manaFuellung.Size = manaFuellung.Size:Lerp(UDim2.fromScale(1, math.clamp(mana / manaMax, 0, 1)), 0.2)
	manaText.Text = math.floor(mana) .. " / " .. math.floor(manaMax)

	local stufe = spieler:GetAttribute("Stufe") or 1
	local erfahrung = spieler:GetAttribute("Erfahrung") or 0
	local noetig = Werte.erfahrungFuer(stufe)
	erfahrungsFuellung.Size = erfahrungsFuellung.Size:Lerp(UDim2.fromScale(math.clamp(erfahrung / noetig, 0, 1), 1), 0.15)
	local punkte = Werte.freiePunkte(spieler)
	stufenText.Text = "Stufe " .. stufe .. "   ·   " .. erfahrung .. " / " .. noetig .. " Erfahrung"
		.. (if punkte > 0 then "   ·   " .. punkte .. " Passivpunkt(e) frei!" else "")
end)
