-- Beute.luau (ModuleScript)
-- Erzeugt Waffen mit zufälliger Seltenheit, legt sie leuchtend auf den Boden
-- und steckt sie ins Inventar, wenn der Spieler darüber läuft.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local nachricht = ReplicatedStorage.Remotes.Nachricht

local Beute = {}

-- Ordner für alle Beute am Boden
local ordner = Instance.new("Folder")
ordner.Name = "Beute"
ordner.Parent = workspace

-- Wörter für zufällige Waffennamen (je seltener, desto beeindruckender)
local GRUNDNAMEN = { "Klinge", "Schwert", "Säbel", "Breitschwert", "Langschwert" }
local BEIWOERTER = {
	{ "Rostige", "Alte", "Schlichte", "Grobe" }, -- Gewöhnlich
	{ "Geschärfte", "Schwere", "Funkelnde", "Kalte" }, -- Magisch
	{ "Blutdurstige", "Sturmgeschmiedete", "Knochenbrecher-", "Mondhelle" }, -- Selten
	{ "Glutherz-", "Seelenfresser-", "Dämmerungs-", "Weltenende-" }, -- Legendär
}

local zufall = Random.new()

-- Würfelt eine Seltenheit aus (nach den Chancen in den Einstellungen)
local function seltenheitWuerfeln()
	local summe = 0
	for _, s in Einstellungen.Seltenheiten do
		summe += s.Chance
	end
	local wurf = zufall:NextNumber(0, summe)
	for nummer, s in Einstellungen.Seltenheiten do
		wurf -= s.Chance
		if wurf <= 0 then
			return nummer
		end
	end
	return 1
end

-- Erzeugt eine neue Waffe. levelNummer macht Waffen aus späteren Leveln stärker.
-- mindestSeltenheit (optional): z. B. 3 = mindestens "Selten" (für Bosse)
function Beute.waffeErzeugen(levelNummer, mindestSeltenheit)
	local seltenheit = math.max(seltenheitWuerfeln(), mindestSeltenheit or 1)
	local s = Einstellungen.Seltenheiten[seltenheit]
	local faktor = 1 + (levelNummer - 1) * Einstellungen.BeuteBonusProLevel
	local beiwoerter = BEIWOERTER[seltenheit]
	local beiwort = beiwoerter[zufall:NextInteger(1, #beiwoerter)]
	local grundname = GRUNDNAMEN[zufall:NextInteger(1, #GRUNDNAMEN)]
	-- Endet das Beiwort mit "-", wird es direkt angehängt: "Glutherz-Klinge"
	local name = if string.sub(beiwort, -1) == "-" then beiwort .. grundname else beiwort .. " " .. grundname
	return {
		Id = string.sub(HttpService:GenerateGUID(false), 1, 8), -- zufällige Kennung
		Name = name,
		Seltenheit = seltenheit,
		Bonus = math.floor(zufall:NextInteger(s.BonusMin, s.BonusMax) * faktor),
	}
end

-- Steckt eine Waffe ins Inventar. Gibt false zurück, wenn es voll ist.
function Beute.insInventar(player, waffe)
	local liste = Inventar.lesen(player)
	if #liste >= Einstellungen.InventarPlaetze then
		return false
	end
	table.insert(liste, waffe)
	Inventar.schreiben(player, liste)
	-- Die erste gefundene Waffe gleich anlegen
	if not player:GetAttribute("Ausgeruestet") then
		player:SetAttribute("Ausgeruestet", waffe.Id)
	end
	return true
end

-- Legt eine Waffe leuchtend an diese Stelle. Nur "besitzer" kann sie aufheben.
function Beute.fallenLassen(position, levelNummer, besitzer, mindestSeltenheit)
	if not besitzer then
		return
	end
	local waffe = Beute.waffeErzeugen(levelNummer, mindestSeltenheit)
	local s = Einstellungen.Seltenheiten[waffe.Seltenheit]

	local modell = Instance.new("Model")
	modell.Name = "Beute_" .. waffe.Name

	-- Unsichtbare Kiste zum Aufheben (größer als die Waffe, damit man sie leicht trifft)
	local zone = Instance.new("Part")
	zone.Name = "Zone"
	zone.Size = Vector3.new(4, 4, 4)
	zone.Position = position + Vector3.new(0, 2, 0)
	zone.Anchored = true
	zone.CanCollide = false
	zone.Transparency = 1
	zone.Parent = modell

	-- Die sichtbare Waffe (schwebt und dreht sich, siehe Beute.client.luau)
	local aussehen = Instance.new("Part")
	aussehen.Name = "Aussehen"
	aussehen.Size = Vector3.new(0.3, 2.5, 0.6)
	aussehen.CFrame = CFrame.new(zone.Position) * CFrame.Angles(0, 0, math.rad(30))
	aussehen.Anchored = true
	aussehen.CanCollide = false
	aussehen.Color = s.Farbe
	aussehen.Material = Enum.Material.Neon
	aussehen.Parent = modell
	aussehen:AddTag("Beute") -- für die Schwebe-Animation

	local licht = Instance.new("PointLight")
	licht.Color = s.Farbe
	licht.Range = 10
	licht.Brightness = 1 + waffe.Seltenheit
	licht.Parent = aussehen

	-- Ab "Selten": eine Lichtsäule, die man von weitem sieht
	if waffe.Seltenheit >= 3 then
		local saeule = Instance.new("Part")
		saeule.Name = "Lichtsaeule"
		saeule.Size = Vector3.new(0.4, 30, 0.4)
		saeule.Position = position + Vector3.new(0, 15, 0)
		saeule.Anchored = true
		saeule.CanCollide = false
		saeule.CanTouch = false
		saeule.Color = s.Farbe
		saeule.Material = Enum.Material.Neon
		saeule.Transparency = 0.5
		saeule.Parent = modell
	end

	-- Name in Seltenheits-Farbe über der Waffe
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 40)
	gui.StudsOffset = Vector3.new(0, 2.5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	gui.Parent = zone
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = waffe.Name
	text.TextScaled = true
	text.Font = Enum.Font.Fantasy
	text.TextColor3 = s.Farbe
	text.TextStrokeTransparency = 0
	text.Parent = gui

	modell.Parent = ordner

	-- Aufheben durch Berühren
	local aufgehoben = false
	local letzteWarnung = 0
	zone.Touched:Connect(function(teil)
		local player = Players:GetPlayerFromCharacter(teil.Parent)
		if aufgehoben or player ~= besitzer then
			return
		end
		if Beute.insInventar(player, waffe) then
			aufgehoben = true
			nachricht:FireClient(player, "Gefunden: " .. waffe.Name .. " (" .. s.Name .. ", +" .. waffe.Bonus .. " Schaden)")
			modell:Destroy()
		elseif os.clock() - letzteWarnung > 3 then
			letzteWarnung = os.clock()
			nachricht:FireClient(player, "Inventar voll! Verkaufe Waffen in der Lobby (Taste I).")
		end
	end)

	-- Nach einer Weile verschwindet liegengelassene Beute
	task.delay(Einstellungen.BeuteLebensdauer, function()
		if modell.Parent then
			modell:Destroy()
		end
	end)
end

return Beute
