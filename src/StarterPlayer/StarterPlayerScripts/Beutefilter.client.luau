-- Beutefilter.client.luau
-- Fenster für den BEUTEFILTER (Taste O oder Knopf "Filter" im Inventar).
-- Hier stellt man ein, welche Beute am Boden angezeigt wird. Ausgeblendetes liegt trotzdem da
-- und sein Name erscheint, wenn man ALT hält. So bleibt der Bildschirm später im Spiel übersichtlich.
--
-- Oben: Voreinstellungen (Alles, Normal, Streng, Sehr streng). Darunter jeder Schalter einzeln.
-- Jede Änderung geht sofort an den Server (Remote "Beutefilter") und wird mitgespeichert.
-- Was angezeigt wird, entscheidet Waehrung.zeigt (Waehrung.luau), angewendet in Beute.client.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage:WaitForChild("Einstellungen"))
local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))
local Waehrung = require(ReplicatedStorage:WaitForChild("Waehrung"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "BeutefilterFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Parent = spieler:WaitForChild("PlayerGui")

local BREITE, HOEHE = 520, 560
local fenster, inhalt = UiStil.fenster(gui, "BEUTEFILTER", BREITE, HOEHE)
local info = UiStil.infoKasten(gui)

-- Aktueller Filter (Kopie, die wir ändern und dann schicken)
local filter = Waehrung.filter(spieler)

local function senden()
	Remotes.Beutefilter:FireServer(filter)
end

---------------------------------------------------------------------
-- VOREINSTELLUNGEN
---------------------------------------------------------------------
UiStil.text(inhalt, {
	Size = UDim2.new(1, 0, 0, 20), Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.GoldHell,
	Text = UiStil.gross("Voreinstellung"),
})
local stufenKnoepfe = {}
for i, stufe in Waehrung.FilterStufen do
	local k = UiStil.knopf(inhalt, stufe.Name, function()
		filter = table.clone(Waehrung.FilterStandard)
		for schluessel, wert in stufe.Werte do
			filter[schluessel] = wert
		end
		filter.Stufe = stufe.Name
		senden()
	end, {
		Position = UDim2.fromOffset((i - 1) * 124, 26), Size = UDim2.fromOffset(118, 34), TextSize = 14,
		BackgroundColor3 = Color3.fromRGB(32, 26, 21),
	})
	stufenKnoepfe[stufe.Name] = k
end
UiStil.trenner(inhalt, 72, 0.9)

---------------------------------------------------------------------
-- SCHALTER
---------------------------------------------------------------------
local liste = Instance.new("Frame")
liste.Position = UDim2.fromOffset(0, 84)
liste.Size = UDim2.new(1, 0, 1, -84)
liste.BackgroundTransparency = 1
liste.Parent = inhalt
local anordnung = Instance.new("UIListLayout")
anordnung.Padding = UDim.new(0, 5)
anordnung.SortOrder = Enum.SortOrder.LayoutOrder
anordnung.Parent = liste

local zeilen = {} -- Funktionen, die die Anzeige auffrischen

-- Eine Zeile mit Text links und einem An/Aus-Schalter rechts
local function schalter(reihenfolge, schluessel, text, farbe, infoText)
	local zeile = Instance.new("Frame")
	zeile.Size = UDim2.new(1, 0, 0, 30)
	zeile.LayoutOrder = reihenfolge
	zeile.BackgroundColor3 = Color3.fromRGB(16, 14, 12)
	zeile.Parent = liste
	UiStil.ecken(zeile, 4)
	UiStil.rahmen(zeile, F.BronzeDunkel, 1)
	-- kleiner Farbpunkt: so sieht diese Beute am Boden aus
	local punkt = UiStil.raute(zeile, 9, farbe, UDim2.fromOffset(16, 15))
	punkt.Rotation = 45
	UiStil.text(zeile, {
		Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -130, 1, 0), TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = farbe:Lerp(Color3.new(1, 1, 1), 0.2), Text = text,
	})
	local k = UiStil.knopf(zeile, "", function()
		filter[schluessel] = not filter[schluessel]
		filter.Stufe = "Eigene"
		senden()
	end, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(86, 24), TextSize = 13,
	})
	if infoText then
		zeile.MouseEnter:Connect(function()
			info.zeigen(infoText, farbe, text)
		end)
		zeile.MouseLeave:Connect(info.verstecken)
	end
	table.insert(zeilen, function()
		local an = filter[schluessel]
		k.Text = if an then "ZEIGEN" else "AUSBLENDEN"
		k.TextColor3 = if an then Color3.fromRGB(150, 230, 140) else Color3.fromRGB(230, 120, 100)
	end)
end

