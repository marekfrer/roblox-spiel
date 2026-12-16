-- Inventar.client.luau
-- Das Inventar-Fenster (Taste I oder Knopf im Lobby-Menü). Geht auch in den Gebieten auf.
--   links:  die Figur mit 9 Ausrüstungsplätzen und darunter alle Charakterwerte
--   rechts: das Gitter mit allen gefundenen Items (12 × 5 Plätze) und die Materialien
-- Ein Klick auf ein Item zeigt unten die Knöpfe: Anlegen, Ring links/rechts, Verkaufen …
-- Maus auf einem Item = Infokasten mit allen Eigenschaften.
-- Schließen: nochmal I, das X oben rechts oder Esc.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local UiStil = require(ReplicatedStorage.UiStil)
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

local fenster, inhalt = UiStil.fenster(gui, "INVENTAR", 960, 600)
local info = UiStil.infoKasten(gui)

---------------------------------------------------------------------
-- LINKS: AUSRÜSTUNG ALS "FIGUR"
-- Die Plätze sind so angeordnet, wie man sie am Körper trägt.
---------------------------------------------------------------------
local figurRahmen = Instance.new("Frame")
figurRahmen.Size = UDim2.fromOffset(300, 300)
figurRahmen.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
figurRahmen.Parent = inhalt
UiStil.ecken(figurRahmen, 8)
UiStil.rahmen(figurRahmen, F.Rahmen, 1)

-- Umriss einer Figur als Andeutung im Hintergrund
for _, teil in {
	{ 130, 20, 40, 40 }, -- Kopf
	{ 115, 66, 70, 100 }, -- Körper
	{ 120, 170, 25, 90 }, -- Bein links
	{ 155, 170, 25, 90 }, -- Bein rechts
} do
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(teil[1], teil[2])
	f.Size = UDim2.fromOffset(teil[3], teil[4])
	f.BackgroundColor3 = Color3.fromRGB(40, 32, 26)
	f.BackgroundTransparency = 0.5
	f.BorderSizePixel = 0
	f.Parent = figurRahmen
	UiStil.ecken(f, 8)
end

-- Position und Größe jedes Platzes in der Figur
local PLATZ_LAGE = {
	Helm = { 125, 12, 50, 50 },
	Amulett = { 190, 40, 36, 36 },
	Waffe = { 20, 60, 60, 120 },
	Ruestung = { 115, 70, 70, 90 },
	Handschuhe = { 20, 190, 56, 56 },
	Ring1 = { 80, 120, 32, 32 },
	Ring2 = { 190, 120, 32, 32 },
	Guertel = { 115, 166, 70, 26 },
	Stiefel = { 224, 190, 56, 56 },
}

---------------------------------------------------------------------
-- LINKS UNTEN: CHARAKTERWERTE
---------------------------------------------------------------------
local werteRahmen = Instance.new("ScrollingFrame")
werteRahmen.Position = UDim2.fromOffset(0, 308)
werteRahmen.Size = UDim2.new(0, 300, 1, -308)
werteRahmen.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
werteRahmen.ScrollBarThickness = 4
werteRahmen.AutomaticCanvasSize = Enum.AutomaticSize.Y
werteRahmen.CanvasSize = UDim2.new()
werteRahmen.Parent = inhalt
UiStil.ecken(werteRahmen, 8)
local werteText = UiStil.text(werteRahmen, {
	Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y, RichText = true,
	TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})

---------------------------------------------------------------------
-- RECHTS: ITEM-GITTER, MATERIALIEN, AKTIONEN
---------------------------------------------------------------------
local SPALTEN, ZEILEN, ZELLE = 12, 5, 48
local rechtsX = 316

local belegtText = UiStil.text(inhalt, {
	Position = UDim2.fromOffset(rechtsX, 0), Size = UDim2.fromOffset(620, 18),
	TextSize = 13, TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Left,
})

local gitter = Instance.new("Frame")
gitter.Position = UDim2.fromOffset(rechtsX, 22)
gitter.Size = UDim2.fromOffset(SPALTEN * (ZELLE + 3), ZEILEN * (ZELLE + 3))
gitter.BackgroundTransparency = 1
gitter.Parent = inhalt

-- Materialien (Funkenstaub, Wandelsand …) mit Anzahl
local materialZeile = Instance.new("Frame")
materialZeile.Position = UDim2.fromOffset(rechtsX, 22 + ZEILEN * (ZELLE + 3) + 8)
materialZeile.Size = UDim2.fromOffset(620, 40)
materialZeile.BackgroundTransparency = 1
materialZeile.Parent = inhalt
local materialListe = Instance.new("UIListLayout")
materialListe.FillDirection = Enum.FillDirection.Horizontal
materialListe.Padding = UDim.new(0, 8)
materialListe.Parent = materialZeile

