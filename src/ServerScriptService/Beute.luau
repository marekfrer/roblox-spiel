-- Beute.luau (ModuleScript)
-- Alles, was Monster fallen lassen:
--   * Items (Waffe, Rüstungsteile, Schmuck) mit Seltenheit und zufälligen Eigenschaften
--   * Rohe Runensteine, rohe Verstärkungssteine, Fassungsmeißel und Schleifstaub (Edelsteine.luau)
--   * Währung (Funkenstaub & Co., siehe Waehrung.luau) und Gold
-- Beute springt in einem kleinen Bogen aus dem Monster und bleibt mit einem farbigen
-- Namensschild liegen. Wertvolles bekommt eine Lichtsäule. Aufheben: drüberlaufen.
-- Nur der Spieler, dem die Beute gehört, kann sie aufheben.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local Edelsteine = require(ReplicatedStorage.Edelsteine)
local Waehrung = require(ReplicatedStorage.Waehrung)
local UiStil = require(ReplicatedStorage.UiStil)
local ItemWuerfel = require(script.Parent.ItemWuerfel)
local Charakter = require(script.Parent.Charakter)
local nachricht = ReplicatedStorage.Remotes.Nachricht

local Beute = {}

local ordner = Instance.new("Folder")
ordner.Name = "Beute"
ordner.Parent = workspace

local zufall = Random.new()

local FARBE_RUNE = Color3.fromRGB(90, 220, 200)
local FARBE_VERST = Color3.fromRGB(120, 230, 170)
local FARBE_GOLD = Color3.fromRGB(255, 210, 80)

-- Steckt ein Item ins Inventar. Gibt false zurück, wenn es voll ist.
-- Ist ein passender Ausrüstungsplatz noch leer, wird es gleich angelegt.
function Beute.insInventar(player, item)
	local liste = Inventar.lesen(player)
	if #liste >= Einstellungen.InventarPlaetze then
		return false
	end
	table.insert(liste, item)
	Inventar.schreiben(player, liste)
	local ids = Inventar.ausruestungIds(player)
	for _, platz in Items.plaetzeFuer(item.Typ) do
		if not ids[platz] then
			ids[platz] = item.Id
			Inventar.ausruestungSchreiben(player, ids)
			break
		end
	end
	return true
end

