-- Handel.client.luau
-- Das HANDELSFENSTER auf dem Gerät (der Server prüft alles, siehe Handel.server.luau).
--   * Anfrage bekommen: Kästchen oben mit "Annehmen" / "Ablehnen"
--   * Fenster: links DEIN Angebot, rechts das des anderen, unten dein Inventar und deine Währung.
--       Klick auf ein Item im Inventar = ins Angebot legen, Klick im Angebot = wieder herausnehmen.
--       Linksklick auf Währung = 1 dazu, Rechtsklick = 1 weg. Gold ins Feld tippen und Enter.
--   * "Einverstanden": Erst wenn beide grün sind, wird getauscht. Jede Änderung setzt beide zurück.
-- Handelsanfragen schickt man im Gruppenfenster (Taste L) mit dem Knopf "Handeln".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gruppenregeln = require(ReplicatedStorage.Gruppenregeln)
local Inventar = require(ReplicatedStorage.Inventar)
local UiStil = require(ReplicatedStorage.UiStil)
local Waehrung = require(ReplicatedStorage.Waehrung)
local ItemAnzeige = require(script.Parent:WaitForChild("ItemAnzeige"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "HandelFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Parent = spieler:WaitForChild("PlayerGui")

local ZELLE = 40
local SPALTEN = 6
local SEITE = SPALTEN * (ZELLE + 3)
local BREITE = SEITE * 2 + 60
local fenster, inhalt = UiStil.fenster(gui, "HANDEL", BREITE, 560)
fenster:SetAttribute("NichtSchliessen", true) -- Esc schließt den Handel nicht aus Versehen (Abbrechen-Knopf benutzen)
local info = UiStil.infoKasten(gui)

local stand = nil -- letzter Stand vom Server

---------------------------------------------------------------------
-- AUFBAU
---------------------------------------------------------------------
local function ueberschrift(x, y, text)
	return UiStil.text(inhalt, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(SEITE, 20),
		Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.GoldHell, Text = text,
	})
end
local function rahmen(x, y, hoehe)
	local r = Instance.new("Frame")
	r.Position = UDim2.fromOffset(x, y)
	r.Size = UDim2.fromOffset(SEITE, hoehe)
	r.BackgroundColor3 = Color3.fromRGB(14, 12, 10)
	r.BackgroundTransparency = 0.2
	r.Parent = inhalt
	UiStil.ecken(r, 4)
	return r
end

local X_RECHTS = SEITE + 36
local meinTitel = ueberschrift(0, 0, "DEIN ANGEBOT")
local seinTitel = ueberschrift(X_RECHTS, 0, "ANGEBOT")
local meinRaster = rahmen(0, 24, 2 * (ZELLE + 3))
local seinRaster = rahmen(X_RECHTS, 24, 2 * (ZELLE + 3))
local meineWerte = UiStil.text(inhalt, {
	Position = UDim2.fromOffset(0, 116), Size = UDim2.fromOffset(SEITE, 34), TextSize = 13, TextWrapped = true,
	TextColor3 = F.Text, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Text = "",
})
local seineWerte = UiStil.text(inhalt, {
	Position = UDim2.fromOffset(X_RECHTS, 116), Size = UDim2.fromOffset(SEITE, 34), TextSize = 13, TextWrapped = true,
	TextColor3 = F.Text, TextXAlignment = Enum.TextXAlignment.Left, RichText = true, Text = "",
})
local meinHaken = UiStil.text(inhalt, {
	Position = UDim2.fromOffset(0, 150), Size = UDim2.fromOffset(SEITE, 18), TextSize = 14, Font = UiStil.Schrift.Fett, Text = "",
})
local seinHaken = UiStil.text(inhalt, {
	Position = UDim2.fromOffset(X_RECHTS, 150), Size = UDim2.fromOffset(SEITE, 18), TextSize = 14, Font = UiStil.Schrift.Fett, Text = "",
})
UiStil.text(inhalt, {
	Position = UDim2.fromOffset(SEITE + 4, 50), Size = UDim2.fromOffset(28, 40),
	Font = UiStil.Schrift.Fett, TextSize = 24, TextColor3 = F.Gold, Text = "⇄",
})
UiStil.trenner(inhalt, 176, 0.9)

-- Unten: Inventar (links) und Währung + Gold (rechts)
ueberschrift(0, 186, "DEIN INVENTAR  (Klick = anbieten)")
local inventarListe = Instance.new("ScrollingFrame")
inventarListe.Position = UDim2.fromOffset(0, 210)
inventarListe.Size = UDim2.fromOffset(SEITE + 10, 4 * (ZELLE + 3))
inventarListe.BackgroundTransparency = 1
inventarListe.BorderSizePixel = 0
inventarListe.ScrollBarThickness = 6
inventarListe.AutomaticCanvasSize = Enum.AutomaticSize.Y
inventarListe.CanvasSize = UDim2.new()
inventarListe.Parent = inhalt

ueberschrift(X_RECHTS, 186, "WÄHRUNG  (Links +1, Rechts −1)")
local waehrungRaster = Instance.new("ScrollingFrame")
waehrungRaster.Position = UDim2.fromOffset(X_RECHTS, 210)
waehrungRaster.Size = UDim2.fromOffset(SEITE + 10, 3 * (ZELLE + 3))
waehrungRaster.BackgroundTransparency = 1
waehrungRaster.BorderSizePixel = 0
waehrungRaster.ScrollBarThickness = 6
waehrungRaster.AutomaticCanvasSize = Enum.AutomaticSize.Y
waehrungRaster.CanvasSize = UDim2.new()
waehrungRaster.Parent = inhalt
local wGitter = Instance.new("UIGridLayout")
wGitter.CellSize = UDim2.fromOffset(ZELLE, ZELLE)
wGitter.CellPadding = UDim2.fromOffset(3, 3)
wGitter.SortOrder = Enum.SortOrder.LayoutOrder
wGitter.Parent = waehrungRaster

UiStil.text(inhalt, {
	Position = UDim2.fromOffset(X_RECHTS, 210 + 3 * (ZELLE + 3) + 8), Size = UDim2.fromOffset(60, 28),
	TextSize = 14, TextColor3 = F.GoldHell, TextXAlignment = Enum.TextXAlignment.Left, Text = "Gold:",
})
local goldFeld = Instance.new("TextBox")
goldFeld.Position = UDim2.fromOffset(X_RECHTS + 56, 210 + 3 * (ZELLE + 3) + 8)
goldFeld.Size = UDim2.fromOffset(120, 28)
goldFeld.BackgroundColor3 = Color3.fromRGB(14, 12, 10)
goldFeld.TextColor3 = F.Text
goldFeld.Font = UiStil.Schrift.Fett
goldFeld.TextSize = 15
goldFeld.Text = "0"
goldFeld.ClearTextOnFocus = false
goldFeld.Parent = inhalt
UiStil.ecken(goldFeld, 4)
UiStil.rahmen(goldFeld, F.BronzeDunkel, 1)
goldFeld.FocusLost:Connect(function()
	local zahl = tonumber(goldFeld.Text) or 0
	Remotes.Handel:FireServer("gold", math.max(0, math.floor(zahl)))
end)

-- Knöpfe unten
local okKnopf = UiStil.knopf(inhalt, "Einverstanden", function()
	Remotes.Handel:FireServer("einverstanden")
end, {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -4), Size = UDim2.fromOffset(190, 38),
	BackgroundColor3 = F.KnopfGruen,
})
UiStil.knopf(inhalt, "Abbrechen", function()
	stand = nil
	Remotes.Handel:FireServer("abbrechen")
	fenster.Visible = false
end, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -4), Size = UDim2.fromOffset(150, 38),
	BackgroundColor3 = F.KnopfRot,
})
local hinweis = UiStil.text(inhalt, {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(300, 20),
	TextSize = 12, TextColor3 = F.TextLeise, Text = "",
})

