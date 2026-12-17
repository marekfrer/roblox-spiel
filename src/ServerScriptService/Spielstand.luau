-- Spielstand.luau (ModuleScript)
-- Das ZENTRALE Speichersystem. Hier steht an EINER Stelle:
--   * welche Werte eines Spielers gespeichert werden (Liste FELDER weiter unten)
--   * wie geladen und gespeichert wird (Roblox-DataStore, mit Wiederholungen bei Fehlern)
--   * die Versionsnummer des Spielstands und wie alte Spielstände angepasst werden (MIGRATIONEN)
--   * die SITZUNGS-SPERRE: Ein Spielstand gehört immer nur einem Server gleichzeitig.
--     So kann kein zweiter Server alten Fortschritt über neuen schreiben.
--
-- Wann wird gespeichert?
--   * beim Verlassen des Spiels (Players.PlayerRemoving)
--   * wenn der Server herunterfährt (game:BindToClose), für alle auf einmal
--   * automatisch alle paar Minuten (AUTOSAVE_SEKUNDEN)
--   * kurz nach wichtigen Ereignissen (neues Item, Stufe, Boss besiegt …), siehe WICHTIG
--
-- NEUES SYSTEM, DAS GESPEICHERT WERDEN SOLL?
--   1. Den Wert als Attribut am Spieler ablegen (Zahl, Text, true/false; Tabellen als JSON-Text,
--      z. B. mit Inventar.jsonSchreiben).
--   2. Den Namen mit Startwert unten in FELDER eintragen. Fertig, mehr braucht es nicht.
--   3. Nur wenn sich das FORMAT alter Spielstände ändert: VERSION um 1 erhöhen und in
--      MIGRATIONEN eine Funktion ergänzen, die alte Daten umbaut.
--
-- WICHTIG zum Speichern in Studio: Das Spiel muss auf Roblox veröffentlicht sein und unter
-- Home → Game Settings → Security muss "Enable Studio Access to API Services" an sein.
-- Sonst zeigt das Spiel unten links "Speichern aus" und es wird nichts gespeichert
-- (spielen geht trotzdem).

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Spielstand = {}

---------------------------------------------------------------------
-- EINSTELLUNGEN
---------------------------------------------------------------------

-- Name des DataStores. NICHT ändern, sonst sind alle alten Spielstände weg!
-- (Neue Formate werden über VERSION und MIGRATIONEN gelöst, nicht über einen neuen Namen.)
Spielstand.SPEICHER_NAME = "Spielstand_v1"
Spielstand.SICHERUNG_NAME = "Spielstand_Sicherung" -- Kopie vom letzten Laden (für Notfälle)

-- Aktuelle Version des Spielstand-Formats
--   1 = alter Stand (vor Dezember, ohne Versionsnummer)
--   2 = zentrales Speichersystem (dieses Modul)
Spielstand.VERSION = 2

Spielstand.AUTOSAVE_SEKUNDEN = 120 -- automatisch speichern, alle 2 Minuten
Spielstand.BALD_SEKUNDEN = 20 -- nach einem wichtigen Ereignis so lange warten, dann speichern
Spielstand.MIN_ABSTAND = 45 -- frühestens so viele Sekunden nach dem letzten Speichern erneut
Spielstand.SPERRE_SEKUNDEN = 300 -- so lange gilt ein Spielstand als "belegt", wenn ein Server abstürzt
Spielstand.VERSUCHE = 4 -- so oft wird es bei einem Fehler versucht (Wartezeit 1, 2, 4 … Sekunden)
Spielstand.WARTEN_FAKTOR = 1 -- Wartezeit zwischen Versuchen mal diesem Faktor (Tests setzen 0)
Spielstand.WARN_GROESSE = 3000000 -- ab so vielen Zeichen warnen (Roblox erlaubt 4 MB pro Spielstand)

---------------------------------------------------------------------
-- WAS WIRD GESPEICHERT? (Name des Attributs = Startwert für neue Spieler)
---------------------------------------------------------------------
-- Gold steht nicht hier, weil es in leaderstats.Gold liegt (wird extra mitgespeichert).

