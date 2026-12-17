-- Pruefung.server.luau
-- Die PRÜFUNG DER AHNEN: schaltet die Aufstiegsklassen frei (Daten in ReplicatedStorage/Aufstieg.luau).
--
-- Ablauf für den Spieler:
--   1. In der Stadt Taste U (Aufstieg) → Reiter "Prüfungen" → "Betreten" (oder über die Weltkarte).
--   2. Man steht in einer alten Ahnenhalle: ein runder Steinboden, Säulen mit Runen, Feuerschalen.
--   3. WELLEN: Vor jeder Welle legt sich ein neuer FLUCH auf die Prüfung (z. B. "Monster sind schneller").
--      Die Monster steigen aus Rissen am Rand. Alle besiegen → nächste Welle.
--   4. EHRE: Jeder Treffer kostet auch Ehre (Leiste oben). Ehre leer oder gestorben = Prüfung verloren.
--      Nach jeder Welle kommt etwas Ehre zurück. Also: ausweichen lohnt sich doppelt!
--   5. Am Ende kommt der WÄCHTER DER AHNEN (ein Boss mit roten Bodenwarnungen, Bosse.luau).
--   6. Geschafft (zum ersten Mal) → +2 Aufstiegspunkte. Nach der ersten Prüfung wählt man die Aufstiegsklasse.
--
-- Diese Datei ändert nichts an den Gebieten (Gebiete.server.luau) oder Karten (Endspiel.server.luau).
-- Sie benutzt nur die gleichen Bausteine: MonsterBauer, Bosse, Gefahren, Effekte.
--
-- Attribute für das Gerät (PruefungHud.client.luau):
--   PruefungAktiv (true/nil), PruefungName, PruefungWelle, PruefungWellen, Ehre (0–100),
--   PruefungFlueche (Text, eine Zeile pro Fluch), PruefungStatus ("Welle", "Waechter", "Geschafft", "Verloren")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Aufstieg = require(ReplicatedStorage.Aufstieg)
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Bauhelfer = require(script.Parent.Bauhelfer)
local Bosse = require(script.Parent.Bosse)
local Effekte = require(script.Parent.Effekte)
local Gefahren = require(script.Parent.Gefahren)
local MonsterBauer = require(script.Parent.MonsterBauer)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht
local block = Bauhelfer.block
local zufall = Random.new()

local LOBBY_START = Vector3.new(0, 0.5, 40) -- gleicher Startpunkt wie in Gebiete.server.luau
local PLAETZE = 6 -- so viele Prüfungen können gleichzeitig laufen (eine pro Spieler)
local RADIUS = 46 -- Größe der Halle
local RISS_RADIUS = 34 -- dort steigen die Monster aus dem Boden
local LICHT_GEBIET = 3 -- Licht und Wetter wie in der Dunklen Höhle (siehe Umgebung.client.luau)
local MAX_GLEICHZEITIG = 14 -- nie mehr Monster auf einmal (Leistung)

-- Farben der Ahnenhalle
local STEIN = Color3.fromRGB(78, 74, 70)
local STEIN_DUNKEL = Color3.fromRGB(46, 43, 41)
local GOLD = Color3.fromRGB(214, 170, 82)
local RUNE = Color3.fromRGB(120, 210, 255)

local laeufe = {} -- laeufe[player] = { nummer, aktiv, platz, ordner, mitte, flueche = { [id] = true }, ... }
local belegt = {} -- belegt[platz] = player

local function platzNehmen(player)
	for i = 1, PLAETZE do
		if not belegt[i] then
			belegt[i] = player
			return i
		end
	end
	return nil
end

-- Mitte (Boden) der Halle auf einem Platz: weit weg von Stadt, Gebieten (x > 0) und Karten
local function platzMitte(platz)
	return Vector3.new(-1400, 100, (platz - 1) * 320)
end

