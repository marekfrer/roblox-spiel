-- Passivbaum.client.luau
-- Zeigt den großen Passivbaum (Taste P oder Knopf im Lobby-Menü).
--   * goldene Knoten = schon gewählt
--   * leuchtender Rand = jetzt wählbar (grenzt an einen gewählten Knoten oder den Startpunkt deiner Klasse)
--   * dunkle Knoten = noch nicht erreichbar
-- Maus über einen Knoten: zeigt, was er bringt. Klick: Punkt ausgeben.
-- Nur in der Lobby. Zurücksetzen ist kostenlos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Items = require(ReplicatedStorage.Items)
local Passivbaum = require(ReplicatedStorage.Passivbaum)
local UiStil = require(ReplicatedStorage.UiStil)
local Werte = require(ReplicatedStorage.Werte)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "PassivbaumFenster"
gui.ResetOnSpawn = false
gui.Parent = spieler:WaitForChild("PlayerGui")

local GROESSE = Passivbaum.Radius * 2 + 60 -- Breite und Höhe der Zeichenfläche
local fenster, inhalt = UiStil.fenster(gui, "PASSIVBAUM", GROESSE + 24, GROESSE + 110)

-- Das Fenster passend zur Bildschirmgröße verkleinern
local skala = Instance.new("UIScale")
skala.Parent = fenster
local function skalaAnpassen()
	local bildschirm = workspace.CurrentCamera.ViewportSize
	skala.Scale = math.min(1, (bildschirm.Y - 40) / (GROESSE + 110), (bildschirm.X - 40) / (GROESSE + 24))
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(skalaAnpassen)
skalaAnpassen()

-- Kopfzeile: freie Punkte, Klasse, Zurücksetzen
local kopf = UiStil.text(inhalt, {
	Size = UDim2.new(1, -170, 0, 30), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
})
UiStil.knopf(inhalt, "Zurücksetzen", function()
	Remotes.PassivZuruecksetzen:FireServer()
end, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(150, 30),
	BackgroundColor3 = F.KnopfRot,
})

-- Zeichenfläche: (0, 0) des Baums liegt in der Mitte
local flaeche = Instance.new("Frame")
flaeche.Position = UDim2.fromOffset(0, 38)
flaeche.Size = UDim2.fromOffset(GROESSE, GROESSE)
flaeche.BackgroundColor3 = Color3.fromRGB(12, 10, 9)
flaeche.Parent = inhalt
UiStil.ecken(flaeche, 10)
local MITTE = GROESSE / 2

-- Hinweisfenster, das der Maus folgt
local hinweis = Instance.new("Frame")
hinweis.Size = UDim2.fromOffset(220, 90)
hinweis.BackgroundColor3 = F.Hintergrund
hinweis.Visible = false
hinweis.ZIndex = 20
hinweis.Parent = gui
UiStil.ecken(hinweis, 6)
UiStil.rahmen(hinweis)
local hinweisText = UiStil.text(hinweis, {
	Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12),
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	RichText = true, ZIndex = 21,
})

-- LINIEN zwischen den Knoten (gedrehte, dünne Rahmen)
local linien = {} -- { { frame, a, b } }
for _, v in Passivbaum.Verbindungen do
	local a, b = Passivbaum.Knoten[v[1]], Passivbaum.Knoten[v[2]]
	local dx, dy = b.x - a.x, b.y - a.y
	local linie = Instance.new("Frame")
	linie.AnchorPoint = Vector2.new(0.5, 0.5)
	linie.Position = UDim2.fromOffset(MITTE + (a.x + b.x) / 2, MITTE + (a.y + b.y) / 2)
	linie.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 3)
	linie.Rotation = math.deg(math.atan2(dy, dx))
	linie.BorderSizePixel = 0
	linie.Parent = flaeche
	table.insert(linien, { linie, v[1], v[2] })
end

