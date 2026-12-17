-- Gruppe.client.luau
-- Alles zum GEMEINSAMEN SPIELEN auf dem Gerät:
--   * GRUPPENLEISTE links: Name, Ort und Leben jedes Mitspielers (Krone = Anführer)
--   * Fenster "GRUPPE" (Taste L oder Knopf im Menü): alle Spieler auf dem Server mit Knöpfen
--       Einladen · Handeln · Zu ihm reisen · (Anführer:) Entfernen / Anführer machen · Gruppe verlassen
--   * EINLADUNG: Kästchen oben in der Mitte mit "Annehmen" / "Ablehnen"
--   * FREMDE BEUTE ausblenden: In der Gruppe hat jeder seine eigene Beute. Was einem anderen gehört
--     (Attribut "Besitzer" am Beute-Modell, gesetzt von Beute.luau), wird hier unsichtbar gemacht.
-- Den Handel selbst (Fenster mit Angeboten) macht Handel.client.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Gruppenregeln = require(ReplicatedStorage.Gruppenregeln)
local UiStil = require(ReplicatedStorage.UiStil)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "GruppeFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = spieler:WaitForChild("PlayerGui")

---------------------------------------------------------------------
-- HILFEN
---------------------------------------------------------------------
-- Alle Mitglieder der eigenen Gruppe (inklusive mir), Anführer zuerst
local function gruppenMitglieder()
	local id = spieler:GetAttribute("GruppeId")
	if not id then
		return {}
	end
	local liste = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("GruppeId") == id then
			table.insert(liste, p)
		end
	end
	table.sort(liste, function(a, b)
		local aa, bb = a:GetAttribute("GruppeAnfuehrer") == true, b:GetAttribute("GruppeAnfuehrer") == true
		if aa ~= bb then
			return aa
		end
		return a.DisplayName < b.DisplayName
	end)
	return liste
end

-- Wo ist ein Spieler gerade? ("Goldene Halle", Gebietsname oder Kartenname)
local function ortVon(p)
	if not p:GetAttribute("ImLevel") then
		return "Goldene Halle"
	end
	local karte = p:GetAttribute("KarteName")
	if karte then
		return karte
	end
	local L = Einstellungen.Level[p:GetAttribute("Gebiet") or 0]
	return if L then L.Name else "unterwegs"
end

-- Kurzbeschreibung: "Stufe 12 Wächter"
local function beschreibung(p)
	local stufe = p:GetAttribute("Stufe") or 1
	local klasseId = p:GetAttribute("Klasse")
	-- Einstellungen.Klassen ist eine Liste mit { Id, Name, ... }
	local name = if typeof(klasseId) == "string" then klasseId else ""
	for _, k in Einstellungen.Klassen or {} do
		if typeof(k) == "table" and k.Id == klasseId and k.Name then
			name = k.Name
		end
	end
	return "Stufe " .. stufe .. (if name ~= "" then "  ·  " .. name else "")
end

---------------------------------------------------------------------
-- GRUPPENLEISTE (links, nur sichtbar in einer Gruppe)
---------------------------------------------------------------------
local leiste = Instance.new("Frame")
leiste.Name = "Gruppenleiste"
leiste.AnchorPoint = Vector2.new(0, 0)
leiste.Position = UDim2.new(0, 22, 0.3, 0)
leiste.Size = UDim2.fromOffset(190, 0)
leiste.AutomaticSize = Enum.AutomaticSize.Y
leiste.BackgroundTransparency = 1
leiste.Visible = false
leiste.Parent = gui
local leisteListe = Instance.new("UIListLayout")
leisteListe.Padding = UDim.new(0, 6)
leisteListe.SortOrder = Enum.SortOrder.LayoutOrder
leisteListe.Parent = leiste
UiStil.hudSkala(leiste)

local lebensBalken = {} -- [player] = { fuellung, figurVerbindung }

