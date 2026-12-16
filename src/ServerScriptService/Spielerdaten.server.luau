-- Spielerdaten.server.luau
-- Kümmert sich um alles, was einem Spieler "gehört":
--   * Gold und Charakterstufe (oben rechts in der Spielerliste)
--   * Klasse, Erfahrung, Shop-Upgrades, freigeschaltete Gebiete
--   * Inventar, Ausrüstung, Truhe, Materialien, Skills, Leiste, Verstärkungen, Passivbaum
--   * Speichern und Laden mit SITZUNGS-SPERRE: Ein Spielstand kann nicht von zwei Servern
--     gleichzeitig benutzt werden (sonst könnte Fortschritt verloren gehen)
--   * Werte anwenden und Mana, Schutzschild und Leben nachladen
--
-- WICHTIG zum Speichern in Studio: Das Spiel muss auf Roblox veröffentlicht sein und unter
-- Home → Game Settings → Security muss "Enable Studio Access to API Services" an sein.
-- Sonst steht im Output eine Warnung und es wird einfach nicht gespeichert (das Spiel läuft trotzdem).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Passivbaum = require(ReplicatedStorage.Passivbaum)
local Werte = require(ReplicatedStorage.Werte)
local Charakter = require(script.Parent.Charakter)
local werteAnwenden = Charakter.werteAnwenden

-- KOLLISIONSGRUPPEN: Wer rollt, rollt durch Monster hindurch
pcall(function()
	PhysicsService:RegisterCollisionGroup("Monster")
	PhysicsService:RegisterCollisionGroup("Rollend")
	PhysicsService:CollisionGroupSetCollidable("Rollend", "Monster", false)
end)

local speicherOk, speicher = pcall(function()
	return DataStoreService:GetDataStore("Spielstand_v1")
end)
if not speicherOk then
	warn("Speichern nicht möglich: " .. tostring(speicher))
	speicher = nil
end

-- Diese Attribute werden gespeichert (Name = Startwert für neue Spieler)
local GESPEICHERT = {
	SchadenStufe = 0,
	LebenStufe = 0,
	Freigeschaltet = 1,
	Inventar = "[]",
	Ausruestung = "{}",
	Truhe = "[]",
	Material = "{}",
	Skills = "{}",
	Leiste = "[]",
	Verstaerkungen = "[]",
	Edelsteine = "{}", -- rohe Runen-/Verstärkungssteine, Meißel, Schleifstaub (siehe Edelsteine.luau)
	Stufe = 1,
	Erfahrung = 0,
	Passiv = "[]",
	Klasse = "",
	Beutefilter = "", -- Einstellungen des Beutefilters (Taste O), siehe Waehrung.luau
	Karten = "[]", -- Kartenbeutel des Endspiels (siehe ReplicatedStorage/Karten.luau)
	Atlas = "{}", -- Fortschritt im Atlas (siehe ReplicatedStorage/Atlas.luau)
}

local SPERRE_SEKUNDEN = 300 -- so lange gilt eine Sitzung als "belegt", wenn ein Server abstürzt

local function schluessel(player)
	return "Spieler_" .. player.UserId
end

-- Laden mit Sitzungs-Sperre. Gibt (erfolgreich, daten) zurück.
local function laden(player)
	if not speicher then
		return false, nil
	end
	for versuch = 1, 5 do
		local gesperrt = false
		local ok, daten = pcall(function()
			return speicher:UpdateAsync(schluessel(player), function(alt)
				local sitzung = alt and alt.Sitzung
				if sitzung and sitzung.Job ~= game.JobId and os.time() - (sitzung.Zeit or 0) < SPERRE_SEKUNDEN and versuch < 5 then
					gesperrt = true
					return nil -- nichts ändern, später nochmal versuchen
				end
				alt = alt or {}
				alt.Sitzung = { Job = game.JobId, Zeit = os.time() }
				return alt
			end)
		end)
		if not ok then
			warn("Laden fehlgeschlagen (Fortschritt wird diesmal nicht gespeichert): " .. tostring(daten))
			return false, nil
		end
		if not gesperrt then
			return true, daten
		end
		warn("Spielstand wird noch von einem anderen Server benutzt, warte kurz …")
		task.wait(3)
	end
	return false, nil