-- Baut das Aussehen eines Drops und lässt ihn in einem Bogen auf den Boden springen.
-- art: "Item", "Rune", "Verst", "Material", "Gold". Gibt die Aufhebe-Zone zurück.
-- attribute = zusätzliche Angaben für den Beutefilter auf dem Gerät (Seltenheit, IL, Wert, Gold …)
local function dropBauen(position, art, name, farbe, wichtig, form, attribute)
	local modell = Instance.new("Model")
	modell.Name = "Beute_" .. name
	modell:SetAttribute("Wichtig", wichtig) -- unwichtige Namen zeigt das Gerät nur mit gedrückter Alt-Taste
	modell:SetAttribute("Art", art) -- für den Beutefilter (Waehrung.zeigt)
	for schluessel, wert in attribute or {} do
		modell:SetAttribute(schluessel, wert)
	end

	local ziel = position + Vector3.new(zufall:NextNumber(-3, 3), 0, zufall:NextNumber(-3, 3))
	local zone = Instance.new("Part")
	zone.Name = "Zone"
	zone.Size = if art == "Gold" then Vector3.new(6, 4, 6) else Vector3.new(3.5, 4, 3.5)
	zone.Position = ziel + Vector3.new(0, 2, 0)
	zone.Anchored = true
	zone.CanCollide = false
	zone.CanQuery = false
	zone.Transparency = 1
	zone.Parent = modell

	local aussehen = Instance.new("Part")
	aussehen.Name = "Aussehen"
	aussehen.Shape = form[1]
	aussehen.Size = form[2]
	aussehen.Anchored = true
	aussehen.CanCollide = false
	aussehen.CanQuery = false
	aussehen.CanTouch = false
	aussehen.Color = farbe
	aussehen.Material = Enum.Material.Neon
	aussehen.CFrame = CFrame.new(position + Vector3.new(0, 2, 0))
	aussehen.Parent = modell

	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = if wichtig then 10 else 5
	licht.Brightness = if wichtig then 2 else 0.8
	licht.Parent = aussehen

	-- Lichtsäule für wertvolle Beute (sieht man von weitem)
	if wichtig == "sehr" then
		local saeule = Instance.new("Part")
		saeule.Name = "Lichtsaeule"
		saeule.Size = Vector3.new(0.4, 30, 0.4)
		saeule.Position = ziel + Vector3.new(0, 15, 0)
		saeule.Anchored = true
		saeule.CanCollide = false
		saeule.CanTouch = false
		saeule.CanQuery = false
		saeule.Color = farbe
		saeule.Material = Enum.Material.Neon
		saeule.Transparency = 0.5
		saeule.Parent = modell
	end

	-- Namensschild in der passenden Farbe (Aussehen aus UiStil.namensschild):
	-- schwarzes Schild, Schrift und Rand in Seltenheitsfarbe. Sehr wertvolle Beute bekommt
	-- einen dickeren Rand und einen Hauch Farbe im Hintergrund, damit sie sofort auffällt.
	local gui = UiStil.namensschild(zone, name, {
		name = "Namensschild",
		hoehe = 1.6,
		farbe = farbe:Lerp(Color3.new(1, 1, 1), 0.15),
		randFarbe = farbe,
		groesse = if wichtig == "sehr" then 18 else 16,
		gross = false,
		immerVorne = true,
		maxDistanz = 90,
	})
	if wichtig == "sehr" then
		local platte = gui:FindFirstChild("Platte")
		platte.BackgroundColor3 = farbe:Lerp(Color3.new(0, 0, 0), 0.82)
		platte.Rand.Thickness = 2
	end
	aussehen:AddTag("Beute") -- für die Schwebe-Animation auf dem Gerät

	modell.Parent = ordner

	-- Sprung im Bogen: erst hoch, dann zur Landestelle
	local mitteBogen = (aussehen.Position + zone.Position) / 2 + Vector3.new(0, 4, 0)
	local hoch = TweenService:Create(aussehen, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(mitteBogen) })
	hoch:Play()
	hoch.Completed:Connect(function()
		if aussehen.Parent then
			TweenService:Create(aussehen, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = CFrame.new(zone.Position - Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(30)),
			}):Play()
		end
	end)

	task.delay(Einstellungen.BeuteLebensdauer, function()
		if modell.Parent then
			modell:Destroy()
		end
	end)
	return zone, modell
end

-- Verbindet "drüberlaufen = aufheben". aufheben(player) gibt true zurück, wenn es geklappt hat.
local function aufhebbarMachen(zone, modell, besitzer, aufheben, vollText)
	-- Wem gehört die Beute? Andere Spieler blenden sie auf ihrem Gerät aus (Gruppe.client.luau),
	-- so hat in der Gruppe jeder seine eigene Beute.
	if besitzer then
		modell:SetAttribute("Besitzer", besitzer.UserId)
	end
	local fertig = false
	local letzteWarnung = 0
	zone.Touched:Connect(function(teil)
		local player = Players:GetPlayerFromCharacter(teil.Parent)
		if fertig or player ~= besitzer then
			return
		end
		if aufheben(player) then
			fertig = true
			modell:Destroy()
		elseif vollText and os.clock() - letzteWarnung > 3 then
			letzteWarnung = os.clock()
			nachricht:FireClient(player, vollText)
		end
	end)
end

local FORMEN = {
	Waffe = { Enum.PartType.Block, Vector3.new(0.3, 2.5, 0.6) },
	Helm = { Enum.PartType.Ball, Vector3.new(1.2, 1.2, 1.2) },
	Ruestung = { Enum.PartType.Block, Vector3.new(1.6, 1.8, 0.6) },
	Handschuhe = { Enum.PartType.Block, Vector3.new(0.9, 0.9, 0.5) },
	Stiefel = { Enum.PartType.Block, Vector3.new(0.8, 1.1, 1.2) },
	Guertel = { Enum.PartType.Cylinder, Vector3.new(0.3, 1.4, 1.4) },
	Amulett = { Enum.PartType.Ball, Vector3.new(0.7, 0.7, 0.7) },
	Ring = { Enum.PartType.Cylinder, Vector3.new(0.3, 0.9, 0.9) },
}

