-- Speicheranzeige.client.luau
-- Kleine Anzeige oben links, unter den Roblox-Knöpfen:
--   * "Gespeichert" mit Häkchen blendet kurz ein, wenn der Server gespeichert hat
--   * "Speichern aus" bleibt stehen (rot), wenn der Spielstand nicht gespeichert werden kann
--
-- Die Werte setzt der Server als Attribute am Spieler (Spielstand.luau):
--   Speicherstatus     = "ok" / "aus" / "fehler" / "gesperrt"
--   ZuletztGespeichert = Zeitpunkt des letzten erfolgreichen Speicherns

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local F = UiStil.Farben
local ROT = Color3.fromRGB(215, 80, 60)

local gui = Instance.new("ScreenGui")
gui.Name = "Speicheranzeige"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- unter den Fenstern
gui.Parent = spieler:WaitForChild("PlayerGui")

local schild = UiStil.text(gui, {
	Name = "Status",
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.fromOffset(16, 62),
	Size = UDim2.fromOffset(220, 20),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextSize = 14,
	Text = "",
	TextTransparency = 1,
	TextStrokeTransparency = 1,
})

-- Text weich ein- und nach ein paar Sekunden wieder ausblenden
local laufendeNummer = 0
local function zeigen(text, farbe, dauerhaft)
	laufendeNummer += 1
	local nummer = laufendeNummer
	schild.Text = text
	schild.TextColor3 = farbe
	TweenService:Create(schild, TweenInfo.new(0.3), { TextTransparency = 0.1, TextStrokeTransparency = 0.4 }):Play()
	if not dauerhaft then
		task.delay(2.5, function()
			if nummer == laufendeNummer then
				TweenService:Create(schild, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end)
	end
end

local TEXTE = {
	aus = "✕  Speichern aus",
	fehler = "✕  Speichern gestört",
	gesperrt = "✕  Spielstand auf anderem Server",
}

local function statusPruefen()
	local status = spieler:GetAttribute("Speicherstatus")
	if TEXTE[status] then
		zeigen(TEXTE[status], ROT, true)
	elseif status == "ok" and schild.TextColor3 == ROT then
		zeigen("✓  Speichern geht wieder", F.Gold, false)
	end
end

spieler:GetAttributeChangedSignal("Speicherstatus"):Connect(statusPruefen)
spieler:GetAttributeChangedSignal("ZuletztGespeichert"):Connect(function()
	if spieler:GetAttribute("Speicherstatus") == "ok" then
		zeigen("✓  Gespeichert", F.Gold, false)
	end
end)
statusPruefen()