end

local function datenSammeln(player)
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	local daten = { Gold = gold and gold.Value or 0 }
	for name, start in GESPEICHERT do
		local wert = player:GetAttribute(name)
		if wert == nil then
			wert = start
		end
		daten[name] = wert
	end
	return daten
end

-- verlassen = true: Sitzung freigeben (der Spieler geht)
local function speichern(player, verlassen)
	if not speicher or not player:GetAttribute("LadenOk") then
		return -- nur speichern, wenn vorher richtig geladen wurde
	end
	local daten = datenSammeln(player)
	daten.Sitzung = if verlassen then nil else { Job = game.JobId, Zeit = os.time() }
	local ok, fehler = pcall(function()
		speicher:UpdateAsync(schluessel(player), function(alt)
			local sitzung = alt and alt.Sitzung
			if sitzung and sitzung.Job ~= game.JobId then
				return nil -- ein anderer Server hat übernommen: nicht überschreiben
			end
			return daten
		end)
	end)
	if not ok then
		warn("Speichern fehlgeschlagen: " .. tostring(fehler))
	end
end

-- Neue Spieler (und alte Spielstände ohne Skills) bekommen die Start-Skills
local function skillsVorbereiten(player)
	local skills = Inventar.skills(player)
	local leiste = Inventar.leiste(player)
	local neu = next(skills) == nil
	for _, id in Einstellungen.StartSkills do
		skills[id] = skills[id] or { S = 1, E = 0, V = {} }
	end
	if neu then
		leiste = { "Klingenhieb", "Glutgeschoss", "Wirbelklinge", "", "", "" }
	end
	Inventar.jsonSchreiben(player, "Skills", skills)
	Inventar.jsonSchreiben(player, "Leiste", leiste)
end

-- Start-Skill der Klasse geben (beim Wählen der Klasse, auch von Shop.server.luau benutzt)
local function klassenSkillGeben(player)
	local klasse = Werte.klasse(player:GetAttribute("Klasse"))
	if not klasse or not klasse.StartSkill then
		return
	end
	local skills = Inventar.skills(player)
	if not skills[klasse.StartSkill] then
		skills[klasse.StartSkill] = { S = 1, E = 0, V = {} }
		Inventar.jsonSchreiben(player, "Skills", skills)
		local leiste = Inventar.leiste(player)
		if not table.find(leiste, klasse.StartSkill) then
			for i = 4, 6 do
				if leiste[i] == "" then
					leiste[i] = klasse.StartSkill
					break
				end
			end
			Inventar.jsonSchreiben(player, "Leiste", leiste)
		end
	end
end

---------------------------------------------------------------------
-- BEITRETEN
---------------------------------------------------------------------