local function zeileLeiste(p, reihenfolge)
	local kasten = Instance.new("Frame")
	kasten.Name = p.Name
	kasten.LayoutOrder = reihenfolge
	kasten.Size = UDim2.fromOffset(190, 46)
	kasten.BackgroundColor3 = F.Hintergrund
	kasten.BackgroundTransparency = 0.15
	kasten.Parent = leiste
	UiStil.ecken(kasten, 4)
	UiStil.rahmen(kasten, F.BronzeDunkel, 1)
	local anfuehrer = p:GetAttribute("GruppeAnfuehrer") == true
	UiStil.text(kasten, {
		Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -16, 0, 16),
		Font = UiStil.Schrift.Schild, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if anfuehrer then F.GoldHell else F.Text,
		Text = (if anfuehrer then "♛ " else "") .. p.DisplayName .. (if p == spieler then "  (du)" else ""),
	})
	local ort = UiStil.text(kasten, {
		Name = "Ort", Position = UDim2.fromOffset(8, 19), Size = UDim2.new(1, -16, 0, 12),
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
		Text = ortVon(p),
	})
	-- Lebensbalken
	local hinten = Instance.new("Frame")
	hinten.Position = UDim2.fromOffset(8, 34)
	hinten.Size = UDim2.new(1, -16, 0, 6)
	hinten.BackgroundColor3 = Color3.fromRGB(25, 12, 10)
	hinten.BorderSizePixel = 0
	hinten.Parent = kasten
	UiStil.ecken(hinten, 2)
	local fuellung = Instance.new("Frame")
	fuellung.Size = UDim2.fromScale(1, 1)
	fuellung.BackgroundColor3 = Color3.fromRGB(190, 40, 35)
	fuellung.BorderSizePixel = 0
	fuellung.Parent = hinten
	UiStil.ecken(fuellung, 2)
	return fuellung, ort
end

local verbindungen = {}
local function verbindungenLoesen()
	for _, v in verbindungen do
		v:Disconnect()
	end
	table.clear(verbindungen)
end

local function leisteAufbauen()
	verbindungenLoesen()
	for _, kind in leiste:GetChildren() do
		if kind:IsA("Frame") then
			kind:Destroy()
		end
	end
	table.clear(lebensBalken)
	local mitglieder = gruppenMitglieder()
	leiste.Visible = #mitglieder > 1
	for i, p in mitglieder do
		local fuellung, ort = zeileLeiste(p, i)
		local function lebenZeigen()
			local figur = p.Character
			local h = figur and figur:FindFirstChildOfClass("Humanoid")
			if h and h.MaxHealth > 0 then
				fuellung.Size = UDim2.fromScale(math.clamp(h.Health / h.MaxHealth, 0, 1), 1)
				fuellung.BackgroundColor3 = if h.Health <= 0 then Color3.fromRGB(70, 60, 55) else Color3.fromRGB(190, 40, 35)
			else
				fuellung.Size = UDim2.fromScale(0, 1)
			end
		end
		local function figurVerbinden(figur)
			local h = figur:WaitForChild("Humanoid", 5)
			if h then
				table.insert(verbindungen, h.HealthChanged:Connect(lebenZeigen))
			end
			lebenZeigen()
		end
		if p.Character then
			task.spawn(figurVerbinden, p.Character)
		end
		table.insert(verbindungen, p.CharacterAdded:Connect(figurVerbinden))
		local function ortZeigen()
			ort.Text = ortVon(p)
		end
		for _, a in { "ImLevel", "Gebiet", "KarteName" } do
			table.insert(verbindungen, p:GetAttributeChangedSignal(a):Connect(ortZeigen))
		end
		lebenZeigen()
	end
end

---------------------------------------------------------------------
-- FENSTER "GRUPPE" (Taste L)
---------------------------------------------------------------------
local BREITE, HOEHE = 620, 430
local fenster, inhalt = UiStil.fenster(gui, "GRUPPE", BREITE, HOEHE)

local kopfText = UiStil.text(inhalt, {
	Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 20),
	Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.GoldHell, TextXAlignment = Enum.TextXAlignment.Left,
	Text = "SPIELER AUF DIESEM SERVER",
})

local liste = Instance.new("ScrollingFrame")
liste.Position = UDim2.fromOffset(0, 26)
liste.Size = UDim2.new(1, 0, 1, -76)
liste.BackgroundTransparency = 1
liste.BorderSizePixel = 0
liste.ScrollBarThickness = 6
liste.ScrollBarImageColor3 = F.Bronze
liste.CanvasSize = UDim2.new()
liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
liste.Parent = inhalt
local listeLayout = Instance.new("UIListLayout")
listeLayout.Padding = UDim.new(0, 6)
listeLayout.SortOrder = Enum.SortOrder.LayoutOrder
listeLayout.Parent = liste

local verlassenKnopf = UiStil.knopf(inhalt, "Gruppe verlassen", function()
	Remotes.Gruppe:FireServer("verlassen")
end, {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -4), Size = UDim2.fromOffset(170, 34),
	BackgroundColor3 = F.KnopfRot,
})
UiStil.text(inhalt, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -8), Size = UDim2.new(1, -190, 0, 30),
	TextSize = 12, TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	Text = "Gemeinsam: Wer zu seiner Gruppe ins gleiche Gebiet reist, landet bei ihr. Monster werden mit jedem Spieler stärker, "
		.. "jeder bekommt eigene Beute. Bis zu " .. Gruppenregeln.MaxGroesse .. " Spieler.",
})

