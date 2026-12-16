-- Fertigkeiten.client.luau
-- Das Fertigkeiten-Fenster (Taste G oder Knopf im Lobby-Menü).
--   links:  alle Runensteine (Skills), die man besitzt, mit Stufe und Erfahrung
--   rechts: der gewählte Skill: Beschreibung, Werte, Plätze für Verstärkungen
--           und Knöpfe, um ihn auf einen Platz der Leiste zu legen (LMT, RMT, Q, E, R, F)
--   unten:  alle gefundenen Verstärkungen
--
-- Verstärkung einsetzen (nur in der Lobby):
--   1. Skill links wählen   2. rechts auf einen Verstärkungsplatz klicken
--   3. unten auf eine passende Verstärkung klicken.  Leeren: Platz wählen, dann "Platz leeren".
-- Jede Verstärkung kann nur in EINEM Skill stecken. Steckt sie woanders, wird sie dort herausgenommen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Inventar = require(ReplicatedStorage.Inventar)
local Skills = require(ReplicatedStorage.Skills)
local UiStil = require(ReplicatedStorage.UiStil)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "FertigkeitenFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = spieler:WaitForChild("PlayerGui")

local fenster, inhalt = UiStil.fenster(gui, "FERTIGKEITEN", 900, 600)
local info = UiStil.infoKasten(gui)

-- LINKS: Liste der Skills
local liste = Instance.new("ScrollingFrame")
liste.Size = UDim2.new(0, 260, 1, -150)
liste.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
liste.ScrollBarThickness = 4
liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
liste.CanvasSize = UDim2.new()
liste.Parent = inhalt
UiStil.ecken(liste, 8)
local listeAnordnung = Instance.new("UIListLayout")
listeAnordnung.Padding = UDim.new(0, 4)
listeAnordnung.SortOrder = Enum.SortOrder.LayoutOrder
listeAnordnung.Parent = liste
local listePolster = Instance.new("UIPadding")
listePolster.PaddingTop = UDim.new(0, 6)
listePolster.PaddingLeft = UDim.new(0, 6)
listePolster.Parent = liste

-- RECHTS: Details
local details = Instance.new("Frame")
details.Position = UDim2.fromOffset(272, 0)
details.Size = UDim2.new(1, -272, 1, -150)
details.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
details.Parent = inhalt
UiStil.ecken(details, 8)

local titel = UiStil.text(details, {
	Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 30),
	Font = Enum.Font.Fantasy, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Titel,
})
local beschreibung = UiStil.text(details, {
	Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 150), RichText = true,
	TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})

UiStil.text(details, {
	Position = UDim2.fromOffset(14, 196), Size = UDim2.new(1, -28, 0, 18),
	Font = Enum.Font.Merriweather, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
	Text = "Verstärkungen (mehr Plätze ab Skill-Stufe 4 und 7)",
})
local verstPlaetze = Instance.new("Frame")
verstPlaetze.Position = UDim2.fromOffset(14, 218)
verstPlaetze.Size = UDim2.new(1, -28, 0, 48)
verstPlaetze.BackgroundTransparency = 1
verstPlaetze.Parent = details
local verstAnordnung = Instance.new("UIListLayout")
verstAnordnung.FillDirection = Enum.FillDirection.Horizontal
verstAnordnung.Padding = UDim.new(0, 8)
verstAnordnung.SortOrder = Enum.SortOrder.LayoutOrder
verstAnordnung.Parent = verstPlaetze

UiStil.text(details, {
	Position = UDim2.fromOffset(14, 280), Size = UDim2.new(1, -28, 0, 18),
	Font = Enum.Font.Merriweather, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
	Text = "Auf die Leiste legen",
})
local leistenKnoepfe = Instance.new("Frame")
leistenKnoepfe.Position = UDim2.fromOffset(14, 302)
leistenKnoepfe.Size = UDim2.new(1, -28, 0, 44)
leistenKnoepfe.BackgroundTransparency = 1
leistenKnoepfe.Parent = details
local leistenAnordnung = Instance.new("UIListLayout")
leistenAnordnung.FillDirection = Enum.FillDirection.Horizontal
leistenAnordnung.Padding = UDim.new(0, 6)
leistenAnordnung.SortOrder = Enum.SortOrder.LayoutOrder
leistenAnordnung.Parent = leistenKnoepfe

