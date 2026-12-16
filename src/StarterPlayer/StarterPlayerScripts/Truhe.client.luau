-- Truhe.client.luau
-- Die Truhe in der Lobby (hingehen und F drücken). Hier lagert man Items, die man
-- gerade nicht braucht, damit das Inventar nicht voll wird.
-- Links das Inventar, rechts die Truhe: Klick auf ein Item = auf die andere Seite legen.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local UiStil = require(ReplicatedStorage.UiStil)
local ItemAnzeige = require(script.Parent:WaitForChild("ItemAnzeige"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "TruheFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = spieler:WaitForChild("PlayerGui")

local SPALTEN, ZEILEN, ZELLE = 10, 6, 40
local breite = SPALTEN * (ZELLE + 3)
local fenster, inhalt = UiStil.fenster(gui, "TRUHE", breite * 2 + 70, ZEILEN * (ZELLE + 3) + 120)
local info = UiStil.infoKasten(gui)

local function seite(x, titelText)
	local titel = UiStil.text(inhalt, {
		Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(breite, 20),
		Font = UiStil.Schrift.Schild, TextSize = 17, TextColor3 = F.GoldHell, Text = titelText,
	})
	local raster = Instance.new("Frame")
	raster.Position = UDim2.fromOffset(x, 24)
	raster.Size = UDim2.fromOffset(breite, ZEILEN * (ZELLE + 3))
	raster.BackgroundTransparency = 1
	raster.Parent = inhalt
	return raster, titel
end
local links, linksTitel = seite(0, "Inventar")
local rechts, rechtsTitel = seite(breite + 46, "Truhe")
UiStil.text(inhalt, {
	Position = UDim2.fromOffset(breite + 4, 24 + ZEILEN * (ZELLE + 3) / 2 - 20), Size = UDim2.fromOffset(38, 40),
	Font = UiStil.Schrift.Fett, TextSize = 22, TextColor3 = F.Gold, Text = "⇄",
})
UiStil.text(inhalt, {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 20),
	TextSize = 13, TextColor3 = F.TextLeise,
	Text = "Klick auf ein Item legt es auf die andere Seite. Angelegte Items werden beim Einlagern abgelegt.",
})

local function aktualisieren()
	if not fenster.Visible then
		return
	end
	local inventar = ItemAnzeige.sortieren(Inventar.lesen(spieler))
	local truhe = ItemAnzeige.sortieren(Inventar.truheLesen(spieler))
	linksTitel.Text = "INVENTAR  (" .. #inventar .. " / " .. Einstellungen.InventarPlaetze .. ")"
	rechtsTitel.Text = "TRUHE  (" .. #truhe .. " / " .. Einstellungen.TruhePlaetze .. ")"
	ItemAnzeige.raster(links, inventar, SPALTEN * ZEILEN, ZELLE, function(item)
		info.verstecken()
		Remotes.Truhe:FireServer("einlagern", item.Id)
	end, info, function(item)
		return Inventar.istAngelegt(spieler, item.Id)
	end)
	ItemAnzeige.raster(rechts, truhe, SPALTEN * ZEILEN, ZELLE, function(item)
		info.verstecken()
		Remotes.Truhe:FireServer("holen", item.Id)
	end, info)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "TruhePrompt" then
		fenster.Visible = true
		aktualisieren()
	end
end)
fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
for _, attribut in { "Inventar", "Truhe", "Ausruestung" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
	end
end)
