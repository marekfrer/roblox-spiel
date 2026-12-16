-- Weltkarte.client.luau
-- Die WELTKARTE: Taste N, Knopf „Weltkarte“ im Menü der Stadt oder [F] am Wegpunkt-Stein.
--   * Oben Reiter für die Akte (spätere Akte sind noch verschlossen)
--   * Eine gemalte Landschaft aus lauter Rechtecken und Kreisen (keine Bilder nötig):
--     Wald, Felder, Moor mit Tümpeln, Felsberge, Lavaspalten, ein Fluss
--   * GRÜNE WEGPUNKTE = Gebiete, die du schon betreten darfst. Klick = dorthin reisen.
--   * ROTE BOSS-ZEICHEN = der Boss des Gebiets (grau mit Goldrand, wenn besiegt)
--   * Gestrichelte goldene Wege verbinden alles; gesperrte Gegenden liegen im Nebel
--   * Die goldene Raute zeigt, wo du gerade bist
-- Gereist wird über das Remote "Reisen" (Server: Gebiete.server.luau). Die Plätze der Gebiete
-- auf der Karte stehen in ReplicatedStorage/Weltkarte.luau.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local UiStil = require(ReplicatedStorage.UiStil)
local Weltkarte = require(ReplicatedStorage.Weltkarte)
local Atlas = require(ReplicatedStorage.Atlas)
local AtlasAnsicht = require(script.Parent:WaitForChild("AtlasAnsicht"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "WeltkarteFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = spieler:WaitForChild("PlayerGui")

local fenster, inhalt = UiStil.fenster(gui, "WELTKARTE", 1120, 730)
local info = UiStil.infoKasten(gui)

local KB, KH = Weltkarte.BREITE, Weltkarte.HOEHE

-- Farben der Karte
local GRUEN = Color3.fromRGB(90, 235, 100) -- freigeschalteter Wegpunkt
local WEG_GOLD = Color3.fromRGB(240, 196, 80)
local WEG_DUNKEL = Color3.fromRGB(95, 85, 62)
local BOSS_ROT = Color3.fromRGB(200, 45, 35)

---------------------------------------------------------------------
-- RAHMEN: Reiter oben, Karte in der Mitte, Hinweis unten
---------------------------------------------------------------------
local reiterLeiste = Instance.new("Frame")
reiterLeiste.Size = UDim2.new(1, 0, 0, 34)
reiterLeiste.BackgroundTransparency = 1
reiterLeiste.Parent = inhalt
local reiterListe = Instance.new("UIListLayout")
reiterListe.FillDirection = Enum.FillDirection.Horizontal
reiterListe.HorizontalAlignment = Enum.HorizontalAlignment.Center
reiterListe.Padding = UDim.new(0, 8)
reiterListe.SortOrder = Enum.SortOrder.LayoutOrder
reiterListe.Parent = reiterLeiste

local karte = Instance.new("Frame")
karte.Name = "Karte"
karte.Position = UDim2.fromOffset(0, 42)
karte.Size = UDim2.fromOffset(KB, KH)
karte.BackgroundColor3 = Color3.fromRGB(26, 36, 24)
karte.ClipsDescendants = true
karte.Parent = inhalt
UiStil.ecken(karte, 4)
UiStil.rahmen(karte, F.BronzeDunkel, 2)
local kartenVerlauf = Instance.new("UIGradient")
kartenVerlauf.Rotation = 35
kartenVerlauf.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(170, 185, 160)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 140, 135)),
})
kartenVerlauf.Parent = karte

UiStil.text(inhalt, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 22),
	TextSize = 12, TextColor3 = F.TextLeise, RichText = true,
	Text = "Klick auf einen <font color=\"#5aeb64\">grünen Wegpunkt</font> = dorthin reisen  ·  Rote Zeichen = Bosse  ·  Taste N oder Esc = schließen",
})

-- Ebenen: Was später gebaut wird, liegt sonst nicht automatisch oben. Darum feste Schichten.
local function ebene(name, z)
	local e = Instance.new("Frame")
	e.Name = name
	e.Size = UDim2.fromScale(1, 1)
	e.BackgroundTransparency = 1
	e.ZIndex = z
	e.Parent = karte
	return e
end

---------------------------------------------------------------------
-- MAL-WERKZEUGE (alles aus einfachen Frames)
---------------------------------------------------------------------

-- Ein runder Fleck (Ellipse)
local function fleck(eltern, x, y, b, h, farbe, durchsichtig, drehung)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(b, h)
	f.Rotation = drehung or 0
	f.BackgroundColor3 = farbe
	f.BackgroundTransparency = durchsichtig or 0
	f.BorderSizePixel = 0
	f.Parent = eltern
	UiStil.ecken(f, math.max(b, h))
	return f
end

