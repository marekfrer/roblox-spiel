-- Gebiete.server.luau
-- Baut beim Spielstart die Lobby-Portale und alle Gebiete, und steuert die LÄUFE:
--   * Portal in der Lobby betreten → am Anfang des Gebiets erscheinen
--   * den Weg entlang gehen: Gegnerlager erwachen, wenn du näher kommst
--   * Kontrollpunkte merken sich deinen Fortschritt (nach dem Tod geht es dort weiter)
--   * Boss-Arena betreten → das Nebeltor schließt sich, der Boss erscheint
--   * Boss besiegt → Bonus-Gold, nächstes Gebiet frei, Portal zurück in die Lobby
--   * Taste T (Stadtportal) → jederzeit zurück in die Lobby (der Lauf endet)
-- Gold, Beute und Erfahrung bleiben immer erhalten.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Bauhelfer = require(script.Parent.Bauhelfer)
local Bosse = require(script.Parent.Bosse)
local Charakter = require(script.Parent.Charakter)
local GebietBau = require(script.Parent.GebietBau)
local MonsterBauer = require(script.Parent.MonsterBauer)

local nachricht = ReplicatedStorage.Remotes.Nachricht
local block = Bauhelfer.block

Players.RespawnTime = 3

local LOBBY_BODEN = 0.5
local LOBBY_START = Vector3.new(0, LOBBY_BODEN, 20)

---------------------------------------------------------------------
-- LOBBY: Startpunkt und Portale
---------------------------------------------------------------------
local lobby = Instance.new("Folder")
lobby.Name = "Lobby"
lobby.Parent = workspace

local startpunkt = Instance.new("SpawnLocation")
startpunkt.Name = "LobbyStart"
startpunkt.Anchored = true
startpunkt.Size = Vector3.new(8, 1, 8)
startpunkt.Position = LOBBY_START + Vector3.new(0, 0.5, 0)
startpunkt.Color = Color3.fromRGB(60, 58, 62)
startpunkt.Material = Enum.Material.Slate
startpunkt.Duration = 0
startpunkt.Parent = lobby

local portale = Instance.new("Folder")
portale.Name = "Portale"
portale.Parent = lobby

local function portalPosition(nummer)
	local anzahl = #Einstellungen.Level
	return Vector3.new((nummer - (anzahl + 1) / 2) * 16, LOBBY_BODEN, -33)
end

---------------------------------------------------------------------
-- GEBIETE BAUEN
---------------------------------------------------------------------
local gebiete = {}
for nummer, L in Einstellungen.Level do
	gebiete[nummer] = GebietBau.bauen(nummer, L)
end

---------------------------------------------------------------------
-- LÄUFE
---------------------------------------------------------------------
local laeufe = {} -- laeufe[player] = { nummer, aktiv, ordner, lager = { {pos, erwacht} }, kontrollpunkt, boss, torZu }

local function zurLobby(player)
	local figur = player.Character
	if figur then
		figur:PivotTo(CFrame.new(LOBBY_START + Vector3.new(0, 4, 0)))
	end
end

local function torSetzen(gebiet, zu)
	for _, teil in gebiet.arena.tor do
		teil.CanCollide = zu
		teil.Transparency = if zu then 0.35 else 1
	end
end

local function laufBeenden(player)
	local lauf = laeufe[player]
	if not lauf then
		return
	end
	laeufe[player] = nil
	lauf.aktiv = false
	lauf.ordner:Destroy()
	torSetzen(gebiete[lauf.nummer], false)
	for _, k in gebiete[lauf.nummer].kontrollpunkte do
		k.rune.Color = Color3.fromRGB(80, 80, 90)
	end
	player:SetAttribute("ImLevel", false)
	player:SetAttribute("Gebiet", 0)
	player:SetAttribute("Checkpoint", nil)
end

-- Monster eines Laufs zählen
local function monsterImLauf(lauf)
	local anzahl = 0
	for _, m in CollectionService:GetTagged("Monster") do
		if m:IsDescendantOf(lauf.ordner) then
			anzahl += 1
		end
	end
	return anzahl
end