Spielstand.FELDER = {
	-- Fortschritt
	Stufe = 1, -- Charakterstufe
	Erfahrung = 0,
	Klasse = "", -- gewählte Klasse ("" = noch keine)
	Freigeschaltet = 1, -- wie viele Gebiete frei sind (auch Weltkarte / Reisen)
	SchadenStufe = 0, -- Shop-Upgrades
	LebenStufe = 0,
	Passiv = "[]", -- verteilte Punkte im Passivbaum
	Aufstieg = "", -- gewählte Aufstiegsklasse ("" = noch keine, siehe Aufstieg.luau)
	AufstiegPassiv = "[]", -- verteilte Punkte im Aufstiegsbaum
	Pruefungen = 0, -- geschaffte Prüfungen der Ahnen (je 2 Aufstiegspunkte)

	-- Besitz (siehe Inventar.luau)
	Inventar = "[]",
	Ausruestung = "{}", -- angelegte Items, darin auch das aktive Waffen-Set (_Set)
	Truhe = "[]",
	Material = "{}", -- Währung (Funkenstaub & Co., siehe Waehrung.luau)
	Skills = "{}", -- Runensteine/Fertigkeiten mit Stufe, Verstärkungen, Fassungen und Qualität
	Leiste = "[]", -- welche Fertigkeit auf welcher Taste liegt
	Verstaerkungen = "[]",
	Edelsteine = "{}", -- rohe Runen-/Verstärkungssteine, Meißel, Schleifstaub (siehe Edelsteine.luau)

	-- Endspiel (siehe Karten.luau und Atlas.luau)
	Karten = "[]",
	Atlas = "{}",

	-- Einstellungen des Spielers
	Beutefilter = "", -- Taste O, siehe Waehrung.luau
}

-- Ändert sich eines dieser Attribute, wird bald gespeichert (nicht nur beim Autosave).
-- Häufig wechselnde Werte (Gold, Erfahrung) stehen absichtlich NICHT hier: die nimmt
-- der Autosave mit, sonst würde dauernd gespeichert.
Spielstand.WICHTIG = {
	"Stufe", "Klasse", "Freigeschaltet", "SchadenStufe", "LebenStufe", "Passiv",
	"Inventar", "Ausruestung", "Truhe", "Material", "Skills", "Leiste", "Verstaerkungen",
	"Edelsteine", "Karten", "Atlas", "Beutefilter", "Aufstieg", "AufstiegPassiv", "Pruefungen",
}

---------------------------------------------------------------------
-- MIGRATIONEN: alte Spielstände an das neue Format anpassen
---------------------------------------------------------------------
-- MIGRATIONEN[n] baut einen Spielstand von Version n auf Version n+1 um.

local function jsonTabelle(text)
	if typeof(text) ~= "string" or text == "" then
		return nil
	end
	local ok, daten = pcall(HttpService.JSONDecode, HttpService, text)
	return if ok and typeof(daten) == "table" then daten else nil
end

Spielstand.MIGRATIONEN = {
	-- 1 → 2: Ganz alte Stände hatten nur eine Waffe im Feld "Ausgeruestet".
	-- Die kommt jetzt in die normale Ausrüstung, das alte Feld fällt weg.
	[1] = function(daten)
		if typeof(daten.Ausgeruestet) == "string" then
			local ids = jsonTabelle(daten.Ausruestung) or {}
			if not ids.Waffe then
				ids.Waffe = daten.Ausgeruestet
			end
			daten.Ausruestung = HttpService:JSONEncode(ids)
		end
		daten.Ausgeruestet = nil
		return daten
	end,
}

-- Bringt einen geladenen Spielstand auf die aktuelle Version. Gibt (daten, fehlertext) zurück.
function Spielstand.migrieren(daten)
	local version = daten.Version or 1
	if version > Spielstand.VERSION then
		-- Dieser Server hat älteren Code als der Spielstand: lieber nichts überschreiben
		return nil, "Spielstand ist neuer (Version " .. version .. ") als dieser Server (Version " .. Spielstand.VERSION .. ")"
	end
	while version < Spielstand.VERSION do
		local schritt = Spielstand.MIGRATIONEN[version]
		if schritt then
			daten = schritt(daten) or daten
		end
		version += 1
	end
	daten.Version = Spielstand.VERSION
	return daten, nil
end

---------------------------------------------------------------------
-- INTERNES
---------------------------------------------------------------------

