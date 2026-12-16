-- UiStil.luau
-- Gemeinsamer Stil für alle Fenster und Knöpfe: dunkles Eisen und Leder, Bronze-Rahmen mit
-- verzierten Ecken, Serifenschrift. So sieht die ganze Oberfläche einheitlich aus.
-- Fenster gehen mit einer kleinen Animation auf, Knöpfe leuchten unter der Maus auf.

local TweenService = game:GetService("TweenService")

local UiStil = {}

-- Schriften: Serifenschrift für Text und Knöpfe (wirkt alt und edel), verschnörkelt für Titel
UiStil.Schrift = {
	Text = Enum.Font.Merriweather,
	Fett = Enum.Font.Merriweather,
	Titel = Enum.Font.Fantasy,
}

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
	label.Font = UiStil.Schrift.Text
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
	k.Font = UiStil.Schrift.Fett
	k.TextSize = 15
	k.TextColor3 = UiStil.Farben.Text
	k.Text = text
	k.AutoButtonColor = true
	for name, wert in eigenschaften or {} do
		k[name] = wert
	end
	k.Parent = eltern
	UiStil.ecken(k, 6)
	-- Leichter Verlauf (oben heller) wie gealtertes Metall, dazu ein dunkler Rand
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 90
	verlauf.Color = ColorSequence.new(Color3.fromRGB(255, 245, 230), Color3.fromRGB(175, 160, 145))
	verlauf.Parent = k
	if not k:FindFirstChildOfClass("UIStroke") then
		local rand = UiStil.rahmen(k, Color3.fromRGB(60, 45, 30), 1)
		-- Unter der Maus glüht der Rand golden auf
		k.MouseEnter:Connect(function()
			TweenService:Create(rand, TweenInfo.new(0.12), { Color = UiStil.Farben.Titel }):Play()
		end)
		k.MouseLeave:Connect(function()
			TweenService:Create(rand, TweenInfo.new(0.2), { Color = Color3.fromRGB(60, 45, 30) }):Play()
		end)
	end
	if beiKlick then
		k.Activated:Connect(beiKlick)
	end
	return k
end

-- Verzierung für einen Rahmen: dunkler Verlauf, innerer feiner Goldrand, Rauten in den Ecken.
function UiStil.verzieren(element)
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 90
	verlauf.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 230)),
		ColorSequenceKeypoint.new(0.15, Color3.fromRGB(215, 205, 195)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 140, 135)),
	})
	verlauf.Parent = element
	local innen = Instance.new("Frame")
	innen.Name = "Innenrahmen"
	innen.AnchorPoint = Vector2.new(0.5, 0.5)
	innen.Position = UDim2.fromScale(0.5, 0.5)
	innen.Size = UDim2.new(1, -10, 1, -10)
	innen.BackgroundTransparency = 1
	innen.Active = false
	innen.ZIndex = 0
	innen.Parent = element
	UiStil.ecken(innen, 9)
	local strich = UiStil.rahmen(innen, UiStil.Farben.Rahmen, 1)
	strich.Transparency = 0.6
	for _, ecke in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local raute = Instance.new("Frame")
		raute.Name = "Eckraute"
		raute.AnchorPoint = Vector2.new(0.5, 0.5)
		raute.Position = UDim2.new(ecke.X, if ecke.X == 0 then 4 else -4, ecke.Y, if ecke.Y == 0 then 4 else -4)
		raute.Size = UDim2.fromOffset(10, 10)
		raute.Rotation = 45
		raute.BackgroundColor3 = UiStil.Farben.Titel
		raute.BorderSizePixel = 0
		raute.ZIndex = 5
		raute.Parent = element
		UiStil.rahmen(raute, Color3.fromRGB(40, 28, 16), 1)
	end
end

