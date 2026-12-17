-- Aufstieg.client.luau
-- Das AUFSTIEGSFENSTER (Taste U, oder Knopf "Aufstieg" im Passivbaum):
--   links:  der kleine Aufstiegsbaum deiner Aufstiegsklasse (Startpunkt unten, drei Zweige nach oben)
--           Hast du noch keine Aufstiegsklasse, stehen dort die ZWEI Aufstiegsklassen deiner Klasse zur Wahl.
--   rechts: die vier PRÜFUNGEN DER AHNEN mit "Betreten"-Knopf (nur in der Stadt)
-- Daten und Regeln: ReplicatedStorage/Aufstieg.luau, Server: Aufstieg.server.luau und Pruefung.server.luau.
--
-- Andere Skripte können das Fenster öffnen: PlayerGui.AufstiegFenster.Oeffnen:Fire()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Aufstieg = require(ReplicatedStorage.Aufstieg)
local Items = require(ReplicatedStorage.Items)
local UiStil = require(ReplicatedStorage.UiStil)
local Werte = require(ReplicatedStorage.Werte)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "AufstiegFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.IgnoreGuiInset = true
gui.Parent = spieler:WaitForChild("PlayerGui")

local oeffnen = Instance.new("BindableEvent")
oeffnen.Name = "Oeffnen"
oeffnen.Parent = gui

local BREITE, HOEHE = 1000, 600
local fenster, inhalt = UiStil.fenster(gui, "AUFSTIEG", BREITE, HOEHE)
local info = UiStil.infoKasten(gui)

local LINIE_AUS = Color3.fromRGB(58, 54, 48)
local LINIE_AN = Color3.fromRGB(235, 190, 85)
local KNOTEN_AN = Color3.fromRGB(240, 196, 92)

---------------------------------------------------------------------
-- LINKS: Baumfläche (oder Auswahl der Aufstiegsklasse)
---------------------------------------------------------------------
local kopf = UiStil.text(inhalt, {
	Size = UDim2.fromOffset(600, 30), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, RichText = true,
})
local zurueck = UiStil.knopf(inhalt, "Punkte zurücksetzen", function()
	Remotes.AufstiegZuruecksetzen:FireServer()
end, {
	Position = UDim2.fromOffset(440, 0), Size = UDim2.fromOffset(160, 28), BackgroundColor3 = F.KnopfRot, TextSize = 13,
})

local flaeche = Instance.new("Frame")
flaeche.Name = "Baum"
flaeche.Position = UDim2.fromOffset(0, 38)
flaeche.Size = UDim2.fromOffset(600, 490)
flaeche.BackgroundColor3 = Color3.fromRGB(9, 10, 15)
flaeche.ClipsDescendants = true
flaeche.Parent = inhalt
UiStil.ecken(flaeche, 6)
UiStil.rahmen(flaeche, F.BronzeDunkel, 1)

-- Großer Kreis im Hintergrund (wie ein Siegel), in der Farbe der Aufstiegsklasse
local siegel = Instance.new("Frame")
siegel.AnchorPoint = Vector2.new(0.5, 0.5)
siegel.Position = UDim2.fromOffset(300, 270)
siegel.Size = UDim2.fromOffset(440, 440)
siegel.BackgroundTransparency = 1
siegel.Parent = flaeche
UiStil.ecken(siegel, 220)
local siegelRand = UiStil.rahmen(siegel, F.BronzeDunkel, 2)
local siegelInnen = Instance.new("Frame")
siegelInnen.AnchorPoint = Vector2.new(0.5, 0.5)
siegelInnen.Position = UDim2.fromScale(0.5, 0.5)
siegelInnen.Size = UDim2.fromScale(0.82, 0.82)
siegelInnen.BackgroundTransparency = 1
siegelInnen.Parent = siegel
UiStil.ecken(siegelInnen, 200)
local siegelRand2 = UiStil.rahmen(siegelInnen, F.BronzeDunkel, 1)

local baumEbene = Instance.new("Frame") -- hier liegen Linien und Knoten (wird je Aufstiegsklasse neu gebaut)
baumEbene.Size = UDim2.fromScale(1, 1)
baumEbene.BackgroundTransparency = 1
baumEbene.Parent = flaeche

local wahlEbene = Instance.new("Frame") -- Auswahl der Aufstiegsklasse
wahlEbene.Size = UDim2.fromScale(1, 1)
wahlEbene.BackgroundTransparency = 1
wahlEbene.Visible = false
wahlEbene.Parent = flaeche

