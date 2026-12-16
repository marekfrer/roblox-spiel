-- Level.server.luau
-- Baut beim Spielstart die Welt und steuert die Level:
--   * LOBBY auf der grünen Wiese: Startpunkt, Schild und ein Portal pro Level
--   * ARENEN für jedes Level, weit weg von der Lobby
--   * LÄUFE: Portal betreten → in die Arena, 3 Wellen Monster besiegen →
--     Boss besiegen → Bonus-Gold, nächstes Level frei, zurück in die Lobby.
--     Wer stirbt, landet wieder in der Lobby. Das Gold bleibt!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local MonsterBauer = require(script.Parent.MonsterBauer)

local nachricht = ReplicatedStorage.Remotes.Nachricht -- Text in der Bildschirmmitte zeigen

-- Jedes Level kennt seine Nummer (braucht z. B. die Beute: spätere Level = stärkere Waffen)
for nummer, levelWerte in Einstellungen.Level do
	levelWerte.Nummer = nummer
end

-- Oberkante der Wiese (dort steht man in der Lobby)
local LOBBY_BODEN = 0.5
local LOBBY_START = Vector3.new(0, LOBBY_BODEN, 20)

local Bauhelfer = require(script.Parent.Bauhelfer)
local block = Bauhelfer.block
local schild = Bauhelfer.schild

---------------------------------------------------------------------
-- LOBBY
---------------------------------------------------------------------

local lobby = Instance.new("Folder")
lobby.Name = "Lobby"
lobby.Parent = workspace

-- Startpunkt: Hier erscheint man beim Beitreten und nach dem Sterben
local startpunkt = Instance.new("SpawnLocation")
startpunkt.Name = "LobbyStart"
startpunkt.Anchored = true
startpunkt.Size = Vector3.new(8, 1, 8)
startpunkt.Position = LOBBY_START + Vector3.new(0, 0.5, 0)
startpunkt.Color = Color3.fromRGB(60, 58, 62)
startpunkt.Material = Enum.Material.Slate
startpunkt.Duration = 0 -- kein Schutzschild nach dem Erscheinen
startpunkt.Parent = lobby

-- Ein Portal pro Level, nebeneinander vor dem Startpunkt
local portale = Instance.new("Folder")
portale.Name = "Portale"
portale.Parent = lobby

local function portalPosition(nummer)
	local anzahl = #Einstellungen.Level
	local x = (nummer - (anzahl + 1) / 2) * 20 -- gleichmäßig verteilt, Mitte bei x = 0
	return Vector3.new(x, LOBBY_BODEN, -33)
end

---------------------------------------------------------------------
-- ARENEN
---------------------------------------------------------------------

local ARENA_GROESSE = 90 -- Breite und Länge des Bodens

-- Mittelpunkt des Arena-Bodens (Oberkante) für ein Level.
-- Die Arenen schweben weit weg in der Luft, damit sie die Lobby nicht stören.
local function arenaMitte(nummer)
	return Vector3.new(500 * nummer, 100, 0)
end

-- Baut Boden und Wände einer Arena. aussehen = Farben und Materialien.
local function arenaBauen(nummer, aussehen)
	local ordner = Instance.new("Folder")
	ordner.Name = "Arena" .. nummer
	ordner.Parent = workspace

	local mitte = arenaMitte(nummer)
	local g = ARENA_GROESSE

	block({
		Name = "Boden",
		Size = Vector3.new(g, 2, g),
		Position = mitte - Vector3.new(0, 1, 0),
		Color = aussehen.bodenFarbe,
		Material = aussehen.bodenMaterial,
	}, ordner)

	-- Vier Wände, damit niemand herunterfällt
	local h = aussehen.wandHoehe
	local wandWerte = { Color = aussehen.wandFarbe, Material = aussehen.wandMaterial }
	local wandPositionen = {
		{ Vector3.new(0, h / 2, g / 2 + 1), Vector3.new(g + 4, h, 2) },
		{ Vector3.new(0, h / 2, -g / 2 - 1), Vector3.new(g + 4, h, 2) },
		{ Vector3.new(g / 2 + 1, h / 2, 0), Vector3.new(2, h, g) },
		{ Vector3.new(-g / 2 - 1, h / 2, 0), Vector3.new(2, h, g) },
	}
	for _, pw in wandPositionen do
		local wand = block(wandWerte, ordner)
		wand.Name = "Wand"
		wand.Position = mitte + pw[1]
		wand.Size = pw[2]
	end

	return ordner, mitte