-- KNOTEN als runde Knöpfe
local GROESSEN = { klein = 14, kern = 26, start = 22, mitte = 20 }
local knoepfe = {} -- knoepfe[id] = { knopf, rahmen }
for _, k in Passivbaum.Liste do
	local d = GROESSEN[k.Art] or 14
	local knopf = Instance.new("TextButton")
	knopf.AnchorPoint = Vector2.new(0.5, 0.5)
	knopf.Position = UDim2.fromOffset(MITTE + k.x, MITTE + k.y)
	knopf.Size = UDim2.fromOffset(d, d)
	knopf.Text = ""
	knopf.AutoButtonColor = false
	knopf.ZIndex = 3
	knopf.Parent = flaeche
	UiStil.ecken(knopf, d)
	local rand = UiStil.rahmen(knopf, F.Rahmen, 2)
	knoepfe[k.Id] = { knopf, rand }

	knopf.MouseEnter:Connect(function()
		local text = "<b>" .. k.Name .. "</b>"
		if k.Art == "start" then
			text ..= "\nStartpunkt einer Klasse"
		elseif next(k.Werte) then
			text ..= "\n" .. Passivbaum.werteText(k.Werte, Items)
		end
		hinweisText.Text = text
		hinweis.Visible = true
	end)
	knopf.MouseLeave:Connect(function()
		hinweis.Visible = false
	end)
	knopf.Activated:Connect(function()
		Remotes.PassivWaehlen:FireServer(k.Id)
	end)
end

-- Hinweis neben der Maus halten
UserInputService.InputChanged:Connect(function(eingabe)
	if hinweis.Visible and eingabe.UserInputType == Enum.UserInputType.MouseMovement then
		hinweis.Position = UDim2.fromOffset(eingabe.Position.X + 18, eingabe.Position.Y + 18)
	end
end)

-- Farben nach dem aktuellen Stand setzen
local function aktualisieren()
	local gewaehlt = Werte.passiv(spieler)
	local klasseId = spieler:GetAttribute("Klasse")
	local klasse = Werte.klasse(klasseId)
	local klassenFarbe = if klasse then klasse.Farbe else F.Rahmen
	local punkte = Werte.freiePunkte(spieler)
	local start = "Start_" .. tostring(klasseId)

	kopf.Text = "Klasse: " .. (if klasse then klasse.Name else "keine (wähle eine im Menü)")
		.. "     Freie Punkte: " .. punkte .. "     (1 Punkt pro Charakterstufe)"

	local aktiv = {} -- gewählt oder eigener Startpunkt
	for id in gewaehlt do
		aktiv[id] = true
	end
	aktiv[start] = true

	for id, teile in knoepfe do
		local knopf, rand = teile[1], teile[2]
		local k = Passivbaum.Knoten[id]
		if aktiv[id] then
			knopf.BackgroundColor3 = if id == start then klassenFarbe else Color3.fromRGB(230, 180, 70)
			rand.Color = Color3.fromRGB(255, 230, 150)
			rand.Thickness = 2
		elseif Passivbaum.erreichbar(id, gewaehlt, klasseId) then
			knopf.BackgroundColor3 = Color3.fromRGB(45, 38, 30)
			rand.Color = if punkte > 0 then klassenFarbe else F.Rahmen
			rand.Thickness = if punkte > 0 then 3 else 2
		else
			knopf.BackgroundColor3 = if k.Art == "start" then Color3.fromRGB(60, 55, 50) else Color3.fromRGB(28, 25, 22)
			rand.Color = Color3.fromRGB(70, 60, 50)
			rand.Thickness = 1
		end
	end
	for _, l in linien do
		local beide = aktiv[l[2]] and aktiv[l[3]]
		l[1].BackgroundColor3 = if beide then Color3.fromRGB(220, 170, 70) else Color3.fromRGB(55, 48, 40)
	end
end

local function umschalten()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
		return
	end
	fenster.Visible = not fenster.Visible
	hinweis.Visible = false
	aktualisieren()
end

UiStil.menueKnopf(spieler, "Passivbaum (P)", 2, umschalten)

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.P then
		umschalten()
	elseif eingabe.KeyCode == Enum.KeyCode.Escape then
		fenster.Visible = false
		hinweis.Visible = false
	end
end)

for _, attribut in { "Passiv", "Stufe", "Klasse" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
		hinweis.Visible = false
	end
end)
