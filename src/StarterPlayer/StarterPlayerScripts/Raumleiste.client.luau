-- Raumleiste.client.luau
-- Die RAUMLEISTE oben rechts (unter der Gebietstafel): Zeigt auf einen Blick, wie weit du im Gebiet bist.
--
--   ◆ ◆ ◈ ◇ ◇  ☠        ◆ = Raum geschafft (gold)   ◈ = aktueller Raum (rot im Kampf)
--   WELLE 2 / 3 · 4 GEGNER                ◇ = noch offen             ☠ = Bossraum
--
-- Die Werte setzt der Server als Attribute am Spieler (Gebiete.server.luau):
--   RaeumeGesamt, RaeumeGeschafft, RaumStatus, Welle, WellenGesamt, Gegner

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local GOLD = F.Gold
local ROT = Color3.fromRGB(215, 60, 45)
local LEER = Color3.fromRGB(55, 50, 46)

local gui = Instance.new("ScreenGui")
gui.Name = "Raumleiste"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- unter den Fenstern
gui.Parent = spieler:WaitForChild("PlayerGui")

-- Tafel im gleichen Stil wie die Gebietstafel, direkt darunter
local tafel = Instance.new("Frame")
tafel.Name = "Raeume"
tafel.AnchorPoint = Vector2.new(1, 0)
tafel.Position = UDim2.new(1, -22, 0, 156)
tafel.Size = UDim2.fromOffset(290, 58)
tafel.BackgroundColor3 = F.Eisen
tafel.BackgroundTransparency = 0.18
tafel.Visible = false
tafel.Parent = gui
UiStil.ecken(tafel, 5)
UiStil.verzieren(tafel)
UiStil.hudSkala(tafel)

-- Reihe mit den Rauten (wird bei jedem Gebiet neu gebaut, weil die Raumzahl verschieden ist)
local reihe = Instance.new("Frame")
reihe.Name = "Reihe"
reihe.BackgroundTransparency = 1
reihe.Position = UDim2.fromOffset(0, 6)
reihe.Size = UDim2.new(1, 0, 0, 24)
reihe.Parent = tafel

local zeile = UiStil.text(tafel, {
	Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 16),
	Font = UiStil.Schrift.Schild, TextSize = 14, TextColor3 = F.Pergament,
})

local rauten = {} -- rauten[i] = Frame, das letzte ist der Boss
local bossZeichen = nil
local gebauteAnzahl = -1

local function reiheBauen(anzahl)
	for _, kind in reihe:GetChildren() do
		kind:Destroy()
	end
	rauten = {}
	local abstand = 30
	local gesamtBreite = anzahl * abstand + 36 -- Rauten plus Boss-Zeichen
	local start = 145 - gesamtBreite / 2 + abstand / 2
	for i = 1, anzahl do
		local x = start + (i - 1) * abstand
		-- Verbindungslinie zur nächsten Raute
		local linie = Instance.new("Frame")
		linie.AnchorPoint = Vector2.new(0, 0.5)
		linie.Position = UDim2.fromOffset(x, 12)
		linie.Size = UDim2.fromOffset(abstand, 2)
		linie.BackgroundColor3 = F.Bronze
		linie.BorderSizePixel = 0
		linie.ZIndex = 1
		linie.Parent = reihe
		local r = UiStil.raute(reihe, 13, LEER, UDim2.fromOffset(x, 12))
		r.ZIndex = 2
		rauten[i] = r
	end
	bossZeichen = UiStil.text(reihe, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(start + anzahl * abstand + 4, 12),
		Size = UDim2.fromOffset(28, 24), Text = "☠", TextSize = 22, TextColor3 = LEER,
		Font = UiStil.Schrift.Titel,
	})
	bossZeichen.ZIndex = 2
	gebauteAnzahl = anzahl
end

local puls = nil
local function aktualisieren()
	local imLevel = spieler:GetAttribute("ImLevel") == true
	local gesamt = spieler:GetAttribute("RaeumeGesamt")
	tafel.Visible = imLevel and gesamt ~= nil
	if not tafel.Visible then
		return
	end
	if gesamt ~= gebauteAnzahl then
		reiheBauen(gesamt)
	end
	local geschafft = spieler:GetAttribute("RaeumeGeschafft") or 0
	local status = spieler:GetAttribute("RaumStatus") or "Bereit"
	if puls then
		puls:Cancel()
		puls = nil
	end
	for i, r in rauten do
		r.Size = UDim2.fromOffset(13, 13)
		if i <= geschafft then
			r.BackgroundColor3 = GOLD
		elseif i == geschafft + 1 then
			-- Der nächste/aktuelle Raum: rot und pulsierend im Kampf, sonst hell umrandet
			r.BackgroundColor3 = if status == "Kampf" then ROT else F.GoldHell:Lerp(LEER, 0.55)
			r.Size = UDim2.fromOffset(17, 17)
			if status == "Kampf" then
				puls = TweenService:Create(r, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(20, 20) })
				puls:Play()
			end
		else
			r.BackgroundColor3 = LEER
		end
	end
	if bossZeichen then
		bossZeichen.TextColor3 = if status == "Boss" then ROT
			elseif status == "Geschafft" then GOLD
			elseif geschafft >= gesamt then F.GoldHell
			else LEER
	end

	-- Textzeile darunter
	if status == "Kampf" then
		local welle = spieler:GetAttribute("Welle") or 1
		local wellen = spieler:GetAttribute("WellenGesamt") or 1
		local gegner = spieler:GetAttribute("Gegner") or 0
		zeile.Text = UiStil.gross("Raum " .. (geschafft + 1) .. "  ·  Welle " .. welle .. " / " .. wellen .. "  ·  " .. gegner .. " Gegner")
		zeile.TextColor3 = Color3.fromRGB(235, 140, 120)
	elseif status == "Boss" then
		zeile.Text = UiStil.gross("Bosskampf!")
		zeile.TextColor3 = Color3.fromRGB(235, 140, 120)
	elseif status == "Geschafft" then
		zeile.Text = UiStil.gross("Gebiet geschafft  ·  Portal in der Mitte")
		zeile.TextColor3 = F.GoldHell
	elseif geschafft >= gesamt then
		zeile.Text = UiStil.gross("Weiter zum Bossraum")
		zeile.TextColor3 = F.GoldHell
	else
		zeile.Text = UiStil.gross("Betritt Raum " .. (geschafft + 1) .. " (goldenes Tor)")
		zeile.TextColor3 = F.Pergament
	end
end

for _, name in { "ImLevel", "RaeumeGesamt", "RaeumeGeschafft", "RaumStatus", "Welle", "WellenGesamt", "Gegner" } do
	spieler:GetAttributeChangedSignal(name):Connect(aktualisieren)
end
aktualisieren()
