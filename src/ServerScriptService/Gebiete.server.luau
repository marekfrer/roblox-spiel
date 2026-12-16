-- Gebiete.server.luau
-- Baut beim Spielstart die Lobby-Portale und alle Gebiete, und steuert die LÄUFE
-- (Plan: ideen/level-masterprompt-2.md):
--   * Portal in der Stadt oder Weltkarte → am Wegpunkt des Gebiets erscheinen
--   * Die Gebiete sind Landschaften: Monster-PACKS stehen in der Welt und erscheinen, wenn man näher kommt
--   * Kontrollpunkte (Runensteine) merken sich den Fortschritt und füllen die Tränke auf
--   * Nebenpfade: Schatztruhen und Schreine (F drücken), Elite-Lager mit besserer Truhe
--   * Boss-Arena betreten → das Nebeltor schließt sich, der Boss erscheint
--   * Boss besiegt → Bonus-Gold, nächstes Gebiet frei, Portal zurück in die Stadt
--   * Tod → zurück zum letzten Kontrollpunkt, der Boss setzt sich zurück
--   * Taste T (Stadtportal) → jederzeit zurück in die Stadt (der Lauf endet)
--   * Weltkarte (Taste N, Remote "Reisen") → direkt zu jedem freigeschalteten Gebiet reisen
-- Gold, Beute und Erfahrung bleiben immer erhalten.
-- Für die Anzeige oben rechts (Raumleiste.client.luau) setzt der Server Attribute am Spieler:
--   RaeumeGesamt/RaeumeGeschafft (Kontrollpunkte), RaumStatus ("Bereit", "Boss", "Geschafft"),
--   NebenGesamt/NebenGefunden (Nebenpfade)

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
-- LEISTUNG: Die Bauteile eines Gebiets (Deko, Lichter, Arena) liegen nur in der Welt, solange
-- jemand darin spielt. Sonst warten sie im ServerStorage: So muss kein Gerät 4 volle Gebiete
-- gleichzeitig darstellen. (Das Terrain bleibt immer, es kostet kaum etwas.)
local ServerStorage = game:GetService("ServerStorage")
local lager = Instance.new("Folder")
lager.Name = "GebieteLager"
lager.Parent = ServerStorage
local besucher = {} -- besucher[nummer] = Anzahl Spieler im Gebiet
for nummer, L in Einstellungen.Level do
	gebiete[nummer] = GebietBau.bauen(nummer, L)
	gebiete[nummer].ordner.Parent = lager
	besucher[nummer] = 0
end

-- Grundrisse für die Kartenansicht (Tab) an alle Geräte geben: ReplicatedStorage > Gebietskarten > "1", "2" …
local HttpService = game:GetService("HttpService")
local karten = Instance.new("Folder")
karten.Name = "Gebietskarten"
for nummer, gebiet in gebiete do
	local wert = Instance.new("StringValue")
	wert.Name = tostring(nummer)
	wert.Value = HttpService:JSONEncode(gebiet.karte)
	wert.Parent = karten
end
karten.Parent = ReplicatedStorage

local function gebietZeigen(nummer, an)
	besucher[nummer] = math.max(0, besucher[nummer] + (if an then 1 else -1))
	gebiete[nummer].ordner.Parent = if besucher[nummer] > 0 then workspace else lager
end

---------------------------------------------------------------------
-- LÄUFE
---------------------------------------------------------------------
-- laeufe[player] = { nummer, aktiv, ordner, lager = { {pos, elite, erwacht} }, kontrollpunkt,
--                    kontrollpunktNr, geoeffnet = { [schatz] = true }, boss, geschafft }
local laeufe = {}

local LAUF_ATTRIBUTE = { "RaeumeGesamt", "RaeumeGeschafft", "RaumStatus", "NebenGesamt", "NebenGefunden", "Checkpoint" }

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
	lauf.ordner:Destroy()
	GebietBau.zuruecksetzen(gebiete[lauf.nummer])
	gebietZeigen(lauf.nummer, false)
	player:SetAttribute("ImLevel", false)
	player:SetAttribute("Gebiet", 0)
	for _, name in LAUF_ATTRIBUTE do
		player:SetAttribute(name, nil)
	end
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

