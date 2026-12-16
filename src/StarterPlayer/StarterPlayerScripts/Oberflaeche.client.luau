-- Oberflaeche.client.luau
-- Läuft auf dem Gerät des Spielers und baut alles, was man auf dem Bildschirm sieht:
--   * den SHOP links (nur in der Lobby sichtbar)
--   * NACHRICHTEN in der Mitte ("Welle 1 von 3", "Level geschafft!" …)
--   * einen großen Jubel-Effekt mit Ton, wenn man ein Upgrade kauft

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Upgrades = require(ReplicatedStorage.Upgrades)
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local gold = spieler:WaitForChild("leaderstats"):WaitForChild("Gold")

-- Eine "ScreenGui" ist eine Ebene, auf der Knöpfe und Texte liegen
local gui = Instance.new("ScreenGui")
gui.Name = "Oberflaeche"
gui.ResetOnSpawn = false -- nach dem Sterben nicht neu bauen
gui.Parent = spieler:WaitForChild("PlayerGui")

-- Kleine Hilfe: runde Ecken für ein Element
local function rundeEcken(element, radius)
	local ecke = Instance.new("UICorner")
	ecke.CornerRadius = UDim.new(0, radius)
	ecke.Parent = element
end

---------------------------------------------------------------------
-- NACHRICHTEN IN DER MITTE
---------------------------------------------------------------------

local nachrichtText = Instance.new("TextLabel")
nachrichtText.Size = UDim2.new(0.8, 0, 0.12, 0)
nachrichtText.Position = UDim2.new(0.1, 0, 0.18, 0)
nachrichtText.BackgroundTransparency = 1
nachrichtText.TextScaled = true
nachrichtText.Font = Enum.Font.Fantasy
nachrichtText.TextColor3 = Color3.new(1, 1, 1)
nachrichtText.TextStrokeTransparency = 0
nachrichtText.TextTransparency = 1 -- anfangs unsichtbar
nachrichtText.TextStrokeTransparency = 1
nachrichtText.Parent = gui