-- Ein Rechteck, gedreht
local function rechteck(eltern, x, y, b, h, farbe, durchsichtig, drehung)
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromOffset(x, y)
	r.Size = UDim2.fromOffset(b, h)
	r.Rotation = drehung or 0
	r.BackgroundColor3 = farbe
	r.BackgroundTransparency = durchsichtig or 0
	r.BorderSizePixel = 0
	r.Parent = eltern
	return r
end

-- Eine Linie von a nach b (a, b = Vector2)
local function linie(eltern, a, b, dicke, farbe, durchsichtig)
	local d = b - a
	local mitte = (a + b) / 2
	return rechteck(eltern, mitte.X, mitte.Y, d.Magnitude + 1, dicke, farbe, durchsichtig, math.deg(math.atan2(d.Y, d.X)))
end

-- Ein Felsgipfel: eine Raute mit Licht von oben links (sieht von oben wie ein Berg aus)
local function gipfel(eltern, x, y, groesse, farbe)
	local g = rechteck(eltern, x, y, groesse, groesse, farbe, 0, 45)
	local licht = Instance.new("UIGradient")
	licht.Rotation = 0
	licht.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.48, Color3.fromRGB(205, 205, 205)),
		ColorSequenceKeypoint.new(0.52, Color3.fromRGB(110, 110, 110)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 70, 70)),
	})
	licht.Parent = g
	local rand = Instance.new("UIStroke")
	rand.Color = Color3.fromRGB(20, 20, 22)
	rand.Transparency = 0.4
	rand.Parent = g
	return g
end

-- Punkte auf einem gebogenen Weg von a nach b (biegung = wie weit die Mitte zur Seite ausweicht)
local function bogen(a, b, biegung)
	local mitte = (a + b) / 2
	local d = b - a
	local quer = Vector2.new(-d.Y, d.X).Unit
	local stuetz = mitte + quer * (biegung or 0)
	local punkte = {}
	for i = 0, 30 do
		local t = i / 30
		-- quadratische Bézier-Kurve: weicher Bogen durch die Nähe des Stützpunkts
		table.insert(punkte, a * (1 - t) ^ 2 + stuetz * 2 * (1 - t) * t + b * t ^ 2)
	end
	return punkte
end

