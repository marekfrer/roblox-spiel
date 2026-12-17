-- Handel.server.luau
-- HANDEL zwischen zwei Spielern. Der Server prüft alles, damit niemand schummeln kann.
--
-- Ablauf:
--   1. A fragt B an ("anfragen"). B bekommt ein Kästchen mit Annehmen/Ablehnen.
--   2. Nimmt B an, öffnet sich bei beiden das Handelsfenster.
--   3. Beide legen Items, Gold und Währung in ihr Angebot. Jede Änderung setzt "Einverstanden"
--      bei BEIDEN zurück, und für ein paar Sekunden kann niemand zustimmen (Schutz vor Tricks).
--   4. Sind beide einverstanden, tauscht der Server alles auf einmal. Fehlt etwas (z. B. das Inventar
--      ist zu voll), passiert gar nichts und beide bekommen eine Meldung.
--
-- Gerät → Server:  Remotes.Handel:FireServer(aktion, ...)
--   "anfragen", ziel | "annehmen", von | "ablehnen", von
--   "item", itemId        Item ins Angebot legen oder wieder herausnehmen
--   "gold", menge         Gold im Angebot festlegen
--   "waehrung", id, plus  Währung +plus (oder -) im Angebot
--   "einverstanden"       zustimmen (noch einmal = zurücknehmen)
--   "abbrechen"
-- Server → Gerät:  Remotes.Handel:FireClient(player, art, daten)
--   "anfrage", von | "stand", { partner, mein, sein, okMein, okSein, sperreBis } | "ende", text

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Gruppenregeln = require(ReplicatedStorage.Gruppenregeln)
local Inventar = require(ReplicatedStorage.Inventar)
local Waehrung = require(ReplicatedStorage.Waehrung)
local Spielstand = require(script.Parent.Spielstand)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht

local anfragen = {} -- anfragen[ziel][von] = Zeitpunkt
local sitzungVon = {} -- sitzungVon[player] = sitzung
-- sitzung = { a = Player, b = Player, angebot = { [Player] = { items = {id, ...}, gold = 0, waehrung = { id = menge } } },
--             ok = { [Player] = bool }, sperreBis = Zeit }

local function istSpieler(wert)
	return typeof(wert) == "Instance" and wert:IsA("Player") and wert.Parent == Players
end

local function goldVon(player)
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	return gold
end

local function partnerVon(sitzung, player)
	return if sitzung.a == player then sitzung.b else sitzung.a
end

-- Wandelt ein Angebot in etwas zum Anzeigen um (mit den ganzen Items, nicht nur den Ids)
local function angebotZeigen(player, angebot)
	local liste = Inventar.lesen(player)
	local items = {}
	for _, id in angebot.items do
		local item = Inventar.finden(liste, id)
		if item then
			table.insert(items, item)
		end
	end
	return { items = items, gold = angebot.gold, waehrung = angebot.waehrung }
end

-- Schickt beiden den aktuellen Stand
local function standSenden(sitzung)
	for _, p in { sitzung.a, sitzung.b } do
		local partner = partnerVon(sitzung, p)
		Remotes.Handel:FireClient(p, "stand", {
			partner = partner,
			mein = angebotZeigen(p, sitzung.angebot[p]),
			sein = angebotZeigen(partner, sitzung.angebot[partner]),
			okMein = sitzung.ok[p], okSein = sitzung.ok[partner],
			sperreBis = sitzung.sperreBis,
		})
	end
end

local function beenden(sitzung, text)
	for _, p in { sitzung.a, sitzung.b } do
		if sitzungVon[p] == sitzung then
			sitzungVon[p] = nil
		end
		if p.Parent then
			Remotes.Handel:FireClient(p, "ende", text)
			nachricht:FireClient(p, text)
		end
	end
end

-- Nach jeder Änderung: Zustimmungen zurück und kurz sperren
local function geaendert(sitzung)
	sitzung.ok[sitzung.a] = false
	sitzung.ok[sitzung.b] = false
	sitzung.sperreBis = workspace:GetServerTimeNow() + Gruppenregeln.HandelSperre
	standSenden(sitzung)
end