-- Würfelt eine Monster-Art aus der Liste des Gebiets (nach Anteilen)
local function artWuerfeln(L)
	local summe = 0
	for _, m in L.Monster do
		summe += m.Anteil or 1
	end
	local wurf = math.random() * summe
	for _, m in L.Monster do
		wurf -= m.Anteil or 1
		if wurf <= 0 then
			return m
		end
	end
	return L.Monster[1]
end

local function monsterDef(L, m)
	return {
		Name = m.Name, Rolle = m.Rolle, Farbe = m.Farbe, Augen = m.Augen,
		Leben = math.floor(L.MonsterLeben * (m.LebenFaktor or 1)),
		Schaden = L.MonsterSchaden * (m.SchadenFaktor or 1),
		Tempo = m.Tempo or L.MonsterTempo,
		Element = m.Element or "Koerper",
		Stufe = L.Stufe, Gold = L.GoldProMonster,
		Res = table.clone(L.Widerstand or {}),
		Staerkt = m.Staerkt,
	}
end

-- Ein Gegnerlager erwacht: eine Gruppe Monster erscheint
local function lagerErwecken(lauf, pos)
	local L = Einstellungen.Level[lauf.nummer]
	local anzahl = math.random(L.PackGroesse[1], L.PackGroesse[2])
	local extra = (L.Stufe - 1) * Einstellungen.EliteBonusProLevel
	-- Manche Lager haben einen seltenen Anführer
	local anfuehrer = math.random() < Einstellungen.SeltenChance * 3 + extra
	for i = 1, anzahl do
		if not lauf.aktiv then
			return
		end
		local def = monsterDef(L, artWuerfeln(L))
		if anfuehrer and i == 1 then
			def = MonsterBauer.eliteMachen(monsterDef(L, L.Monster[1]), 3)
		elseif math.random() < Einstellungen.MagischChance + extra then
			def = MonsterBauer.eliteMachen(def, 2)
		end
		local winkel = math.random() * math.pi * 2
		local p = pos + Vector3.new(math.cos(winkel), 0, math.sin(winkel)) * math.random(2, 7)
		MonsterBauer.erstellen(p, def, lauf.ordner)
		task.wait(0.15)
	end
end