-- Aktuelle Schwierigkeit (Leicht/Normal/Schwer aus den Einstellungen)
local function schwierigkeit()
	return Einstellungen.SchwierigkeitStufen[Einstellungen.Schwierigkeit] or Einstellungen.SchwierigkeitStufen.Normal
end

-- Gefahr eines Laufs: steigt mit jedem erreichten Kontrollpunkt (tiefer im Gebiet = stärkere Monster)
local function gefahr(lauf)
	return 1 + (lauf and lauf.kontrollpunktNr or 0) * Einstellungen.GefahrProKontrollpunkt
end

local function monsterDef(L, m, lauf)
	local sw = schwierigkeit()
	local g = gefahr(lauf)
	return {
		Name = m.Name, Rolle = m.Rolle, Farbe = m.Farbe, Augen = m.Augen,
		Leben = math.floor(L.MonsterLeben * (m.LebenFaktor or 1) * sw.Leben * g),
		Schaden = L.MonsterSchaden * (m.SchadenFaktor or 1) * sw.Schaden * g,
		Tempo = m.Tempo or L.MonsterTempo,
		Element = m.Element or "Koerper",
		Stufe = L.Stufe, Gold = math.max(1, math.floor(L.GoldProMonster * sw.Beute)),
		Res = table.clone(L.Widerstand or {}),
		Staerkt = m.Staerkt,
	}
end

-- Sucht die erste Monster-Art mit dieser Rolle (oder nil)
local function artMitRolle(L, rolle)
	local passend = {}
	for _, m in L.Monster do
		if m.Rolle == rolle then
			table.insert(passend, m)
		end
	end
	return if #passend > 0 then passend[math.random(#passend)] else nil
end

-- Würfelt die Pack-Art nach den Anteilen des Gebiets (L.Packs)
local function packArtWuerfeln(L)
	local anteile = L.Packs or { Gemischt = 1 }
	local summe = 0
	for _, art in Einstellungen.PackArten do
		summe += anteile[art] or 0
	end
	local wurf = math.random() * summe
	for _, art in Einstellungen.PackArten do
		wurf -= anteile[art] or 0
		if wurf <= 0 then
			return art
		end
	end
	return "Gemischt"
end