local speicher, sicherung = nil, nil
local function speicherHolen()
	if speicher == nil then
		local ok, ergebnis = pcall(function()
			return DataStoreService:GetDataStore(Spielstand.SPEICHER_NAME)
		end)
		if ok then
			speicher = ergebnis
			pcall(function()
				sicherung = DataStoreService:GetDataStore(Spielstand.SICHERUNG_NAME)
			end)
		else
			warn("[Spielstand] Speichern nicht möglich: " .. tostring(ergebnis))
			speicher = false
		end
	end
	return speicher or nil
end

-- Für Tests: einen nachgebauten DataStore einsetzen
function Spielstand._speicherSetzen(neu, neueSicherung)
	speicher = neu
	sicherung = neueSicherung
end

-- Zustand je Spieler: geladen? läuft gerade ein Speichervorgang? …
local zustand = {} -- [player] = { ok, laeuft, nochmal, letzte, bald, verlassen, text }
local laufend = 0 -- wie viele Speichervorgänge gerade laufen (für das Herunterfahren)
Spielstand._zustand = zustand

local function z(player)
	local eintrag = zustand[player]
	if not eintrag then
		eintrag = { ok = false, laeuft = false, nochmal = false, letzte = 0, verlassen = false }
		zustand[player] = eintrag
	end
	return eintrag
end

local function schluessel(player)
	return "Spieler_" .. player.UserId
end

local function warten(sekunden)
	if sekunden * Spielstand.WARTEN_FAKTOR > 0 then
		task.wait(sekunden * Spielstand.WARTEN_FAKTOR)
	end
end

-- Fehler, bei denen ein neuer Versuch nichts bringt (z. B. Studio ohne API-Zugriff)
local function hoffnungslos(fehler)
	local text = string.lower(tostring(fehler))
	return string.find(text, "studio", 1, true) ~= nil
		or string.find(text, "403", 1, true) ~= nil
		or string.find(text, "not allowed", 1, true) ~= nil
		or string.find(text, "publish", 1, true) ~= nil
end

-- Wartet kurz, falls Roblox gerade keine Anfragen mehr erlaubt (Anfrage-Budget leer)
local function budgetAbwarten()
	local ok, typ = pcall(function()
		return Enum.DataStoreRequestType.UpdateAsync
	end)
	if not ok then
		return
	end
	for _ = 1, 20 do
		local okBudget, budget = pcall(function()
			return DataStoreService:GetRequestBudgetForRequestType(typ)
		end)
		if not okBudget or budget > 0 then
			return
		end
		warten(0.5)
	end
end

-- Führt eine DataStore-Anfrage aus und versucht es bei Fehlern mehrmals.
-- Gibt (true, ergebnis) oder (false, fehlertext) zurück.
local function mitWiederholung(name, anfrage)
	local letzterFehler
	for versuch = 1, Spielstand.VERSUCHE do
		budgetAbwarten()
		local ok, ergebnis = pcall(anfrage)
		if ok then
			return true, ergebnis
		end
		letzterFehler = ergebnis
		if hoffnungslos(ergebnis) then
			break
		end
		if versuch < Spielstand.VERSUCHE then
			warn(("[Spielstand] %s fehlgeschlagen (Versuch %d/%d): %s"):format(name, versuch, Spielstand.VERSUCHE, tostring(ergebnis)))
			warten(2 ^ (versuch - 1)) -- 1, 2, 4 … Sekunden
		end
	end
	return false, tostring(letzterFehler)
end

local function statusSetzen(player, status)
	player:SetAttribute("Speicherstatus", status)
end

---------------------------------------------------------------------
-- LADEN
---------------------------------------------------------------------

