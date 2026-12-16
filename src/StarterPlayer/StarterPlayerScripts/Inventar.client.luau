-- Inventar.client.luau
-- Das Inventar-Fenster (Taste I oder Knopf im Lobby-Menü):
--   links:  die vier Ausrüstungsplätze (Waffe, Helm, Brustpanzer, Ring) und alle Charakterwerte
--   rechts: alle gefundenen Items mit ihren Eigenschaften, zum Anlegen oder Verkaufen
-- Schließen: nochmal I, das X oben rechts oder Esc. Im Level ist das Inventar zu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local UiStil = require(ReplicatedStorage.UiStil)
local Werte = require(ReplicatedStorage.Werte)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "InventarFenster"
gui.ResetOnSpawn = false
gui.Parent = spieler:WaitForChild("PlayerGui")

local fenster, inhalt = UiStil.fenster(gui, "INVENTAR", 820, 540)

-- Linke Spalte: Ausrüstung und Werte
local links = Instance.new("ScrollingFrame")
links.Size = UDim2.new(0, 290, 1, 0)
links.BackgroundTransparency = 1
links.ScrollBarThickness = 4
links.AutomaticCanvasSize = Enum.AutomaticSize.Y
links.CanvasSize = UDim2.new()
links.Parent = inhalt
local linksListe = Instance.new("UIListLayout")
linksListe.Padding = UDim.new(0, 6)
linksListe.SortOrder = Enum.SortOrder.LayoutOrder
linksListe.Parent = links

-- Rechte Spalte: Itemliste
local rechts = Instance.new("ScrollingFrame")
rechts.Position = UDim2.fromOffset(300, 0)
rechts.Size = UDim2.new(1, -300, 1, 0)
rechts.BackgroundTransparency = 1
rechts.ScrollBarThickness = 6
rechts.AutomaticCanvasSize = Enum.AutomaticSize.Y
rechts.CanvasSize = UDim2.new()
rechts.Parent = inhalt
local rechtsListe = Instance.new("UIListLayout")
rechtsListe.Padding = UDim.new(0, 6)
rechtsListe.SortOrder = Enum.SortOrder.LayoutOrder
rechtsListe.Parent = rechts

-- Text für alle Zeilen eines Items: Grundwert und Eigenschaften
local function itemBeschreibung(item)
	local zeilen = {}
	local grund = Items.grundText(item)
	if grund ~= "" then
		table.insert(zeilen, grund)
	end
	for _, mod in item.Mods do
		table.insert(zeilen, Items.modText(mod))
	end
	return zeilen
end

-- Ein Kästchen mit Item-Name (in Seltenheitsfarbe) und Beschreibung
local function itemKasten(eltern, item, ueberschrift, reihenfolge, breiteAbzug)
	local s = item and Einstellungen.Seltenheiten[item.Seltenheit] or nil
	local zeilen = if item then itemBeschreibung(item) else { "(leer)" }
	local hoehe = 26 + #zeilen * 16 + (if ueberschrift then 16 else 0)

	local kasten = Instance.new("Frame")
	kasten.Size = UDim2.new(1, -(breiteAbzug or 6), 0, hoehe)
	kasten.BackgroundColor3 = F.Feld
	kasten.LayoutOrder = reihenfolge
	kasten.Parent = eltern
	UiStil.ecken(kasten, 6)
	if s then
		UiStil.rahmen(kasten, s.Farbe, 1)
	end

	local platzRechts = if breiteAbzug == 12 then 150 else 16 -- in der Liste rechts Platz für die Knöpfe
	local y = 4
	if ueberschrift then
		UiStil.text(kasten, {
			Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, 14),
			TextSize = 12, TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Left,
			Text = ueberschrift,
		})
		y += 16
	end
	UiStil.text(kasten, {
		Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -platzRechts, 0, 20),
		Font = Enum.Font.Fantasy, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if s then s.Farbe else F.TextLeise, TextTruncate = Enum.TextTruncate.AtEnd,
		Text = if item then item.Name else "(nichts angelegt)",
	})
	y += 22
	if item then
		for _, zeile in zeilen do
			UiStil.text(kasten, {
				Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, 16),
				TextSize = 13, TextColor3 = Color3.fromRGB(140, 170, 255), TextXAlignment = Enum.TextXAlignment.Left,
				Text = zeile,
			})
			y += 16
		end
	end
	return kasten
end

local function leeren(rahmen)
	for _, kind in rahmen:GetChildren() do
		if not kind:IsA("UIListLayout") then
			kind:Destroy()
		end
	end
