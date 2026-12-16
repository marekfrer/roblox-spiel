-- Oberflaeche.client.luau
-- Läuft auf dem Gerät des Spielers und baut:
--   * NACHRICHTEN in der Mitte als Banner ("Kontrollpunkt erreicht", "Gebiet geschafft!" …)
--   * ein großes goldenes Jubel-Banner mit Ton, wenn man ein Upgrade kauft
--   * die MENÜLEISTE unten in der Mitte (nur Lobby; die anderen Skripte legen dort ihre Knöpfe hinein)
--   * Esc schließt alle Fenster
-- Händler, Zielanzeige und Boss-Balken liegen jetzt in Haendler.client.luau und Hud.client.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local UserInputService = game:GetService("UserInputService")

local UiStil = require(ReplicatedStorage.UiStil)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer

-- Eine "ScreenGui" ist eine Ebene, auf der Knöpfe und Texte liegen
local gui = Instance.new("ScreenGui")
gui.Name = "Oberflaeche"
gui.ResetOnSpawn = false -- nach dem Sterben nicht neu bauen
gui.Parent = spieler:WaitForChild("PlayerGui")

---------------------------------------------------------------------
-- BANNER: ein dunkles Band, das zu den Seiten ausläuft, mit Goldlinien
-- darüber und darunter. Für Nachrichten (klein) und Jubel (groß).
---------------------------------------------------------------------
local function bannerBauen(y, hoehe, textGroesse, textFarbe)
	-- CanvasGroup: kann samt Inhalt auf einmal ein- und ausgeblendet werden
	local banner = Instance.new("CanvasGroup")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, y)
	banner.Size = UDim2.new(0.7, 0, 0, hoehe)
	banner.BackgroundTransparency = 1
	banner.GroupTransparency = 1
	banner.Parent = gui
	local band = Instance.new("Frame")
	band.Size = UDim2.fromScale(1, 1)
	band.BackgroundColor3 = Color3.fromRGB(10, 8, 7)
	band.BorderSizePixel = 0
	band.Parent = banner
	local ausblenden = Instance.new("UIGradient")
	ausblenden.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.25),
		NumberSequenceKeypoint.new(0.75, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	ausblenden.Parent = band
	UiStil.trenner(banner, 1, 0.8)
	UiStil.trenner(banner, hoehe - 1, 0.8)
	local text = UiStil.text(banner, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -40, 1, -10),
		Font = UiStil.Schrift.Titel,
		TextSize = textGroesse,
		TextColor3 = textFarbe,
		TextStrokeTransparency = 0.4,
		TextStrokeColor3 = Color3.fromRGB(20, 10, 0),
		TextWrapped = true,
	})
	local skala = Instance.new("UIScale")
	skala.Parent = banner
	return banner, text, skala
end

---------------------------------------------------------------------
-- NACHRICHTEN IN DER MITTE ("Kontrollpunkt erreicht", "Gebiet geschafft!" …)
---------------------------------------------------------------------
local nachricht, nachrichtText = bannerBauen(0.22, 54, 30, UiStil.Farben.GoldHell)

local nachrichtNummer = 0
local function zeigeNachricht(text)
	nachrichtNummer += 1
	local meineNummer = nachrichtNummer
	nachrichtText.Text = text
	TweenService:Create(nachricht, TweenInfo.new(0.25), { GroupTransparency = 0 }):Play()
	task.wait(2.5)
	-- Nur ausblenden, wenn inzwischen keine neuere Nachricht kam
	if meineNummer == nachrichtNummer then
		TweenService:Create(nachricht, TweenInfo.new(0.6), { GroupTransparency = 1 }):Play()
	end
end

Remotes.Nachricht.OnClientEvent:Connect(zeigeNachricht)

---------------------------------------------------------------------
-- JUBEL BEIM KAUFEN (großes goldenes Banner, das kurz aufploppt)
---------------------------------------------------------------------
local jubel, jubelText, jubelSkala = bannerBauen(0.4, 86, 50, Color3.fromRGB(255, 215, 110))

