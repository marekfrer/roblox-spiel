-- Shop.server.luau
-- Wenn ein Spieler im Shop auf einen Knopf drückt, schickt sein Gerät
-- die Nachricht "UpgradeKaufen" an den Server. Hier prüft der Server,
-- ob genug Gold da ist, und zieht es ab.
--
-- Warum prüft der Server und nicht der Knopf selbst? Weil man dem Gerät
-- eines Spielers nicht trauen kann (Schummler). Der Server hat das letzte Wort.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage.Upgrades)
local Effekte = require(script.Parent.Effekte)

local upgradeKaufen = ReplicatedStorage.Remotes.UpgradeKaufen

upgradeKaufen.OnServerEvent:Connect(function(player, art)
	-- Nur diese zwei Upgrades gibt es
	if art ~= "Schaden" and art ~= "Leben" then
		return
	end
	-- Einkaufen nur in der Lobby, nicht mitten im Kampf
	if player:GetAttribute("ImLevel") then
		return
	end

	local leaderstats = player:FindFirstChild("leaderstats")
	local gold = leaderstats and leaderstats:FindFirstChild("Gold")
	if not gold then
		return
	end

	local attribut = art .. "Stufe" -- "SchadenStufe" oder "LebenStufe"
	local stufe = player:GetAttribute(attribut) or 0
	local preis = Upgrades.preis(art, stufe)

	if gold.Value < preis then
		return -- zu wenig Gold
	end

	gold.Value -= preis
	player:SetAttribute(attribut, stufe + 1)
	Effekte.funkeln(player.Character)
end)


---------------------------------------------------------------------
-- INVENTAR: Item anlegen oder verkaufen
---------------------------------------------------------------------

local Inventar = require(ReplicatedStorage.Inventar)
local Items = require(ReplicatedStorage.Items)
local Passivbaum = require(ReplicatedStorage.Passivbaum)
local Werte = require(ReplicatedStorage.Werte)
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local HttpService = game:GetService("HttpService")

-- Item anlegen: kommt auf den Platz, der zu seiner Art passt (Waffe, Helm, …). Geht überall.
-- Ringe: "platz" kann "Ring1" oder "Ring2" sein (sonst der freie oder der linke Ringplatz).
-- Ist id = "" und platz gesetzt, wird der Platz geleert (ablegen).
ReplicatedStorage.Remotes.Ausruesten.OnServerEvent:Connect(function(player, id, platz)
	if typeof(id) ~= "string" then
		return
	end
	local ids = Inventar.ausruestungIds(player)
	if id == "" then
		if typeof(platz) == "string" and table.find(Items.Plaetze, platz) then
			ids[platz] = nil
			Inventar.ausruestungSchreiben(player, ids)
		end
		return
	end
	local item = Inventar.finden(Inventar.lesen(player), id)
	if not item then
		return
	end
	local erlaubt = Items.plaetzeFuer(item.Typ)
	local ziel = if typeof(platz) == "string" and table.find(erlaubt, platz) then platz else nil
	if not ziel then
		-- Sind alle passenden Plätze belegt, ersetzt eine Waffe die des aktiven Sets
		ziel = if item.Typ == "Waffe" then Inventar.aktiverWaffenPlatz(player, ids) else erlaubt[1]
		for _, p in erlaubt do
			if not ids[p] then
				ziel = p
				break
			end
		end
	end
	-- Schon auf einem anderen Platz angelegt (z. B. anderer Ringplatz)? Dort entfernen.
	for p, angelegt in ids do
		if angelegt == id then
			ids[p] = nil
		end
	end
	ids[ziel] = id
	Inventar.ausruestungSchreiben(player, ids)
	Effekte.funkeln(player.Character)
end)

-- Waffen-Set wechseln (Taste X): Set I <-> Set II. Kurze Sperre gegen Dauerdrücken.
local letzterWechsel = {}
ReplicatedStorage.Remotes.WaffenWechsel.OnServerEvent:Connect(function(player)
	local jetzt = os.clock()
	if jetzt - (letzterWechsel[player] or 0) < 0.4 then
		return
	end
	letzterWechsel[player] = jetzt
	local ids = Inventar.ausruestungIds(player)
	ids._Set = if Inventar.waffenSet(player, ids) == 2 then 1 else 2
	Inventar.ausruestungSchreiben(player, ids)
end)
game:GetService("Players").PlayerRemoving:Connect(function(player)
	letzterWechsel[player] = nil
end)