local function kleinerKnopf(eltern, text, x, breite, beiKlick)
	return UiStil.knopf(eltern, text, beiKlick, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -x, 0.5, 0), Size = UDim2.fromOffset(breite, 28), TextSize = 13,
	})
end

local function fensterAufbauen()
	for _, kind in liste:GetChildren() do
		if kind:IsA("Frame") then
			kind:Destroy()
		end
	end
	local meineId = spieler:GetAttribute("GruppeId")
	local ichAnfuehrer = spieler:GetAttribute("GruppeAnfuehrer") == true
	local mitglieder = gruppenMitglieder()
	verlassenKnopf.Visible = meineId ~= nil
	kopfText.Text = if meineId then ("DEINE GRUPPE: " .. #mitglieder .. " / " .. Gruppenregeln.MaxGroesse .. "   ·   SPIELER AUF DIESEM SERVER")
		else "SPIELER AUF DIESEM SERVER"

	local andere = {}
	for _, p in Players:GetPlayers() do
		if p ~= spieler then
			table.insert(andere, p)
		end
	end
	-- Gruppenmitglieder zuerst
	table.sort(andere, function(a, b)
		local aa, bb = meineId ~= nil and a:GetAttribute("GruppeId") == meineId, meineId ~= nil and b:GetAttribute("GruppeId") == meineId
		if aa ~= bb then
			return aa
		end
		return a.DisplayName < b.DisplayName
	end)
	if #andere == 0 then
		local rahmen = Instance.new("Frame")
		rahmen.BackgroundTransparency = 1
		rahmen.Size = UDim2.new(1, -10, 0, 70)
		rahmen.Parent = liste
		UiStil.text(rahmen, {
			Size = UDim2.fromScale(1, 1), TextSize = 14, TextColor3 = F.TextLeise, TextWrapped = true,
			Text = "Du bist allein auf dem Server.\nZum Testen in Studio: Reiter „Test“ → bei „Clients und Server“ 2 Spieler wählen → „Start“.",
		})
		return
	end
	for i, p in andere do
		local inMeiner = meineId ~= nil and p:GetAttribute("GruppeId") == meineId
		local inAnderer = not inMeiner and p:GetAttribute("GruppeId") ~= nil
		local zeile = Instance.new("Frame")
		zeile.LayoutOrder = i
		zeile.Size = UDim2.new(1, -10, 0, 48)
		zeile.BackgroundColor3 = if inMeiner then Color3.fromRGB(40, 32, 20) else Color3.fromRGB(22, 18, 15)
		zeile.Parent = liste
		UiStil.ecken(zeile, 4)
		UiStil.rahmen(zeile, if inMeiner then F.Gold else F.BronzeDunkel, 1)
		local anfuehrer = p:GetAttribute("GruppeAnfuehrer") == true and inMeiner
		UiStil.text(zeile, {
			Position = UDim2.fromOffset(10, 5), Size = UDim2.new(0.42, 0, 0, 18),
			Font = UiStil.Schrift.Schild, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if inMeiner then F.GoldHell else F.Text,
			Text = (if anfuehrer then "♛ " else "") .. p.DisplayName,
		})
		UiStil.text(zeile, {
			Position = UDim2.fromOffset(10, 25), Size = UDim2.new(0.42, 0, 0, 16),
			TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.TextLeise,
			Text = beschreibung(p) .. "  ·  " .. ortVon(p) .. (if inAnderer then "  ·  in einer Gruppe" else ""),
		})
		-- Knöpfe von rechts nach links
		local x = 6
		kleinerKnopf(zeile, "Handeln", x, 78, function()
			Remotes.Handel:FireServer("anfragen", p)
		end)
		x += 84
		if inMeiner then
			kleinerKnopf(zeile, "Hinreisen", x, 86, function()
				Remotes.Gruppe:FireServer("folgen", p)
				fenster.Visible = false
			end)
			x += 92
			if ichAnfuehrer then
				kleinerKnopf(zeile, "Entfernen", x, 82, function()
					Remotes.Gruppe:FireServer("entfernen", p)
				end)
				x += 88
				kleinerKnopf(zeile, "♛", x, 32, function()
					Remotes.Gruppe:FireServer("anfuehrer", p)
				end)
			end
		elseif not inAnderer and (meineId == nil or ichAnfuehrer) then
			kleinerKnopf(zeile, "Einladen", x, 86, function()
				Remotes.Gruppe:FireServer("einladen", p)
			end)
		end
	end
end

local function umschalten()
	fenster.Visible = not fenster.Visible
	if fenster.Visible then
		fensterAufbauen()
	end
end

UserInputService.InputBegan:Connect(function(eingabe, verarbeitet)
	if verarbeitet then
		return
	end
	if eingabe.KeyCode == Enum.KeyCode.L then
		umschalten()
	end
end)
-- (Kein Menüknopf: Das Menü hat nur 6 Plätze. Die Taste L steht in der Tastenhilfe oben rechts.)

---------------------------------------------------------------------
-- EINLADUNG (Kästchen oben in der Mitte)
---------------------------------------------------------------------
local einladung = Instance.new("Frame")
einladung.Name = "Einladung"
einladung.AnchorPoint = Vector2.new(0.5, 0)
einladung.Position = UDim2.new(0.5, 0, 0, 120)
einladung.Size = UDim2.fromOffset(360, 104)
einladung.BackgroundColor3 = F.Hintergrund
einladung.Visible = false
einladung:SetAttribute("Fenster", true) -- Maus freigeben, damit man klicken kann
einladung.Parent = gui
UiStil.ecken(einladung, 6)
UiStil.verzieren(einladung)
local einladungText = UiStil.text(einladung, {
	Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 40), TextWrapped = true,
	Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.GoldHell, Text = "",
})
local einladungVon = nil
local einladungNummer = 0
local function einladungSchliessen()
	einladung.Visible = false
	einladungVon = nil
