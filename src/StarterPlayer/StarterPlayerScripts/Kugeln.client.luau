-- Kugeln.client.luau
-- Die Anzeige unten am Bildschirm (Aussehen: ideen/ui-masterprompt.md, Teil B):
--   * eine Sockelleiste aus dunklem Metall über die ganze Breite, darin die Erfahrung
--   * links die rote Lebenskugel in einer Bronze-Fassung mit Nieten und Zierkrone. Der Schutzschild liegt als hellblauer Schleier darüber
--     (er fängt Schaden zuerst ab und lädt sich nach 3 Sekunden ohne Treffer wieder auf)
--   * rechts daneben zwei Fläschchen: Lebenstrank (Taste 1) und Manatrank (Taste 2)
--   * rechts die blaue Manakugel
--   * ganz unten die Erfahrungsleiste mit der Charakterstufe
--   * ein roter Rand blitzt auf, wenn man getroffen wird
-- Die normale Roblox-Lebensanzeige wird dafür ausgeblendet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local UiStil = require(ReplicatedStorage.UiStil)
local Werte = require(ReplicatedStorage.Werte)

local spieler = Players.LocalPlayer

-- Roblox-eigene Lebensanzeige und Werkzeugleiste aus (wir haben Kugeln und eigene Leiste).
-- pcall, falls es zu früh ist.
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Kugeln"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = spieler:WaitForChild("PlayerGui")

local F = UiStil.Farben
local GROESSE = 148 -- Durchmesser der Kugeln
local SOCKEL = 30 -- Höhe der Sockelleiste ganz unten
local RAND = 22 -- Abstand der Kugeln vom Bildschirmrand

---------------------------------------------------------------------
-- ZWEI GRUPPEN: links (Lebenskugel + Tränke) und rechts (Manakugel + Skill-Leiste).
-- Jede Gruppe hängt in ihrer Ecke und schrumpft auf kleinen Bildschirmen (UiStil.hudSkala).
-- Leiste.client.luau legt die Skill-Leiste in die Gruppe "Rechts".
---------------------------------------------------------------------
local function gruppe(name, seite)
	local g = Instance.new("Frame")
	g.Name = name
	g.AnchorPoint = Vector2.new(seite, 1)
	g.Position = UDim2.fromScale(seite, 1)
	g.Size = UDim2.fromOffset(GROESSE + 560, GROESSE + 80)
	g.BackgroundTransparency = 1
	g.ZIndex = 2
	g.Parent = gui
	return g, UiStil.hudSkala(g)
end
local links, skala = gruppe("Links", 0)
local rechts = gruppe("Rechts", 1)

---------------------------------------------------------------------
-- SOCKELLEISTE: ein dunkles Metallband über die ganze Breite, auf dem alles steht.
-- Oben eine Goldkante, darin die Erfahrungsleiste und die Stufe, dazu Nieten.
---------------------------------------------------------------------
local sockel = Instance.new("Frame")
sockel.Name = "Sockel"
sockel.AnchorPoint = Vector2.new(0.5, 1)
sockel.Position = UDim2.fromScale(0.5, 1)
sockel.BackgroundColor3 = Color3.fromRGB(22, 19, 17)
sockel.BorderSizePixel = 0
sockel.ZIndex = 1
sockel.Parent = gui
local sockelVerlauf = Instance.new("UIGradient")
sockelVerlauf.Rotation = 90
sockelVerlauf.Color = ColorSequence.new(Color3.fromRGB(255, 235, 210), Color3.fromRGB(90, 85, 80))
sockelVerlauf.Parent = sockel
for i, kante in { { 0, 2, F.Gold }, { 2, 1, F.BronzeDunkel } } do
	local linie = Instance.new("Frame")
	linie.Position = UDim2.fromOffset(0, kante[1])
	linie.Size = UDim2.new(1, 0, 0, kante[2])
	linie.BackgroundColor3 = kante[3]
	linie.BorderSizePixel = 0
	linie.ZIndex = 2
	linie.Parent = sockel
	if i == 1 then
		-- die Goldkante läuft zu den Rändern hin leicht aus
		local v = Instance.new("UIGradient")
		v.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 0.6),
		})
		v.Parent = linie
	end
