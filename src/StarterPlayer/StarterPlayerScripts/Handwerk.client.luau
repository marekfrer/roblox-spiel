-- Handwerk.client.luau
-- Der AMBOSS in der Lobby (hingehen und F drücken).
--   Links:  Items aus dem Inventar. Klick = auswählen.
--   Mitte:  das gewählte Item mit allen Details (Item-Level, Stufen T1–T6, Spannen, Vorsilben/Nachsilben).
--   Rechts: alle Währungen. Klick = auf das gewählte Item anwenden.
--           Heller Rand = passt auf dieses Item, blass = passt nicht (Maus drauf zeigt warum).
-- Was jede Währung macht: Waehrung.luau (Texte), Handwerkskunst.luau (Wirkung, Server).

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HandwerkRegeln = require(ReplicatedStorage.HandwerkRegeln)
local Inventar = require(ReplicatedStorage.Inventar)
local Klaenge = require(ReplicatedStorage.Klaenge)
local UiStil = require(ReplicatedStorage.UiStil)
local Waehrung = require(ReplicatedStorage.Waehrung)
local ItemAnzeige = require(script.Parent:WaitForChild("ItemAnzeige"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "HandwerkFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = spieler:WaitForChild("PlayerGui")

local SPALTEN, ZEILEN, ZELLE = 8, 10, 40
local LINKS_B = SPALTEN * (ZELLE + 3)
local MITTE_X, MITTE_B = LINKS_B + 22, 340
local RECHTS_X = MITTE_X + MITTE_B + 18
local W_SPALTEN, W_ZELLE = 4, 58
local RECHTS_B = W_SPALTEN * (W_ZELLE + 4)
local HOEHE = 520
local fenster, inhalt = UiStil.fenster(gui, "AMBOSS", RECHTS_X + RECHTS_B + 24, HOEHE)
local info = UiStil.infoKasten(gui)

local function ueberschrift(x, breite, text)
	UiStil.text(inhalt, {
		Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(breite, 20), Font = UiStil.Schrift.Schild,
		TextSize = 17, TextColor3 = F.GoldHell, Text = UiStil.gross(text),
	})
end

---------------------------------------------------------------------
-- LINKS: Items
---------------------------------------------------------------------
ueberschrift(0, LINKS_B, "Item wählen")
local raster = Instance.new("ScrollingFrame")
raster.Position = UDim2.fromOffset(0, 26)
raster.Size = UDim2.new(0, LINKS_B + 8, 1, -26)
raster.BackgroundTransparency = 1
raster.ScrollBarThickness = 4
raster.AutomaticCanvasSize = Enum.AutomaticSize.Y
raster.CanvasSize = UDim2.new()
raster.Parent = inhalt

---------------------------------------------------------------------
-- MITTE: das gewählte Item
---------------------------------------------------------------------
ueberschrift(MITTE_X, MITTE_B, "Werkstück")
local mitte = Instance.new("Frame")
mitte.Position = UDim2.fromOffset(MITTE_X, 26)
mitte.Size = UDim2.new(0, MITTE_B, 1, -80)
mitte.Parent = inhalt
UiStil.einsatz(mitte)
-- Aufleuchten nach jedem Handwerk (ein heller Rahmen, der schnell verblasst)
local blitz = Instance.new("Frame")
blitz.Size = UDim2.fromScale(1, 1)
blitz.BackgroundColor3 = Color3.fromRGB(255, 230, 160)
blitz.BackgroundTransparency = 1
blitz.BorderSizePixel = 0
blitz.ZIndex = 5
blitz.Parent = mitte
UiStil.ecken(blitz, 4)

local textRahmen = Instance.new("ScrollingFrame")
textRahmen.Position = UDim2.fromOffset(10, 8)
textRahmen.Size = UDim2.new(1, -16, 1, -16)
textRahmen.BackgroundTransparency = 1
textRahmen.ScrollBarThickness = 3
textRahmen.AutomaticCanvasSize = Enum.AutomaticSize.Y
textRahmen.CanvasSize = UDim2.new()
textRahmen.Parent = mitte
local itemText = UiStil.text(textRahmen, {
	Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, RichText = true, TextWrapped = true,
	TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	Text = "Wähle links ein Item.",
})

-- Ergebniszeile unter dem Werkstück (was die letzte Währung gemacht hat)
local ergebnis = UiStil.text(inhalt, {
	Position = UDim2.new(0, MITTE_X, 1, -50), Size = UDim2.fromOffset(MITTE_B - 110, 46), TextSize = 13,
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise, RichText = true,
	Text = "",
})

local ausgewaehlt = nil

local zerlegen = UiStil.knopf(inhalt, "Zerlegen", function()
	if ausgewaehlt then
		Remotes.Handwerk:FireServer(ausgewaehlt, "Zerlegen")
		ausgewaehlt = nil
	end
end, {
	Position = UDim2.new(0, MITTE_X + MITTE_B - 100, 1, -46), Size = UDim2.fromOffset(100, 40), TextSize = 14,
	BackgroundColor3 = F.KnopfRot,
})
zerlegen.MouseEnter:Connect(function()
	info.zeigen("Das Item verschwindet. Du bekommst Splitter (10 = 1 ganze Währung) und bei Waffen/Rüstung "
		.. "Härteöl oder Nietblech. Je seltener das Item, desto mehr.", nil, "Zerlegen")
end)
zerlegen.MouseLeave:Connect(info.verstecken)

---------------------------------------------------------------------
-- RECHTS: Währung
---------------------------------------------------------------------
ueberschrift(RECHTS_X, RECHTS_B, "Währung")
local waehrungRaster = Instance.new("ScrollingFrame")
waehrungRaster.Position = UDim2.fromOffset(RECHTS_X, 26)
waehrungRaster.Size = UDim2.new(0, RECHTS_B + 8, 1, -26)
waehrungRaster.BackgroundTransparency = 1
waehrungRaster.ScrollBarThickness = 4
waehrungRaster.AutomaticCanvasSize = Enum.AutomaticSize.Y
waehrungRaster.CanvasSize = UDim2.new()
waehrungRaster.Parent = inhalt
local wGitter = Instance.new("UIGridLayout")
wGitter.CellSize = UDim2.fromOffset(W_ZELLE, W_ZELLE)
wGitter.CellPadding = UDim2.fromOffset(4, 4)
wGitter.SortOrder = Enum.SortOrder.LayoutOrder
wGitter.Parent = waehrungRaster

local aktualisieren -- wird unten festgelegt

local function aktuellesItem()
	return ausgewaehlt and Inventar.finden(Inventar.lesen(spieler), ausgewaehlt)
end

local function waehrungAufbauen(item)
	for _, kind in waehrungRaster:GetChildren() do
		if kind:IsA("GuiObject") then
			kind:Destroy()
		end
	end
	local beutel = Inventar.material(spieler)
	for i, id in Waehrung.Reihenfolge do
		local anzahl = beutel[id] or 0
		local def = Waehrung.Liste[id]
		local grund = if item then HandwerkRegeln.pruefen(item, id) else "Wähle zuerst ein Item."
		if def.Splitter then
			grund = "Splitter wendet man nicht an: " .. def.Noetig .. " Stück werden von selbst zu 1 " .. Waehrung.Liste[def.Ergibt].Name .. "."
		end
		local knopf, strich = ItemAnzeige.waehrungFeld(waehrungRaster, id, anzahl, UDim2.fromOffset(W_ZELLE, W_ZELLE), info,
			function(waehrungId)
				if not ausgewaehlt then
					return
				end
				Remotes.Handwerk:FireServer(ausgewaehlt, waehrungId)
			end,
			function()
				if anzahl <= 0 then
					return '<font color="#e0463c">Du hast keine.</font>'
				end
				if grund then
					return '<font color="#e0463c">' .. grund .. "</font>"
				end
				return '<font color="#78e678">Klick: auf das Werkstück anwenden.</font>'
			end)
		knopf.LayoutOrder = i
		local nutzbar = item ~= nil and grund == nil and anzahl > 0
		if nutzbar then
			strich.Color = def.Farbe
			strich.Thickness = 2
		end
		knopf.AutoButtonColor = nutzbar
	end
end

---------------------------------------------------------------------
-- AUFFRISCHEN
---------------------------------------------------------------------
aktualisieren = function()
	if not fenster.Visible then
		return
	end
	local liste = ItemAnzeige.sortieren(Inventar.lesen(spieler))
	ItemAnzeige.raster(raster, liste, SPALTEN * ZEILEN, ZELLE, function(item)
		ausgewaehlt = item.Id
		ergebnis.Text = ""
		aktualisieren()
	end, info, function(item)
		return item.Id == ausgewaehlt
	end)
	local item = ausgewaehlt and Inventar.finden(liste, ausgewaehlt)
	if not item then
		ausgewaehlt = nil
		itemText.Text = "Wähle links ein Item aus deinem Inventar.\n\n"
			.. '<font color="#a0968c">Währung findest du bei Monstern (wertvolle haben eine Lichtsäule), '
			.. "beim Zerlegen (Splitter) und einfache auch beim Händler.\n\n"
			.. "So geht's:\n• Gewöhnlich → Magisch: Funkenstaub\n• Magisch → Selten: Kronsiegel oder Essenz\n"
			.. "• Mehr Eigenschaften: Glimmsplitter (magisch), Sternträne (selten)\n"
			.. "• Item-Level bestimmt die besten möglichen Stufen (T1 = beste).</font>"
	else
		local farbe = ItemAnzeige.farbe(item)
		itemText.Text = string.format('<font size="18" color="%s"><b>%s</b></font>\n', UiStil.hex(farbe), item.Name or "?")
			.. ItemAnzeige.text(item, nil, true, true)
	end
	zerlegen.TextTransparency = if item then 0 else 0.5
	waehrungAufbauen(item)
end

-- Ergebnis vom Server: aufleuchten, Klang, Text
Remotes:WaitForChild("HandwerkErgebnis").OnClientEvent:Connect(function(itemId, waehrungId, zerstoert, text)
	local def = Waehrung.Liste[waehrungId]
	ergebnis.Text = text or ""
	if zerstoert then
		Klaenge.spielen("Splitter", { lautstaerke = 0.8 })
		if ausgewaehlt == itemId then
			ausgewaehlt = nil
		end
		return
	end
	-- Item wurde besser: Farbe der Währung blitzt über dem Werkstück auf
	blitz.BackgroundColor3 = if def then def.Farbe else Color3.new(1, 1, 1)
	blitz.BackgroundTransparency = 0.55
	TweenService:Create(blitz, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	local wert = def and def.Wert or 1
	Klaenge.spielen(if wert >= 4 then "Jubel" else "Stufe", { lautstaerke = 0.6, tempo = 0.9 + wert * 0.08 })
	Klaenge.spielen("Treffer", { lautstaerke = 0.35, tempo = 1.4 }) -- Hammerschlag auf dem Amboss
	local item = aktuellesItem()
	if item and (item.Seltenheit or 1) == 4 and waehrungId == "Schicksalsmuenze" then
		Klaenge.spielen("BeuteSelten", { lautstaerke = 0.9 })
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "AmbossPrompt" then
		fenster.Visible = true
		aktualisieren()
	end
end)
fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
for _, attribut in { "Inventar", "Material", "Ausruestung" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
	end
end)
