-- Klassenwahl.client.luau
-- Beim ersten Spielen wählt man eine Klasse. In der Lobby kann man sie über das Menü
-- wechseln (dann wird der Passivbaum zurückgesetzt, weil jede Klasse woanders startet).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Items = require(ReplicatedStorage.Items)
local Skills = require(ReplicatedStorage.Skills)
local UiStil = require(ReplicatedStorage.UiStil)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "Klassenwahl"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10 -- über allem anderen
gui.Parent = spieler:WaitForChild("PlayerGui")

-- Dunkler Hintergrund über dem ganzen Bildschirm
local schleier = Instance.new("Frame")
schleier.Size = UDim2.fromScale(1, 1)
schleier.BackgroundColor3 = Color3.new(0, 0, 0)
schleier.BackgroundTransparency = 0.25
schleier.Visible = false
schleier:SetAttribute("Fenster", true) -- Maus frei, solange die Auswahl offen ist
schleier.Parent = gui

UiStil.text(schleier, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 0), Size = UDim2.fromOffset(700, 50),
	Font = Enum.Font.Fantasy, TextSize = 40, TextColor3 = F.GoldHell, Text = UiStil.gesperrt("Wähle deine Klasse"),
	TextStrokeTransparency = 0.5,
})
local hinweis = UiStil.text(schleier, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 52), Size = UDim2.fromOffset(700, 24),
	TextColor3 = F.TextLeise, Text = "",
})

local karten = Instance.new("Frame")
karten.AnchorPoint = Vector2.new(0.5, 0.5)
karten.Position = UDim2.fromScale(0.5, 0.55)
karten.Size = UDim2.fromOffset(4 * 240 + 3 * 16, 380)
karten.BackgroundTransparency = 1
karten.Parent = schleier
local anordnung = Instance.new("UIListLayout")
anordnung.FillDirection = Enum.FillDirection.Horizontal
anordnung.Padding = UDim.new(0, 16)
anordnung.Parent = karten

for _, klasse in Einstellungen.Klassen do
	local karte = Instance.new("Frame")
	karte.Size = UDim2.fromOffset(240, 380)
	karte.BackgroundColor3 = F.Hintergrund
	karte.Parent = karten
	UiStil.ecken(karte, 6)
	UiStil.verzieren(karte) -- Zierrahmen mit Eckbeschlägen
	UiStil.rahmen(karte, klasse.Farbe:Lerp(F.Bronze, 0.4), 2) -- Hauptrand in Klassenfarbe
	-- farbiger Schein von oben in der Klassenfarbe
	local schein = Instance.new("Frame")
	schein.Size = UDim2.new(1, 0, 0, 120)
	schein.BackgroundColor3 = klasse.Farbe
	schein.BorderSizePixel = 0
	schein.Parent = karte
	UiStil.ecken(schein, 6)
	local scheinVerlauf = Instance.new("UIGradient")
	scheinVerlauf.Rotation = 90
	scheinVerlauf.Transparency = NumberSequence.new(0.8, 1)
	scheinVerlauf.Parent = schein
	UiStil.trenner(karte, 52, 0.8)

	UiStil.text(karte, {
		Position = UDim2.fromOffset(10, 12), Size = UDim2.new(1, -20, 0, 36),
		Font = Enum.Font.Fantasy, TextSize = 30, TextColor3 = klasse.Farbe, Text = klasse.Name,
	})
	UiStil.text(karte, {
		Position = UDim2.fromOffset(14, 56), Size = UDim2.new(1, -28, 0, 90),
		TextSize = 15, TextYAlignment = Enum.TextYAlignment.Top, Text = klasse.Beschreibung,
	})
	-- Attribute (Kraft / Gewandtheit / Geist) als farbige Zeile
	local attr = {}
	for _, name in { "Kraft", "Gewandtheit", "Geist" } do
		local farbe = Skills.AttributFarben[name] or F.Text
		table.insert(attr, string.format('<font color="%s">%s %d</font>', UiStil.hex(farbe), name, klasse.Attribute[name] or 0))
	end
	UiStil.text(karte, {
		Position = UDim2.fromOffset(10, 146), Size = UDim2.new(1, -20, 0, 20),
		TextSize = 14, RichText = true, Font = Enum.Font.Merriweather, Text = table.concat(attr, "  "),
	})
	-- Start-Skill der Klasse
	local start = Skills.Liste[klasse.StartSkill]
	UiStil.text(karte, {
		Position = UDim2.fromOffset(14, 290), Size = UDim2.new(1, -28, 0, 30),
		Font = UiStil.Schrift.Schild, TextSize = 15, TextColor3 = F.GoldHell, TextYAlignment = Enum.TextYAlignment.Top,
		Text = "Start-Skill: " .. (if start then start.Name else "?"),
	})
	-- Grundwerte der Klasse auflisten
	local zeilen = {}
	for art, wert in klasse.Werte do
		table.insert(zeilen, Items.modText({ A = art, W = wert }))
	end
	table.sort(zeilen)
	UiStil.text(karte, {
		Position = UDim2.fromOffset(14, 174), Size = UDim2.new(1, -28, 0, 110),
		TextSize = 14, TextColor3 = Color3.fromRGB(140, 170, 255), TextYAlignment = Enum.TextYAlignment.Top,
		Text = table.concat(zeilen, "\n"),
	})
	UiStil.knopf(karte, "Wählen", function()
		Remotes.KlasseWaehlen:FireServer(klasse.Id)
		schleier.Visible = false
	end, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(180, 40),
		Font = Enum.Font.Fantasy, TextSize = 22, BackgroundColor3 = klasse.Farbe:Lerp(Color3.new(0, 0, 0), 0.5),
	})
end

-- Schließen-Knopf (nur, wenn man schon eine Klasse hat)
local schliessen = UiStil.knopf(schleier, "Abbrechen", function()
	schleier.Visible = false
end, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.55, 205), Size = UDim2.fromOffset(160, 36),
	BackgroundColor3 = F.KnopfRot,
})

local function zeigen()
	if spieler:GetAttribute("ImLevel") then
		return
	end
	local hatKlasse = (spieler:GetAttribute("Klasse") or "") ~= ""
	hinweis.Text = if hatKlasse
		then "Achtung: Beim Wechsel wird dein Passivbaum zurückgesetzt (kostenlos neu verteilen)."
		else "Jede Klasse hat eigene Stärken, einen eigenen Start-Skill und einen eigenen Startpunkt im Passivbaum."
	schliessen.Visible = hatKlasse
	schleier:SetAttribute("NichtSchliessen", not hatKlasse) -- ohne Klasse kann Esc nicht schließen
	schleier.Visible = true
end

UiStil.menueKnopf(spieler, "Klasse wechseln", 4, zeigen, true) -- nur in der Lobby

-- Neuer Spieler ohne Klasse: Auswahl sofort zeigen, sobald der Spielstand geladen ist
local function pruefen()
	if spieler:GetAttribute("DatenGeladen") and (spieler:GetAttribute("Klasse") or "") == "" then
		zeigen()
	end
end
spieler:GetAttributeChangedSignal("DatenGeladen"):Connect(pruefen)
pruefen()
