-- UiStil.luau
-- Der gemeinsame Stil für die GANZE Oberfläche: dunkles Eisen, gealterte Bronze, mattes Gold,
-- Serifenschrift. Jedes Fenster, jeder Knopf und jedes Namensschild kommt von hier, deshalb
-- sieht alles wie aus einem Guss aus. Willst du den Look ändern, änderst du ihn HIER.
--
-- Alles ist aus einfachen Bausteinen gebaut (Frame = Rechteck, UIStroke = Rand,
-- UIGradient = Farbverlauf). Es braucht keine hochgeladenen Bilder.
--
-- Wichtigste Funktionen (Plan siehe ideen/ui-masterprompt.md):
--   UiStil.fenster(gui, titel, breite, hoehe, seite)  -> großes Fenster ("mitte", "links", "rechts")
--   UiStil.knopf(eltern, text, beiKlick, eigenschaften) -> Metallknopf
--   UiStil.text(eltern, eigenschaften)                -> Textfeld
--   UiStil.zierrahmen(element)                        -> dreifacher Rahmen mit Eckbeschlägen
--   UiStil.kopfleiste(element, titel)                 -> Titelband oben im Fenster
--   UiStil.einsatz(element)                           -> vertiefte dunkle Fläche
--   UiStil.infoKasten(gui)                            -> Infokasten an der Maus
--   UiStil.namensschild(teil, text, optionen)         -> schwarzes Namensschild in der 3D-Welt
--   UiStil.hudSkala(element)                          -> verkleinert HUD-Teile auf kleinen Bildschirmen
--   UiStil.menueKnopf(spieler, text, reihenfolge, beiKlick) -> Knopf in der Menüleiste (Lobby)
-- Dieses Modul liegt in ReplicatedStorage: Server UND Gerät können es benutzen.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UiStil = {}

---------------------------------------------------------------------
-- SCHRIFTEN UND FARBEN
---------------------------------------------------------------------

-- Fantasy = verschnörkelt für große Titel, Garamond = edle Buchschrift für Namen,
-- Merriweather = gut lesbar für Fließtext und Zahlen
UiStil.Schrift = {
	Text = Enum.Font.Merriweather,
	Fett = Enum.Font.Merriweather,
	Titel = Enum.Font.Fantasy,
	Schild = Enum.Font.Garamond,
}

local EISEN = Color3.fromRGB(20, 18, 16)
local EISEN_HELL = Color3.fromRGB(38, 34, 31)
local EISEN_DUNKEL = Color3.fromRGB(8, 7, 7)
local BRONZE = Color3.fromRGB(140, 104, 58)
local BRONZE_DUNKEL = Color3.fromRGB(66, 48, 30)
local GOLD = Color3.fromRGB(184, 151, 90) -- #B8975A, der UI-Akzent aus Mareks Vorlage
local GOLD_HELL = Color3.fromRGB(230, 200, 140)
local PERGAMENT = Color3.fromRGB(214, 204, 184)
local GRAU = Color3.fromRGB(150, 140, 128)

UiStil.Farben = {
	-- neue Namen
	Eisen = EISEN,
	EisenHell = EISEN_HELL,
	EisenDunkel = EISEN_DUNKEL,
	Bronze = BRONZE,
	BronzeDunkel = BRONZE_DUNKEL,
	Gold = GOLD,
	GoldHell = GOLD_HELL,
	Pergament = PERGAMENT,
	Grau = GRAU,
	Blau = Color3.fromRGB(140, 170, 255),
	Warnung = Color3.fromRGB(200, 70, 60),
	-- alte Namen (andere Skripte benutzen sie noch, deshalb bleiben sie)
	Hintergrund = EISEN,
	Feld = EISEN_HELL,
	Rahmen = BRONZE,
	Titel = GOLD,
	Text = PERGAMENT,
	TextLeise = GRAU,
	Knopf = Color3.fromRGB(64, 47, 30),
	KnopfRot = Color3.fromRGB(105, 36, 28),
	KnopfGruen = Color3.fromRGB(52, 80, 40),
}
local F = UiStil.Farben

---------------------------------------------------------------------
-- KLÄNGE der Fenster (Dateien und Lautstärke in ReplicatedStorage/Klaenge.luau). false = aus.
---------------------------------------------------------------------
UiStil.KlaengeAn = true
local KLAENGE = {
	Oeffnen = { "UiOeffnen", 0.6, 1 }, -- Name in Klaenge.luau, Lautstärke, Tonhöhe
	Klick = { "UiKlick", 0.6, 1 },
}
function UiStil.klang(name)
	local k = KLAENGE[name]
	if not k or not UiStil.KlaengeAn or not RunService:IsClient() then
		return
	end
	local Klaenge = require(script.Parent:WaitForChild("Klaenge"))
	Klaenge.spielen(k[1], { lautstaerke = k[2], tempo = k[3] })
end

---------------------------------------------------------------------
-- KLEINE HELFER
---------------------------------------------------------------------

-- Runde Ecken
function UiStil.ecken(element, radius)
	local ecke = Instance.new("UICorner")
	ecke.CornerRadius = UDim.new(0, radius or 8)
	ecke.Parent = element
	return ecke
end

-- Rand um ein Element. Gibt es schon einen Rand (vom Knopf), wird DER umgefärbt,
-- statt einen zweiten daneben zu legen. Die Farbe merken wir uns als Attribut,
-- damit der Knopf nach dem Maus-Leuchten wieder zur richtigen Farbe zurückfindet.
function UiStil.rahmen(element, farbe, dicke)
	local strich = element:FindFirstChild("Rand")
	if not (strich and strich:IsA("UIStroke")) then
		strich = Instance.new("UIStroke")
		strich.Name = "Rand"
		strich.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		strich.Parent = element
	end
	strich.Color = farbe or F.Rahmen
	strich.Thickness = dicke or 2
	element:SetAttribute("RandFarbe", strich.Color)
	return strich
