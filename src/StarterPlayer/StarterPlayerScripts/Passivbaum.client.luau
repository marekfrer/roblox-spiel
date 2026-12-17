-- Passivbaum.client.luau
-- Der große Passivbaum (Taste P oder Knopf im Lobby-Menü), gezeichnet wie ein Sternennetz:
--   * Mausrad = näher heran / weiter weg (zur Maus hin),  linke Maustaste ziehen = verschieben
--   * In der Mitte der HERZKREIS mit den Startpunkten der Klassen (farbige große Knoten)
--   * Lange gerade SPEICHEN führen nach außen, zwei runde QUERWEGE verbinden sie
--   * Runde KNOTENGRUPPEN: ein Kreis aus kleinen Knoten, in der Mitte 1–3 BEDEUTENDE Knoten
--     (groß, mit Bronzerand und farbigem Kern)
--   * Grüne/rote/blaue kleine Knoten = Attribute (Gewandtheit/Kraft/Geist)
--   * ganz außen die sechs violetten Rauten = REGELKNOTEN: ändern eine Spielregel (mit Nachteil!)
--   * Goldene Knoten und Linien = schon gewählt, leuchtender Rand = jetzt wählbar
-- Punkte ausgeben und zurücksetzen geht nur in der Lobby. Zurücksetzen kostet etwas Gold.
-- Der Baum wird erst beim ersten Öffnen gebaut (über 1500 Teile), damit das Spiel schnell startet.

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
gui.IgnoreGuiInset = true
gui.Parent = spieler:WaitForChild("PlayerGui")

local BREITE, HOEHE = 1180, 760
local fenster, inhalt = UiStil.fenster(gui, "PASSIVBAUM", BREITE, HOEHE)
local info = UiStil.infoKasten(gui)

-- Das Fenster verkleinert sich selbst passend zum Bildschirm (UIScale "Skala" aus UiStil.fenster).
-- Beim Verschieben mit der Maus rechnen wir diese Verkleinerung wieder heraus.
local skala = fenster:WaitForChild("Skala")

-- Farben
local HIMMEL = Color3.fromRGB(7, 9, 15)
local LINIE_AUS = Color3.fromRGB(58, 54, 48)
local LINIE_HALB = Color3.fromRGB(130, 105, 60)
local LINIE_AN = Color3.fromRGB(235, 190, 85)
local KNOTEN_AN = Color3.fromRGB(240, 196, 92)
local REGEL_FARBE = Color3.fromRGB(170, 110, 255)
-- Jeder Bereich hat einen eigenen Farbton (für die Kerne der bedeutenden Knoten und die Gruppenkreise)
local BEREICH_FARBE = {
	["Schärfe"] = Color3.fromRGB(215, 80, 60),
	["Präzision"] = Color3.fromRGB(110, 200, 110),
	["Klarer Geist"] = Color3.fromRGB(100, 150, 255),
	["Glutherz"] = Color3.fromRGB(255, 140, 50),
	["Lebenskraft"] = Color3.fromRGB(200, 60, 90),
	["Bollwerk"] = Color3.fromRGB(170, 170, 185),
}

-- Kopfzeile
local kopf = UiStil.text(inhalt, {
	Size = UDim2.new(1, -510, 0, 30), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, RichText = true,
})
-- Knopf zum Aufstiegsbaum (Aufstieg.client.luau, auch Taste U)
UiStil.knopf(inhalt, "Aufstieg (U)", function()
	local aufstieg = spieler.PlayerGui:FindFirstChild("AufstiegFenster")
	if aufstieg and aufstieg:FindFirstChild("Oeffnen") then
		fenster.Visible = false
		aufstieg.Oeffnen:Fire()
	end
end, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -380, 0, 0), Size = UDim2.fromOffset(120, 30), TextSize = 13,
})
local zurueck = UiStil.knopf(inhalt, "Zurücksetzen", function()
	Remotes.PassivZuruecksetzen:FireServer()
end, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(200, 30),
	BackgroundColor3 = F.KnopfRot, TextSize = 13,
})
local zentrieren -- wird unten festgelegt
UiStil.knopf(inhalt, "Zu meinem Start", function()
	zentrieren()
end, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -210, 0, 0), Size = UDim2.fromOffset(160, 30), TextSize = 13,
})