-- UNTEN: Verstärkungen
local untenTitel = UiStil.text(inhalt, {
	Position = UDim2.new(0, 0, 1, -142), Size = UDim2.new(1, 0, 0, 18),
	Font = Enum.Font.Merriweather, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
	Text = "Deine Verstärkungen",
})
local verstListe = Instance.new("ScrollingFrame")
verstListe.Position = UDim2.new(0, 0, 1, -120)
verstListe.Size = UDim2.new(1, 0, 0, 120)
verstListe.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
verstListe.ScrollBarThickness = 4
verstListe.AutomaticCanvasSize = Enum.AutomaticSize.Y
verstListe.CanvasSize = UDim2.new()
verstListe.Parent = inhalt
UiStil.ecken(verstListe, 8)
local verstGitter = Instance.new("UIGridLayout")
verstGitter.CellSize = UDim2.fromOffset(166, 50)
verstGitter.CellPadding = UDim2.fromOffset(6, 6)
verstGitter.SortOrder = Enum.SortOrder.LayoutOrder
verstGitter.Parent = verstListe
local verstPolster = Instance.new("UIPadding")
verstPolster.PaddingTop = UDim.new(0, 6)
verstPolster.PaddingLeft = UDim.new(0, 6)
verstPolster.Parent = verstListe

local gewaehlt = nil -- Id des gewählten Skills
local gewaehlterPlatz = nil -- gewählter Verstärkungsplatz (1–3)

local function leeren(rahmen)
	for _, kind in rahmen:GetChildren() do
		if kind:IsA("GuiObject") then
			kind:Destroy()
		end
	end
end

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

local aktualisieren