local function bossStarten(player, lauf)
	local gebiet = gebiete[lauf.nummer]
	local L = Einstellungen.Level[lauf.nummer]
	lauf.boss = true
	torSetzen(gebiet, true)
	nachricht:FireClient(player, L.Boss.Name)
	task.wait(1.5)
	if not lauf.aktiv then
		return
	end
	local def = {
		Name = L.Boss.Name, Rolle = "Stuermer", Farbe = L.Boss.Farbe, Augen = L.Boss.Augen,
		Leben = L.MonsterLeben * Einstellungen.BossLebenFaktor,
		Schaden = L.MonsterSchaden * Einstellungen.BossSchadenFaktor,
		Tempo = L.MonsterTempo - 1, Groesse = Einstellungen.BossGroesse,
		Element = L.Boss.Element or "Koerper", Stufe = L.Stufe,
		Gold = L.GoldProMonster * Einstellungen.BossGoldFaktor,
		Res = table.clone(L.Widerstand or {}),
		Boss = true, BeuteChance = 1, MindestSeltenheit = 3, Anzahl = 3, ErfahrungFaktor = 3,
		Angriffe = L.Boss.Angriffe,
	}
	local arena = gebiet.arena
	local pos = arena.mitte - arena.eingang * (arena.radius * 0.5)
	local boss = MonsterBauer.erstellen(pos, def, lauf.ordner)
	lauf.bossModell = boss
	Bosse.steuern(boss, def, { mitte = arena.mitte, radius = arena.radius, ordner = lauf.ordner, spieler = player })

	boss:FindFirstChildOfClass("Humanoid").Died:Connect(function()
		if not lauf.aktiv then
			return
		end
		lauf.geschafft = true
		Charakter.goldGeben(player, L.BonusGold)
		local text = L.Name .. " geschafft!  +" .. L.BonusGold .. " Gold"
		local freigeschaltet = player:GetAttribute("Freigeschaltet") or 1
		local naechstes = Einstellungen.Level[lauf.nummer + 1]
		if naechstes and freigeschaltet <= lauf.nummer then
			player:SetAttribute("Freigeschaltet", lauf.nummer + 1)
			text ..= "\nNeues Gebiet offen: " .. naechstes.Name
		end
		nachricht:FireClient(player, text)
		torSetzen(gebiet, false)
		-- Portal zurück in die Lobby in der Mitte der Arena
		local portal = block({
			Name = "Heimportal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 8, 8),
			CFrame = CFrame.new(arena.mitte + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false,
		}, lauf.ordner)
		Bauhelfer.schild(portal, "Zurück zur Lobby", 6)
		portal.Touched:Connect(function(teil)
			if Players:GetPlayerFromCharacter(teil.Parent) == player and laeufe[player] == lauf then
				laufBeenden(player)
				zurLobby(player)
			end
		end)
	end)
end

-- Boss zurücksetzen (wenn der Spieler stirbt)
local function bossZuruecksetzen(lauf)
	if not lauf.boss or lauf.geschafft then
		return
	end
	lauf.boss = false
	local gebiet = gebiete[lauf.nummer]
	for _, m in CollectionService:GetTagged("Monster") do
		local w = m:FindFirstChild("HumanoidRootPart")
		if m:IsDescendantOf(lauf.ordner) and w and (w.Position - gebiet.arena.mitte).Magnitude < gebiet.arena.radius + 5 then
			m:Destroy()
		end
	end
	for _, ding in lauf.ordner:GetChildren() do
		if ding:IsA("BasePart") and ding.Name:sub(1, 8) == "Flaeche_" then
			ding:Destroy()
		end
	end
	torSetzen(gebiet, false)
end

-- Ablauf: prüft immer wieder, ob Lager erwachen, Kontrollpunkte erreicht sind, die Arena betreten wird
local function laufSteuern(player, lauf)
	local gebiet = gebiete[lauf.nummer]
	while lauf.aktiv do
		task.wait(0.3)
		local figur = player.Character
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
		local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
		if wurzel and humanoid and humanoid.Health > 0 then
			local p = wurzel.Position
			for _, lager in lauf.lager do
				if not lager.erwacht and (lager.pos - p).Magnitude < Einstellungen.PackAktivierung
					and monsterImLauf(lauf) < Einstellungen.MaxAktiveMonster then
					lager.erwacht = true
					task.spawn(lagerErwecken, lauf, lager.pos)
				end
			end
			for i, k in gebiet.kontrollpunkte do
				if lauf.kontrollpunktNr < i and (k.zone.Position - p).Magnitude < 9 then
					lauf.kontrollpunktNr = i
					lauf.kontrollpunkt = k.position
					k.rune.Color = Color3.fromRGB(120, 220, 255)
					player:SetAttribute("Checkpoint", k.position)
					-- Kontrollpunkte füllen Tränke auf
					for art, t in Einstellungen.Traenke do
						player:SetAttribute("Trank" .. art, t.Max)
					end
					nachricht:FireClient(player, "Kontrollpunkt erreicht\nTränke aufgefüllt")
				end
			end
			if not lauf.boss and not lauf.geschafft then
				local d = (p - gebiet.arena.mitte) * Vector3.new(1, 0, 1)
				if d.Magnitude < gebiet.arena.radius - 8 then
					task.spawn(bossStarten, player, lauf)
				end
			end
		end
	end
end

local function levelStarten(player, nummer)
	local figur = player.Character
	if not figur or not figur:FindFirstChild("HumanoidRootPart") then
		return
	end
	local gebiet = gebiete[nummer]
	local ordner = Instance.new("Folder")
	ordner.Name = "Lauf_" .. player.Name
	ordner.Parent = workspace
	local lauf = {
		nummer = nummer, aktiv = true, ordner = ordner, lager = {},
		kontrollpunkt = gebiet.start, kontrollpunktNr = 0, boss = false, geschafft = false,
	}
	for _, pos in gebiet.lager do
		table.insert(lauf.lager, { pos = pos, erwacht = false })
	end
	laeufe[player] = lauf
	player:SetAttribute("ImLevel", true)
	player:SetAttribute("Gebiet", nummer)
	for art, t in Einstellungen.Traenke do
		player:SetAttribute("Trank" .. art, t.Max)
	end
	player:SetAttribute("Mana", player:GetAttribute("W_Mana") or Einstellungen.StartMana)
	figur:PivotTo(CFrame.lookAt(gebiet.start, gebiet.start + gebiet.startRichtung))
	nachricht:FireClient(player, Einstellungen.Level[nummer].Name .. "\nGebietsstufe " .. Einstellungen.Level[nummer].Stufe)
	task.spawn(laufSteuern, player, lauf)
end

---------------------------------------------------------------------
-- PORTALE BAUEN (Steintore, die Animation macht Lobby.client.luau)
---------------------------------------------------------------------
local letzteWarnung = {}

for nummer, L in Einstellungen.Level do
	local boden = portalPosition(nummer)
	local portalFarbe = L.PortalFarbe
	local modell = Instance.new("Model")
	modell.Name = "Portal" .. nummer
	local titel = L.Name .. " (Stufe " .. L.Stufe .. ")"
	modell:SetAttribute("LevelNummer", nummer)
	modell:SetAttribute("Titel", titel)

	local stein = Color3.fromRGB(70, 66, 64)
	block({ Name = "Sockel", Size = Vector3.new(13, 1, 5), Position = boden + Vector3.new(0, 0.5, 0), Color = stein, Material = Enum.Material.Slate }, modell)
	block({ Name = "SaeuleL", Size = Vector3.new(2, 12, 2), Position = boden + Vector3.new(-5, 7, 0), Color = stein, Material = Enum.Material.Rock }, modell)
	block({ Name = "SaeuleR", Size = Vector3.new(2, 12, 2), Position = boden + Vector3.new(5, 7, 0), Color = stein, Material = Enum.Material.Rock }, modell)
	local sturz = block({ Name = "Sturz", Size = Vector3.new(13, 2, 2.4), Position = boden + Vector3.new(0, 14, 0), Color = stein, Material = Enum.Material.Rock }, modell)

	local mitteTor = boden + Vector3.new(0, 7, 0)
	modell:SetAttribute("Mitte", mitteTor)
	local portal = block({
		Name = "Tor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 8, 8),
		CFrame = CFrame.new(mitteTor) * CFrame.Angles(0, math.rad(90), 0),
		Color = portalFarbe, Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false,
	}, modell)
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
	for i = 1, 8 do
		local winkel = (i / 8) * math.pi * 2
		local rune = block({
			Name = "Rune", Size = Vector3.new(0.6, 0.6, 0.3),
			Position = mitteTor + Vector3.new(math.cos(winkel) * 4.6, math.sin(winkel) * 4.6, 0),
			Color = portalFarbe, Material = Enum.Material.Neon, CanCollide = false,
		}, modell)
		rune:SetAttribute("Winkel", winkel)
	end
	Bauhelfer.schild(sturz, titel, 3)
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
				nachricht:FireClient(player, "Gesperrt! Besiege zuerst den Boss von " .. Einstellungen.Level[nummer - 1].Name)
			end
			return
		end
		levelStarten(player, nummer)
	end)
