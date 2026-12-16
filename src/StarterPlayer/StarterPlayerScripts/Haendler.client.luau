-- Haendler.client.luau
-- Der Händler in der Lobby (hingehen und F drücken, oder Knopf im Menü).
-- Drei Bereiche:
--   * Ausbildung: dauerhafte Verbesserungen für Schaden und Leben (werden teurer)
--   * Währung: die einfachen Sorten für den Amboss (Funkenstaub, Glimmsplitter, Härteöl, Nietblech)
--   * Rohe Steine: roher Runenstein (Stufe 1) und roher Verstärkungsstein (Rang I)

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local Waehrung = require(ReplicatedStorage.Waehrung)
local Edelsteine = require(ReplicatedStorage.Edelsteine)
local UiStil = require(ReplicatedStorage.UiStil)
local Upgrades = require(ReplicatedStorage.Upgrades)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local gold = spieler:WaitForChild("leaderstats"):WaitForChild("Gold")
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "HaendlerFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = spieler:WaitForChild("PlayerGui")

local fenster, inhalt = UiStil.fenster(gui, "HÄNDLER", 760, 520, "links") -- Panel am linken Rand (Inventar geht rechts gleichzeitig auf)
local info = UiStil.infoKasten(gui)

local goldText = UiStil.text(inhalt, {
	Size = UDim2.new(1, 0, 0, 22), Font = Enum.Font.Merriweather, TextSize = 16,
	TextColor3 = Color3.fromRGB(255, 210, 80),
})

-- Eine Spalte mit Überschrift und Liste
local function spalte(x, breite, titel)
	UiStil.text(inhalt, {
		Position = UDim2.fromOffset(x, 28), Size = UDim2.fromOffset(breite, 24),
		Font = UiStil.Schrift.Schild, TextSize = 18, TextColor3 = F.GoldHell, Text = UiStil.gross(titel),
	})
	local linie = UiStil.trenner(inhalt, 54, 0)
	linie.Position = UDim2.fromOffset(x + breite / 2, 54)
	linie.Size = UDim2.fromOffset(breite * 0.8, 1)
	local liste = Instance.new("ScrollingFrame")
	liste.Position = UDim2.fromOffset(x, 62)
	liste.Size = UDim2.new(0, breite, 1, -62)
	liste.BackgroundTransparency = 1
	liste.ScrollBarThickness = 4
	liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
	liste.CanvasSize = UDim2.new()
	liste.Parent = inhalt
	local anordnung = Instance.new("UIListLayout")
	anordnung.Padding = UDim.new(0, 6)
	anordnung.SortOrder = Enum.SortOrder.LayoutOrder
	anordnung.Parent = liste
	return liste
end

local ausbildung = spalte(0, 230, "Ausbildung")
local materialien = spalte(244, 230, "Währung")
local runen = spalte(488, 248, "Rohe Steine")

local angebote = {} -- { knopf, preis = function() }

local function angebot(eltern, reihenfolge, text, farbe, preis, beiKlick, infoText)
	local k = UiStil.knopf(eltern, "", beiKlick, {
		Size = UDim2.new(1, -6, 0, 52), LayoutOrder = reihenfolge, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = Color3.fromRGB(32, 26, 21),
	})
	local polster = Instance.new("UIPadding")
	polster.PaddingLeft = UDim.new(0, 10)
	polster.Parent = k
	UiStil.rahmen(k, farbe, 1)
	if infoText then
		k.MouseEnter:Connect(function()
			info.zeigen(infoText(), farbe)
		end)
		k.MouseLeave:Connect(info.verstecken)
	end
	table.insert(angebote, { knopf = k, text = text, preis = preis })
	return k
end