---------------------------------------------------------------------
-- DIE AHNENHALLE BAUEN (alles aus einfachen Teilen, eigener Entwurf)
---------------------------------------------------------------------
local function halleBauen(mitte, ordner)
	-- Runder Steinboden (ein liegender Zylinder) mit dunklerem Rand und einem Goldring
	block({
		Name = "Boden", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, RADIUS * 2, RADIUS * 2),
		CFrame = CFrame.new(mitte - Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = STEIN, Material = Enum.Material.Slate,
	}, ordner)
	block({
		Name = "Innenkreis", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 30, 30),
		CFrame = CFrame.new(mitte + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = STEIN_DUNKEL, Material = Enum.Material.Basalt, CanCollide = false,
	}, ordner)
	for i = 0, 35 do
		-- Goldring aus kurzen Stücken (ein Zylinder mit Loch geht mit einfachen Teilen nicht)
		local w = i / 36 * math.pi * 2
		local p = mitte + Vector3.new(math.cos(w), 0, math.sin(w)) * 15.5
		block({
			Name = "Goldring", Size = Vector3.new(0.6, 0.15, 2.8),
			CFrame = CFrame.lookAt(p + Vector3.new(0, 0.08, 0), p + Vector3.new(0, 0.08, 0) + Vector3.new(-math.sin(w), 0, math.cos(w))),
			Color = GOLD, Material = Enum.Material.Metal, CanCollide = false,
		}, ordner)
	end

	-- Mauer rundherum (niedrig, damit man die Säulen sieht) und eine unsichtbare hohe Wand
	local stuecke = 28
	for i = 0, stuecke - 1 do
		local w = (i + 0.5) / stuecke * math.pi * 2
		local p = mitte + Vector3.new(math.cos(w), 0, math.sin(w)) * (RADIUS + 1)
		local laenge = 2 * math.pi * (RADIUS + 1) / stuecke + 0.6
		local cf = CFrame.lookAt(p, p + Vector3.new(-math.sin(w), 0, math.cos(w)))
		block({ Name = "Mauer", Size = Vector3.new(3, 6, laenge), CFrame = cf + Vector3.new(0, 3, 0),
			Color = STEIN_DUNKEL, Material = Enum.Material.Cobblestone }, ordner)
		block({ Name = "Grenze", Size = Vector3.new(2, 40, laenge), CFrame = cf + Vector3.new(0, 20, 0),
			Transparency = 1, CanQuery = false }, ordner)
	end

	-- Acht Säulen mit leuchtenden Runen und vier Feuerschalen
	for i = 0, 7 do
		local w = i / 8 * math.pi * 2
		local p = mitte + Vector3.new(math.cos(w), 0, math.sin(w)) * (RADIUS - 4)
		block({ Name = "Saeule", Size = Vector3.new(4, 22, 4), CFrame = CFrame.new(p + Vector3.new(0, 11, 0)) * CFrame.Angles(0, w, 0),
			Color = STEIN, Material = Enum.Material.Limestone }, ordner)
		block({ Name = "Kapitell", Size = Vector3.new(5.5, 1.5, 5.5), CFrame = CFrame.new(p + Vector3.new(0, 22.5, 0)) * CFrame.Angles(0, w, 0),
			Color = GOLD, Material = Enum.Material.Metal }, ordner)
		local rune = block({ Name = "Rune", Size = Vector3.new(4.2, 3, 0.4),
			CFrame = CFrame.lookAt(p + Vector3.new(0, 9, 0), mitte + Vector3.new(0, 9, 0)) * CFrame.new(0, 0, -2),
			Color = RUNE, Material = Enum.Material.Neon, CanCollide = false }, ordner)
		rune:AddTag("PruefungRune")
		if i % 2 == 0 then
			local schale = block({ Name = "Feuerschale", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 4, 4),
				CFrame = CFrame.new(p + (mitte - p).Unit * 6 + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(60, 50, 40), Material = Enum.Material.Metal }, ordner)
			block({ Name = "Fuss", Size = Vector3.new(1, 3, 1), Position = schale.Position - Vector3.new(0, 2, 0),
				Color = Color3.fromRGB(60, 50, 40), Material = Enum.Material.Metal }, ordner)
			Bauhelfer.feuer(schale, 5)
		end
	end

	-- Altar in der Mitte: hier erscheint am Ende das Portal zurück
	block({ Name = "Altar", Size = Vector3.new(5, 2, 5), Position = mitte + Vector3.new(0, 1, 0),
		Color = STEIN_DUNKEL, Material = Enum.Material.Marble }, ordner)
	local stein = block({ Name = "Ahnenstein", Size = Vector3.new(1.4, 3, 1.4), CFrame = CFrame.new(mitte + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, math.rad(45), 0),
		Color = GOLD, Material = Enum.Material.Neon, CanCollide = false }, ordner)
	local licht = Instance.new("PointLight")
	licht.Color = GOLD
	licht.Range = 30
	licht.Brightness = 1.5
	licht.Parent = stein

	-- Risse im Boden: von dort kommen die Monster
	local risse = {}
	for i = 0, 5 do
		local w = (i + 0.5) / 6 * math.pi * 2
		local p = mitte + Vector3.new(math.cos(w), 0, math.sin(w)) * RISS_RADIUS
		block({ Name = "Riss", Size = Vector3.new(6, 0.1, 1.2), CFrame = CFrame.new(p + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, w, 0),
			Color = Color3.fromRGB(150, 40, 30), Material = Enum.Material.Neon, CanCollide = false }, ordner)
		table.insert(risse, p)
	end
	return risse