local function spielerBeigetreten(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player
	local gold = Instance.new("IntValue")
	gold.Name = "Gold"
	gold.Value = Einstellungen.StartGold
	gold.Parent = leaderstats
	local stufeAnzeige = Instance.new("IntValue")
	stufeAnzeige.Name = "Stufe"
	stufeAnzeige.Value = 1
	stufeAnzeige.Parent = leaderstats

	for name, start in GESPEICHERT do
		player:SetAttribute(name, start)
	end

	local ok, daten = laden(player)
	player:SetAttribute("LadenOk", ok)
	if daten then
		gold.Value = daten.Gold or gold.Value
		for name in GESPEICHERT do
			if daten[name] ~= nil then
				player:SetAttribute(name, daten[name])
			end
		end
		if daten.Ausgeruestet and (not daten.Ausruestung or daten.Ausruestung == "{}") then
			player:SetAttribute("Ausgeruestet", daten.Ausgeruestet)
		end
	end
	-- Der Passivbaum wurde umgebaut (Dezember: großes Netz mit Knotengruppen). Passen die
	-- gespeicherten Knoten nicht mehr zum neuen Baum, bekommt der Spieler alle Punkte zurück.
	if not Passivbaum.gueltig(Werte.passiv(player)) then
		player:SetAttribute("Passiv", "[]")
		task.delay(6, function()
			if player.Parent then
				ReplicatedStorage.Remotes.Nachricht:FireClient(player, "Der Passivbaum ist neu!\nDeine Punkte sind zurück. Verteile sie mit Taste P.")
			end
		end)
	end
	stufeAnzeige.Value = player:GetAttribute("Stufe")
	skillsVorbereiten(player)
	klassenSkillGeben(player)

	-- Tränke voll
	player:SetAttribute("TrankLeben", Einstellungen.Traenke.Leben.Max)
	player:SetAttribute("TrankMana", Einstellungen.Traenke.Mana.Max)

	for _, name in { "SchadenStufe", "LebenStufe", "Inventar", "Ausruestung", "Passiv", "Klasse", "Stufe" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			werteAnwenden(player, false)
			stufeAnzeige.Value = player:GetAttribute("Stufe") or 1
		end)
	end
	player:GetAttributeChangedSignal("LebenStufe"):Connect(function()
		werteAnwenden(player, true)
	end)
	player:GetAttributeChangedSignal("Klasse"):Connect(function()
		klassenSkillGeben(player)
	end)

	-- Besiegte Monster füllen die Tränke auf
	local letzteKills = player:GetAttribute("Kills") or 0
	player:GetAttributeChangedSignal("Kills"):Connect(function()
		local kills = player:GetAttribute("Kills") or 0
		local neu = math.max(0, kills - letzteKills)
		letzteKills = kills
		for art, t in Einstellungen.Traenke do
			local name = "Trank" .. art
			player:SetAttribute(name, math.min(t.Max, (player:GetAttribute(name) or 0) + neu * Einstellungen.TrankProKill))
		end
	end)

	-- Neue Figur: Werte anwenden, voll heilen
	player.CharacterAdded:Connect(function(figur)
		figur:WaitForChild("Humanoid")
		werteAnwenden(player, true)
	end)

	werteAnwenden(player, true)
	player:SetAttribute("DatenGeladen", true)
end

Players.PlayerAdded:Connect(spielerBeigetreten)
for _, player in Players:GetPlayers() do
	task.spawn(spielerBeigetreten, player)
end

-- Mana, Schutzschild und Leben laden sich jede Zehntelsekunde ein Stück auf
task.spawn(function()
	while true do
		task.wait(0.1)
		local jetzt = workspace:GetServerTimeNow()
		for _, player in Players:GetPlayers() do
			local max = player:GetAttribute("W_Mana")
			local mana = player:GetAttribute("Mana")
			if max and mana and mana < max then
				player:SetAttribute("Mana", math.min(max, mana + (player:GetAttribute("W_ManaReg") or 0) * 0.1))
			end
			-- Schutzschild: erst nach ein paar Sekunden ohne Treffer, dann schnell
			local schildMax = player:GetAttribute("W_Schild") or 0
			local schild = player:GetAttribute("Schild") or 0
			if schild < schildMax and jetzt - (player:GetAttribute("LetzterTreffer") or 0) > Einstellungen.SchildWartezeit then
				local tempo = Einstellungen.SchildLadenProSekunde * (1 + (player:GetAttribute("W_SchildLaden") or 0) / 100)
				player:SetAttribute("Schild", math.min(schildMax, schild + schildMax * tempo * 0.1))
			end
			-- Lebensregeneration aus dem Passivbaum
			local reg = player:GetAttribute("W_LebenReg") or 0
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if reg > 0 and humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + reg * 0.1)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	speichern(player, true)
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		speichern(player, true)
	end
end)

-- Alle 3 Minuten automatisch speichern
task.spawn(function()
	while true do
		task.wait(180)
		for _, player in Players:GetPlayers() do
			speichern(player, false)
		end
	end
end)
