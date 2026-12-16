-- UiStil.luau
-- Gemeinsamer Stil für alle Fenster und Knöpfe: dunkles Leder, Bronze-Rahmen,
-- verschnörkelte Überschriften. So sieht die ganze Oberfläche einheitlich aus.

local UiStil = {}

UiStil.Farben = {
	Hintergrund = Color3.fromRGB(20, 16, 14),
	Feld = Color3.fromRGB(35, 30, 26),
	Rahmen = Color3.fromRGB(150, 110, 50),
	Titel = Color3.fromRGB(210, 170, 90),
	Text = Color3.fromRGB(225, 210, 185),
	TextLeise = Color3.fromRGB(160, 150, 140),
	Knopf = Color3.fromRGB(70, 48, 28),
	KnopfRot = Color3.fromRGB(110, 40, 30),
	KnopfGruen = Color3.fromRGB(60, 90, 45),
}

function UiStil.ecken(element, radius)
	local ecke = Instance.new("UICorner")
	ecke.CornerRadius = UDim.new(0, radius or 8)
	ecke.Parent = element
	return ecke
end

function UiStil.rahmen(element, farbe, dicke)
	local strich = Instance.new("UIStroke")
	strich.Color = farbe or UiStil.Farben.Rahmen
	strich.Thickness = dicke or 2
	strich.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	strich.Parent = element
	return strich
end

-- Ein Text-Feld. eigenschaften überschreibt die Standardwerte.
function UiStil.text(eltern, eigenschaften)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Gotham
	label.TextSize = 15
	label.TextColor3 = UiStil.Farben.Text
	label.TextWrapped = true
	for name, wert in eigenschaften or {} do
		label[name] = wert
	end
	label.Parent = eltern
	return label
end

-- Ein Knopf mit Text. beiKlick wird beim Klicken aufgerufen.
function UiStil.knopf(eltern, text, beiKlick, eigenschaften)
	local k = Instance.new("TextButton")
	k.BackgroundColor3 = UiStil.Farben.Knopf
	k.Font = Enum.Font.GothamBold
	k.TextSize = 15
	k.TextColor3 = UiStil.Farben.Text
	k.Text = text
	k.AutoButtonColor = true
	for name, wert in eigenschaften or {} do
		k[name] = wert
	end
	k.Parent = eltern
	UiStil.ecken(k, 6)
	if beiKlick then
		k.Activated:Connect(beiKlick)
	end
	return k
end

-- Ein großes Fenster in der Bildschirmmitte mit Titel und X-Knopf.
-- Gibt (fenster, inhalt) zurück: In "inhalt" kommt alles hinein.
function UiStil.fenster(gui, titel, breite, hoehe)
	local fenster = Instance.new("Frame")
	fenster.Name = titel
	fenster.AnchorPoint = Vector2.new(0.5, 0.5)
	fenster.Position = UDim2.fromScale(0.5, 0.5)
	fenster.Size = UDim2.fromOffset(breite, hoehe)
	fenster.BackgroundColor3 = UiStil.Farben.Hintergrund
	fenster.BackgroundTransparency = 0.03
	fenster.Visible = false
	fenster.Parent = gui
	UiStil.ecken(fenster, 12)
	UiStil.rahmen(fenster)

	UiStil.text(fenster, {
		Size = UDim2.new(1, 0, 0, 44),
		Font = Enum.Font.Fantasy,
		TextSize = 30,
		TextColor3 = UiStil.Farben.Titel,
		Text = titel,
	})
	UiStil.knopf(fenster, "X", function()
		fenster.Visible = false
	end, {
		Size = UDim2.fromOffset(34, 34),
		Position = UDim2.new(1, -42, 0, 6),
		BackgroundColor3 = UiStil.Farben.KnopfRot,
	})

	local inhalt = Instance.new("Frame")
	inhalt.Name = "Inhalt"
	inhalt.Position = UDim2.fromOffset(12, 48)
	inhalt.Size = UDim2.new(1, -24, 1, -60)
	inhalt.BackgroundTransparency = 1
	inhalt.Parent = fenster
	return fenster, inhalt
end

-- Legt einen Knopf ins Lobby-Menü (unter dem Shop, gebaut von Oberflaeche.client.luau)
function UiStil.menueKnopf(spieler, text, reihenfolge, beiKlick)
	local gui = spieler:WaitForChild("PlayerGui"):WaitForChild("Oberflaeche")
	local menue = gui:WaitForChild("Menue")
	local k = UiStil.knopf(menue, text, beiKlick, {
		Size = UDim2.new(1, 0, 0, 38),
		LayoutOrder = reihenfolge,
		Font = Enum.Font.Fantasy,
		TextSize = 20,
		BackgroundColor3 = UiStil.Farben.Hintergrund,
	})
	UiStil.rahmen(k, nil, 1)
	return k
end

return UiStil
