-- Spielerdaten.server.luau
-- Kümmert sich um alles, was einem Spieler "gehört":
--   * Gold (oben rechts in der Spielerliste)
--   * Upgrade-Stufen (Schaden, Leben), freigeschaltete Level und das Waffen-Inventar
--   * Speichern und Laden, damit der Fortschritt beim nächsten Mal noch da ist
--
-- Die Werte hängen als "Attribute" am Spieler. Andere Skripte (Schwert, Shop, Level)
-- lesen sie mit player:GetAttribute("SchadenStufe") usw.
--
-- WICHTIG zum Speichern in Studio: Das Spiel muss auf Roblox veröffentlicht sein und unter
-- Home → Game Settings → Security muss "Enable Studio Access to API Services" an sein.
-- Sonst steht im Output eine Warnung und es wird einfach nicht gespeichert (das Spiel läuft trotzdem).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Upgrades = require(ReplicatedStorage.Upgrades)

-- Der "Speicher" ist wie ein Schrank bei Roblox, in dem für jeden Spieler ein Zettel liegt
local speicherOk, speicher = pcall(function()
	return DataStoreService:GetDataStore("Spielstand_v1")
end)
if not speicherOk then
	warn("Speichern nicht möglich: " .. tostring(speicher))
	speicher = nil
end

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
	local daten = {
		Gold = gold and gold.Value or 0,
		SchadenStufe = player:GetAttribute("SchadenStufe") or 0,
		LebenStufe = player:GetAttribute("LebenStufe") or 0,
		Freigeschaltet = player:GetAttribute("Freigeschaltet") or 1,
		Inventar = player:GetAttribute("Inventar") or "[]", -- Waffenliste als Text
		Ausgeruestet = player:GetAttribute("Ausgeruestet"), -- Id der angelegten Waffe (oder nil)
	}
	local ok, fehler = pcall(function()
		speicher:SetAsync(schluessel(player), daten)
	end)
	if not ok then
		warn("Speichern fehlgeschlagen: " .. tostring(fehler))
	end
end

-- Setzt die Lebenspunkte der Figur passend zur Leben-Stufe (und heilt sie voll)
local function lebenAnwenden(player)
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local leben = Upgrades.leben(player:GetAttribute("LebenStufe") or 0)
		humanoid.MaxHealth = leben
		humanoid.Health = leben
	end
end

local function spielerBeigetreten(player)
	-- Ordner "leaderstats": Roblox zeigt alles darin automatisch oben rechts an
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local gold = Instance.new("IntValue") -- IntValue = ganze Zahl
	gold.Name = "Gold"
	gold.Value = Einstellungen.StartGold
	gold.Parent = leaderstats

	-- Startwerte für neue Spieler
	player:SetAttribute("SchadenStufe", 0)
	player:SetAttribute("LebenStufe", 0)
	player:SetAttribute("Freigeschaltet", 1) -- Level 1 ist immer offen
	player:SetAttribute("Inventar", "[]") -- leeres Inventar

	-- Leben anpassen, wenn die Figur erscheint oder ein Leben-Upgrade gekauft wird
	player.CharacterAdded:Connect(function(figur)
		figur:WaitForChild("Humanoid")
		lebenAnwenden(player)
	end)
	player:GetAttributeChangedSignal("LebenStufe"):Connect(function()
		lebenAnwenden(player)
	end)

	-- Gespeicherten Spielstand holen
	local ok, daten = laden(player)
	player:SetAttribute("LadenOk", ok)
	if daten then
		gold.Value = daten.Gold or gold.Value
		player:SetAttribute("SchadenStufe", daten.SchadenStufe or 0)
		player:SetAttribute("LebenStufe", daten.LebenStufe or 0)
		player:SetAttribute("Freigeschaltet", daten.Freigeschaltet or 1)
		player:SetAttribute("Inventar", daten.Inventar or "[]")
		player:SetAttribute("Ausgeruestet", daten.Ausgeruestet)
	end
	-- Ab jetzt sind die Werte echt. Die Oberfläche zeigt erst ab hier Kauf-Effekte.
	player:SetAttribute("DatenGeladen", true)
	lebenAnwenden(player)
end

Players.PlayerAdded:Connect(spielerBeigetreten)
for _, player in Players:GetPlayers() do
	task.spawn(spielerBeigetreten, player)
end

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