end
UiStil.knopf(einladung, "Annehmen", function()
	if einladungVon then
		Remotes.Gruppe:FireServer("annehmen", einladungVon)
	end
	einladungSchliessen()
end, {
	Position = UDim2.new(0, 12, 1, -44), Size = UDim2.new(0.5, -18, 0, 32), BackgroundColor3 = F.KnopfGruen,
})
UiStil.knopf(einladung, "Ablehnen", function()
	if einladungVon then
		Remotes.Gruppe:FireServer("ablehnen", einladungVon)
	end
	einladungSchliessen()
end, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -44), Size = UDim2.new(0.5, -18, 0, 32), BackgroundColor3 = F.KnopfRot,
})

Remotes.Gruppe.OnClientEvent:Connect(function(art, von)
	if art == "einladung" and typeof(von) == "Instance" then
		einladungVon = von
		einladungNummer += 1
		local nummer = einladungNummer
		einladungText.Text = von.DisplayName .. " lädt dich in eine Gruppe ein."
		einladung.Visible = true
		UiStil.klang("Oeffnen")
		-- verfällt nach einer Weile von selbst
		task.delay(Gruppenregeln.EinladungDauer, function()
			if einladungNummer == nummer then
				einladungSchliessen()
			end
		end)
	end
end)

---------------------------------------------------------------------
-- AKTUALISIEREN: wenn sich Gruppen oder Spieler ändern
---------------------------------------------------------------------
local geplant = false
local function allesAktualisieren()
	if geplant then
		return
	end
	geplant = true
	task.defer(function()
		geplant = false
		leisteAufbauen()
		if fenster.Visible then
			fensterAufbauen()
		end
	end)
end

local function spielerBeobachten(p)
	for _, a in { "GruppeId", "GruppeAnfuehrer", "Stufe", "ImLevel", "Gebiet", "KarteName" } do
		p:GetAttributeChangedSignal(a):Connect(function()
			if a == "GruppeId" or a == "GruppeAnfuehrer" or fenster.Visible then
				allesAktualisieren()
			end
		end)
	end
end
for _, p in Players:GetPlayers() do
	spielerBeobachten(p)
end
Players.PlayerAdded:Connect(function(p)
	spielerBeobachten(p)
	allesAktualisieren()
end)
Players.PlayerRemoving:Connect(function(p)
	if p == einladungVon then
		einladungSchliessen()
	end
	allesAktualisieren()
end)
allesAktualisieren()

---------------------------------------------------------------------
-- FREMDE BEUTE AUSBLENDEN (jeder sieht nur seine eigene)
---------------------------------------------------------------------
local versteck = Instance.new("Folder") -- fremde Beute wandert hierher (nur auf diesem Gerät, nicht in der Welt)
versteck.Name = "FremdeBeute"

local function beutePruefen(modell)
	if not modell:IsA("Model") then
		return
	end
	local function pruefen()
		local besitzer = modell:GetAttribute("Besitzer")
		if besitzer and besitzer ~= spieler.UserId and modell.Parent ~= versteck then
			modell.Parent = versteck
		end
	end
	pruefen()
	modell:GetAttributeChangedSignal("Besitzer"):Connect(pruefen)
end

task.spawn(function()
	local ordner = workspace:WaitForChild("Beute", 30)
	if not ordner then
		return
	end
	for _, m in ordner:GetChildren() do
		beutePruefen(m)
	end
	ordner.ChildAdded:Connect(beutePruefen)
end)
