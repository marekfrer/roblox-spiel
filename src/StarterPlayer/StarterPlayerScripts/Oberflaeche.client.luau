-- Oberflaeche.client.luau
-- Läuft auf dem Gerät des Spielers und baut:
--   * NACHRICHTEN in der Mitte ("Kontrollpunkt erreicht", "Gebiet geschafft!" …)
--   * einen großen Jubel-Effekt mit Ton, wenn man ein Upgrade kauft
--   * das MENÜ links in der Lobby (die anderen Skripte legen dort ihre Knöpfe hinein)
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
-- MENÜ links (nur in der Lobby). Andere Skripte (Händler, Inventar, Fertigkeiten,
-- Passivbaum, Klassenwahl) legen hier ihre Knöpfe hinein: Sie suchen den Rahmen "Menue".
---------------------------------------------------------------------

local menue = Instance.new("Frame")
menue.Name = "Menue"
menue.Size = UDim2.fromOffset(220, 260)
menue.Position = UDim2.new(0, 16, 0.5, -130)
menue.BackgroundTransparency = 1
menue.Parent = gui
local menueListe = Instance.new("UIListLayout")
menueListe.Padding = UDim.new(0, 6)
menueListe.SortOrder = Enum.SortOrder.LayoutOrder
menueListe.Parent = menue

local function menueZeigen()
	menue.Visible = not spieler:GetAttribute("ImLevel")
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