end

-- Großbuchstaben, auch für Umlaute (string.upper kennt ä, ö, ü nicht)
function UiStil.gross(text)
	text = string.upper(text)
	text = string.gsub(text, "ä", "Ä")
	text = string.gsub(text, "ö", "Ö")
	text = string.gsub(text, "ü", "Ü")
	return text
end

-- "Gesperrte" Schrift: zwischen jeden Buchstaben ein Leerzeichen ("T I T E L").
-- Wirkt bei Titeln edel wie auf einer Inschrift.
function UiStil.gesperrt(text)
	local teile = {}
	for _, code in utf8.codes(UiStil.gross(text)) do
		table.insert(teile, utf8.char(code))
	end
	return table.concat(teile, " ")
end

-- Ein Text-Feld. eigenschaften überschreibt die Standardwerte.
function UiStil.text(eltern, eigenschaften)
	local label = Instance.new("TextLabel")
	label.Text = "" -- sonst stünde da Robloxs Platzhalter "Label"
	label.BackgroundTransparency = 1
	label.Font = UiStil.Schrift.Text
	label.TextSize = 15
	label.TextColor3 = F.Text
	label.TextWrapped = true
	for name, wert in eigenschaften or {} do
		label[name] = wert
	end
	label.Parent = eltern
	return label
end

-- BLENDE: Blendet ein Element samt allem, was darin liegt, weich ein und aus.
-- (Früher haben wir dafür "CanvasGroup" benutzt. Die wird aber nicht auf jedem Rechner
-- richtig gezeichnet: Dann blieb der Inhalt sichtbar und Ränder wurden eckig.)
-- So geht's: Wir merken uns von jedem Teil die normale Durchsichtigkeit und schieben beim
-- Ausblenden alles auf 1 (= unsichtbar), beim Einblenden zurück. Danach Visible = false.
-- Aufruf NACHDEM alle Teile gebaut sind:
--   local b = UiStil.blende(element)
--   b.zeigen(0.3)  /  b.verstecken(0.6)  /  b.sofortWeg()
function UiStil.blende(wurzel)
	local eintraege = {} -- { objekt, eigenschaft, normalWert }
	local function merken(o)
		if o:IsA("GuiObject") then
			table.insert(eintraege, { o, "BackgroundTransparency", o.BackgroundTransparency })
			if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
				table.insert(eintraege, { o, "TextTransparency", o.TextTransparency })
				table.insert(eintraege, { o, "TextStrokeTransparency", o.TextStrokeTransparency })
			elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then
				table.insert(eintraege, { o, "ImageTransparency", o.ImageTransparency })
			end
		elseif o:IsA("UIStroke") then
			table.insert(eintraege, { o, "Transparency", o.Transparency })
		end
	end
	merken(wurzel)
	for _, o in wurzel:GetDescendants() do
		merken(o)
	end
	local nummer = 0
	local b = {}
	local function blenden(sichtbar, dauer)
		nummer += 1
		local meine = nummer
		local info = TweenInfo.new(dauer or 0.3, Enum.EasingStyle.Sine)
		if sichtbar then
			wurzel.Visible = true
		end
		for _, e in eintraege do
			local ziel = if sichtbar then e[3] else 1
			if (dauer or 0.3) <= 0 then
				e[1][e[2]] = ziel
			else
				TweenService:Create(e[1], info, { [e[2]] = ziel }):Play()
			end
		end
		if not sichtbar then
			task.delay(dauer or 0.3, function()
				if meine == nummer then
					wurzel.Visible = false
				end
			end)
		end
	end
	function b.zeigen(dauer)
		blenden(true, dauer)
	end
	function b.verstecken(dauer)
		blenden(false, dauer)
	end
	function b.sofortWeg()
		blenden(false, 0)
		wurzel.Visible = false
	end
	return b
end

-- Eine kleine Raute (um 45° gedrehtes Quadrat), das Grund-Ornament des ganzen Stils
function UiStil.raute(eltern, groesse, farbe, position)
	local r = Instance.new("Frame")
	r.Name = "Raute"
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = position or UDim2.fromScale(0.5, 0.5)
	r.Size = UDim2.fromOffset(groesse, groesse)
	r.Rotation = 45
	r.BackgroundColor3 = farbe or F.Gold
	r.BorderSizePixel = 0
	r.Parent = eltern
	local rand = Instance.new("UIStroke")
	rand.Color = EISEN_DUNKEL
	rand.Thickness = 1
	rand.Parent = r
	return r
end

-- Ein schmaler Streifen, der zu einer Seite ausblendet ("links" = links durchsichtig)
local function auslaufendeLinie(eltern, breite, dicke, farbe, richtung)
	local linie = Instance.new("Frame")
	linie.Size = UDim2.fromOffset(breite, dicke)
	linie.BackgroundColor3 = farbe
	linie.BorderSizePixel = 0
	linie.Parent = eltern
	local verlauf = Instance.new("UIGradient")
	verlauf.Transparency = if richtung == "links"
		then NumberSequence.new(1, 0)
		else NumberSequence.new(0, 1)
	verlauf.Parent = linie
	return linie
end

---------------------------------------------------------------------
-- ZIERRAHMEN: dreifacher Rand und Eckbeschläge
---------------------------------------------------------------------

