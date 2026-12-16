-- Gebiete.server.luau
-- Baut beim Spielstart die Lobby-Portale und alle Gebiete, und steuert die LÄUFE:
--   * Portal in der Stadt betreten → im Vorhof des Gebiets erscheinen
--   * RÄUME: Wer einen Raum betritt, dem schließt sich das Fallgitter hinter ihm. Die Gegner
--     kommen in WELLEN aus roten Rissen. Letzte Welle besiegt → beide Gitter gehen hoch,
--     es gibt eine Belohnung, die Tränke füllen sich, und der Raum wird zum Kontrollpunkt.
--   * Vorraum mit Brunnen (füllt die Tränke einmal auf), dann der BOSSRAUM:
--     betreten → Gitter zu, der Boss erscheint
--   * Boss besiegt → Bonus-Gold, nächstes Gebiet frei, Portal zurück in die Stadt
--   * Tod → zurück zum letzten geschafften Raum, der angefangene Raum setzt sich zurück
--   * Taste T (Stadtportal) → jederzeit zurück in die Stadt (der Lauf endet)
--   * Weltkarte (Taste N, Remote "Reisen") → direkt zu jedem freigeschalteten Gebiet reisen
-- Gold, Beute und Erfahrung bleiben immer erhalten.
-- Für die Anzeige oben rechts (Raumleiste.client.luau) setzt der Server Attribute am Spieler:
--   RaeumeGesamt, RaeumeGeschafft, RaumStatus ("Bereit", "Kampf", "Boss", "Geschafft"),
--   Welle, WellenGesamt, Gegner

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Bauhelfer = require(script.Parent.Bauhelfer)
local Beute = require(script.Parent.Beute)
local Bosse = require(script.Parent.Bosse)
local Charakter = require(script.Parent.Charakter)
local Effekte = require(script.Parent.Effekte)
local GebietBau = require(script.Parent.GebietBau)
local MonsterBauer = require(script.Parent.MonsterBauer)

local nachricht = ReplicatedStorage.Remotes.Nachricht
local block = Bauhelfer.block
local R = Einstellungen.Raeume

Players.RespawnTime = 3

local LOBBY_BODEN = 0.5
local LOBBY_START = Vector3.new(0, LOBBY_BODEN, 40)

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
startpunkt.Color = Color3.fromRGB(190, 150, 70)
startpunkt.Material = Enum.Material.Marble
startpunkt.Duration = 0
startpunkt.Parent = lobby

local portale = Instance.new("Folder")
portale.Name = "Portale"
portale.Parent = lobby

-- Die Portale stehen nebeneinander in der Portalhalle im Norden der Stadt (gleiche Formel in LobbyDeko)
local function portalPosition(nummer)
	local anzahl = #Einstellungen.Level
	return Vector3.new((nummer - (anzahl + 1) / 2) * 20, LOBBY_BODEN, -54)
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
-- laeufe[player] = { nummer, aktiv, ordner, raumNr (geschaffte Räume), kampf, kontrollpunkt,
--                    kontrollpunktNr, brunnen, boss, geschafft }
local laeufe = {}

local LAUF_ATTRIBUTE = { "RaeumeGesamt", "RaeumeGeschafft", "RaumStatus", "Welle", "WellenGesamt", "Gegner", "Checkpoint" }

local function zurLobby(player)
	local figur = player.Character
	if figur then
		figur:PivotTo(CFrame.new(LOBBY_START + Vector3.new(0, 4, 0)))
	end
end

local function traenkeAuffuellen(player)
	for art, t in Einstellungen.Traenke do
		player:SetAttribute("Trank" .. art, t.Max)
	end
end

local function laufBeenden(player)
	local lauf = laeufe[player]
	if not lauf then
		return
	end
	laeufe[player] = nil
	lauf.aktiv = false
	lauf.kampf = nil
	lauf.ordner:Destroy()
	GebietBau.zuruecksetzen(gebiete[lauf.nummer])
	player:SetAttribute("ImLevel", false)
	player:SetAttribute("Gebiet", 0)
	for _, name in LAUF_ATTRIBUTE do
		player:SetAttribute(name, nil)
	end
end

-- Alle lebenden Monster in einem Ordner (auch die, die ein Rufer herbeigeholt hat)
local function lebendeMonster(ordner)
	local liste = {}
	for _, m in CollectionService:GetTagged("Monster") do
		if m:IsDescendantOf(ordner) then
			local humanoid = m:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				table.insert(liste, m)
			end
		end
	end
	return liste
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