---------------------------------------------------------------------
-- MONSTER-PACKS: Eine Gruppe erscheint, wenn man nah genug herankommt.
-- Jede Gruppe hat eine ART (siehe Einstellungen.PackArten): Horde, Gemischt, Magisch, Selten, Rufer.
-- Aufstellung wie ein echtes Lager: Nahkämpfer vorne (zum Spieler hin), Schützen und Rufer hinten.
-- Elite-Lager (am Ende mancher Nebenpfade) sind immer "Selten" mit magischer Leibwache.
---------------------------------------------------------------------
local function lagerErwecken(lauf, lager, spielerPos)
	local L = Einstellungen.Level[lauf.nummer]
	local sw = schwierigkeit()
	local art = if lager.elite then "Selten" else packArtWuerfeln(L)
	local anzahl = math.random(L.PackGroesse[1], L.PackGroesse[2]) + (if lager.elite then 2 else 0)
	local eliteMal = sw.Elite
	local magischChance = ((L.MagischChance or Einstellungen.MagischChance) + lauf.kontrollpunktNr * Einstellungen.EliteProKontrollpunkt) * eliteMal
	local seltenChance = (L.SeltenChance or Einstellungen.SeltenChance) * eliteMal

	-- Liste der Monster dieses Packs: { def, hinten }
	local liste = {}
	local nahkampf = artMitRolle(L, "Stuermer") or L.Monster[1]
	if art == "Horde" then
		anzahl += 3 -- Horden sind groß, aber jedes Monster ist etwas schwächer
		for _ = 1, anzahl do
			local d = monsterDef(L, nahkampf, lauf)
			d.Leben = math.floor(d.Leben * 0.75)
			table.insert(liste, { def = d })
		end
	elseif art == "Magisch" then
		anzahl = math.max(2, anzahl - 2) -- kleiner, aber alle magisch
		for _ = 1, anzahl do
			local m = artWuerfeln(L)
			table.insert(liste, { def = MonsterBauer.eliteMachen(monsterDef(L, m, lauf), 2), hinten = m.Rolle == "Schuetze" })
		end
	elseif art == "Selten" then
		local anfuehrerArt = artMitRolle(L, "Schildtraeger") or nahkampf
		table.insert(liste, { def = MonsterBauer.eliteMachen(monsterDef(L, anfuehrerArt, lauf), 3) })
		for _ = 2, anzahl do
			local m = artWuerfeln(L)
			local d = monsterDef(L, m, lauf)
			if lager.elite and math.random() < 0.5 then
				d = MonsterBauer.eliteMachen(d, 2)
			end
			table.insert(liste, { def = d, hinten = m.Rolle == "Schuetze" })
		end
	elseif art == "Rufer" then
		local rufer = artMitRolle(L, "Rufer") or nahkampf
		table.insert(liste, { def = monsterDef(L, rufer, lauf), hinten = true })
		for _ = 2, anzahl do
			table.insert(liste, { def = monsterDef(L, nahkampf, lauf) })
		end
	else -- Gemischt
		local schuetze = artMitRolle(L, "Schuetze")
		for i = 1, anzahl do
			local m = if schuetze and i > anzahl - 2 then schuetze else artWuerfeln(L)
			table.insert(liste, { def = monsterDef(L, m, lauf), hinten = m.Rolle == "Schuetze" or m.Rolle == "Rufer" })
		end
	end
	-- Normale Monster können zusätzlich magisch oder (selten) zum Anführer werden
	if art ~= "Magisch" and art ~= "Selten" then
		for i, eintrag in liste do
			if i == 1 and math.random() < seltenChance then
				eintrag.def = MonsterBauer.eliteMachen(eintrag.def, 3)
			elseif math.random() < magischChance then
				eintrag.def = MonsterBauer.eliteMachen(eintrag.def, 2)
			end
		end
	end

	-- Aufstellung: "vorne" = Richtung Spieler
	local zumSpieler = (spielerPos - lager.pos) * Vector3.new(1, 0, 1)
	zumSpieler = if zumSpieler.Magnitude > 0.1 then zumSpieler.Unit else Vector3.new(0, 0, 1)
	local seite = Vector3.new(-zumSpieler.Z, 0, zumSpieler.X)
	for i, eintrag in liste do
		if not lauf.aktiv then
			return
		end
		local tiefe = if eintrag.hinten then -math.random(6, 9) else math.random(0, 5)
		local p = lager.pos + zumSpieler * tiefe + seite * math.random(-8, 8)
		if i == 1 and (art == "Selten" or art == "Rufer") then
			p = lager.pos + zumSpieler * (if eintrag.hinten then -7 else 0)
		end
		-- kleiner Staubring: das Monster steigt aus dem Boden statt einfach aufzutauchen
		Effekte.ring(p, if eintrag.def.Elite then 5 else 3, if eintrag.def.Elite == 3 then Color3.fromRGB(255, 210, 90)
			elseif eintrag.def.Elite == 2 then Color3.fromRGB(110, 150, 255) else Color3.fromRGB(120, 105, 90))
		MonsterBauer.erstellen(p, eintrag.def, lauf.ordner)
		task.wait(0.08)
	end
end

---------------------------------------------------------------------
-- NEBENZIELE: Schatztruhen und Schreine (F drücken)
---------------------------------------------------------------------
local function nebenzielBenutzen(player, nummer, schatz)
	local lauf = laeufe[player]
	if not lauf or lauf.nummer ~= nummer or lauf.geoeffnet[schatz] then
		return
	end
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	lauf.geoeffnet[schatz] = true
	schatz.prompt.Enabled = false
	local L = Einstellungen.Level[nummer]
	if schatz.art == "Schrein" then
		humanoid.Health = humanoid.MaxHealth
		player:SetAttribute("Mana", player:GetAttribute("W_Mana") or Einstellungen.StartMana)
		traenkeAuffuellen(player)
		schatz.kugel.Transparency = 0.7
		schatz.licht:SetAttribute("Basis", 0.2)
		Effekte.ring(schatz.pos + Vector3.new(0, 0.5, 0), 8, Color3.fromRGB(120, 230, 255))
		nachricht:FireClient(player, "Der Schrein heilt dich\nLeben, Mana und Tränke voll")
	else
		-- Deckel klappt auf, die Beute springt heraus
		schatz.deckel.CFrame = schatz.deckelCF * CFrame.new(0, 0.8, 1.2) * CFrame.Angles(math.rad(-70), 0, 0)
		schatz.licht:SetAttribute("Basis", 0.2)
		Beute.monsterBeute(schatz.pos + Vector3.new(0, 2, 0), player, {
			Gold = L.GoldProMonster * Einstellungen.NebenpfadGoldFaktor * (if schatz.elite then 2 else 1),
			Stufe = L.Stufe, BeuteChance = 1, MindestSeltenheit = if schatz.elite then 3 else 2,
			Anzahl = Einstellungen.NebenpfadItems + (if schatz.elite then 1 else 0),
		})
		Effekte.ring(schatz.pos, 6, Color3.fromRGB(255, 200, 90))
		nachricht:FireClient(player, if schatz.elite then "Elite-Truhe geöffnet!" else "Schatztruhe geöffnet!")
	end
	local gefunden = 0
	for _ in lauf.geoeffnet do
		gefunden += 1
	end
	player:SetAttribute("NebenGefunden", gefunden)
