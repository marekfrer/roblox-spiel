-- Inventar.client.luau
-- Das Inventar-Fenster (Taste I oder Knopf im Menü). Geht auch in den Gebieten auf.
-- Aufbau von oben nach unten (Panel am rechten Rand):
--   * Reiter: "Ausrüstung", "Charakterwerte" und "Währung" (alle Währungen); rechts der Knopf "Filter (O)"
--   * die Ausrüstungsfigur vor einem dunklen Statuen-Relief:
--       Waffe links (Set I) und rechts (Set II), dazwischen Helm, Amulett, Brust, Ringe,
--       Handschuhe, Gürtel und Stiefel. Über den Waffen die Reiter I / II (oder Taste X).
--   * der Gürtel: Lebens- und Manatrank mit ihren Ladungen, daneben eigene Fächer für die
--     wichtigsten Währungen (Funkenstaub & Co.) mit Stückzahl, ganz rechts das Gold
--   * das Raster mit allen gefundenen Items (12 × 5 Plätze)
--   * unten die Aktionsleiste: Anlegen, Ablegen, Verkaufen …
-- Maus auf einem Feld = Infokasten mit allen Eigenschaften.
-- Schließen: nochmal I, das Kreuz oben rechts oder Esc.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local UiStil = require(ReplicatedStorage.UiStil)
local Waehrung = require(ReplicatedStorage.Waehrung)
local Werte = require(ReplicatedStorage.Werte)
local ItemAnzeige = require(script.Parent:WaitForChild("ItemAnzeige"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "InventarFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = spieler:WaitForChild("PlayerGui")

local BREITE = 600 -- Breite des Inhalts
local SEITE_HOEHE = 684 -- Höhe einer Reiter-Seite (Fensterhöhe 780 minus Kopf und Reiter)
local fenster, inhalt = UiStil.fenster(gui, "INVENTAR", BREITE + 24, 780, "rechts") -- Panel am rechten Rand
local info = UiStil.infoKasten(gui)

-- Kleiner Helfer: ein einfacher Rahmen ohne Hintergrund
local function rahmenOhne(eltern, x, y, b, h, name)
	local r = Instance.new("Frame")
	r.Name = name or "Bereich"
	r.Position = UDim2.fromOffset(x, y)
	r.Size = UDim2.fromOffset(b, h)
	r.BackgroundTransparency = 1
	r.Parent = eltern
	return r
end

---------------------------------------------------------------------
-- REITER oben: "Ausrüstung" und "Charakterwerte"
---------------------------------------------------------------------
local seiten = {} -- name -> Rahmen
local reiterKnoepfe = {}

local function seiteZeigen(name)
	for n, rahmen in seiten do
		rahmen.Visible = (n == name)
	end
	for n, k in reiterKnoepfe do
		local aktiv = (n == name)
		k.knopf.BackgroundColor3 = if aktiv then Color3.fromRGB(52, 40, 28) else Color3.fromRGB(18, 16, 14)
		k.text.TextColor3 = if aktiv then F.GoldHell else F.TextLeise
		k.strich.Color = if aktiv then F.Gold else F.BronzeDunkel
		k.unterlinie.Visible = aktiv
	end
end

for i, r in { { "Ausruestung", "Ausrüstung" }, { "Werte", "Charakterwerte" }, { "Waehrung", "Währung" } } do
	local k = Instance.new("TextButton")
	k.Name = "Reiter" .. r[1]
	k.Text = ""
	k.AutoButtonColor = false
	k.Position = UDim2.fromOffset((i - 1) * 152, 0)
	k.Size = UDim2.fromOffset(146, 28)
	k.Parent = inhalt
	UiStil.ecken(k, 4)
	local strich = UiStil.rahmen(k, F.BronzeDunkel, 1)
	local text = UiStil.text(k, {
		Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Schild, TextSize = 15, Text = UiStil.gross(r[2]),
	})
	-- goldene Linie unter dem aktiven Reiter
	local unterlinie = Instance.new("Frame")
	unterlinie.AnchorPoint = Vector2.new(0.5, 1)
	unterlinie.Position = UDim2.new(0.5, 0, 1, 0)
	unterlinie.Size = UDim2.new(1, -16, 0, 2)
	unterlinie.BackgroundColor3 = F.GoldHell
	unterlinie.BorderSizePixel = 0
	unterlinie.Parent = k
	reiterKnoepfe[r[1]] = { knopf = k, text = text, strich = strich, unterlinie = unterlinie }
	k.Activated:Connect(function()
		UiStil.klang("Klick")
		seiteZeigen(r[1])
	end)
end
-- feine Goldlinie unter der Reiterzeile
local reiterLinie = Instance.new("Frame")
reiterLinie.Position = UDim2.fromOffset(0, 29)
reiterLinie.Size = UDim2.new(1, 0, 0, 1)
reiterLinie.BackgroundColor3 = F.BronzeDunkel
reiterLinie.BorderSizePixel = 0
reiterLinie.Parent = inhalt

local seiteAusruestung = rahmenOhne(inhalt, 0, 36, BREITE, SEITE_HOEHE, "SeiteAusruestung")
seiten.Ausruestung = seiteAusruestung
local seiteWerte = rahmenOhne(inhalt, 0, 36, BREITE, SEITE_HOEHE, "SeiteWerte")
seiten.Werte = seiteWerte
local seiteWaehrung = rahmenOhne(inhalt, 0, 36, BREITE, SEITE_HOEHE, "SeiteWaehrung")
seiten.Waehrung = seiteWaehrung

-- Knopf rechts in der Reiterzeile: öffnet den Beutefilter (Beutefilter.client.luau, Taste O)
local filterKnopf = UiStil.knopf(inhalt, "Filter (O)", function()
	local filterGui = spieler.PlayerGui:FindFirstChild("BeutefilterFenster")
	local oeffnen = filterGui and filterGui:FindFirstChild("BeutefilterOeffnen")
	if oeffnen then
		oeffnen:Fire()
	end
end, { Position = UDim2.fromOffset(BREITE - 104, 0), Size = UDim2.fromOffset(104, 26), TextSize = 13 })
filterKnopf.MouseEnter:Connect(function()
	info.zeigen("Einstellen, welche Beute am Boden angezeigt wird.", nil, "Beutefilter")
end)
filterKnopf.MouseLeave:Connect(function()
	info.verstecken()
end)

---------------------------------------------------------------------
-- REITER "WÄHRUNG": alle Währungen in Gruppen, mit Symbol, Anzahl und Erklärung
---------------------------------------------------------------------
local GRUPPEN_NAMEN = { "Grundwährung", "Seltene Währung", "Essenzen", "Splitter" }
local function waehrungSeite()
	for _, kind in seiteWaehrung:GetChildren() do
		kind:Destroy()
	end
	local beutel = Inventar.material(spieler)
	local y = 4
	for gruppe, titel in GRUPPEN_NAMEN do
		UiStil.text(seiteWaehrung, {
			Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(BREITE - 8, 20), Font = UiStil.Schrift.Schild,
			TextSize = 16, TextColor3 = F.GoldHell, TextXAlignment = Enum.TextXAlignment.Left, Text = UiStil.gross(titel),
		})
		y += 26
		local x = 0
		for _, id in Waehrung.Reihenfolge do
			if Waehrung.Liste[id].Gruppe == gruppe then
				local feld = ItemAnzeige.waehrungFeld(seiteWaehrung, id, beutel[id] or 0, UDim2.fromOffset(70, 70), info)
				feld.Position = UDim2.fromOffset(x, y)
				x += 76
				if x + 70 > BREITE then
					x = 0
					y += 76
				end
			end
		end
		if x > 0 then
			y += 76
		end
		y += 8
	end
	UiStil.text(seiteWaehrung, {
		Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(BREITE - 8, 60), TextSize = 13, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = F.TextLeise,
		Text = "Währung verändert Items. Anwenden am Amboss in der Lobby (F). Maus auf ein Symbol zeigt, was es macht.\n"
			.. "Splitter bekommst du beim Zerlegen: 10 Stück werden von selbst zu einer ganzen Währung.",
	})
end

---------------------------------------------------------------------
-- AUSRÜSTUNGSFIGUR vor einem Statuen-Relief
---------------------------------------------------------------------
local FIGUR_HOEHE = 268
local figurRahmen = Instance.new("Frame")
figurRahmen.Name = "Figur"
figurRahmen.Size = UDim2.fromOffset(BREITE, FIGUR_HOEHE)
figurRahmen.ClipsDescendants = true
figurRahmen.Parent = seiteAusruestung
UiStil.einsatz(figurRahmen)

-- Das Relief liegt in einem eigenen Rahmen ganz hinten, die Plätze kommen darüber.
local relief = Instance.new("Frame")
relief.Name = "Relief"
relief.Size = UDim2.fromScale(1, 1)
relief.BackgroundTransparency = 1
relief.ZIndex = 1
relief.Parent = figurRahmen

local STEIN = Color3.fromRGB(70, 60, 50)
-- Baut ein Stück Stein für das Relief: oben etwas heller (Licht fällt von oben)
local function stein(x, y, b, h, eck, drehung, durchsichtig)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(b, h)
	f.Rotation = drehung or 0
	f.BackgroundColor3 = STEIN
	f.BackgroundTransparency = durchsichtig or 0.62
	f.BorderSizePixel = 0
	f.ZIndex = 1
	f.Parent = relief
	if eck then
		UiStil.ecken(f, eck)
	end
	local v = Instance.new("UIGradient")
	v.Rotation = 90 - (drehung or 0)
	v.Color = ColorSequence.new(Color3.fromRGB(255, 240, 220), Color3.fromRGB(110, 100, 90))
	v.Parent = f
	return f
end

local MITTE = BREITE / 2
-- warmer Schein hinter der Statue
local schein = Instance.new("Frame")
schein.AnchorPoint = Vector2.new(0.5, 0.5)
schein.Position = UDim2.fromOffset(MITTE, 120)
schein.Size = UDim2.fromOffset(420, 420)
schein.BackgroundColor3 = Color3.fromRGB(150, 110, 60)
schein.BackgroundTransparency = 0.86
schein.BorderSizePixel = 0
schein.ZIndex = 1
schein.Parent = relief
UiStil.ecken(schein, 210)
local scheinVerlauf = Instance.new("UIGradient")
scheinVerlauf.Rotation = 90
scheinVerlauf.Transparency = NumberSequence.new(0, 1)
scheinVerlauf.Parent = schein

-- Rundbogen mit zwei Säulen (Nische, in der die Statue steht)
local bogen = Instance.new("Frame")
bogen.AnchorPoint = Vector2.new(0.5, 0)
bogen.Position = UDim2.fromOffset(MITTE, 6)
bogen.Size = UDim2.fromOffset(380, 420)
bogen.BackgroundTransparency = 1
bogen.ZIndex = 1
bogen.Parent = relief
UiStil.ecken(bogen, 190)
local bogenStrich = Instance.new("UIStroke")
bogenStrich.Color = Color3.fromRGB(96, 78, 56)
bogenStrich.Transparency = 0.45
bogenStrich.Thickness = 3
bogenStrich.Parent = bogen
for _, x in { MITTE - 190, MITTE + 190 } do
	stein(x, 190, 16, 200, 2, 0, 0.55) -- Säule
	stein(x, 92, 28, 8, 2, 0, 0.45) -- Kapitell
end

-- Die Statue: eine Wächterin mit ausgebreiteten Flügeln (nur angedeutet, sehr dunkel)
stein(MITTE, 44, 52, 60, 26) -- Kopf
stein(MITTE, 26, 70, 14, 7, 0, 0.7) -- Kopfreif
stein(MITTE, 96, 200, 30, 14) -- Schultern
for _, s in { -1, 1 } do
	-- Flügel: drei lange Federn je Seite, schräg nach oben außen
	for j = 0, 2 do
		stein(MITTE + s * (130 + j * 18), 70 + j * 26, 150 - j * 24, 22, 11, s * (-28 + j * 16), 0.7)
	end
	-- Arme schräg nach unten zu den Handschuhen
	stein(MITTE + s * 90, 150, 28, 110, 12, s * 28)
end
-- Gewand: wird nach unten breiter (Streifen übereinander)
for j = 0, 5 do
	stein(MITTE, 132 + j * 24, 110 + j * 16, 26, 4, 0, 0.6 + j * 0.03)
end

-- Position und Größe jedes Platzes in der Figur { x, y, Breite, Höhe }
local PLATZ_LAGE = {
	Waffe = { 30, 32, 96, 196 },
	Waffe2 = { BREITE - 126, 32, 96, 196 },
	Helm = { MITTE - 36, 8, 72, 72 },
	Amulett = { MITTE + 50, 52, 42, 42 },
	Ruestung = { MITTE - 50, 88, 100, 132 },
	Guertel = { MITTE - 50, 226, 100, 34 },
	Ring1 = { MITTE - 98, 136, 42, 42 },
	Ring2 = { MITTE + 56, 136, 42, 42 },
	Handschuhe = { MITTE - 160, 186, 72, 72 },
	Stiefel = { MITTE + 88, 186, 72, 72 },
}

-- Über jeder Waffe ein Reiter "I" bzw. "II": zeigt das aktive Set, Klick wechselt
local setReiter = {}
for set, platz in { "Waffe", "Waffe2" } do
	local lage = PLATZ_LAGE[platz]
	local k = Instance.new("TextButton")
	k.Name = "Set" .. set
	k.Text = ""
	k.AutoButtonColor = false
	k.Position = UDim2.fromOffset(lage[1] + 18, 8)
	k.Size = UDim2.fromOffset(lage[3] - 36, 20)
	k.ZIndex = 3
	k.Parent = figurRahmen
	UiStil.ecken(k, 3)
	local strich = UiStil.rahmen(k, F.BronzeDunkel, 1)
	local text = UiStil.text(k, {
		Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Titel, TextSize = 14, ZIndex = 4,
		Text = if set == 1 then "I" else "II",
	})
	setReiter[set] = { knopf = k, strich = strich, text = text }
	k.MouseEnter:Connect(function()
		info.zeigen("Zwei Waffen anlegen und im Kampf wechseln.\nNur die Waffe des aktiven Sets zählt.\n"
			.. '<font color="#a0968c">Wechseln: Klick hier oder Taste X</font>', nil, "Waffen-Set " .. (if set == 1 then "I" else "II"))
	end)
	k.MouseLeave:Connect(info.verstecken)
	k.Activated:Connect(function()
		if Inventar.waffenSet(spieler) ~= set then
			UiStil.klang("Klick")
			Remotes.WaffenWechsel:FireServer()
		end
	end)
end

-- Ordner für die Felder (werden bei jedem Aktualisieren neu gebaut)
local felderOrdner = Instance.new("Frame")
felderOrdner.Name = "Felder"
felderOrdner.Size = UDim2.fromScale(1, 1)
felderOrdner.BackgroundTransparency = 1
felderOrdner.ZIndex = 2
felderOrdner.Parent = figurRahmen

---------------------------------------------------------------------
-- GÜRTEL: Tränke, Verbrauchsgüter mit Stückzahl, Gold
---------------------------------------------------------------------
local GUERTEL_Y = FIGUR_HOEHE + 8
local guertel = Instance.new("Frame")
guertel.Name = "Guertel"
guertel.Position = UDim2.fromOffset(0, GUERTEL_Y)
guertel.Size = UDim2.fromOffset(BREITE, 64)
guertel.Parent = seiteAusruestung
UiStil.einsatz(guertel)

-- Lebens- und Manatrank: Fläschchen mit Füllstand, darunter ein Strich pro Ladung
local trankAnzeigen = {}
for i, art in { "Leben", "Mana" } do
	local farbe = if art == "Leben" then Color3.fromRGB(190, 30, 35) else Color3.fromRGB(45, 90, 220)
	local x = 12 + (i - 1) * 46
	local flasche = Instance.new("TextButton")
	flasche.Name = "Trank" .. art
	flasche.Text = ""
	flasche.AutoButtonColor = false
	flasche.Position = UDim2.fromOffset(x, 12)
	flasche.Size = UDim2.fromOffset(32, 36)
	flasche.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
	flasche.Parent = guertel
	UiStil.ecken(flasche, 10)
	UiStil.rahmen(flasche, F.Bronze, 1.5)
	local fuell = Instance.new("Frame")
	fuell.AnchorPoint = Vector2.new(0, 1)
	fuell.Position = UDim2.fromScale(0, 1)
	fuell.Size = UDim2.fromScale(1, 1)
	fuell.BackgroundColor3 = farbe
	fuell.BorderSizePixel = 0
	fuell.Parent = flasche
	UiStil.ecken(fuell, 9)
	local hals = Instance.new("Frame")
	hals.AnchorPoint = Vector2.new(0.5, 1)
	hals.Position = UDim2.new(0.5, 0, 0, 1)
	hals.Size = UDim2.fromOffset(12, 7)
	hals.BackgroundColor3 = Color3.fromRGB(110, 80, 50)
	hals.BorderSizePixel = 0
	hals.Parent = flasche
	local taste = UiStil.text(flasche, {
		Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Fett, TextSize = 13, TextStrokeTransparency = 0.2,
		Text = tostring(i), TextColor3 = F.GoldHell,
	})
	taste.ZIndex = 3
	-- Ladungsstriche unter der Flasche
	local max = Einstellungen.Traenke[art].Max
	local striche = {}
	for j = 1, max do
		local st = Instance.new("Frame")
		st.Position = UDim2.fromOffset(x + (j - 1) * (32 / max), 52)
		st.Size = UDim2.fromOffset(32 / max - 2, 4)
		st.BorderSizePixel = 0
		st.Parent = guertel
		striche[j] = st
	end
	trankAnzeigen[art] = { fuell = fuell, striche = striche, farbe = farbe, max = max }
	flasche.MouseEnter:Connect(function()
		local t = Einstellungen.Traenke[art]
		info.zeigen("Füllt " .. math.floor(t.Heilung * 100) .. " % " .. (if art == "Leben" then "Leben" else "Mana")
			.. " in " .. t.Dauer .. " s auf.\nLadungen: " .. (spieler:GetAttribute("Trank" .. art) or 0) .. " / " .. max
			.. "\nBesiegte Monster füllen die Ladungen wieder auf.\n" .. '<font color="#a0968c">Trinken: Taste ' .. i .. "</font>",
			farbe, (if art == "Leben" then "Lebenstrank" else "Manatrank"))
	end)
	flasche.MouseLeave:Connect(info.verstecken)
end

-- Trennzeichen zwischen Tränken und Verbrauchsgütern
local trennX = 112
local trennlinie = Instance.new("Frame")
trennlinie.Position = UDim2.fromOffset(trennX, 10)
trennlinie.Size = UDim2.fromOffset(1, 44)
trennlinie.BackgroundColor3 = F.BronzeDunkel
trennlinie.BorderSizePixel = 0
trennlinie.Parent = guertel
UiStil.raute(guertel, 7, F.Gold, UDim2.fromOffset(trennX, 32))

-- Verbrauchsgüter: die wichtigsten Währungen je in einem eigenen Fach mit Symbol und Stückzahl
-- (alle Währungen stehen im Reiter "Währung")
local materialFelder = {}
for i, name in Waehrung.Guertel do
	local def = Waehrung.Liste[name]
	local fach = Instance.new("Frame")
	fach.Name = name
	fach.Position = UDim2.fromOffset(trennX + 14 + (i - 1) * 56, 7)
	fach.Size = UDim2.fromOffset(50, 50)
	fach.BackgroundColor3 = Color3.fromRGB(9, 8, 7)
	fach.Parent = guertel
	UiStil.ecken(fach, 4)
	local strich = UiStil.rahmen(fach, def.Farbe:Lerp(Color3.new(0, 0, 0), 0.45), 1)
	-- eigenes Symbol der Währung (Waehrung.symbol)
	local symbol = Waehrung.symbol(fach, name, UDim2.fromOffset(28, 28))
	symbol.Position = UDim2.new(0.5, 0, 0.5, -4)
	-- dunkle Scheibe über dem Symbol, wenn man keine hat
	local leer = Instance.new("Frame")
	leer.Size = UDim2.fromScale(1, 1)
	leer.BackgroundColor3 = Color3.new(0, 0, 0)
	leer.BackgroundTransparency = 0.35
	leer.BorderSizePixel = 0
	leer.ZIndex = 3
	leer.Parent = fach
	UiStil.ecken(leer, 4)
	local kurz = UiStil.text(fach, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.new(1, -2, 0, 11),
		TextSize = 9, Font = UiStil.Schrift.Schild, TextColor3 = F.TextLeise, Text = UiStil.gross(def.Kurz),
		TextScaled = true, ZIndex = 4,
	})
	local anzahl = UiStil.text(fach, {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 1), Size = UDim2.fromOffset(30, 14),
		TextSize = 13, Font = UiStil.Schrift.Fett, TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.2, ZIndex = 4,
	})
	materialFelder[name] = { fach = fach, leer = leer, kurz = kurz, anzahl = anzahl, strich = strich, farbe = def.Farbe }
	fach.MouseEnter:Connect(function()
		info.zeigen(def.Text .. "\n<font color=\"#a0968c\">Anwenden am Amboss in der Lobby. Alle Währungen: Reiter „Währung“.</font>", def.Farbe, def.Name)
	end)
	fach.MouseLeave:Connect(info.verstecken)
