-- Fertigkeiten.client.luau
-- Das Fenster "FERTIGKEITEN & RUNENSTEINE" (Taste G oder Knopf im Menü). Geht überall, auch im Gebiet.
--
--   links:  alle Skills (Runensteine), die man besitzt: Stufe, Qualität, Fassungen als Punkte
--   Mitte:  der gewählte Skill: Beschreibung, Werte, seine FASSUNGEN mit Verstärkungen,
--           Knöpfe "Stufe +1", "Fassung +1", "Qualität +5 %" und die Plätze der Leiste
--           darunter: alle gefundenen Verstärkungen
--   rechts: rohe Steine und Werkzeug. Klick auf einen rohen Stein = Auswahl, wozu er geschliffen wird.
--
-- Verstärkung einsetzen:
--   1. Skill links wählen   2. in der Mitte auf eine Fassung klicken   3. unten eine passende Verstärkung klicken.
-- Was erlaubt ist, entscheidet der Server (Regeln in ReplicatedStorage/Edelsteine.luau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Inventar = require(ReplicatedStorage.Inventar)
local Skills = require(ReplicatedStorage.Skills)
local Edelsteine = require(ReplicatedStorage.Edelsteine)
local UiStil = require(ReplicatedStorage.UiStil)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local VIOLETT = Edelsteine.FarbeVerst
local TUERKIS = Edelsteine.FarbeRune
local DUNKEL = Color3.fromRGB(14, 11, 10)
local KNOPF = Color3.fromRGB(28, 22, 18)

local gui = Instance.new("ScreenGui")
gui.Name = "FertigkeitenFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = spieler:WaitForChild("PlayerGui")

local fenster, inhalt = UiStil.fenster(gui, "FERTIGKEITEN & RUNENSTEINE", 1060, 660)
local info = UiStil.infoKasten(gui)

---------------------------------------------------------------------
-- HILFEN ZUM BAUEN
---------------------------------------------------------------------
local function kasten(eltern, position, groesse, scrollen)
	local k = Instance.new(if scrollen then "ScrollingFrame" else "Frame")
	k.Position = position
	k.Size = groesse
	k.BackgroundColor3 = DUNKEL
	k.BorderSizePixel = 0
	if scrollen then
		k.ScrollBarThickness = 4
		k.AutomaticCanvasSize = Enum.AutomaticSize.Y
		k.CanvasSize = UDim2.new()
	end
	k.Parent = eltern
	UiStil.einsatz(k)
	return k
end

local function liste(eltern, abstand, richtung)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, abstand or 4)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = richtung or Enum.FillDirection.Vertical
	l.Parent = eltern
	return l
end

local function polster(eltern, wert)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, wert)
	p.PaddingLeft = UDim.new(0, wert)
	p.PaddingRight = UDim.new(0, wert)
	p.Parent = eltern
end

local function ueberschrift(eltern, position, text)
	return UiStil.text(eltern, {
		Position = position, Size = UDim2.new(1, -28, 0, 18),
		Font = UiStil.Schrift.Schild, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Titel,
		Text = text,
	})
end

local function leeren(rahmen)
	for _, kind in rahmen:GetChildren() do
		if kind:IsA("GuiObject") then
			kind:Destroy()
		end
	end
end

-- Info-Kasten beim Drüberfahren
local function tipp(element, textFunktion, farbe)
	element.MouseEnter:Connect(function()
		info.zeigen(textFunktion(), farbe)
	end)
	element.MouseLeave:Connect(info.verstecken)
end

---------------------------------------------------------------------
-- AUFBAU
---------------------------------------------------------------------
local LINKS_B, RECHTS_B = 230, 250

-- LINKS: Skills
local skillListe = kasten(inhalt, UDim2.fromOffset(0, 0), UDim2.new(0, LINKS_B, 1, 0), true)
liste(skillListe, 4)
polster(skillListe, 6)

-- MITTE: Details
local mitte = kasten(inhalt, UDim2.fromOffset(LINKS_B + 10, 0), UDim2.new(1, -(LINKS_B + RECHTS_B + 20), 0, 380))
local titel = UiStil.text(mitte, {
	Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 30),
	Font = Enum.Font.Fantasy, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Titel,
})
local beschreibung = UiStil.text(mitte, {
	Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 132), RichText = true,
	TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})
