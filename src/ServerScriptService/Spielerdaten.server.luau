-- Spielerdaten.server.luau
-- Kümmert sich um alles, was einem Spieler "gehört":
--   * Gold (oben rechts in der Spielerliste)
--   * Klasse, Charakterstufe und Erfahrung
--   * Shop-Upgrades, freigeschaltete Level, Inventar, Ausrüstung, Passivbaum
--   * Speichern und Laden, damit der Fortschritt beim nächsten Mal noch da ist
--   * Charakterwerte ausrechnen (Werte.luau) und anwenden: Leben, Tempo, Mana
--
-- Die Werte hängen als "Attribute" am Spieler. Die ausgerechneten Charakterwerte
-- heißen "W_Schaden", "W_Leben", "W_Mana" usw. Andere Skripte lesen sie von dort.
--
-- WICHTIG zum Speichern in Studio: Das Spiel muss auf Roblox veröffentlicht sein und unter
-- Home → Game Settings → Security muss "Enable Studio Access to API Services" an sein.
-- Sonst steht im Output eine Warnung und es wird einfach nicht gespeichert (das Spiel läuft trotzdem).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)

-- Der "Speicher" ist wie ein Schrank bei Roblox, in dem für jeden Spieler ein Zettel liegt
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
	Freigeschaltet = 1, -- Level 1 ist immer offen
	Inventar = "[]",
	Ausruestung = "{}",
	Stufe = 1,
	Erfahrung = 0,
	Passiv = "[]",
	Klasse = "", -- leer = noch keine Klasse gewählt (das Gerät zeigt dann die Auswahl)
}

local function schluessel(player)
	return "Spieler_" .. player.UserId
end

-- Spielstand laden. Gibt (erfolgreich, daten) zurück. daten ist nil bei neuen Spielern.
-- "pcall" fängt Fehler ab (z. B. kein Internet), damit das Skript nicht abstürzt.
local function laden(player)
	if not speicher then
		return false, nil
	end
	local ok, daten = pcall(function()
		return speicher:GetAsync(schluessel(player))
	end)
	if not ok then
		warn("Laden fehlgeschlagen (Fortschritt wird diesmal nicht gespeichert): " .. tostring(daten))
		return false, nil
	end
	return true, daten
end

local function speichern(player)
	-- Nur speichern, wenn vorher richtig geladen wurde. Sonst würden wir
	-- einen alten Spielstand mit leeren Werten überschreiben!
	if not speicher or not player:GetAttribute("LadenOk") then
		return
	end
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	local daten = { Gold = gold and gold.Value or 0 }
	for name, start in GESPEICHERT do
		local wert = player:GetAttribute(name)
		if wert == nil then
			wert = start
		end
		daten[name] = wert
	end
	local ok, fehler = pcall(function()
		speicher:SetAsync(schluessel(player), daten)
	end)
	if not ok then
		warn("Speichern fehlgeschlagen: " .. tostring(fehler))
	end
end

local Charakter = require(script.Parent.Charakter)
local werteAnwenden = Charakter.werteAnwenden

---------------------------------------------------------------------
-- BEITRETEN
---------------------------------------------------------------------

local function spielerBeigetreten(player)
	-- Ordner "leaderstats": Roblox zeigt alles darin automatisch oben rechts an
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local gold = Instance.new("IntValue") -- IntValue = ganze Zahl
	gold.Name = "Gold"
	gold.Value = Einstellungen.StartGold
	gold.Parent = leaderstats

	local stufeAnzeige = Instance.new("IntValue")
	stufeAnzeige.Name = "Stufe"
	stufeAnzeige.Value = 1
	stufeAnzeige.Parent = leaderstats

	-- Startwerte für neue Spieler
	for name, start in GESPEICHERT do
		player:SetAttribute(name, start)
	end

	-- Gespeicherten Spielstand holen
	local ok, daten = laden(player)
	player:SetAttribute("LadenOk", ok)
	if daten then
		gold.Value = daten.Gold or gold.Value
		for name in GESPEICHERT do
			if daten[name] ~= nil then
				player:SetAttribute(name, daten[name])
			end
		end
		-- Alter Spielstand (vor der Ausrüstung mit mehreren Plätzen)
		if daten.Ausgeruestet and (not daten.Ausruestung or daten.Ausruestung == "{}") then
			player:SetAttribute("Ausgeruestet", daten.Ausgeruestet)
		end
	end
	stufeAnzeige.Value = player:GetAttribute("Stufe")

	-- Bei jeder Änderung, die Werte beeinflusst, neu rechnen
	for _, name in { "SchadenStufe", "LebenStufe", "Inventar", "Ausruestung", "Passiv", "Klasse", "Stufe" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			werteAnwenden(player, false)
			stufeAnzeige.Value = player:GetAttribute("Stufe") or 1
		end)
	end
	-- Shop-Leben gekauft: voll heilen, das fühlt sich gut an
	player:GetAttributeChangedSignal("LebenStufe"):Connect(function()
		werteAnwenden(player, true)
	end)

	-- Neue Figur (Beitreten oder nach dem Sterben): Werte anwenden, voll heilen
	player.CharacterAdded:Connect(function(figur)
		figur:WaitForChild("Humanoid")
		werteAnwenden(player, true)
	end)

	werteAnwenden(player, true)
	-- Ab jetzt sind die Werte echt. Die Oberfläche zeigt erst ab hier Kauf-Effekte.
	player:SetAttribute("DatenGeladen", true)
end

Players.PlayerAdded:Connect(spielerBeigetreten)
for _, player in Players:GetPlayers() do
	task.spawn(spielerBeigetreten, player)
end

-- Mana lädt sich jede Zehntelsekunde ein Stück auf
task.spawn(function()
	while true do
		task.wait(0.1)
		for _, player in Players:GetPlayers() do
			local max = player:GetAttribute("W_Mana")
			local mana = player:GetAttribute("Mana")
			if max and mana and mana < max then
				player:SetAttribute("Mana", math.min(max, mana + (player:GetAttribute("W_ManaReg") or 0) * 0.1))
			end
		end
	end
end)

-- Beim Verlassen speichern
Players.PlayerRemoving:Connect(speichern)

-- Wenn der Server herunterfährt (z. B. Stop in Studio), alle noch schnell speichern
game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		speichern(player)
	end
end)

-- Zur Sicherheit jede Minute automatisch speichern
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in Players:GetPlayers() do
			speichern(player)
		end
	end
end)