-- Ein Eckbeschlag: zwei Goldleisten entlang der Kanten, eine Raute mit Niete in der Ecke.
-- ecke = Vector2 (0,0) oben links, (1,0) oben rechts, (0,1) unten links, (1,1) unten rechts
local BESCHLAG = 28
local function eckbeschlag(element, ecke, groesse)
	groesse = groesse or BESCHLAG
	local b = Instance.new("Frame")
	b.Name = "Eckbeschlag"
	b.AnchorPoint = ecke
	b.Position = UDim2.new(ecke.X, if ecke.X == 0 then -4 else 4, ecke.Y, if ecke.Y == 0 then -4 else 4)
	b.Size = UDim2.fromOffset(groesse, groesse)
	b.BackgroundTransparency = 1
	b.ZIndex = 8
	b.Parent = element
	-- Rechnet eine Stelle für die Ecke oben links aus und spiegelt sie für die anderen Ecken
	local function lage(x, y, w, h)
		local px = if ecke.X == 1 then groesse - x - w else x
		local py = if ecke.Y == 1 then groesse - y - h else y
		return UDim2.fromOffset(px, py), UDim2.fromOffset(w, h)
	end
	local s = groesse / BESCHLAG
	for _, leiste in {
		{ 6, 3, 22, 2, GOLD }, -- waagerecht außen
		{ 3, 6, 2, 22, GOLD }, -- senkrecht außen
		{ 9, 7, 12, 1, BRONZE }, -- waagerecht innen (dünner)
		{ 7, 9, 1, 12, BRONZE }, -- senkrecht innen
	} do
		local senkrecht = leiste[4] > leiste[3]
		local w = math.max(1, math.floor(leiste[3] * s))
		local h = math.max(1, math.floor(leiste[4] * s))
		local f = Instance.new("Frame")
		f.Position, f.Size = lage(math.floor(leiste[1] * s), math.floor(leiste[2] * s), w, h)
		f.BackgroundColor3 = leiste[5]
		f.BorderSizePixel = 0
		f.ZIndex = 8
		f.Parent = b
		-- Leisten laufen zur Fenstermitte hin aus
		local verlauf = Instance.new("UIGradient")
		verlauf.Rotation = if senkrecht then 90 else 0
		local gespiegelt = if senkrecht then ecke.Y == 1 else ecke.X == 1
		verlauf.Transparency = if gespiegelt then NumberSequence.new(1, 0) else NumberSequence.new(0, 1)
		verlauf.Parent = f
	end
	local d = math.floor(10 * s)
	local raute = UiStil.raute(b, d, GOLD)
	raute.AnchorPoint = Vector2.new(0, 0)
	raute.Position = lage(0, 0, d, d)
	raute.ZIndex = 9
	local niete = Instance.new("Frame")
	niete.AnchorPoint = Vector2.new(0.5, 0.5)
	niete.Position = UDim2.fromScale(0.5, 0.5)
	niete.Size = UDim2.fromOffset(3, 3)
	niete.Rotation = -45
	niete.BackgroundColor3 = Color3.fromRGB(255, 240, 200)
	niete.BorderSizePixel = 0
	niete.ZIndex = 10
	niete.Parent = raute
	UiStil.ecken(niete, 2)
	return b
end

-- Legt um ein Element (Fenster, Tafel, Karte) den verzierten Rahmen:
--   außen eine dunkle Eisenkante, dann der Bronzerand, innen eine feine Goldlinie,
--   in den Ecken Beschläge. optionen.ecken = false lässt die Beschläge weg,
--   optionen.beschlag = Größe der Beschläge (Standard 28), optionen.farbe = Farbe des Hauptrands.
function UiStil.zierrahmen(element, optionen)
	optionen = optionen or {}
	local radius = optionen.radius or 6
	UiStil.rahmen(element, optionen.farbe or BRONZE, optionen.dicke or 2)

	local aussen = Instance.new("Frame")
	aussen.Name = "Aussenkante"
	aussen.AnchorPoint = Vector2.new(0.5, 0.5)
	aussen.Position = UDim2.fromScale(0.5, 0.5)
	aussen.Size = UDim2.new(1, 6, 1, 6)
	aussen.BackgroundTransparency = 1
	aussen.Active = false
	aussen.Parent = element
	UiStil.ecken(aussen, radius + 3)
	local aussenStrich = Instance.new("UIStroke")
	aussenStrich.Color = EISEN_DUNKEL
	aussenStrich.Thickness = 2
	aussenStrich.Parent = aussen

	local innen = Instance.new("Frame")
	innen.Name = "Innenlinie"
	innen.AnchorPoint = Vector2.new(0.5, 0.5)
	innen.Position = UDim2.fromScale(0.5, 0.5)
	innen.Size = UDim2.new(1, -8, 1, -8)
	innen.BackgroundTransparency = 1
	innen.Active = false
	innen.Parent = element
	UiStil.ecken(innen, math.max(0, radius - 3))
	local innenStrich = Instance.new("UIStroke")
	innenStrich.Color = GOLD
	innenStrich.Thickness = 1
	innenStrich.Transparency = 0.6
	innenStrich.Parent = innen

	if optionen.ecken ~= false then
		for _, ecke in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
			eckbeschlag(element, ecke, optionen.beschlag)
		end
	end
	return element
end

-- Älterer Name: macht dasselbe und legt zusätzlich einen Metall-Verlauf auf den Hintergrund
function UiStil.verzieren(element)
	local verlauf = Instance.new("UIGradient")
	verlauf.Name = "Metall"
	verlauf.Rotation = 90
	verlauf.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 220)),
		ColorSequenceKeypoint.new(0.12, Color3.fromRGB(215, 205, 195)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 132, 126)),
	})
	verlauf.Parent = element
	return UiStil.zierrahmen(element)
