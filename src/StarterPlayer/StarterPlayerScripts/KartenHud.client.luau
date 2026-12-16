-- KartenHud.client.luau
-- Kleine Tafel oben rechts, solange man in einer KARTE des Endspiels ist (unter der Fortschrittsleiste):
--   KARTE · STUFE 5
--   Ziel: Besiege die seltenen Monster   2 / 4
--   Versuche: ◆ ◆ ◇
--   Eigenschaften der Karte (z. B. "+30% Monster pro Gruppe")
-- Die Werte setzt der Server als Attribute am Spieler (Endspiel.server.luau):
--   KarteName, KarteStufe, KarteZiel, KarteZielGesamt, KarteZielGeschafft, KarteVersuche, KarteMods

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Karten = require(ReplicatedStorage:WaitForChild("Karten"))
local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "KartenHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1
gui.Parent = spieler:WaitForChild("PlayerGui")

local tafel = Instance.new("Frame")
tafel.Name = "Karte"
tafel.AnchorPoint = Vector2.new(1, 0)
tafel.Position = UDim2.new(1, -22, 0, 222)
tafel.Size = UDim2.fromOffset(290, 0)
tafel.AutomaticSize = Enum.AutomaticSize.Y
tafel.BackgroundColor3 = F.Eisen
tafel.BackgroundTransparency = 0.18
tafel.Visible = false
tafel.Parent = gui
UiStil.ecken(tafel, 5)
UiStil.verzieren(tafel)
UiStil.hudSkala(tafel)
local polster = Instance.new("UIPadding")
polster.PaddingTop = UDim.new(0, 6)
polster.PaddingBottom = UDim.new(0, 8)
polster.PaddingLeft = UDim.new(0, 10)
polster.PaddingRight = UDim.new(0, 10)
polster.Parent = tafel
local liste = Instance.new("UIListLayout")
liste.SortOrder = Enum.SortOrder.LayoutOrder
liste.Padding = UDim.new(0, 3)
liste.Parent = tafel

local titel = UiStil.text(tafel, {
	LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), Font = UiStil.Schrift.Schild, TextSize = 15, TextColor3 = F.GoldHell,
})
local ziel = UiStil.text(tafel, {
	LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 16), TextSize = 12, TextColor3 = F.Pergament, RichText = true,
})
local versuche = UiStil.text(tafel, {
	LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 16), TextSize = 12, TextColor3 = F.TextLeise, RichText = true,
})
local mods = UiStil.text(tafel, {
	LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 11,
	TextColor3 = Color3.fromRGB(140, 160, 255), TextXAlignment = Enum.TextXAlignment.Center,
})

local function aktualisieren()
	local name = spieler:GetAttribute("KarteName")
	if not name or not spieler:GetAttribute("ImLevel") then
		tafel.Visible = false
		return
	end
	tafel.Visible = true
	local stufe = spieler:GetAttribute("KarteStufe") or 1
	titel.Text = "KARTE  ·  STUFE " .. stufe .. "  ·  GEBIETSSTUFE " .. Karten.gebietsStufe(stufe)
	local gesamt = spieler:GetAttribute("KarteZielGesamt") or 0
	local geschafft = spieler:GetAttribute("KarteZielGeschafft") or 0
	local status = spieler:GetAttribute("RaumStatus")
	local fertig = status == "Geschafft"
	ziel.Text = if fertig then "<font color=\"#5aeb64\">Karte abgeschlossen!</font>"
		else (spieler:GetAttribute("KarteZiel") or "") .. (if gesamt > 1 then "  <b>" .. geschafft .. " / " .. gesamt .. "</b>" else "")
	local v = spieler:GetAttribute("KarteVersuche") or 0
	local zeichen = {}
	for _ = 1, v do
		table.insert(zeichen, "◆")
	end
	versuche.Text = "Versuche: <font color=\"#e6c88c\">" .. (if #zeichen > 0 then table.concat(zeichen, " ") else "–") .. "</font>"
	local m = spieler:GetAttribute("KarteMods") or ""
	mods.Text = m
	mods.Visible = m ~= ""
end

for _, a in { "KarteName", "KarteStufe", "KarteZiel", "KarteZielGesamt", "KarteZielGeschafft", "KarteVersuche", "KarteMods", "ImLevel", "RaumStatus" } do
	spieler:GetAttributeChangedSignal(a):Connect(aktualisieren)
end
aktualisieren()