end
-- Nieten in gleichen Abständen
for i = 1, 15 do
	local niete = Instance.new("Frame")
	niete.AnchorPoint = Vector2.new(0.5, 0.5)
	niete.Position = UDim2.new(i / 16, 0, 1, -5)
	niete.Size = UDim2.fromOffset(4, 4)
	niete.BackgroundColor3 = F.Bronze
	niete.BorderSizePixel = 0
	niete.ZIndex = 2
	niete.Parent = sockel
	UiStil.ecken(niete, 2)
end

-- Erfahrungsleiste im Sockel
local leiste = Instance.new("Frame")
leiste.Name = "Erfahrung"
leiste.AnchorPoint = Vector2.new(0.5, 0)
leiste.BackgroundColor3 = Color3.fromRGB(8, 7, 6)
leiste.BorderSizePixel = 0
leiste.ZIndex = 3
leiste.Parent = sockel
UiStil.rahmen(leiste, F.BronzeDunkel, 1)
local erfahrungsFuellung = Instance.new("Frame")
erfahrungsFuellung.Size = UDim2.fromScale(0, 1)
erfahrungsFuellung.BackgroundColor3 = Color3.fromRGB(205, 165, 70)
erfahrungsFuellung.BorderSizePixel = 0
erfahrungsFuellung.ZIndex = 4
erfahrungsFuellung.Parent = leiste
local erfahrungsGlanz = Instance.new("UIGradient")
erfahrungsGlanz.Rotation = 90
erfahrungsGlanz.Color = ColorSequence.new(Color3.fromRGB(255, 245, 210), Color3.fromRGB(150, 110, 40))
erfahrungsGlanz.Parent = erfahrungsFuellung
-- Striche alle 10 %
for i = 1, 9 do
	local strich = Instance.new("Frame")
	strich.Position = UDim2.fromScale(i / 10, 0)
	strich.Size = UDim2.new(0, 1, 1, 0)
	strich.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	strich.BackgroundTransparency = 0.3
	strich.BorderSizePixel = 0
	strich.ZIndex = 5
	strich.Parent = leiste
end
local stufenText = UiStil.text(sockel, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -1),
	Size = UDim2.new(1, 0, 0, 14),
	Font = UiStil.Schrift.Schild,
	TextSize = 13,
	TextColor3 = F.Gold,
	TextStrokeTransparency = 0.4,
	ZIndex = 5,
})

-- Sockel und Erfahrungsleiste passen sich der HUD-Größe an
local function sockelAnpassen()
	local s = skala.Scale
	sockel.Size = UDim2.new(1, 0, 0, math.floor(SOCKEL * s))
	leiste.Position = UDim2.new(0.5, 0, 0, math.floor(7 * s))
	leiste.Size = UDim2.new(1, -math.floor((GROESSE + RAND * 2 + 20) * 2 * s), 0, math.max(4, math.floor(7 * s)))
	stufenText.TextSize = math.max(10, math.floor(13 * s))
end
skala:GetPropertyChangedSignal("Scale"):Connect(sockelAnpassen)
sockelAnpassen()

---------------------------------------------------------------------
-- KUGELN
---------------------------------------------------------------------
local alleWellen = {} -- alleWellen[füllung] = { Streifen, ... }