end

---------------------------------------------------------------------
-- STADTPORTAL (Taste T): zurück in die Lobby
---------------------------------------------------------------------
ReplicatedStorage.Remotes.ZurStadt.OnServerEvent:Connect(function(player)
	if laeufe[player] then
		laufBeenden(player)
		zurLobby(player)
		nachricht:FireClient(player, "Zurück in der Lobby")
	end
end)

---------------------------------------------------------------------
-- STERBEN UND VERLASSEN
---------------------------------------------------------------------
local function spielerVorbereiten(player)
	player:SetAttribute("ImLevel", false)
	player:SetAttribute("Gebiet", 0)
	player.CharacterAdded:Connect(function(figur)
		local humanoid = figur:WaitForChild("Humanoid")
		-- Nach dem Tod im Gebiet: am letzten Kontrollpunkt weiter
		local lauf = laeufe[player]
		if lauf and lauf.aktiv then
			task.defer(function()
				local wurzel = figur:WaitForChild("HumanoidRootPart", 5)
				if wurzel and laeufe[player] == lauf then
					figur:PivotTo(CFrame.new(lauf.kontrollpunkt))
				end
			end)
		end
		humanoid.Died:Connect(function()
			local l = laeufe[player]
			if l then
				nachricht:FireClient(player, "Besiegt!\nDu kehrst zum letzten Kontrollpunkt zurück.")
				bossZuruecksetzen(l)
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