local fassungTitel = ueberschrift(mitte, UDim2.fromOffset(14, 176), "Fassungen")
local fassungReihe = Instance.new("Frame")
fassungReihe.Position = UDim2.fromOffset(14, 198)
fassungReihe.Size = UDim2.new(1, -28, 0, 46)
fassungReihe.BackgroundTransparency = 1
fassungReihe.Parent = mitte
liste(fassungReihe, 6, Enum.FillDirection.Horizontal)

local aktionReihe = Instance.new("Frame")
aktionReihe.Position = UDim2.fromOffset(14, 252)
aktionReihe.Size = UDim2.new(1, -28, 0, 40)
aktionReihe.BackgroundTransparency = 1
aktionReihe.Parent = mitte
liste(aktionReihe, 6, Enum.FillDirection.Horizontal)

ueberschrift(mitte, UDim2.fromOffset(14, 300), "Auf die Leiste legen")
local leistenReihe = Instance.new("Frame")
leistenReihe.Position = UDim2.fromOffset(14, 322)
leistenReihe.Size = UDim2.new(1, -28, 0, 44)
leistenReihe.BackgroundTransparency = 1
leistenReihe.Parent = mitte
liste(leistenReihe, 6, Enum.FillDirection.Horizontal)

-- MITTE UNTEN: Verstärkungen
local untenTitel = UiStil.text(inhalt, {
	Position = UDim2.fromOffset(LINKS_B + 10, 388), Size = UDim2.new(1, -(LINKS_B + RECHTS_B + 20), 0, 18),
	Font = UiStil.Schrift.Schild, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Titel,
})
local verstListe = kasten(inhalt, UDim2.fromOffset(LINKS_B + 10, 410), UDim2.new(1, -(LINKS_B + RECHTS_B + 20), 1, -410), true)
local verstGitter = Instance.new("UIGridLayout")
verstGitter.CellSize = UDim2.fromOffset(170, 46)
verstGitter.CellPadding = UDim2.fromOffset(6, 6)
verstGitter.SortOrder = Enum.SortOrder.LayoutOrder
verstGitter.Parent = verstListe
polster(verstListe, 6)

-- RECHTS: rohe Steine und Werkzeug
local rechts = kasten(inhalt, UDim2.new(1, -RECHTS_B, 0, 0), UDim2.new(0, RECHTS_B, 1, 0), true)
liste(rechts, 4)
polster(rechts, 6)

-- AUSWAHL beim Schleifen: liegt über der Mitte
local auswahl = kasten(inhalt, UDim2.fromOffset(LINKS_B + 10, 0), UDim2.new(1, -(LINKS_B + RECHTS_B + 20), 1, 0))
auswahl.ZIndex = 5
auswahl.Visible = false
auswahl.BackgroundColor3 = Color3.fromRGB(18, 14, 20)
local auswahlTitel = UiStil.text(auswahl, {
	Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -150, 0, 44), ZIndex = 6, RichText = true,
	Font = Enum.Font.Merriweather, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Titel, TextWrapped = true,
})
local auswahlZu -- Knopf "Abbrechen", wird unten gebaut
local auswahlGitter = kasten(auswahl, UDim2.fromOffset(10, 58), UDim2.new(1, -20, 1, -68), true)
auswahlGitter.ZIndex = 6
local auswahlLayout = Instance.new("UIGridLayout")
auswahlLayout.CellSize = UDim2.fromOffset(250, 64)
auswahlLayout.CellPadding = UDim2.fromOffset(8, 8)
auswahlLayout.SortOrder = Enum.SortOrder.LayoutOrder
auswahlLayout.Parent = auswahlGitter
polster(auswahlGitter, 6)

---------------------------------------------------------------------
-- ZUSTAND
---------------------------------------------------------------------
local gewaehlt = nil -- Id des gewählten Skills
local gewaehlteFassung = nil -- gewählte Fassung (1–5)
local schleifen = nil -- { art = "R"/"V", zahl = Stufe/Rang } während die Auswahl offen ist