end

-- Waagerechte Trennlinie mit einer Raute in der Mitte (und kleinen Punkten daneben)
function UiStil.trenner(eltern, y, breite)
	local linie = Instance.new("Frame")
	linie.Name = "Trenner"
	linie.AnchorPoint = Vector2.new(0.5, 0.5)
	linie.Position = UDim2.new(0.5, 0, 0, y)
	linie.Size = UDim2.new(breite or 0.7, 0, 0, 1)
	linie.BackgroundColor3 = GOLD
	linie.BorderSizePixel = 0
	linie.Parent = eltern
	local ausblenden = Instance.new("UIGradient")
	ausblenden.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	ausblenden.Parent = linie
	UiStil.raute(linie, 7, GOLD)
	for _, x in { -14, 14 } do
		local punkt = UiStil.raute(linie, 3, GOLD_HELL, UDim2.new(0.5, x, 0.5, 0))
		punkt:FindFirstChildOfClass("UIStroke"):Destroy()
	end
	return linie
end

-- Titelband oben in einem Fenster: dunkles Band, Titel in gesperrten Großbuchstaben,
-- links und rechts auslaufende Goldlinien mit Rauten. Gibt (band, titelText) zurück.
function UiStil.kopfleiste(element, titel, hoehe)
	hoehe = hoehe or 46
	local band = Instance.new("Frame")
	band.Name = "Kopfleiste"
	band.Position = UDim2.fromOffset(5, 5)
	band.Size = UDim2.new(1, -10, 0, hoehe)
	band.BackgroundColor3 = Color3.fromRGB(36, 27, 18)
	band.BorderSizePixel = 0
	band.Parent = element
	UiStil.ecken(band, 5)
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 90
	verlauf.Color = ColorSequence.new(Color3.fromRGB(255, 235, 200), Color3.fromRGB(70, 60, 50))
	verlauf.Parent = band
	UiStil.trenner(band, hoehe, 0.96)

	local reihe = Instance.new("Frame")
	reihe.Name = "Titelreihe"
	reihe.Size = UDim2.fromScale(1, 1)
	reihe.BackgroundTransparency = 1
	reihe.Parent = band
	local liste = Instance.new("UIListLayout")
	liste.FillDirection = Enum.FillDirection.Horizontal
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center
	liste.VerticalAlignment = Enum.VerticalAlignment.Center
	liste.Padding = UDim.new(0, 10)
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Parent = reihe

	local linieL = auslaufendeLinie(reihe, 90, 2, GOLD, "links")
	linieL.LayoutOrder = 1
	local rauteL = UiStil.raute(reihe, 8, GOLD)
	rauteL.LayoutOrder = 2
	local text = UiStil.text(reihe, {
		Name = "Titel",
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Font = UiStil.Schrift.Titel,
		TextSize = math.floor(hoehe * 0.58),
		TextColor3 = GOLD_HELL,
		TextWrapped = false,
		TextStrokeTransparency = 0.5,
		TextStrokeColor3 = Color3.fromRGB(20, 10, 0),
		Text = UiStil.gesperrt(titel),
		LayoutOrder = 3,
	})
	local rauteR = UiStil.raute(reihe, 8, GOLD)
	rauteR.LayoutOrder = 4
	local linieR = auslaufendeLinie(reihe, 90, 2, GOLD, "rechts")
	linieR.LayoutOrder = 5
	return band, text
end

-- Eine vertiefte, dunkle Fläche (für Listen, Raster, Wertetabellen).
-- Oben liegt ein kleiner Schatten, als wäre die Fläche ins Metall eingelassen.
function UiStil.einsatz(element, radius)
	element.BackgroundColor3 = Color3.fromRGB(11, 10, 9)
	element.BackgroundTransparency = 0.05
	element.BorderSizePixel = 0
	UiStil.ecken(element, radius or 5)
	local rand = UiStil.rahmen(element, BRONZE_DUNKEL, 1)
	if element:IsA("ScrollingFrame") then
		-- In Listen würde der Schatten wie ein Eintrag einsortiert, deshalb dort ohne
		element.ScrollBarImageColor3 = BRONZE
		return element, rand
	end
	local schatten = Instance.new("Frame")
	schatten.Name = "Schatten"
	schatten.Size = UDim2.new(1, 0, 0, 14)
	schatten.BackgroundColor3 = Color3.new(0, 0, 0)
	schatten.BorderSizePixel = 0
	schatten.Active = false
	schatten.ZIndex = 0
	schatten.Parent = element
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 90
	verlauf.Transparency = NumberSequence.new(0.45, 1)
	verlauf.Parent = schatten
	return element, rand
end

---------------------------------------------------------------------
-- KNÖPFE
---------------------------------------------------------------------

