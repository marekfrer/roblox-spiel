-- Gebiete.server.luau
-- Baut beim Spielstart den Startpunkt der Stadt und alle Gebiete, und steuert die LÄUFE
-- (Plan: ideen/level-masterprompt-2.md):
--   * Weltkarte (Wegpunkt in der Stadt oder Taste N) → am Wegpunkt des Gebiets erscheinen
--     (Portale in der Stadt gibt es seit dem 16.12. nicht mehr, Marek fand die Karte besser)
--   * Die Gebiete sind Landschaften: Monster-PACKS stehen in der Welt und erscheinen, wenn man näher kommt
--   * Kontrollpunkte (Runensteine) merken sich den Fortschritt und füllen die Tränke auf
--   * Nebenpfade: Schatztruhen und Schreine (F drücken), Elite-Lager mit besserer Truhe
--   * Boss-Arena betreten → das Nebeltor schließt sich, der Boss erscheint
--   * Boss besiegt → Bonus-Gold, nächstes Gebiet frei, Portal zurück in die Stadt
--   * Tod → zurück zum letzten Kontrollpunkt, der Boss setzt sich zurück
--   * Taste T (Stadtportal) → jederzeit zurück in die Stadt (der Lauf endet)
--   * Weltkarte (Taste N, Remote "Reisen") → direkt zu jedem freigeschalteten Gebiet reisen
-- Gold, Beute und Erfahrung bleiben immer erhalten.
-- GRUPPEN (Gruppen.luau): Ein Lauf gehört einer ganzen Gruppe. Wer zu seiner Gruppe ins selbe Gebiet reist,
-- kommt in denselben Lauf. Andere Gruppen bekommen eine eigene Kopie des Gebiets.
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
local Gruppen = require(script.Parent.Gruppen)
local Gruppenregeln = require(ReplicatedStorage.Gruppenregeln)
local MonsterBauer = require(script.Parent.MonsterBauer)

local nachricht = ReplicatedStorage.Remotes.Nachricht
local block = Bauhelfer.block

Players.RespawnTime = 3

local LOBBY_BODEN = 0.5
local LOBBY_START = Vector3.new(0, LOBBY_BODEN, 40)

---------------------------------------------------------------------
-- LOBBY: Startpunkt
---------------------------------------------------------------------
local lobby = Instance.new("Folder")
lobby.Name = "Lobby"
lobby.Parent = workspace

local startpunkt = Instance.new("SpawnLocation")
startpunkt.Name = "LobbyStart"
startpunkt.Anchored = true
startpunkt.Size = Vector3.new(6.6, 1, 6.6) -- schmaler als die dunkle Teppichmitte (sonst flackern die Kanten)
startpunkt.Position = LOBBY_START + Vector3.new(0, 0.5, 0)
startpunkt.Color = Color3.fromRGB(190, 150, 70)
startpunkt.Material = Enum.Material.Marble
startpunkt.Duration = 0
startpunkt.Parent = lobby

---------------------------------------------------------------------
-- GEBIETE BAUEN
-- GRUPPEN: Jede Gruppe (oder jeder Einzelspieler) bekommt ihre EIGENE KOPIE eines Gebiets.
-- Kopie 1 wird beim Start gebaut. Sind zwei Gruppen gleichzeitig im selben Gebiet, wird eine
-- weitere Kopie daneben gebaut (gleicher Zufall → sieht genau gleich aus) und danach wiederverwendet.
---------------------------------------------------------------------
-- kopien[nummer] = { { nr, gebiet, lauf (oder nil), baut, kartenName }, ... }
local kopien = {}
-- LEISTUNG: Die Bauteile eines Gebiets (Deko, Lichter, Arena) liegen nur in der Welt, solange
-- jemand darin spielt. Sonst warten sie im ServerStorage: So muss kein Gerät 4 volle Gebiete
-- gleichzeitig darstellen. (Das Terrain bleibt immer, es kostet kaum etwas.)
local ServerStorage = game:GetService("ServerStorage")
local lager = Instance.new("Folder")
lager.Name = "GebieteLager"
lager.Parent = ServerStorage

-- Grundrisse für die Kartenansicht (Tab) an alle Geräte geben: ReplicatedStorage > Gebietskarten > "1", "2" …
-- (Weitere Kopien heißen "1_2", "1_3" …, der Spieler bekommt dann das Attribut "Gebietskarte")
local HttpService = game:GetService("HttpService")
local karten = Instance.new("Folder")
karten.Name = "Gebietskarten"
local function karteAblegen(name, gebiet)
	local wert = Instance.new("StringValue")
	wert.Name = name
	wert.Value = HttpService:JSONEncode(gebiet.karte)
	wert.Parent = karten
