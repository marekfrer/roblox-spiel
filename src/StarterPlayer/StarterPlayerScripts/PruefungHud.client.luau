-- PruefungHud.client.luau
-- Anzeige während einer PRÜFUNG DER AHNEN (oben in der Mitte):
--
--        ERSTE PRÜFUNG · WELLE 2 / 3
--   [■■■■■■■■■■■■■■□□□□□]  EHRE 72
--   Flüche: Rasende Ahnen, Steinhaut
--
-- Die Werte setzt der Server als Attribute am Spieler (Pruefung.server.luau):
--   PruefungAktiv, PruefungName, PruefungWelle, PruefungWellen, Ehre, PruefungFlueche, PruefungStatus

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local EHRE_FARBE = Color3.fromRGB(235, 190, 85)
local EHRE_NIEDRIG = Color3.fromRGB(215, 70, 50)

local gui = Instance.new("ScreenGui")
gui.Name = "PruefungHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- unter den Fenstern
gui.Parent = spieler:WaitForChild("PlayerGui")

local tafel = Instance.new("Frame")
tafel.Name = "Pruefung"
tafel.AnchorPoint = Vector2.new(0.5, 0)
tafel.Position = UDim2.new(0.5, 0, 0, 18)
tafel.Size = UDim2.fromOffset(420, 92)
tafel.BackgroundColor3 = F.Eisen
tafel.BackgroundTransparency = 0.15
tafel.Visible = false
tafel.Parent = gui
UiStil.ecken(tafel, 5)
UiStil.verzieren(tafel)
UiStil.hudSkala(tafel)

local titel = UiStil.text(tafel, {
	Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 22),
	Font = UiStil.Schrift.Titel, TextSize = 20, TextColor3 = F.GoldHell, TextStrokeTransparency = 0.5,
})

-- Ehre-Leiste
local leiste = Instance.new("Frame")
leiste.Position = UDim2.new(0, 20, 0, 34)
leiste.Size = UDim2.new(1, -120, 0, 16)
leiste.BackgroundColor3 = F.EisenDunkel
leiste.Parent = tafel
UiStil.ecken(leiste, 3)
UiStil.rahmen(leiste, F.Bronze, 1)
local fuellung = Instance.new("Frame")
fuellung.Size = UDim2.fromScale(1, 1)
fuellung.BackgroundColor3 = EHRE_FARBE
fuellung.BorderSizePixel = 0
fuellung.Parent = leiste
UiStil.ecken(fuellung, 3)
local glanz = Instance.new("UIGradient")
glanz.Rotation = 90
glanz.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))
glanz.Parent = fuellung

local ehreText = UiStil.text(tafel, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 31), Size = UDim2.fromOffset(90, 22),
	Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.Pergament, TextXAlignment = Enum.TextXAlignment.Right,
})

local fluchText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 0, 30),
	TextSize = 12, TextColor3 = Color3.fromRGB(220, 120, 110), TextYAlignment = Enum.TextYAlignment.Top,
})

local letzteEhre = 100
local function aktualisieren()
	local aktiv = spieler:GetAttribute("PruefungAktiv") == true
	tafel.Visible = aktiv
	if not aktiv then
		letzteEhre = 100
		return
	end
	local name = spieler:GetAttribute("PruefungName") or "Prüfung"
	local status = spieler:GetAttribute("PruefungStatus") or "Welle"
	local teil
	if status == "Waechter" then
		teil = "DER WÄCHTER"
	elseif status == "Geschafft" then
		teil = "GESCHAFFT"
	elseif status == "Verloren" then
		teil = "VERLOREN"
	else
		teil = string.format("WELLE %d / %d", spieler:GetAttribute("PruefungWelle") or 0, spieler:GetAttribute("PruefungWellen") or 0)
	end
	titel.Text = UiStil.gross(name) .. "  ·  " .. teil

	local ehre = spieler:GetAttribute("Ehre") or 0
	ehreText.Text = "EHRE " .. math.floor(ehre)
	TweenService:Create(fuellung, TweenInfo.new(0.25), { Size = UDim2.fromScale(math.clamp(ehre / 100, 0, 1), 1) }):Play()
	fuellung.BackgroundColor3 = if ehre < 30 then EHRE_NIEDRIG else EHRE_FARBE
	-- Ehre verloren: Leiste kurz rot aufblitzen lassen
	if ehre < letzteEhre - 0.5 then
		leiste.BackgroundColor3 = Color3.fromRGB(120, 30, 25)
		TweenService:Create(leiste, TweenInfo.new(0.4), { BackgroundColor3 = F.EisenDunkel }):Play()
	end
	letzteEhre = ehre

	local flueche = spieler:GetAttribute("PruefungFlueche") or ""
	local namen = {}
	for zeile in string.gmatch(flueche, "[^\n]+") do
		table.insert(namen, (string.match(zeile, "^(.-):") or zeile))
	end
	fluchText.Text = if #namen > 0 then "Flüche: " .. table.concat(namen, ", ") else "Noch kein Fluch"
end

for _, name in { "PruefungAktiv", "PruefungName", "PruefungWelle", "PruefungWellen", "Ehre", "PruefungFlueche", "PruefungStatus" } do
	spieler:GetAttributeChangedSignal(name):Connect(aktualisieren)
end
aktualisieren()
