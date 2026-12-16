-- Passivbaum.client.luau
-- Der große Passivbaum (Taste P oder Knopf im Lobby-Menü).
--   * Mausrad = näher heran / weiter weg,  linke Maustaste gedrückt halten und ziehen = verschieben
--   * goldene Knoten und Linien = schon gewählt
--   * leuchtender Rand = jetzt wählbar (grenzt an Gewähltes oder an den Startpunkt deiner Klasse)
--   * kleine Knoten = kleine Boni, farbige = Attribute (rot Kraft, grün Gewandtheit, blau Geist)
--   * große Knoten mit Goldrand = starke "Kernknoten"
--   * die sechs großen violetten Knoten außen = REGELKNOTEN: ändern eine Spielregel (mit Nachteil!)
-- Punkte ausgeben und zurücksetzen geht nur in der Lobby. Zurücksetzen kostet etwas Gold.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Items = require(ReplicatedStorage.Items)
local Passivbaum = require(ReplicatedStorage.Passivbaum)
local Skills = require(ReplicatedStorage.Skills)
local UiStil = require(ReplicatedStorage.UiStil)
local Werte = require(ReplicatedStorage.Werte)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "PassivbaumFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = spieler:WaitForChild("PlayerGui")

local BREITE, HOEHE = 1040, 720
local fenster, inhalt = UiStil.fenster(gui, "PASSIVBAUM", BREITE, HOEHE)
local info = UiStil.infoKasten(gui)

-- Das Fenster passend zur Bildschirmgröße verkleinern
local skala = Instance.new("UIScale")
skala.Parent = fenster
local function skalaAnpassen()
	local bildschirm = workspace.CurrentCamera.ViewportSize
	skala.Scale = math.min(1, (bildschirm.Y - 40) / HOEHE, (bildschirm.X - 40) / BREITE)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(skalaAnpassen)
skalaAnpassen()

-- Kopfzeile
local kopf = UiStil.text(inhalt, {
	Size = UDim2.new(1, -200, 0, 30), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, RichText = true,
})
local zurueck = UiStil.knopf(inhalt, "Zurücksetzen", function()
	Remotes.PassivZuruecksetzen:FireServer()
end, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(190, 30),
	BackgroundColor3 = F.KnopfRot, TextSize = 13,
})

-- Sichtfenster: schneidet alles ab, was außerhalb liegt
local sicht = Instance.new("Frame")
sicht.Position = UDim2.fromOffset(0, 38)
sicht.Size = UDim2.new(1, 0, 1, -62)
sicht.BackgroundColor3 = Color3.fromRGB(6, 6, 10)
sicht.ClipsDescendants = true
sicht.Active = true
sicht.Parent = inhalt
UiStil.ecken(sicht, 8)
UiStil.rahmen(sicht, Color3.fromRGB(60, 45, 25), 1)

UiStil.text(inhalt, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 20),
	TextSize = 12, TextColor3 = F.TextLeise,
	Text = "Mausrad = Zoom  ·  Ziehen = Verschieben  ·  Klick auf einen leuchtenden Knoten = Punkt ausgeben",
})

-- Zeichenfläche: (0, 0) des Baums liegt in ihrer Mitte
local GROESSE = Passivbaum.Radius * 2 + 120
local MITTE = GROESSE / 2
local flaeche = Instance.new("Frame")
flaeche.AnchorPoint = Vector2.new(0.5, 0.5)
flaeche.Position = UDim2.fromScale(0.5, 0.5)
flaeche.Size = UDim2.fromOffset(GROESSE, GROESSE)
flaeche.BackgroundTransparency = 1
flaeche.Parent = sicht
local zoom = Instance.new("UIScale")
zoom.Scale = 0.85
zoom.Parent = flaeche

-- Sternenhimmel im Hintergrund (zufällige kleine Punkte)
local zufall = Random.new(7)
for _ = 1, 160 do
	local stern = Instance.new("Frame")
	local d = zufall:NextInteger(1, 3)
	stern.Position = UDim2.fromOffset(zufall:NextNumber(0, GROESSE), zufall:NextNumber(0, GROESSE))
	stern.Size = UDim2.fromOffset(d, d)
	stern.BackgroundColor3 = Color3.fromRGB(200, 200, 230)
	stern.BackgroundTransparency = zufall:NextNumber(0.4, 0.85)
	stern.BorderSizePixel = 0
	stern.Parent = flaeche