end

local nebenzielBenutzen -- weiter unten

-- Truhen und Schreine einer Kopie mit dem Lauf verbinden, der gerade darin ist
local function kopieVerbinden(kopie)
	for _, schatz in kopie.gebiet.schaetze do
		schatz.prompt.Triggered:Connect(function(player)
			nebenzielBenutzen(player, kopie, schatz)
		end)
	end
end

for nummer, L in Einstellungen.Level do
	local gebiet = GebietBau.bauen(nummer, L)
	gebiet.ordner.Parent = lager
	local kopie = { nr = 1, gebiet = gebiet, lauf = nil, kartenName = tostring(nummer) }
	kopien[nummer] = { kopie }
	karteAblegen(kopie.kartenName, gebiet)
	kopieVerbinden(kopie)
end
karten.Parent = ReplicatedStorage

-- Sucht eine freie Kopie des Gebiets (baut notfalls eine neue). Kann ein paar Sekunden dauern.
-- Gibt die Kopie zurück (schon für "lauf" reserviert) oder nil, wenn alle belegt sind.
local function kopieNehmen(nummer, lauf, player)
	for _, kopie in kopien[nummer] do
		if not kopie.lauf and not kopie.baut then
			kopie.lauf = lauf
			return kopie
		end
	end
	if #kopien[nummer] >= Gruppenregeln.MaxKopienProGebiet then
		return nil
	end
	local L = Einstellungen.Level[nummer]
	local kopie = { nr = #kopien[nummer] + 1, baut = true, lauf = lauf }
	table.insert(kopien[nummer], kopie)
	nachricht:FireClient(player, "Das Gebiet wird für deine Gruppe vorbereitet …")
	local L2 = table.clone(L)
	L2.Startwert = L.Startwert or (nummer * 77 + 5) -- gleicher Zufall wie Kopie 1
	L2.Ursprung = GebietBau.ursprung(nummer) + Vector3.new(0, 0, Gruppenregeln.KopieAbstand * (kopie.nr - 1))
	local ok, gebiet = pcall(GebietBau.bauen, nummer, L2)
	kopie.baut = nil
	if not ok or not gebiet then
		warn("Gebietskopie konnte nicht gebaut werden: " .. tostring(gebiet))
		table.remove(kopien[nummer], table.find(kopien[nummer], kopie))
		return nil
	end
	gebiet.ordner.Parent = lager
	kopie.gebiet = gebiet
	kopie.kartenName = nummer .. "_" .. kopie.nr
	karteAblegen(kopie.kartenName, gebiet)
	kopieVerbinden(kopie)
	return kopie
end

---------------------------------------------------------------------
-- LÄUFE (einer je Gruppe und Gebiet)
---------------------------------------------------------------------
-- lauf = { nummer, kopie, gebiet, spieler = { Player, ... }, aktiv, ordner, lager = { {pos, elite, erwacht} },
--          kontrollpunkt, kontrollpunktNr, geoeffnet = { [schatz] = true }, boss, geschafft }
-- laeufe[player] = lauf (alle Mitglieder zeigen auf denselben Lauf)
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

-- Nachricht an alle Spieler eines Laufs
local function anAlle(lauf, text)
	for _, p in lauf.spieler do
		nachricht:FireClient(p, text)
	end
end

-- Attribut bei allen Spielern eines Laufs setzen
local function alleSetzen(lauf, name, wert)
	for _, p in lauf.spieler do
		p:SetAttribute(name, wert)
	end
end

-- Kopie der Spielerliste (für Bosse.luau, damit Boss-Meldungen alle erreichen)
local function spielerListe(lauf)
	return table.clone(lauf.spieler)
end

-- Lauf ganz auflösen (der letzte Spieler ist gegangen)
local function laufAufloesen(lauf)
	lauf.aktiv = false
	lauf.ordner:Destroy()
	GebietBau.zuruecksetzen(lauf.gebiet)
	lauf.gebiet.ordner.Parent = lager
	lauf.kopie.lauf = nil
end

-- Ein Spieler verlässt den Lauf. Ist danach niemand mehr drin, wird der Lauf aufgelöst.
local function laufVerlassen(player)
	local lauf = laeufe[player]
	if not lauf then
		return
	end
	laeufe[player] = nil
	local i = table.find(lauf.spieler, player)
	if i then
		table.remove(lauf.spieler, i)
	end
	player:SetAttribute("ImLevel", false)
	player:SetAttribute("Gebiet", 0)
	player:SetAttribute("Gebietskarte", nil)
	for _, name in LAUF_ATTRIBUTE do
		player:SetAttribute(name, nil)
	end
	if #lauf.spieler == 0 then
		laufAufloesen(lauf)
	end
end

-- Ein Spieler kommt in einen Lauf (als Erster oder zu seiner Gruppe dazu)
local function laufBeitreten(player, lauf)
	local figur = player.Character
	if not figur or not figur:FindFirstChild("HumanoidRootPart") or not lauf.aktiv then
		return false
	end
	laeufe[player] = lauf
	if not table.find(lauf.spieler, player) then
		table.insert(lauf.spieler, player)
	end
	local gebiet = lauf.gebiet
	local gefunden = 0
	for _ in lauf.geoeffnet do
		gefunden += 1
	end
	-- Kartenansicht der richtigen Kopie (Kopie 1 braucht kein eigenes Attribut)
	player:SetAttribute("Gebietskarte", if lauf.kopie.nr > 1 then lauf.kopie.kartenName else nil)
	player:SetAttribute("ImLevel", true)
	player:SetAttribute("Gebiet", lauf.nummer)
	player:SetAttribute("RaeumeGesamt", gebiet.kontrollpunkteGesamt)
	player:SetAttribute("RaeumeGeschafft", lauf.kontrollpunktNr)
	player:SetAttribute("RaumStatus", if lauf.geschafft then "Geschafft" elseif lauf.boss then "Boss" else "Bereit")
	player:SetAttribute("NebenGesamt", #gebiet.schaetze)
	player:SetAttribute("NebenGefunden", gefunden)
	player:SetAttribute("Checkpoint", lauf.kontrollpunktNr)
	traenkeAuffuellen(player)
	player:SetAttribute("Mana", player:GetAttribute("W_Mana") or Einstellungen.StartMana)
	local L = Einstellungen.Level[lauf.nummer]
	if lauf.kontrollpunktNr == 0 then
		figur:PivotTo(CFrame.lookAt(gebiet.start, gebiet.start + gebiet.startRichtung))
	else
		figur:PivotTo(CFrame.lookAt(lauf.kontrollpunkt, lauf.kontrollpunkt + Vector3.new(0, 0, -1)))
	end
	if #lauf.spieler > 1 then
		nachricht:FireClient(player, L.Name .. "\nDu bist bei deiner Gruppe (" .. #lauf.spieler .. " Spieler)")
		for _, p in lauf.spieler do
			if p ~= player then
				nachricht:FireClient(p, player.DisplayName .. " ist ins Gebiet gekommen.\nDie Monster werden stärker.")
			end
		end
	else
		nachricht:FireClient(player, L.Name .. "\nGebietsstufe " .. L.Stufe)
	end
	return true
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
	-- mehr Spieler im Gebiet = stärkere Monster (Gruppenregeln.luau)
	local gruppeLeben, gruppeSchaden = Gruppenregeln.monsterFaktor(#lauf.spieler)
	return {
		Name = m.Name, Rolle = m.Rolle, Farbe = m.Farbe, Augen = m.Augen,
		Leben = math.floor(L.MonsterLeben * (m.LebenFaktor or 1) * sw.Leben * g * gruppeLeben),
		Schaden = L.MonsterSchaden * (m.SchadenFaktor or 1) * sw.Schaden * g * gruppeSchaden,
		GruppenFaktor = gruppeLeben, -- damit die Erfahrung nicht mit dem Gruppenleben wächst (MonsterBauer)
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
-- Truhe: JEDER Mitspieler in der Nähe bekommt eigene Beute. Schrein: heilt alle in der Nähe.
---------------------------------------------------------------------
local function inDerNaehe(player, pos, abstand)
	local figur = player.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	return wurzel ~= nil and (wurzel.Position - pos).Magnitude <= abstand
end

function nebenzielBenutzen(player, kopie, schatz)
	local lauf = kopie.lauf
	if not lauf or laeufe[player] ~= lauf or lauf.geoeffnet[schatz] then
		return
	end
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	lauf.geoeffnet[schatz] = true
	schatz.prompt.Enabled = false
	local L = Einstellungen.Level[lauf.nummer]
	if schatz.art == "Schrein" then
		for _, p in lauf.spieler do
			local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and (p == player or inDerNaehe(p, schatz.pos, 40)) then
				h.Health = h.MaxHealth
				p:SetAttribute("Mana", p:GetAttribute("W_Mana") or Einstellungen.StartMana)
				traenkeAuffuellen(p)
				nachricht:FireClient(p, "Der Schrein heilt dich\nLeben, Mana und Tränke voll")
			end
		end
		schatz.kugel.Transparency = 0.7
		schatz.licht:SetAttribute("Basis", 0.2)
		Effekte.ring(schatz.pos + Vector3.new(0, 0.5, 0), 8, Color3.fromRGB(120, 230, 255))
	else
		-- Deckel klappt auf, die Beute springt heraus (für jeden Mitspieler in der Nähe eigene)
		schatz.deckel.CFrame = schatz.deckelCF * CFrame.new(0, 0.8, 1.2) * CFrame.Angles(math.rad(-70), 0, 0)
		schatz.licht:SetAttribute("Basis", 0.2)
		for _, p in Gruppen.empfaenger(player, schatz.pos) do
			if laeufe[p] == lauf then
				Beute.monsterBeute(schatz.pos + Vector3.new(0, 2, 0), p, {
					Gold = L.GoldProMonster * Einstellungen.NebenpfadGoldFaktor * (if schatz.elite then 2 else 1),
					Stufe = L.Stufe, BeuteChance = 1, MindestSeltenheit = if schatz.elite then 3 else 2,
					Anzahl = Einstellungen.NebenpfadItems + (if schatz.elite then 1 else 0),
				})
				nachricht:FireClient(p, if schatz.elite then "Elite-Truhe geöffnet!" else "Schatztruhe geöffnet!")
			end
		end
		Effekte.ring(schatz.pos, 6, Color3.fromRGB(255, 200, 90))
	end
	local gefunden = 0
	for _ in lauf.geoeffnet do
		gefunden += 1
	end
	alleSetzen(lauf, "NebenGefunden", gefunden)
end

---------------------------------------------------------------------
-- BOSS
---------------------------------------------------------------------
local function bossStarten(player, lauf)
	local gebiet = lauf.gebiet
	local L = Einstellungen.Level[lauf.nummer]
	lauf.boss = true
	GebietBau.torSetzen(gebiet.arena.tor, true)
	GebietBau.runenSetzen(gebiet.arena.runen, "Kampf")
	alleSetzen(lauf, "RaumStatus", "Boss")
	-- (Name und Titel des Bosses zeigt jetzt das Boss-Intro, siehe Bosse.luau / Bosskampf.client.luau)
	task.wait(1.5)
	if not lauf.aktiv or not lauf.boss then
		return
	end
	-- Jeder Boss hat eigene Stärke-Faktoren (Einstellungen.Level[...].Boss), sonst die Grundwerte
	local bossLeben = L.Boss.LebenFaktor or Einstellungen.BossLebenFaktor
	local bossSchaden = L.Boss.SchadenFaktor or Einstellungen.BossSchadenFaktor
	-- mehr Spieler = stärkerer Boss
	local gruppeLeben, gruppeSchaden = Gruppenregeln.monsterFaktor(#lauf.spieler)
	local def = {
		Name = L.Boss.Name, Rolle = "Stuermer", Farbe = L.Boss.Farbe, Augen = L.Boss.Augen,
		Leben = math.floor(L.MonsterLeben * bossLeben * schwierigkeit().Leben * gruppeLeben),
		Schaden = L.MonsterSchaden * bossSchaden * schwierigkeit().Schaden * gruppeSchaden,
		GruppenFaktor = gruppeLeben,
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
	Bosse.steuern(boss, def, {
		mitte = arena.mitte, radius = arena.radius, ordner = lauf.ordner, spieler = player,
		alleSpieler = function()
			return spielerListe(lauf)
		end,
	})

	boss:FindFirstChildOfClass("Humanoid").Died:Connect(function()
		if not lauf.aktiv then
			return
		end
		lauf.geschafft = true
		local naechstes = Einstellungen.Level[lauf.nummer + 1]
		-- Jeder im Gebiet bekommt das Bonus-Gold und schaltet das nächste Gebiet frei
		for _, p in lauf.spieler do
			Charakter.goldGeben(p, L.BonusGold)
			local text = L.Name .. " geschafft!  +" .. L.BonusGold .. " Gold"
			local freigeschaltet = p:GetAttribute("Freigeschaltet") or 1
			if freigeschaltet <= lauf.nummer then
				-- Auch nach dem letzten Gebiet hochzählen: So weiß die Weltkarte, dass dieser Boss besiegt ist
				p:SetAttribute("Freigeschaltet", lauf.nummer + 1)
				if naechstes then
					text ..= "\nNeues Gebiet offen: " .. naechstes.Name
				end
			end
			nachricht:FireClient(p, text)
		end
		alleSetzen(lauf, "RaumStatus", "Geschafft")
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
			local p = Players:GetPlayerFromCharacter(teil.Parent)
			if p and laeufe[p] == lauf then
				laufVerlassen(p)
				zurLobby(p)
			end
		end)
	end)
end

-- Boss zurücksetzen (wenn kein Spieler mehr lebend in der Arena ist)
local function bossZuruecksetzen(lauf)
	if not lauf.aktiv or not lauf.boss or lauf.geschafft then
		return
	end
	local gebiet = lauf.gebiet
	-- Kämpft noch jemand aus der Gruppe in der Arena? Dann läuft der Kampf weiter.
	for _, p in lauf.spieler do
		local figur = p.Character
		local h = figur and figur:FindFirstChildOfClass("Humanoid")
		local w = figur and figur:FindFirstChild("HumanoidRootPart")
		if h and w and h.Health > 0 and ((w.Position - gebiet.arena.mitte) * Vector3.new(1, 0, 1)).Magnitude < gebiet.arena.radius + 4 then
			return
		end
	end
	lauf.boss = false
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
	alleSetzen(lauf, "RaumStatus", "Bereit")
end

---------------------------------------------------------------------
-- ABLAUF: prüft immer wieder, ob Packs erwachen, Kontrollpunkte erreicht sind, die Arena betreten wird.
-- Das gilt für JEDEN Spieler im Lauf: Wer vorausläuft, weckt die Monster.
---------------------------------------------------------------------
local function laufSteuern(lauf)
	local gebiet = lauf.gebiet
	while lauf.aktiv do
		task.wait(0.3)
		for _, player in table.clone(lauf.spieler) do
			if not lauf.aktiv then
				break
			end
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
				-- Kontrollpunkte gelten für die ganze Gruppe
				for _, k in gebiet.kontrollpunkte do
					if lauf.kontrollpunktNr < k.nr and ((k.zone - p) * Vector3.new(1, 0, 1)).Magnitude < 10 then
						lauf.kontrollpunktNr = k.nr
						lauf.kontrollpunkt = k.position
						k.rune.Color = GebietBau.RUNE_AKTIV
						alleSetzen(lauf, "Checkpoint", k.nr)
						alleSetzen(lauf, "RaeumeGeschafft", k.nr)
						for _, m in lauf.spieler do
							traenkeAuffuellen(m)
						end
						anAlle(lauf, "Kontrollpunkt erreicht\nTränke aufgefüllt")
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
end

-- Spieler betritt ein Gebiet (Portal oder Weltkarte).
-- Ist schon jemand aus seiner Gruppe dort, kommt er in DENSELBEN Lauf. Sonst bekommt er eine eigene Kopie.
local baut = {} -- baut[player] = true, solange für ihn eine Kopie gebaut wird
local function levelStarten(player, nummer)
	local figur = player.Character
	if not figur or not figur:FindFirstChild("HumanoidRootPart") or baut[player] then
		return
	end
	-- Gruppe schon im Gebiet? Dann dazu.
	for _, m in Gruppen.mitglieder(player) do
		local l = laeufe[m]
		if m ~= player and l and l.aktiv and l.nummer == nummer then
			if laeufe[player] ~= l then
				laufVerlassen(player)
				laufBeitreten(player, l)
			end
			return
		end
	end
	if laeufe[player] then
		laufVerlassen(player)
	end
	local ordner = Instance.new("Folder")
	ordner.Name = "Lauf_" .. player.Name
	local lauf = {
		nummer = nummer, aktiv = true, ordner = ordner, lager = {}, geoeffnet = {}, spieler = {},
		kontrollpunktNr = 0, boss = false, geschafft = false,
	}
	baut[player] = true
	local kopie = kopieNehmen(nummer, lauf, player)
	baut[player] = nil
	if not kopie then
		ordner:Destroy()
		nachricht:FireClient(player, "Alle Plätze in diesem Gebiet sind gerade belegt. Versuche es gleich noch einmal.")
		return
	end
	-- Inzwischen gegangen, gestorben oder schon woanders? Dann Kopie wieder freigeben.
	figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not player.Parent or not humanoid or humanoid.Health <= 0 or laeufe[player] then
		kopie.lauf = nil
		ordner:Destroy()
		return
	end
	local gebiet = kopie.gebiet
	lauf.kopie = kopie
	lauf.gebiet = gebiet
	lauf.kontrollpunkt = gebiet.start
	GebietBau.zuruecksetzen(gebiet)
	gebiet.ordner.Parent = workspace
	ordner.Parent = workspace
	for _, l in gebiet.lager do
		table.insert(lauf.lager, { pos = l.pos, elite = l.elite, erwacht = false })
	end
	if not laufBeitreten(player, lauf) then
		laufAufloesen(lauf)
		return
	end
	task.spawn(laufSteuern, lauf)
end

---------------------------------------------------------------------
-- STADTPORTAL (Taste T): zurück in die Stadt
---------------------------------------------------------------------
ReplicatedStorage.Remotes.ZurStadt.OnServerEvent:Connect(function(player)
	if laeufe[player] then
		laufVerlassen(player)
		zurLobby(player)
		nachricht:FireClient(player, "Zurück in der Stadt")
	end
end)

---------------------------------------------------------------------
-- WELTKARTE (Taste N / Wegpunkt-Stein): direkt zu einem Gebiet oder in die Stadt reisen
-- nummer = 0 → Stadt, sonst die Nummer des Gebiets in Einstellungen.Level.
-- Ein laufender Lauf endet dabei (wie beim Stadtportal). Gold und Beute bleiben.
-- Ist die eigene Gruppe schon im Zielgebiet, landet man bei ihr.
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
			laufVerlassen(player)
		end
		zurLobby(player)
		nachricht:FireClient(player, "Goldene Halle")
		return
	end
	if not Einstellungen.Level[nummer] then
		return
	end
	-- Gesperrt? Ist aber die Gruppe schon dort, darf man trotzdem mit (wie in großen Action-RPGs)
	local gruppeDort = false
	for _, m in Gruppen.mitglieder(player) do
		if m ~= player and laeufe[m] and laeufe[m].nummer == nummer then
			gruppeDort = true
		end
	end
	if (player:GetAttribute("Freigeschaltet") or 1) < nummer and not gruppeDort then
		nachricht:FireClient(player, "Gesperrt! Besiege zuerst den Boss von " .. Einstellungen.Level[nummer - 1].Name)
		return
	end
	letzteReise[player] = os.clock()
	-- Einen Moment warten: Falls man aus einer Endspiel-Karte kommt, räumt Endspiel.server.luau
	-- zuerst seine Attribute weg, danach setzen wir die neuen.
	task.wait()
	levelStarten(player, nummer)
end)

---------------------------------------------------------------------
-- GRUPPEN: "Zu Mitspieler reisen" (Gruppe.client.luau → GruppenDienst.server.luau → hier)
---------------------------------------------------------------------
Gruppen.dienstAnmelden({
	hat = function(player)
		return laeufe[player] ~= nil
	end,
	gleicherLauf = function(a, b)
		return laeufe[a] ~= nil and laeufe[a] == laeufe[b]
	end,
	verlassen = function(player)
		laufVerlassen(player)
	end,
	beitreten = function(player, ziel)
		local lauf = laeufe[ziel]
		if not lauf or not lauf.aktiv then
			return false
		end
		return laufBeitreten(player, lauf)
	end,
})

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
				-- Der Boss setzt sich erst zurück, wenn niemand aus der Gruppe mehr in der Arena kämpft
				task.delay(0.5, bossZuruecksetzen, l)
			end
		end)
	end)
end

Players.PlayerAdded:Connect(spielerVorbereiten)
for _, player in Players:GetPlayers() do
	spielerVorbereiten(player)
end

Players.PlayerRemoving:Connect(function(player)
	local lauf = laeufe[player]
	laufVerlassen(player)
	if lauf and lauf.aktiv then
		task.delay(0.5, bossZuruecksetzen, lauf)
	end
	letzteReise[player] = nil
	baut[player] = nil
end)