local nachrichtNummer = 0
local function zeigeNachricht(text)
	nachrichtNummer += 1
	local meineNummer = nachrichtNummer
	nachrichtText.Text = text
	nachrichtText.TextTransparency = 0
	nachrichtText.TextStrokeTransparency = 0
	task.wait(2.5)
	-- Nur ausblenden, wenn inzwischen keine neuere Nachricht kam
	if meineNummer == nachrichtNummer then
		local info = TweenInfo.new(0.5)
		TweenService:Create(nachrichtText, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
end

Remotes.Nachricht.OnClientEvent:Connect(zeigeNachricht)

---------------------------------------------------------------------
-- SHOP (links)
---------------------------------------------------------------------

local shop = Instance.new("Frame")
shop.Size = UDim2.fromOffset(240, 190)
shop.Position = UDim2.new(0, 16, 0.5, -120)
shop.BackgroundColor3 = Color3.fromRGB(20, 16, 14)
shop.BackgroundTransparency = 0.15
shop.Parent = gui
rundeEcken(shop, 12)
-- Bronzefarbener Rahmen
local rahmen = Instance.new("UIStroke")
rahmen.Color = Color3.fromRGB(150, 110, 50)
rahmen.Thickness = 2
rahmen.Parent = shop

local titel = Instance.new("TextLabel")
titel.Size = UDim2.new(1, 0, 0, 36)
titel.BackgroundTransparency = 1
titel.Text = "HÄNDLER"
titel.Font = Enum.Font.Fantasy
titel.TextSize = 28
titel.TextColor3 = Color3.fromRGB(210, 170, 90)
titel.Parent = shop

-- Baut einen Upgrade-Knopf. art = "Schaden" oder "Leben"
local function knopfBauen(art, y)
	local knopf = Instance.new("TextButton")
	knopf.Size = UDim2.new(1, -20, 0, 66)
	knopf.Position = UDim2.fromOffset(10, y)
	knopf.Font = Enum.Font.FredokaOne
	knopf.TextSize = 18
	knopf.TextColor3 = Color3.new(1, 1, 1)
	knopf.TextWrapped = true
	knopf.AutoButtonColor = true
	knopf.Parent = shop
	rundeEcken(knopf, 8)

	-- Klick: dem Server sagen "ich will kaufen". Der Server prüft das Gold.
	knopf.Activated:Connect(function()
		Remotes.UpgradeKaufen:FireServer(art)
	end)
	return knopf
end

local schadenKnopf = knopfBauen("Schaden", 44)
local lebenKnopf = knopfBauen("Leben", 116)

-- Schreibt aktuelle Werte und Preise auf die Knöpfe
local function shopAktualisieren()
	local schadenStufe = spieler:GetAttribute("SchadenStufe") or 0
	local lebenStufe = spieler:GetAttribute("LebenStufe") or 0
	local schadenPreis = Upgrades.preis("Schaden", schadenStufe)
	local lebenPreis = Upgrades.preis("Leben", lebenStufe)

	schadenKnopf.Text = "⚔ Schaden +" .. Einstellungen.SchadenProStufe .. "  (" .. schadenPreis .. " Gold)\n"
		.. "jetzt: " .. Upgrades.schaden(schadenStufe) .. " · Stufe " .. schadenStufe
	lebenKnopf.Text = "❤ Leben +" .. Einstellungen.LebenProStufe .. "  (" .. lebenPreis .. " Gold)\n"
		.. "jetzt: " .. Upgrades.leben(lebenStufe) .. " · Stufe " .. lebenStufe

	-- Bronze = kaufbar, dunkelgrau = zu wenig Gold
	local kaufbar = Color3.fromRGB(120, 80, 30)
	local zuTeuer = Color3.fromRGB(50, 46, 44)
	schadenKnopf.BackgroundColor3 = if gold.Value >= schadenPreis then kaufbar else zuTeuer
	lebenKnopf.BackgroundColor3 = if gold.Value >= lebenPreis then kaufbar else zuTeuer

	-- Shop nur in der Lobby zeigen
	shop.Visible = not spieler:GetAttribute("ImLevel")
end

gold.Changed:Connect(shopAktualisieren)
spieler:GetAttributeChangedSignal("ImLevel"):Connect(shopAktualisieren)
shopAktualisieren()

---------------------------------------------------------------------
-- JUBEL BEIM KAUFEN
---------------------------------------------------------------------

local jubelText = Instance.new("TextLabel")
jubelText.AnchorPoint = Vector2.new(0.5, 0.5)
jubelText.Position = UDim2.fromScale(0.5, 0.42)
jubelText.Size = UDim2.fromScale(0.5, 0.12)
jubelText.BackgroundTransparency = 1
jubelText.TextScaled = true
jubelText.Font = Enum.Font.Fantasy
jubelText.TextColor3 = Color3.fromRGB(255, 220, 60)
jubelText.TextStrokeTransparency = 0
jubelText.Visible = false
jubelText.Parent = gui

local jubelTon = Instance.new("Sound")
jubelTon.SoundId = "rbxasset://sounds/electronicpingshort.wav" -- ein Ton, der in Roblox eingebaut ist
jubelTon.Volume = 0.6
jubelTon.Parent = gui

local function jubeln(text)
	jubelText.Text = text
	jubelText.Visible = true
	jubelText.TextTransparency = 0
	jubelText.TextStrokeTransparency = 0
	-- Erst klein, dann "ploppt" der Text groß auf
	jubelText.Size = UDim2.fromScale(0.2, 0.05)
	TweenService:Create(jubelText, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(0.5, 0.12),
	}):Play()
	SoundService:PlayLocalSound(jubelTon)
	task.wait(1)
	TweenService:Create(jubelText, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

for _, art in { "Schaden", "Leben" } do
	spieler:GetAttributeChangedSignal(art .. "Stufe"):Connect(function()
		shopAktualisieren()
		-- Beim Laden des Spielstands nicht jubeln, nur bei echten Käufen
		if spieler:GetAttribute("DatenGeladen") then
			local stufe = spieler:GetAttribute(art .. "Stufe")
			jubeln(string.upper(art) .. " STUFE " .. stufe .. "!")
		end
	end)
end

---------------------------------------------------------------------
-- JUBEL, WENN EIN NEUES LEVEL AUFGEHT
-- (Das Aussehen der Portale steuert Lobby.client.luau.)
---------------------------------------------------------------------

spieler:GetAttributeChangedSignal("Freigeschaltet"):Connect(function()
	-- Nicht beim Laden des Spielstands jubeln
	if spieler:GetAttribute("DatenGeladen") and (spieler:GetAttribute("Freigeschaltet") or 1) > 1 then
		jubeln("NEUES LEVEL OFFEN!")
	end
end)

---------------------------------------------------------------------
-- INVENTAR (Taste I oder Knopf unter dem Shop, nur in der Lobby)
-- Schließen: nochmal I, der Knopf, das X oben rechts oder Esc
---------------------------------------------------------------------

local UserInputService = game:GetService("UserInputService")
local Inventar = require(ReplicatedStorage.Inventar)

-- Knopf unter dem Shop
local inventarKnopf = Instance.new("TextButton")
inventarKnopf.Size = UDim2.new(1, -20, 0, 34)
inventarKnopf.Position = UDim2.fromOffset(10, 196)
inventarKnopf.BackgroundColor3 = Color3.fromRGB(60, 40, 25)
inventarKnopf.Font = Enum.Font.Fantasy
inventarKnopf.TextSize = 20
inventarKnopf.TextColor3 = Color3.fromRGB(230, 210, 170)
inventarKnopf.Text = "Inventar (I)"
inventarKnopf.Parent = shop
rundeEcken(inventarKnopf, 8)
shop.Size = UDim2.fromOffset(240, 240) -- Shop etwas höher machen, damit der Knopf hineinpasst

-- Das Inventar-Fenster in der Mitte
local fenster = Instance.new("Frame")
fenster.AnchorPoint = Vector2.new(0.5, 0.5)
fenster.Position = UDim2.fromScale(0.5, 0.5)
fenster.Size = UDim2.fromOffset(440, 420)
fenster.BackgroundColor3 = Color3.fromRGB(20, 16, 14)
fenster.BackgroundTransparency = 0.05
fenster.Visible = false
fenster.Parent = gui
rundeEcken(fenster, 12)
local fensterRahmen = Instance.new("UIStroke")
fensterRahmen.Color = Color3.fromRGB(150, 110, 50)
fensterRahmen.Thickness = 2
fensterRahmen.Parent = fenster

local fensterTitel = Instance.new("TextLabel")
fensterTitel.Size = UDim2.new(1, 0, 0, 40)
fensterTitel.BackgroundTransparency = 1
fensterTitel.Font = Enum.Font.Fantasy
fensterTitel.TextSize = 28
fensterTitel.TextColor3 = Color3.fromRGB(210, 170, 90)
fensterTitel.Text = "INVENTAR"
fensterTitel.Parent = fenster

local schadenInfo = Instance.new("TextLabel")
schadenInfo.Size = UDim2.new(1, -20, 0, 24)
schadenInfo.Position = UDim2.fromOffset(10, 40)
schadenInfo.BackgroundTransparency = 1
schadenInfo.Font = Enum.Font.Gotham
schadenInfo.TextSize = 16
schadenInfo.TextColor3 = Color3.fromRGB(200, 190, 170)
schadenInfo.Parent = fenster

-- Scrollbare Liste der Waffen
local liste = Instance.new("ScrollingFrame")
liste.Size = UDim2.new(1, -20, 1, -80)
liste.Position = UDim2.fromOffset(10, 70)
liste.BackgroundTransparency = 1
liste.ScrollBarThickness = 6
liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
liste.CanvasSize = UDim2.new()
liste.Parent = fenster
local anordnung = Instance.new("UIListLayout")
anordnung.Padding = UDim.new(0, 6)
anordnung.SortOrder = Enum.SortOrder.LayoutOrder
anordnung.Parent = liste

-- Kleiner Knopf in einer Zeile
local function zeilenKnopf(zeile, text, x, farbe, beiKlick)
	local k = Instance.new("TextButton")
	k.Size = UDim2.fromOffset(90, 30)
	k.Position = UDim2.new(1, x, 0.5, -15)
	k.BackgroundColor3 = farbe
	k.Font = Enum.Font.GothamBold
	k.TextSize = 14
	k.TextColor3 = Color3.new(1, 1, 1)
	k.Text = text
	k.Parent = zeile
	rundeEcken(k, 6)
	k.Activated:Connect(beiKlick)
	return k
end

-- Baut die Liste neu auf (bei jeder Änderung am Inventar)
local function inventarAktualisieren()
	for _, kind in liste:GetChildren() do
		if kind:IsA("Frame") or kind:IsA("TextLabel") then
			kind:Destroy()
		end
	end

	local waffen = Inventar.lesen(spieler)
	local angelegt = spieler:GetAttribute("Ausgeruestet")
	local bonus = Inventar.bonus(spieler)
	local grund = Upgrades.schaden(spieler:GetAttribute("SchadenStufe") or 0)
	schadenInfo.Text = "Schaden pro Schlag: " .. grund .. " + " .. bonus .. " (Waffe) = " .. (grund + bonus)
		.. "   ·   " .. #waffen .. "/" .. Einstellungen.InventarPlaetze .. " Plätze"

	if #waffen == 0 then
		local leer = Instance.new("TextLabel")
		leer.Size = UDim2.new(1, 0, 0, 60)
		leer.BackgroundTransparency = 1
		leer.Font = Enum.Font.Gotham
		leer.TextSize = 16
		leer.TextWrapped = true
		leer.TextColor3 = Color3.fromRGB(160, 150, 140)
		leer.Text = "Noch keine Waffen. Besiege Monster, manchmal lassen sie etwas fallen!"
		leer.Parent = liste
		return
	end

	-- Beste Waffen zuerst
	table.sort(waffen, function(a, b)
		return a.Bonus > b.Bonus
	end)

	for i, waffe in waffen do
		local s = Einstellungen.Seltenheiten[waffe.Seltenheit] or Einstellungen.Seltenheiten[1]
		local zeile = Instance.new("Frame")
		zeile.Size = UDim2.new(1, -8, 0, 48)
		zeile.BackgroundColor3 = Color3.fromRGB(35, 30, 26)
		zeile.LayoutOrder = i
		zeile.Parent = liste
		rundeEcken(zeile, 6)

		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -200, 1, 0)
		name.Position = UDim2.fromOffset(10, 0)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.Fantasy
		name.TextSize = 18
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = s.Farbe
		name.TextWrapped = true
		name.Text = waffe.Name .. "\n+" .. waffe.Bonus .. " Schaden · " .. s.Name
		name.Parent = zeile

		if waffe.Id == angelegt then
			local schild = Instance.new("TextLabel")
			schild.Size = UDim2.fromOffset(90, 30)
			schild.Position = UDim2.new(1, -190, 0.5, -15)
			schild.BackgroundTransparency = 1
			schild.Font = Enum.Font.GothamBold
			schild.TextSize = 14
			schild.TextColor3 = Color3.fromRGB(120, 220, 120)
			schild.Text = "angelegt"
			schild.Parent = zeile
		else
			zeilenKnopf(zeile, "Anlegen", -190, Color3.fromRGB(70, 100, 50), function()
				Remotes.Ausruesten:FireServer(waffe.Id)
			end)
		end
		zeilenKnopf(zeile, "Verkaufen\n" .. (waffe.Bonus * 2) .. " Gold", -95, Color3.fromRGB(110, 50, 30), function()
			Remotes.Verkaufen:FireServer(waffe.Id)
		end)
	end