-- Baut eine Kugel mit Fassung. Eine "CanvasGroup" schneidet alles Innere rund ab,
-- so wird die Füllung von unten zu einer runden Flüssigkeit.
local function kugelBauen(eltern, seite, farbe)
	local x = if seite == "links" then RAND else -RAND
	local anker = Vector2.new(if seite == "links" then 0 else 1, 1)
	local position = UDim2.new(if seite == "links" then 0 else 1, x, 1, -10)

	-- Dunkler Hintergrund-Ring der Fassung (etwas größer als die Kugel)
	local fassung = Instance.new("Frame")
	fassung.Name = "Fassung"
	fassung.AnchorPoint = anker
	fassung.Position = position + UDim2.fromOffset(if seite == "links" then -7 else 7, 7)
	fassung.Size = UDim2.fromOffset(GROESSE + 14, GROESSE + 14)
	fassung.BackgroundColor3 = Color3.fromRGB(14, 12, 11)
	fassung.Parent = eltern
	UiStil.ecken(fassung, GROESSE)
	local fassungVerlauf = Instance.new("UIGradient")
	fassungVerlauf.Rotation = 90
	fassungVerlauf.Color = ColorSequence.new(Color3.fromRGB(120, 95, 70), Color3.fromRGB(30, 26, 24))
	fassungVerlauf.Parent = fassung
	local fassungRand = Instance.new("UIStroke")
	fassungRand.Color = Color3.fromRGB(10, 8, 7)
	fassungRand.Thickness = 2
	fassungRand.Parent = fassung

	local kugel = Instance.new("CanvasGroup")
	kugel.AnchorPoint = anker
	kugel.Position = position
	kugel.Size = UDim2.fromOffset(GROESSE, GROESSE)
	kugel.BackgroundColor3 = Color3.fromRGB(12, 8, 8)
	kugel.Parent = eltern
	UiStil.ecken(kugel, GROESSE / 2)

	local function fuellungBauen(f, durchsichtig)
		local fuellung = Instance.new("Frame")
		fuellung.AnchorPoint = Vector2.new(0, 1)
		fuellung.Position = UDim2.fromScale(0, 1)
		fuellung.Size = UDim2.fromScale(1, 1)
		fuellung.BackgroundColor3 = f
		fuellung.BackgroundTransparency = durchsichtig or 0
		fuellung.BorderSizePixel = 0
		fuellung.Parent = kugel
		local verlauf = Instance.new("UIGradient")
		verlauf.Rotation = 90
		verlauf.Color = ColorSequence.new(f:Lerp(Color3.new(1, 1, 1), 0.25), f:Lerp(Color3.new(0, 0, 0), 0.5))
		verlauf.Parent = fuellung
		-- Wellen auf der Oberfläche: viele schmale Streifen, deren Höhe sich wie eine Welle
		-- bewegt (siehe "JEDES BILD" unten). Sie ragen oben aus der Füllung heraus.
		local wellen = {}
		local STREIFEN = 24
		for i = 0, STREIFEN - 1 do
			local w = Instance.new("Frame")
			w.AnchorPoint = Vector2.new(0, 1)
			w.Position = UDim2.fromScale(i / STREIFEN, 0)
			w.Size = UDim2.new(1 / STREIFEN, 1, 0, 3)
			w.BackgroundColor3 = f:Lerp(Color3.new(1, 1, 1), 0.15)
			w.BackgroundTransparency = durchsichtig or 0
			w.BorderSizePixel = 0
			w.Parent = fuellung
			table.insert(wellen, w)
		end
		-- Heller Schaum-Strich direkt an der Oberfläche
		local oberflaeche = Instance.new("Frame")
		oberflaeche.Size = UDim2.new(1, 0, 0, 2)
		oberflaeche.BackgroundColor3 = f:Lerp(Color3.new(1, 1, 1), 0.5)
		oberflaeche.BackgroundTransparency = 0.4
		oberflaeche.BorderSizePixel = 0
		oberflaeche.Parent = fuellung
		alleWellen[fuellung] = wellen
		return fuellung
	end
	-- "Geister-Füllung": zeigt kurz, wie viel man gerade verloren hat (hell, sinkt langsam nach)
	local geist = fuellungBauen(Color3.fromRGB(235, 190, 150), 0.35)
	geist.ZIndex = 1
	local fuellung = fuellungBauen(farbe)
	fuellung.ZIndex = 2

	-- Innerer Schatten am Rand: die Kugel wirkt gewölbt wie Glas
	local schatten = Instance.new("Frame")
	schatten.Size = UDim2.fromScale(1, 1)
	schatten.BackgroundColor3 = Color3.new(0, 0, 0)
	schatten.BorderSizePixel = 0
	schatten.ZIndex = 4
	schatten.Parent = kugel
	UiStil.ecken(schatten, GROESSE / 2)
	local schattenVerlauf = Instance.new("UIGradient")
	schattenVerlauf.Rotation = 90
	schattenVerlauf.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.35, 1),
		NumberSequenceKeypoint.new(0.8, 1),
		NumberSequenceKeypoint.new(1, 0.5),
	})
	schattenVerlauf.Parent = schatten

	-- Glanzlicht oben links, damit es wie eine Glaskugel wirkt
	local glanz = Instance.new("Frame")
	glanz.Position = UDim2.fromScale(0.2, 0.09)
	glanz.Size = UDim2.fromScale(0.34, 0.18)
	glanz.Rotation = -20
	glanz.BackgroundColor3 = Color3.new(1, 1, 1)
	glanz.BackgroundTransparency = 0.82
	glanz.BorderSizePixel = 0
	glanz.ZIndex = 5
	glanz.Parent = kugel
	UiStil.ecken(glanz, 30)

	-- Bronze-Ring außen (eigenes Element, damit die CanvasGroup ihn nicht abschneidet)
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = anker
	ring.Position = position
	ring.Size = kugel.Size
	ring.BackgroundTransparency = 1
	ring.Parent = eltern
	UiStil.ecken(ring, GROESSE / 2)
	local ringStrich = UiStil.rahmen(ring, F.Bronze, 4)
	-- feine Goldlinie innen am Ring
	local goldRing = Instance.new("Frame")
	goldRing.AnchorPoint = Vector2.new(0.5, 0.5)
	goldRing.Position = UDim2.fromScale(0.5, 0.5)
	goldRing.Size = UDim2.new(1, -6, 1, -6)
	goldRing.BackgroundTransparency = 1
	goldRing.Parent = ring
	UiStil.ecken(goldRing, GROESSE / 2)
	local goldStrich = Instance.new("UIStroke")
	goldStrich.Color = F.GoldHell
	goldStrich.Thickness = 1
	goldStrich.Transparency = 0.5
	goldStrich.Parent = goldRing

	-- Nieten rundherum (8 Stück) auf dem Ring
	for i = 0, 7 do
		local winkel = i / 8 * math.pi * 2 + math.pi / 8
		local niete = Instance.new("Frame")
		niete.AnchorPoint = Vector2.new(0.5, 0.5)
		niete.Position = UDim2.new(0.5, math.cos(winkel) * (GROESSE / 2 + 1), 0.5, math.sin(winkel) * (GROESSE / 2 + 1))
		niete.Size = UDim2.fromOffset(5, 5)
		niete.BackgroundColor3 = F.GoldHell
		niete.BorderSizePixel = 0
		niete.ZIndex = 3
		niete.Parent = ring
		UiStil.ecken(niete, 3)
	end

	-- Zierkrone oben auf der Kugel: Goldleiste mit großer Raute und zwei kleinen
	local krone = Instance.new("Frame")
	krone.Name = "Krone"
	krone.AnchorPoint = Vector2.new(0.5, 0.5)
	krone.Position = UDim2.new(0.5, 0, 0, -3)
	krone.Size = UDim2.fromOffset(78, 3)
	krone.BackgroundColor3 = F.Gold
	krone.BorderSizePixel = 0
	krone.ZIndex = 3
	krone.Parent = ring
	local kroneVerlauf = Instance.new("UIGradient")
	kroneVerlauf.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	kroneVerlauf.Parent = krone
	local grosseRaute = UiStil.raute(krone, 16, F.Gold)
	grosseRaute.ZIndex = 4
	local innereRaute = UiStil.raute(grosseRaute, 7, if seite == "links" then Color3.fromRGB(190, 30, 30) else Color3.fromRGB(50, 90, 210))
	innereRaute.Rotation = 0
	innereRaute.ZIndex = 5
	for _, dx in { -22, 22 } do
		local r = UiStil.raute(krone, 7, F.Gold, UDim2.new(0.5, dx, 0.5, 0))
		r.ZIndex = 4
	end

	-- Plakette mit den Zahlen über der Kugel
	local plakette = Instance.new("Frame")
	plakette.Name = "Zahlen"
	plakette.AnchorPoint = Vector2.new(0.5, 1)
	plakette.Position = UDim2.new(0.5, 0, 0, -16)
	plakette.Size = UDim2.fromOffset(0, 0)
	plakette.AutomaticSize = Enum.AutomaticSize.XY
	plakette.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
	plakette.BackgroundTransparency = 0.15
	plakette.Parent = ring
	UiStil.ecken(plakette, 3)
	UiStil.rahmen(plakette, F.BronzeDunkel, 1)
	local polster = Instance.new("UIPadding")
	polster.PaddingLeft = UDim.new(0, 8)
	polster.PaddingRight = UDim.new(0, 8)
	polster.PaddingTop = UDim.new(0, 2)
	polster.PaddingBottom = UDim.new(0, 2)
	polster.Parent = plakette
	local zahl = UiStil.text(plakette, {
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Font = UiStil.Schrift.Text,
		TextSize = 13,
		TextWrapped = false,
		TextStrokeTransparency = 0.4,
		RichText = true,
	})
	return {
		kugel = kugel, fuellung = fuellung, geist = geist, geistStand = 1, geistZeit = 0, zahl = zahl,
		ring = ring, ringStrich = ringStrich, fuellungBauen = fuellungBauen,
	}