-- Hauptfarbe eines Skills (größter Element-Anteil)
local function skillFarbe(def)
	local beste, anteil = "Koerper", 0
	for el, a in def.Elemente do
		if a > anteil then
			beste, anteil = el, a
		end
	end
	return Skills.ElementFarben[beste] or F.Text
end

local function verstName(v)
	return v.Name
end

local aktualisieren

---------------------------------------------------------------------
-- AUSWAHL: wozu wird ein roher Stein geschliffen?
---------------------------------------------------------------------
local function auswahlAufbauen()
	leeren(auswahlGitter)
	if not schleifen then
		auswahl.Visible = false
		return
	end
	auswahl.Visible = true
	local schluessel = if schleifen.art == "R" then Edelsteine.runeSchluessel(schleifen.zahl) else Edelsteine.verstSchluessel(schleifen.zahl)
	local beutel = Inventar.json(spieler, "Edelsteine")
	if Edelsteine.anzahl(beutel, schluessel) < 1 then
		schleifen = nil
		auswahl.Visible = false
		return
	end
	auswahlTitel.Text = "<b>" .. Edelsteine.name(schluessel) .. "</b> schleifen zu …"

	local ids = if schleifen.art == "R" then Edelsteine.skillsZumSchleifen(Inventar.skills(spieler), schleifen.zahl)
		else Edelsteine.verstZumSchleifen(Inventar.verstaerkungen(spieler), schleifen.zahl)
	if #ids == 0 then
		UiStil.text(auswahlGitter, {
			Size = UDim2.fromOffset(500, 60), TextColor3 = F.TextLeise, TextSize = 14, ZIndex = 7, TextWrapped = true,
			Text = if schleifen.art == "R"
				then "Du hast schon alle Skills bis zu dieser Stufe. Nimm den rohen Stein, um mit „Stufe +1“ einen Skill zu verbessern."
				else "Du hast schon alle Verstärkungen bis zu diesem Rang. Höhere Ränge findest du in schwereren Gebieten.",
		})
		return
	end
	for i, id in ids do
		local name, unterzeile, farbe, tippText
		if schleifen.art == "R" then
			local def = Skills.Liste[id]
			local stufe = math.min(schleifen.zahl, Edelsteine.hoechsteStufe(spieler:GetAttribute("Stufe") or 1))
			name = def.Name
			unterzeile = table.concat(def.Tags, " · ") .. "  ·  wird Stufe " .. stufe
			farbe = skillFarbe(def)
			tippText = "<b>" .. def.Name .. "</b>\n" .. def.Beschreibung .. "\n\n" .. Skills.werteText(Skills.werte(id, stufe, {}))
		else
			local v = Skills.Verstaerkungen[id]
			name = verstName(v)
			unterzeile = if #v.Passt == 0 then "passt zu allen Skills" else "passt zu: " .. table.concat(v.Passt, ", ")
			farbe = VIOLETT
			tippText = "<b>" .. v.Name .. "</b>\n" .. v.Text
		end
		local k = UiStil.knopf(auswahlGitter, "", function()
			Remotes.Edelstein:FireServer(if schleifen.art == "R" then "Rune" else "Verst", schleifen.zahl, id)
			schleifen = nil
			auswahl.Visible = false
		end, { LayoutOrder = i, ZIndex = 7, BackgroundColor3 = KNOPF })
		UiStil.rahmen(k, farbe:Lerp(Color3.new(0, 0, 0), 0.3), 1)
		UiStil.text(k, {
			Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 22), ZIndex = 8,
			Font = Enum.Font.Garamond, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = farbe, Text = name,
		})
		UiStil.text(k, {
			Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 0, 26), ZIndex = 8, TextWrapped = true,
			TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			TextColor3 = F.TextLeise, Text = unterzeile,
		})
		tipp(k, function()
			return tippText
		end, farbe)
	end
end

auswahlZu = UiStil.knopf(auswahl, "Abbrechen", function()
	schleifen = nil
	auswahl.Visible = false
end, { Position = UDim2.new(1, -130, 0, 12), Size = UDim2.fromOffset(116, 36), ZIndex = 7, BackgroundColor3 = F.KnopfRot, TextSize = 14 })