-- Lädt den Spielstand und belegt ihn für diesen Server.
-- Gibt (erfolgreich, daten) zurück. daten ist nil bei einem neuen Spieler.
-- Bei Misserfolg wird für diesen Spieler NIE gespeichert, damit nichts kaputtgeht.
local function ladenIntern(player, eintrag)
	local ds = speicherHolen()
	if not ds then
		statusSetzen(player, "aus")
		return false, nil
	end

	for runde = 1, 5 do
		local gesperrt, fehlerText = false, nil
		local ok, ergebnis = mitWiederholung("Laden", function()
			gesperrt, fehlerText = false, nil
			return ds:UpdateAsync(schluessel(player), function(alt)
				gesperrt, fehlerText = false, nil -- Roblox ruft diese Funktion evtl. mehrmals auf
				local sitzung = alt and alt.Sitzung
				-- Ein anderer Server hat den Spielstand noch (und hat sich vor kurzem gemeldet)?
				-- Bei der letzten Runde wird die Sperre übernommen (der andere Server ist wohl abgestürzt).
				if sitzung and sitzung.Job ~= game.JobId and os.time() - (sitzung.Zeit or 0) < Spielstand.SPERRE_SEKUNDEN and runde < 5 then
					gesperrt = true
					return nil -- nichts ändern
				end
				local daten = alt or { Version = Spielstand.VERSION, Neu = true }
				local migriert, fehler = Spielstand.migrieren(daten)
				if not migriert then
					fehlerText = fehler
					return nil
				end
				migriert.Sitzung = { Job = game.JobId, Zeit = os.time() }
				return migriert
			end)
		end)
		if not ok then
			warn("[Spielstand] Laden fehlgeschlagen, Fortschritt wird diesmal NICHT gespeichert: " .. ergebnis)
			statusSetzen(player, if hoffnungslos(ergebnis) then "aus" else "fehler")
			return false, nil
		end
		if fehlerText then
			warn("[Spielstand] " .. fehlerText .. " – es wird nicht gespeichert.")
			statusSetzen(player, "fehler")
			return false, nil
		end
		if not gesperrt then
			eintrag.ok = true
			eintrag.letzte = os.clock()
			statusSetzen(player, "ok")
			local daten = ergebnis
			if daten and daten.Neu then
				daten = nil -- ganz neuer Spieler
			end
			-- Sicherungskopie im Hintergrund (eine Schreibanfrage pro Sitzung)
			if daten and sicherung then
				task.spawn(function()
					pcall(function()
						sicherung:SetAsync(schluessel(player), daten)
					end)
				end)
			end
			return true, daten
		end
		warn("[Spielstand] Spielstand wird noch von einem anderen Server benutzt, warte kurz …")
		warten(3)
	end
	statusSetzen(player, "fehler")
	return false, nil
end

function Spielstand.laden(player)
	local eintrag = z(player)
	eintrag.laedt = true
	local ok, daten = ladenIntern(player, eintrag)
	eintrag.laedt = false
	return ok, daten
end

-- Schreibt geladene Daten in die Attribute des Spielers (fehlende Felder = Startwert)
function Spielstand.anwenden(player, daten)
	for name, start in Spielstand.FELDER do
		local wert = daten and daten[name]
		if wert == nil then
			wert = start
		end
		player:SetAttribute(name, wert)
	end
end

---------------------------------------------------------------------
-- SPEICHERN
---------------------------------------------------------------------

-- Sammelt alles, was gespeichert wird, in eine Tabelle
function Spielstand.sammeln(player)
	local stats = player:FindFirstChild("leaderstats")
	local gold = stats and stats:FindFirstChild("Gold")
	local daten = { Version = Spielstand.VERSION, Gold = if gold then gold.Value else 0 }
	for name, start in Spielstand.FELDER do
		local wert = player:GetAttribute(name)
		if wert == nil then
			wert = start
		end
		daten[name] = wert
	end
	return daten
end