-- Baum-Koordinaten (560 × 420) → Fläche (600 × 490)
local function platz(k)
	return 20 + k.x, 40 + k.y
end

local knoepfe = {} -- knoepfe[id] = { k, knopf, rand, kern }
local linien = {} -- { frame, idA, idB }
local gebautFuer = nil

local function knotenText(k, a)
	local zeilen = {}
	for _, t in k.Text or {} do
		table.insert(zeilen, t)
	end
	local werteZeilen = {}
	for art, wert in k.Werte do
		table.insert(werteZeilen, Items.modText({ A = art, W = wert }))
	end
	table.sort(werteZeilen)
	if k.Art == "gross" and #werteZeilen > 0 and #zeilen > 0 then
		-- Werte stehen bei bedeutenden Knoten schon im Text
		werteZeilen = {}
	end
	for _, t in werteZeilen do
		table.insert(zeilen, t)
	end
	if k.Art == "start" then
		zeilen = { a.Beschreibung }
	end
	return table.concat(zeilen, "\n")
end

local function linie(eltern, x1, y1, x2, y2)
	local laenge = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
	local l = Instance.new("Frame")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
	l.Size = UDim2.fromOffset(laenge, 3)
	l.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
	l.BorderSizePixel = 0
	l.BackgroundColor3 = LINIE_AUS
	l.Parent = eltern
	return l
end

local function baumBauen(a)
	for _, kind in baumEbene:GetChildren() do
		kind:Destroy()
	end
	knoepfe, linien = {}, {}
	gebautFuer = a.Id
	siegelRand.Color = a.Farbe:Lerp(Color3.new(0, 0, 0), 0.55)
	siegelRand2.Color = a.Farbe:Lerp(Color3.new(0, 0, 0), 0.7)

	-- erst die Linien (liegen unter den Knoten)
	for _, k in a.KnotenListe do
		for _, n in k.Nachbarn do
			if k.Id < n then
				local x1, y1 = platz(k)
				local x2, y2 = platz(Aufstieg.Knoten[n])
				table.insert(linien, { linie(baumEbene, x1, y1, x2, y2), k.Id, n })
			end
		end
	end
	-- dann die Knoten
	for _, k in a.KnotenListe do
		local groesse = if k.Art == "start" then 58 elseif k.Art == "gross" then 42 else 24
		local x, y = platz(k)
		local knopf = Instance.new("TextButton")
		knopf.Text = ""
		knopf.AutoButtonColor = false
		knopf.AnchorPoint = Vector2.new(0.5, 0.5)
		knopf.Position = UDim2.fromOffset(x, y)
		knopf.Size = UDim2.fromOffset(groesse, groesse)
		knopf.ZIndex = 3
		knopf.Parent = baumEbene
		UiStil.ecken(knopf, groesse / 2)
		local rand = UiStil.rahmen(knopf, F.Bronze, 2)
		local kern
		if k.Art ~= "klein" then
			kern = Instance.new("Frame")
			kern.AnchorPoint = Vector2.new(0.5, 0.5)
			kern.Position = UDim2.fromScale(0.5, 0.5)
			kern.Size = UDim2.fromScale(0.5, 0.5)
			kern.BackgroundColor3 = a.Farbe
			kern.ZIndex = 4
			kern.Active = false
			kern.Parent = knopf
			UiStil.ecken(kern, groesse / 4)
		end
		if k.Art == "gross" then
			-- Name unter bedeutenden Knoten
			UiStil.text(baumEbene, {
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, y + groesse / 2 + 2), Size = UDim2.fromOffset(130, 16),
				TextSize = 12, Font = UiStil.Schrift.Schild, TextColor3 = F.Pergament, ZIndex = 3, TextStrokeTransparency = 0.4,
				Text = k.Name,
			})
		end
		knopf.MouseEnter:Connect(function()
			local kopfText = if k.Art == "start" then a.Name else k.Name
			info.zeigen(knotenText(k, a), if k.Art == "klein" then F.Bronze else a.Farbe, kopfText)
		end)
		knopf.MouseLeave:Connect(info.verstecken)
		knopf.Activated:Connect(function()
			if k.Art ~= "start" then
				UiStil.klang("Klick")
				Remotes.AufstiegKnoten:FireServer(k.Id)
			end
		end)
		knoepfe[k.Id] = { k = k, knopf = knopf, rand = rand, kern = kern }
	end