end

-- Gold ganz rechts im Gürtel
local goldX = trennX + 14 + #Waehrung.Guertel * 56 + 8
UiStil.text(guertel, {
	Position = UDim2.fromOffset(goldX, 10), Size = UDim2.fromOffset(BREITE - goldX - 12, 16),
	Font = UiStil.Schrift.Schild, TextSize = 13, TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Right,
	Text = UiStil.gesperrt("Gold"),
})
local goldText = UiStil.text(guertel, {
	Position = UDim2.fromOffset(goldX, 26), Size = UDim2.fromOffset(BREITE - goldX - 12, 26),
	Font = UiStil.Schrift.Titel, TextSize = 24, TextColor3 = F.GoldHell, TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.5,
})

---------------------------------------------------------------------
-- RASTER mit allen Items
---------------------------------------------------------------------
local SPALTEN, ZEILEN, ZELLE = 12, 5, 47
local RASTER_Y = GUERTEL_Y + 64 + 8

local belegtText = UiStil.text(seiteAusruestung, {
	Position = UDim2.fromOffset(2, RASTER_Y), Size = UDim2.fromOffset(BREITE - 4, 18),
	Font = UiStil.Schrift.Schild, TextSize = 15, TextColor3 = F.Titel, TextXAlignment = Enum.TextXAlignment.Left,
})