end

---------------------------------------------------------------------
-- HILFEN
---------------------------------------------------------------------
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

local HUD_ATTRIBUTE = { "PruefungAktiv", "PruefungName", "PruefungWelle", "PruefungWellen", "Ehre", "PruefungFlueche", "PruefungStatus" }

-- Prüfung beenden. ortBehalten = true, wenn der Spieler gleich woandershin reist (Weltkarte)
local function laufBeenden(player, ortBehalten)
	local lauf = laeufe[player]
	if not lauf then
		return
	end
	laeufe[player] = nil
	lauf.aktiv = false
	if lauf.ehreVerbindung then
		lauf.ehreVerbindung:Disconnect()
	end
	if not ortBehalten then
		player:SetAttribute("ImLevel", false)
		player:SetAttribute("Gebiet", 0)
	end
	for _, name in HUD_ATTRIBUTE do
		player:SetAttribute(name, nil)
	end
	task.defer(function()
		lauf.ordner:Destroy()
		belegt[lauf.platz] = nil
	end)
end

local function monsterZahl(lauf)
	local n = 0
	for _, m in lauf.ordner:GetChildren() do
		local h = m:IsA("Model") and m:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 and m:HasTag("Monster") then
			n += 1
		end
	end
	return n
end

local function fluecheText(lauf)
	local zeilen = {}
	for _, f in Aufstieg.Flueche do
		if lauf.flueche[f.Id] then
			table.insert(zeilen, f.Name .. ": " .. f.Text)
		end
	end
	return table.concat(zeilen, "\n")
end

-- Beschreibung eines Monsters für diese Prüfung (Werte aus dem Gebiet der Prüfung, mal Faktor, mal Flüche)
local function monsterDef(lauf, m)
	local P = Aufstieg.Pruefungen[lauf.nummer]
	local L = Einstellungen.Level[P.Level]
	local faktor = P.Faktor * (1 + (lauf.welle - 1) * 0.08) -- jede Welle etwas härter
	return {
		Name = m.Name, Rolle = m.Rolle, Farbe = m.Farbe, Augen = m.Augen,
		Leben = math.floor(L.MonsterLeben * (m.LebenFaktor or 1) * faktor * (if lauf.flueche.Steinhaut then 1.4 else 1)),
		Schaden = L.MonsterSchaden * (m.SchadenFaktor or 1) * faktor * (if lauf.flueche.Klingen then 1.25 else 1),
		Tempo = (m.Tempo or L.MonsterTempo) * (if lauf.flueche.Rasend then 1.25 else 1),
		Element = m.Element or "Koerper",
		Stufe = L.Stufe, Gold = math.max(1, L.GoldProMonster),
		Res = table.clone(L.Widerstand or {}),
		Staerkt = m.Staerkt,
	}