-- Ein Item fallen lassen. il = Item-Level (optional, sonst aus der Gebietsstufe)
function Beute.itemFallenLassen(position, stufe, besitzer, mindestSeltenheit, il)
	Beute.itemObjektFallenLassen(position, ItemWuerfel.item(stufe, mindestSeltenheit, nil, il), besitzer)
end

-- Lässt ein fertiges Item fallen (z. B. ein einzigartiges Boss-Item aus BossBeute.luau)
function Beute.itemObjektFallenLassen(position, item, besitzer)
	local s = Einstellungen.Seltenheiten[item.Seltenheit]
	local wichtig = if item.Seltenheit >= 3 then "sehr" elseif item.Seltenheit == 2 then "ja" else nil
	local zone, modell = dropBauen(position, "Item", item.Name, s.Farbe, wichtig, FORMEN[item.Typ] or FORMEN.Waffe,
		{ Seltenheit = item.Seltenheit, IL = item.IL })
	aufhebbarMachen(zone, modell, besitzer, function(player)
		if Beute.insInventar(player, item) then
			local art = if item.Einzigartig then "Einzigartig" else s.Name
			nachricht:FireClient(player, "Gefunden: " .. item.Name .. " (" .. art .. ")")
			return true
		end
		return false
	end, "Inventar voll! Verkaufe, zerlege oder lagere Items in der Lobby (Taste I).")
end

-- Einen ROHEN Stein fallen lassen (schluessel wie in Edelsteine.luau: "R5", "V2", "Meissel1", "Schleifstaub")
local function edelsteinFallenLassen(position, besitzer, schluessel)
	local art = Edelsteine.zerlegen(schluessel)
	local farbe = if art == "R" then FARBE_RUNE elseif art == "V" then FARBE_VERST
		else (Edelsteine.Waren[schluessel] and Edelsteine.Waren[schluessel].Farbe or FARBE_RUNE)
	local form = if art == "R" then { Enum.PartType.Block, Vector3.new(1, 1.2, 0.4) }
		elseif art == "V" then { Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9) }
		else { Enum.PartType.Block, Vector3.new(0.5, 0.9, 0.5) }
	local name = Edelsteine.name(schluessel)
	local zone, modell = dropBauen(position, if art == "V" then "Verst" else "Rune", name, farbe, "sehr", form)
	aufhebbarMachen(zone, modell, besitzer, function(player)
		local beutel = Inventar.json(player, "Edelsteine")
		Edelsteine.dazu(beutel, schluessel, 1)
		Inventar.jsonSchreiben(player, "Edelsteine", beutel)
		nachricht:FireClient(player, "Gefunden: " .. name .. "\nSchleifen und einsetzen mit Taste G.")
		return true
	end)
	return true
end

-- Einen rohen Runenstein fallen lassen (Stufe passend zur Gebietsstufe)
function Beute.runeFallenLassen(position, besitzer, stufe)
	return edelsteinFallenLassen(position, besitzer, Edelsteine.runeSchluessel(Edelsteine.runeStufeWuerfeln(stufe or 1, zufall)))
end

-- Einen rohen Verstärkungsstein fallen lassen (Rang passend zur Gebietsstufe)
function Beute.verstFallenLassen(position, besitzer, stufe)
	return edelsteinFallenLassen(position, besitzer, Edelsteine.verstSchluessel(Edelsteine.rangWuerfeln(stufe or 1, zufall)))
end

-- Einen Fassungsmeißel oder Schleifstaub fallen lassen
function Beute.wareFallenLassen(position, besitzer, stufe)
	return edelsteinFallenLassen(position, besitzer, Edelsteine.wareWuerfeln(stufe or 1, zufall))
end