local gitter = Instance.new("Frame")
gitter.Name = "Raster"
gitter.Position = UDim2.fromOffset(0, RASTER_Y + 20)
gitter.Size = UDim2.fromOffset(SPALTEN * (ZELLE + 3), ZEILEN * (ZELLE + 3))
gitter.BackgroundTransparency = 1
gitter.Parent = seiteAusruestung

---------------------------------------------------------------------
-- AKTIONSLEISTE unten: das ausgewählte Item und passende Knöpfe
---------------------------------------------------------------------
local AKTION_Y = RASTER_Y + 20 + ZEILEN * (ZELLE + 3) + 4
local aktion = Instance.new("Frame")
aktion.Name = "Aktion"
aktion.Position = UDim2.fromOffset(0, AKTION_Y)
aktion.Size = UDim2.fromOffset(BREITE, SEITE_HOEHE - AKTION_Y)
aktion.Parent = seiteAusruestung
UiStil.einsatz(aktion)
local aktionName = UiStil.text(aktion, {
	Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(250, 22),
	Font = UiStil.Schrift.Schild, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = F.TextLeise,
})
local aktionHinweis = UiStil.text(aktion, {
	Position = UDim2.fromOffset(10, 26), Size = UDim2.fromOffset(250, 28),
	TextSize = 11, TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
})
local knopfZeile = Instance.new("Frame")
knopfZeile.AnchorPoint = Vector2.new(1, 0.5)
knopfZeile.Position = UDim2.new(1, -8, 0.5, 0)
knopfZeile.Size = UDim2.new(1, -280, 0, 30)
knopfZeile.BackgroundTransparency = 1
knopfZeile.Parent = aktion
local knopfListe = Instance.new("UIListLayout")
knopfListe.FillDirection = Enum.FillDirection.Horizontal
knopfListe.HorizontalAlignment = Enum.HorizontalAlignment.Right
knopfListe.VerticalAlignment = Enum.VerticalAlignment.Center
knopfListe.Padding = UDim.new(0, 6)
knopfListe.Parent = knopfZeile