end

local function inventarUmschalten()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
		return -- im Kampf ist das Inventar zu
	end
	fenster.Visible = not fenster.Visible
	if fenster.Visible then
		inventarAktualisieren()
	end
end

inventarKnopf.Activated:Connect(inventarUmschalten)

-- Schließen-Knopf (X) oben rechts im Fenster
local schliessen = Instance.new("TextButton")
schliessen.Size = UDim2.fromOffset(32, 32)
schliessen.Position = UDim2.new(1, -40, 0, 6)
schliessen.BackgroundColor3 = Color3.fromRGB(110, 40, 30)
schliessen.Font = Enum.Font.GothamBold
schliessen.TextSize = 18
schliessen.TextColor3 = Color3.new(1, 1, 1)
schliessen.Text = "X"
schliessen.Parent = fenster
rundeEcken(schliessen, 6)
schliessen.Activated:Connect(function()
	fenster.Visible = false
end)
UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	-- "schonBenutzt" ist true, wenn man z. B. gerade im Chat tippt
	if not schonBenutzt and eingabe.KeyCode == Enum.KeyCode.I then
		inventarUmschalten()
	elseif eingabe.KeyCode == Enum.KeyCode.Escape and fenster.Visible then
		fenster.Visible = false -- Esc schließt das Inventar auch
	end