-- AUSBILDUNG (die alten Shop-Upgrades)
for i, art in { "Schaden", "Leben" } do
	angebot(ausbildung, i, function()
		local stufe = spieler:GetAttribute(art .. "Stufe") or 0
		if art == "Schaden" then
			return "⚔ Schwertkunst  (Stufe " .. stufe .. ")\n+" .. Einstellungen.SchadenProStufe .. " Grundschaden"
		end
		return "❤ Abhärtung  (Stufe " .. stufe .. ")\n+" .. Einstellungen.LebenProStufe .. " Leben"
	end, if art == "Schaden" then Color3.fromRGB(220, 120, 80) else Color3.fromRGB(200, 60, 60), function()
		return Upgrades.preis(art, spieler:GetAttribute(art .. "Stufe") or 0)
	end, function()
		Remotes.UpgradeKaufen:FireServer(art)
	end)
end

-- WÄHRUNG: nur die einfachen Sorten (alles mit Preis in Waehrung.luau). Kostbare Währung gibt es nur als Beute.
for i, name in Waehrung.Haendler do
	local def = Waehrung.Liste[name]
	angebot(materialien, i, function()
		return def.Name .. "  (hast " .. (Inventar.material(spieler)[name] or 0) .. ")"
	end, def.Farbe, function()
		return Waehrung.Preise[name]
	end, function()
		Remotes.HaendlerKaufen:FireServer("Material", name)
	end, function()
		return "<b>" .. def.Name .. "</b>\n" .. def.Text
	end)
end

-- ROHE STEINE: werden im Fenster "Fertigkeiten" (Taste G) zu Skills und Verstärkungen geschliffen
local function edelsteinAngebot(reihenfolge, schluessel, preis, farbe, text)
	angebot(runen, reihenfolge, function()
		return Edelsteine.name(schluessel) .. "\n(hast " .. Edelsteine.anzahl(Inventar.json(spieler, "Edelsteine"), schluessel) .. ")"
	end, farbe, function()
		return preis
	end, function()
		Remotes.HaendlerKaufen:FireServer("Edelstein", schluessel)
	end, function()
		return "<b>" .. Edelsteine.name(schluessel) .. "</b>\n" .. text
	end)
end
edelsteinAngebot(1, "R1", Edelsteine.PreisRune1, Edelsteine.FarbeRune,
	"Mit Taste G zu einem neuen Skill schleifen (nur Skills ab Stufe 1) oder einen Skill auf Stufe 2 heben.\n"
		.. "Bessere rohe Runensteine findest du in schwereren Gebieten.")
edelsteinAngebot(2, "V1", Edelsteine.PreisVerst1, Edelsteine.FarbeVerst,
	"Mit Taste G zu einer Verstärkung von Rang I schleifen. Rang II und III gibt es nur als Beute.")
local function runenAufbauen() end -- früher: Liste aller Skills (jetzt feste Angebote)

local function aktualisieren()
	if not fenster.Visible then
		return
	end
	goldText.Text = "Dein Gold: " .. gold.Value
	for _, a in angebote do
		local preis = a.preis()
		a.knopf.Text = a.text() .. "   ·   " .. preis .. " Gold"
		local kaufbar = gold.Value >= preis
		a.knopf.TextTransparency = if kaufbar then 0 else 0.45
	end
end

local function oeffnen()
	if spieler:GetAttribute("ImLevel") then
		return
	end
	fenster.Visible = true
	runenAufbauen()
	aktualisieren()
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "HaendlerPrompt" then
		oeffnen()
	end
end)
UiStil.menueKnopf(spieler, "Händler", 0, function()
	if fenster.Visible then
		fenster.Visible = false
	else
		oeffnen()
	end
end, true) -- true = nur in der Lobby sichtbar

fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
gold.Changed:Connect(aktualisieren)
for _, attribut in { "SchadenStufe", "LebenStufe", "Material", "Edelsteine" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
spieler:GetAttributeChangedSignal("Skills"):Connect(function()
	if fenster.Visible then
		runenAufbauen()
		aktualisieren()
	end
end)
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
	end
end)
