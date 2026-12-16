-- Beute.luau (ModuleScript)
-- Erzeugt Items (Waffe, Helm, Brustpanzer, Ring) mit zufälliger Seltenheit und
-- zufälligen Eigenschaften, legt sie leuchtend auf den Boden und steckt sie ins
-- Inventar, wenn der Spieler darüber läuft.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local nachricht = ReplicatedStorage.Remotes.Nachricht

local Beute = {}

-- Ordner für alle Beute am Boden
local ordner = Instance.new("Folder")
ordner.Name = "Beute"
ordner.Parent = workspace

-- Wörter für zufällige Namen
local BEIWOERTER = {
	{ "Rostige(r)", "Alte(r)", "Schlichte(r)", "Grobe(r)" }, -- Gewöhnlich
	{ "Geschärfte(r)", "Schwere(r)", "Funkelnde(r)", "Kalte(r)" }, -- Magisch
}
-- Seltene und legendäre Items bekommen zusammengesetzte Namen wie "Glutzorn-Helm"
local NAME_ANFANG = { "Asche", "Sturm", "Blut", "Dorn", "Nacht", "Eis", "Glut", "Grab", "Knochen", "Mond" }
local NAME_ENDE = { "wacht", "biss", "ruf", "schwur", "sang", "fall", "zorn", "herz", "fluch", "dorn" }
local LEGENDAER_ZUSATZ = { "der Verdammten", "des Weltenendes", "der Dämmerung", "der Seelen" }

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

local function auswahl(liste)
	return liste[zufall:NextInteger(1, #liste)]
end

-- Erzeugt einen Namen passend zu Seltenheit und Item-Art
local function nameErzeugen(seltenheit, typ)
	local grund = auswahl(Items.Grundnamen[typ])
	if seltenheit <= 2 then
		-- "(r)" entfernen: einfache Lösung für die deutsche Grammatik
		local beiwort = string.gsub(auswahl(BEIWOERTER[seltenheit]), "%(r%)", "")
		return beiwort .. " " .. grund
	end
	local name = auswahl(NAME_ANFANG) .. auswahl(NAME_ENDE) .. "-" .. grund
	if seltenheit == 4 then
		name ..= " " .. auswahl(LEGENDAER_ZUSATZ)
	end
	return name
end

-- Erzeugt ein neues Item mit zufälliger Art, Seltenheit und zufälligen Eigenschaften.
-- levelNummer macht Items aus späteren Leveln stärker.
-- mindestSeltenheit (optional): z. B. 3 = mindestens "Selten" (für Bosse)
function Beute.itemErzeugen(levelNummer, mindestSeltenheit)
	local seltenheit = math.max(seltenheitWuerfeln(), mindestSeltenheit or 1)
	local typ = auswahl(Items.Plaetze)
	local faktor = 1 + (levelNummer - 1) * Einstellungen.BeuteBonusProLevel
	local legendaer = if seltenheit == 4 then 1.3 else 1

	-- Grundwert (Schaden oder Rüstung)
	local grenzen = Items.Grundwert[typ]
	local grund = math.floor(zufall:NextInteger(grenzen[1], grenzen[2]) * faktor * (1 + (seltenheit - 1) * 0.15))

	-- Zufällige Modifikatoren, die zu dieser Item-Art passen (jeder höchstens einmal)
	local moeglich = {}
	for art, def in Items.Mods do
		if table.find(def.Arten, typ) then
			table.insert(moeglich, art)
		end
	end
	local anzahl = zufall:NextInteger(Items.ModAnzahl[seltenheit][1], Items.ModAnzahl[seltenheit][2])
	local mods = {}
	for _ = 1, math.min(anzahl, #moeglich) do
		local art = table.remove(moeglich, zufall:NextInteger(1, #moeglich))
		local def = Items.Mods[art]
		local wert = math.max(1, math.floor(zufall:NextInteger(def.Min, def.Max) * faktor * legendaer))
		table.insert(mods, { A = art, W = wert })
	end

	return {
		Id = string.sub(HttpService:GenerateGUID(false), 2, 9), -- zufällige Kennung
		Name = nameErzeugen(seltenheit, typ),
		Typ = typ,
		Seltenheit = seltenheit,
		Grund = grund,
		Mods = mods,
	}
end

-- Steckt ein Item ins Inventar. Gibt false zurück, wenn es voll ist.
-- Ist der passende Ausrüstungsplatz noch leer, wird es gleich angelegt.
function Beute.insInventar(player, item)
	local liste = Inventar.lesen(player)
	if #liste >= Einstellungen.InventarPlaetze then
		return false
	end
	table.insert(liste, item)
	Inventar.schreiben(player, liste)
	local ids = Inventar.ausruestungIds(player)
	if not ids[item.Typ] then
		ids[item.Typ] = item.Id
		Inventar.ausruestungSchreiben(player, ids)
	end
	return true
end

-- Legt ein Item leuchtend an diese Stelle. Nur "besitzer" kann es aufheben.
function Beute.fallenLassen(position, levelNummer, besitzer, mindestSeltenheit)
	if not besitzer then
		return
	end
	local waffe = Beute.itemErzeugen(levelNummer, mindestSeltenheit)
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
	zone.CanQuery = false -- Geschosse fliegen hindurch
	zone.Parent = modell

	-- Das sichtbare Item (schwebt und dreht sich, siehe Beute.client.luau).
	-- Form je nach Art: Waffe lang, Helm rund, Brustpanzer breit, Ring klein.
	local formen = {
		Waffe = { Enum.PartType.Block, Vector3.new(0.3, 2.5, 0.6) },
		Helm = { Enum.PartType.Ball, Vector3.new(1.2, 1.2, 1.2) },
		Ruestung = { Enum.PartType.Block, Vector3.new(1.6, 1.8, 0.6) },
		Ring = { Enum.PartType.Cylinder, Vector3.new(0.3, 0.9, 0.9) },
	}
	local form = formen[waffe.Typ] or formen.Waffe
	local aussehen = Instance.new("Part")
	aussehen.Name = "Aussehen"
	aussehen.Shape = form[1]
	aussehen.Size = form[2]
	aussehen.CFrame = CFrame.new(zone.Position) * CFrame.Angles(0, 0, math.rad(30))
	aussehen.Anchored = true
	aussehen.CanCollide = false
	aussehen.CanQuery = false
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
			nachricht:FireClient(player, "Gefunden: " .. waffe.Name .. " (" .. s.Name .. ")")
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