end

local leben = kugelBauen(links, "links", Color3.fromRGB(165, 18, 22))
local mana = kugelBauen(rechts, "rechts", Color3.fromRGB(30, 65, 185))
mana.geist.Visible = false -- die Geister-Füllung gibt es nur beim Leben
-- Schutzschild: hellblauer, halb durchsichtiger Schleier über dem Leben
local schild = leben.fuellungBauen(Color3.fromRGB(150, 215, 255), 0.45)
schild.ZIndex = 3

---------------------------------------------------------------------
-- TRÄNKE rechts neben der Lebenskugel, in beschlagenen Fassungen
---------------------------------------------------------------------
local traenke = {}
for i, art in { "Leben", "Mana" } do
	local farbe = if art == "Leben" then Color3.fromRGB(200, 30, 35) else Color3.fromRGB(45, 90, 220)
	local x = RAND + GROESSE + 22 + (i - 1) * 50

	-- Fassung: kleine dunkle Nische mit Bronzerand
	local nische = Instance.new("Frame")
	nische.AnchorPoint = Vector2.new(0, 1)
	nische.Position = UDim2.new(0, x - 6, 1, -SOCKEL - 2)
	nische.Size = UDim2.fromOffset(46, 84)
	nische.BackgroundColor3 = Color3.fromRGB(14, 12, 11)
	nische.BackgroundTransparency = 0.1
	nische.Parent = links
	UiStil.ecken(nische, 4)
	UiStil.rahmen(nische, F.BronzeDunkel, 1)

	local flasche = Instance.new("CanvasGroup")
	flasche.AnchorPoint = Vector2.new(0, 1)
	flasche.Position = UDim2.new(0, x, 1, -SOCKEL - 18)
	flasche.Size = UDim2.fromOffset(34, 58)
	flasche.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
	flasche.Parent = links
	UiStil.ecken(flasche, 12)
	local fuell = Instance.new("Frame")
	fuell.AnchorPoint = Vector2.new(0, 1)
	fuell.Position = UDim2.fromScale(0, 1)
	fuell.Size = UDim2.fromScale(1, 1)
	fuell.BackgroundColor3 = farbe
	fuell.BorderSizePixel = 0
	fuell.Parent = flasche
	local verlauf = Instance.new("UIGradient")
	verlauf.Color = ColorSequence.new(farbe:Lerp(Color3.new(0, 0, 0), 0.45), farbe:Lerp(Color3.new(1, 1, 1), 0.2), farbe:Lerp(Color3.new(0, 0, 0), 0.45))
	verlauf.Parent = fuell
	-- Glanzstreifen auf dem Glas
	local glas = Instance.new("Frame")
	glas.Position = UDim2.fromOffset(6, 8)
	glas.Size = UDim2.new(0, 4, 1, -16)
	glas.BackgroundColor3 = Color3.new(1, 1, 1)
	glas.BackgroundTransparency = 0.75
	glas.BorderSizePixel = 0
	glas.ZIndex = 3
	glas.Parent = flasche
	UiStil.ecken(glas, 2)

	local rahmen = Instance.new("Frame")
	rahmen.AnchorPoint = flasche.AnchorPoint
	rahmen.Position = flasche.Position
	rahmen.Size = flasche.Size
	rahmen.BackgroundTransparency = 1
	rahmen.Parent = links
	UiStil.ecken(rahmen, 12)
	local strich = UiStil.rahmen(rahmen, F.Bronze, 2)
	-- Flaschenhals mit Korken
	local hals = Instance.new("Frame")
	hals.AnchorPoint = Vector2.new(0.5, 1)
	hals.Position = UDim2.new(0.5, 0, 0, 2)
	hals.Size = UDim2.fromOffset(14, 9)
	hals.BackgroundColor3 = Color3.fromRGB(110, 80, 50)
	hals.BorderSizePixel = 0
	hals.Parent = rahmen
	UiStil.rahmen(hals, F.BronzeDunkel, 1)
	-- Taste als kleine Plakette unter der Flasche
	local taste = Instance.new("Frame")
	taste.AnchorPoint = Vector2.new(0.5, 0)
	taste.Position = UDim2.new(0.5, 0, 1, 3)
	taste.Size = UDim2.fromOffset(16, 14)
	taste.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
	taste.Parent = rahmen
	UiStil.ecken(taste, 3)
	UiStil.rahmen(taste, F.Gold, 1)
	UiStil.text(taste, {
		Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Fett, TextSize = 10, TextColor3 = F.GoldHell,
		Text = tostring(i),
	})
	local ladungen = UiStil.text(rahmen, {
		Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Fett, TextSize = 15, TextStrokeTransparency = 0.2,
	})
	traenke[art] = { fuell = fuell, strich = strich, ladungen = ladungen, max = Einstellungen.Traenke[art].Max }