end

-- Auswahl: zwei große Karten mit den Aufstiegsklassen der eigenen Klasse
local function wahlBauen()
	for _, kind in wahlEbene:GetChildren() do
		kind:Destroy()
	end
	local klasse = Werte.klasse(spieler:GetAttribute("Klasse"))
	if not klasse then
		UiStil.text(wahlEbene, { Size = UDim2.fromScale(1, 1), TextSize = 18, Text = "Wähle zuerst eine Klasse (Menü → Klasse wechseln)." })
		return
	end
	local darf = (spieler:GetAttribute("Pruefungen") or 0) >= 1 and not spieler:GetAttribute("ImLevel")
	UiStil.text(wahlEbene, {
		Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 30),
		Font = UiStil.Schrift.Titel, TextSize = 26, TextColor3 = F.GoldHell, Text = UiStil.gesperrt("Wähle deinen Aufstieg"),
	})
	UiStil.text(wahlEbene, {
		Position = UDim2.fromOffset(20, 44), Size = UDim2.new(1, -40, 0, 34), TextSize = 13, TextColor3 = F.TextLeise,
		Text = if darf then "Die Wahl gilt, bis du deine Klasse wechselst. Schau dir beide Bäume gut an!"
			else "Schaffe die Erste Prüfung der Ahnen (rechts), dann kannst du eine der beiden wählen.",
	})
	for i, a in Aufstieg.fuerKlasse(klasse.Id) do
		local karte = Instance.new("Frame")
		karte.Position = UDim2.fromOffset(20 + (i - 1) * 290, 86)
		karte.Size = UDim2.fromOffset(270, 390)
		karte.BackgroundColor3 = F.Hintergrund
		karte.Parent = wahlEbene
		UiStil.ecken(karte, 6)
		UiStil.verzieren(karte)
		UiStil.rahmen(karte, a.Farbe:Lerp(F.Bronze, 0.4), 2)
		local schein = Instance.new("Frame")
		schein.Size = UDim2.new(1, 0, 0, 110)
		schein.BackgroundColor3 = a.Farbe
		schein.BorderSizePixel = 0
		schein.Parent = karte
		UiStil.ecken(schein, 6)
		local verlauf = Instance.new("UIGradient")
		verlauf.Rotation = 90
		verlauf.Transparency = NumberSequence.new(0.75, 1)
		verlauf.Parent = schein
		UiStil.text(karte, {
			Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 34),
			Font = UiStil.Schrift.Titel, TextSize = 28, TextColor3 = a.Farbe, Text = a.Name, TextStrokeTransparency = 0.5,
		})
		UiStil.text(karte, {
			Position = UDim2.fromOffset(14, 48), Size = UDim2.new(1, -28, 0, 70),
			TextSize = 13, TextYAlignment = Enum.TextYAlignment.Top, Text = a.Beschreibung,
		})
		UiStil.trenner(karte, 122, 0.8)
		-- Liste der bedeutenden Knoten
		local namen = {}
		for _, k in a.KnotenListe do
			if k.Art == "gross" then
				table.insert(namen, string.format('<font color="%s">◆</font> %s', UiStil.hex(a.Farbe), k.Name))
			end
		end
		UiStil.text(karte, {
			Position = UDim2.fromOffset(16, 130), Size = UDim2.new(1, -32, 0, 190), RichText = true,
			TextSize = 14, Font = UiStil.Schrift.Schild, TextYAlignment = Enum.TextYAlignment.Top,
			TextXAlignment = Enum.TextXAlignment.Left, LineHeight = 1.15, Text = table.concat(namen, "\n"),
		})
		local knopf = UiStil.knopf(karte, if darf then "Aufsteigen" else "Gesperrt", function()
			if darf then
				Remotes.AufstiegWaehlen:FireServer(a.Id)
			end
		end, {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(190, 40),
			Font = UiStil.Schrift.Titel, TextSize = 22,
			BackgroundColor3 = if darf then a.Farbe:Lerp(Color3.new(0, 0, 0), 0.5) else Color3.fromRGB(45, 42, 40),
		})
		knopf.AutoButtonColor = darf
	end
end

---------------------------------------------------------------------
-- RECHTS: Prüfungen der Ahnen
---------------------------------------------------------------------
local rechts = Instance.new("Frame")
rechts.Position = UDim2.fromOffset(616, 0)
rechts.Size = UDim2.fromOffset(360, 528)
rechts.BackgroundTransparency = 1
rechts.Parent = inhalt

