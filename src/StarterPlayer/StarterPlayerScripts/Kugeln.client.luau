-- Kugeln.client.luau
-- Die Anzeige unten am Bildschirm:
--   * links die rote Lebenskugel. Der Schutzschild liegt als hellblauer Schleier darüber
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

local GROESSE = 128
local alleWellen = {} -- alleWellen[füllung] = { Streifen, ... }

-- Baut eine Kugel. Eine "CanvasGroup" schneidet alles Innere rund ab,
-- so wird die Füllung von unten zu einer runden Flüssigkeit.
local function kugelBauen(seite, farbe)
	local position = if seite == "links" then UDim2.new(0, 18, 1, -14) else UDim2.new(1, -18, 1, -14)
	local anker = Vector2.new(if seite == "links" then 0 else 1, 1)

	local kugel = Instance.new("CanvasGroup")
	kugel.AnchorPoint = anker
	kugel.Position = position
	kugel.Size = UDim2.fromOffset(GROESSE, GROESSE)
	kugel.BackgroundColor3 = Color3.fromRGB(12, 8, 8)
	kugel.Parent = gui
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
		verlauf.Color = ColorSequence.new(f:Lerp(Color3.new(1, 1, 1), 0.25), f:Lerp(Color3.new(0, 0, 0), 0.45))
		verlauf.Parent = fuellung
		-- Wellen auf der Oberfläche: viele schmale Streifen, deren Höhe sich wie eine Welle
		-- bewegt (siehe "JEDES BILD" unten). Sie ragen oben aus der Füllung heraus.
		local wellen = {}
		local STREIFEN = 22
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

	-- Glanzlicht oben links, damit es wie eine Glaskugel wirkt
	local glanz = Instance.new("Frame")
	glanz.Position = UDim2.fromScale(0.18, 0.1)
	glanz.Size = UDim2.fromScale(0.35, 0.2)
	glanz.BackgroundColor3 = Color3.new(1, 1, 1)
	glanz.BackgroundTransparency = 0.85
	glanz.BorderSizePixel = 0
	glanz.ZIndex = 5
	glanz.Parent = kugel
	UiStil.ecken(glanz, 30)

	-- Rahmen außen (eigenes Element, damit die CanvasGroup ihn nicht abschneidet)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = anker
	ring.Position = position
	ring.Size = kugel.Size
	ring.BackgroundTransparency = 1
	ring.Parent = gui
	UiStil.ecken(ring, GROESSE / 2)
	UiStil.rahmen(ring, UiStil.Farben.Rahmen, 3)
	local innenRing = Instance.new("Frame")
	innenRing.AnchorPoint = Vector2.new(0.5, 0.5)
	innenRing.Position = UDim2.fromScale(0.5, 0.5)
	innenRing.Size = UDim2.new(1, 8, 1, 8)
	innenRing.BackgroundTransparency = 1
	innenRing.Parent = ring
	UiStil.ecken(innenRing, GROESSE / 2 + 4)
	UiStil.rahmen(innenRing, Color3.fromRGB(40, 30, 22), 2)

	local zahl = UiStil.text(ring, {
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.Merriweather,
		TextSize = 15,
		TextStrokeTransparency = 0.2,
		RichText = true,
	})
	return { kugel = kugel, fuellung = fuellung, geist = geist, geistStand = 1, geistZeit = 0, zahl = zahl, ring = ring, fuellungBauen = fuellungBauen }
end

local leben = kugelBauen("links", Color3.fromRGB(165, 18, 22))
local mana = kugelBauen("rechts", Color3.fromRGB(30, 65, 185))
mana.geist.Visible = false -- die Geister-Füllung gibt es nur beim Leben
-- Schutzschild: hellblauer, halb durchsichtiger Schleier über dem Leben
local schild = leben.fuellungBauen(Color3.fromRGB(150, 215, 255), 0.45)
schild.ZIndex = 3