local materialFelder = {}
for _, name in Items.MaterialReihenfolge do
	local def = Items.Materialien[name]
	local feld = Instance.new("Frame")
	feld.Size = UDim2.fromOffset(146, 40)
	feld.BackgroundColor3 = Color3.fromRGB(16, 13, 12)
	feld.Parent = materialZeile
	UiStil.ecken(feld, 4)
	UiStil.rahmen(feld, def.Farbe, 1)
	local text = UiStil.text(feld, {
		Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(6, 0),
		TextSize = 13, TextColor3 = def.Farbe, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Merriweather,
	})
	feld.MouseEnter:Connect(function()
		info.zeigen("<b>" .. def.Name .. "</b>\n" .. def.Text .. "\n<font color=\"#a0968c\">Anwenden am Amboss in der Lobby.</font>", def.Farbe)
	end)
	feld.MouseLeave:Connect(info.verstecken)
	materialFelder[name] = text
end

-- Aktionsleiste: zeigt das ausgewählte Item und passende Knöpfe
local aktion = Instance.new("Frame")
aktion.Position = UDim2.fromOffset(rechtsX, 22 + ZEILEN * (ZELLE + 3) + 58)
aktion.Size = UDim2.new(1, -rechtsX, 0, 120)
aktion.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
aktion.Parent = inhalt
UiStil.ecken(aktion, 8)
local aktionName = UiStil.text(aktion, {
	Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 22),
	Font = Enum.Font.Garamond, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Klicke auf ein Item, um es anzulegen oder zu verkaufen.",
	TextColor3 = F.TextLeise,
})
local knopfZeile = Instance.new("Frame")
knopfZeile.Position = UDim2.fromOffset(12, 40)
knopfZeile.Size = UDim2.new(1, -24, 0, 34)
knopfZeile.BackgroundTransparency = 1
knopfZeile.Parent = aktion
local knopfListe = Instance.new("UIListLayout")
knopfListe.FillDirection = Enum.FillDirection.Horizontal
knopfListe.Padding = UDim.new(0, 8)
knopfListe.Parent = knopfZeile
local aktionHinweis = UiStil.text(aktion, {
	Position = UDim2.fromOffset(12, 82), Size = UDim2.new(1, -24, 0, 30),
	TextSize = 12, TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top, Text = "",
})

local ausgewaehlt = nil -- Id des ausgewählten Items

local function knopf(text, farbe, beiKlick)
	UiStil.knopf(knopfZeile, text, beiKlick, {
		Size = UDim2.fromOffset(math.max(110, #text * 8 + 20), 32), BackgroundColor3 = farbe, TextSize = 14,
	})
end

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
		aktionName.Text = "Klicke auf ein Item, um es anzulegen oder zu verkaufen."
		aktionName.TextColor3 = F.TextLeise
		aktionHinweis.Text = ""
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
		knopf("Anlegen: Ring links", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id, "Ring1")
		end)
		knopf("Anlegen: Ring rechts", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id, "Ring2")
		end)
	else
		knopf("Anlegen", F.KnopfGruen, function()
			Remotes.Ausruesten:FireServer(item.Id)
		end)
	end
	if spieler:GetAttribute("ImLevel") then
		aktionHinweis.Text = "Verkaufen, Truhe und Amboss gibt es in der Lobby."
	else
		knopf("Verkaufen (" .. Items.wert(item) .. " Gold)", F.KnopfRot, function()
			Remotes.Verkaufen:FireServer(item.Id)
			ausgewaehlt = nil
		end)
		aktionHinweis.Text = "Tipp: Wertvolles in die Truhe legen, Materialien am Amboss benutzen."
	end
end

aktualisieren = function()
	if not fenster.Visible then
		return
	end
	-- AUSRÜSTUNG
	for _, kind in figurRahmen:GetChildren() do
		if kind:IsA("GuiButton") then
			kind:Destroy()
		end
	end
	local angelegt = Inventar.angelegt(spieler)
	for platz, lage in PLATZ_LAGE do
		local item = angelegt[platz]
		local feld = ItemAnzeige.feld(figurRahmen, item, UDim2.fromOffset(lage[3], lage[4]), function(it)
			if it then
				ausgewaehlt = it.Id
				aktionZeigen()
			end
		end, info, Items.PlatzNamen[platz])
		feld.Position = UDim2.fromOffset(lage[1], lage[2])
	end

	-- GITTER
	local liste = ItemAnzeige.sortieren(Inventar.lesen(spieler))
	belegtText.Text = #liste .. " / " .. Einstellungen.InventarPlaetze .. " Plätze belegt"
		.. (if #liste == 0 then "   ·   Besiege Monster, sie lassen Items fallen!" else "")
	ItemAnzeige.raster(gitter, liste, SPALTEN * ZEILEN, ZELLE, function(item)
		ausgewaehlt = item.Id
		aktionZeigen()
	end, info, function(item)
		return Inventar.istAngelegt(spieler, item.Id)
	end)

	-- MATERIALIEN
	local material = Inventar.material(spieler)
	for name, text in materialFelder do
		text.Text = Items.Materialien[name].Name .. ":  " .. (material[name] or 0)
	end

	-- WERTE
	local w = Werte.berechnen(spieler)
	local klasse = Werte.klasse(spieler:GetAttribute("Klasse"))
	local function titel(t)
		return '<font color="#d2aa5a"><b>' .. t .. "</b></font>"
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

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.I then
		umschalten()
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