local ausgewaehlt = nil -- Id des ausgewählten Items

local function knopf(text, farbe, beiKlick)
	UiStil.knopf(knopfZeile, text, beiKlick, {
		Size = UDim2.fromOffset(math.max(70, utf8.len(text) * 7 + 18), 28), BackgroundColor3 = farbe, TextSize = 12,
	})
end

---------------------------------------------------------------------
-- SEITE "CHARAKTERWERTE"
---------------------------------------------------------------------
local werteRahmen = Instance.new("ScrollingFrame")
werteRahmen.Size = UDim2.fromScale(1, 1)
werteRahmen.ScrollBarThickness = 4
werteRahmen.AutomaticCanvasSize = Enum.AutomaticSize.Y
werteRahmen.CanvasSize = UDim2.new()
werteRahmen.Parent = seiteWerte
UiStil.einsatz(werteRahmen)
local werteText = UiStil.text(werteRahmen, {
	Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y, RichText = true, LineHeight = 1.25,
	TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})

---------------------------------------------------------------------
-- AKTUALISIEREN
---------------------------------------------------------------------
local aktualisieren -- (wird unten festgelegt)

local function aktionZeigen()
	for _, kind in knopfZeile:GetChildren() do
		if kind:IsA("GuiButton") then
			kind:Destroy()
		end
	end
	local liste = Inventar.lesen(spieler)
	local item = ausgewaehlt and Inventar.finden(liste, ausgewaehlt)
	if not item then
		ausgewaehlt = nil
		aktionName.Text = "Kein Item ausgewählt"
		aktionName.TextColor3 = F.TextLeise
		aktionHinweis.Text = "Klicke auf ein Item, um es anzulegen oder zu verkaufen."
		return
	end
	aktionName.Text = item.Name
	aktionName.TextColor3 = ItemAnzeige.farbe(item)
	local platz = Inventar.platzVon(spieler, item.Id)
	if platz then
		knopf("Ablegen", F.Knopf, function()
			Remotes.Ausruesten:FireServer("", platz)
		end)
	elseif item.Typ == "Ring" then
		knopf("Ring links", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id, "Ring1")
		end)
		knopf("Ring rechts", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id, "Ring2")
		end)
	elseif item.Typ == "Waffe" then
		knopf("Set I", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id, "Waffe")
		end)
		knopf("Set II", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id, "Waffe2")
		end)
	else
		knopf("Anlegen", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id)
		end)
	end
	if spieler:GetAttribute("ImLevel") then
		aktionHinweis.Text = "Verkaufen, Truhe und Amboss gibt es in der Lobby."
	else
		knopf("Verkaufen (" .. Items.wert(item) .. ")", F.KnopfRot, function()
			Remotes.Verkaufen:FireServer(item.Id)
			ausgewaehlt = nil
		end)
		aktionHinweis.Text = if platz then "Angelegt: " .. (Items.PlatzNamen[platz] or platz) else "Wertvolles in die Truhe, Materialien an den Amboss."
	end