-- Gestrichelter Weg entlang von Punkten. Gibt die Striche zurück (zum Umfärben).
local function strichweg(eltern, punkte, abstandVorn, abstandHinten)
	local striche = {}
	local laenge = 0
	local stuecke = {}
	for i = 1, #punkte - 1 do
		local l = (punkte[i + 1] - punkte[i]).Magnitude
		table.insert(stuecke, { punkte[i], punkte[i + 1], laenge, l })
		laenge += l
	end
	local function punktBei(s)
		for _, st in stuecke do
			if s <= st[3] + st[4] then
				local t = (s - st[3]) / math.max(st[4], 0.001)
				return st[1]:Lerp(st[2], t), (st[2] - st[1])
			end
		end
		local letzt = stuecke[#stuecke]
		return letzt[2], letzt[2] - letzt[1]
	end
	local STRICH, LUECKE = 11, 8
	local s = abstandVorn
	while s + STRICH < laenge - abstandHinten do
		local p1 = punktBei(s)
		local p2 = punktBei(s + STRICH)
		local schatten = linie(eltern, p1 + Vector2.new(1, 2), p2 + Vector2.new(1, 2), 5, Color3.new(0, 0, 0), 0.6)
		local strich = linie(eltern, p1, p2, 4, WEG_GOLD, 0)
		table.insert(striche, { strich, schatten })
		s += STRICH + LUECKE
	end
	return striche
end

---------------------------------------------------------------------
-- LANDSCHAFT von Akt I (fester Zufall: sieht jedes Mal gleich aus)
---------------------------------------------------------------------
local landEbene = ebene("Land", 2)
local waldEbene = ebene("Wald", 3)
local wegEbene = ebene("Wege", 5)
local nebelEbene = ebene("Nebel", 6)
local zeichenEbene = ebene("Zeichen", 8)
local schildEbene = ebene("Schilder", 9)

local akt1 = Weltkarte.Akte[1]
local zufall = Random.new(2024)

-- Mitte jeder Gegend (zwischen Wegpunkt und Boss)
local function gegendMitte(g)
	return Vector2.new((g.Wegpunkt.x + g.Boss.x) / 2, (g.Wegpunkt.y + g.Boss.y) / 2)
end

-- Freie Plätze für Bäume: nicht auf Gegenden, Wegen und der Stadt
local belegt = {}
local function belegen(p, r)
	table.insert(belegt, { p, r })
end
local function frei(p)
	for _, b in belegt do
		if (p - b[1]).Magnitude < b[2] then
			return false
		end
	end
	return true
end

local function landschaftBauen()
	-- 1. Grundboden: große weiche Flecken in Moos- und Erdtönen
	for _ = 1, 40 do
		local farbe = Color3.fromRGB(30, 42, 28):Lerp(Color3.fromRGB(58, 56, 36), zufall:NextNumber())
		fleck(landEbene, zufall:NextNumber(0, KB), zufall:NextNumber(0, KH), zufall:NextNumber(120, 260), zufall:NextNumber(80, 180),
			farbe, zufall:NextNumber(0.35, 0.65), zufall:NextNumber(0, 180))
	end

	-- 2. Der Fluss: von oben zwischen Moor und Felsen hindurch nach unten
	local fluss = bogen(Vector2.new(520, -10), Vector2.new(600, KH + 10), 120)
	for i = 1, #fluss - 1 do
		linie(landEbene, fluss[i], fluss[i + 1], 26, Color3.fromRGB(30, 52, 58), 0.15)
		linie(landEbene, fluss[i], fluss[i + 1], 16, Color3.fromRGB(46, 84, 96), 0)
		linie(landEbene, fluss[i] + Vector2.new(-3, 0), fluss[i + 1] + Vector2.new(-3, 0), 3, Color3.fromRGB(120, 170, 180), 0.55)
		belegen(fluss[i], 24)
	end

	-- 3. Felsige Ränder oben und rechts (Gebirge am Kartenrand)
	for x = 0, KB, 34 do
		local y = zufall:NextNumber(-14, 18)
		gipfel(landEbene, x, y, zufall:NextNumber(34, 56), Color3.fromRGB(95, 92, 90))
		belegen(Vector2.new(x, y), 34)
	end
	for y = 40, KH, 36 do
		local x = KB - zufall:NextNumber(-10, 20)
		gipfel(landEbene, x, y, zufall:NextNumber(30, 50), Color3.fromRGB(88, 84, 82))
		belegen(Vector2.new(x, y), 30)
	end

	-- 4. Die Stadt: heller Marmorplatz mit Goldring und kleinem Tempel
	local s = Vector2.new(akt1.Stadt.x, akt1.Stadt.y)
	fleck(landEbene, s.X, s.Y, 150, 120, Color3.fromRGB(150, 138, 110), 0.25)
	local platz = fleck(landEbene, s.X, s.Y - 8, 96, 76, Color3.fromRGB(196, 186, 165), 0)
	UiStil.rahmen(platz, Color3.fromRGB(212, 172, 88), 2)
	rechteck(landEbene, s.X, s.Y - 24, 44, 22, Color3.fromRGB(225, 215, 195), 0) -- Tempel
	gipfel(landEbene, s.X, s.Y - 36, 26, Color3.fromRGB(170, 40, 35)).Size = UDim2.fromOffset(32, 32) -- rotes Dach
	for i = -2, 2 do
		rechteck(landEbene, s.X + i * 9, s.Y - 12, 3, 12, Color3.fromRGB(170, 160, 140), 0) -- Säulen
	end
	belegen(s, 90)

	-- 5. Die Gegenden
	for _, g in akt1.Gebiete do
		local m = gegendMitte(g)
		local wp = Vector2.new(g.Wegpunkt.x, g.Wegpunkt.y)
		local boss = Vector2.new(g.Boss.x, g.Boss.y)
		belegen(wp, 60)
		belegen(boss, 60)
		belegen(m, 75)
		if g.Land == "Felder" then
			fleck(landEbene, m.X, m.Y, 260, 200, Color3.fromRGB(78, 70, 40), 0.3, 20)
			-- Äcker: gedrehte Rechtecke in Stroh- und Erdfarben, mit dunklem Feldrain
			for _ = 1, 16 do
				local p = m + Vector2.new(zufall:NextNumber(-110, 110), zufall:NextNumber(-80, 80))
				local farbe = ({ Color3.fromRGB(150, 128, 66), Color3.fromRGB(118, 104, 54), Color3.fromRGB(98, 92, 50), Color3.fromRGB(135, 98, 58) })[zufall:NextInteger(1, 4)]
				local acker = rechteck(landEbene, p.X, p.Y, zufall:NextNumber(40, 70), zufall:NextNumber(22, 36), farbe, 0.15, 25 + zufall:NextNumber(-8, 8))
				local rain = Instance.new("UIStroke")
				rain.Color = Color3.fromRGB(50, 42, 26)
				rain.Thickness = 1.5
				rain.Parent = acker
				-- Furchen
				for f = -1, 1 do
					local furche = rechteck(acker, 0, 0, acker.Size.X.Offset - 6, 1, Color3.fromRGB(70, 58, 34), 0.4)
					furche.AnchorPoint = Vector2.new(0.5, 0.5)
					furche.Position = UDim2.new(0.5, 0, 0.5, f * 7)
				end
			end
		elseif g.Land == "Moor" then
			fleck(landEbene, m.X, m.Y, 280, 220, Color3.fromRGB(28, 46, 40), 0.15, -15)
			for _ = 1, 12 do
				local p = m + Vector2.new(zufall:NextNumber(-120, 120), zufall:NextNumber(-90, 90))
				local b = zufall:NextNumber(26, 60)
				fleck(landEbene, p.X, p.Y, b, b * 0.6, Color3.fromRGB(32, 62, 70), 0.05, zufall:NextNumber(0, 180))
				fleck(landEbene, p.X - 4, p.Y - 3, b * 0.5, b * 0.25, Color3.fromRGB(90, 140, 140), 0.6, zufall:NextNumber(0, 180))
			end
			-- Schilf
			for _ = 1, 40 do
				local p = m + Vector2.new(zufall:NextNumber(-130, 130), zufall:NextNumber(-100, 100))
				rechteck(landEbene, p.X, p.Y, 2, zufall:NextNumber(5, 9), Color3.fromRGB(120, 130, 80), 0.2, zufall:NextNumber(-20, 20))
			end
		elseif g.Land == "Hoehle" then
			fleck(landEbene, m.X, m.Y, 280, 230, Color3.fromRGB(56, 56, 62), 0.1, 30)
			-- schroffe Felsgipfel rund um die Gegend
			for i = 1, 22 do
				local w = i / 22 * math.pi * 2
				local r = zufall:NextNumber(85, 135)
				local p = m + Vector2.new(math.cos(w) * r * 1.15, math.sin(w) * r)
				if (p - wp).Magnitude > 50 and (p - boss).Magnitude > 50 then
					gipfel(landEbene, p.X, p.Y, zufall:NextNumber(26, 46), Color3.fromRGB(120, 118, 122))
				end
			end
			-- dunkler Höhleneingang neben dem Wegpunkt
			fleck(landEbene, wp.X + 42, wp.Y + 6, 34, 20, Color3.fromRGB(8, 8, 10), 0.05)
		elseif g.Land == "Glut" then
			fleck(landEbene, m.X, m.Y, 270, 250, Color3.fromRGB(42, 30, 28), 0.05, -25)
			-- Lavaspalten: breiter Schein + heller Kern
			for _ = 1, 10 do
				local a = m + Vector2.new(zufall:NextNumber(-115, 115), zufall:NextNumber(-110, 110))
				local b = a + Vector2.new(zufall:NextNumber(-60, 60), zufall:NextNumber(-60, 60))
				local knick = (a + b) / 2 + Vector2.new(zufall:NextNumber(-15, 15), zufall:NextNumber(-15, 15))
				for _, teil in { { a, knick }, { knick, b } } do
					linie(landEbene, teil[1], teil[2], 9, Color3.fromRGB(255, 90, 20), 0.75)
					linie(landEbene, teil[1], teil[2], 2.5, Color3.fromRGB(255, 190, 70), 0)
				end
			end
			-- dunkle Festung mit glühenden Fenstern beim Boss
			local burg = rechteck(landEbene, boss.X, boss.Y - 46, 56, 30, Color3.fromRGB(28, 22, 22), 0)
			UiStil.rahmen(burg, Color3.fromRGB(90, 40, 30), 1)
			for i = -1, 1 do
				rechteck(burg, 0, 0, 5, 7, Color3.fromRGB(255, 120, 40), 0).Position = UDim2.fromOffset(28 + i * 14, 14)
				rechteck(landEbene, boss.X + i * 22, boss.Y - 66, 10, 14, Color3.fromRGB(28, 22, 22), 0)
			end
		end
	end

	-- 6. Wald: viele Baumkronen von oben, dort wo Platz ist
	for _ = 1, 420 do
		local p = Vector2.new(zufall:NextNumber(0, KB), zufall:NextNumber(0, KH))
		if frei(p) then
			local r = zufall:NextNumber(9, 17)
			local dunkel = Color3.fromRGB(16, 34, 20):Lerp(Color3.fromRGB(34, 56, 30), zufall:NextNumber())
			fleck(waldEbene, p.X + 3, p.Y + 4, r, r, Color3.new(0, 0, 0), 0.6) -- Schatten
			fleck(waldEbene, p.X, p.Y, r, r, dunkel, 0)
			fleck(waldEbene, p.X - r * 0.15, p.Y - r * 0.18, r * 0.55, r * 0.55, dunkel:Lerp(Color3.fromRGB(110, 140, 70), 0.35), 0.2)
			belegen(p, 7)
		end
	end
end
landschaftBauen()

---------------------------------------------------------------------
-- WEGE zwischen Stadt, Wegpunkten und Bossen
---------------------------------------------------------------------
-- Jeder Weg weiß, ab welchem Freischalt-Stand er golden leuchtet
local wege = {} -- { striche, ab = Level-Nummer }
do
	local vorher = Vector2.new(akt1.Stadt.x, akt1.Stadt.y)
	for _, g in akt1.Gebiete do
		local wp = Vector2.new(g.Wegpunkt.x, g.Wegpunkt.y)
		local boss = Vector2.new(g.Boss.x, g.Boss.y)
		table.insert(wege, { striche = strichweg(wegEbene, bogen(vorher, wp, g.Biegung), 30, 28), ab = g.Level })
		table.insert(wege, { striche = strichweg(wegEbene, bogen(wp, boss, -g.Biegung * 0.6), 28, 26), ab = g.Level })
		vorher = boss
	end
end

---------------------------------------------------------------------
-- NEBEL über gesperrten Gegenden
---------------------------------------------------------------------
local nebel = {} -- [Level] = Frame
for _, g in akt1.Gebiete do
	local m = gegendMitte(g)
	local wolke = Instance.new("Frame")
	wolke.Name = "Nebel" .. g.Level
	wolke.Size = UDim2.fromScale(1, 1)
	wolke.BackgroundTransparency = 1
	wolke.Parent = nebelEbene
	local zz = Random.new(g.Level * 17)
	for _ = 1, 9 do
		local p = m + Vector2.new(zz:NextNumber(-110, 110), zz:NextNumber(-90, 90))
		fleck(wolke, p.X, p.Y, zz:NextNumber(150, 230), zz:NextNumber(110, 170), Color3.fromRGB(14, 15, 17), zz:NextNumber(0.25, 0.45), zz:NextNumber(0, 180))
	end
	for _ = 1, 6 do
		local p = m + Vector2.new(zz:NextNumber(-120, 120), zz:NextNumber(-100, 100))
		fleck(wolke, p.X, p.Y, zz:NextNumber(70, 120), zz:NextNumber(30, 50), Color3.fromRGB(70, 72, 78), zz:NextNumber(0.75, 0.85), zz:NextNumber(-20, 20))
	end
	nebel[g.Level] = wolke
end

---------------------------------------------------------------------
-- ZEICHEN: Stadt, Wegpunkte (rund, mit vier Krallen), Bosse (rot, mit Hörnern)
---------------------------------------------------------------------
local zeichen = {} -- Liste aller Zeichen zum Aktualisieren

-- Grundform: Bronzering mit Metallglanz, innen eine Scheibe. Gibt (knopf, scheibe, ring) zurück.
local function medaillon(p, groesse)
	-- Leuchten dahinter
	local schein = fleck(zeichenEbene, p.X, p.Y, groesse + 26, groesse + 26, GRUEN, 0.8)
	local knopf = Instance.new("TextButton")
	knopf.AnchorPoint = Vector2.new(0.5, 0.5)
	knopf.Position = UDim2.fromOffset(p.X, p.Y)
	knopf.Size = UDim2.fromOffset(groesse, groesse)
	knopf.BackgroundColor3 = Color3.fromRGB(120, 92, 52)
	knopf.Text = ""
	knopf.AutoButtonColor = false
	knopf.Parent = zeichenEbene
	UiStil.ecken(knopf, groesse)
	local glanz = Instance.new("UIGradient")
	glanz.Rotation = 60
	glanz.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 235, 190)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170, 140, 100)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 70, 50)),
	})
	glanz.Parent = knopf
	local ring = UiStil.rahmen(knopf, F.Gold, 2)
	-- Vier Krallen, die die Scheibe halten
	for i = 0, 3 do
		local w = math.rad(45 + i * 90)
		local kralle = rechteck(knopf, 0, 0, 5, groesse * 0.36, Color3.fromRGB(210, 175, 110), 0, 45 + i * 90 + 90)
		kralle.Position = UDim2.new(0.5, math.cos(w) * groesse * 0.36, 0.5, math.sin(w) * groesse * 0.36)
		kralle.ZIndex = 3
		UiStil.ecken(kralle, 3)
	end
	local scheibe = fleck(knopf, 0, 0, groesse * 0.62, groesse * 0.62, GRUEN, 0)
	scheibe.Position = UDim2.fromScale(0.5, 0.5)
	scheibe.ZIndex = 2
	local innenGlanz = Instance.new("UIGradient")
	innenGlanz.Rotation = 90
	innenGlanz.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 150))
	innenGlanz.Parent = scheibe
	-- Atmendes Leuchten
	TweenService:Create(schein, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Size = UDim2.fromOffset(groesse + 40, groesse + 40),
	}):Play()
	return knopf, scheibe, ring, schein