end

local function aktualisieren()
	if not fenster.Visible then
		return
	end
	leeren(links)
	leeren(rechts)

	-- AUSRÜSTUNG
	local angelegt = Inventar.angelegt(spieler)
	for i, platz in Items.Plaetze do
		itemKasten(links, angelegt[platz], Items.PlatzNamen[platz], i)
	end

	-- WERTE
	local w = Werte.berechnen(spieler)
	local klasse = Werte.klasse(spieler:GetAttribute("Klasse"))
	local werteText = table.concat({
		"Klasse: " .. (if klasse then klasse.Name else "keine"),
		"Stufe: " .. (spieler:GetAttribute("Stufe") or 1),
		"Schaden pro Schlag: " .. w.Schaden,
		"Kritische Treffer: " .. w.Krit .. " %",
		"Angriffstempo: " .. math.floor(w.Angriffstempo * 100) .. " %",
		"Lebensraub: " .. w.Lebensraub .. " %",
		"Leben: " .. w.Leben,
		"Mana: " .. w.Mana .. "  (+" .. w.ManaReg .. " pro Sekunde)",
		"Rüstung: " .. w.Ruestung .. "  (hält " .. math.floor(w.Schutz * 100) .. " % Schaden ab)",
		"Laufgeschwindigkeit: " .. math.floor(w.Tempo / Einstellungen.LaufTempo * 100) .. " %",
	}, "\n")
	local werteKasten = Instance.new("Frame")
	werteKasten.Size = UDim2.new(1, -6, 0, 190)
	werteKasten.BackgroundColor3 = F.Feld
	werteKasten.LayoutOrder = 10
	werteKasten.Parent = links
	UiStil.ecken(werteKasten, 6)
	UiStil.text(werteKasten, {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12),
		TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Text = werteText,
	})

	-- ITEMLISTE: sortiert nach Art, dann nach Seltenheit (seltene zuerst)
	local liste = Inventar.lesen(spieler)
	local reihenfolgeArt = {}
	for i, platz in Items.Plaetze do
		reihenfolgeArt[platz] = i
	end
	table.sort(liste, function(a, b)
		if a.Typ ~= b.Typ then
			return (reihenfolgeArt[a.Typ] or 9) < (reihenfolgeArt[b.Typ] or 9)
		end
		return a.Seltenheit > b.Seltenheit
	end)

	UiStil.text(rechts, {
		Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 0, TextColor3 = F.TextLeise,
		Text = #liste .. " / " .. Einstellungen.InventarPlaetze .. " Plätze belegt",
	})
	if #liste == 0 then
		UiStil.text(rechts, {
			Size = UDim2.new(1, 0, 0, 60), LayoutOrder = 1, TextColor3 = F.TextLeise,
			Text = "Noch keine Items. Besiege Monster, manchmal lassen sie etwas fallen!",
		})
	end
	for i, item in liste do
		local kasten = itemKasten(rechts, item, Items.PlatzNamen[item.Typ], i, 12)
		kasten.Size = UDim2.new(1, -12, 0, math.max(kasten.Size.Y.Offset + 4, 68))
		local istAn = Inventar.istAngelegt(spieler, item.Id)
		if istAn then
			UiStil.text(kasten, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(90, 20),
				Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(120, 220, 120),
				Text = "angelegt",
			})
		else
			UiStil.knopf(kasten, "Anlegen", function()
				Remotes.Ausruesten:FireServer(item.Id)
			end, {
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(90, 26),
				BackgroundColor3 = F.KnopfGruen,
			})
		end
		UiStil.knopf(kasten, "Verkaufen (" .. Items.wert(item) .. ")", function()
			Remotes.Verkaufen:FireServer(item.Id)
		end, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 36), Size = UDim2.fromOffset(130, 26),
			BackgroundColor3 = F.KnopfRot, TextSize = 13,
		})
	end
end

local function umschalten()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
		return -- im Kampf ist das Inventar zu
	end
	fenster.Visible = not fenster.Visible
	aktualisieren()
end

UiStil.menueKnopf(spieler, "Inventar (I)", 1, umschalten)

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.I then
		umschalten()
	elseif eingabe.KeyCode == Enum.KeyCode.Escape then
		fenster.Visible = false
	end
end)

for _, attribut in { "Inventar", "Ausruestung", "W_Schaden", "W_Leben", "Stufe", "Klasse", "Passiv" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
	end
end)
