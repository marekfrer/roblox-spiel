-- Handwerk.client.luau
-- Der Amboss in der Lobby (hingehen und F drücken).
-- Links wählt man ein Item aus dem Inventar, rechts sieht man es groß und wendet
-- ein Material darauf an (oder zerlegt es in Materialien).
--   Funkenstaub = Seltenheit hoch    Wandelsand = Eigenschaften neu würfeln
--   Runenkern   = schwächste Eigenschaft ersetzen    Härteöl = +5 % Qualität

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local UiStil = require(ReplicatedStorage.UiStil)
local ItemAnzeige = require(script.Parent:WaitForChild("ItemAnzeige"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "HandwerkFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = spieler:WaitForChild("PlayerGui")

local SPALTEN, ZEILEN, ZELLE = 8, 8, 40
local breite = SPALTEN * (ZELLE + 3)
local fenster, inhalt = UiStil.fenster(gui, "AMBOSS", breite + 470, ZEILEN * (ZELLE + 3) + 90)
local info = UiStil.infoKasten(gui)

UiStil.text(inhalt, {
	Size = UDim2.fromOffset(breite, 20), Font = Enum.Font.Fantasy, TextSize = 18, TextColor3 = F.Titel,
	Text = "Item wählen",
})
local raster = Instance.new("ScrollingFrame")
raster.Position = UDim2.fromOffset(0, 24)
raster.Size = UDim2.fromOffset(breite + 8, ZEILEN * (ZELLE + 3))
raster.BackgroundTransparency = 1
raster.ScrollBarThickness = 4
raster.AutomaticCanvasSize = Enum.AutomaticSize.Y
raster.CanvasSize = UDim2.new()
raster.Parent = inhalt

-- Rechte Seite: das gewählte Item
local rechts = Instance.new("Frame")
rechts.Position = UDim2.fromOffset(breite + 20, 0)
rechts.Size = UDim2.new(1, -(breite + 20), 1, 0)
rechts.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
rechts.Parent = inhalt
UiStil.ecken(rechts, 8)
local itemText = UiStil.text(rechts, {
	Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 200), RichText = true,
	TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	Text = "Wähle links ein Item.",
})
local knoepfe = Instance.new("Frame")
knoepfe.Position = UDim2.new(0, 12, 1, -150)
knoepfe.Size = UDim2.new(1, -24, 0, 140)
knoepfe.BackgroundTransparency = 1
knoepfe.Parent = rechts
local knopfGitter = Instance.new("UIGridLayout")
knopfGitter.CellSize = UDim2.new(0.5, -4, 0, 40)
knopfGitter.CellPadding = UDim2.fromOffset(8, 8)
knopfGitter.SortOrder = Enum.SortOrder.LayoutOrder
knopfGitter.Parent = knoepfe

local ausgewaehlt = nil
local materialKnoepfe = {}

for i, name in Items.MaterialReihenfolge do
	local def = Items.Materialien[name]
	local k = UiStil.knopf(knoepfe, def.Name, function()
		if ausgewaehlt then
			Remotes.Handwerk:FireServer(ausgewaehlt, name)
		end
	end, { LayoutOrder = i, TextSize = 14, TextColor3 = def.Farbe, BackgroundColor3 = Color3.fromRGB(30, 24, 20) })
	UiStil.rahmen(k, def.Farbe, 1)
	k.MouseEnter:Connect(function()
		info.zeigen("<b>" .. def.Name .. "</b>\n" .. def.Text, def.Farbe)
	end)
	k.MouseLeave:Connect(info.verstecken)
	materialKnoepfe[name] = k
end
local zerlegen = UiStil.knopf(knoepfe, "Zerlegen", function()
	if ausgewaehlt then
		Remotes.Handwerk:FireServer(ausgewaehlt, "Zerlegen")
		ausgewaehlt = nil
	end
end, { LayoutOrder = 10, TextSize = 14, BackgroundColor3 = F.KnopfRot })
zerlegen.MouseEnter:Connect(function()
	info.zeigen("<b>Zerlegen</b>\nDas Item verschwindet, du bekommst Materialien.\nJe seltener das Item, desto mehr.")
end)
zerlegen.MouseLeave:Connect(info.verstecken)

local function aktualisieren()
	if not fenster.Visible then
		return
	end
	local liste = ItemAnzeige.sortieren(Inventar.lesen(spieler))
	ItemAnzeige.raster(raster, liste, SPALTEN * ZEILEN, ZELLE, function(item)
		ausgewaehlt = item.Id
		aktualisieren()
	end, info, function(item)
		return item.Id == ausgewaehlt
	end)
	local item = ausgewaehlt and Inventar.finden(liste, ausgewaehlt)
	local material = Inventar.material(spieler)
	for name, k in materialKnoepfe do
		k.Text = Items.Materialien[name].Name .. "  (" .. (material[name] or 0) .. ")"
		k.AutoButtonColor = item ~= nil and (material[name] or 0) > 0
		k.TextTransparency = if k.AutoButtonColor then 0 else 0.5
	end
	zerlegen.TextTransparency = if item then 0 else 0.5
	if item then
		itemText.Text = ItemAnzeige.text(item)
	else
		ausgewaehlt = nil
		itemText.Text = "Wähle links ein Item aus deinem Inventar.\n\nMaterialien findest du bei Monstern, beim Zerlegen und beim Händler."
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "AmbossPrompt" then
		fenster.Visible = true
		aktualisieren()
	end
end)
fenster:GetPropertyChangedSignal("Visible"):Connect(info.verstecken)
for _, attribut in { "Inventar", "Material", "Ausruestung" } do
	spieler:GetAttributeChangedSignal(attribut):Connect(aktualisieren)
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
	end
end)
