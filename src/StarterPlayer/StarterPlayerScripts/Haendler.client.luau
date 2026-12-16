-- Haendler.client.luau
-- Der Händler in der Lobby (hingehen und F drücken, oder Knopf im Menü).
-- Drei Bereiche:
--   * Ausbildung: dauerhafte Verbesserungen für Schaden und Leben (werden teurer)
--   * Währung: die einfachen Sorten für den Amboss (Funkenstaub, Glimmsplitter, Härteöl, Nietblech)
--   * Runensteine: neue Skills, die man noch nicht hat

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local Waehrung = require(ReplicatedStorage.Waehrung)
local Skills = require(ReplicatedStorage.Skills)
local UiStil = require(ReplicatedStorage.UiStil)
local Upgrades = require(ReplicatedStorage.Upgrades)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local gold = spieler:WaitForChild("leaderstats"):WaitForChild("Gold")
local F = UiStil.Farben
local RUNENSTEIN_PREIS = 150 -- muss zu Shop.server.luau passen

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
local runen = spalte(488, 248, "Runensteine")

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

-- RUNENSTEINE: alle Skills, die man noch nicht hat
local function runenAufbauen()
	for _, kind in runen:GetChildren() do
		if kind:IsA("GuiButton") or kind:IsA("TextLabel") then
			kind:Destroy()
		end
	end
	for i = #angebote, 1, -1 do
		if angebote[i].rune then
			table.remove(angebote, i)
		end
	end
	local hat = Inventar.skills(spieler)
	local anzahl = 0
	for i, id in Skills.Reihenfolge do
		local def = Skills.Liste[id]
		if def and not hat[id] then
			anzahl += 1
			local farbe = Skills.AttributFarben[def.Attribut] or F.Text
			local k = angebot(runen, i, function()
				return "Runenstein: " .. def.Name .. "\n" .. def.Typ .. " · " .. table.concat(def.Tags, ", ")
			end, farbe, function()
				return RUNENSTEIN_PREIS
			end, function()
				Remotes.HaendlerKaufen:FireServer("Runenstein", id)
			end, function()
				return "<b>" .. def.Name .. "</b>\n" .. def.Beschreibung .. "\n\n" .. Skills.werteText(Skills.werte(id, 1, {}))
			end)
			angebote[#angebote].rune = true
			k.LayoutOrder = i
		end
	end
	if anzahl == 0 then
		UiStil.text(runen, {
			Size = UDim2.new(1, -6, 0, 50), TextColor3 = F.TextLeise, TextSize = 13,
			Text = "Du hast schon alle Runensteine. Gut gemacht!",
		})
	end
end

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
for _, attribut in { "SchadenStufe", "LebenStufe", "Material" } do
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