end

---------------------------------------------------------------------
-- ROTER RAND BEI TREFFERN
---------------------------------------------------------------------
local trefferRand = Instance.new("Frame")
trefferRand.Size = UDim2.fromScale(1, 1)
trefferRand.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
trefferRand.BackgroundTransparency = 1
trefferRand.BorderSizePixel = 0
trefferRand.ZIndex = -1
trefferRand.Parent = gui
local randVerlauf = Instance.new("UIGradient") -- links und rechts rot, Mitte durchsichtig
randVerlauf.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.2),
	NumberSequenceKeypoint.new(0.2, 1),
	NumberSequenceKeypoint.new(0.8, 1),
	NumberSequenceKeypoint.new(1, 0.2),
})
randVerlauf.Parent = trefferRand

-- Bei wenig Leben pulsiert ein dunkelroter Rand wie ein Herzschlag
local niedrigRand = trefferRand:Clone()
niedrigRand.Name = "WenigLeben"
niedrigRand.BackgroundColor3 = Color3.fromRGB(120, 0, 0)
niedrigRand.Parent = gui

local function trefferBlitz(staerke)
	trefferRand.BackgroundTransparency = 1 - staerke
	TweenService:Create(trefferRand, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
end

local letztesLeben = nil
local function figurBeobachten(figur)
	local humanoid = figur:WaitForChild("Humanoid")
	letztesLeben = humanoid.Health
	humanoid.HealthChanged:Connect(function(neu)
		if letztesLeben and neu < letztesLeben - 0.5 then
			trefferBlitz(0.7)
		end
		letztesLeben = neu
	end)
end
spieler.CharacterAdded:Connect(figurBeobachten)
if spieler.Character then
	task.spawn(figurBeobachten, spieler.Character)
end
-- Auch ein Treffer auf den Schild blitzt (blau statt rot wäre auch schön, aber rot liest man schneller)
local letzterSchild = spieler:GetAttribute("Schild") or 0
spieler:GetAttributeChangedSignal("Schild"):Connect(function()
	local neu = spieler:GetAttribute("Schild") or 0
	if neu < letzterSchild - 0.5 then
		trefferBlitz(0.35)
	end
	letzterSchild = neu
end)

---------------------------------------------------------------------
-- JEDES BILD: Füllstände weich nachziehen
---------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local zeit = os.clock()
	local figur = spieler.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local schildJetzt = spieler:GetAttribute("Schild") or 0
	local schildMax = spieler:GetAttribute("W_Schild") or 0
	if humanoid then
		local anteil = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
		leben.fuellung.Size = leben.fuellung.Size:Lerp(UDim2.fromScale(1, anteil), 0.2)
		-- Geister-Füllung: springt bei Heilung sofort mit, sinkt bei Schaden erst nach 0,5 s langsam nach
		if anteil < (leben.letzterAnteil or anteil) - 0.001 then
			leben.geistZeit = zeit -- neuer Treffer: Wartezeit beginnt von vorne
		end
		leben.letzterAnteil = anteil
		if anteil >= leben.geistStand then
			leben.geistStand = anteil
		elseif zeit - leben.geistZeit > 0.5 then
			leben.geistStand = math.max(anteil, leben.geistStand - 0.6 * (1 / 60))
		end
		leben.geist.Size = UDim2.fromScale(1, leben.geistStand)
		-- Herzschlag bei weniger als 30 % Leben
		if anteil < 0.3 and humanoid.Health > 0 then
			local schlag = math.max(0, math.sin(zeit * 7)) ^ 3
			niedrigRand.BackgroundTransparency = 0.82 - schlag * 0.25
			leben.ringStrich.Color = F.Bronze:Lerp(Color3.fromRGB(220, 40, 30), schlag)
		else
			niedrigRand.BackgroundTransparency = 1
			leben.ringStrich.Color = F.Bronze
		end
		local text = math.ceil(humanoid.Health) .. " / " .. math.floor(humanoid.MaxHealth)
		if schildMax > 0 then
			text = '<font color="#a8dcff">' .. math.floor(schildJetzt) .. "</font>  ·  " .. text
		end
		leben.zahl.Text = text
	end
	schild.Visible = schildMax > 0
	if schildMax > 0 then
		schild.Size = schild.Size:Lerp(UDim2.fromScale(1, math.clamp(schildJetzt / schildMax, 0, 1)), 0.2)
	end

	local manaJetzt = spieler:GetAttribute("Mana") or 0
	local manaMax = spieler:GetAttribute("W_Mana") or 1
	mana.fuellung.Size = mana.fuellung.Size:Lerp(UDim2.fromScale(1, math.clamp(manaJetzt / manaMax, 0, 1)), 0.2)
	mana.zahl.Text = math.floor(manaJetzt) .. " / " .. math.floor(manaMax)

	-- Leichtes Wogen der Flüssigkeit: Verlauf dreht sich ein wenig, Wellen laufen über die Oberfläche
	for _, k in { leben, mana } do
		local verlauf = k.fuellung:FindFirstChildOfClass("UIGradient")
		if verlauf then
			verlauf.Rotation = 90 + math.sin(zeit * 1.5) * 6
		end
	end
	for fuellung, wellen in alleWellen do
		local anzahl = #wellen
		for i, w in wellen do
			local x = i / anzahl
			local hoehe = 3 + math.sin(zeit * 2.2 + x * 9) * 2 + math.sin(zeit * 3.7 - x * 14) * 1.2
			w.Size = UDim2.new(1 / anzahl, 1, 0, math.max(0, hoehe))
		end
		-- Bei ganz voller Kugel keine Wellen über den Rand
		local voll = fuellung.Size.Y.Scale > 0.98
		for _, w in wellen do
			w.Visible = not voll and fuellung.Visible
		end
	end

	-- Tränke
	local server = workspace:GetServerTimeNow()
	for art, t in traenke do
		local anzahl = spieler:GetAttribute("Trank" .. art) or 0
		t.fuell.Size = t.fuell.Size:Lerp(UDim2.fromScale(1, math.clamp(anzahl / t.max, 0, 1)), 0.2)
		t.ladungen.Text = tostring(math.floor(anzahl))
		local wirkt = (spieler:GetAttribute("Trank" .. art .. "Bis") or 0) > server
		t.strich.Color = if wirkt then Color3.fromRGB(255, 230, 150) else F.Bronze
		t.strich.Thickness = if wirkt then 3 else 2
	end

	-- Erfahrung
	local stufe = spieler:GetAttribute("Stufe") or 1
	local erfahrung = spieler:GetAttribute("Erfahrung") or 0
	local noetig = Werte.erfahrungFuer(stufe)
	erfahrungsFuellung.Size = erfahrungsFuellung.Size:Lerp(UDim2.fromScale(math.clamp(erfahrung / noetig, 0, 1), 1), 0.15)
	local punkte = Werte.freiePunkte(spieler)
	stufenText.Text = "STUFE " .. stufe .. "   ·   " .. math.floor(erfahrung / noetig * 100) .. " %"
		.. (if punkte > 0 then "   ·   " .. punkte .. " PASSIVPUNKT" .. (if punkte > 1 then "E" else "") .. " FREI (P)" else "")
end)