end
-- Leuchtende Ringe hinter dem Baum
for r = 1, 3 do
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(MITTE, MITTE)
	ring.Size = UDim2.fromOffset(Passivbaum.Radius * 2 * r / 3, Passivbaum.Radius * 2 * r / 3)
	ring.BackgroundTransparency = 1
	ring.Parent = flaeche
	UiStil.ecken(ring, 2000)
	local strich = UiStil.rahmen(ring, Color3.fromRGB(70, 55, 30), 1)
	strich.Transparency = 0.6
end

-- LINIEN zwischen den Knoten (gedrehte, dünne Rahmen)
local linien = {}
for _, v in Passivbaum.Verbindungen do
	local a, b = Passivbaum.Knoten[v[1]], Passivbaum.Knoten[v[2]]
	local dx, dy = b.x - a.x, b.y - a.y
	local linie = Instance.new("Frame")
	linie.AnchorPoint = Vector2.new(0.5, 0.5)
	linie.Position = UDim2.fromOffset(MITTE + (a.x + b.x) / 2, MITTE + (a.y + b.y) / 2)
	linie.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 3)
	linie.Rotation = math.deg(math.atan2(dy, dx))
	linie.BorderSizePixel = 0
	linie.ZIndex = 2
	linie.Parent = flaeche
	table.insert(linien, { linie, v[1], v[2] })
end

-- KNOTEN
local GROESSEN = { klein = 14, attribut = 16, kern = 28, start = 26, mitte = 22, regel = 38 }
local REGEL_FARBE = Color3.fromRGB(170, 110, 255)
local knoepfe = {}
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
	UiStil.ecken(knopf, if k.Art == "regel" then 8 else d)
	if k.Art == "regel" then
		knopf.Rotation = 45 -- Raute
	end
	local rand = UiStil.rahmen(knopf, F.Rahmen, 2)
	knoepfe[k.Id] = { knopf = knopf, rand = rand, k = k }

	knopf.MouseEnter:Connect(function()
		local text = "<b>" .. k.Name .. "</b>"
		local farbe = F.Rahmen
		if k.Art == "start" then
			text ..= "\nStartpunkt einer Klasse"
		elseif k.Art == "regel" then
			text = '<font color="#b48cff"><b>REGELKNOTEN: ' .. k.Name .. "</b></font>\n" .. Passivbaum.knotenText(k, Items)
			farbe = REGEL_FARBE
		else
			text ..= "\n" .. Passivbaum.knotenText(k, Items)
			if k.Art == "kern" then
				farbe = F.Titel
			end
		end
		info.zeigen(text, farbe)
	end)
	knopf.MouseLeave:Connect(info.verstecken)
	knopf.Activated:Connect(function()
		if not spieler:GetAttribute("ImLevel") then
			Remotes.PassivWaehlen:FireServer(k.Id)
		end
	end)
end

---------------------------------------------------------------------
-- ZOOM UND VERSCHIEBEN
---------------------------------------------------------------------
local ziehen = nil -- { maus = Startposition, flaeche = Startposition der Fläche }
sicht.InputBegan:Connect(function(eingabe)
	if eingabe.UserInputType == Enum.UserInputType.MouseButton1 or eingabe.UserInputType == Enum.UserInputType.Touch then
		ziehen = { maus = eingabe.Position, start = flaeche.Position }
	end
end)
UserInputService.InputEnded:Connect(function(eingabe)
	if eingabe.UserInputType == Enum.UserInputType.MouseButton1 or eingabe.UserInputType == Enum.UserInputType.Touch then
		ziehen = nil
	end
end)
UserInputService.InputChanged:Connect(function(eingabe)
	if not fenster.Visible then
		return
	end
	if ziehen and (eingabe.UserInputType == Enum.UserInputType.MouseMovement or eingabe.UserInputType == Enum.UserInputType.Touch) then
		local d = (eingabe.Position - ziehen.maus) / skala.Scale
		flaeche.Position = ziehen.start + UDim2.fromOffset(d.X, d.Y)
	elseif eingabe.UserInputType == Enum.UserInputType.MouseWheel then
		local maus = UserInputService:GetMouseLocation()
		local p, s = sicht.AbsolutePosition, sicht.AbsoluteSize
		if maus.X >= p.X and maus.X <= p.X + s.X and maus.Y >= p.Y and maus.Y <= p.Y + s.Y + 60 then
			zoom.Scale = math.clamp(zoom.Scale * (if eingabe.Position.Z > 0 then 1.12 else 1 / 1.12), 0.45, 2.2)
		end
	end
end)