end

-- Namensschild unter einem Zeichen: schwarzes Band, Goldschrift, kleine Klammern an den Seiten
local function schild(p, titel, untertitel)
	local band = Instance.new("Frame")
	band.AnchorPoint = Vector2.new(0.5, 0)
	band.Position = UDim2.fromOffset(p.X, p.Y + 30)
	band.Size = UDim2.fromOffset(math.max(120, utf8.len(titel) * 9 + 30), if untertitel then 34 else 22)
	band.BackgroundColor3 = Color3.fromRGB(10, 9, 8)
	band.BackgroundTransparency = 0.12
	band.Parent = schildEbene
	UiStil.rahmen(band, F.BronzeDunkel, 1)
	for _, seite in { 0, 1 } do
		local klammer = Instance.new("Frame")
		klammer.AnchorPoint = Vector2.new(seite, 0.5)
		klammer.Position = UDim2.new(seite, if seite == 0 then -4 else 4, 0.5, 0)
		klammer.Size = UDim2.new(0, 4, 1, 6)
		klammer.BackgroundTransparency = 1
		klammer.Parent = band
		UiStil.rahmen(klammer, F.Gold, 1)
	end
	local name = UiStil.text(band, {
		Size = UDim2.new(1, 0, 0, 22), Font = UiStil.Schrift.Schild, TextSize = 14,
		TextColor3 = F.GoldHell, Text = UiStil.gross(titel),
	})
	local unter
	if untertitel then
		unter = UiStil.text(band, {
			Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14), TextSize = 11,
			TextColor3 = F.TextLeise, Text = untertitel,
		})
	end
	return band, name, unter
