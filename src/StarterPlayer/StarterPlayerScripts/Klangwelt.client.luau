-- Klangwelt.client.luau
-- Hängt Töne an Dinge, die im Spiel passieren, ohne die anderen Skripte zu ändern.
-- Es "lauscht" nur auf Attribute und Ereignisse, die es schon gibt:
--   * Monster holen aus (Attribut "Angriff")      → Knurren (Boss: tiefes Brüllen)
--   * Monster in deiner Nähe                       → ab und zu ein leises Grummeln
--   * Monster stirbt (Humanoid.Died)               → Todesschrei + Aufprall
--   * Boss erscheint / neue Phase (Attribut "Phase") → lautes Brüllen
--   * Boss stirbt                                  → langes, tiefes Brüllen + Jubel
--   * dein Gold steigt / sinkt                      → Münzklimpern
--   * du betrittst ein Gebiet oder die Lobby        → Portal-Rauschen
--   * deine Figur stirbt                           → dumpfer Schlag
-- Welche Datei bei welchem Namen erklingt, steht in ReplicatedStorage/Klaenge.luau.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Klaenge = require(ReplicatedStorage:WaitForChild("Klaenge"))

local spieler = Players.LocalPlayer
local HOERWEITE = 120 -- weiter weg hört man Monster nicht mehr

local function meinePosition()
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	return wurzel and wurzel.Position
end

-- Wie tief klingt ein Monster? Große und starke Monster tiefer, Schützen heller.
local function stimmlage(monster)
	local t = 1
	if monster:GetAttribute("Elite") then
		t *= 0.85
	end
	local rolle = monster:GetAttribute("Rolle")
	if rolle == "Schuetze" then
		t *= 1.2
	elseif rolle == "Rufer" then
		t *= 0.9
	end
	return t
end

local function nahGenug(ort)
	local ich = meinePosition()
	return ich ~= nil and (ort - ich).Magnitude < HOERWEITE
end

---------------------------------------------------------------------
-- MONSTER
---------------------------------------------------------------------
local letzterLaut = {} -- letzterLaut[monster] = Zeit des letzten Lauts (gegen Dauer-Geknurre)
local lautZaehler = { zeit = 0, anzahl = 0 } -- höchstens ein paar Monsterlaute pro Sekunde

local function darfLaut(monster, pause)
	local jetzt = os.clock()
	if jetzt - (letzterLaut[monster] or -99) < pause then
		return false
	end
	if jetzt - lautZaehler.zeit > 1 then
		lautZaehler.zeit = jetzt
		lautZaehler.anzahl = 0
	end
	if lautZaehler.anzahl >= 4 then
		return false
	end
	lautZaehler.anzahl += 1
	letzterLaut[monster] = jetzt
	return true
end

local function neuesMonster(monster)
	if not monster:IsA("Model") then
		return
	end
	local istBoss = monster:GetAttribute("Boss") == true
	local hum = monster:WaitForChild("Humanoid", 5) or monster:FindFirstChildOfClass("Humanoid")
	local verbindungen = {}

	-- Boss erscheint: einmal laut brüllen
	if istBoss then
		task.delay(0.6, function()
			if monster.Parent then
				Klaenge.spielen("BossBruellen", { ort = monster:GetPivot().Position, lautstaerke = 0.9, reichweite = 260, nah = 40 })
			end
		end)
		table.insert(verbindungen, monster:GetAttributeChangedSignal("Phase"):Connect(function()
			Klaenge.spielen("BossBruellen", { ort = monster:GetPivot().Position, lautstaerke = 1, reichweite = 260, nah = 40, tempo = 0.9 })
		end))
	end

	-- Ausholen: Knurren
	table.insert(verbindungen, monster:GetAttributeChangedSignal("Angriff"):Connect(function()
		local ort = monster:GetPivot().Position
		if not nahGenug(ort) then
			return
		end
		if istBoss then
			if darfLaut(monster, 1.2) then
				Klaenge.spielen("BossAngriff", { ort = ort, lautstaerke = 0.8, reichweite = 220, nah = 30 })
			end
		elseif darfLaut(monster, 1.5) then
			Klaenge.spielen("MonsterAngriff", { ort = ort, lautstaerke = 0.5, tempo = stimmlage(monster) })
		end
	end))

	-- Sterben
	if hum then
		table.insert(verbindungen, hum.Died:Connect(function()
			local ort = monster:GetPivot().Position
			if istBoss then
				Klaenge.spielen("BossTod", { ort = ort, lautstaerke = 1, reichweite = 300, nah = 50 })
				Klaenge.spielen("Einschlag", { ort = ort, lautstaerke = 0.9, tempo = 0.6, verzoegerung = 0.8, reichweite = 300 })
				Klaenge.spielen("Jubel", { lautstaerke = 0.6, verzoegerung = 1.6 })
			elseif nahGenug(ort) then
				Klaenge.spielen("MonsterTod", { ort = ort, lautstaerke = 0.55, tempo = stimmlage(monster) })
				Klaenge.spielen("Koerperfall", { ort = ort, lautstaerke = 0.5, verzoegerung = 0.35 })
			end
		end))
	end

	-- Aufräumen, wenn das Monster verschwindet
	table.insert(verbindungen, monster.AncestryChanged:Connect(function(_, eltern)
		if eltern == nil then
			for _, v in verbindungen do
				v:Disconnect()
			end
			letzterLaut[monster] = nil
		end
	end))