end

local function artWuerfeln(L)
	local summe = 0
	for _, m in L.Monster do
		summe += m.Anteil or 1
	end
	local wurf = zufall:NextNumber() * summe
	for _, m in L.Monster do
		wurf -= m.Anteil or 1
		if wurf <= 0 then
			return m
		end
	end
	return L.Monster[1]
end

---------------------------------------------------------------------
-- EHRE: sinkt, wenn man Leben verliert (Heilung bringt sie nicht zurück)
---------------------------------------------------------------------
local function ehreBeobachten(player, lauf)
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if lauf.ehreVerbindung then
		lauf.ehreVerbindung:Disconnect()
	end
	local vorher = humanoid.Health
	lauf.ehreVerbindung = humanoid.HealthChanged:Connect(function(jetzt)
		local verlust = vorher - jetzt
		vorher = jetzt
		if verlust <= 0 or not lauf.aktiv or lauf.ende or humanoid.MaxHealth <= 0 then
			return
		end
		local faktor = Aufstieg.Ehre.ProLebensProzent * (if lauf.flueche.Ehrlos then 1.5 else 1)
		local ehre = math.max(0, (player:GetAttribute("Ehre") or 0) - verlust / humanoid.MaxHealth * 100 * faktor)
		player:SetAttribute("Ehre", math.floor(ehre * 10) / 10)
		if ehre <= 0 then
			task.spawn(lauf.verlieren, "Deine Ehre ist aufgebraucht.")
		end
	end)
end