-- Sichtfenster: schneidet alles ab, was außerhalb liegt
local sicht = Instance.new("Frame")
sicht.Position = UDim2.fromOffset(0, 38)
sicht.Size = UDim2.new(1, 0, 1, -62)
sicht.BackgroundColor3 = HIMMEL
sicht.ClipsDescendants = true
sicht.Active = true
sicht.Parent = inhalt
UiStil.ecken(sicht, 6)
UiStil.rahmen(sicht, F.BronzeDunkel, 2)
-- leichter Schein in der Mitte des Sichtfensters, zum Rand hin dunkler
local vignette = Instance.new("UIGradient")
vignette.Rotation = 90
vignette.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 150, 160)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 150, 160)),
})
vignette.Parent = sicht

UiStil.text(inhalt, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 20),
	TextSize = 12, TextColor3 = F.TextLeise,
	Text = "Mausrad = Zoom  ·  Ziehen = Verschieben  ·  Klick auf einen leuchtenden Knoten = Punkt ausgeben  ·  Große Knoten in den Kreisen = bedeutend",
})

-- Zeichenfläche: (0, 0) des Baums liegt in ihrer Mitte
local GROESSE = Passivbaum.Radius * 2 + 200
local MITTE = GROESSE / 2
local flaeche = Instance.new("Frame")
flaeche.Name = "Flaeche"
flaeche.AnchorPoint = Vector2.new(0.5, 0.5)
flaeche.Position = UDim2.fromScale(0.5, 0.5)
flaeche.Size = UDim2.fromOffset(GROESSE, GROESSE)
flaeche.BackgroundTransparency = 1
flaeche.Parent = sicht
local zoom = Instance.new("UIScale")
zoom.Scale = 0.55
zoom.Parent = flaeche

local knoepfe = {}
local linien = {}
local gebaut = false

-- Ein runder Kreis (nur Rand), z. B. für Gruppen und Querwege
local function kreis(x, y, radius, farbe, dicke, durchsichtig, z)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(MITTE + x, MITTE + y)
	ring.Size = UDim2.fromOffset(radius * 2, radius * 2)
	ring.BackgroundTransparency = 1
	ring.ZIndex = z or 1
	ring.Parent = flaeche
	UiStil.ecken(ring, radius * 2)
	local strich = Instance.new("UIStroke")
	strich.Color = farbe
	strich.Thickness = dicke
	strich.Transparency = durchsichtig
	strich.Parent = ring
	return ring
end