end)

for _, attribut in { "Inventar", "Ausgeruestet", "SchadenStufe" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(function()
		if fenster.Visible then
			inventarAktualisieren()
		end
	end)
end
-- Beim Betreten eines Levels das Fenster schließen
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
	end
end)

---------------------------------------------------------------------
-- BOSS-LEBENSBALKEN (oben in der Mitte, solange ein Boss lebt)
---------------------------------------------------------------------

local CollectionService = game:GetService("CollectionService")

local bossRahmen = Instance.new("Frame")
bossRahmen.AnchorPoint = Vector2.new(0.5, 0)
bossRahmen.Position = UDim2.new(0.5, 0, 0, 12)
bossRahmen.Size = UDim2.fromOffset(520, 46)
bossRahmen.BackgroundColor3 = Color3.fromRGB(15, 10, 10)
bossRahmen.Visible = false
bossRahmen.Parent = gui
rundeEcken(bossRahmen, 6)
local bossStrich = Instance.new("UIStroke")
bossStrich.Color = Color3.fromRGB(150, 110, 50)
bossStrich.Thickness = 2
bossStrich.Parent = bossRahmen

local bossFuellung = Instance.new("Frame")
bossFuellung.Size = UDim2.fromScale(1, 1)
bossFuellung.BackgroundColor3 = Color3.fromRGB(150, 20, 20)
bossFuellung.BorderSizePixel = 0
bossFuellung.Parent = bossRahmen
rundeEcken(bossFuellung, 6)