---------------------------------------------------------------------
-- PRÜFEN UND TAUSCHEN
---------------------------------------------------------------------
-- Prüft, ob "player" sein Angebot wirklich hat. Gibt (ok, text) zurück.
local function angebotPruefen(player, angebot)
	local liste = Inventar.lesen(player)
	for _, id in angebot.items do
		if not Inventar.finden(liste, id) then
			return false, "Ein Item von " .. player.DisplayName .. " ist nicht mehr da."
		end
		if Inventar.istAngelegt(player, id) then
			return false, player.DisplayName .. " trägt ein angebotenes Item noch."
		end
	end
	local gold = goldVon(player)
	if angebot.gold > 0 and (not gold or gold.Value < angebot.gold) then
		return false, player.DisplayName .. " hat nicht genug Gold."
	end
	local material = Inventar.material(player)
	for id, menge in angebot.waehrung do
		if (material[id] or 0) < menge then
			return false, player.DisplayName .. " hat nicht genug " .. (Waehrung.Liste[id] and Waehrung.Liste[id].Name or id) .. "."
		end
	end
	return true
end

local function tauschen(sitzung)
	local a, b = sitzung.a, sitzung.b
	local angA, angB = sitzung.angebot[a], sitzung.angebot[b]
	-- 1) Alles prüfen, bevor irgendetwas verändert wird
	for _, p in { a, b } do
		local ok, text = angebotPruefen(p, sitzung.angebot[p])
		if not ok then
			return false, text
		end
	end
	local invA, invB = Inventar.lesen(a), Inventar.lesen(b)
	if #invA - #angA.items + #angB.items > Einstellungen.InventarPlaetze then
		return false, "Das Inventar von " .. a.DisplayName .. " ist zu voll."
	end
	if #invB - #angB.items + #angA.items > Einstellungen.InventarPlaetze then
		return false, "Das Inventar von " .. b.DisplayName .. " ist zu voll."
	end

	-- 2) Items herausnehmen ...
	local function herausnehmen(liste, ids)
		local raus = {}
		for _, id in ids do
			local item, pos = Inventar.finden(liste, id)
			if item then
				table.remove(liste, pos)
				table.insert(raus, item)
			end
		end
		return raus
	end
	local vonA = herausnehmen(invA, angA.items)
	local vonB = herausnehmen(invB, angB.items)
	-- ... und beim anderen hineinlegen. Neue Ids, damit es nie zwei gleiche gibt.
	for _, item in vonA do
		item.Id = HttpService:GenerateGUID(false):sub(1, 8)
		table.insert(invB, item)
	end
	for _, item in vonB do
		item.Id = HttpService:GenerateGUID(false):sub(1, 8)
		table.insert(invA, item)
	end
	Inventar.schreiben(a, invA)
	Inventar.schreiben(b, invB)

	-- 3) Gold
	local goldA, goldB = goldVon(a), goldVon(b)
	if goldA and goldB then
		goldA.Value += angB.gold - angA.gold
		goldB.Value += angA.gold - angB.gold
	end

	-- 4) Währung (direkt im Attribut "Material", ohne Splitter-Umrechnung)
	local matA, matB = Inventar.material(a), Inventar.material(b)
	for id, menge in angA.waehrung do
		matA[id] = (matA[id] or 0) - menge
		matB[id] = (matB[id] or 0) + menge
	end
	for id, menge in angB.waehrung do
		matB[id] = (matB[id] or 0) - menge
		matA[id] = (matA[id] or 0) + menge
	end
	Inventar.jsonSchreiben(a, "Material", matA)
	Inventar.jsonSchreiben(b, "Material", matB)
	-- Beide Spielstände bald speichern, damit der Tausch sicher ankommt
	Spielstand.speichernBald(a)
	Spielstand.speichernBald(b)
	return true
end

---------------------------------------------------------------------
-- REMOTE
---------------------------------------------------------------------
local letzteAktion = {}