end

-- Goldene Raute "Du bist hier", hüpft über dem Zeichen
local hier = UiStil.raute(schildEbene, 16, F.GoldHell, UDim2.fromOffset(0, 0))
hier.Visible = false
local hierText = UiStil.text(hier, {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(90, 16),
	Rotation = -45, TextSize = 11, TextColor3 = F.GoldHell, TextStrokeTransparency = 0.3, Text = "Du bist hier",
})
hierText.Visible = false -- Text an einer gedrehten Raute wäre schief; die Raute allein reicht

local function zeigeHier(p)
	hier.Visible = true
	hier.Position = UDim2.fromOffset(p.X, p.Y - 38)
end
TweenService:Create(hier, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
	Size = UDim2.fromOffset(12, 12),
}):Play()

-- Reisen (der Server prüft noch einmal, ob es erlaubt ist)
local function reisen(nummer)
	Remotes.Reisen:FireServer(nummer)
	UiStil.klang("Klick")
	fenster.Visible = false
end

-- STADT
do
	local p = Vector2.new(akt1.Stadt.x, akt1.Stadt.y)
	local knopf, scheibe, _, schein = medaillon(p + Vector2.new(0, 34), 40)
	scheibe.BackgroundColor3 = Color3.fromRGB(240, 205, 120)
	schein.BackgroundColor3 = Color3.fromRGB(255, 210, 120)
	schild(p + Vector2.new(0, 34), akt1.Stadt.Name, "Stadt")
	knopf.MouseEnter:Connect(function()
		info.zeigen("Die Stadt: Händler, Truhe, Amboss und Passivbaum.\n<font color=\"#5aeb64\">Klicken: in die Stadt reisen</font>", F.Gold, akt1.Stadt.Name)
	end)
	knopf.MouseLeave:Connect(info.verstecken)
	knopf.Activated:Connect(function()
		reisen(0)
	end)
	table.insert(zeichen, { art = "stadt", p = p + Vector2.new(0, 34) })