UiStil.text(rechts, {
	Size = UDim2.new(1, 0, 0, 30), Font = UiStil.Schrift.Titel, TextSize = 22, TextColor3 = F.GoldHell,
	Text = UiStil.gesperrt("Prüfungen der Ahnen"),
})
UiStil.text(rechts, {
	Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 54), TextSize = 12, TextColor3 = F.TextLeise,
	Text = "Überstehe Monsterwellen mit Flüchen und besiege den Wächter. Jeder Treffer kostet Ehre! "
		.. "Jede geschaffte Prüfung gibt " .. Aufstieg.PunkteProPruefung .. " Aufstiegspunkte.",
})

local reihen = {}
for nr, p in Aufstieg.Pruefungen do
	local reihe = Instance.new("Frame")
	reihe.Position = UDim2.fromOffset(0, 92 + (nr - 1) * 96)
	reihe.Size = UDim2.new(1, 0, 0, 86)
	reihe.BackgroundColor3 = F.Feld
	reihe.Parent = rechts
	UiStil.ecken(reihe, 5)
	local rand = UiStil.rahmen(reihe, F.BronzeDunkel, 1)
	-- Raute mit der Nummer
	local raute = UiStil.raute(reihe, 30, F.Bronze, UDim2.fromOffset(28, 30))
	local zahl = UiStil.text(reihe, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, 30), Size = UDim2.fromOffset(30, 30),
		Font = UiStil.Schrift.Titel, TextSize = 18, TextColor3 = F.GoldHell, Text = ({ "I", "II", "III", "IV" })[nr], ZIndex = 5,
	})
	local name = UiStil.text(reihe, {
		Position = UDim2.fromOffset(56, 6), Size = UDim2.new(1, -66, 0, 22), Font = UiStil.Schrift.Schild, TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Pergament, Text = p.Name,
	})
	local status = UiStil.text(reihe, {
		Position = UDim2.fromOffset(56, 28), Size = UDim2.new(1, -66, 0, 18), TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
	})
	local knopf = UiStil.knopf(reihe, "Betreten", function()
		Remotes.PruefungStarten:FireServer(nr)
		fenster.Visible = false
	end, {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.fromOffset(120, 28), TextSize = 14,
		BackgroundColor3 = F.KnopfGruen,
	})
	local wellen = UiStil.text(reihe, {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 56, 1, -10), Size = UDim2.fromOffset(160, 18), TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise, Text = p.Wellen .. " Wellen + Wächter",
	})
	reihen[nr] = { reihe = reihe, rand = rand, raute = raute, zahl = zahl, name = name, status = status, knopf = knopf, wellen = wellen }
end

local punkteText = UiStil.text(rechts, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 40), RichText = true,
	TextSize = 14, Font = UiStil.Schrift.Schild,
})