-- Ein Knopf wie eine Metallplatte: oben heller, unten dunkler, mit einer hellen Oberkante.
-- Maus drüber = Rand glüht golden. Klicken = Knopf drückt sich kurz ein (und klickt leise).
-- beiKlick wird beim Klicken aufgerufen. eigenschaften überschreibt Standardwerte.
function UiStil.knopf(eltern, text, beiKlick, eigenschaften)
	local k = Instance.new("TextButton")
	k.BackgroundColor3 = F.Knopf
	k.Font = UiStil.Schrift.Fett
	k.TextSize = 15
	k.TextColor3 = F.Text
	k.TextStrokeColor3 = Color3.new(0, 0, 0)
	k.TextStrokeTransparency = 0.6
	k.Text = text
	k.AutoButtonColor = true
	for name, wert in eigenschaften or {} do
		k[name] = wert
	end
	k.Parent = eltern
	UiStil.ecken(k, 4)

	local verlauf = Instance.new("UIGradient")
	verlauf.Name = "Metall"
	verlauf.Rotation = 90
	verlauf.Color = ColorSequence.new(Color3.fromRGB(255, 240, 220), Color3.fromRGB(150, 136, 122))
	verlauf.Parent = k

	-- feine helle Oberkante: Licht fällt von oben auf das Metall
	local kante = Instance.new("Frame")
	kante.Name = "Oberkante"
	kante.Position = UDim2.fromOffset(4, 1)
	kante.Size = UDim2.new(1, -8, 0, 1)
	kante.BackgroundColor3 = GOLD_HELL
	kante.BackgroundTransparency = 0.7
	kante.BorderSizePixel = 0
	kante.Active = false
	kante.Parent = k

	local rand = UiStil.rahmen(k, Color3.fromRGB(78, 58, 36), 1)
	local druck = Instance.new("UIScale")
	druck.Name = "Druck"
	druck.Parent = k

	k.MouseEnter:Connect(function()
		TweenService:Create(rand, TweenInfo.new(0.12), { Color = GOLD_HELL }):Play()
		TweenService:Create(kante, TweenInfo.new(0.12), { BackgroundTransparency = 0.35 }):Play()
	end)
	k.MouseLeave:Connect(function()
		TweenService:Create(rand, TweenInfo.new(0.2), { Color = k:GetAttribute("RandFarbe") or BRONZE_DUNKEL }):Play()
		TweenService:Create(kante, TweenInfo.new(0.2), { BackgroundTransparency = 0.7 }):Play()
		druck.Scale = 1
	end)
	k.MouseButton1Down:Connect(function()
		druck.Scale = 0.95
	end)
	k.MouseButton1Up:Connect(function()
		TweenService:Create(druck, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	k.Activated:Connect(function()
		UiStil.klang("Klick")
		if beiKlick then
			beiKlick()
		end
	end)
	return k
end

---------------------------------------------------------------------
-- FENSTER
---------------------------------------------------------------------

-- Ein großes Fenster mit Kopfleiste, Zierrahmen und Schließen-Raute.
-- seite: "mitte" (Standard), "links" oder "rechts" (Panel am Bildschirmrand, wie in Action-RPGs).
-- Gibt (fenster, inhalt) zurück: In "inhalt" kommt alles hinein.
-- Das Fenster verkleinert sich selbst, wenn der Bildschirm zu klein ist (UIScale "Skala").
local KOPF = 46
function UiStil.fenster(gui, titel, breite, hoehe, seite)
	seite = seite or "mitte"
	local gesamtHoehe = hoehe + 12 -- Platz für die höhere Kopfleiste, der Inhalt bleibt gleich groß

	local fenster = Instance.new("Frame")
	fenster.Name = titel
	if seite == "links" then
		fenster.AnchorPoint = Vector2.new(0, 0.5)
		fenster.Position = UDim2.new(0, 24, 0.46, 0)
	elseif seite == "rechts" then
		fenster.AnchorPoint = Vector2.new(1, 0.5)
		fenster.Position = UDim2.new(1, -24, 0.46, 0)
	else
		fenster.AnchorPoint = Vector2.new(0.5, 0.5)
		fenster.Position = UDim2.fromScale(0.5, 0.5)
	end
	local grundPosition = fenster.Position
	fenster.Size = UDim2.fromOffset(breite, gesamtHoehe)
	fenster.BackgroundColor3 = F.Hintergrund
	fenster.BackgroundTransparency = 0.02
	fenster.Visible = false
	fenster:SetAttribute("Fenster", true) -- so erkennt die Kamera: Maus freigeben, solange es offen ist
	fenster:SetAttribute("Seite", seite)
	fenster.Parent = gui
	UiStil.ecken(fenster, 6)
	UiStil.verzieren(fenster)

	-- Warmer Schein von oben, als hinge eine Laterne über dem Fenster
	local schein = Instance.new("Frame")
	schein.Name = "Schein"
	schein.Size = UDim2.new(1, 0, 0, 160)
	schein.BackgroundColor3 = Color3.fromRGB(120, 70, 30)
	schein.BorderSizePixel = 0
	schein.Active = false
	schein.Parent = fenster
	UiStil.ecken(schein, 6)
	local scheinVerlauf = Instance.new("UIGradient")
	scheinVerlauf.Rotation = 90
	scheinVerlauf.Transparency = NumberSequence.new(0.82, 1)
	scheinVerlauf.Parent = schein

	UiStil.kopfleiste(fenster, titel, KOPF)

	-- Schließen-Knopf: eine Raute mit X, rechts in der Kopfleiste
	local zu = Instance.new("TextButton")
	zu.Name = "Schliessen"
	zu.AnchorPoint = Vector2.new(0.5, 0.5)
	zu.Position = UDim2.new(1, -30, 0, 5 + KOPF / 2)
	zu.Size = UDim2.fromOffset(24, 24)
	zu.Rotation = 45
	zu.Text = ""
	zu.AutoButtonColor = false
	zu.BackgroundColor3 = Color3.fromRGB(70, 22, 18)
	zu.ZIndex = 12
	zu.Parent = fenster
	local zuRand = Instance.new("UIStroke")
	zuRand.Color = GOLD
	zuRand.Thickness = 1.5
	zuRand.Parent = zu
	UiStil.text(zu, {
		Size = UDim2.fromScale(1, 1),
		Rotation = -45,
		Font = UiStil.Schrift.Fett,
		TextSize = 14,
		TextColor3 = GOLD_HELL,
		Text = "X",
		ZIndex = 13,
	})
	zu.MouseEnter:Connect(function()
		zu.BackgroundColor3 = Color3.fromRGB(130, 40, 30)
		zuRand.Color = GOLD_HELL
	end)
	zu.MouseLeave:Connect(function()
		zu.BackgroundColor3 = Color3.fromRGB(70, 22, 18)
		zuRand.Color = GOLD
	end)
	zu.Activated:Connect(function()
		UiStil.klang("Klick")
		fenster.Visible = false
	end)

	-- Passende Größe für den Bildschirm. Seitenfenster lassen unten Platz für die Kugeln.
	local skala = Instance.new("UIScale")
	skala.Name = "Skala"
	skala.Parent = fenster
	local passend = 1
	local function anpassen()
		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		local bild = kamera.ViewportSize
		local randUnten = if seite == "mitte" then 60 else 230
		passend = math.clamp(math.min((bild.X - 48) / breite, (bild.Y - randUnten) / gesamtHoehe), 0.5, 1)
		if fenster.Visible then
			skala.Scale = passend
		end
	end
	if RunService:IsClient() and workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(anpassen)
	end
	anpassen()

	-- Aufgeh-Animation: Mitte "ploppt" leicht auf, Seitenfenster gleiten vom Rand herein
	fenster:GetPropertyChangedSignal("Visible"):Connect(function()
		if fenster.Visible then
			anpassen()
			skala.Scale = passend * 0.96
			TweenService:Create(skala, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = passend }):Play()
			if seite ~= "mitte" then
				local weg = if seite == "links" then -40 else 40
				fenster.Position = grundPosition + UDim2.fromOffset(weg, 0)
				TweenService:Create(fenster, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = grundPosition }):Play()
			end
			UiStil.klang("Oeffnen")
		end
	end)

	local inhalt = Instance.new("Frame")
	inhalt.Name = "Inhalt"
	inhalt.Position = UDim2.fromOffset(12, 60)
	inhalt.Size = UDim2.new(1, -24, 1, -72)
	inhalt.BackgroundTransparency = 1
	inhalt.Parent = fenster
	return fenster, inhalt