end

CollectionService:GetInstanceAddedSignal("Monster"):Connect(function(monster)
	task.spawn(neuesMonster, monster)
end)
for _, monster in CollectionService:GetTagged("Monster") do
	task.spawn(neuesMonster, monster)
end

-- Grummeln: Ab und zu gibt ein Monster in deiner Nähe einen Laut von sich
task.spawn(function()
	while true do
		task.wait(1 + math.random())
		local ich = meinePosition()
		if ich and spieler:GetAttribute("ImLevel") then
			local nahe = {}
			for _, monster in CollectionService:GetTagged("Monster") do
				local hum = monster:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and not monster:GetAttribute("Boss")
					and (monster:GetPivot().Position - ich).Magnitude < 45 then
					table.insert(nahe, monster)
				end
			end
			if #nahe > 0 and math.random() < 0.35 then
				local monster = nahe[math.random(1, #nahe)]
				if darfLaut(monster, 5) then
					Klaenge.spielen("MonsterLaut", { ort = monster:GetPivot().Position, lautstaerke = 0.35, tempo = stimmlage(monster) })
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- GOLD
---------------------------------------------------------------------
task.spawn(function()
	local werte = spieler:WaitForChild("leaderstats", 30)
	local gold = werte and werte:WaitForChild("Gold", 30)
	if not gold then
		return
	end
	local vorher = gold.Value
	local letzter = 0
	gold.Changed:Connect(function(neu)
		local mehr = neu > vorher
		local unterschied = math.abs(neu - vorher)
		vorher = neu
		if os.clock() - letzter < 0.12 or unterschied == 0 then
			return
		end
		letzter = os.clock()
		if mehr then
			Klaenge.spielen("Gold", { lautstaerke = if unterschied >= 100 then 0.8 else 0.5, tempo = 1.1 })
		else
			Klaenge.spielen("Gold", { lautstaerke = 0.6, tempo = 0.85 }) -- Gold ausgegeben
		end
	end)
end)

---------------------------------------------------------------------
-- GEBIET WECHSELN (Portal) und STERBEN
---------------------------------------------------------------------
local letztesGebiet = spieler:GetAttribute("Gebiet")
spieler:GetAttributeChangedSignal("Gebiet"):Connect(function()
	local neu = spieler:GetAttribute("Gebiet")
	if neu ~= letztesGebiet then
		local vorher = letztesGebiet
		letztesGebiet = neu
		if vorher ~= nil then -- nicht beim allerersten Setzen nach dem Beitreten
			Klaenge.spielen("Portal", { lautstaerke = 0.7 })
		end
	end
end)

local function neueFigur(figur)
	local hum = figur:WaitForChild("Humanoid", 10)
	if hum then
		hum.Died:Connect(function()
			Klaenge.spielen("SpielerTod", { lautstaerke = 0.8 })
		end)
	end
end
spieler.CharacterAdded:Connect(neueFigur)
if spieler.Character then
	task.spawn(neueFigur, spieler.Character)
end