---------------------------------------------------------------------
-- AKTUALISIEREN
---------------------------------------------------------------------
local function aktualisieren()
	local klasse = Werte.klasse(spieler:GetAttribute("Klasse"))
	local a = Werte.aufstieg(spieler)
	local pruefungen = spieler:GetAttribute("Pruefungen") or 0
	local gesamt = Aufstieg.punkteGesamt(pruefungen)
	local imLevel = spieler:GetAttribute("ImLevel") == true

	-- Prüfungen rechts
	local stand = { Freigeschaltet = spieler:GetAttribute("Freigeschaltet"), Stufe = spieler:GetAttribute("Stufe"), Pruefungen = pruefungen }
	for nr, r in reihen do
		local offen, grund = Aufstieg.pruefungOffen(nr, stand)
		local geschafft = pruefungen >= nr
		if geschafft then
			r.status.Text = "Geschafft  ·  nochmal spielen für Beute"
			r.status.TextColor3 = Color3.fromRGB(150, 210, 120)
			r.rand.Color = F.Gold
		elseif offen then
			r.status.Text = "Offen  ·  +" .. Aufstieg.PunkteProPruefung .. " Aufstiegspunkte"
			r.status.TextColor3 = F.GoldHell
			r.rand.Color = F.Bronze
		else
			r.status.Text = "Gesperrt: " .. tostring(grund)
			r.status.TextColor3 = Color3.fromRGB(190, 110, 100)
			r.rand.Color = F.BronzeDunkel
		end
		r.knopf.Visible = offen and not imLevel
		r.name.TextColor3 = if offen or geschafft then F.Pergament else F.TextLeise
	end
	punkteText.Text = "Aufstiegspunkte: <b>" .. gesamt .. "</b> von " .. Aufstieg.punkteGesamt(#Aufstieg.Pruefungen)
		.. (if imLevel then '\n<font color="#a0968c">Prüfungen betreten und verteilen nur in der Stadt</font>' else "")

	-- Links: Baum oder Auswahl
	if not a then
		baumEbene.Visible = false
		wahlEbene.Visible = true
		siegel.Visible = false
		zurueck.Visible = false
		kopf.Text = "Klasse: <b>" .. (if klasse then klasse.Name else "keine") .. "</b>     Noch keine Aufstiegsklasse"
		wahlBauen()
		return
	end
	wahlEbene.Visible = false
	baumEbene.Visible = true
	siegel.Visible = true
	if gebautFuer ~= a.Id then
		baumBauen(a)
	end
	local gewaehlt = Werte.aufstiegKnoten(spieler)
	local frei = Werte.freieAufstiegspunkte(spieler)
	local anzahl = Aufstieg.anzahl(gewaehlt)
	kopf.Text = string.format('<font color="%s"><b>%s</b></font>     Freie Punkte: %s     Vergeben: %d / %d',
		UiStil.hex(a.Farbe), a.Name, if frei > 0 then '<font color="#ffd25a"><b>' .. frei .. "</b></font>" else "0", anzahl, gesamt)
	zurueck.Visible = anzahl > 0 and not imLevel

	local aktiv = table.clone(gewaehlt)
	aktiv[a.Id .. "_S"] = true
	for id, t in knoepfe do
		local k = t.k
		if aktiv[id] then
			t.knopf.BackgroundColor3 = if k.Art == "start" then a.Farbe else KNOTEN_AN
			t.rand.Color = Color3.fromRGB(255, 240, 180)
			t.rand.Thickness = if k.Art == "klein" then 2 else 3
		elseif Aufstieg.erreichbar(id, gewaehlt, a.Id) then
			t.knopf.BackgroundColor3 = a.Farbe:Lerp(Color3.new(0, 0, 0), 0.6)
			t.rand.Color = if frei > 0 and not imLevel then Color3.fromRGB(255, 240, 190) else F.Bronze
			t.rand.Thickness = if frei > 0 and not imLevel then 3 else 2
		else
			t.knopf.BackgroundColor3 = Color3.fromRGB(26, 24, 22)
			t.rand.Color = F.BronzeDunkel
			t.rand.Thickness = 1.5
		end
		if t.kern then
			t.kern.BackgroundColor3 = if aktiv[id] then Color3.new(1, 1, 1):Lerp(a.Farbe, 0.35) else a.Farbe:Lerp(Color3.new(0, 0, 0), 0.45)
		end
	end
	for _, l in linien do
		local beide = aktiv[l[2]] and aktiv[l[3]]
		l[1].BackgroundColor3 = if beide then LINIE_AN else LINIE_AUS
		l[1].Size = UDim2.fromOffset(l[1].Size.X.Offset, if beide then 4 else 2)
	end
end

local function umschalten()
	fenster.Visible = not fenster.Visible
	info.verstecken()
	aktualisieren()
end

oeffnen.Event:Connect(function()
	fenster.Visible = true
	aktualisieren()
end)

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.U then
		umschalten()
	end
end)
fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
for _, attribut in { "Aufstieg", "AufstiegPassiv", "Pruefungen", "Klasse", "ImLevel", "Freigeschaltet", "Stufe" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(function()
		if fenster.Visible then
			aktualisieren()
		end
	end)
end

-- Erste Prüfung geschafft und zurück in der Stadt, aber noch keine Aufstiegsklasse:
-- Fenster von selbst öffnen, damit man gleich wählen kann.
local function wahlAnbieten()
	if spieler:GetAttribute("DatenGeladen") and not spieler:GetAttribute("ImLevel")
		and (spieler:GetAttribute("Pruefungen") or 0) >= 1 and not Werte.aufstieg(spieler)
		and Werte.klasse(spieler:GetAttribute("Klasse")) then
		task.delay(1.5, function()
			if not spieler:GetAttribute("ImLevel") and not Werte.aufstieg(spieler) then
				fenster.Visible = true
				aktualisieren()
			end
		end)
	end
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(wahlAnbieten)
spieler:GetAttributeChangedSignal("DatenGeladen"):Connect(wahlAnbieten)