---------------------------------------------------------------------
-- WELLEN UND WÄCHTER
---------------------------------------------------------------------
local function welleSpielen(player, lauf)
	local P = Aufstieg.Pruefungen[lauf.nummer]
	local L = Einstellungen.Level[P.Level]
	-- Neuer Fluch (einer, der noch nicht wirkt)
	local frei = {}
	for _, f in Aufstieg.Flueche do
		if not lauf.flueche[f.Id] then
			table.insert(frei, f)
		end
	end
	if #frei > 0 then
		local f = frei[zufall:NextInteger(1, #frei)]
		lauf.flueche[f.Id] = true
		player:SetAttribute("PruefungFlueche", fluecheText(lauf))
		nachricht:FireClient(player, "Welle " .. lauf.welle .. " von " .. P.Wellen .. "\nNeuer Fluch: " .. f.Name .. "\n" .. f.Text)
	end
	player:SetAttribute("PruefungWelle", lauf.welle)
	player:SetAttribute("PruefungStatus", "Welle")
	task.wait(2.5)

	local anzahl = 7 + lauf.welle * 2 + lauf.nummer
	local magischChance = (0.08 + lauf.welle * 0.03) * (if lauf.flueche.Elite then 2.5 else 1)
	local seltenChance = (0.02 + lauf.welle * 0.01) * (if lauf.flueche.Elite then 3 else 1)
	local gerufen = 0
	while lauf.aktiv and not lauf.ende and gerufen < anzahl do
		-- in kleinen Schüben aus den Rissen, nie zu viele gleichzeitig
		if monsterZahl(lauf) < MAX_GLEICHZEITIG then
			local riss = lauf.risse[zufall:NextInteger(1, #lauf.risse)]
			local schub = math.min(anzahl - gerufen, zufall:NextInteger(3, 5))
			for _ = 1, schub do
				local d = monsterDef(lauf, artWuerfeln(L))
				local wurf = zufall:NextNumber()
				if wurf < seltenChance then
					d = MonsterBauer.eliteMachen(d, 3)
				elseif wurf < seltenChance + magischChance then
					d = MonsterBauer.eliteMachen(d, 2)
				end
				local p = riss + Vector3.new(zufall:NextNumber(-4, 4), 0, zufall:NextNumber(-4, 4))
				Effekte.ring(p, if d.Elite then 5 else 3, Color3.fromRGB(150, 40, 30))
				MonsterBauer.erstellen(p, d, lauf.ordner)
				gerufen += 1
			end
		end
		task.wait(2.2)
	end
	-- warten, bis alle besiegt sind
	while lauf.aktiv and not lauf.ende and monsterZahl(lauf) > 0 do
		task.wait(0.5)
	end
	if not lauf.aktiv or lauf.ende then
		return false
	end
	player:SetAttribute("Ehre", math.min(Aufstieg.Ehre.Start, (player:GetAttribute("Ehre") or 0) + Aufstieg.Ehre.NachWelle))
	traenkeAuffuellen(player)
	nachricht:FireClient(player, "Welle geschafft!\n+" .. Aufstieg.Ehre.NachWelle .. " Ehre, Tränke aufgefüllt")
	task.wait(3)
	return true
end

-- Glutboden-Fluch: alle paar Sekunden brennt ein Kreis unter dem Spieler
local function glutbodenSteuern(player, lauf)
	while lauf.aktiv and not lauf.ende do
		task.wait(5)
		if lauf.flueche.Glutboden and lauf.aktiv and not lauf.ende then
			local wurzel = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if wurzel then
				local P = Aufstieg.Pruefungen[lauf.nummer]
				local L = Einstellungen.Level[P.Level]
				local p = Vector3.new(wurzel.Position.X, lauf.mitte.Y, wurzel.Position.Z)
				task.spawn(Gefahren.kreisAngriff, p, 6, 1.4, L.MonsterSchaden * P.Faktor * 1.5, "Glut")
			end
		end
	end
end

local function waechterKampf(player, lauf)
	local P = Aufstieg.Pruefungen[lauf.nummer]
	local L = Einstellungen.Level[P.Level]
	player:SetAttribute("PruefungStatus", "Waechter")
	-- Die Runen färben sich rot
	for _, rune in lauf.ordner:GetDescendants() do
		if rune:HasTag("PruefungRune") then
			rune.Color = Color3.fromRGB(255, 70, 50)
		end
	end
	task.wait(2)
	if not lauf.aktiv or lauf.ende then
		return
	end
	local leben = 9 + lauf.nummer * 1.5
	local def = {
		Name = "Der Ahnenwächter", Rolle = "Stuermer",
		Farbe = Color3.fromRGB(70, 64, 58), Augen = Color3.fromRGB(120, 210, 255),
		Leben = math.floor(L.MonsterLeben * P.Faktor * leben * (if lauf.flueche.Steinhaut then 1.25 else 1)),
		Schaden = L.MonsterSchaden * P.Faktor * 1.5 * (if lauf.flueche.Klingen then 1.15 else 1),
		BossLebenFaktor = leben, BossSchadenFaktor = 1.5,
		Tempo = L.MonsterTempo, Groesse = Einstellungen.BossGroesse,
		Element = "Koerper", Stufe = L.Stufe,
		Gold = L.GoldProMonster * Einstellungen.BossGoldFaktor,
		Res = {},
		Boss = true, BeuteChance = 1, MindestSeltenheit = 3, Anzahl = 2 + lauf.nummer, ErfahrungFaktor = 3,
		Angriffe = { "Stampfer", "Bodenlinie", "Sprung" },
	}
	local boss = MonsterBauer.erstellen(lauf.mitte + Vector3.new(0, 0, -RADIUS * 0.4), def, lauf.ordner)
	Bosse.steuern(boss, def, { mitte = lauf.mitte, radius = RADIUS - 6, ordner = lauf.ordner, spieler = player })
	local humanoid = boss:FindFirstChildOfClass("Humanoid")
	while lauf.aktiv and not lauf.ende and humanoid.Health > 0 and boss.Parent do
		task.wait(0.3)
	end
	if lauf.aktiv and not lauf.ende then
		lauf.gewinnen()
	end
end

---------------------------------------------------------------------
-- PRÜFUNG STARTEN
---------------------------------------------------------------------
local function pruefungStarten(player, nummer)
	local P = Aufstieg.Pruefungen[nummer]
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not P or not humanoid or humanoid.Health <= 0 or not figur:FindFirstChild("HumanoidRootPart") then
		return
	end
	if player:GetAttribute("ImLevel") or laeufe[player] then
		nachricht:FireClient(player, "Prüfungen kann man nur aus der Stadt betreten")
		return
	end
	local offen, grund = Aufstieg.pruefungOffen(nummer, {
		Freigeschaltet = player:GetAttribute("Freigeschaltet"), Stufe = player:GetAttribute("Stufe"),
		Pruefungen = player:GetAttribute("Pruefungen"),
	})
	if not offen then
		nachricht:FireClient(player, "Noch verschlossen:\n" .. tostring(grund))
		return
	end
	local platz = platzNehmen(player)
	if not platz then
		nachricht:FireClient(player, "Alle Ahnenhallen sind gerade besetzt. Versuche es gleich noch einmal.")
		return
	end

	local mitte = platzMitte(platz)
	local ordner = Instance.new("Folder")
	ordner.Name = "Pruefung_" .. player.Name
	ordner.Parent = workspace
	local lauf = { nummer = nummer, aktiv = true, platz = platz, ordner = ordner, mitte = mitte, flueche = {}, welle = 0 }
	lauf.risse = halleBauen(mitte, ordner)
	laeufe[player] = lauf

	-- Ende der Prüfung (verloren oder gewonnen). Nur einmal.
	function lauf.verlieren(grundText)
		if lauf.ende or not lauf.aktiv then
			return
		end
		lauf.ende = true
		player:SetAttribute("PruefungStatus", "Verloren")
		nachricht:FireClient(player, "PRÜFUNG VERLOREN\n" .. grundText .. "\nVersuche es noch einmal (Taste U)")
		for _, m in ordner:GetChildren() do
			if m:IsA("Model") and m:HasTag("Monster") then
				m:Destroy()
			end
		end
		task.wait(4)
		if laeufe[player] == lauf then
			laufBeenden(player)
			zurLobby(player)
		end
	end
	function lauf.gewinnen()
		if lauf.ende then
			return
		end
		lauf.ende = true
		player:SetAttribute("PruefungStatus", "Geschafft")
		local erstesMal = (player:GetAttribute("Pruefungen") or 0) < nummer
		local text = P.Name .. " GESCHAFFT!"
		if erstesMal then
			player:SetAttribute("Pruefungen", nummer)
			text ..= "\n+" .. Aufstieg.PunkteProPruefung .. " Aufstiegspunkte"
			if (player:GetAttribute("Aufstieg") or "") == "" then
				text ..= "\nWähle jetzt deine Aufstiegsklasse!"
			else
				text ..= "\nVerteile sie mit Taste U"
			end
		end
		nachricht:FireClient(player, text)
		for _, rune in ordner:GetDescendants() do
			if rune:HasTag("PruefungRune") then
				rune.Color = GOLD
			end
		end
		-- Portal zurück in die Stadt über dem Altar
		local portal = block({
			Name = "Heimportal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 8, 8),
			CFrame = CFrame.new(mitte + Vector3.new(0, 6.5, 6)) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false,
		}, ordner)
		Bauhelfer.schild(portal, "Zurück in die Stadt", 6)
		portal.Touched:Connect(function(teil)
			if Players:GetPlayerFromCharacter(teil.Parent) == player and laeufe[player] == lauf then
				laufBeenden(player)
				zurLobby(player)
			end
		end)
	end

	-- Erst die Prüfungs-Angaben, dann ImLevel/Gebiet (so zeigen Tafel und Karte gleich das Richtige)
	player:SetAttribute("PruefungAktiv", true)
	player:SetAttribute("PruefungName", P.Name)
	player:SetAttribute("ImLevel", true)
	player:SetAttribute("Gebiet", LICHT_GEBIET)
	player:SetAttribute("PruefungWelle", 0)
	player:SetAttribute("PruefungWellen", P.Wellen)
	player:SetAttribute("PruefungFlueche", "")
	player:SetAttribute("Ehre", Aufstieg.Ehre.Start)
	traenkeAuffuellen(player)
	player:SetAttribute("Mana", player:GetAttribute("W_Mana") or Einstellungen.StartMana)
	local start = mitte + Vector3.new(0, 3, RADIUS - 12)
	figur:PivotTo(CFrame.lookAt(start, Vector3.new(mitte.X, start.Y, mitte.Z)))
	ehreBeobachten(player, lauf)
	nachricht:FireClient(player, P.Name .. " der Ahnen\nÜberstehe " .. P.Wellen .. " Wellen und besiege den Wächter.\nJeder Treffer kostet Ehre!")

	task.spawn(glutbodenSteuern, player, lauf)
	task.spawn(function()
		task.wait(4)
		for welle = 1, P.Wellen do
			lauf.welle = welle
			if not welleSpielen(player, lauf) then
				return
			end
		end
		waechterKampf(player, lauf)
	end)
end

Remotes.PruefungStarten.OnServerEvent:Connect(function(player, nummer)
	if typeof(nummer) ~= "number" or nummer ~= nummer then
		return
	end
	pruefungStarten(player, math.floor(nummer))
end)

---------------------------------------------------------------------
-- VERLASSEN: Stadtportal (T), Weltkarte, Tod, Spiel verlassen
-- (Gebiete.server.luau und Endspiel.server.luau hören auf dieselben Remotes, kümmern sich aber nur um ihre Läufe)
---------------------------------------------------------------------
Remotes.ZurStadt.OnServerEvent:Connect(function(player)
	local lauf = laeufe[player]
	if lauf then
		local geschafft = lauf.ende and player:GetAttribute("PruefungStatus") == "Geschafft"
		laufBeenden(player)
		zurLobby(player)
		nachricht:FireClient(player, if geschafft then "Zurück in der Stadt" else "Prüfung abgebrochen")
	end
end)
Remotes.Reisen.OnServerEvent:Connect(function(player, nummer)
	if not laeufe[player] or typeof(nummer) ~= "number" then
		return
	end
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	-- In die Stadt: hier beenden. In ein Gebiet: Gebiete.server.luau setzt den Ort selbst.
	laufBeenden(player, nummer ~= 0)
	if nummer == 0 then
		zurLobby(player)
	end
end)

local function spielerVorbereiten(player)
	player.CharacterAdded:Connect(function(figur)
		local humanoid = figur:WaitForChild("Humanoid")
		-- Nach dem Tod in der Prüfung: zurück in die Stadt (die Prüfung ist dann schon verloren)
		local lauf = laeufe[player]
		if lauf then
			laufBeenden(player)
		end
		humanoid.Died:Connect(function()
			local l = laeufe[player]
			if l and not l.ende then
				task.spawn(l.verlieren, "Du bist gefallen.")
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
end)

-- Monster, die aus der Halle fallen (z. B. durch Rückstoß über die Mauer), werden entfernt,
-- damit die Welle nicht hängen bleibt.
task.spawn(function()
	while true do
		task.wait(2)
		for _, lauf in laeufe do
			for _, m in lauf.ordner:GetChildren() do
				local wurzel = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart")
				if wurzel and ((wurzel.Position - lauf.mitte) * Vector3.new(1, 0, 1)).Magnitude > RADIUS + 10
					or wurzel and wurzel.Position.Y < lauf.mitte.Y - 30 then
					m:Destroy()
				end
			end
		end
	end
end)