Remotes.Handel.OnServerEvent:Connect(function(player, aktion, wert, wert2)
	if typeof(aktion) ~= "string" then
		return
	end
	if os.clock() - (letzteAktion[player] or 0) < 0.15 then
		return
	end
	letzteAktion[player] = os.clock()
	local sitzung = sitzungVon[player]

	if aktion == "anfragen" then
		if not istSpieler(wert) or wert == player then
			return
		end
		if sitzung then
			nachricht:FireClient(player, "Du handelst schon.")
			return
		end
		if sitzungVon[wert] then
			nachricht:FireClient(player, wert.DisplayName .. " handelt gerade mit jemand anderem.")
			return
		end
		anfragen[wert] = anfragen[wert] or {}
		anfragen[wert][player] = os.clock()
		Remotes.Handel:FireClient(wert, "anfrage", player)
		nachricht:FireClient(player, "Handelsanfrage an " .. wert.DisplayName .. " geschickt.")

	elseif aktion == "annehmen" then
		if not istSpieler(wert) then
			return
		end
		local zeit = anfragen[player] and anfragen[player][wert]
		if anfragen[player] then
			anfragen[player][wert] = nil
		end
		if not zeit or os.clock() - zeit > Gruppenregeln.HandelAnfrageDauer then
			nachricht:FireClient(player, "Die Handelsanfrage ist abgelaufen.")
			return
		end
		if sitzung or sitzungVon[wert] then
			nachricht:FireClient(player, "Einer von euch handelt schon.")
			return
		end
		local neu = {
			a = wert, b = player,
			angebot = {
				[wert] = { items = {}, gold = 0, waehrung = {} },
				[player] = { items = {}, gold = 0, waehrung = {} },
			},
			ok = { [wert] = false, [player] = false },
			sperreBis = 0,
		}
		sitzungVon[wert] = neu
		sitzungVon[player] = neu
		standSenden(neu)

	elseif aktion == "ablehnen" then
		if istSpieler(wert) then
			if anfragen[player] then
				anfragen[player][wert] = nil
			end
			nachricht:FireClient(wert, player.DisplayName .. " möchte gerade nicht handeln.")
		end

	elseif not sitzung then
		return

	elseif aktion == "abbrechen" then
		beenden(sitzung, player.DisplayName .. " hat den Handel abgebrochen.")

	elseif aktion == "item" then
		if typeof(wert) ~= "string" then
			return
		end
		local angebot = sitzung.angebot[player]
		local pos = table.find(angebot.items, wert)
		if pos then
			table.remove(angebot.items, pos)
		else
			if not Inventar.finden(Inventar.lesen(player), wert) then
				return
			end
			if Inventar.istAngelegt(player, wert) then
				nachricht:FireClient(player, "Lege das Item zuerst ab (Inventar, Taste I).")
				return
			end
			if #angebot.items >= Gruppenregeln.HandelMaxItems then
				nachricht:FireClient(player, "Höchstens " .. Gruppenregeln.HandelMaxItems .. " Items pro Handel.")
				return
			end
			table.insert(angebot.items, wert)
		end
		geaendert(sitzung)

	elseif aktion == "gold" then
		if typeof(wert) ~= "number" or wert ~= wert then
			return
		end
		local gold = goldVon(player)
		local menge = math.clamp(math.floor(wert), 0, if gold then gold.Value else 0)
		sitzung.angebot[player].gold = menge
		geaendert(sitzung)

	elseif aktion == "waehrung" then
		if typeof(wert) ~= "string" or not Waehrung.Liste[wert] or typeof(wert2) ~= "number" or wert2 ~= wert2 then
			return
		end
		local habe = Inventar.material(player)[wert] or 0
		local w = sitzung.angebot[player].waehrung
		local neu = math.clamp((w[wert] or 0) + math.floor(wert2), 0, habe)
		w[wert] = if neu > 0 then neu else nil
		geaendert(sitzung)

	elseif aktion == "einverstanden" then
		if workspace:GetServerTimeNow() < sitzung.sperreBis then
			return
		end
		sitzung.ok[player] = not sitzung.ok[player]
		local partner = partnerVon(sitzung, player)
		if sitzung.ok[player] and sitzung.ok[partner] then
			local ok, text = tauschen(sitzung)
			if ok then
				beenden(sitzung, "Handel abgeschlossen!")
			else
				nachricht:FireClient(sitzung.a, text)
				nachricht:FireClient(sitzung.b, text)
				geaendert(sitzung)
			end
		else
			standSenden(sitzung)
		end
	end
end)

-- Wenn sich das Inventar eines Händlers ändert (z. B. Beute aufgehoben): Angebote prüfen
local function inventarBeobachten(player)
	player:GetAttributeChangedSignal("Inventar"):Connect(function()
		local sitzung = sitzungVon[player]
		if not sitzung then
			return
		end
		local liste = Inventar.lesen(player)
		local angebot = sitzung.angebot[player]
		local vorher = #angebot.items
		for i = #angebot.items, 1, -1 do
			if not Inventar.finden(liste, angebot.items[i]) then
				table.remove(angebot.items, i)
			end
		end
		if #angebot.items ~= vorher then
			geaendert(sitzung)
		end
	end)
end
Players.PlayerAdded:Connect(inventarBeobachten)
for _, p in Players:GetPlayers() do
	inventarBeobachten(p)
end

Players.PlayerRemoving:Connect(function(player)
	local sitzung = sitzungVon[player]
	if sitzung then
		beenden(sitzung, player.DisplayName .. " hat das Spiel verlassen. Der Handel ist abgebrochen.")
	end
	anfragen[player] = nil
	for _, liste in anfragen do
		liste[player] = nil
	end
	letzteAktion[player] = nil
end)
