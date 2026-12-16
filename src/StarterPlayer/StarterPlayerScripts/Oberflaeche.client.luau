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
shop.Position = UDim2.new(0, 16, 0.5, -95)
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