-- Eine Zeile mit einer Zahl, die man mit − und + ändert
local function zahl(reihenfolge, schluessel, text, schritt, maximum, farbe, infoText, nullText)
	local zeile = Instance.new("Frame")
	zeile.Size = UDim2.new(1, 0, 0, 30)
	zeile.LayoutOrder = reihenfolge
	zeile.BackgroundColor3 = Color3.fromRGB(16, 14, 12)
	zeile.Parent = liste
	UiStil.ecken(zeile, 4)
	UiStil.rahmen(zeile, F.BronzeDunkel, 1)
	local punkt = UiStil.raute(zeile, 9, farbe, UDim2.fromOffset(16, 15))
	punkt.Rotation = 45
	UiStil.text(zeile, {
		Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -170, 1, 0), TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = farbe:Lerp(Color3.new(1, 1, 1), 0.2), Text = text,
	})
	local wert = UiStil.text(zeile, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.5, 0), Size = UDim2.fromOffset(84, 24),
		TextSize = 14, Font = UiStil.Schrift.Fett, TextColor3 = F.GoldHell,
	})
	local function aendern(um)
		filter[schluessel] = math.clamp(filter[schluessel] + um, 0, maximum)
		filter.Stufe = "Eigene"
		senden()
	end
	UiStil.knopf(zeile, "−", function()
		aendern(-schritt)
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -128, 0.5, 0), Size = UDim2.fromOffset(26, 24), TextSize = 16 })
	UiStil.knopf(zeile, "+", function()
		aendern(schritt)
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(26, 24), TextSize = 16 })
	if infoText then
		zeile.MouseEnter:Connect(function()
			info.zeigen(infoText, farbe, text)
		end)
		zeile.MouseLeave:Connect(info.verstecken)
	end
	table.insert(zeilen, function()
		local w = filter[schluessel]
		wert.Text = if w == 0 and nullText then nullText else tostring(w)
	end)
end

local S = Einstellungen.Seltenheiten
schalter(1, "Selt1", S[1].Name .. "e Items", S[1].Farbe, "Weiße Items ohne Eigenschaften. Gut zum Zerlegen, später meist unwichtig.")
schalter(2, "Selt2", S[2].Name .. "e Items", S[2].Farbe, "Blaue Items mit 1–2 Eigenschaften.")
schalter(3, "Selt3", S[3].Name .. " Items", S[3].Farbe, "Gelbe Items mit 4–6 Eigenschaften. Fast immer wertvoll.")
schalter(4, "Selt4", S[4].Name .. "e Items", S[4].Farbe, "Die stärksten Items. Bekommen eine Lichtsäule und einen eigenen Klang.")
schalter(5, "Waehrung1", "Häufige Währung", Waehrung.WertFarben[1],
	"Funkenstaub, Glimmsplitter, Härteöl und Nietblech. Seltene Währung wird immer gezeigt.")
schalter(6, "Splitter", "Splitter", Waehrung.WertFarben[0], "Funken-, Kron- und Schicksalssplitter (10 Stück = 1 ganze Währung).")
zahl(7, "GoldMin", "Gold erst ab", 5, 500, Color3.fromRGB(255, 210, 80), "Kleinere Gold-Haufen werden ausgeblendet.", "immer")
zahl(8, "MinIL", "Weiße/blaue Items ab Item-Level", 2, 80, S[2].Farbe,
	"Gewöhnliche und magische Items mit kleinerem Item-Level werden ausgeblendet. Seltene und legendäre bleiben sichtbar.", "alle")
schalter(9, "Saeulen", "Lichtsäulen über wertvoller Beute", Color3.fromRGB(255, 230, 160), "Leuchtende Säulen über seltenen Items und kostbarer Währung.")
schalter(10, "Toene", "Eigene Klänge für wertvolle Beute", Color3.fromRGB(200, 220, 255),
	"Je kostbarer die Beute, desto heller und auffälliger der Klang. So hört man sie schon, bevor man sie sieht.")

-- Erklärung ganz unten
local erklaerung = UiStil.text(liste, {
	Size = UDim2.new(1, 0, 0, 38), LayoutOrder = 20, TextSize = 12, TextWrapped = true,
	TextColor3 = F.TextLeise, Text = "ALT halten zeigt die Namen ALLER Beute, auch der ausgeblendeten. Drüberlaufen hebt alles auf.",
})
erklaerung.TextXAlignment = Enum.TextXAlignment.Left

local function auffrischen()
	filter = Waehrung.filter(spieler)
	for _, f in zeilen do
		f()
	end
	for name, k in stufenKnoepfe do
		local aktiv = (name == filter.Stufe)
		k.TextColor3 = if aktiv then F.GoldHell else F.Text
		k:SetAttribute("RandFarbe", if aktiv then F.GoldHell else nil)
		local rand = k:FindFirstChildOfClass("UIStroke")
		if rand then
			rand.Color = if aktiv then F.GoldHell else F.BronzeDunkel
		end
	end
end
auffrischen()
spieler:GetAttributeChangedSignal("Beutefilter"):Connect(auffrischen)

---------------------------------------------------------------------
-- ÖFFNEN UND SCHLIESSEN
---------------------------------------------------------------------
local function umschalten()
	fenster.Visible = not fenster.Visible
	if fenster.Visible then
		auffrischen()
	end
end
fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)

UserInputService.InputBegan:Connect(function(eingabe, verarbeitet)
	if verarbeitet then
		return
	end
	if eingabe.KeyCode == Enum.KeyCode.O then
		umschalten()
	end
end)

-- Andere Skripte (z. B. das Inventar) können das Fenster über dieses Ereignis öffnen
local oeffnen = Instance.new("BindableEvent")
oeffnen.Name = "BeutefilterOeffnen"
oeffnen.Parent = gui
oeffnen.Event:Connect(function()
	fenster.Visible = true
	auffrischen()
end)