-- Eine Währung fallen lassen (name = Id aus Waehrung.luau, sonst zufällig passend zur Gebietsstufe)
function Beute.waehrungFallenLassen(position, besitzer, name, stufe)
	name = name or Waehrung.wuerfeln(stufe or 1, zufall)
	local def = Waehrung.Liste[name]
	if not def then
		return
	end
	-- Wert 3+ bekommt eine Lichtsäule, Wert 1–2 nur ein Namensschild
	local wichtig = if def.Wert >= 3 then "sehr" else "ja"
	local zone, modell = dropBauen(position, "Waehrung", def.Name, def.Farbe, wichtig, Waehrung.dropForm(name),
		{ Waehrung = name, Wert = def.Wert, Splitter = def.Splitter == true })
	-- Der Rand des Namensschilds zeigt, wie kostbar die Währung ist
	local schild = zone:FindFirstChild("Namensschild")
	local platte = schild and schild:FindFirstChild("Platte")
	if platte then
		platte.Rand.Color = Waehrung.WertFarben[def.Wert] or def.Farbe
		if def.Wert >= 4 then
			platte.BackgroundColor3 = Color3.fromRGB(60, 12, 10) -- sehr kostbar: dunkelrotes Schild
		end
	end
	aufhebbarMachen(zone, modell, besitzer, function(player)
		local neu = Inventar.materialAendern(player, name, 1)
		if def.Wert >= 3 then
			nachricht:FireClient(player, "Gefunden: " .. def.Name)
		end
		for _, eintrag in neu do
			nachricht:FireClient(player, eintrag.menge .. "× " .. Waehrung.Liste[eintrag.id].Name .. " aus Splittern zusammengesetzt!")
		end
		return true
	end)
end
-- alter Name (falls ein anderes Skript ihn noch benutzt)
function Beute.materialFallenLassen(position, besitzer, name)
	Beute.waehrungFallenLassen(position, besitzer, name, 1)
end

-- Einen Haufen Gold fallen lassen (wird beim Drüberlaufen eingesammelt)
function Beute.goldFallenLassen(position, besitzer, menge)
	local zone, modell = dropBauen(position, "Gold", menge .. " Gold", FARBE_GOLD, nil,
		{ Enum.PartType.Cylinder, Vector3.new(0.4, 1.2, 1.2) }, { Gold = menge })
	aufhebbarMachen(zone, modell, besitzer, function(player)
		Charakter.goldGeben(player, menge)
		return true
	end)
end

-- Was lässt ein besiegtes Monster fallen?
-- infos = { Stufe, Gold, BeuteChance, MindestSeltenheit, Anzahl (Items), Boss, ItemLevel (optional) }
function Beute.monsterBeute(position, player, infos)
	if infos.Gold and infos.Gold > 0 then
		Beute.goldFallenLassen(position, player, infos.Gold)
	end
	local anzahl = infos.Anzahl or 1
	for _ = 1, anzahl do
		if zufall:NextNumber() < (infos.BeuteChance or Einstellungen.BeuteChance) then
			local il = infos.ItemLevel or Items.itemLevel(infos.Stufe or 1, infos.Boss, zufall)
			Beute.itemFallenLassen(position, infos.Stufe or 1, player, infos.MindestSeltenheit, il)
		end
	end
	local faktor = if infos.Boss then 10 elseif (infos.MindestSeltenheit or 1) > 1 then 3 else 1
	-- Rohe Steine, Meißel und Schleifstaub (siehe Edelsteine.luau)
	if zufall:NextNumber() < Edelsteine.ChanceRune * faktor then
		Beute.runeFallenLassen(position, player, infos.Stufe)
	end
	if zufall:NextNumber() < Edelsteine.ChanceVerst * faktor then
		Beute.verstFallenLassen(position, player, infos.Stufe)
	end
	if zufall:NextNumber() < Edelsteine.ChanceWare * faktor then
		Beute.wareFallenLassen(position, player, infos.Stufe)
	end
	-- Währung: Bosse würfeln mehrmals
	local wuerfe = if infos.Boss then Waehrung.BossWuerfe else 1
	local chance = Waehrung.DropChance * (if infos.Boss then Waehrung.DropFaktorBoss / Waehrung.BossWuerfe
		elseif (infos.MindestSeltenheit or 1) > 1 then Waehrung.DropFaktorElite else 1)
	for _ = 1, wuerfe do
		if zufall:NextNumber() < chance then
			Beute.waehrungFallenLassen(position, player, nil, infos.Stufe or 1)
		end
	end
end

return Beute