end

-- Deko in einer Arena: Felsen, Säulen und schwebende Teilchen (Staub, Glut …).
-- Liegt am Rand, damit in der Mitte Platz zum Kämpfen bleibt.
local function arenaDeko(ordner, mitte, art)
	local zufall = Random.new(100 + #art.name)
	for _ = 1, 16 do
		-- zufällige Stelle am Rand (Abstand 30 bis 42 von der Mitte)
		local winkel = zufall:NextNumber(0, math.pi * 2)
		-- Nicht vorne (dort kommt der Spieler an) und nicht hinten (dort erscheint der Boss)
		while math.abs(math.sin(winkel)) > 0.8 do
			winkel = zufall:NextNumber(0, math.pi * 2)
		end
		local abstand = zufall:NextNumber(30, 42)
		local pos = mitte + Vector3.new(math.cos(winkel) * abstand, 0, math.sin(winkel) * abstand)
		local hoch = zufall:NextNumber(2, art.maxHoehe)
		block({
			Name = art.name,
			Size = Vector3.new(zufall:NextNumber(2, 5), hoch, zufall:NextNumber(2, 5)),
			CFrame = CFrame.new(pos + Vector3.new(0, hoch / 2, 0))
				* CFrame.Angles(zufall:NextNumber(-0.2, 0.2), zufall:NextNumber(0, math.pi), zufall:NextNumber(-0.2, 0.2)),
			Color = art.farbe:Lerp(Color3.new(0, 0, 0), zufall:NextNumber(0, 0.3)),
			Material = art.material,
		}, ordner)
	end
	-- Schwebende Teilchen über der ganzen Arena
	local himmel = block({
		Name = "Teilchenquelle",
		Size = Vector3.new(ARENA_GROESSE, 1, ARENA_GROESSE),
		Position = mitte + Vector3.new(0, 14, 0),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	}, ordner)
	local teilchen = Instance.new("ParticleEmitter")
	teilchen.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	teilchen.Color = ColorSequence.new(art.teilchenFarbe)
	teilchen.LightEmission = art.leuchten
	teilchen.Size = NumberSequence.new(0.15)
	teilchen.Lifetime = NumberRange.new(6, 10)
	teilchen.Rate = 25
	teilchen.Speed = NumberRange.new(0.5, 1.5)
	teilchen.SpreadAngle = Vector2.new(180, 180)
	teilchen.Acceleration = art.richtung
	teilchen.EmissionDirection = Enum.NormalId.Bottom
	teilchen.Parent = himmel
end

-- Level 1: Verfallene Felder
local ordner1, mitte1 = arenaBauen(1, {
	bodenFarbe = Color3.fromRGB(70, 110, 55),
	bodenMaterial = Enum.Material.Grass,
	wandFarbe = Color3.fromRGB(140, 100, 60),
	wandMaterial = Enum.Material.WoodPlanks,
	wandHoehe = 8,
})
arenaDeko(ordner1, mitte1, {
	name = "Felsbrocken", maxHoehe = 6, farbe = Color3.fromRGB(90, 85, 75), material = Enum.Material.Rock,
	teilchenFarbe = Color3.fromRGB(200, 190, 150), leuchten = 0.2, richtung = Vector3.new(0.3, -0.2, 0),
})

-- Level 2: Dunkle Höhle mit Decke und Fackeln
do
	local ordner, mitte = arenaBauen(2, {
		bodenFarbe = Color3.fromRGB(60, 60, 70),
		bodenMaterial = Enum.Material.Slate,
		wandFarbe = Color3.fromRGB(80, 75, 85),
		wandMaterial = Enum.Material.Rock,
		wandHoehe = 24,
	})
	arenaDeko(ordner, mitte, {
		name = "Tropfstein", maxHoehe = 14, farbe = Color3.fromRGB(70, 65, 80), material = Enum.Material.Slate,
		teilchenFarbe = Color3.fromRGB(120, 200, 255), leuchten = 1, richtung = Vector3.new(0, 0.2, 0),
	})
	-- Decke: macht es drinnen dunkel
	block({
		Name = "Decke",
		Size = Vector3.new(ARENA_GROESSE + 4, 2, ARENA_GROESSE + 4),
		Position = mitte + Vector3.new(0, 25, 0),
		Color = Color3.fromRGB(50, 45, 55),
		Material = Enum.Material.Rock,
	}, ordner)
	-- Fackeln: leuchtende Blöcke mit Licht, in einem Raster verteilt
	for x = -30, 30, 30 do
		for z = -30, 30, 30 do
			local fackel = block({
				Name = "Fackel",
				Size = Vector3.new(1, 1, 1),
				Position = mitte + Vector3.new(x, 12, z),
				Color = Color3.fromRGB(255, 140, 40),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, ordner)
			local licht = Instance.new("PointLight")
			licht.Color = Color3.fromRGB(255, 160, 80)
			licht.Range = 30
			licht.Brightness = 2
			licht.Parent = fackel
		end
	end
end

-- Level 3: Glutfeste, schwarzer Stein mit glühenden Lava-Rissen
do
	local ordner, mitte = arenaBauen(3, {
		bodenFarbe = Color3.fromRGB(35, 30, 30),
		bodenMaterial = Enum.Material.Basalt,
		wandFarbe = Color3.fromRGB(50, 40, 38),
		wandMaterial = Enum.Material.Basalt,
		wandHoehe = 16,
	})
	arenaDeko(ordner, mitte, {
		name = "Basaltsaeule", maxHoehe = 12, farbe = Color3.fromRGB(45, 38, 36), material = Enum.Material.Basalt,
		teilchenFarbe = Color3.fromRGB(255, 120, 40), leuchten = 1, richtung = Vector3.new(0, 1.2, 0),
	})
	-- Lava-Risse: leuchtende flache Streifen im Boden (nur Deko, man kann darüber laufen)
	local zufall = Random.new(7)
	for _ = 1, 14 do
		local riss = block({
			Name = "Lavariss",
			Size = Vector3.new(zufall:NextNumber(0.6, 1.4), 0.1, zufall:NextNumber(8, 20)),
			CFrame = CFrame.new(mitte + Vector3.new(zufall:NextNumber(-38, 38), 0.05, zufall:NextNumber(-38, 38)))
				* CFrame.Angles(0, zufall:NextNumber(0, math.pi), 0),
			Color = Color3.fromRGB(255, 90, 20),
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, ordner)
		local licht = Instance.new("PointLight")
		licht.Color = Color3.fromRGB(255, 100, 30)
		licht.Range = 14
		licht.Brightness = 1.5
		licht.Parent = riss
	end
	-- Feuerschalen in den Ecken
	for _, ecke in { Vector3.new(-38, 0, -38), Vector3.new(38, 0, -38), Vector3.new(-38, 0, 38), Vector3.new(38, 0, 38) } do
		local schale = block({
			Name = "Feuerschale",
			Size = Vector3.new(3, 4, 3),
			Position = mitte + ecke + Vector3.new(0, 2, 0),
			Color = Color3.fromRGB(40, 35, 35),
			Material = Enum.Material.CorrodedMetal,
		}, ordner)
		Bauhelfer.feuer(schale, 5)
	end
end

---------------------------------------------------------------------
-- LÄUFE (ein "Lauf" = einmal in ein Level hinein, bis man stirbt oder es schafft)
---------------------------------------------------------------------

local laeufe = {} -- laeufe[player] = { level = 1, aktiv = true, ordner = Folder }

local function zurLobby(player)
	local figur = player.Character
	if figur then
		figur:PivotTo(CFrame.new(LOBBY_START + Vector3.new(0, 4, 0)))
	end
end

-- Beendet den Lauf eines Spielers und räumt seine Monster weg
local function laufBeenden(player)
	local lauf = laeufe[player]
	if not lauf then
		return
	end
	laeufe[player] = nil
	lauf.aktiv = false
	lauf.ordner:Destroy() -- alle übrigen Monster verschwinden
	player:SetAttribute("ImLevel", false)
end

local function goldGeben(player, menge)
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	if gold then
		gold.Value += menge
	end
end

-- Macht aus den normalen Monster-Werten eines Levels eine Abwandlung
-- (z. B. "Flink" oder "Brocken" aus Einstellungen.MonsterArten).
local function abwandeln(levelWerte, art)
	local werte = table.clone(levelWerte) -- Kopie, damit das Original gleich bleibt
	werte.MonsterName = art.Vorsilbe .. levelWerte.MonsterName
	werte.MonsterLeben = math.floor(levelWerte.MonsterLeben * art.LebenFaktor)
	werte.MonsterSchaden = math.floor(levelWerte.MonsterSchaden * art.SchadenFaktor)
	werte.MonsterTempo = levelWerte.MonsterTempo + art.TempoPlus
	werte.GoldProMonster = math.floor(levelWerte.GoldProMonster * art.GoldFaktor)
	werte.Groesse = art.Groesse
	return werte
end

-- Würfelt aus, welche Art das nächste Monster in dieser Welle ist
local function artWuerfeln(levelWerte, welle)
	local wurf = math.random()
	if welle >= Einstellungen.BrockenAbWelle and wurf < Einstellungen.BrockenAnteil then
		return abwandeln(levelWerte, Einstellungen.MonsterArten.Brocken)
	elseif welle >= Einstellungen.FlinkAbWelle and wurf < Einstellungen.BrockenAnteil + Einstellungen.FlinkAnteil then
		return abwandeln(levelWerte, Einstellungen.MonsterArten.Flink)
	end
	return levelWerte
end

-- ELITE: Macht aus einem Monster ein magisches (1 Eigenschaft) oder seltenes (2 Eigenschaften).
-- Elite-Monster sind stärker, geben aber mehr Gold, Erfahrung und öfter Beute.
local ELITE_MODS = {
	Schnell = function(w)
		w.MonsterTempo *= 1.4
	end,
	["Zäh"] = function(w)
		w.MonsterLeben = math.floor(w.MonsterLeben * 1.8)
	end,
	Wuchtig = function(w)
		w.MonsterSchaden = math.floor(w.MonsterSchaden * 1.5)
	end,
	Vampirisch = function() end, -- Wirkung steckt in MonsterBauer (heilt sich bei Treffern)
	["Glühend"] = function() end, -- Wirkung steckt in MonsterBauer (brennt Spieler in der Nähe)
}
local ELITE_NAMEN = { "Schnell", "Zäh", "Wuchtig", "Vampirisch", "Glühend" }

local function eliteMachen(levelWerte, stufe)
	local werte = table.clone(levelWerte)
	werte.Elite = stufe
	werte.EliteMods = {}
	local frei = table.clone(ELITE_NAMEN)
	for _ = 1, stufe - 1 do -- magisch = 1 Eigenschaft, selten = 2
		local name = table.remove(frei, math.random(1, #frei))
		table.insert(werte.EliteMods, name)
		ELITE_MODS[name](werte)
	end
	local faktor = if stufe == 3 then 2.2 else 1.5
	werte.MonsterLeben = math.floor(werte.MonsterLeben * faktor)
	werte.GoldProMonster = math.floor(werte.GoldProMonster * faktor * 1.5)
	werte.ErfahrungFaktor = faktor * 1.5
	werte.BeuteChance = if stufe == 3 then 1 else 0.5
	werte.MindestSeltenheit = stufe - 1
	return werte
end

-- Stellt eine Welle Monster an zufällige Stellen in der hinteren Hälfte der Arena
local function welleStarten(lauf, levelWerte, welle)
	local anzahl = levelWerte.MonsterProWelle + (welle - 1)
	local mitte = arenaMitte(lauf.level)
	for _ = 1, anzahl do
		if not lauf.aktiv then
			return
		end
		local position = mitte + Vector3.new(math.random(-25, 25), 0, math.random(-28, -8))
		local werte = artWuerfeln(levelWerte, welle)
		-- Elite würfeln: die Chance steigt mit jeder Welle und jedem Level
		local extra = (welle - 1 + lauf.level - 1) * Einstellungen.EliteBonusProWelle
		local wurf = math.random()
		if wurf < Einstellungen.SeltenChance + extra / 2 then
			werte = eliteMachen(werte, 3)
		elseif wurf < Einstellungen.SeltenChance + Einstellungen.MagischChance + extra then
			werte = eliteMachen(werte, 2)
		end
		MonsterBauer.erstellen(position, werte, lauf.ordner)
		task.wait(0.3) -- nicht alle auf einmal, sieht schöner aus
	end
end

-- Lässt den Boss des Levels erscheinen
local function bossStarten(lauf, levelWerte)
	local werte = table.clone(levelWerte)
	werte.MonsterName = levelWerte.BossName or ("Boss: " .. levelWerte.MonsterName)
	werte.MonsterLeben = levelWerte.MonsterLeben * Einstellungen.BossLebenFaktor
	werte.MonsterSchaden = levelWerte.MonsterSchaden * Einstellungen.BossSchadenFaktor
	werte.GoldProMonster = levelWerte.GoldProMonster * Einstellungen.BossGoldFaktor
	werte.MonsterTempo = levelWerte.MonsterTempo - 2
	werte.Groesse = Einstellungen.BossGroesse
	werte.Boss = true
	werte.BeuteChance = 1 -- Bosse lassen immer etwas fallen ...
	werte.MindestSeltenheit = 3 -- ... und zwar mindestens "Selten"
	werte.ErfahrungFaktor = 2
	MonsterBauer.erstellen(arenaMitte(lauf.level) + Vector3.new(0, 0, -30), werte, lauf.ordner)
end

-- Der Ablauf eines Levels: Wellen nacheinander, dann Belohnung
local function levelAblauf(player, lauf)
	local levelWerte = Einstellungen.Level[lauf.level]
	local wellen = Einstellungen.WellenProLevel

	for welle = 1, wellen do
		nachricht:FireClient(player, "Welle " .. welle .. " von " .. wellen)
		task.wait(2)
		if not lauf.aktiv then
			return
		end

		welleStarten(lauf, levelWerte, welle)

		-- Warten, bis alle Monster der Welle besiegt sind
		while lauf.aktiv and #lauf.ordner:GetChildren() > 0 do
			task.wait(0.5)
		end
		if not lauf.aktiv then
			return -- Spieler ist gestorben oder hat das Spiel verlassen
		end

		nachricht:FireClient(player, "Welle geschafft!")
		task.wait(Einstellungen.PauseZwischenWellen)
		if not lauf.aktiv then
			return
		end
	end

	-- BOSS: Nach der letzten Welle kommt der Anführer der Monster
	nachricht:FireClient(player, "Ein Boss erscheint:\n" .. (levelWerte.BossName or "Boss"))
	task.wait(2)
	if not lauf.aktiv then
		return
	end
	bossStarten(lauf, levelWerte)
	while lauf.aktiv and #lauf.ordner:GetChildren() > 0 do
		task.wait(0.5)
	end
	if not lauf.aktiv then
		return
	end

	-- GESCHAFFT!
	goldGeben(player, levelWerte.BonusGold)
	local text = levelWerte.Name .. " geschafft!  +" .. levelWerte.BonusGold .. " Gold"

	-- Nächstes Level freischalten (falls es eins gibt und es noch zu war)
	local freigeschaltet = player:GetAttribute("Freigeschaltet") or 1
	local naechstes = Einstellungen.Level[lauf.level + 1]
	if naechstes and freigeschaltet <= lauf.level then
		player:SetAttribute("Freigeschaltet", lauf.level + 1)
		text ..= "\nNeues Level offen: " .. naechstes.Name
	end
	nachricht:FireClient(player, text)

	task.wait(3)
	if lauf.aktiv then
		laufBeenden(player)
		zurLobby(player)
	end
end

local function levelStarten(player, nummer)
	local figur = player.Character
	if not figur or not figur:FindFirstChild("HumanoidRootPart") then
		return
	end

	local ordner = Instance.new("Folder")
	ordner.Name = "Lauf_" .. player.Name
	ordner.Parent = workspace

	local lauf = { level = nummer, aktiv = true, ordner = ordner }
	laeufe[player] = lauf
	player:SetAttribute("ImLevel", true)
	player:SetAttribute("Traenke", Einstellungen.TrankMax) -- Heiltrank zu Beginn voll
	player:SetAttribute("Mana", player:GetAttribute("W_Mana") or Einstellungen.StartMana) -- Mana voll

	-- In die Arena bringen, an den vorderen Rand
	figur:PivotTo(CFrame.new(arenaMitte(nummer) + Vector3.new(0, 4, 35)))
	task.spawn(levelAblauf, player, lauf)
end

---------------------------------------------------------------------
-- PORTALE BAUEN
---------------------------------------------------------------------

local letzteWarnung = {} -- damit die "Gesperrt"-Meldung nicht dauernd kommt

for nummer, levelWerte in Einstellungen.Level do
	local boden = portalPosition(nummer)
	local portalFarbe = levelWerte.PortalFarbe or levelWerte.MonsterFarbe

	-- Das Portal ist ein Steintor (Model) mit einer leuchtenden Scheibe ("Tor") in der Mitte.
	-- Die Scheibe ist der Auslöser: Wer sie berührt, wird ins Level gebracht.
	-- Die Animation (kreisende Runen, Pulsieren) macht Lobby.client.luau.
	local modell = Instance.new("Model")
	modell.Name = "Portal" .. nummer
	local titel = "Level " .. nummer .. ": " .. levelWerte.Name
	modell:SetAttribute("LevelNummer", nummer)
	modell:SetAttribute("Titel", titel) -- die Oberfläche braucht den Text für "gesperrt/offen"

	local stein = Color3.fromRGB(70, 66, 64)
	block({ Name = "Sockel", Size = Vector3.new(14, 1, 5), Position = boden + Vector3.new(0, 0.5, 0), Color = stein, Material = Enum.Material.Slate }, modell)
	block({ Name = "SaeuleL", Size = Vector3.new(2, 12, 2), Position = boden + Vector3.new(-5.5, 7, 0), Color = stein, Material = Enum.Material.Rock }, modell)
	block({ Name = "SaeuleR", Size = Vector3.new(2, 12, 2), Position = boden + Vector3.new(5.5, 7, 0), Color = stein, Material = Enum.Material.Rock }, modell)
	local sturz = block({ Name = "Sturz", Size = Vector3.new(14, 2, 2.4), Position = boden + Vector3.new(0, 14, 0), Color = stein, Material = Enum.Material.Rock }, modell)

	local mitteTor = boden + Vector3.new(0, 7, 0)
	modell:SetAttribute("Mitte", mitteTor)
	-- Zylinder liegt auf der Seite (Achse = X). Um 90° um Y drehen, damit die runde Seite nach vorne zeigt.
	local portal = block({
		Name = "Tor",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 9, 9),
		CFrame = CFrame.new(mitteTor) * CFrame.Angles(0, math.rad(90), 0),
		Color = portalFarbe,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		CanCollide = false, -- man läuft hindurch
	}, modell)

	-- Wirbelnde Lichtteilchen in der Scheibe
	local wirbel = Instance.new("ParticleEmitter")
	wirbel.Name = "Wirbel"
	wirbel.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	wirbel.Color = ColorSequence.new(portalFarbe, Color3.new(1, 1, 1))
	wirbel.LightEmission = 1
	wirbel.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	wirbel.Lifetime = NumberRange.new(1, 1.6)
	wirbel.Rate = 40
	wirbel.Speed = NumberRange.new(1, 2)
	wirbel.RotSpeed = NumberRange.new(-90, 90)
	wirbel.SpreadAngle = Vector2.new(180, 180)
	wirbel.Parent = portal

	local licht = Instance.new("PointLight")
	licht.Name = "Licht"
	licht.Color = portalFarbe
	licht.Range = 20
	licht.Brightness = 3
	licht.Parent = portal

	-- 8 Runen-Steine, die um das Tor kreisen (gedreht werden sie auf dem Spieler-Gerät)
	for i = 1, 8 do
		local winkel = (i / 8) * math.pi * 2
		local rune = block({
			Name = "Rune",
			Size = Vector3.new(0.6, 0.6, 0.3),
			Position = mitteTor + Vector3.new(math.cos(winkel) * 5, math.sin(winkel) * 5, 0),
			Color = portalFarbe,
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, modell)
		rune:SetAttribute("Winkel", winkel)
	end

	schild(sturz, titel, 3)
	modell.Parent = portale

	portal.Touched:Connect(function(teil)
		local player = Players:GetPlayerFromCharacter(teil.Parent)
		if not player or laeufe[player] then
			return
		end
		local humanoid = teil.Parent:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end

		if (player:GetAttribute("Freigeschaltet") or 1) < nummer then
			if os.clock() - (letzteWarnung[player] or 0) > 2 then
				letzteWarnung[player] = os.clock()
				nachricht:FireClient(player, "Gesperrt! Schaffe zuerst Level " .. (nummer - 1))
			end
			return
		end

		levelStarten(player, nummer)
	end)
end

---------------------------------------------------------------------
-- STERBEN UND VERLASSEN
---------------------------------------------------------------------

local function spielerVorbereiten(player)
	player:SetAttribute("ImLevel", false)
	player.CharacterAdded:Connect(function(figur)
		local humanoid = figur:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			if laeufe[player] then
				nachricht:FireClient(player, "Besiegt! Dein Gold bleibt.\nKauf Upgrades und versuch es nochmal!")
				laufBeenden(player)
			end
		end)
	end)
end

Players.PlayerAdded:Connect(spielerVorbereiten)
for _, player in Players:GetPlayers() do
	spielerVorbereiten(player)
end

Players.PlayerRemoving:Connect(function(player)
	laufBeenden(player)
	letzteWarnung[player] = nil
end)