---------------------------------------------------------------------
-- WELLEN IN EINEM RAUM
---------------------------------------------------------------------
-- Eine Welle: Monster brechen nacheinander aus roten Rissen am Raumrand hervor.
-- Erst erscheint ein roter Warnkreis, kurz danach das Monster. So sieht man, woher sie kommen.
local function welleStarten(lauf, raum, kampf, welle, wellen)
	local L = Einstellungen.Level[lauf.nummer]
	local gebiet = gebiete[lauf.nummer]
	local anzahl = math.random(L.WellenGroesse[1], L.WellenGroesse[2])
		+ (welle - 1) * R.MehrProWelle + (raum.nummer - 1) * R.MehrProRaum
	anzahl = math.min(anzahl, Einstellungen.MaxAktiveMonster)
	local extra = (L.Stufe - 1) * Einstellungen.EliteBonusProLevel
	-- Die letzte Welle führt oft ein seltener Anführer an (im letzten Raum immer)
	local anfuehrer = welle == wellen and (raum.nummer == #gebiet.raeume or math.random() < R.AnfuehrerChance)

	-- Risse mischen, damit die Monster von verschiedenen Seiten kommen
	local risse = table.clone(raum.spawns)
	for i = #risse, 2, -1 do
		local j = math.random(1, i)
		risse[i], risse[j] = risse[j], risse[i]
	end
	local gruppe = math.max(1, math.ceil(anzahl / 3)) -- je ein Riss für ungefähr 3 Monster

	for i = 1, anzahl do
		local def = monsterDef(L, artWuerfeln(L))
		if anfuehrer and i == 1 then
			def = MonsterBauer.eliteMachen(monsterDef(L, L.Monster[1]), 3)
		elseif math.random() < Einstellungen.MagischChance + extra then
			def = MonsterBauer.eliteMachen(def, 2)
		end
		local riss = risse[((i - 1) % gruppe) % #risse + 1]
		local pos = riss + Vector3.new(math.random(-25, 25) / 10, 0, math.random(-25, 25) / 10)
		kampf.ausstehend += 1
		task.delay((i - 1) * 0.15, function()
			Effekte.warnung(CFrame.new(pos), "Kreis", 2.2, R.SpawnWarnung)
			task.wait(R.SpawnWarnung)
			if lauf.aktiv and lauf.kampf == kampf then
				MonsterBauer.erstellen(pos, def, kampf.ordner)
			end
			kampf.ausstehend -= 1
		end)
	end
end

-- Der ganze Kampf in einem Raum: Tor zu, alle Wellen, Tor auf, Belohnung
local function raumKampf(player, lauf, raum)
	local L = Einstellungen.Level[lauf.nummer]
	local gebiet = gebiete[lauf.nummer]
	local kampf = { raum = raum, ausstehend = 0, ordner = Instance.new("Folder") }
	kampf.ordner.Name = "Raum" .. raum.nummer
	kampf.ordner.Parent = lauf.ordner
	lauf.kampf = kampf
	local function laeuft()
		return lauf.aktiv and lauf.kampf == kampf
	end

	GebietBau.torSetzen(raum.eingangTor, true)
	GebietBau.runenSetzen(raum.runen, "Kampf")
	local wellen = L.Wellen or 2
	player:SetAttribute("RaumStatus", "Kampf")
	player:SetAttribute("WellenGesamt", wellen)

	for welle = 1, wellen do
		player:SetAttribute("Welle", welle)
		nachricht:FireClient(player, if welle == wellen then "Letzte Welle!" else "Welle " .. welle .. " von " .. wellen)
		welleStarten(lauf, raum, kampf, welle, wellen)
		local beginn = os.clock()
		task.wait(R.SpawnWarnung + 0.3)
		while laeuft() do
			local lebend = lebendeMonster(kampf.ordner)
			player:SetAttribute("Gegner", #lebend + kampf.ausstehend)
			if #lebend == 0 and kampf.ausstehend <= 0 then
				break
			end
			-- Ausreißer (aus dem Raum geschoben oder gefallen) zurück an einen Riss holen
			for _, m in lebend do
				local wurzel = m:FindFirstChild("HumanoidRootPart")
				if wurzel and not GebietBau.imRaum(raum, wurzel.Position, 0) then
					m:PivotTo(CFrame.new(raum.spawns[math.random(1, #raum.spawns)] + Vector3.new(0, 3, 0)))
				end
			end
			-- Notbremse: Eine Welle dauert nie ewig (z. B. wenn ein Monster irgendwo feststeckt)
			if os.clock() - beginn > R.WellenZeitlimit then
				for _, m in lebend do
					m:Destroy()
				end
			end
			task.wait(0.3)
		end
		if not laeuft() then
			return
		end
		if welle < wellen then
			task.wait(R.WellenPause)
		end
	end
	if not laeuft() then
		return
	end

	-- RAUM GESCHAFFT
	lauf.kampf = nil
	lauf.raumNr = raum.nummer
	lauf.kontrollpunkt = raum.kontrollpunkt
	lauf.kontrollpunktNr = raum.nummer
	GebietBau.torSetzen(raum.eingangTor, false)
	GebietBau.torSetzen(raum.ausgangTor, false)
	GebietBau.runenSetzen(raum.runen, "Frei")
	player:SetAttribute("RaeumeGeschafft", raum.nummer)
	player:SetAttribute("RaumStatus", "Bereit")
	player:SetAttribute("Welle", 0)
	player:SetAttribute("Gegner", 0)
	player:SetAttribute("Checkpoint", raum.nummer)
	traenkeAuffuellen(player)
	Effekte.ring(raum.mitte + Vector3.new(0, 0.5, 0), 12, Color3.fromRGB(255, 200, 90))
	-- Belohnung in der Raummitte: Gold und mindestens ein magisches Item
	Beute.monsterBeute(raum.mitte + Vector3.new(0, 1, 0), player, {
		Gold = L.GoldProMonster * R.BelohnungGoldFaktor, Stufe = L.Stufe,
		BeuteChance = 1, Anzahl = R.BelohnungItems, MindestSeltenheit = 2,
	})
	local letzter = raum.nummer == #gebiet.raeume
	nachricht:FireClient(player, if letzter
		then "Alle Räume gesäubert!\nDer Weg zum Boss ist frei"
		else "Raum " .. raum.nummer .. " gesäubert!\nDas Tor öffnet sich")
end

-- Spieler gestorben: Der angefangene Raum setzt sich zurück (Monster weg, Eingang wieder offen)
local function raumZuruecksetzen(player, lauf)
	local kampf = lauf.kampf
	if not kampf then
		return
	end
	lauf.kampf = nil
	kampf.ordner:Destroy()
	GebietBau.torSetzen(kampf.raum.eingangTor, false)
	GebietBau.runenSetzen(kampf.raum.runen, "Ruhe")
	player:SetAttribute("RaumStatus", "Bereit")
	player:SetAttribute("Welle", 0)
	player:SetAttribute("Gegner", 0)
end

---------------------------------------------------------------------
-- BOSS
---------------------------------------------------------------------
local function bossStarten(player, lauf)
	local gebiet = gebiete[lauf.nummer]
	local L = Einstellungen.Level[lauf.nummer]
	lauf.boss = true
	GebietBau.torSetzen(gebiet.arena.tor, true)
	GebietBau.runenSetzen(gebiet.arena.runen, "Kampf")
	player:SetAttribute("RaumStatus", "Boss")
	nachricht:FireClient(player, L.Boss.Name)
	task.wait(1.5)
	if not lauf.aktiv or not lauf.boss then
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
		if freigeschaltet <= lauf.nummer then
			-- Auch nach dem letzten Gebiet hochzählen: So weiß die Weltkarte, dass dieser Boss besiegt ist
			player:SetAttribute("Freigeschaltet", lauf.nummer + 1)
			if naechstes then
				text ..= "\nNeues Gebiet offen: " .. naechstes.Name
			end
		end
		nachricht:FireClient(player, text)
		player:SetAttribute("RaumStatus", "Geschafft")
		GebietBau.torSetzen(arena.tor, false)
		GebietBau.runenSetzen(arena.runen, "Frei")
		-- Portal zurück in die Stadt in der Mitte des Bossraums
		local portal = block({
			Name = "Heimportal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 8, 8),
			CFrame = CFrame.new(arena.mitte + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false,
		}, lauf.ordner)
		Bauhelfer.schild(portal, "Zurück in die Stadt", 6)
		portal.Touched:Connect(function(teil)
			if Players:GetPlayerFromCharacter(teil.Parent) == player and laeufe[player] == lauf then
				laufBeenden(player)
				zurLobby(player)
			end
		end)
	end)
end

-- Boss zurücksetzen (wenn der Spieler stirbt)
local function bossZuruecksetzen(player, lauf)
	if not lauf.boss or lauf.geschafft then
		return
	end
	lauf.boss = false
	local gebiet = gebiete[lauf.nummer]
	for _, m in CollectionService:GetTagged("Monster") do
		local w = m:FindFirstChild("HumanoidRootPart")
		if m:IsDescendantOf(lauf.ordner) and w and (w.Position - gebiet.arena.mitte).Magnitude < gebiet.arena.radius + 8 then
			m:Destroy()
		end
	end
	for _, ding in lauf.ordner:GetChildren() do
		if ding:IsA("BasePart") and ding.Name:sub(1, 8) == "Flaeche_" then
			ding:Destroy()
		end
	end
	GebietBau.torSetzen(gebiet.arena.tor, false)
	GebietBau.runenSetzen(gebiet.arena.runen, "Ruhe")
	player:SetAttribute("RaumStatus", "Bereit")
end

---------------------------------------------------------------------
-- ABLAUF: prüft immer wieder, wo der Spieler ist (Raum betreten? Brunnen? Bossraum?)
---------------------------------------------------------------------
local function laufSteuern(player, lauf)
	local gebiet = gebiete[lauf.nummer]
	local anzahlRaeume = #gebiet.raeume
	while lauf.aktiv do
		task.wait(0.25)
		local figur = player.Character
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
		local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
		if wurzel and humanoid and humanoid.Health > 0 then
			local p = wurzel.Position
			-- Den nächsten Raum betreten (ein paar Schritte hinein, damit das Gitter nicht auf dich fällt)
			if not lauf.kampf then
				local raum = gebiet.raeume[lauf.raumNr + 1]
				if raum and GebietBau.imRaum(raum, p, 7) then
					task.spawn(raumKampf, player, lauf, raum)
				end
			end
			-- Vorraum: Kontrollpunkt
			local vorraum = gebiet.vorraum
			if lauf.kontrollpunktNr <= anzahlRaeume and lauf.raumNr >= anzahlRaeume
				and ((p - vorraum.mitte) * Vector3.new(1, 0, 1)).Magnitude < 13 then
				lauf.kontrollpunktNr = anzahlRaeume + 1
				lauf.kontrollpunkt = vorraum.kontrollpunkt
				vorraum.rune.Color = Color3.fromRGB(120, 220, 255)
				player:SetAttribute("Checkpoint", lauf.kontrollpunktNr)
				nachricht:FireClient(player, "Kontrollpunkt erreicht")
			end
			-- Brunnen: füllt die Tränke einmal pro Lauf auf
			if not lauf.brunnen and (p - vorraum.brunnen.position).Magnitude < 9 then
				lauf.brunnen = true
				traenkeAuffuellen(player)
				vorraum.brunnen.licht:SetAttribute("Basis", 0.25)
				nachricht:FireClient(player, "Der Brunnen füllt deine Tränke auf")
			end
			-- Bossraum betreten
			if lauf.raumNr >= anzahlRaeume and not lauf.boss and not lauf.geschafft then
				local d = (p - gebiet.arena.mitte) * Vector3.new(1, 0, 1)
				if d.Magnitude < gebiet.arena.radius - 8 and math.abs(p.Y - gebiet.arena.mitte.Y) < 20 then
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
	GebietBau.zuruecksetzen(gebiet)
	local ordner = Instance.new("Folder")
	ordner.Name = "Lauf_" .. player.Name
	ordner.Parent = workspace
	local lauf = {
		nummer = nummer, aktiv = true, ordner = ordner, raumNr = 0, kampf = nil,
		kontrollpunkt = gebiet.start, kontrollpunktNr = 0, brunnen = false, boss = false, geschafft = false,
	}
	laeufe[player] = lauf
	player:SetAttribute("ImLevel", true)
	player:SetAttribute("Gebiet", nummer)
	player:SetAttribute("RaeumeGesamt", #gebiet.raeume)
	player:SetAttribute("RaeumeGeschafft", 0)
	player:SetAttribute("RaumStatus", "Bereit")
	player:SetAttribute("Welle", 0)
	player:SetAttribute("WellenGesamt", Einstellungen.Level[nummer].Wellen or 2)
	player:SetAttribute("Gegner", 0)
	player:SetAttribute("Checkpoint", 0)
	traenkeAuffuellen(player)
	player:SetAttribute("Mana", player:GetAttribute("W_Mana") or Einstellungen.StartMana)
	figur:PivotTo(CFrame.lookAt(gebiet.start, gebiet.start + gebiet.startRichtung))
	nachricht:FireClient(player, Einstellungen.Level[nummer].Name .. "\nGebietsstufe " .. Einstellungen.Level[nummer].Stufe)
	task.spawn(laufSteuern, player, lauf)
end

---------------------------------------------------------------------
-- PORTALE BAUEN (Marmortore mit Gold, die Animation macht Lobby.client.luau)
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

	local marmor = Color3.fromRGB(196, 186, 170)
	local gold = Color3.fromRGB(205, 165, 80)
	block({ Name = "Sockel", Size = Vector3.new(14, 1, 6), Position = boden + Vector3.new(0, 0.5, 0), Color = marmor, Material = Enum.Material.Marble }, modell)
	block({ Name = "Goldkante", Size = Vector3.new(14.4, 0.3, 6.4), Position = boden + Vector3.new(0, 1.05, 0), Color = gold, Material = Enum.Material.Metal }, modell)
	block({ Name = "SaeuleL", Size = Vector3.new(2, 12, 2), Position = boden + Vector3.new(-5.2, 7, 0), Color = marmor, Material = Enum.Material.Marble }, modell)
	block({ Name = "SaeuleR", Size = Vector3.new(2, 12, 2), Position = boden + Vector3.new(5.2, 7, 0), Color = marmor, Material = Enum.Material.Marble }, modell)
	local sturz = block({ Name = "Sturz", Size = Vector3.new(14, 2, 2.6), Position = boden + Vector3.new(0, 14, 0), Color = marmor, Material = Enum.Material.Marble }, modell)
	block({ Name = "Goldband", Size = Vector3.new(14.2, 0.5, 2.8), Position = boden + Vector3.new(0, 13.2, 0), Color = gold, Material = Enum.Material.Metal }, modell)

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
-- STADTPORTAL (Taste T): zurück in die Stadt
---------------------------------------------------------------------
ReplicatedStorage.Remotes.ZurStadt.OnServerEvent:Connect(function(player)
	if laeufe[player] then
		laufBeenden(player)
		zurLobby(player)
		nachricht:FireClient(player, "Zurück in der Stadt")
	end
end)

---------------------------------------------------------------------
-- WELTKARTE (Taste N / Wegpunkt-Stein): direkt zu einem Gebiet oder in die Stadt reisen
-- nummer = 0 → Stadt, sonst die Nummer des Gebiets in Einstellungen.Level.
-- Ein laufender Lauf endet dabei (wie beim Stadtportal). Gold und Beute bleiben.
---------------------------------------------------------------------
local letzteReise = {}
ReplicatedStorage.Remotes.Reisen.OnServerEvent:Connect(function(player, nummer)
	if typeof(nummer) ~= "number" or nummer ~= nummer then
		return -- nur echte Zahlen annehmen (nummer ~= nummer erkennt "keine Zahl")
	end
	nummer = math.floor(nummer)
	-- nicht zu schnell hintereinander (schützt vor Doppelklicks)
	if os.clock() - (letzteReise[player] or 0) < 1.5 then
		return
	end
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if nummer == 0 then
		letzteReise[player] = os.clock()
		if laeufe[player] then
			laufBeenden(player)
		end
		zurLobby(player)
		nachricht:FireClient(player, "Goldene Halle")
		return
	end
	if not Einstellungen.Level[nummer] then
		return
	end
	if (player:GetAttribute("Freigeschaltet") or 1) < nummer then
		nachricht:FireClient(player, "Gesperrt! Besiege zuerst den Boss von " .. Einstellungen.Level[nummer - 1].Name)
		return
	end
	letzteReise[player] = os.clock()
	if laeufe[player] then
		laufBeenden(player)
	end
	levelStarten(player, nummer)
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
					figur:PivotTo(CFrame.lookAt(lauf.kontrollpunkt, lauf.kontrollpunkt + Vector3.new(0, 0, -1)))
				end
			end)
		end
		humanoid.Died:Connect(function()
			local l = laeufe[player]
			if l then
				nachricht:FireClient(player, "Besiegt!\nDu kehrst zum letzten Kontrollpunkt zurück.")
				raumZuruecksetzen(player, l)
				bossZuruecksetzen(player, l)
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
	letzteReise[player] = nil
end)