---------------------------------------------------------------------
-- ANZEIGEN
---------------------------------------------------------------------
local function werteText(angebot)
	local teile = {}
	if angebot.gold and angebot.gold > 0 then
		table.insert(teile, '<font color="#ffd250">' .. angebot.gold .. " Gold</font>")
	end
	for _, id in Waehrung.Reihenfolge do
		local menge = angebot.waehrung and angebot.waehrung[id]
		if menge and menge > 0 then
			table.insert(teile, menge .. "× " .. Waehrung.Liste[id].Name)
		end
	end
	return if #teile > 0 then table.concat(teile, ", ") else '<font color="#8c8278">kein Gold, keine Währung</font>'
end

local function zeichnen()
	if not stand then
		return
	end
	local partner = stand.partner
	seinTitel.Text = "ANGEBOT VON " .. string.upper(if typeof(partner) == "Instance" then partner.DisplayName else "?")
	meinTitel.Text = "DEIN ANGEBOT  (" .. #stand.mein.items .. " / " .. Gruppenregeln.HandelMaxItems .. ")"
	ItemAnzeige.raster(meinRaster, stand.mein.items, 2 * SPALTEN, ZELLE, function(item)
		info.verstecken()
		Remotes.Handel:FireServer("item", item.Id)
	end, info)
	ItemAnzeige.raster(seinRaster, stand.sein.items, 2 * SPALTEN, ZELLE, nil, info)
	meineWerte.Text = werteText(stand.mein)
	seineWerte.Text = werteText(stand.sein)
	meinHaken.Text = if stand.okMein then "✓ Du bist einverstanden" else "Du bist noch nicht einverstanden"
	meinHaken.TextColor3 = if stand.okMein then Color3.fromRGB(120, 230, 120) else F.TextLeise
	seinHaken.Text = if stand.okSein then "✓ Einverstanden" else "Noch nicht einverstanden"
	seinHaken.TextColor3 = if stand.okSein then Color3.fromRGB(120, 230, 120) else F.TextLeise
	okKnopf.Text = if stand.okMein then "Zurücknehmen" else "Einverstanden"
	if not goldFeld:IsFocused() then
		goldFeld.Text = tostring(stand.mein.gold or 0)
	end

	-- Inventar: nur Items, die noch nicht angeboten sind
	local angeboten = {}
	for _, item in stand.mein.items do
		angeboten[item.Id] = true
	end
	local frei = {}
	for _, item in ItemAnzeige.sortieren(Inventar.lesen(spieler)) do
		if not angeboten[item.Id] then
			table.insert(frei, item)
		end
	end
	ItemAnzeige.raster(inventarListe, frei, 4 * SPALTEN, ZELLE, function(item)
		info.verstecken()
		Remotes.Handel:FireServer("item", item.Id)
	end, info, function(item)
		return Inventar.istAngelegt(spieler, item.Id) -- angelegte Items kann man nicht handeln
	end)

	-- Währung
	for _, kind in waehrungRaster:GetChildren() do
		if kind:IsA("GuiObject") then
			kind:Destroy()
		end
	end
	local material = Inventar.material(spieler)
	local nr = 0
	for _, id in Waehrung.Reihenfolge do
		local habe = material[id] or 0
		if habe > 0 then
			nr += 1
			local imAngebot = (stand.mein.waehrung and stand.mein.waehrung[id]) or 0
			local knopf = ItemAnzeige.waehrungFeld(waehrungRaster, id, habe - imAngebot, UDim2.fromOffset(ZELLE, ZELLE), info, function()
				Remotes.Handel:FireServer("waehrung", id, 1)
			end, function()
				return if imAngebot > 0 then ("Im Angebot: " .. imAngebot) else "Linksklick: 1 anbieten"
			end)
			knopf.LayoutOrder = nr
			knopf.MouseButton2Click:Connect(function()
				Remotes.Handel:FireServer("waehrung", id, -1)
			end)
		end
	end