end

-- WEGPUNKTE UND BOSSE
for _, g in akt1.Gebiete do
	local L = Einstellungen.Level[g.Level]
	if L then
		local wp = Vector2.new(g.Wegpunkt.x, g.Wegpunkt.y)
		local bp = Vector2.new(g.Boss.x, g.Boss.y)

		-- Wegpunkt
		local knopf, scheibe, ring, schein = medaillon(wp, 46)
		local _, schildName, schildUnter = schild(wp, L.Name, "Gebietsstufe " .. L.Stufe)

		-- Boss-Zeichen: dunkelrote Scheibe mit Hörnern und glühenden Augen
		local bossKnopf = Instance.new("TextButton")
		bossKnopf.AnchorPoint = Vector2.new(0.5, 0.5)
		bossKnopf.Position = UDim2.fromOffset(bp.X, bp.Y)
		bossKnopf.Size = UDim2.fromOffset(42, 42)
		bossKnopf.BackgroundColor3 = Color3.fromRGB(90, 18, 14)
		bossKnopf.Text = ""
		bossKnopf.AutoButtonColor = false
		bossKnopf.Parent = zeichenEbene
		UiStil.ecken(bossKnopf, 42)
		local bossRing = UiStil.rahmen(bossKnopf, BOSS_ROT, 3)
		local bossVerlauf = Instance.new("UIGradient")
		bossVerlauf.Rotation = 90
		bossVerlauf.Color = ColorSequence.new(Color3.fromRGB(255, 200, 190), Color3.fromRGB(120, 90, 90))
		bossVerlauf.Parent = bossKnopf
		local hoerner = {}
		for _, seite in { -1, 1 } do
			local horn = rechteck(bossKnopf, 0, 0, 7, 16, Color3.fromRGB(225, 205, 170), 0, seite * 28)
			horn.Position = UDim2.new(0.5, seite * 12, 0.5, -16)
			horn.ZIndex = 0
			UiStil.ecken(horn, 4)
			table.insert(hoerner, horn)
		end
		local augen = {}
		for _, seite in { -1, 1 } do
			local auge = rechteck(bossKnopf, 0, 0, 8, 4, Color3.fromRGB(255, 200, 60), 0, seite * -18)
			auge.Position = UDim2.new(0.5, seite * 7, 0.5, -2)
			auge.ZIndex = 2
			table.insert(augen, auge)
		end
		local maul = rechteck(bossKnopf, 0, 0, 14, 3, Color3.fromRGB(30, 5, 5), 0)
		maul.Position = UDim2.new(0.5, 0, 0.5, 9)
		maul.ZIndex = 2

		local eintrag = {
			art = "gebiet", g = g, L = L, wp = wp, bp = bp,
			knopf = knopf, scheibe = scheibe, ring = ring, schein = schein, schildName = schildName, schildUnter = schildUnter,
			bossKnopf = bossKnopf, bossRing = bossRing, augen = augen,
		}
		table.insert(zeichen, eintrag)

		local function offen()
			return g.Level <= (spieler:GetAttribute("Freigeschaltet") or 1)
		end
		local function besiegt()
			return g.Level < (spieler:GetAttribute("Freigeschaltet") or 1)
		end
		local function gesperrtText()
			local vorher = Einstellungen.Level[g.Level - 1]
			return "<font color=\"#c8463c\">Gesperrt</font>\nBesiege zuerst den Boss von " .. (if vorher then vorher.Name else "?") .. "."
		end

		knopf.MouseEnter:Connect(function()
			local text = "Gebietsstufe " .. L.Stufe .. "\nBoss: " .. L.Boss.Name
				.. (if besiegt() then "  <font color=\"#e6c88c\">(besiegt)</font>" else "")
			if offen() then
				text ..= "\n<font color=\"#5aeb64\">Klicken: zum Wegpunkt reisen</font>"
			else
				text ..= "\n" .. gesperrtText()
			end
			info.zeigen(text, if offen() then GRUEN else F.Grau, L.Name)
		end)
		knopf.MouseLeave:Connect(info.verstecken)
		knopf.Activated:Connect(function()
			if offen() then
				reisen(g.Level)
			else
				info.zeigen("Dieses Gebiet ist noch gesperrt.", F.Grau, L.Name)
			end
		end)
		bossKnopf.MouseEnter:Connect(function()
			local text = "Boss von " .. L.Name .. "\n"
				.. (if besiegt() then "<font color=\"#e6c88c\">Besiegt</font> – du kannst ihn jederzeit wieder herausfordern."
					else "Noch nicht besiegt. Besiege ihn, um das nächste Gebiet freizuschalten.")
			if not offen() then
				text ..= "\n" .. gesperrtText()
			end
			info.zeigen(text, BOSS_ROT, L.Boss.Name)
		end)
		bossKnopf.MouseLeave:Connect(info.verstecken)
		bossKnopf.Activated:Connect(function()
			if offen() then
				reisen(g.Level)
			end
		end)
	end