-- Item verkaufen: gibt Gold, nur in der Lobby
ReplicatedStorage.Remotes.Verkaufen.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or player:GetAttribute("ImLevel") then
		return
	end
	local liste = Inventar.lesen(player)
	local item, position = Inventar.finden(liste, id)
	if not item then
		return
	end
	-- Angelegte Items zuerst ablegen
	local ids = Inventar.ausruestungIds(player)
	for platz, angelegtId in ids do
		if angelegtId == id then
			ids[platz] = nil
		end
	end
	Inventar.ausruestungSchreiben(player, ids)
	table.remove(liste, position)
	Inventar.schreiben(player, liste)
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	if gold then
		gold.Value += Items.wert(item)
	end
end)

---------------------------------------------------------------------
-- KLASSE UND PASSIVBAUM
---------------------------------------------------------------------

-- Klasse wählen (oder in der Lobby wechseln). Beim Wechsel wird der Passivbaum zurückgesetzt,
-- weil jede Klasse an einem anderen Startpunkt beginnt.
ReplicatedStorage.Remotes.KlasseWaehlen.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or not Werte.klasse(id) or player:GetAttribute("ImLevel") then
		return
	end
	if player:GetAttribute("Klasse") ~= id then
		player:SetAttribute("Passiv", "[]")
		-- Die Aufstiegsklasse gehört zur alten Klasse: neu wählen (geschaffte Prüfungen bleiben!)
		player:SetAttribute("Aufstieg", "")
		player:SetAttribute("AufstiegPassiv", "[]")
		player:SetAttribute("Klasse", id)
		Effekte.funkeln(player.Character)
	end
end)

-- Einen Knoten im Passivbaum wählen (nur in der Lobby)
ReplicatedStorage.Remotes.PassivWaehlen.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or player:GetAttribute("ImLevel") then
		return
	end
	if Werte.freiePunkte(player) <= 0 then
		return
	end
	local gewaehlt = Werte.passiv(player)
	if not Passivbaum.erreichbar(id, gewaehlt, player:GetAttribute("Klasse")) then
		return
	end
	gewaehlt[id] = true
	local liste = {}
	for knoten in gewaehlt do
		table.insert(liste, knoten)
	end
	player:SetAttribute("Passiv", HttpService:JSONEncode(liste))
end)

-- Passivbaum zurücksetzen (nur in der Lobby). Kostet etwas Gold pro gewähltem Knoten.
ReplicatedStorage.Remotes.PassivZuruecksetzen.OnServerEvent:Connect(function(player)
	if player:GetAttribute("ImLevel") then
		return
	end
	local anzahl = 0
	for _ in Werte.passiv(player) do
		anzahl += 1
	end
	local preis = anzahl * Einstellungen.UmskillenProKnoten
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	if not gold or gold.Value < preis then
		ReplicatedStorage.Remotes.Nachricht:FireClient(player, "Zurücksetzen kostet " .. preis .. " Gold")
		return
	end
	gold.Value -= preis
	player:SetAttribute("Passiv", "[]")
end)

---------------------------------------------------------------------
-- HÄNDLER: Materialien und rohe Steine kaufen (nur in der Lobby)
---------------------------------------------------------------------
local Edelsteine = require(ReplicatedStorage.Edelsteine)

ReplicatedStorage.Remotes.HaendlerKaufen.OnServerEvent:Connect(function(player, art, name)
	if player:GetAttribute("ImLevel") or typeof(art) ~= "string" then
		return
	end
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	if not gold then
		return
	end
	if art == "Material" and typeof(name) == "string" and Items.MaterialPreise[name] then
		local preis = Items.MaterialPreise[name]
		if gold.Value >= preis then
			gold.Value -= preis
			Inventar.materialAendern(player, name, 1)
		end
	elseif art == "Edelstein" and (name == "R1" or name == "V1") then
		-- Roher Runenstein Stufe 1 oder roher Verstärkungsstein Rang I
		local preis = if name == "R1" then Edelsteine.PreisRune1 else Edelsteine.PreisVerst1
		if gold.Value >= preis then
			gold.Value -= preis
			local beutel = Inventar.json(player, "Edelsteine")
			Edelsteine.dazu(beutel, name, 1)
			Inventar.jsonSchreiben(player, "Edelsteine", beutel)
			ReplicatedStorage.Remotes.Nachricht:FireClient(player, "Gekauft: " .. Edelsteine.name(name) .. "\nSchleifen mit Taste G.")
		end
	end
end)