end

-- Kurze Sperre nach jeder Änderung: Knopf ausgrauen und Sekunden anzeigen
task.spawn(function()
	while true do
		task.wait(0.2)
		if fenster.Visible and stand then
			local rest = (stand.sperreBis or 0) - workspace:GetServerTimeNow()
			if rest > 0 then
				hinweis.Text = string.format("Angebot geändert – warte %.0f s", math.ceil(rest))
				okKnopf.AutoButtonColor = false
				okKnopf.TextTransparency = 0.5
			else
				hinweis.Text = if stand.okSein and not stand.okMein then "Der andere wartet auf dich!" else ""
				okKnopf.AutoButtonColor = true
				okKnopf.TextTransparency = 0
			end
		end
	end
end)

---------------------------------------------------------------------
-- ANFRAGE (Kästchen oben)
---------------------------------------------------------------------
local anfrage = Instance.new("Frame")
anfrage.Name = "Handelsanfrage"
anfrage.AnchorPoint = Vector2.new(0.5, 0)
anfrage.Position = UDim2.new(0.5, 0, 0, 236)
anfrage.Size = UDim2.fromOffset(360, 104)
anfrage.BackgroundColor3 = F.Hintergrund
anfrage.Visible = false
anfrage:SetAttribute("Fenster", true)
anfrage.Parent = gui
UiStil.ecken(anfrage, 6)
UiStil.verzieren(anfrage)
local anfrageText = UiStil.text(anfrage, {
	Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 40), TextWrapped = true,
	Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.GoldHell, Text = "",
})
local anfrageVon, anfrageNummer = nil, 0
UiStil.knopf(anfrage, "Annehmen", function()
	if anfrageVon then
		Remotes.Handel:FireServer("annehmen", anfrageVon)
	end
	anfrage.Visible = false
end, { Position = UDim2.new(0, 12, 1, -44), Size = UDim2.new(0.5, -18, 0, 32), BackgroundColor3 = F.KnopfGruen })
UiStil.knopf(anfrage, "Ablehnen", function()
	if anfrageVon then
		Remotes.Handel:FireServer("ablehnen", anfrageVon)
	end
	anfrage.Visible = false
end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -44), Size = UDim2.new(0.5, -18, 0, 32), BackgroundColor3 = F.KnopfRot })