local jubelTon = Instance.new("Sound")
jubelTon.SoundId = "rbxasset://sounds/electronicpingshort.wav" -- ein Ton, der in Roblox eingebaut ist
jubelTon.Volume = 0.6
jubelTon.Parent = gui

local jubelNummer = 0
local function jubeln(text)
	jubelNummer += 1
	local meine = jubelNummer
	jubelText.Text = text
	jubel.GroupTransparency = 0
	-- Erst klein, dann "ploppt" das Banner groß auf
	jubelSkala.Scale = 0.6
	TweenService:Create(jubelSkala, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	SoundService:PlayLocalSound(jubelTon)
	task.wait(1.3)
	if meine == jubelNummer then
		TweenService:Create(jubel, TweenInfo.new(0.5), { GroupTransparency = 1 }):Play()
	end
end

for _, art in { "Schaden", "Leben" } do
	spieler:GetAttributeChangedSignal(art .. "Stufe"):Connect(function()
		-- Beim Laden des Spielstands nicht jubeln, nur bei echten Käufen
		if spieler:GetAttribute("DatenGeladen") then
			local stufe = spieler:GetAttribute(art .. "Stufe")
			jubeln(UiStil.gross(art) .. " · STUFE " .. stufe)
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
-- MENÜLEISTE unten in der Mitte (nur in der Lobby). Andere Skripte (Händler, Inventar,
-- Fertigkeiten, Passivbaum, Klassenwahl) legen hier ihre Knöpfe hinein: Sie suchen den
-- Rahmen "Menue" (siehe UiStil.menueKnopf).
-- Aufbau: "MenueLeiste" ist die verzierte Metallleiste, darin liegt "Menue" mit den Knöpfen.
-- (Getrennt, weil das UIListLayout sonst auch die Zier-Rahmen als Knöpfe einsortieren würde.)
---------------------------------------------------------------------
local leiste = Instance.new("Frame")
leiste.Name = "MenueLeiste"
leiste.AnchorPoint = Vector2.new(0.5, 1)
leiste.Position = UDim2.new(0.5, 0, 1, -36)
leiste.Size = UDim2.fromOffset(200, 64)
leiste.BackgroundColor3 = UiStil.Farben.Eisen
leiste.BackgroundTransparency = 0.05
leiste.Parent = gui
UiStil.ecken(leiste, 6)
UiStil.verzieren(leiste)
local leisteSkala = UiStil.hudSkala(leiste)

local menue = Instance.new("Frame")
menue.Name = "Menue"
menue.Size = UDim2.fromScale(1, 1)
menue.BackgroundTransparency = 1
menue.Parent = leiste
local menueListe = Instance.new("UIListLayout")
menueListe.FillDirection = Enum.FillDirection.Horizontal
menueListe.HorizontalAlignment = Enum.HorizontalAlignment.Center
menueListe.VerticalAlignment = Enum.VerticalAlignment.Center
menueListe.Padding = UDim.new(0, 8)
menueListe.SortOrder = Enum.SortOrder.LayoutOrder
menueListe.Parent = menue

-- Die Leiste wächst mit, wenn Knöpfe dazukommen
-- (AbsoluteContentSize ist schon verkleinert, deshalb durch die HUD-Skala teilen)
local function leisteAnpassen()
	local breite = menueListe.AbsoluteContentSize.X / math.max(0.01, leisteSkala.Scale)
	leiste.Size = UDim2.fromOffset(math.max(200, breite + 40), 64)
end
menueListe:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(leisteAnpassen)
leisteAnpassen()

local function menueZeigen()
	leiste.Visible = not spieler:GetAttribute("ImLevel")
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(menueZeigen)
menueZeigen()

---------------------------------------------------------------------
-- ESC schließt alle offenen Fenster (Inventar, Passivbaum, Truhe …)
---------------------------------------------------------------------
UserInputService.InputBegan:Connect(function(eingabe)
	if eingabe.KeyCode == Enum.KeyCode.Escape then
		UiStil.alleSchliessen(spieler)
	end
end)