end

---------------------------------------------------------------------
-- VERSCHLOSSENE AKTE: Tafel über der Karte
---------------------------------------------------------------------
local tafel = Instance.new("Frame")
tafel.Size = UDim2.fromScale(1, 1)
tafel.BackgroundColor3 = Color3.fromRGB(10, 9, 8)
tafel.BackgroundTransparency = 0.08
tafel.ZIndex = 20
tafel.Visible = false
tafel.Parent = karte
local tafelTitel = UiStil.text(tafel, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(600, 50),
	Font = UiStil.Schrift.Titel, TextSize = 40, TextColor3 = F.Gold, ZIndex = 21,
})
local tafelText = UiStil.text(tafel, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromOffset(600, 50),
	TextSize = 16, TextColor3 = F.TextLeise, ZIndex = 21,
	Text = "Dieser Teil der Welt liegt noch im Dunkeln.\nEr kommt mit einem späteren Ausbau des Spiels.",
})

-- Der ATLAS (Reiter "Endspiel"), gezeichnet von AtlasAnsicht.luau
local atlasAnsicht = AtlasAnsicht.bauen(karte, info, function()
	fenster.Visible = false
end)

---------------------------------------------------------------------
-- REITER für die Akte
---------------------------------------------------------------------
local reiterKnoepfe = {}
local gewaehlterAkt = 1
local aktualisieren -- unten

for nr, akt in Weltkarte.Akte do
	local k = UiStil.knopf(reiterLeiste, UiStil.gross(akt.Name), function()
		gewaehlterAkt = nr
		aktualisieren()
	end, {
		Size = UDim2.fromOffset(130, 30), LayoutOrder = nr, Font = UiStil.Schrift.Schild, TextSize = 15,
		BackgroundColor3 = Color3.fromRGB(34, 27, 21),
	})
	reiterKnoepfe[nr] = k