-- Speichert einen Spieler.
--   art = "auto"      Autosave (hält auch die Sitzungs-Sperre frisch)
--   art = "bald"      nach einem wichtigen Ereignis
--   art = "verlassen" der Spieler geht oder der Server fährt herunter: Sperre freigeben
-- Gibt true zurück, wenn gespeichert wurde.
function Spielstand.speichern(player, art)
	local eintrag = z(player)
	if not eintrag.ok then
		if art == "verlassen" and not eintrag.laedt then
			zustand[player] = nil -- aufräumen (nie richtig geladen, also nichts zu speichern)
		end
		return false -- nur speichern, wenn vorher richtig geladen wurde
	end
	local verlassen = art == "verlassen"
	if eintrag.verlassen then
		return false -- wurde beim Gehen schon gespeichert
	end
	if eintrag.laeuft then
		if not verlassen then
			eintrag.nochmal = true -- läuft schon: danach einfach noch einmal
			return false
		end
		-- Beim Verlassen warten, bis der laufende Vorgang fertig ist
		while eintrag.laeuft do
			task.wait(0.1)
		end
		if eintrag.verlassen then
			return false
		end
	end
	local ds = speicherHolen()
	if not ds then
		return false
	end

	eintrag.laeuft = true
	if verlassen then
		eintrag.verlassen = true
	end
	laufend += 1

	local daten = Spielstand.sammeln(player)
	daten.Sitzung = if verlassen then nil else { Job = game.JobId, Zeit = os.time() }

	local text = HttpService:JSONEncode(daten)
	if #text > Spielstand.WARN_GROESSE then
		warn(("[Spielstand] Spielstand von %s ist sehr groß (%d Zeichen), Grenze ist ca. 4 Mio."):format(player.Name, #text))
	end

	local uebernommen = false
	local ok, fehler = mitWiederholung("Speichern", function()
		uebernommen = false
		return ds:UpdateAsync(schluessel(player), function(alt)
			uebernommen = false -- Roblox ruft diese Funktion evtl. mehrmals auf
			local sitzung = alt and alt.Sitzung
			if sitzung and sitzung.Job ~= game.JobId then
				uebernommen = true
				return nil -- ein anderer Server hat übernommen: NICHT überschreiben
			end
			return daten
		end)
	end)

	eintrag.laeuft = false
	laufend -= 1
	eintrag.letzte = os.clock()

	if not ok then
		warn("[Spielstand] Speichern fehlgeschlagen: " .. fehler)
		if player.Parent then
			statusSetzen(player, "fehler")
		end
		eintrag.verlassen = false -- beim Herunterfahren noch einmal versuchen
	elseif uebernommen then
		warn("[Spielstand] Ein anderer Server hat den Spielstand übernommen, hier wird nicht mehr gespeichert.")
		eintrag.ok = false
		statusSetzen(player, "gesperrt")
	else
		player:SetAttribute("ZuletztGespeichert", os.time())
		statusSetzen(player, "ok")
	end

	if verlassen then
		if ok then
			zustand[player] = nil -- aufräumen
		end
	elseif eintrag.nochmal then
		eintrag.nochmal = false
		task.spawn(Spielstand.speichern, player, "bald")
	end
	return ok and not uebernommen
end

-- Merkt vor: in ein paar Sekunden speichern (mehrere Ereignisse kurz hintereinander = 1 Mal speichern)
function Spielstand.speichernBald(player)
	local eintrag = zustand[player]
	if not eintrag or not eintrag.ok or eintrag.bald or eintrag.verlassen then
		return
	end
	eintrag.bald = true
	local abstand = math.max(Spielstand.BALD_SEKUNDEN, Spielstand.MIN_ABSTAND - (os.clock() - eintrag.letzte))
	task.delay(abstand, function()
		eintrag.bald = false
		if player.Parent then
			Spielstand.speichern(player, "bald")
		end
	end)
end

-- Beim Herunterfahren: alle gleichzeitig speichern und warten, bis alles fertig ist
-- (auch Spieler, die gerade gehen). Roblox gibt dafür höchstens 30 Sekunden.
function Spielstand.allesSpeichern(spielerListe)
	for _, player in spielerListe do
		task.spawn(Spielstand.speichern, player, "verlassen")
	end
	local start = os.clock()
	task.wait()
	while laufend > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end

---------------------------------------------------------------------
-- STARTEN (einmal von Spielerdaten.server.luau aufgerufen)
---------------------------------------------------------------------

-- Hängt Speichern beim Verlassen, beim Herunterfahren, Autosave und "bald speichern" an.
function Spielstand.starten(Players)
	Players.PlayerRemoving:Connect(function(player)
		Spielstand.speichern(player, "verlassen")
	end)

	game:BindToClose(function()
		Spielstand.allesSpeichern(Players:GetPlayers())
	end)

	task.spawn(function()
		while true do
			task.wait(Spielstand.AUTOSAVE_SEKUNDEN)
			for _, player in Players:GetPlayers() do
				task.spawn(Spielstand.speichern, player, "auto")
			end
		end
	end)
end

-- Nach dem Laden aufrufen: wichtige Änderungen lösen "bald speichern" aus
function Spielstand.beobachten(player)
	for _, name in Spielstand.WICHTIG do
		player:GetAttributeChangedSignal(name):Connect(function()
			Spielstand.speichernBald(player)
		end)
	end
end

return Spielstand