---------------------------------------------------------------------
-- FARBEN NACH DEM AKTUELLEN STAND
---------------------------------------------------------------------
local function aktualisieren()
	if not fenster.Visible then
		return
	end
	local gewaehlt = Werte.passiv(spieler)
	local klasseId = spieler:GetAttribute("Klasse")
	local klasse = Werte.klasse(klasseId)
	local klassenFarbe = if klasse then klasse.Farbe else F.Rahmen
	local punkte = Werte.freiePunkte(spieler)
	local start = "Start_" .. tostring(klasseId)
	local anzahl = 0
	for _ in gewaehlt do
		anzahl += 1
	end
	local kosten = anzahl * Einstellungen.UmskillenProKnoten

	kopf.Text = "Klasse: <b>" .. (if klasse then klasse.Name else "keine (wähle eine im Menü)") .. "</b>     Freie Punkte: "
		.. (if punkte > 0 then '<font color="#ffd25a"><b>' .. punkte .. "</b></font>" else "0")
		.. "     Vergeben: " .. anzahl
		.. (if spieler:GetAttribute("ImLevel") then '     <font color="#a0968c">(nur ansehen, verteilen in der Lobby)</font>' else "")
	zurueck.Text = "Zurücksetzen (" .. kosten .. " Gold)"
	zurueck.Visible = anzahl > 0 and not spieler:GetAttribute("ImLevel")

	local aktiv = {}
	for id in gewaehlt do
		aktiv[id] = true
	end
	aktiv[start] = true

	for id, t in knoepfe do
		local k = t.k
		local grundFarbe = if k.Art == "attribut" then (Skills.AttributFarben[next(k.Werte) or ""] or F.Rahmen)
			elseif k.Art == "regel" then REGEL_FARBE
			elseif k.Art == "kern" then F.Titel
			else Color3.fromRGB(150, 140, 120)
		if aktiv[id] then
			t.knopf.BackgroundColor3 = if id == start then klassenFarbe elseif k.Art == "regel" then REGEL_FARBE else Color3.fromRGB(235, 185, 75)
			t.rand.Color = Color3.fromRGB(255, 235, 160)
			t.rand.Thickness = if k.Art == "kern" or k.Art == "regel" then 3 else 2
		elseif Passivbaum.erreichbar(id, gewaehlt, klasseId) then
			t.knopf.BackgroundColor3 = grundFarbe:Lerp(Color3.new(0, 0, 0), 0.6)
			t.rand.Color = if punkte > 0 then Color3.fromRGB(255, 240, 190) else grundFarbe
			t.rand.Thickness = if punkte > 0 then 3 else 2
		else
			t.knopf.BackgroundColor3 = if k.Art == "start" then Werte.klasse(string.sub(id, 7)) and Werte.klasse(string.sub(id, 7)).Farbe:Lerp(Color3.new(0, 0, 0), 0.6) or Color3.fromRGB(60, 55, 50)
				else grundFarbe:Lerp(Color3.new(0, 0, 0), 0.82)
			t.rand.Color = grundFarbe:Lerp(Color3.new(0, 0, 0), 0.45)
			t.rand.Thickness = if k.Art == "kern" or k.Art == "regel" then 2 else 1
		end
	end
	for _, l in linien do
		local beide = aktiv[l[2]] and aktiv[l[3]]
		local halb = aktiv[l[2]] or aktiv[l[3]]
		l[1].BackgroundColor3 = if beide then Color3.fromRGB(230, 180, 70) elseif halb then Color3.fromRGB(110, 90, 55) else Color3.fromRGB(45, 40, 36)
		l[1].Size = UDim2.fromOffset(l[1].Size.X.Offset, if beide then 4 else 2)
	end
end

local function umschalten()
	fenster.Visible = not fenster.Visible
	info.verstecken()
	aktualisieren()
end

UiStil.menueKnopf(spieler, "Passivbaum (P)", 3, umschalten)

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.P then
		umschalten()
	end
end)
fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
for _, attribut in { "Passiv", "Stufe", "Klasse", "ImLevel" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