end

---------------------------------------------------------------------
-- AKTUALISIEREN: Farben nach Freischalt-Stand, "Du bist hier", Nebel
---------------------------------------------------------------------
function aktualisieren()
	local frei = spieler:GetAttribute("Freigeschaltet") or 1
	local gebiet = spieler:GetAttribute("Gebiet") or 0
	local imLevel = spieler:GetAttribute("ImLevel")

	local endspielOffen = frei >= Atlas.FREI_AB
	for nr, k in reiterKnoepfe do
		local akt = Weltkarte.Akte[nr]
		local an = nr == gewaehlterAkt
		local zu = akt.Gesperrt or (akt.Endspiel and not endspielOffen)
		k.TextColor3 = if zu then F.Grau elseif an then F.GoldHell else F.Text
		UiStil.rahmen(k, if an then F.GoldHell else Color3.fromRGB(78, 58, 36), if an then 2 else 1)
	end
	local akt = Weltkarte.Akte[gewaehlterAkt]
	tafel.Visible = akt.Gesperrt == true or (akt.Endspiel == true and not endspielOffen)
	tafelTitel.Text = UiStil.gesperrt(akt.Name)
	tafelText.Text = if akt.Endspiel then "Der Atlas öffnet sich, wenn du den letzten Boss von Akt I besiegt hast."
		else "Dieser Teil der Welt liegt noch im Dunkeln.\nEr kommt mit einem späteren Ausbau des Spiels."
	atlasAnsicht.zeigen(akt.Endspiel == true and endspielOffen)

	for _, w in wege do
		local an = w.ab <= frei
		for _, s in w.striche do
			s[1].BackgroundColor3 = if an then WEG_GOLD else WEG_DUNKEL
			s[1].BackgroundTransparency = if an then 0 else 0.45
			s[2].Visible = an
		end
	end
	for level, wolke in nebel do
		wolke.Visible = level > frei
	end

	hier.Visible = false
	for _, z in zeichen do
		if z.art == "stadt" then
			if not imLevel then
				zeigeHier(z.p)
			end
		else
			local offen = z.g.Level <= frei
			local besiegt = z.g.Level < frei
			z.scheibe.BackgroundColor3 = if offen then GRUEN else Color3.fromRGB(50, 50, 52)
			z.schein.Visible = offen
			z.ring.Color = if offen then F.Gold else F.Grau
			z.schildName.TextColor3 = if offen then F.GoldHell else F.Grau
			z.schildUnter.Text = if offen then "Gebietsstufe " .. z.L.Stufe else "Gesperrt"
			z.bossKnopf.BackgroundColor3 = if besiegt then Color3.fromRGB(45, 42, 40) elseif offen then Color3.fromRGB(90, 18, 14) else Color3.fromRGB(40, 30, 30)
			z.bossRing.Color = if besiegt then F.Gold elseif offen then BOSS_ROT else Color3.fromRGB(80, 60, 55)
			for _, auge in z.augen do
				auge.BackgroundColor3 = if besiegt then Color3.fromRGB(70, 65, 60) else Color3.fromRGB(255, 200, 60)
			end
			if imLevel and gebiet == z.g.Level and not spieler:GetAttribute("KarteName") then
				zeigeHier(z.wp)
			end
		end
	end
end

---------------------------------------------------------------------
-- ÖFFNEN UND SCHLIESSEN
---------------------------------------------------------------------
local function oeffnen()
	-- Beim Öffnen den Akt zeigen, in dem man gerade ist
	local gebiet = spieler:GetAttribute("Gebiet") or 0
	gewaehlterAkt = if gebiet > 0 then (Weltkarte.finde(gebiet) or 1) else 1
	-- In einer Karte des Endspiels (oder sobald es offen ist und man in der Stadt steht): gleich den Atlas zeigen
	local frei = spieler:GetAttribute("Freigeschaltet") or 1
	if spieler:GetAttribute("KarteName") or (gebiet == 0 and frei >= Atlas.FREI_AB) then
		for nr, akt in Weltkarte.Akte do
			if akt.Endspiel then
				gewaehlterAkt = nr
			end
		end
	end
	fenster.Visible = true
	aktualisieren()
end

local function umschalten()
	if fenster.Visible then
		fenster.Visible = false
	else
		oeffnen()
	end
end

UiStil.menueKnopf(spieler, "Weltkarte (N)", 5, umschalten)

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.N then
		umschalten()
	end
end)

-- Der Wegpunkt-Stein in der Stadt (gebaut von Wegpunkt.server.luau)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "WegpunktPrompt" then
		oeffnen()
	end
end)

fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
for _, attribut in { "Freigeschaltet", "Gebiet", "ImLevel" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(function()
		if fenster.Visible then
			aktualisieren()
		end
	end)
end