aktualisieren = function()
	if not fenster.Visible then
		return
	end
	local skills = Inventar.skills(spieler)
	local leiste = Inventar.leiste(spieler)
	local imLevel = spieler:GetAttribute("ImLevel") == true

	-- Gewählten Skill prüfen (oder den ersten nehmen)
	if not gewaehlt or not skills[gewaehlt] then
		gewaehlt = nil
		for _, id in Skills.Reihenfolge do
			if skills[id] then
				gewaehlt = id
				break
			end
		end
	end

	-- LINKS: Liste
	leeren(liste)
	for i, id in Skills.Reihenfolge do
		local daten = skills[id]
		local def = Skills.Liste[id]
		if daten and def then
			local farbe = skillFarbe(def)
			local k = UiStil.knopf(liste, "", function()
				gewaehlt = id
				gewaehlterPlatz = nil
				aktualisieren()
			end, {
				Size = UDim2.new(1, -12, 0, 54), LayoutOrder = i,
				BackgroundColor3 = if id == gewaehlt then Color3.fromRGB(60, 44, 28) else Color3.fromRGB(28, 22, 18),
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
				Text = "Stufe " .. (daten.S or 1) .. " / " .. Skills.MaxStufe,
			})
			-- Erfahrungsbalken des Skills
			local balken = Instance.new("Frame")
			balken.Position = UDim2.new(0, 10, 1, -10)
			balken.Size = UDim2.new(1, -20, 0, 4)
			balken.BackgroundColor3 = Color3.fromRGB(10, 8, 7)
			balken.BorderSizePixel = 0
			balken.Parent = k
			local fuell = Instance.new("Frame")
			local anteil = if (daten.S or 1) >= Skills.MaxStufe then 1 else (daten.E or 0) / Skills.erfahrungFuer(daten.S or 1)
			fuell.Size = UDim2.fromScale(math.clamp(anteil, 0, 1), 1)
			fuell.BackgroundColor3 = Color3.fromRGB(200, 160, 60)
			fuell.BorderSizePixel = 0
			fuell.Parent = balken
		end
	end

	-- RECHTS: Details
	leeren(verstPlaetze)
	leeren(leistenKnoepfe)
	local daten = gewaehlt and skills[gewaehlt]
	local def = gewaehlt and Skills.Liste[gewaehlt]
	if not daten or not def then
		titel.Text = "Keine Skills"
		beschreibung.Text = "Runensteine findest du bei Monstern oder beim Händler."
		return
	end
	local w = Skills.werte(gewaehlt, daten.S, daten.V)
	titel.Text = def.Name .. "  ·  Stufe " .. (daten.S or 1)
	titel.TextColor3 = skillFarbe(def)
	beschreibung.Text = def.Beschreibung .. '\n<font color="#a0968c">' .. table.concat(def.Tags, " · ") .. "</font>\n\n"
		.. Skills.werteText(w)

	-- Verstärkungsplätze
	local anzahl = Skills.verstPlaetze(daten.S or 1)
	for platz = 1, 3 do
		local vid = daten.V and daten.V[platz]
		local v = vid and Skills.Verstaerkungen[vid]
		local offen = platz <= anzahl
		local k = UiStil.knopf(verstPlaetze, if not offen then "🔒 ab Stufe " .. (if platz == 2 then 4 else 7)
			elseif v then v.Name else "+ leer", function()
			if not offen then
				return
			end
			gewaehlterPlatz = if gewaehlterPlatz == platz then nil else platz
			aktualisieren()
		end, {
			Size = UDim2.fromOffset(170, 44), LayoutOrder = platz, TextSize = 13,
			BackgroundColor3 = if gewaehlterPlatz == platz then Color3.fromRGB(70, 52, 30) else Color3.fromRGB(28, 22, 18),
			TextColor3 = if v then Color3.fromRGB(170, 130, 255) elseif offen then F.TextLeise else Color3.fromRGB(90, 80, 70),
		})
		UiStil.rahmen(k, if gewaehlterPlatz == platz then F.Titel else Color3.fromRGB(110, 80, 170), 1)
		if v then
			k.MouseEnter:Connect(function()
				info.zeigen("<b>" .. v.Name .. "</b>\n" .. v.Text, Color3.fromRGB(170, 130, 255))
			end)
			k.MouseLeave:Connect(info.verstecken)
		end
	end
	if gewaehlterPlatz and daten.V and daten.V[gewaehlterPlatz] and not imLevel then
		UiStil.knopf(verstPlaetze, "Platz leeren", function()
			Remotes.Verstaerkung:FireServer(gewaehlt, gewaehlterPlatz, "")
			gewaehlterPlatz = nil
		end, { Size = UDim2.fromOffset(110, 44), LayoutOrder = 9, BackgroundColor3 = F.KnopfRot, TextSize = 13 })
	end

	-- Leisten-Knöpfe
	for platz = 1, Skills.PlaetzeLeiste do
		local liegtHier = leiste[platz] == gewaehlt
		local anderer = Skills.Liste[leiste[platz] or ""]
		local k = UiStil.knopf(leistenKnoepfe, Skills.Tasten[platz], function()
			if liegtHier then
				Remotes.SkillLegen:FireServer(platz, "") -- nochmal klicken = herunternehmen
			else
				Remotes.SkillLegen:FireServer(platz, gewaehlt)
			end
		end, {
			Size = UDim2.fromOffset(78, 42), LayoutOrder = platz, Font = Enum.Font.Merriweather, TextSize = 15,
			BackgroundColor3 = if liegtHier then F.KnopfGruen else Color3.fromRGB(28, 22, 18),
		})
		k.MouseEnter:Connect(function()
			info.zeigen("Platz <b>" .. Skills.Tasten[platz] .. "</b>\nJetzt: " .. (if anderer then anderer.Name else "leer")
				.. (if liegtHier then "\nKlick = herunternehmen" else "\nKlick = " .. def.Name .. " hierher legen"))
		end)
		k.MouseLeave:Connect(info.verstecken)
	end

	-- UNTEN: alle Verstärkungen
	leeren(verstListe)
	local besitz = Inventar.verstaerkungen(spieler)
	untenTitel.Text = if imLevel then "Deine Verstärkungen (einsetzen nur in der Lobby)"
		elseif gewaehlterPlatz then "Klicke eine passende Verstärkung für Platz " .. gewaehlterPlatz .. " von " .. def.Name
		else "Deine Verstärkungen (erst oben einen Platz wählen)"
	if #besitz == 0 then
		UiStil.text(verstListe, {
			Size = UDim2.fromOffset(500, 40), TextColor3 = F.TextLeise, TextSize = 13,
			Text = "Noch keine Verstärkungen. Monster lassen sie selten fallen (violette Lichtsäule).",
		})
	end
	for i, vid in Skills.VerstaerkungReihenfolge do
		local v = Skills.Verstaerkungen[vid]
		if v and table.find(besitz, vid) then
			local passt = Skills.passt(gewaehlt, vid)
			local benutzt = Inventar.verstBenutztIn(spieler, vid)
			local k = UiStil.knopf(verstListe, "", function()
				if gewaehlterPlatz and passt and not imLevel then
					Remotes.Verstaerkung:FireServer(gewaehlt, gewaehlterPlatz, vid)
					gewaehlterPlatz = nil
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
				Position = UDim2.fromOffset(8, 24), Size = UDim2.new(1, -16, 0, 20),
				TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
				Text = if benutzt then "steckt in: " .. Skills.Liste[benutzt].Name elseif passt then "frei" else "passt nicht",
			})
			k.MouseEnter:Connect(function()
				local passtText = if #v.Passt == 0 then "Passt zu allen Skills" else "Passt zu: " .. table.concat(v.Passt, ", ")
				info.zeigen("<b>" .. v.Name .. "</b>\n" .. v.Text .. '\n<font color="#a0968c">' .. passtText .. "</font>", Color3.fromRGB(170, 130, 255))
			end)
			k.MouseLeave:Connect(info.verstecken)
		end
	end
end

local function umschalten()
	fenster.Visible = not fenster.Visible
	gewaehlterPlatz = nil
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
for _, attribut in { "Skills", "Leiste", "Verstaerkungen", "ImLevel" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