-- Waagerechte Trennlinie mit einer kleinen Raute in der Mitte (unter Überschriften)
function UiStil.trenner(eltern, y)
	local linie = Instance.new("Frame")
	linie.Name = "Trenner"
	linie.AnchorPoint = Vector2.new(0.5, 0.5)
	linie.Position = UDim2.new(0.5, 0, 0, y)
	linie.Size = UDim2.new(0.6, 0, 0, 1)
	linie.BackgroundColor3 = UiStil.Farben.Rahmen
	linie.BorderSizePixel = 0
	linie.Parent = eltern
	local ausblenden = Instance.new("UIGradient")
	ausblenden.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	ausblenden.Parent = linie
	local raute = Instance.new("Frame")
	raute.AnchorPoint = Vector2.new(0.5, 0.5)
	raute.Position = UDim2.fromScale(0.5, 0.5)
	raute.Size = UDim2.fromOffset(7, 7)
	raute.Rotation = 45
	raute.BackgroundColor3 = UiStil.Farben.Titel
	raute.BorderSizePixel = 0
	raute.Parent = linie
	return linie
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
	fenster:SetAttribute("Fenster", true) -- so erkennt die Kamera: Maus freigeben, solange es offen ist
	fenster.Parent = gui
	UiStil.ecken(fenster, 12)
	UiStil.rahmen(fenster)
	UiStil.verzieren(fenster)

	UiStil.text(fenster, {
		Size = UDim2.new(1, 0, 0, 44),
		Font = UiStil.Schrift.Titel,
		TextSize = 30,
		TextColor3 = UiStil.Farben.Titel,
		Text = titel,
	})
	UiStil.trenner(fenster, 44)

	-- Aufgeh-Animation: Das Fenster "ploppt" sanft von 94 % auf volle Größe
	local skala = Instance.new("UIScale")
	skala.Parent = fenster
	fenster:GetPropertyChangedSignal("Visible"):Connect(function()
		if fenster.Visible then
			skala.Scale = 0.94
			TweenService:Create(skala, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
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

-- Ist gerade irgendein Fenster offen? (Dann braucht man die Maus, und Skills sind gesperrt.)
-- Ein Fenster ist jedes Element mit dem Attribut "Fenster", das sichtbar ist.
function UiStil.fensterOffen(spieler)
	local playerGui = spieler:FindFirstChild("PlayerGui")
	if not playerGui then
		return false
	end
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, kind in gui:GetChildren() do
				if kind:GetAttribute("Fenster") and kind.Visible then
					return true
				end
			end
		end
	end
	return false
end

-- Schließt alle offenen Fenster (z. B. mit Esc)
function UiStil.alleSchliessen(spieler)
	local playerGui = spieler:FindFirstChild("PlayerGui")
	if not playerGui then
		return false
	end
	local etwas = false
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") then
			for _, kind in gui:GetChildren() do
				if kind:GetAttribute("Fenster") and kind.Visible and not kind:GetAttribute("NichtSchliessen") then
					kind.Visible = false
					etwas = true
				end
			end
		end
	end
	return etwas
end

-- Kleiner Infokasten (Tooltip), der an der Maus hängt. Einmal pro Gui bauen,
-- dann mit zeigen(text, farbe) / verstecken() benutzen.
function UiStil.infoKasten(gui)
	local kasten = Instance.new("Frame")
	kasten.Name = "InfoKasten"
	kasten.AutomaticSize = Enum.AutomaticSize.Y
	kasten.Size = UDim2.fromOffset(280, 0)
	kasten.BackgroundColor3 = Color3.fromRGB(12, 10, 9)
	kasten.BackgroundTransparency = 0.04
	kasten.Visible = false
	kasten.ZIndex = 50
	kasten.Parent = gui
	UiStil.ecken(kasten, 6)
	local strich = UiStil.rahmen(kasten, UiStil.Farben.Rahmen, 1)
	local polster = Instance.new("UIPadding")
	polster.PaddingTop = UDim.new(0, 8)
	polster.PaddingBottom = UDim.new(0, 8)
	polster.PaddingLeft = UDim.new(0, 10)
	polster.PaddingRight = UDim.new(0, 10)
	polster.Parent = kasten
	local text = UiStil.text(kasten, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		RichText = true,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 51,
	})
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	RunService.RenderStepped:Connect(function()
		if kasten.Visible then
			local maus = UserInputService:GetMouseLocation()
			if not gui.IgnoreGuiInset then
				maus -= game:GetService("GuiService"):GetGuiInset() -- obere Roblox-Leiste abziehen
			end
			local groesse = gui.AbsoluteSize
			local x = maus.X + 18
			local y = maus.Y + 4
			if x + kasten.AbsoluteSize.X > groesse.X then
				x = maus.X - kasten.AbsoluteSize.X - 12
			end
			if y + kasten.AbsoluteSize.Y > groesse.Y then
				y = groesse.Y - kasten.AbsoluteSize.Y - 4
			end
			kasten.Position = UDim2.fromOffset(x, y)
		end
	end)
	return {
		zeigen = function(inhalt, farbe)
			text.Text = inhalt
			strich.Color = farbe or UiStil.Farben.Rahmen
			kasten.Visible = true
		end,
		verstecken = function()
			kasten.Visible = false
		end,
	}
end

-- Wandelt eine Color3 in "#rrggbb" für RichText um
function UiStil.hex(farbe)
	return string.format("#%02x%02x%02x", math.floor(farbe.R * 255), math.floor(farbe.G * 255), math.floor(farbe.B * 255))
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
