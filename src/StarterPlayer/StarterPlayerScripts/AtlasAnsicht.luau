-- AtlasAnsicht.luau (ModuleScript auf dem Gerät)
-- Zeichnet den ATLAS im Reiter "Endspiel" der Weltkarte (Weltkarte.client.luau ruft das auf).
--
--   Links:  der Atlas. Knoten = Gebiete, Linien = Wege.
--           Goldener Rand = abgeschlossen, helles Leuchten = offen, dunkel = noch nicht erreichbar,
--           Nebel = unbekannt. Roter Totenkopf = Kartenboss, Turm = Festung, violetter Wirbel = Weltenriss.
--   Rechts: der KARTENBEUTEL. Eine Karte anklicken, dann einen offenen Knoten anklicken,
--           dann "KARTE ÖFFNEN". Darunter: Verschmelzen (3 gleiche Stufe → 1 höhere) und Wegwerfen.
--   Unten links: ATLASPUNKTE → Fenster mit den Atlas-Boni.
-- Alle Regeln (was offen ist usw.) stehen in ReplicatedStorage/Atlas.luau und werden vom Server geprüft.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Atlas = require(ReplicatedStorage:WaitForChild("Atlas"))
local Karten = require(ReplicatedStorage:WaitForChild("Karten"))
local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))
local HttpService = game:GetService("HttpService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local spieler = Players.LocalPlayer
local F = UiStil.Farben

local AtlasAnsicht = {}

local GOLD = Color3.fromRGB(240, 196, 80)
local BOSS_ROT = Color3.fromRGB(200, 45, 35)
local RISS = Color3.fromRGB(200, 70, 255)
local OFFEN = Color3.fromRGB(235, 235, 255)

local function json(attribut)
	local text = spieler:GetAttribute(attribut)
	if typeof(text) ~= "string" or text == "" then
		return {}
	end
	local ok, daten = pcall(HttpService.JSONDecode, HttpService, text)
	return if ok and typeof(daten) == "table" then daten else {}
end

-- einfache Formen ------------------------------------------------------
local function rahmenlos(f)
	f.BorderSizePixel = 0
	return f
end
local function kreis(eltern, x, y, d, farbe, durchsichtig, z)
	local f = rahmenlos(Instance.new("Frame"))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(d, d)
	f.BackgroundColor3 = farbe
	f.BackgroundTransparency = durchsichtig or 0
	f.ZIndex = z or 1
	f.Parent = eltern
	UiStil.ecken(f, d)
	return f
end
local function linie(eltern, a, b, dicke, farbe, durchsichtig, z)
	local d = b - a
	local m = (a + b) / 2
	local r = rahmenlos(Instance.new("Frame"))
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromOffset(m.X, m.Y)
	r.Size = UDim2.fromOffset(d.Magnitude, dicke)
	r.Rotation = math.deg(math.atan2(d.Y, d.X))
	r.BackgroundColor3 = farbe
	r.BackgroundTransparency = durchsichtig or 0
	r.ZIndex = z or 1
	r.Parent = eltern
	return r
end

---------------------------------------------------------------------
-- BAUEN
-- karte = die Kartenfläche der Weltkarte (1096 × 600), info = Infokasten, reisenFertig = Fenster schließen
---------------------------------------------------------------------
function AtlasAnsicht.bauen(karte, info, schliessen)
	local flaeche = Instance.new("Frame")
	flaeche.Name = "Atlas"
	flaeche.Size = UDim2.fromScale(1, 1)
	flaeche.BackgroundColor3 = Color3.fromRGB(12, 11, 16)
	flaeche.ZIndex = 15
	flaeche.Visible = false
	flaeche.ClipsDescendants = true
	flaeche.Parent = karte

	-----------------------------------------------------------------
	-- LINKS: Atlas-Zeichenfläche mit Sternen-Hintergrund
	-----------------------------------------------------------------
	local AB, AH = Atlas.BREITE, Atlas.HOEHE
	local leinwand = Instance.new("Frame")
	leinwand.Name = "Leinwand"
	leinwand.Size = UDim2.fromOffset(AB, AH)
	leinwand.BackgroundColor3 = Color3.fromRGB(16, 15, 22)
	leinwand.BorderSizePixel = 0
	leinwand.Parent = flaeche
	local himmel = Instance.new("UIGradient")
	himmel.Rotation = 20
	himmel.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 140, 120)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(110, 110, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 120, 220)),
	})
	himmel.Parent = leinwand

	local zz = Random.new(99)
	-- Wolkenflecken in den Farben der Landschaften
	for _, k in Atlas.Knoten do
		local land = Atlas.Landschaften[k.land]
		if land and zz:NextNumber() < 0.7 then
			kreis(leinwand, k.x + zz:NextNumber(-20, 20), k.y + zz:NextNumber(-20, 20), zz:NextNumber(90, 150), land.Farbe, 0.86, 1)
		end
	end
	-- Sterne
	for _ = 1, 140 do
		local d = zz:NextNumber(1, 3)
		kreis(leinwand, zz:NextNumber(0, AB), zz:NextNumber(0, AH), d, Color3.fromRGB(230, 225, 255), zz:NextNumber(0.3, 0.8), 1)
	end
	-- Der Riss rechts: violette Glut
	local rissK = Atlas.Knoten[Atlas.EndbossId]
	for i = 1, 5 do
		kreis(leinwand, rissK.x, rissK.y, 60 + i * 34, RISS, 0.8 + i * 0.03, 1)
	end

	-- Wege
	local wege = {} -- { a, b, frame }
	for _, k in Atlas.Knoten do
		for _, n in k.nachbarn do
			if n > k.id then
				local b = Atlas.Knoten[n]
				local schatten = linie(leinwand, Vector2.new(k.x, k.y + 2), Vector2.new(b.x, b.y + 2), 5, Color3.new(0, 0, 0), 0.6, 2)
				local strich = linie(leinwand, Vector2.new(k.x, k.y), Vector2.new(b.x, b.y), 3, GOLD, 0, 3)
				table.insert(wege, { a = k.id, b = n, strich = strich, schatten = schatten })
			end
		end
	end

	-- Kopfzeile auf der Leinwand: Kernsplitter
	local splitterLeiste = Instance.new("Frame")
	splitterLeiste.BackgroundColor3 = Color3.fromRGB(10, 9, 8)
	splitterLeiste.BackgroundTransparency = 0.2
	splitterLeiste.Position = UDim2.fromOffset(10, 10)
	splitterLeiste.Size = UDim2.fromOffset(230, 34)
	splitterLeiste.ZIndex = 8
	splitterLeiste.Parent = leinwand
	UiStil.ecken(splitterLeiste, 4)
	UiStil.rahmen(splitterLeiste, F.BronzeDunkel, 1)
	UiStil.text(splitterLeiste, {
		Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0, 120, 1, 0), TextXAlignment = Enum.TextXAlignment.Left,
		Font = UiStil.Schrift.Schild, TextSize = 14, TextColor3 = F.GoldHell, Text = "KERNSPLITTER", ZIndex = 9,
	})
	local splitter = {}
	for i = 1, #Atlas.Festungen do
		local r = UiStil.raute(splitterLeiste, 14, Color3.fromRGB(50, 45, 55), UDim2.fromOffset(140 + (i - 1) * 30, 17))
		r.ZIndex = 9
		splitter[i] = r
	end

	-----------------------------------------------------------------
	-- KNOTEN
	-----------------------------------------------------------------
	local gewaehlterKnoten = nil
	local gewaehlteKarte = nil -- Id
	local zeichen = {} -- [id] = { knopf, kern, ring, schein, marke }
	local aktualisieren -- unten

	local auswahlRing = kreis(leinwand, 0, 0, 40, GOLD, 1, 7)
	local auswahlStrich = UiStil.rahmen(auswahlRing, F.GoldHell, 2)
	auswahlRing.Visible = false
	TweenService:Create(auswahlRing, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(46, 46) }):Play()
	local _ = auswahlStrich

	local hier = UiStil.raute(leinwand, 12, F.GoldHell, UDim2.fromOffset(0, 0))
	hier.ZIndex = 9
	hier.Visible = false
	TweenService:Create(hier, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(9, 9) }):Play()

	local function knotenText(k, stand)
		local land = ({ Felder = "Felder", Moor = "Moor", Hoehle = "Höhle", Glut = "Glutland" })[k.land] or k.land
		local zeilen = { "Landschaft: " .. land .. "  ·  Form: " .. k.form }
		if k.endboss then
			table.insert(zeilen, "<font color=\"#c846ff\">Endboss: " .. Atlas.Endboss.Name .. "</font>")
			table.insert(zeilen, "Braucht alle " .. #Atlas.Festungen .. " Kernsplitter (" .. #stand.K .. "/" .. #Atlas.Festungen .. "). Keine Karte nötig.")
		elseif k.festung then
			local f = Atlas.Festungen[k.festung]
			table.insert(zeilen, "<font color=\"#c8463c\">Festung · Wächter: " .. f.Boss .. "</font>")
			table.insert(zeilen, "Belohnung: ein Kernsplitter und 2 Atlaspunkte")
		elseif k.boss then
			table.insert(zeilen, "<font color=\"#c8463c\">Kartenboss</font> · Belohnung: 1 Atlaspunkt")
		else
			table.insert(zeilen, "Ziel: alle markierten seltenen Monster besiegen")
		end
		if not k.endboss then
			table.insert(zeilen, "Empfohlene Kartenstufe: " .. k.empfohlen)
		end
		if Atlas.abgeschlossen(stand, k.id) then
			table.insert(zeilen, "<font color=\"#e6c88c\">Abgeschlossen</font>")
		elseif Atlas.offen(stand, k.id) then
			table.insert(zeilen, "<font color=\"#5aeb64\">Offen: Karte wählen und öffnen</font>")
		else
			table.insert(zeilen, "<font color=\"#968c80\">Noch nicht erreichbar</font>")
		end
		return table.concat(zeilen, "\n")
	end

	for _, k in Atlas.Knoten do
		local groesse = if k.endboss then 44 elseif k.festung then 30 elseif k.start then 26 else 20
		local schein = kreis(leinwand, k.x, k.y, groesse + 18, OFFEN, 0.8, 4)
		local knopf = Instance.new("TextButton")
		knopf.AnchorPoint = Vector2.new(0.5, 0.5)
		knopf.Position = UDim2.fromOffset(k.x, k.y)
		knopf.Size = UDim2.fromOffset(groesse, groesse)
		knopf.BackgroundColor3 = Color3.fromRGB(60, 56, 52)
		knopf.Text = ""
		knopf.AutoButtonColor = false
		knopf.ZIndex = 5
		knopf.Parent = leinwand
		UiStil.ecken(knopf, if k.festung then 4 else groesse)
		if k.festung then
			knopf.Rotation = 45
		end
		local ring = UiStil.rahmen(knopf, F.Grau, 2)
		local kern = kreis(knopf, groesse / 2, groesse / 2, groesse * 0.5, (Atlas.Landschaften[k.land] or Atlas.Landschaften.Felder).Farbe, 0, 6)
		local marke
		if k.boss then
			-- kleiner roter Totenkopf über dem Knoten (zwei Hörner und ein Kopf)
			marke = kreis(leinwand, k.x + 11, k.y - 12, 12, BOSS_ROT, 0, 7)
			UiStil.rahmen(marke, Color3.fromRGB(20, 5, 5), 1)
			for _, s in { -1, 1 } do
				local auge = rahmenlos(Instance.new("Frame"))
				auge.Size = UDim2.fromOffset(3, 3)
				auge.Position = UDim2.new(0.5, s * 3 - 1, 0.5, -2)
				auge.BackgroundColor3 = Color3.fromRGB(255, 220, 120)
				auge.ZIndex = 8
				auge.Parent = marke
			end
		elseif k.endboss then
			kern.BackgroundColor3 = RISS
			TweenService:Create(kern, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(groesse * 0.8, groesse * 0.8) }):Play()
		end
		-- Name unter Festungen, Start und Riss immer; sonst beim Drüberfahren
		if k.festung or k.endboss or k.start then
			UiStil.text(leinwand, {
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(k.x, k.y + groesse / 2 + 6), Size = UDim2.fromOffset(150, 16),
				Font = UiStil.Schrift.Schild, TextSize = 13, TextColor3 = if k.endboss then RISS else F.GoldHell, TextStrokeTransparency = 0.3,
				Text = UiStil.gross(k.name), ZIndex = 8,
			})
		end
		zeichen[k.id] = { knopf = knopf, kern = kern, ring = ring, schein = schein, marke = marke }

		knopf.MouseEnter:Connect(function()
			local stand = Atlas.stand(json("Atlas"))
			if Atlas.sichtbar(stand, k.id) or k.endboss or k.festung then
				info.zeigen(knotenText(k, stand), if k.endboss then RISS elseif k.boss or k.festung then BOSS_ROT else F.Gold, k.name)
			else
				info.zeigen("Im Nebel verborgen.\nSchließe Nachbar-Gebiete ab, um diesen Ort zu erreichen.", F.Grau, "Unbekannt")
			end
		end)
		knopf.MouseLeave:Connect(info.verstecken)
		knopf.Activated:Connect(function()
			gewaehlterKnoten = k.id
			UiStil.klang("Klick")
			aktualisieren()
		end)
	end

	-----------------------------------------------------------------
	-- RECHTS: Knoten-Info, Kartenbeutel und Knöpfe
	-----------------------------------------------------------------
	local seite = Instance.new("Frame")
	seite.Name = "Kartenbeutel"
	seite.Position = UDim2.fromOffset(AB + 6, 0)
	seite.Size = UDim2.new(1, -(AB + 6), 1, 0)
	seite.BackgroundColor3 = Color3.fromRGB(18, 16, 14)
	seite.BorderSizePixel = 0
	seite.Parent = flaeche
	UiStil.rahmen(seite, F.BronzeDunkel, 1)

	local knotenName = UiStil.text(seite, {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 22), Font = UiStil.Schrift.Schild, TextSize = 17,
		TextColor3 = F.GoldHell, Text = "Wähle einen Ort im Atlas", TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local knotenInfo = UiStil.text(seite, {
		Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 0, 58), TextSize = 12, RichText = true,
		TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "",
	})
	UiStil.trenner(seite, 90, 240)

	local beutelTitel = UiStil.text(seite, {
		Position = UDim2.fromOffset(8, 96), Size = UDim2.new(1, -16, 0, 18), Font = UiStil.Schrift.Schild, TextSize = 14,
		TextColor3 = F.Gold, TextXAlignment = Enum.TextXAlignment.Left, Text = "KARTENBEUTEL",
	})

	local liste = Instance.new("ScrollingFrame")
	liste.Name = "Liste"
	liste.Position = UDim2.fromOffset(6, 118)
	liste.Size = UDim2.new(1, -12, 0, 330)
	liste.BackgroundColor3 = Color3.fromRGB(10, 9, 8)
	liste.BorderSizePixel = 0
	liste.ScrollBarThickness = 5
	liste.ScrollBarImageColor3 = F.Bronze
	liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
	liste.CanvasSize = UDim2.new()
	liste.Parent = seite
	local listeLayout = Instance.new("UIListLayout")
	listeLayout.Padding = UDim.new(0, 3)
	listeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listeLayout.Parent = liste
	local listePolster = Instance.new("UIPadding")
	listePolster.PaddingTop = UDim.new(0, 3)
	listePolster.PaddingLeft = UDim.new(0, 3)
	listePolster.PaddingRight = UDim.new(0, 8)
	listePolster.Parent = liste

	local oeffnenKnopf = UiStil.knopf(seite, "KARTE ÖFFNEN", function() end, {
		Position = UDim2.fromOffset(8, 456), Size = UDim2.new(1, -16, 0, 34), BackgroundColor3 = F.KnopfGruen,
		Font = UiStil.Schrift.Schild, TextSize = 17,
	})
	local verschmelzenKnopf = UiStil.knopf(seite, "Verschmelzen", function() end, {
		Position = UDim2.fromOffset(8, 496), Size = UDim2.new(0.62, -10, 0, 28), TextSize = 12,
	})
	local wegKnopf = UiStil.knopf(seite, "Wegwerfen", function() end, {
		Position = UDim2.new(0.62, 2, 0, 496), Size = UDim2.new(0.38, -10, 0, 28), TextSize = 12, BackgroundColor3 = F.KnopfRot,
	})
	local punkteKnopf = UiStil.knopf(seite, "ATLASPUNKTE", function() end, {
		Position = UDim2.fromOffset(8, 532), Size = UDim2.new(1, -16, 0, 30), Font = UiStil.Schrift.Schild, TextSize = 15,
	})
	local hinweis = UiStil.text(seite, {
		Position = UDim2.fromOffset(8, 566), Size = UDim2.new(1, -16, 0, 30), TextSize = 11, TextColor3 = F.TextLeise,
		Text = "Karte wählen → offenen Ort anklicken → öffnen. Nur in der Stadt.",
	})
	local _ = hinweis

	-----------------------------------------------------------------
	-- ATLAS-BONI (Fenster über der Leinwand)
	-----------------------------------------------------------------
	local boniFenster = Instance.new("Frame")
	boniFenster.Name = "Boni"
	boniFenster.AnchorPoint = Vector2.new(0.5, 0.5)
	boniFenster.Position = UDim2.fromOffset(AB / 2, AH / 2)
	boniFenster.Size = UDim2.fromOffset(520, 470)
	boniFenster.BackgroundColor3 = Color3.fromRGB(16, 14, 12)
	boniFenster.ZIndex = 30
	boniFenster.Visible = false
	boniFenster.Parent = flaeche
	UiStil.ecken(boniFenster, 5)
	UiStil.rahmen(boniFenster, F.Gold, 2)
	local boniTitel = UiStil.text(boniFenster, {
		Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 30), Font = UiStil.Schrift.Titel, TextSize = 24,
		TextColor3 = F.Gold, Text = "ATLAS-BONI", ZIndex = 31,
	})
	local boniPunkte = UiStil.text(boniFenster, {
		Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 18), TextSize = 13, TextColor3 = F.TextLeise, ZIndex = 31,
	})
	local _ = boniTitel
	local boniZeilen = {}
	for i, b in Atlas.Boni do
		local y = 62 + (i - 1) * 40
		local zeile = Instance.new("Frame")
		zeile.Position = UDim2.fromOffset(14, y)
		zeile.Size = UDim2.new(1, -28, 0, 36)
		zeile.BackgroundColor3 = Color3.fromRGB(28, 24, 20)
		zeile.ZIndex = 31
		zeile.Parent = boniFenster
		UiStil.ecken(zeile, 4)
		UiStil.text(zeile, {
			Position = UDim2.fromOffset(10, 2), Size = UDim2.new(1, -150, 0, 16), TextXAlignment = Enum.TextXAlignment.Left,
			Font = UiStil.Schrift.Schild, TextSize = 14, TextColor3 = F.GoldHell, Text = b.Name, ZIndex = 32,
		})
		UiStil.text(zeile, {
			Position = UDim2.fromOffset(10, 18), Size = UDim2.new(1, -150, 0, 15), TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 11, TextColor3 = F.TextLeise, Text = b.Text .. " (je Rang)", ZIndex = 32,
		})
		local pips = {}
		for r = 1, b.Raenge do
			local p = UiStil.raute(zeile, 10, Color3.fromRGB(50, 45, 40), UDim2.new(1, -112 + (r - 1) * 18, 0.5, 0))
			p.ZIndex = 32
			pips[r] = p
		end
		local plus = UiStil.knopf(zeile, "+", function()
			Remotes.AtlasBonus:FireServer(b.Id)
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(40, 26), TextSize = 18, ZIndex = 32 })
		boniZeilen[b.Id] = { pips = pips, plus = plus }
	end
	UiStil.knopf(boniFenster, "Zurücksetzen", function()
		Remotes.AtlasBonus:FireServer("_zurueck")
	end, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -10), Size = UDim2.fromOffset(140, 28), TextSize = 12, BackgroundColor3 = F.KnopfRot, ZIndex = 32 })
	UiStil.knopf(boniFenster, "Schließen", function()
		boniFenster.Visible = false
	end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -10), Size = UDim2.fromOffset(140, 28), TextSize = 12, ZIndex = 32 })

	-----------------------------------------------------------------
	-- AKTUALISIEREN
	-----------------------------------------------------------------
	local kartenZeilen = {}

	local function gewaehlteKarteFinden(beutel)
		for _, kk in beutel do
			if kk.Id == gewaehlteKarte then
				return kk
			end
		end
		return nil
	end

	local function beutelBauen(beutel, stand)
		for _, z in kartenZeilen do
			z:Destroy()
		end
		table.clear(kartenZeilen)
		-- sortiert: höchste Stufe zuerst, dann Seltenheit
		local sortiert = table.clone(beutel)
		table.sort(sortiert, function(a, b)
			if a.T ~= b.T then
				return a.T > b.T
			end
			return (a.S or 1) > (b.S or 1)
		end)
		for i, kk in sortiert do
			local farbe = Karten.farbe(kk)
			local an = kk.Id == gewaehlteKarte
			local z = Instance.new("TextButton")
			z.Text = ""
			z.AutoButtonColor = true
			z.LayoutOrder = i
			z.Size = UDim2.new(1, 0, 0, 30)
			z.BackgroundColor3 = if an then Color3.fromRGB(60, 50, 30) else Color3.fromRGB(26, 23, 20)
			z.Parent = liste
			UiStil.ecken(z, 3)
			UiStil.rahmen(z, if an then F.GoldHell else farbe:Lerp(Color3.new(0, 0, 0), 0.5), if an then 2 else 1)
			-- Stufen-Abzeichen
			local abz = rahmenlos(Instance.new("Frame"))
			abz.Position = UDim2.fromOffset(4, 4)
			abz.Size = UDim2.fromOffset(22, 22)
			abz.BackgroundColor3 = farbe:Lerp(Color3.new(0, 0, 0), 0.35)
			abz.Parent = z
			UiStil.ecken(abz, 11)
			UiStil.text(abz, { Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Fett, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), Text = tostring(kk.T) })
			UiStil.text(z, {
				Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -36, 1, 0), TextXAlignment = Enum.TextXAlignment.Left,
				TextSize = 13, TextColor3 = farbe, RichText = true,
				Text = Karten.name(kk) .. "  <font color=\"#968c80\">" .. (if #kk.M > 0 then #kk.M .. " Eigensch." else "") .. "</font>",
			})
			z.MouseEnter:Connect(function()
				local text = table.concat(Karten.beschreibung(kk, { Menge = Atlas.bonusWert(stand, "Menge"), Seltenheit = Atlas.bonusWert(stand, "Seltenheit") }), "\n")
				info.zeigen(text, farbe, Karten.name(kk) .. " · " .. Karten.SeltenheitNamen[kk.S or 1])
			end)
			z.MouseLeave:Connect(info.verstecken)
			z.Activated:Connect(function()
				gewaehlteKarte = if gewaehlteKarte == kk.Id then nil else kk.Id
				UiStil.klang("Klick")
				aktualisieren()
			end)
			table.insert(kartenZeilen, z)
		end
		if #beutel == 0 then
			local leer = UiStil.text(liste, {
				Size = UDim2.new(1, 0, 0, 60), TextSize = 12, TextColor3 = F.TextLeise,
				Text = "Keine Karten. Monster in Karten (und nach dem Glutkönig auch in Akt I) lassen neue fallen.",
			})
			table.insert(kartenZeilen, leer)
		end
	end

	function aktualisieren()
		local stand = Atlas.stand(json("Atlas"))
		local beutel = {}
		for _, kk in json("Karten") do
			if Karten.gueltig(kk) then
				kk.M = kk.M or {}
				table.insert(beutel, kk)
			end
		end
		local hierId = spieler:GetAttribute("AtlasKnoten")

		-- Knoten
		for id, z in zeichen do
			local k = Atlas.Knoten[id]
			local fertig = Atlas.abgeschlossen(stand, id)
			local offen = Atlas.offen(stand, id)
			local sichtbar = Atlas.sichtbar(stand, id) or k.festung or k.endboss
			z.knopf.Visible = true
			z.knopf.BackgroundTransparency = if sichtbar then 0 else 0.7
			z.kern.BackgroundTransparency = if sichtbar then (if offen or fertig then 0 else 0.55) else 0.9
			z.ring.Color = if fertig then GOLD elseif offen then OFFEN else F.Grau
			z.ring.Transparency = if sichtbar then 0 else 0.7
			z.schein.Visible = offen and not fertig
			z.schein.BackgroundColor3 = if k.endboss then RISS else OFFEN
			if z.marke then
				z.marke.Visible = sichtbar
				z.marke.BackgroundColor3 = if fertig then Color3.fromRGB(90, 80, 70) else BOSS_ROT
			end
		end
		for _, w in wege do
			local an = Atlas.abgeschlossen(stand, w.a) or Atlas.abgeschlossen(stand, w.b)
			local sicht = Atlas.sichtbar(stand, w.a) and Atlas.sichtbar(stand, w.b)
			w.strich.BackgroundColor3 = if an then GOLD else Color3.fromRGB(110, 100, 90)
			w.strich.BackgroundTransparency = if an then 0 elseif sicht then 0.4 else 0.88
			w.schatten.Visible = an
		end
		for i, r in splitter do
			local hat = false
			for _, id in stand.K do
				if Atlas.Knoten[id] and Atlas.Knoten[id].festung == i then
					hat = true
				end
			end
			r.BackgroundColor3 = if hat then RISS else Color3.fromRGB(50, 45, 55)
		end
		if hierId and Atlas.Knoten[hierId] then
			local k = Atlas.Knoten[hierId]
			hier.Visible = true
			hier.Position = UDim2.fromOffset(k.x, k.y - 26)
		else
			hier.Visible = false
		end

		-- Auswahl
		local k = gewaehlterKnoten and Atlas.Knoten[gewaehlterKnoten]
		if k then
			auswahlRing.Visible = true
			auswahlRing.Position = UDim2.fromOffset(k.x, k.y)
			knotenName.Text = k.name
			knotenInfo.Text = knotenText(k, stand)
		else
			auswahlRing.Visible = false
			knotenName.Text = "Wähle einen Ort im Atlas"
			knotenInfo.Text = "Abgeschlossen: " .. #stand.F .. " Orte"
		end

		-- Beutel
		local karteGewaehlt = gewaehlteKarteFinden(beutel)
		if not karteGewaehlt then
			gewaehlteKarte = nil
		end
		beutelTitel.Text = "KARTENBEUTEL  " .. #beutel .. " / " .. Karten.BeutelPlaetze
		beutelBauen(beutel, stand)

		-- Knöpfe
		local imLevel = spieler:GetAttribute("ImLevel") == true
		local kannOeffnen = k and Atlas.offen(stand, k.id) and not imLevel and (k.endboss or karteGewaehlt ~= nil)
		oeffnenKnopf.Text = if k and k.endboss then "WELTENRISS BETRETEN" else "KARTE ÖFFNEN"
		oeffnenKnopf.BackgroundColor3 = if kannOeffnen then F.KnopfGruen else Color3.fromRGB(45, 42, 40)
		oeffnenKnopf.TextColor3 = if kannOeffnen then F.Text else F.Grau
		if karteGewaehlt then
			local gleiche = 0
			for _, kk in beutel do
				if kk.T == karteGewaehlt.T then
					gleiche += 1
				end
			end
			verschmelzenKnopf.Text = "Verschmelzen (" .. math.min(gleiche, 3) .. "/3 × St. " .. karteGewaehlt.T .. ")"
			verschmelzenKnopf.TextColor3 = if gleiche >= 3 and karteGewaehlt.T < Karten.MaxStufe then F.Text else F.Grau
			wegKnopf.TextColor3 = F.Text
		else
			verschmelzenKnopf.Text = "Verschmelzen (Karte wählen)"
			verschmelzenKnopf.TextColor3 = F.Grau
			wegKnopf.TextColor3 = F.Grau
		end
		local verdient, ausgegeben = Atlas.punkte(stand)
		punkteKnopf.Text = "ATLASPUNKTE  " .. (verdient - ausgegeben) .. " frei"
		punkteKnopf.TextColor3 = if verdient > ausgegeben then F.GoldHell else F.Text
		boniPunkte.Text = "Frei: " .. (verdient - ausgegeben) .. "  ·  Verdient: " .. verdient
			.. "  (Kartenboss 1, Festung 2, Endboss 3)"
		for id, zeile in boniZeilen do
			local rang = stand.B[id] or 0
			for r, p in zeile.pips do
				p.BackgroundColor3 = if r <= rang then GOLD else Color3.fromRGB(50, 45, 40)
			end
			local b = Atlas.bonus(id)
			zeile.plus.TextColor3 = if rang < b.Raenge and verdient > ausgegeben then F.Text else F.Grau
		end
	end

	-- Knöpfe verbinden
	oeffnenKnopf.Activated:Connect(function()
		local stand = Atlas.stand(json("Atlas"))
		local k = gewaehlterKnoten and Atlas.Knoten[gewaehlterKnoten]
		if not k then
			info.zeigen("Klicke zuerst einen offenen Ort im Atlas an.", F.Grau, "Kein Ort gewählt")
			return
		end
		if spieler:GetAttribute("ImLevel") then
			info.zeigen("Karten kannst du nur in der Stadt öffnen.\nKehre mit T in die Stadt zurück.", F.Grau, "Nicht in der Stadt")
			return
		end
		if not Atlas.offen(stand, k.id) then
			info.zeigen(if k.endboss then "Dir fehlen noch Kernsplitter." else "Dieser Ort ist noch nicht erreichbar.", F.Grau, k.name)
			return
		end
		if not k.endboss and not gewaehlteKarte then
			info.zeigen("Wähle rechts eine Karte aus deinem Kartenbeutel.", F.Grau, "Keine Karte gewählt")
			return
		end
		Remotes.KarteOeffnen:FireServer(k.id, gewaehlteKarte)
		UiStil.klang("Klick")
		gewaehlteKarte = nil
		schliessen()
	end)
	verschmelzenKnopf.Activated:Connect(function()
		local kk
		for _, x in json("Karten") do
			if x.Id == gewaehlteKarte then
				kk = x
			end
		end
		if kk then
			Remotes.KartenAktion:FireServer("Verschmelzen", kk.T)
			UiStil.klang("Klick")
		end
	end)
	wegKnopf.Activated:Connect(function()
		if gewaehlteKarte then
			Remotes.KartenAktion:FireServer("Wegwerfen", gewaehlteKarte)
			gewaehlteKarte = nil
			UiStil.klang("Klick")
		end
	end)
	punkteKnopf.Activated:Connect(function()
		boniFenster.Visible = not boniFenster.Visible
		UiStil.klang("Klick")
	end)

	for _, attribut in { "Atlas", "Karten", "AtlasKnoten", "ImLevel" } do
		spieler:GetAttributeChangedSignal(attribut):Connect(function()
			if flaeche.Visible then
				aktualisieren()
			end
		end)
	end

	return {
		flaeche = flaeche,
		zeigen = function(an)
			flaeche.Visible = an
			if an then
				aktualisieren()
			else
				boniFenster.Visible = false
			end
		end,
		aktualisieren = aktualisieren,
	}
end

return AtlasAnsicht