end

for nummer, gebiet in gebiete do
	for _, schatz in gebiet.schaetze do
		schatz.prompt.Triggered:Connect(function(player)
			nebenzielBenutzen(player, nummer, schatz)
		end)
	end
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
	-- (Name und Titel des Bosses zeigt jetzt das Boss-Intro, siehe Bosse.luau / Bosskampf.client.luau)
	task.wait(1.5)
	if not lauf.aktiv or not lauf.boss then
		return
	end
	-- Jeder Boss hat eigene Stärke-Faktoren (Einstellungen.Level[...].Boss), sonst die Grundwerte
	local bossLeben = L.Boss.LebenFaktor or Einstellungen.BossLebenFaktor
	local bossSchaden = L.Boss.SchadenFaktor or Einstellungen.BossSchadenFaktor
	local def = {
		Name = L.Boss.Name, Rolle = "Stuermer", Farbe = L.Boss.Farbe, Augen = L.Boss.Augen,
		Leben = math.floor(L.MonsterLeben * bossLeben * schwierigkeit().Leben),
		Schaden = L.MonsterSchaden * bossSchaden * schwierigkeit().Schaden,
		BossLebenFaktor = bossLeben, BossSchadenFaktor = bossSchaden, -- damit die Diener des Bosses passend schwach sind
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
		-- Portal zurück in die Stadt in der Mitte der Arena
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
-- ABLAUF: prüft immer wieder, ob Packs erwachen, Kontrollpunkte erreicht sind, die Arena betreten wird
---------------------------------------------------------------------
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
					task.spawn(lagerErwecken, lauf, lager, p)
				end
			end
			for _, k in gebiet.kontrollpunkte do
				if lauf.kontrollpunktNr < k.nr and ((k.zone - p) * Vector3.new(1, 0, 1)).Magnitude < 10 then
					lauf.kontrollpunktNr = k.nr
					lauf.kontrollpunkt = k.position
					k.rune.Color = GebietBau.RUNE_AKTIV
					player:SetAttribute("Checkpoint", k.nr)
					player:SetAttribute("RaeumeGeschafft", k.nr)
					traenkeAuffuellen(player)
					nachricht:FireClient(player, "Kontrollpunkt erreicht\nTränke aufgefüllt")
				end
			end
			if not lauf.boss and not lauf.geschafft then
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
	gebietZeigen(nummer, true)
	local ordner = Instance.new("Folder")
	ordner.Name = "Lauf_" .. player.Name
	ordner.Parent = workspace
	local lauf = {
		nummer = nummer, aktiv = true, ordner = ordner, lager = {}, geoeffnet = {},
		kontrollpunkt = gebiet.start, kontrollpunktNr = 0, boss = false, geschafft = false,
	}
	for _, l in gebiet.lager do
		table.insert(lauf.lager, { pos = l.pos, elite = l.elite, erwacht = false })
	end
	laeufe[player] = lauf
	player:SetAttribute("ImLevel", true)
	player:SetAttribute("Gebiet", nummer)
	player:SetAttribute("RaeumeGesamt", gebiet.kontrollpunkteGesamt)
	player:SetAttribute("RaeumeGeschafft", 0)
	player:SetAttribute("RaumStatus", "Bereit")
	player:SetAttribute("NebenGesamt", #gebiet.schaetze)
	player:SetAttribute("NebenGefunden", 0)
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
