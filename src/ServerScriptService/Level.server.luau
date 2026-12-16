-- Level.server.luau
-- Baut beim Spielstart die Welt und steuert die Level:
--   * LOBBY auf der grünen Wiese: Startpunkt, Schild und ein Portal pro Level
--   * ARENEN für jedes Level, weit weg von der Lobby
--   * LÄUFE: Portal betreten → in die Arena, 3 Wellen Monster besiegen →
--     Bonus-Gold, nächstes Level frei, zurück in die Lobby.
--     Wer stirbt, landet wieder in der Lobby. Das Gold bleibt!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local MonsterBauer = require(script.Parent.MonsterBauer)

local nachricht = ReplicatedStorage.Remotes.Nachricht -- Text in der Bildschirmmitte zeigen

-- Oberkante der Wiese (dort steht man in der Lobby)
local LOBBY_BODEN = 0.5
local LOBBY_START = Vector3.new(0, LOBBY_BODEN, 15)

---------------------------------------------------------------------
-- HILFSFUNKTIONEN ZUM BAUEN
---------------------------------------------------------------------

-- Baut einen festgeklebten Block. eigenschaften = Tabelle wie { Size = ..., Color = ... }
local function block(eigenschaften, eltern)
	local teil = Instance.new("Part")
	teil.Anchored = true
	teil.TopSurface = Enum.SurfaceType.Smooth
	teil.BottomSurface = Enum.SurfaceType.Smooth
	for name, wert in eigenschaften do
		teil[name] = wert
	end
	teil.Parent = eltern
	return teil
end

-- Hängt ein Schild mit Text über ein Teil (immer zur Kamera gedreht)
local function schild(teil, text, hoehe)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Schild"
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = Vector3.new(0, hoehe, 0)
	gui.MaxDistance = 120
	gui.Parent = teil

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	return gui
end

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
startpunkt.Color = Color3.fromRGB(240, 240, 240)
startpunkt.Material = Enum.Material.SmoothPlastic
startpunkt.Duration = 0 -- kein Schutzschild nach dem Erscheinen
startpunkt.Parent = lobby

-- Großes Schild mitten in der Lobby
local schildPfosten = block({
	Name = "LobbySchild",
	Size = Vector3.new(1, 6, 1),
	Position = Vector3.new(0, LOBBY_BODEN + 3, -9),
	Color = Color3.fromRGB(120, 80, 40),
	Material = Enum.Material.Wood,
}, lobby)
schild(schildPfosten, "LOBBY\nShop links · Portale vorne", 5)

-- Ein Portal pro Level, nebeneinander vor dem Startpunkt
local portale = Instance.new("Folder")
portale.Name = "Portale"
portale.Parent = lobby

local function portalPosition(nummer)
	local anzahl = #Einstellungen.Level
	local x = (nummer - (anzahl + 1) / 2) * 20 -- gleichmäßig verteilt, Mitte bei x = 0
	return Vector3.new(x, LOBBY_BODEN, -20)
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

-- Level 1: Wiesenland, offen und hell
arenaBauen(1, {
	bodenFarbe = Color3.fromRGB(90, 170, 70),
	bodenMaterial = Enum.Material.Grass,
	wandFarbe = Color3.fromRGB(140, 100, 60),
	wandMaterial = Enum.Material.WoodPlanks,
	wandHoehe = 8,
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

-- Stellt eine Welle Monster an zufällige Stellen in der hinteren Hälfte der Arena
local function welleStarten(lauf, levelWerte, welle)
	local anzahl = levelWerte.MonsterProWelle + (welle - 1)
	local mitte = arenaMitte(lauf.level)
	for _ = 1, anzahl do
		if not lauf.aktiv then
			return
		end
		local position = mitte + Vector3.new(math.random(-35, 35), 0, math.random(-38, -10))
		MonsterBauer.erstellen(position, levelWerte, lauf.ordner)
		task.wait(0.3) -- nicht alle auf einmal, sieht schöner aus
	end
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

		if welle < wellen then
			nachricht:FireClient(player, "Welle geschafft!")
			task.wait(Einstellungen.PauseZwischenWellen)
		end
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

	local portal = block({
		Name = "Portal" .. nummer,
		Size = Vector3.new(8, 10, 1),
		Position = boden + Vector3.new(0, 5, 0),
		Color = levelWerte.MonsterFarbe,
		Material = Enum.Material.Neon,
		Transparency = 0.3,
		CanCollide = false, -- man läuft hindurch
	}, portale)
	portal:SetAttribute("LevelNummer", nummer)
	local titel = "Level " .. nummer .. ": " .. levelWerte.Name
	portal:SetAttribute("Titel", titel) -- die Oberfläche braucht den Text für "gesperrt/offen"
	schild(portal, titel, 7)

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