---------------------------------------------------------------------
-- NACHRICHTEN VOM SERVER
---------------------------------------------------------------------
Remotes.Handel.OnClientEvent:Connect(function(art, daten)
	if art == "anfrage" and typeof(daten) == "Instance" then
		anfrageVon = daten
		anfrageNummer += 1
		local nummer = anfrageNummer
		anfrageText.Text = daten.DisplayName .. " möchte mit dir handeln."
		anfrage.Visible = true
		UiStil.klang("Oeffnen")
		task.delay(Gruppenregeln.HandelAnfrageDauer, function()
			if anfrageNummer == nummer then
				anfrage.Visible = false
			end
		end)
	elseif art == "stand" and typeof(daten) == "table" then
		stand = daten
		if not fenster.Visible then
			fenster.Visible = true
		end
		zeichnen()
	elseif art == "ende" then
		stand = nil
		fenster.Visible = false
		info.verstecken()
		-- (Den Grund zeigt der Server als normale Nachricht in der Bildmitte)
	end
end)

-- Fenster über die Raute oben rechts geschlossen = Handel abbrechen
fenster:GetPropertyChangedSignal("Visible"):Connect(function()
	if not fenster.Visible and stand then
		stand = nil
		Remotes.Handel:FireServer("abbrechen")
	end
	info.verstecken()
end)

-- Inventar oder Währung ändern sich → neu zeichnen
for _, attribut in { "Inventar", "Material", "Ausruestung" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(function()
		if fenster.Visible then
			zeichnen()
		end
	end)
end