local bossName = Instance.new("TextLabel")
bossName.Size = UDim2.fromScale(1, 1)
bossName.BackgroundTransparency = 1
bossName.Font = Enum.Font.Fantasy
bossName.TextSize = 24
bossName.TextColor3 = Color3.fromRGB(240, 220, 180)
bossName.TextStrokeTransparency = 0
bossName.Parent = bossRahmen

local function bossBeobachten(monster)
	if not monster:GetAttribute("Boss") then
		return
	end
	local humanoid = monster:WaitForChild("Humanoid", 5)
	if not humanoid then
		return
	end
	local function aktualisieren()
		local anteil = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
		TweenService:Create(bossFuellung, TweenInfo.new(0.2), { Size = UDim2.fromScale(anteil, 1) }):Play()
		bossName.Text = humanoid.DisplayName .. "   " .. math.ceil(humanoid.Health) .. " / " .. humanoid.MaxHealth
		bossRahmen.Visible = humanoid.Health > 0
	end
	humanoid.HealthChanged:Connect(aktualisieren)
	aktualisieren()
end

CollectionService:GetInstanceAddedSignal("Monster"):Connect(bossBeobachten)
CollectionService:GetInstanceRemovedSignal("Monster"):Connect(function(monster)
	if monster:GetAttribute("Boss") then
		bossRahmen.Visible = false
	end
end)