end

local function guertelAktualisieren()
	for art, t in trankAnzeigen do
		local anzahl = spieler:GetAttribute("Trank" .. art) or 0
		t.fuell.Size = UDim2.fromScale(1, math.clamp(anzahl / t.max, 0, 1))
		for j, st in t.striche do
			st.BackgroundColor3 = if j <= anzahl then t.farbe:Lerp(Color3.new(1, 1, 1), 0.25) else Color3.fromRGB(40, 34, 30)
		end
	end
	local material = Inventar.material(spieler)
	for name, m in materialFelder do
		local n = material[name] or 0
		m.anzahl.Text = if n > 0 then tostring(n) else ""
		m.leer.Visible = n <= 0
		m.kurz.TextTransparency = if n > 0 then 0 else 0.5
		m.strich.Color = if n > 0 then m.farbe:Lerp(Color3.new(0, 0, 0), 0.3) else F.BronzeDunkel
	end
	local gold = spieler:FindFirstChild("leaderstats") and spieler.leaderstats:FindFirstChild("Gold")
	goldText.Text = UiStil.gross(tostring(gold and gold.Value or 0))
end

aktualisieren = function()
	if not fenster.Visible then
		return
	end
	waehrungSeite()
	-- AUSRÜSTUNG (beide Waffen-Sets)
	for _, kind in felderOrdner:GetChildren() do
		kind:Destroy()
	end
	local angelegt = Inventar.angelegtAlle(spieler)
	local set = Inventar.waffenSet(spieler)
	for platz, lage in PLATZ_LAGE do
		local item = angelegt[platz]
		local beschriftung = if platz == "Waffe" then "Waffe I" elseif platz == "Waffe2" then "Waffe II" else Items.PlatzNamen[platz]
		local feld = ItemAnzeige.feld(felderOrdner, item, UDim2.fromOffset(lage[3], lage[4]), function(it)
			if it then
				ausgewaehlt = it.Id
				aktionZeigen()
			end
		end, info, beschriftung)
		feld.Position = UDim2.fromOffset(lage[1], lage[2])
		feld.BackgroundTransparency = 0.15 -- das Relief scheint leicht durch
		-- Die Waffe des anderen Sets ist abgedunkelt (sie zählt gerade nicht)
		if (platz == "Waffe" and set == 2) or (platz == "Waffe2" and set == 1) then
			local schleier = Instance.new("Frame")
			schleier.Size = UDim2.fromScale(1, 1)
			schleier.BackgroundColor3 = Color3.new(0, 0, 0)
			schleier.BackgroundTransparency = 0.5
			schleier.BorderSizePixel = 0
			schleier.Active = false
			schleier.ZIndex = 5
			schleier.Parent = feld
			UiStil.ecken(schleier, 3)
		elseif platz == "Waffe" or platz == "Waffe2" then
			-- aktive Waffe: goldener Schein drumherum
			local glanz = Instance.new("Frame")
			glanz.Name = "AktivSchein"
			glanz.AnchorPoint = Vector2.new(0.5, 0.5)
			glanz.Position = UDim2.fromScale(0.5, 0.5)
			glanz.Size = UDim2.new(1, 8, 1, 8)
			glanz.BackgroundTransparency = 1
			glanz.ZIndex = 1
			glanz.Parent = feld
			UiStil.ecken(glanz, 6)
			local s = Instance.new("UIStroke")
			s.Color = F.GoldHell
			s.Transparency = 0.35
			s.Thickness = 2
			s.Parent = glanz
		end
	end
	for i, r in setReiter do
		local aktiv = (i == set)
		r.knopf.BackgroundColor3 = if aktiv then Color3.fromRGB(70, 52, 30) else Color3.fromRGB(16, 14, 12)
		r.strich.Color = if aktiv then F.GoldHell else F.BronzeDunkel
		r.text.TextColor3 = if aktiv then F.GoldHell else F.TextLeise
	end

	-- RASTER
	local liste = ItemAnzeige.sortieren(Inventar.lesen(spieler))
	belegtText.Text = UiStil.gross("Beute") .. "   ·   " .. #liste .. " / " .. Einstellungen.InventarPlaetze .. " Plätze"
		.. (if #liste == 0 then "   ·   Besiege Monster, sie lassen Items fallen!" else "")
	ItemAnzeige.raster(gitter, liste, SPALTEN * ZEILEN, ZELLE, function(item)
		ausgewaehlt = item.Id
		aktionZeigen()
	end, info, function(item)
		return Inventar.istAngelegt(spieler, item.Id)
	end)

	guertelAktualisieren()

	-- WERTE
	local w = Werte.berechnen(spieler)
	local klasse = Werte.klasse(spieler:GetAttribute("Klasse"))
	local function titel(t)
		return '<font color="#e6c88c"><b>' .. UiStil.gross(t) .. "</b></font>"
	end
	local function prozent(x)
		return math.floor(x * 10 + 0.5) / 10 .. " %"
	end
	werteText.Text = table.concat({
		titel((if klasse then klasse.Name else "Ohne Klasse") .. " · Stufe " .. (spieler:GetAttribute("Stufe") or 1)),
		'<font color="#c8463c">Kraft ' .. w.Kraft .. '</font>   <font color="#5abe5a">Gewandtheit ' .. w.Gewandtheit
			.. '</font>   <font color="#5a82e6">Geist ' .. w.Geist .. "</font>",
		"",
		titel("Angriff"),
		"Grundschaden: " .. w.Schaden .. "   (+" .. w.GlutSchaden .. " Glut, +" .. w.FrostSchaden .. " Frost, +" .. w.SturmSchaden .. " Sturm)",
		"Erhöhter Schaden: " .. prozent(w.SchadenProzent) .. "   Nahkampf " .. prozent(w.NahkampfProzent)
			.. "   Geschosse " .. prozent(w.GeschossProzent) .. "   Fläche " .. prozent(w.FlaecheProzent),
		"Kritische Treffer: " .. prozent(w.Krit) .. "   (Schaden +" .. w.KritBonus .. " %)",
		"Angriffstempo: " .. math.floor(w.Angriffstempo * 100 + 0.5) .. " %",
		"Brandchance " .. prozent(w.Brandchance) .. "   Schockchance " .. prozent(w.Schockchance),
		"Lebensraub: " .. prozent(w.Lebensraub),
		"",
		titel("Verteidigung"),
		"Leben: " .. w.Leben .. (if w.LebenReg > 0 then "   (+" .. w.LebenReg .. "/s)" else ""),
		"Schutzschild: " .. w.Schild .. "   Mana: " .. w.Mana .. "   (+" .. w.ManaReg .. "/s)",
		"Rüstung: " .. w.Ruestung .. "   (gegen 50 Schaden: " .. math.floor(Werte.ruestungSchutz(w.Ruestung, 50) * 100) .. " % weniger)",
		"Ausweichen: " .. prozent(w.Ausweichen),
		'Widerstände: <font color="#ff8a2b">Glut ' .. w.ResGlut .. '%</font>  <font color="#7fe3f0">Frost ' .. w.ResFrost
			.. '%</font>  <font color="#bfe3ff">Sturm ' .. w.ResSturm .. "%</font>  (max. " .. Einstellungen.MaxWiderstand .. "%)",
		"Laufgeschwindigkeit: " .. math.floor(w.Tempo / Einstellungen.LaufTempo * 100 + 0.5) .. " %",
	}, "\n")

	aktionZeigen()
end

local function umschalten()
	fenster.Visible = not fenster.Visible
	info.verstecken()
	aktualisieren()
end

UiStil.menueKnopf(spieler, "Inventar (I)", 1, umschalten)
seiteZeigen("Ausruestung")

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if schonBenutzt then
		return
	end
	if eingabe.KeyCode == Enum.KeyCode.I then
		umschalten()
	elseif eingabe.KeyCode == Enum.KeyCode.X then
		-- Waffen-Set wechseln (geht immer, auch ohne offenes Inventar)
		Remotes.WaffenWechsel:FireServer()
	end
end)
fenster:GetPropertyChangedSignal("Visible"):Connect(function()
	if not fenster.Visible then
		info.verstecken()
	end
end)

for _, attribut in { "Inventar", "Ausruestung", "Material", "W_Schaden", "W_Leben", "Stufe", "Klasse", "Passiv", "ImLevel" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
-- Tränke und Gold ändern sich oft: nur den Gürtel neu zeichnen
for _, attribut in { "TrankLeben", "TrankMana" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(function()
		if fenster.Visible then
			guertelAktualisieren()
		end
	end)
end
task.spawn(function()
	local gold = spieler:WaitForChild("leaderstats", 30)
	gold = gold and gold:WaitForChild("Gold", 30)
	if gold then
		gold.Changed:Connect(function()
			if fenster.Visible then
				guertelAktualisieren()
			end
		end)
	end
end)