end

-- Ist gerade irgendein Fenster offen? (Dann braucht man die Maus, und Skills sind gesperrt.)
-- Ein Fenster ist jedes Element mit dem Attribut "Fenster", das sichtbar ist.
function UiStil.fensterOffen(spieler)
	local playerGui = spieler:FindFirstChild("PlayerGui")
	if not playerGui then
		return false
	end
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, kind in gui:GetChildren() do
				if kind:GetAttribute("Fenster") and kind.Visible then
					return true
				end
			end
		end
	end
	return false
end

-- Schließt alle offenen Fenster (z. B. mit Esc)
function UiStil.alleSchliessen(spieler)
	local playerGui = spieler:FindFirstChild("PlayerGui")
	if not playerGui then
		return false
	end
	local etwas = false
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") then
			for _, kind in gui:GetChildren() do
				if kind:GetAttribute("Fenster") and kind.Visible and not kind:GetAttribute("NichtSchliessen") then
					kind.Visible = false
					etwas = true
				end
			end
		end
	end
	return etwas
end

---------------------------------------------------------------------
-- INFOKASTEN (Tooltip)
---------------------------------------------------------------------

-- Kleiner Infokasten, der an der Maus hängt. Einmal pro Gui bauen, dann benutzen:
--   info.zeigen(text, farbe)        -> nur Text, Rand in "farbe"
--   info.zeigen(text, farbe, kopf)  -> mit Kopfband: "kopf" steht groß in "farbe" oben (z. B. Item-Name)
--   info.verstecken()
function UiStil.infoKasten(gui)
	local kasten = Instance.new("Frame")
	kasten.Name = "InfoKasten"
	kasten.AutomaticSize = Enum.AutomaticSize.Y
	kasten.Size = UDim2.fromOffset(300, 0)
	kasten.BackgroundColor3 = Color3.fromRGB(10, 9, 8)
	kasten.BackgroundTransparency = 0.03
	kasten.Visible = false
	kasten.ZIndex = 50
	kasten.Parent = gui
	UiStil.ecken(kasten, 4)
	local strich = UiStil.rahmen(kasten, F.Rahmen, 1)
	local liste = Instance.new("UIListLayout")
	liste.SortOrder = Enum.SortOrder.LayoutOrder
	liste.Padding = UDim.new(0, 6)
	liste.Parent = kasten
	local polster = Instance.new("UIPadding")
	polster.PaddingBottom = UDim.new(0, 10)
	polster.Parent = kasten

	-- Kopfband (nur sichtbar, wenn ein Kopf mitgegeben wird)
	local kopfBand = Instance.new("Frame")
	kopfBand.Name = "Kopf"
	kopfBand.Size = UDim2.new(1, 0, 0, 0)
	kopfBand.AutomaticSize = Enum.AutomaticSize.Y
	kopfBand.BorderSizePixel = 0
	kopfBand.LayoutOrder = 1
	kopfBand.ZIndex = 51
	kopfBand.Parent = kasten
	UiStil.ecken(kopfBand, 4)
	local kopfVerlauf = Instance.new("UIGradient")
	kopfVerlauf.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 0.15),
		NumberSequenceKeypoint.new(1, 0.6),
	})
	kopfVerlauf.Parent = kopfBand
	local kopfPolster = Instance.new("UIPadding")
	kopfPolster.PaddingTop = UDim.new(0, 7)
	kopfPolster.PaddingBottom = UDim.new(0, 7)
	kopfPolster.PaddingLeft = UDim.new(0, 10)
	kopfPolster.PaddingRight = UDim.new(0, 10)
	kopfPolster.Parent = kopfBand
	local kopfText = UiStil.text(kopfBand, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = UiStil.Schrift.Schild,
		TextSize = 19,
		RichText = true,
		ZIndex = 52,
	})
	local kopfLinie = Instance.new("Frame")
	kopfLinie.AnchorPoint = Vector2.new(0.5, 1)
	kopfLinie.Position = UDim2.new(0.5, 0, 1, 7)
	kopfLinie.Size = UDim2.new(1, 20, 0, 1)
	kopfLinie.BorderSizePixel = 0
	kopfLinie.ZIndex = 52
	kopfLinie.Parent = kopfText

	local text = UiStil.text(kasten, {
		Size = UDim2.new(1, -20, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		RichText = true,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
		ZIndex = 51,
	})
	liste.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- Vier kleine Eckrauten. Sie liegen in einem eigenen Gerüst NEBEN dem Kasten
	-- (sonst würde das UIListLayout sie wie Zeilen untereinander sortieren).
	local gerust = Instance.new("Frame")
	gerust.Name = "InfoKastenEcken"
	gerust.BackgroundTransparency = 1
	gerust.Visible = false
	gerust.ZIndex = 53
	gerust.Parent = gui
	for _, ecke in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(ecke.X, ecke.Y)
		r.Size = UDim2.fromOffset(7, 7)
		r.Rotation = 45
		r.BackgroundColor3 = GOLD
		r.BorderSizePixel = 0
		r.ZIndex = 53
		r.Parent = gerust
	end

	local UserInputService = game:GetService("UserInputService")
	local GuiService = game:GetService("GuiService")
	RunService.RenderStepped:Connect(function()
		if kasten.Visible then
			local maus = UserInputService:GetMouseLocation()
			if not gui.IgnoreGuiInset then
				maus -= GuiService:GetGuiInset() -- obere Roblox-Leiste abziehen
			end
			local groesse = gui.AbsoluteSize
			local x = maus.X + 18
			local y = maus.Y + 4
			if x + kasten.AbsoluteSize.X > groesse.X then
				x = maus.X - kasten.AbsoluteSize.X - 12
			end
			if y + kasten.AbsoluteSize.Y > groesse.Y then
				y = groesse.Y - kasten.AbsoluteSize.Y - 4
			end
			kasten.Position = UDim2.fromOffset(x, y)
			gerust.Position = kasten.Position
			gerust.Size = UDim2.fromOffset(kasten.AbsoluteSize.X, kasten.AbsoluteSize.Y)
		end
	end)
	return {
		zeigen = function(inhalt, farbe, kopf)
			farbe = farbe or F.Rahmen
			-- Beginnt der Text mit einer fetten ersten Zeile ("<b>Name</b>\n…"), wird sie
			-- automatisch zum Kopfband. So sehen alle Infokästen gleich aus.
			if not kopf then
				local erste, rest = string.match(inhalt, "^<b>(.-)</b>\n(.*)$")
				if erste then
					kopf, inhalt = "<b>" .. erste .. "</b>", rest
				end
			end
			strich.Color = farbe
			if kopf then
				kopfBand.Visible = true
				kopfBand.BackgroundColor3 = farbe:Lerp(Color3.new(0, 0, 0), 0.72)
				kopfText.Text = kopf
				kopfText.TextColor3 = farbe:Lerp(Color3.new(1, 1, 1), 0.15)
				kopfLinie.BackgroundColor3 = farbe
				polster.PaddingTop = UDim.new(0, 0)
			else
				kopfBand.Visible = false
				polster.PaddingTop = UDim.new(0, 10)
			end
			text.Text = inhalt
			text.Visible = inhalt ~= ""
			for _, r in gerust:GetChildren() do
				r.BackgroundColor3 = if farbe == F.Rahmen then GOLD else farbe
			end
			kasten.Visible = true
			gerust.Visible = true
		end,
		verstecken = function()
			kasten.Visible = false
			gerust.Visible = false
		end,
	}
end

-- Wandelt eine Color3 in "#rrggbb" für RichText um
function UiStil.hex(farbe)
	return string.format("#%02x%02x%02x", math.floor(farbe.R * 255 + 0.5), math.floor(farbe.G * 255 + 0.5), math.floor(farbe.B * 255 + 0.5))
end

---------------------------------------------------------------------
-- NAMENSSCHILD IN DER 3D-WELT
---------------------------------------------------------------------

-- Ein kleines, fast schwarzes Schild mit dünnem hellem Rand und heller Schrift, das über
-- einem Teil schwebt (Händler, Truhe, Portale, Beute …). Es bleibt auf dem Bildschirm immer
-- gleich groß, egal wie weit man weg ist, und wächst mit der Länge des Textes mit.
-- optionen (alle freiwillig):
--   hoehe = wie viele Studs über dem Teil (Standard 3)
--   farbe = Textfarbe, randFarbe = Randfarbe, groesse = Schriftgröße (Standard 16)
--   gross = true/false: in GROSSBUCHSTABEN (Standard true)
--   name = Name des BillboardGui (Standard "Schild"), maxDistanz (Standard 110)
--   immerVorne = auch durch Wände sichtbar (Standard false)
-- Gibt (billboardGui, textLabel) zurück. Das TextLabel heißt immer "Text".
function UiStil.namensschild(teil, text, optionen)
	optionen = optionen or {}
	local gui = Instance.new("BillboardGui")
	gui.Name = optionen.name or "Schild"
	gui.Size = UDim2.fromOffset(440, 48)
	gui.StudsOffset = Vector3.new(0, optionen.hoehe or 3, 0)
	gui.MaxDistance = optionen.maxDistanz or 110
	gui.AlwaysOnTop = optionen.immerVorne == true
	gui.LightInfluence = 0

	local platte = Instance.new("Frame")
	platte.Name = "Platte"
	platte.AnchorPoint = Vector2.new(0.5, 0.5)
	platte.Position = UDim2.fromScale(0.5, 0.5)
	platte.Size = UDim2.fromOffset(0, 0)
	platte.AutomaticSize = Enum.AutomaticSize.XY
	platte.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
	platte.BackgroundTransparency = 0.15
	platte.BorderSizePixel = 0
	platte.Parent = gui
	local rand = Instance.new("UIStroke")
	rand.Name = "Rand"
	rand.Color = optionen.randFarbe or Color3.fromRGB(120, 110, 95)
	rand.Thickness = 1
	rand.Transparency = 0.1
	rand.Parent = platte
	-- ganz leichter Verlauf: oben eine Spur heller
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 90
	verlauf.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 150))
	verlauf.Parent = platte
	local polster = Instance.new("UIPadding")
	polster.PaddingLeft = UDim.new(0, 9)
	polster.PaddingRight = UDim.new(0, 9)
	polster.PaddingTop = UDim.new(0, 3)
	polster.PaddingBottom = UDim.new(0, 3)
	polster.Parent = platte

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromOffset(0, 0)
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.BackgroundTransparency = 1
	label.Font = UiStil.Schrift.Schild
	label.TextSize = optionen.groesse or 16
	label.TextColor3 = optionen.farbe or Color3.fromRGB(228, 220, 205)
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.6
	label.Text = if optionen.gross == false then text else UiStil.gross(text)
	label.Parent = platte

	gui.Parent = teil
	return gui, label