---------------------------------------------------------------------
-- BAUEN (beim ersten Öffnen)
---------------------------------------------------------------------
local function bauen()
	gebaut = true

	-- Sternenhimmel: zufällige kleine Punkte und ein paar farbige Nebelflecken
	local zufall = Random.new(7)
	for _ = 1, 260 do
		local stern = Instance.new("Frame")
		local d = zufall:NextInteger(1, 3)
		stern.Position = UDim2.fromOffset(zufall:NextNumber(0, GROESSE), zufall:NextNumber(0, GROESSE))
		stern.Size = UDim2.fromOffset(d, d)
		stern.BackgroundColor3 = Color3.fromRGB(200, 205, 235)
		stern.BackgroundTransparency = zufall:NextNumber(0.45, 0.88)
		stern.BorderSizePixel = 0
		stern.Parent = flaeche
	end
	for _, g in Passivbaum.Gruppen do
		-- weicher farbiger Schein hinter jeder Knotengruppe (wie Sternennebel)
		local schein = Instance.new("Frame")
		schein.AnchorPoint = Vector2.new(0.5, 0.5)
		schein.Position = UDim2.fromOffset(MITTE + g.x, MITTE + g.y)
		schein.Size = UDim2.fromOffset(g.radius * 2.6, g.radius * 2.6)
		schein.BackgroundColor3 = BEREICH_FARBE[g.bereich] or F.Gold
		schein.BackgroundTransparency = 0.94
		schein.BorderSizePixel = 0
		schein.Parent = flaeche
		UiStil.ecken(schein, g.radius * 4)
		-- feiner Kreis um die Gruppe
		kreis(g.x, g.y, g.radius + 13, Color3.fromRGB(120, 100, 70), 1, 0.55, 2)
	end

	-- HERZKREIS: großes rundes Emblem in der Mitte
	local hr = Passivbaum.HerzRadius
	local emblem = Instance.new("Frame")
	emblem.AnchorPoint = Vector2.new(0.5, 0.5)
	emblem.Position = UDim2.fromOffset(MITTE, MITTE)
	emblem.Size = UDim2.fromOffset((hr - 26) * 2, (hr - 26) * 2)
	emblem.BackgroundColor3 = Color3.fromRGB(16, 14, 14)
	emblem.ZIndex = 2
	emblem.Parent = flaeche
	UiStil.ecken(emblem, hr * 2)
	local emblemVerlauf = Instance.new("UIGradient")
	emblemVerlauf.Rotation = 90
	emblemVerlauf.Color = ColorSequence.new(Color3.fromRGB(120, 95, 60), Color3.fromRGB(30, 26, 24))
	emblemVerlauf.Parent = emblem
	local emblemRand = Instance.new("UIStroke")
	emblemRand.Color = F.Bronze
	emblemRand.Thickness = 3
	emblemRand.Parent = emblem
	kreis(0, 0, hr - 40, F.Gold, 1, 0.5, 3)
	kreis(0, 0, hr + 14, F.BronzeDunkel, 2, 0.2, 2)
	-- sechs Strahlen im Emblem (Sechseck der Bereiche)
	for i = 0, 5 do
		local w = -90 + i * 60
		local strahl = Instance.new("Frame")
		strahl.AnchorPoint = Vector2.new(0.5, 0.5)
		strahl.Position = UDim2.fromOffset(MITTE + math.cos(math.rad(w)) * (hr - 80), MITTE + math.sin(math.rad(w)) * (hr - 80))
		strahl.Size = UDim2.fromOffset(100, 2)
		strahl.Rotation = w
		strahl.BackgroundColor3 = F.Gold
		strahl.BackgroundTransparency = 0.45
		strahl.BorderSizePixel = 0
		strahl.ZIndex = 3
		strahl.Parent = flaeche
	end
	UiStil.raute(flaeche, 30, F.Gold, UDim2.fromOffset(MITTE, MITTE)).ZIndex = 4

	-- Querwege als zarte große Kreise im Hintergrund
	for _, r in Passivbaum.Querwege do
		kreis(0, 0, r, Color3.fromRGB(80, 70, 55), 1, 0.75, 1)
	end

	-- Namen der Bereiche ganz außen
	for _, b in Passivbaum.Bereiche do
		local w = math.rad(b.mitte)
		local r = Passivbaum.Radius + 40
		UiStil.text(flaeche, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(MITTE + math.cos(w) * r, MITTE + math.sin(w) * r),
			Size = UDim2.fromOffset(260, 30),
			Font = UiStil.Schrift.Titel,
			TextSize = 26,
			TextColor3 = (BEREICH_FARBE[b.name] or F.Gold):Lerp(F.Gold, 0.5),
			TextTransparency = 0.25,
			Text = UiStil.gesperrt(b.name),
			ZIndex = 2,
		})
	end

	-- LINIEN zwischen den Knoten (gedrehte, dünne Rechtecke)
	for _, v in Passivbaum.Verbindungen do
		local a, b = Passivbaum.Knoten[v[1]], Passivbaum.Knoten[v[2]]
		local dx, dy = b.x - a.x, b.y - a.y
		local linie = Instance.new("Frame")
		linie.AnchorPoint = Vector2.new(0.5, 0.5)
		linie.Position = UDim2.fromOffset(MITTE + (a.x + b.x) / 2, MITTE + (a.y + b.y) / 2)
		linie.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 2)
		linie.Rotation = math.deg(math.atan2(dy, dx))
		linie.BackgroundColor3 = LINIE_AUS
		linie.BorderSizePixel = 0
		linie.ZIndex = 4
		linie.Parent = flaeche
		table.insert(linien, { linie, v[1], v[2] })
	end

	-- KNOTEN
	local GROESSEN = { klein = 13, attribut = 15, kern = 28, start = 32, regel = 40 }
	for _, k in Passivbaum.Liste do
		local d = GROESSEN[k.Art] or 13
		if k.Kreuz then
			d = 18 -- Kreuzungen sind etwas größer
		end
		local knopf = Instance.new("TextButton")
		knopf.AnchorPoint = Vector2.new(0.5, 0.5)
		knopf.Position = UDim2.fromOffset(MITTE + k.x, MITTE + k.y)
		knopf.Size = UDim2.fromOffset(d, d)
		knopf.Text = ""
		knopf.AutoButtonColor = false
		knopf.ZIndex = 6
		knopf.Parent = flaeche
		UiStil.ecken(knopf, if k.Art == "regel" then 6 else d)
		if k.Art == "regel" then
			knopf.Rotation = 45 -- Raute
		end
		local rand = UiStil.rahmen(knopf, F.Rahmen, 2)
		local t = { knopf = knopf, rand = rand, k = k }
		-- Bedeutende Knoten: zweiter Ring außen und ein farbiger Kern innen
		if k.Art == "kern" or k.Art == "start" then
			kreis(k.x, k.y, d / 2 + 5, F.Bronze, 2, 0.15, 5)
			local kern = Instance.new("Frame")
			kern.AnchorPoint = Vector2.new(0.5, 0.5)
			kern.Position = UDim2.fromScale(0.5, 0.5)
			kern.Size = UDim2.fromScale(0.42, 0.42)
			kern.BorderSizePixel = 0
			kern.ZIndex = 7
			kern.Active = false
			kern.Parent = knopf
			UiStil.ecken(kern, d)
			t.kern = kern
		end
		knoepfe[k.Id] = t

		knopf.MouseEnter:Connect(function()
			local text = "<b>" .. k.Name .. "</b>"
			local farbe = F.Rahmen
			if k.Art == "start" then
				local klasse = Werte.klasse(k.Klasse)
				text = "<b>Startpunkt: " .. (if klasse then klasse.Name else tostring(k.Klasse)) .. "</b>"
				if klasse then
					farbe = klasse.Farbe
				end
			elseif k.Art == "regel" then
				text = '<font color="#b48cff"><b>REGELKNOTEN: ' .. k.Name .. "</b></font>\n" .. Passivbaum.knotenText(k, Items)
				farbe = REGEL_FARBE
			else
				if k.Art == "kern" then
					text = '<font color="#e6c88c"><b>' .. k.Name .. "</b></font>  <i>(bedeutend)</i>"
					farbe = F.Titel
				end
				text ..= "\n" .. Passivbaum.knotenText(k, Items)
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
end

---------------------------------------------------------------------
-- ZOOM UND VERSCHIEBEN
---------------------------------------------------------------------
local MIN_ZOOM, MAX_ZOOM = 0.22, 1.6

-- Schiebt die Zeichenfläche so, dass der Baum-Punkt (x, y) in der Mitte des Sichtfensters liegt
local function aufPunkt(x, y)
	flaeche.Position = UDim2.new(0.5, -x * zoom.Scale, 0.5, -y * zoom.Scale)
end

function zentrieren()
	local start = Passivbaum.Knoten["Start_" .. tostring(spieler:GetAttribute("Klasse"))]
	if start then
		zoom.Scale = 0.6
		-- etwas nach außen schauen, dort liegen die ersten Gruppen
		aufPunkt(start.x * 1.6, start.y * 1.6)
	else
		zoom.Scale = 0.3
		aufPunkt(0, 0)
	end
end

local ziehen = nil -- { maus = Startposition, start = Startposition der Fläche }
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
		if maus.X >= p.X and maus.X <= p.X + s.X and maus.Y >= p.Y and maus.Y <= p.Y + s.Y then
			-- Zoom zur Maus hin: Der Punkt unter der Maus bleibt, wo er ist
			local alt = zoom.Scale
			local neu = math.clamp(alt * (if eingabe.Position.Z > 0 then 1.15 else 1 / 1.15), MIN_ZOOM, MAX_ZOOM)
			local mitteFlaeche = flaeche.AbsolutePosition + flaeche.AbsoluteSize / 2
			local zurMaus = maus - mitteFlaeche
			local verschieben = zurMaus * (1 - neu / alt) / skala.Scale
			zoom.Scale = neu
			flaeche.Position += UDim2.fromOffset(verschieben.X, verschieben.Y)
		end
	end
end)

