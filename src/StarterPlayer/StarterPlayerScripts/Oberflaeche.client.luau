-- Oberflaeche.client.luau
-- Läuft auf dem Gerät des Spielers und baut:
--   * NACHRICHTEN in der Mitte als Banner ("Kontrollpunkt erreicht", "Gebiet geschafft!" …)
--   * ein großes goldenes Jubel-Banner mit Ton, wenn man ein Upgrade kauft
--   * das MENÜ links unten neben den Tränken (die anderen Skripte legen dort ihre Knöpfe hinein)
--   * Esc schließt alle Fenster
-- Händler, Zielanzeige und Boss-Balken liegen jetzt in Haendler.client.luau und Hud.client.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UserInputService = game:GetService("UserInputService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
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
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, y)
	banner.Size = UDim2.new(0.7, 0, 0, hoehe)
	banner.BackgroundTransparency = 1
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
	-- Blende: das ganze Banner samt Linien und Text weich ein- und ausblenden. Anfangs unsichtbar.
	local blende = UiStil.blende(banner)
	blende.sofortWeg()
	return blende, text, skala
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
	nachricht.zeigen(0.25)
	task.wait(2.5)
	-- Nur ausblenden, wenn inzwischen keine neuere Nachricht kam
	if meineNummer == nachrichtNummer then
		nachricht.verstecken(0.6)
	end
end

Remotes.Nachricht.OnClientEvent:Connect(zeigeNachricht)

---------------------------------------------------------------------
-- JUBEL BEIM KAUFEN (großes goldenes Banner, das kurz aufploppt)
---------------------------------------------------------------------
local jubel, jubelText, jubelSkala = bannerBauen(0.4, 86, 50, Color3.fromRGB(255, 215, 110))

local Klaenge = require(game:GetService("ReplicatedStorage"):WaitForChild("Klaenge"))

local jubelNummer = 0
local function jubeln(text)
	jubelNummer += 1
	local meine = jubelNummer
	jubelText.Text = text
	jubel.zeigen(0)
	-- Erst klein, dann "ploppt" das Banner groß auf
	jubelSkala.Scale = 0.6
	TweenService:Create(jubelSkala, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	Klaenge.spielen("Jubel", { lautstaerke = 0.6 }) -- Ton aus ReplicatedStorage/Klaenge.luau
	task.wait(1.3)
	if meine == jubelNummer then
		jubel.verstecken(0.5)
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
	-- (Nach dem letzten Gebiet zählt der Wert weiter hoch, dann gibt es kein neues Level mehr.)
	local frei = spieler:GetAttribute("Freigeschaltet") or 1
	if spieler:GetAttribute("DatenGeladen") and frei > 1 and frei <= #Einstellungen.Level then
		jubeln("NEUES LEVEL OFFEN!")
	end
end)

---------------------------------------------------------------------
-- MENÜ links unten auf dem Metallarm neben den Tränken (die Mitte unten bleibt frei).
-- Andere Skripte (Händler, Inventar, Fertigkeiten, Passivbaum, Klassenwahl, Weltkarte)
-- legen hier ihre Knöpfe hinein: Sie suchen den Rahmen "Menue" (siehe UiStil.menueKnopf).
-- Aufbau: "MenueLeiste" ist die verzierte Platte, darin liegt "Menue" mit den Knöpfen
-- (3 Spalten, 2 Reihen). Getrennt, weil das Raster sonst auch die Zier-Rahmen einsortieren würde.
-- Die Platte hängt in der Gruppe "Links" der Kugel-Anzeige und schrumpft mit ihr.
---------------------------------------------------------------------
local linkeGruppe = spieler.PlayerGui:WaitForChild("Kugeln"):WaitForChild("Links")
local MENUE_SPALTEN, KNOPF_B, KNOPF_H, LUECKE = 3, 94, 30, 4

local leiste = Instance.new("Frame")
leiste.Name = "MenueLeiste"
leiste.AnchorPoint = Vector2.new(0, 1)
leiste.Position = UDim2.new(0, linkeGruppe:GetAttribute("MenueX") or 322, 1, -16)
leiste.Size = UDim2.fromOffset(MENUE_SPALTEN * KNOPF_B + (MENUE_SPALTEN - 1) * LUECKE + 16, 2 * KNOPF_H + LUECKE + 18)
leiste.BackgroundColor3 = UiStil.Farben.Eisen
leiste.BackgroundTransparency = 0.05
leiste.Parent = linkeGruppe
UiStil.ecken(leiste, 5)
UiStil.verzieren(leiste)

local menue = Instance.new("Frame")
menue.Name = "Menue"
menue.Position = UDim2.fromOffset(8, 9)
menue.Size = UDim2.new(1, -16, 1, -18)
menue.BackgroundTransparency = 1
menue.Parent = leiste
local menueRaster = Instance.new("UIGridLayout")
menueRaster.CellSize = UDim2.fromOffset(KNOPF_B, KNOPF_H)
menueRaster.CellPadding = UDim2.fromOffset(LUECKE, LUECKE)
menueRaster.FillDirectionMaxCells = MENUE_SPALTEN
menueRaster.HorizontalAlignment = Enum.HorizontalAlignment.Left
menueRaster.VerticalAlignment = Enum.VerticalAlignment.Bottom
menueRaster.SortOrder = Enum.SortOrder.LayoutOrder
menueRaster.Parent = menue

---------------------------------------------------------------------
-- ESC schließt alle offenen Fenster (Inventar, Passivbaum, Truhe …)
---------------------------------------------------------------------
UserInputService.InputBegan:Connect(function(eingabe)
	if eingabe.KeyCode == Enum.KeyCode.Escape then
		UiStil.alleSchliessen(spieler)
	end
end)