end

---------------------------------------------------------------------
-- HUD-GRÖSSE
---------------------------------------------------------------------

-- Verkleinert ein HUD-Element auf kleinen Bildschirmen (gemessen an 1600 × 900).
-- Das Element schrumpft um seinen AnchorPoint, Ecken-Elemente bleiben also in der Ecke.
function UiStil.hudSkala(element)
	local skala = Instance.new("UIScale")
	skala.Name = "HudSkala"
	skala.Parent = element
	local function anpassen()
		local kamera = workspace.CurrentCamera
		if kamera then
			local bild = kamera.ViewportSize
			skala.Scale = math.clamp(math.min(bild.X / 1600, bild.Y / 900), 0.62, 1)
		end
	end
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(anpassen)
	end
	anpassen()
	return skala
end

---------------------------------------------------------------------
-- MENÜ (kleine Knöpfe neben den Tränken, links unten; gebaut von Oberflaeche.client.luau)
---------------------------------------------------------------------

-- Legt einen Knopf ins Menü. Steht im Text eine Taste in Klammern,
-- z. B. "Inventar (I)", bekommt der Knopf eine kleine Tasten-Plakette.
-- nurLobby = true: Knopf ist in den Gebieten ausgeblendet (z. B. Händler)
function UiStil.menueKnopf(spieler, text, reihenfolge, beiKlick, nurLobby)
	local playerGui = spieler:WaitForChild("PlayerGui")
	-- "Menue" liegt in der "MenueLeiste" (siehe Oberflaeche.client.luau). Warten, bis es da ist.
	local menue = playerGui:FindFirstChild("Menue", true)
	while not menue do
		task.wait(0.1)
		menue = playerGui:FindFirstChild("Menue", true)
	end
	local name, taste = string.match(text, "^(.-)%s*%((%w)%)$")
	name = name or text

	-- Größe legt das Raster in "Menue" fest (UIGridLayout)
	local k = UiStil.knopf(menue, "", beiKlick, {
		Name = name,
		LayoutOrder = reihenfolge,
		BackgroundColor3 = Color3.fromRGB(34, 27, 21),
	})
	UiStil.rahmen(k, BRONZE, 1)
	local beschriftung = UiStil.text(k, {
		Name = "Beschriftung",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 6, 0.5, 1),
		Size = UDim2.new(1, if taste then -28 else -12, 0, 16),
		Font = UiStil.Schrift.Schild,
		TextScaled = true,
		TextColor3 = GOLD_HELL,
		TextStrokeTransparency = 0.5,
		TextXAlignment = if taste then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		Text = UiStil.gross(name),
	})
	local groesse = Instance.new("UITextSizeConstraint")
	groesse.MaxTextSize = 13
	groesse.Parent = beschriftung
	-- kleine Raute oben in der Mitte als Zierde
	local zier = UiStil.raute(k, 5, GOLD, UDim2.new(0.5, 0, 0, 0))
	zier.ZIndex = 3
	if taste then
		local plakette = Instance.new("Frame")
		plakette.Name = "Taste"
		plakette.AnchorPoint = Vector2.new(1, 0.5)
		plakette.Position = UDim2.new(1, -4, 0.5, 0)
		plakette.Size = UDim2.fromOffset(17, 17)
		plakette.BackgroundColor3 = EISEN_DUNKEL
		plakette.ZIndex = 4
		plakette.Parent = k
		UiStil.ecken(plakette, 3)
		local r = Instance.new("UIStroke")
		r.Color = GOLD
		r.Thickness = 1
		r.Parent = plakette
		UiStil.text(plakette, {
			Size = UDim2.fromScale(1, 1),
			TextSize = 11,
			Font = UiStil.Schrift.Fett,
			TextColor3 = GOLD_HELL,
			Text = taste,
			ZIndex = 5,
		})
	end
	if nurLobby then
		local function zeigen()
			k.Visible = not spieler:GetAttribute("ImLevel")
		end
		spieler:GetAttributeChangedSignal("ImLevel"):Connect(zeigen)
		zeigen()
	end
	return k
end

return UiStil