---------------------------------------------------------------------
-- TRÄNKE neben der Lebenskugel
---------------------------------------------------------------------
local traenke = {}
for i, art in { "Leben", "Mana" } do
	local farbe = if art == "Leben" then Color3.fromRGB(200, 30, 35) else Color3.fromRGB(45, 90, 220)
	local flasche = Instance.new("CanvasGroup")
	flasche.AnchorPoint = Vector2.new(0, 1)
	flasche.Position = UDim2.new(0, 18 + GROESSE + 14 + (i - 1) * 42, 1, -24)
	flasche.Size = UDim2.fromOffset(34, 62)
	flasche.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
	flasche.Parent = gui
	UiStil.ecken(flasche, 10)
	local fuell = Instance.new("Frame")
	fuell.AnchorPoint = Vector2.new(0, 1)
	fuell.Position = UDim2.fromScale(0, 1)
	fuell.Size = UDim2.fromScale(1, 1)
	fuell.BackgroundColor3 = farbe
	fuell.BorderSizePixel = 0
	fuell.Parent = flasche
	local verlauf = Instance.new("UIGradient")
	verlauf.Color = ColorSequence.new(farbe:Lerp(Color3.new(0, 0, 0), 0.4), farbe:Lerp(Color3.new(1, 1, 1), 0.2), farbe:Lerp(Color3.new(0, 0, 0), 0.4))
	verlauf.Parent = fuell

	local rahmen = Instance.new("Frame")
	rahmen.AnchorPoint = flasche.AnchorPoint
	rahmen.Position = flasche.Position
	rahmen.Size = flasche.Size
	rahmen.BackgroundTransparency = 1
	rahmen.Parent = gui
	UiStil.ecken(rahmen, 10)
	local strich = UiStil.rahmen(rahmen, UiStil.Farben.Rahmen, 2)
	-- Flaschenhals
	local hals = Instance.new("Frame")
	hals.AnchorPoint = Vector2.new(0.5, 1)
	hals.Position = UDim2.new(0.5, 0, 0, 2)
	hals.Size = UDim2.fromOffset(14, 8)
	hals.BackgroundColor3 = Color3.fromRGB(90, 65, 40)
	hals.BorderSizePixel = 0
	hals.Parent = rahmen
	UiStil.text(rahmen, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(30, 14),
		Font = Enum.Font.Merriweather, TextSize = 12, TextColor3 = UiStil.Farben.Titel, TextStrokeTransparency = 0.3,
		Text = tostring(i),
	})
	local ladungen = UiStil.text(rahmen, {
		Size = UDim2.fromScale(1, 1), Font = Enum.Font.Merriweather, TextSize = 14, TextStrokeTransparency = 0.2,
	})
	traenke[art] = { fuell = fuell, strich = strich, ladungen = ladungen, max = Einstellungen.Traenke[art].Max }
end

---------------------------------------------------------------------
-- ERFAHRUNGSLEISTE
---------------------------------------------------------------------
local leiste = Instance.new("Frame")
leiste.AnchorPoint = Vector2.new(0.5, 1)
leiste.Position = UDim2.new(0.5, 0, 1, -4)
leiste.Size = UDim2.new(1, -(2 * GROESSE + 80), 0, 8)
leiste.BackgroundColor3 = Color3.fromRGB(12, 10, 9)
leiste.Parent = gui
UiStil.rahmen(leiste, Color3.fromRGB(90, 65, 35), 1)
local erfahrungsFuellung = Instance.new("Frame")
erfahrungsFuellung.Size = UDim2.fromScale(0, 1)
erfahrungsFuellung.BackgroundColor3 = Color3.fromRGB(200, 160, 60)
erfahrungsFuellung.BorderSizePixel = 0
erfahrungsFuellung.Parent = leiste
-- Striche alle 10 %
for i = 1, 9 do
	local strich = Instance.new("Frame")
	strich.Position = UDim2.fromScale(i / 10, 0)
	strich.Size = UDim2.new(0, 1, 1, 0)
	strich.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	strich.BackgroundTransparency = 0.4
	strich.BorderSizePixel = 0
	strich.Parent = leiste
end
local stufenText = UiStil.text(gui, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 18 + GROESSE + 14 + 90, 1, -14),
	Size = UDim2.fromOffset(420, 16),
	Font = Enum.Font.Garamond,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = UiStil.Farben.Titel,
	TextStrokeTransparency = 0.3,
})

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
			local strich = leben.ring:FindFirstChildOfClass("UIStroke")
			if strich then
				strich.Color = UiStil.Farben.Rahmen:Lerp(Color3.fromRGB(220, 40, 30), schlag)
			end
		else
			niedrigRand.BackgroundTransparency = 1
			local strich = leben.ring:FindFirstChildOfClass("UIStroke")
			if strich then
				strich.Color = UiStil.Farben.Rahmen
			end
		end
		local text = math.ceil(humanoid.Health) .. " / " .. math.floor(humanoid.MaxHealth)
		if schildMax > 0 then
			text = '<font color="#a8dcff">' .. math.floor(schildJetzt) .. " / " .. schildMax .. "</font>\n" .. text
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
		t.strich.Color = if wirkt then Color3.fromRGB(255, 230, 150) else UiStil.Farben.Rahmen
		t.strich.Thickness = if wirkt then 3 else 2
	end

	-- Erfahrung
	local stufe = spieler:GetAttribute("Stufe") or 1
	local erfahrung = spieler:GetAttribute("Erfahrung") or 0
	local noetig = Werte.erfahrungFuer(stufe)
	erfahrungsFuellung.Size = erfahrungsFuellung.Size:Lerp(UDim2.fromScale(math.clamp(erfahrung / noetig, 0, 1), 1), 0.15)
	local punkte = Werte.freiePunkte(spieler)
	stufenText.Text = "Stufe " .. stufe .. "   ·   " .. math.floor(erfahrung / noetig * 100) .. " % Erfahrung"
		.. (if punkte > 0 then "   ·   " .. punkte .. " Passivpunkt(e) frei (P)" else "")
end)