---------------------------------------------------------------------
-- ALLES NEU ZEICHNEN
---------------------------------------------------------------------
aktualisieren = function()
	if not fenster.Visible then
		return
	end
	local skills = Inventar.skills(spieler)
	local leiste = Inventar.leiste(spieler)
	local beutel = Inventar.json(spieler, "Edelsteine")
	local charStufe = spieler:GetAttribute("Stufe") or 1

	if not gewaehlt or not skills[gewaehlt] then
		gewaehlt = nil
		for _, id in Skills.Reihenfolge do
			if skills[id] then
				gewaehlt = id
				break
			end
		end
	end

	-- LINKS: Skills ---------------------------------------------------
	leeren(skillListe)
	for i, id in Skills.Reihenfolge do
		local daten = skills[id]
		local def = Skills.Liste[id]
		if daten and def then
			local farbe = skillFarbe(def)
			local k = UiStil.knopf(skillListe, "", function()
				gewaehlt = id
				gewaehlteFassung = nil
				aktualisieren()
			end, {
				Size = UDim2.new(1, -12, 0, 56), LayoutOrder = i,
				BackgroundColor3 = if id == gewaehlt then Color3.fromRGB(60, 44, 28) else KNOPF,
			})
			UiStil.rahmen(k, if id == gewaehlt then F.Titel else farbe:Lerp(Color3.new(0, 0, 0), 0.4), 1)
			local platz = table.find(leiste, id)
			UiStil.text(k, {
				Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20),
				Font = Enum.Font.Garamond, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = farbe,
				Text = def.Name .. (if platz then "   [" .. Skills.Tasten[platz] .. "]" else ""),
			})
			UiStil.text(k, {
				Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 14),
				TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
				Text = "Stufe " .. (daten.S or 1) .. " / " .. Skills.MaxStufe .. (if (daten.Q or 0) > 0 then "   ·   Qualität " .. daten.Q .. " %" else ""),
			})
			-- Fassungen als kleine Punkte: gefüllt = Verstärkung steckt drin
			local punkte = Instance.new("Frame")
			punkte.Position = UDim2.new(0, 10, 1, -14)
			punkte.Size = UDim2.new(1, -20, 0, 9)
			punkte.BackgroundTransparency = 1
			punkte.Parent = k
			liste(punkte, 4, Enum.FillDirection.Horizontal)
			for f = 1, Skills.fassungen(daten) do
				local p = Instance.new("Frame")
				p.Size = UDim2.fromOffset(9, 9)
				p.LayoutOrder = f
				p.BackgroundColor3 = if daten.V and daten.V[f] then VIOLETT else Color3.fromRGB(40, 34, 44)
				p.BorderSizePixel = 0
				p.Parent = punkte
				UiStil.ecken(p, 5)
				UiStil.rahmen(p, Color3.fromRGB(120, 95, 170), 1)
			end
		end
	end

	-- RECHTS: rohe Steine und Werkzeug -------------------------------
	leeren(rechts)
	local reihe = 0
	local function zeile(text, farbe)
		reihe += 1
		return UiStil.text(rechts, {
			Size = UDim2.new(1, -12, 0, 20), LayoutOrder = reihe, Text = text,
			Font = UiStil.Schrift.Schild, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = farbe or F.Titel,
		})
	end
	local function steinKnopf(text, anzahl, farbe, beiKlick, tippText)
		reihe += 1
		local k = UiStil.knopf(rechts, text .. "   ×" .. anzahl, beiKlick, {
			Size = UDim2.new(1, -12, 0, 34), LayoutOrder = reihe, TextSize = 13, Font = Enum.Font.Merriweather,
			TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = KNOPF, TextColor3 = farbe,
		})
		local p = Instance.new("UIPadding")
		p.PaddingLeft = UDim.new(0, 10)
		p.Parent = k
		UiStil.rahmen(k, farbe:Lerp(Color3.new(0, 0, 0), 0.4), 1)
		tipp(k, function()
			return tippText
		end, farbe)
	end

	zeile("Rohe Runensteine", TUERKIS)
	local rohR = Edelsteine.rohe(beutel, "R")
	if #rohR == 0 then
		zeile("  keine (Beute, Händler)", F.TextLeise)
	end
	for _, e in rohR do
		steinKnopf("Stufe " .. e.zahl, e.anzahl, TUERKIS, function()
			schleifen = { art = "R", zahl = e.zahl }
			auswahlAufbauen()
		end, "<b>" .. Edelsteine.name(e.schluessel) .. "</b>\nKlick: zu einem neuen Skill schleifen (Skills bis „ab Stufe " .. e.zahl
			.. "“).\nOder einen Skill mit „Stufe +1“ bis auf Stufe " .. e.zahl .. " heben.")
	end
	zeile("Rohe Verstärkungssteine", VIOLETT)
	local rohV = Edelsteine.rohe(beutel, "V")
	if #rohV == 0 then
		zeile("  keine (Beute, Händler)", F.TextLeise)
	end
	for _, e in rohV do
		steinKnopf("Rang " .. (Skills.RangZeichen[e.zahl] or e.zahl), e.anzahl, VIOLETT, function()
			schleifen = { art = "V", zahl = e.zahl }
			auswahlAufbauen()
		end, "<b>" .. Edelsteine.name(e.schluessel) .. "</b>\nKlick: zu einer Verstärkung bis Rang " .. (Skills.RangZeichen[e.zahl] or e.zahl) .. " schleifen.")
	end
	zeile("Werkzeug", F.Titel)
	for _, id in Edelsteine.WarenReihenfolge do
		local ware = Edelsteine.Waren[id]
		reihe += 1
		local t = UiStil.text(rechts, {
			Size = UDim2.new(1, -12, 0, 20), LayoutOrder = reihe, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if Edelsteine.anzahl(beutel, id) > 0 then ware.Farbe else F.TextLeise,
			Text = "  " .. ware.Name .. "  ×" .. Edelsteine.anzahl(beutel, id),
		})
		t.Active = true
		tipp(t, function()
			return "<b>" .. ware.Name .. "</b>\n" .. ware.Text
		end, ware.Farbe)
	end

	-- MITTE: der gewählte Skill ----------------------------------------
	leeren(fassungReihe)
	leeren(aktionReihe)
	leeren(leistenReihe)
	local daten = gewaehlt and skills[gewaehlt]
	local def = gewaehlt and Skills.Liste[gewaehlt]
	if not daten or not def then
		titel.Text = "Keine Skills"
		beschreibung.Text = "Rohe Runensteine findest du bei Monstern oder beim Händler. Schleife sie rechts zu Skills."
		leeren(verstListe)
		auswahlAufbauen()
		return
	end
	local stufe = daten.S or 1
	local w = Skills.werte(gewaehlt, stufe, daten.V, daten.Q)
	titel.Text = def.Name .. "  ·  Stufe " .. stufe
	titel.TextColor3 = skillFarbe(def)
	beschreibung.Text = def.Beschreibung .. '\n<font color="#a0968c">' .. table.concat(def.Tags, " · ") .. "</font>\n\n"
		.. Skills.werteText(w)

	-- Fassungen
	local anzahl = Skills.fassungen(daten)
	fassungTitel.Text = "Fassungen (" .. anzahl .. " / " .. Skills.MaxFassungen .. ")  ·  Fassung anklicken, dann unten eine Verstärkung"
	for f = 1, Skills.MaxFassungen do
		local vid = daten.V and daten.V[f]
		local v = vid and Skills.Verstaerkungen[vid]
		local offen = f <= anzahl
		local k = UiStil.knopf(fassungReihe, if not offen then "🔒" elseif v then verstName(v) else "+ leer", function()
			if offen then
				gewaehlteFassung = if gewaehlteFassung == f then nil else f
				aktualisieren()
			end
		end, {
			Size = UDim2.fromOffset(if offen then 104 else 40, 44), LayoutOrder = f, TextSize = 12, TextWrapped = true,
			BackgroundColor3 = if gewaehlteFassung == f then Color3.fromRGB(70, 52, 30) else KNOPF,
			TextColor3 = if v then VIOLETT elseif offen then F.TextLeise else Color3.fromRGB(90, 80, 70),
		})
		UiStil.rahmen(k, if gewaehlteFassung == f then F.Titel else Color3.fromRGB(110, 80, 170), 1)
		if v then
			tipp(k, function()
				return "<b>" .. v.Name .. "</b>\n" .. v.Text
			end, VIOLETT)
		elseif not offen then
			tipp(k, function()
				return "Gesperrte Fassung.\nMit „Fassung +1“ und einem Fassungsmeißel öffnen."
			end)
		end
	end
	if gewaehlteFassung and daten.V and daten.V[gewaehlteFassung] then
		UiStil.knopf(fassungReihe, "leeren", function()
			Remotes.Verstaerkung:FireServer(gewaehlt, gewaehlteFassung, "")
			gewaehlteFassung = nil
		end, { Size = UDim2.fromOffset(64, 44), LayoutOrder = 9, BackgroundColor3 = F.KnopfRot, TextSize = 12 })
	end

	-- Aktionen: Stufe +1, Fassung +1, Qualität +5 %
	local function aktion(reihenfolge, text, moeglich, beiKlick, tippText)
		local k = UiStil.knopf(aktionReihe, text, beiKlick, {
			Size = UDim2.fromOffset(150, 38), LayoutOrder = reihenfolge, TextSize = 13,
			BackgroundColor3 = if moeglich then F.KnopfGruen else KNOPF,
			TextTransparency = if moeglich then 0 else 0.4,
		})
		tipp(k, function()
			return tippText
		end)
	end
	local neu = stufe + 1
	local stein, steinStufe = Edelsteine.steinFuerStufe(beutel, neu)
	local stufeText
	if stufe >= Skills.MaxStufe then
		stufeText = "Höchste Stufe erreicht."
	elseif charStufe < Skills.charStufeFuer(neu) then
		stufeText = "Für Stufe " .. neu .. " brauchst du Charakterstufe " .. Skills.charStufeFuer(neu) .. "."
	elseif not stein then
		stufeText = "Braucht einen rohen Runenstein ab Stufe " .. neu .. "."
	else
		stufeText = "Verbraucht: roher Runenstein Stufe " .. steinStufe .. "."
	end
	aktion(1, "Stufe +1", stein ~= nil and stufe < Skills.MaxStufe and charStufe >= Skills.charStufeFuer(neu), function()
		Remotes.Edelstein:FireServer("Stufe", gewaehlt)
	end, "<b>Stufe " .. stufe .. " → " .. math.min(neu, Skills.MaxStufe) .. "</b>\nJede Stufe: +12 % mehr Schaden.\n" .. stufeText)

	local meissel = Edelsteine.meisselFuer(anzahl)
	aktion(2, "Fassung +1", meissel ~= nil and Edelsteine.anzahl(beutel, meissel) > 0, function()
		Remotes.Edelstein:FireServer("Fassung", gewaehlt)
	end, if meissel then "<b>" .. anzahl .. " → " .. (anzahl + 1) .. " Fassungen</b>\nVerbraucht: " .. Edelsteine.Waren[meissel].Name
		.. " (hast " .. Edelsteine.anzahl(beutel, meissel) .. ")" else "Schon " .. Skills.MaxFassungen .. " Fassungen.")

	local q = daten.Q or 0
	aktion(3, "Qualität +5 %", q < Skills.MaxQualitaet and Edelsteine.anzahl(beutel, "Schleifstaub") > 0, function()
		Remotes.Edelstein:FireServer("Qualitaet", gewaehlt)
	end, "<b>Qualität " .. q .. " %</b> (höchstens " .. Skills.MaxQualitaet .. " %)\nJe 1 % = 1 % mehr Schaden.\nVerbraucht: Schleifstaub (hast "
		.. Edelsteine.anzahl(beutel, "Schleifstaub") .. ")")

	-- Leisten-Knöpfe
	for platz = 1, Skills.PlaetzeLeiste do
		local liegtHier = leiste[platz] == gewaehlt
		local anderer = Skills.Liste[leiste[platz] or ""]
		local k = UiStil.knopf(leistenReihe, Skills.Tasten[platz], function()
			Remotes.SkillLegen:FireServer(platz, if liegtHier then "" else gewaehlt) -- nochmal klicken = herunternehmen
		end, {
			Size = UDim2.fromOffset(70, 42), LayoutOrder = platz, Font = Enum.Font.Merriweather, TextSize = 15,
			BackgroundColor3 = if liegtHier then F.KnopfGruen else KNOPF,
		})
		tipp(k, function()
			return "Platz <b>" .. Skills.Tasten[platz] .. "</b>\nJetzt: " .. (if anderer then anderer.Name else "leer")
				.. (if liegtHier then "\nKlick = herunternehmen" else "\nKlick = " .. def.Name .. " hierher legen")
		end)
	end

	-- UNTEN: alle Verstärkungen ------------------------------------------
	leeren(verstListe)
	local besitz = Inventar.verstaerkungen(spieler)
	untenTitel.Text = if gewaehlteFassung then "Klicke eine passende Verstärkung für Fassung " .. gewaehlteFassung .. " von " .. def.Name
		else "Deine Verstärkungen (erst oben eine Fassung wählen)"
	if #besitz == 0 then
		UiStil.text(verstListe, {
			Size = UDim2.fromOffset(500, 40), TextColor3 = F.TextLeise, TextSize = 13,
			Text = "Noch keine Verstärkungen. Schleife rechts einen rohen Verstärkungsstein.",
		})
	end
	-- Familien, die schon in diesem Skill stecken (außer in der gewählten Fassung)
	local familienImSkill = {}
	for f, vid in daten.V or {} do
		if f ~= gewaehlteFassung then
			familienImSkill[Skills.familie(vid)] = vid
		end
	end
	for i, vid in Skills.VerstaerkungReihenfolge do
		local v = Skills.Verstaerkungen[vid]
		if v and table.find(besitz, vid) then
			local familieBelegt = familienImSkill[Skills.familie(vid)]
			local passt = Skills.passt(gewaehlt, vid) and (not familieBelegt or familieBelegt == vid)
			local benutzt = Inventar.verstBenutztIn(spieler, vid)
			local k = UiStil.knopf(verstListe, "", function()
				if gewaehlteFassung and passt then
					Remotes.Verstaerkung:FireServer(gewaehlt, gewaehlteFassung, vid)
					gewaehlteFassung = nil
				end
			end, {
				LayoutOrder = i,
				BackgroundColor3 = if passt then Color3.fromRGB(36, 28, 44) else Color3.fromRGB(22, 19, 18),
			})
			UiStil.rahmen(k, if passt then Color3.fromRGB(150, 110, 230) else Color3.fromRGB(60, 50, 60), 1)
			UiStil.text(k, {
				Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 18),
				Font = Enum.Font.Merriweather, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = if passt then Color3.fromRGB(190, 160, 255) else Color3.fromRGB(110, 100, 110),
				Text = v.Name,
			})
			UiStil.text(k, {
				Position = UDim2.fromOffset(8, 23), Size = UDim2.new(1, -16, 0, 18),
				TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
				Text = if benutzt then "steckt in: " .. Skills.Liste[benutzt].Name
					elseif familieBelegt and familieBelegt ~= vid then "Familie schon im Skill"
					elseif passt then "frei" else "passt nicht",
			})
			tipp(k, function()
				local passtText = if #v.Passt == 0 then "Passt zu allen Skills" else "Passt zu: " .. table.concat(v.Passt, ", ")
				return "<b>" .. v.Name .. "</b>\n" .. v.Text .. '\n<font color="#a0968c">' .. passtText
					.. "\nJede Verstärkung steckt nur in einem Skill. Aus einer Familie (z. B. I und II) nur eine pro Skill.</font>"
			end, VIOLETT)
		end
	end

	auswahlAufbauen()
end

local function umschalten()
	fenster.Visible = not fenster.Visible
	gewaehlteFassung = nil
	schleifen = nil
	auswahl.Visible = false
	info.verstecken()
	aktualisieren()
end

UiStil.menueKnopf(spieler, "Fertigkeiten (G)", 2, umschalten)
UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.G then
		umschalten()
	end
end)
fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
for _, attribut in { "Skills", "Leiste", "Verstaerkungen", "Edelsteine", "Stufe" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