---------------------------------------------------------------------
-- FARBEN NACH DEM AKTUELLEN STAND
---------------------------------------------------------------------
local function aktualisieren()
	if not fenster.Visible or not gebaut then
		return
	end
	local gewaehlt = Werte.passiv(spieler)
	local klasseId = spieler:GetAttribute("Klasse")
	local klasse = Werte.klasse(klasseId)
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
		.. (if spieler:GetAttribute("ImLevel") then '     <font color="#a0968c">(nur ansehen, verteilen in der Stadt)</font>' else "")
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
			elseif k.Art == "start" then (if Werte.klasse(k.Klasse) then Werte.klasse(k.Klasse).Farbe else F.Rahmen)
			else Color3.fromRGB(165, 155, 135)
		local bereichFarbe = BEREICH_FARBE[k.Name] -- kleine Knoten heißen wie ihr Bereich
		if aktiv[id] then
			t.knopf.BackgroundColor3 = if k.Art == "start" then grundFarbe elseif k.Art == "regel" then REGEL_FARBE else KNOTEN_AN
			t.rand.Color = Color3.fromRGB(255, 240, 180)
			t.rand.Thickness = if k.Art == "kern" or k.Art == "regel" or k.Art == "start" then 3 else 2
		elseif Passivbaum.erreichbar(id, gewaehlt, klasseId) then
			t.knopf.BackgroundColor3 = grundFarbe:Lerp(Color3.new(0, 0, 0), 0.5)
			t.rand.Color = if punkte > 0 then Color3.fromRGB(255, 240, 190) else grundFarbe
			t.rand.Thickness = if punkte > 0 then 3 else 2
		else
			t.knopf.BackgroundColor3 = if k.Art == "start" then grundFarbe:Lerp(Color3.new(0, 0, 0), 0.55)
				else (bereichFarbe or grundFarbe):Lerp(Color3.fromRGB(20, 18, 16), 0.8)
			t.rand.Color = grundFarbe:Lerp(Color3.new(0, 0, 0), 0.4)
			t.rand.Thickness = if k.Art == "kern" or k.Art == "regel" or k.Art == "start" then 2 else 1.5
		end
		if t.kern then
			-- Kern der bedeutenden Knoten in der Farbe ihrer Gruppe (Startpunkte: Klassenfarbe)
			local gruppenFarbe = if k.Art == "start" then grundFarbe else (BEREICH_FARBE[Passivbaum.Gruppen[k.Gruppe].bereich] or F.Gold)
			t.kern.BackgroundColor3 = if aktiv[id] then Color3.new(1, 1, 1):Lerp(gruppenFarbe, 0.3) else gruppenFarbe:Lerp(Color3.new(0, 0, 0), 0.35)
		end
	end
	for _, l in linien do
		local beide = aktiv[l[2]] and aktiv[l[3]]
		local halb = aktiv[l[2]] or aktiv[l[3]]
		l[1].BackgroundColor3 = if beide then LINIE_AN elseif halb then LINIE_HALB else LINIE_AUS
		l[1].Size = UDim2.fromOffset(l[1].Size.X.Offset, if beide then 4 else 2)
	end
end

local warSchonOffen = false
local function umschalten()
	fenster.Visible = not fenster.Visible
	info.verstecken()
	if fenster.Visible then
		if not gebaut then
			bauen()
		end
		if not warSchonOffen then
			warSchonOffen = true
			zentrieren()
		end
	end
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
spieler:GetAttributeChangedSignal("Klasse"):Connect(function()
	if fenster.Visible then
		zentrieren()
	end
end)
