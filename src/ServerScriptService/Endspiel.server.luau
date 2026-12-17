-- Endspiel.server.luau
-- Das ENDSPIEL: Atlas und Karten (Plan: ideen/endspiel-masterprompt.md).
--
-- Ablauf für den Spieler:
--   1. Den Glutkönig (letzter Boss von Akt I) besiegen → Reiter "Endspiel" auf der Weltkarte wird frei,
--      und man bekommt drei Karten der Stufe 1 geschenkt.
--   2. Weltkarte (N) → Endspiel: einen offenen Knoten anklicken, eine Karte aus dem Kartenbeutel wählen,
--      "Karte öffnen". Das geht nur in der Stadt.
--   3. Der Server baut ein ZUFÄLLIGES Gebiet aus den Bausteinen von Akt I (Landschaft und Monster passen
--      zum Knoten, Form und Aufteilung sind jedes Mal neu) und schickt den Spieler hinein.
--   4. Ziel der Karte:
--        * normaler Knoten: alle markierten SELTENEN Monster (gelbe Anführer) besiegen
--        * Knoten mit Totenkopf: den KARTENBOSS besiegen
--        * Festung: den Wächter besiegen (gibt einen Kernsplitter)
--        * Weltenriss: den Endboss besiegen (braucht alle drei Kernsplitter)
--   5. Geschafft → der Knoten ist abgeschlossen, alle Nachbarn werden offen, Portal zurück in die Stadt.
--      Stirbt man zu oft (Versuche), ist die Karte verloren.
-- Monster in Karten lassen neue Karten fallen. Höhere Stufe = stärkere Monster, bessere Beute.
-- GRUPPEN: Mitspieler können über die Gruppenleiste ("Zu … reisen") in die Karte nachkommen.
-- Sie verbrauchen keine eigene Karte, bekommen aber ihre eigene Beute; die Monster werden stärker.
-- Der Atlas-Fortschritt zählt für den, dem die Karte gehört (lauf.besitzer).
--
-- Diese Datei ändert nichts an den Gebieten von Akt I (Gebiete.server.luau). Sie benutzt nur die
-- gleichen Bausteine: GebietBau (Landschaft), MonsterBauer (Monster), Bosse (Bosskampf), Beute.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Atlas = require(ReplicatedStorage.Atlas)
local BossDaten = require(ReplicatedStorage.BossDaten)
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Karten = require(ReplicatedStorage.Karten)
local UiStil = require(ReplicatedStorage.UiStil)
local Bauhelfer = require(script.Parent.Bauhelfer)
local Beute = require(script.Parent.Beute)
local Bosse = require(script.Parent.Bosse)
local Charakter = require(script.Parent.Charakter)
local Effekte = require(script.Parent.Effekte)
local GebietBau = require(script.Parent.GebietBau)
local Gruppen = require(script.Parent.Gruppen)
local Gruppenregeln = require(ReplicatedStorage.Gruppenregeln)
local Gefahren = require(script.Parent.Gefahren)
local MonsterBauer = require(script.Parent.MonsterBauer)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht
local block = Bauhelfer.block
local zufall = Random.new()

local LOBBY_START = Vector3.new(0, 0.5, 40) -- gleicher Startpunkt wie in Gebiete.server.luau
local PLAETZE = 6 -- so viele Karten können gleichzeitig offen sein (ein Platz pro Spieler)

---------------------------------------------------------------------
-- SPIELERDATEN: Kartenbeutel und Atlas-Fortschritt (JSON-Attribute, gespeichert von Spielerdaten)
---------------------------------------------------------------------
local function beutelLesen(player)
	local liste = Inventar.json(player, "Karten")
	local sauber = {}
	for _, k in liste do
		if Karten.gueltig(k) then
			k.M = k.M or {}
			k.S = k.S or 1
			table.insert(sauber, k)
		end
	end
	return sauber
end
local function beutelSchreiben(player, liste)
	Inventar.jsonSchreiben(player, "Karten", liste)
end
local function standLesen(player)
	return Atlas.stand(Inventar.json(player, "Atlas"))
end
local function standSchreiben(player, stand)
	Inventar.jsonSchreiben(player, "Atlas", stand)
end
local function endspielFrei(player)
	return (player:GetAttribute("Freigeschaltet") or 1) >= Atlas.FREI_AB
end

-- Karte in den Beutel legen. false = Beutel voll.
local function karteGeben(player, karte)
	local liste = beutelLesen(player)
	if #liste >= Karten.BeutelPlaetze then
		return false
	end
	table.insert(liste, karte)
	beutelSchreiben(player, liste)
	return true
end

---------------------------------------------------------------------
-- KARTEN FALLEN LASSEN (eigenes Aussehen: eine aufgerollte Karte mit Silberrand)
---------------------------------------------------------------------
local beuteOrdner = workspace:FindFirstChild("Beute")
if not beuteOrdner then
	beuteOrdner = Instance.new("Folder")
	beuteOrdner.Name = "Beute"
	beuteOrdner.Parent = workspace
end

local function karteFallenLassen(position, besitzer, karte)
	local farbe = Karten.farbe(karte)
	local modell = Instance.new("Model")
	modell.Name = "Beute_Karte"
	modell:SetAttribute("Beute", "Karte") -- der Beutefilter zeigt Karten immer an
	if besitzer then
		modell:SetAttribute("Besitzer", besitzer.UserId) -- andere Spieler sehen fremde Beute nicht
	end
	modell:SetAttribute("Wichtig", "sehr")

	local ziel = position + Vector3.new(zufall:NextNumber(-3, 3), 0, zufall:NextNumber(-3, 3))
	local zone = Instance.new("Part")
	zone.Name = "Zone"
	zone.Size = Vector3.new(4, 4, 4)
	zone.Position = ziel + Vector3.new(0, 2, 0)
	zone.Anchored = true
	zone.CanCollide = false
	zone.CanQuery = false
	zone.Transparency = 1
	zone.Parent = modell

	-- Die Rolle: heller Zylinder mit zwei silbernen Enden
	local rolle = Instance.new("Part")
	rolle.Name = "Aussehen"
	rolle.Shape = Enum.PartType.Cylinder
	rolle.Size = Vector3.new(2.2, 0.7, 0.7)
	rolle.Anchored = true
	rolle.CanCollide = false
	rolle.CanQuery = false
	rolle.CanTouch = false
	rolle.Color = Color3.fromRGB(225, 210, 175)
	rolle.Material = Enum.Material.SmoothPlastic
	rolle.CFrame = CFrame.new(position + Vector3.new(0, 2, 0))
	rolle.Parent = modell
	for _, x in { -1.15, 1.15 } do
		local kappe = Instance.new("Part")
		kappe.Name = "Kappe"
		kappe.Shape = Enum.PartType.Cylinder
		kappe.Size = Vector3.new(0.2, 0.9, 0.9)
		kappe.CanCollide = false
		kappe.CanQuery = false
		kappe.CanTouch = false
		kappe.Massless = true
		kappe.Color = farbe
		kappe.Material = Enum.Material.Neon
		kappe.CFrame = rolle.CFrame * CFrame.new(x, 0, 0)
		local naht = Instance.new("WeldConstraint")
		naht.Part0 = rolle
		naht.Part1 = kappe
		naht.Parent = kappe
		kappe.Parent = modell
	end
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = 12
	licht.Brightness = 2
	licht.Parent = rolle
	-- Lichtsäule: Karten sieht man immer von weitem
	local saeule = Instance.new("Part")
	saeule.Name = "Lichtsaeule"
	saeule.Size = Vector3.new(0.5, 34, 0.5)
	saeule.Position = ziel + Vector3.new(0, 17, 0)
	saeule.Anchored = true
	saeule.CanCollide = false
	saeule.CanTouch = false
	saeule.CanQuery = false
	saeule.Color = Color3.fromRGB(235, 235, 255)
	saeule.Material = Enum.Material.Neon
	saeule.Transparency = 0.45
	saeule.Parent = modell

	local name = Karten.name(karte) .. (if karte.S == 3 then " (selten)" elseif karte.S == 2 then " (magisch)" else "")
	local gui = UiStil.namensschild(zone, name, {
		name = "Namensschild", hoehe = 1.8, farbe = farbe:Lerp(Color3.new(1, 1, 1), 0.2), randFarbe = Color3.fromRGB(235, 235, 255),
		groesse = 18, gross = false, immerVorne = true, maxDistanz = 140,
	})
	local platte = gui:FindFirstChild("Platte")
	if platte then
		platte.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
		if platte:FindFirstChild("Rand") then
			platte.Rand.Thickness = 2
		end
	end
	rolle:AddTag("Beute") -- Schwebe-Animation auf dem Gerät
	modell.Parent = beuteOrdner

	-- kleiner Sprung zur Landestelle
	TweenService:Create(rolle, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(zone.Position - Vector3.new(0, 1, 0)) * CFrame.Angles(0, zufall:NextNumber(0, 6.28), 0),
	}):Play()

	local fertig = false
	local letzteWarnung = 0
	zone.Touched:Connect(function(teil)
		local player = Players:GetPlayerFromCharacter(teil.Parent)
		if fertig or player ~= besitzer then
			return
		end
		if karteGeben(player, karte) then
			fertig = true
			modell:Destroy()
			nachricht:FireClient(player, "Gefunden: " .. name)
		elseif os.clock() - letzteWarnung > 3 then
			letzteWarnung = os.clock()
			nachricht:FireClient(player, "Kartenbeutel voll! Verschmelze oder wirf Karten weg (Weltkarte → Endspiel).")
		end
	end)
	task.delay(Einstellungen.BeuteLebensdauer * 2, function()
		if modell.Parent then
			modell:Destroy()
		end
	end)
end

-- Würfelt die Stufe einer gefundenen Karte
local function fundStufe(basis, istBoss, stand)
	local hoch = (if istBoss then Karten.StufeHoch.Boss else Karten.StufeHoch.Normal) + Atlas.bonusWert(stand, "Hoch") / 100
	local stufe = basis
	if zufall:NextNumber() < hoch then
		stufe += 1
		if istBoss and zufall:NextNumber() < Karten.StufeHoch.ZweiHoch then
			stufe += 1
		end
	end
	return math.clamp(stufe, 1, Karten.MaxStufe)
end
local function fundSeltenheit(stand)
	if zufall:NextNumber() < Atlas.bonusWert(stand, "Selten") / 100 then
		return 3
	end
	return nil -- nach den normalen Anteilen
end

---------------------------------------------------------------------
-- PLÄTZE für Kartengebiete (weit weg von allem anderen)
---------------------------------------------------------------------
local belegt = {} -- [platz] = player
local function platzNehmen(player)
	for i = 1, PLAETZE do
		if not belegt[i] then
			belegt[i] = player
			return i
		end
	end
	return nil
end
local function platzUrsprung(platz)
	return Vector3.new(1400 * (8 + platz), 100, 0)
end

-- Terrain eines Kartengebiets wegräumen (in Stücken, damit kein Aufruf zu groß wird)
local function terrainLeeren(bereich)
	local terrain = workspace.Terrain
	local m, g = bereich.mitte, bereich.groesse
	local STUECK = 128
	local n = 0
	for x = -g.X / 2, g.X / 2, STUECK do
		for zz = -g.Z / 2, g.Z / 2, STUECK do
			pcall(function()
				terrain:FillBlock(CFrame.new(m + Vector3.new(x + STUECK / 2, 0, zz + STUECK / 2)), Vector3.new(STUECK, g.Y, STUECK), Enum.Material.Air)
			end)
			n += 1
			if n % 6 == 0 then
				task.wait()
			end
		end
	end
end

---------------------------------------------------------------------
-- NAMEN der Kartenbosse (eigene Namen, je Landschaft)
---------------------------------------------------------------------
local BOSSNAMEN = {
	Felder = { "Der Krähenvogt", "Mutter Sense", "Der Pflugreißer", "Hagor, der Strohkönig" },
	Moor = { "Die Ertränkte Braut", "Schlickvater Ommo", "Der Irrlichthirte", "Moderzunge" },
	Hoehle = { "Die Kristallwitwe", "Der Stollenkönig", "Echo ohne Stimme", "Graumaul" },
	Glut = { "Der Schlackenfürst", "Ascheherz", "Die Brandmutter", "Sengzahn" },
}

---------------------------------------------------------------------
-- LÄUFE in Karten
---------------------------------------------------------------------
-- laeufe[player] = { knoten, karte, w (Kartenwerte), stand, L (Gebietsdaten), gebiet, ordner, platz,
--   aktiv, lager, ziel (Liste seltener Anführer), versuche, kontrollpunkt, kontrollpunktNr,
--   boss, geschafft, geoeffnet, bossDef }
local laeufe = {}
local baut = {} -- [player] = true, solange eine Karte gebaut wird

local LAUF_ATTRIBUTE = {
	"RaeumeGesamt", "RaeumeGeschafft", "RaumStatus", "NebenGesamt", "NebenGefunden", "Checkpoint",
	"KarteName", "KarteStufe", "KarteZiel", "KarteZielGesamt", "KarteZielGeschafft", "KarteVersuche", "KarteMods", "AtlasKnoten", "Gebietskarte",
}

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

-- Lauf beenden. ortBehalten = true, wenn der Spieler gleich woandershin reist (Weltkarte):
-- dann setzen wir ImLevel/Gebiet nicht zurück, das macht das Ziel selbst.
-- Mit Gruppen: Der Spieler verlässt die Karte. Erst wenn niemand mehr drin ist, wird sie abgebaut.
local function laufBeenden(player, ortBehalten)
	local lauf = laeufe[player]
	if not lauf then
		return
	end
	laeufe[player] = nil
	local i = table.find(lauf.spieler, player)
	if i then
		table.remove(lauf.spieler, i)
	end
	if not ortBehalten then
		player:SetAttribute("ImLevel", false)
		player:SetAttribute("Gebiet", 0)
	end
	for _, name in LAUF_ATTRIBUTE do
		player:SetAttribute(name, nil)
	end
	if #lauf.spieler > 0 then
		return -- die anderen spielen weiter
	end
	lauf.aktiv = false
	-- Aufräumen im Hintergrund (Monster, Landschaft, Terrain), danach ist der Platz wieder frei
	if lauf.grundriss then
		lauf.grundriss:Destroy()
	end
	task.spawn(function()
		lauf.ordner:Destroy()
		if lauf.gebiet then
			lauf.gebiet.ordner:Destroy()
			if lauf.gebiet.bereich then
				terrainLeeren(lauf.gebiet.bereich)
			end
		end
		belegt[lauf.platz] = nil
	end)
end

-- Nachricht / Attribut an alle Spieler einer Karte
local function anAlle(lauf, text)
	for _, p in lauf.spieler do
		nachricht:FireClient(p, text)
	end
end
local function alleSetzen(lauf, name, wert)
	for _, p in lauf.spieler do
		p:SetAttribute(name, wert)
	end
end

local function monsterImLauf(lauf)
	local anzahl = 0
	for _, m in CollectionService:GetTagged("Monster") do
		if m:IsDescendantOf(lauf.ordner) then
			anzahl += 1
		end
	end
	return anzahl
end

-- Gesamtwerte eines Laufs (Karte + Atlas-Boni)
local function beuteFaktoren(lauf)
	local stand = lauf.stand
	return {
		menge = lauf.w.Menge + Atlas.bonusWert(stand, "Menge"),
		seltenheit = lauf.w.Seltenheit + Atlas.bonusWert(stand, "Seltenheit"),
		gold = 1 + Atlas.bonusWert(stand, "Gold") / 100,
		erfahrung = 1 + Atlas.bonusWert(stand, "Erfahrung") / 100,
	}
end

-- Beute-Werte eines Monsters an die Karte anpassen (nachdem es evtl. magisch/selten gemacht wurde)
local function beuteAnpassen(lauf, d)
	local f = beuteFaktoren(lauf)
	d.BeuteChance = (d.BeuteChance or Einstellungen.BeuteChance) * (1 + f.menge / 100)
	if zufall:NextNumber() < f.seltenheit / 250 then
		d.MindestSeltenheit = math.max(d.MindestSeltenheit or 1, 2)
	end
	d.Gold = math.max(1, math.floor((d.Gold or 1) * f.gold))
	d.ErfahrungMal = (d.ErfahrungMal or 1) * f.erfahrung
	return d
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
local function artMitRolle(L, rolle)
	local passend = {}
	for _, m in L.Monster do
		if m.Rolle == rolle then
			table.insert(passend, m)
		end
	end
	return if #passend > 0 then passend[zufall:NextInteger(1, #passend)] else nil
end

-- Grundbeschreibung eines Monsters in der Karte
local function monsterDef(lauf, m)
	local L, w = lauf.L, lauf.w
	local gefahr = 1 + lauf.kontrollpunktNr * Einstellungen.GefahrProKontrollpunkt
	-- mehr Spieler in der Karte = stärkere Monster (Gruppenregeln.luau)
	local gruppeLeben, gruppeSchaden = Gruppenregeln.monsterFaktor(#lauf.spieler)
	local res = table.clone(L.Widerstand or {})
	if w.Widerstand > 0 then
		for _, e in { "Glut", "Frost", "Sturm" } do
			res[e] = (res[e] or 0) + w.Widerstand
		end
	end
	local d = {
		Name = m.Name, Rolle = m.Rolle, Farbe = m.Farbe, Augen = m.Augen,
		Leben = math.floor(L.MonsterLeben * (m.LebenFaktor or 1) * (1 + w.Leben / 100) * gefahr * gruppeLeben),
		Schaden = L.MonsterSchaden * (m.SchadenFaktor or 1) * (1 + w.Schaden / 100) * gefahr * gruppeSchaden,
		GruppenFaktor = gruppeLeben,
		Tempo = (m.Tempo or L.MonsterTempo) * (1 + w.Tempo / 100),
		Element = w.Element or m.Element or "Koerper",
		Stufe = L.Stufe, Gold = L.GoldProMonster,
		Res = res, Staerkt = m.Staerkt,
	}
	-- "Explosionen": ein Teil der Monster birst beim Tod
	if w.Explosionen > 0 and zufall:NextNumber() * 100 < w.Explosionen then
		d.EliteMods = { "Berstend" }
	end
	return d
end

-- Macht ein Monster magisch (2) oder selten (3), mit den Extras der Karte
local function elite(lauf, d, stufe)
	local e = MonsterBauer.eliteMachen(d, stufe)
	if stufe == 3 then
		local function modDazu(name)
			if not table.find(e.EliteMods, name) and MonsterBauer.EliteMods[name] then
				table.insert(e.EliteMods, name)
				MonsterBauer.EliteMods[name](e)
			end
		end
		if lauf.w.Vampire then
			modDazu("Vampirisch")
		end
		if lauf.w.Elite then
			modDazu(MonsterBauer.EliteNamen[zufall:NextInteger(1, #MonsterBauer.EliteNamen)])
		end
	end
	-- "Berstend" aus der Karte bleibt erhalten
	if d.EliteMods and table.find(d.EliteMods, "Berstend") and not table.find(e.EliteMods, "Berstend") then
		table.insert(e.EliteMods, "Berstend")
	end
	return e
end

---------------------------------------------------------------------
-- KARTEN-FUNDE: jedes Monster im Lauf kann beim Tod eine Karte fallen lassen
---------------------------------------------------------------------
local function monsterBeobachten(lauf, monster)
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.Died:Connect(function()
		if not lauf.aktiv then
			return
		end
		local wurzel = monster:FindFirstChild("HumanoidRootPart")
		if not wurzel then
			return
		end
		local stufeElite = monster:GetAttribute("Elite") or 1
		local istBoss = monster:GetAttribute("Boss") == true
		local chance = if istBoss then 0 else Karten.FundChance[math.clamp(stufeElite, 1, 3)]
		chance *= (1 + Atlas.bonusWert(lauf.stand, "Fund") / 100) * (1 + beuteFaktoren(lauf).menge / 200)
		-- Jeder Mitspieler in der Nähe würfelt für sich (eigene Beute)
		local id = monster:GetAttribute("LetzterAngreifer")
		local angreifer = id and Players:GetPlayerByUserId(id)
		local liste = if angreifer and laeufe[angreifer] == lauf then Gruppen.empfaenger(angreifer, wurzel.Position) else { lauf.besitzer }
		for _, p in liste do
			if laeufe[p] == lauf and zufall:NextNumber() < chance then
				local basis = if lauf.knoten.endboss then Karten.MaxStufe else lauf.karte.T
				karteFallenLassen(wurzel.Position - Vector3.new(0, 2, 0), p,
					Karten.wuerfeln(fundStufe(basis, false, lauf.stand), fundSeltenheit(lauf.stand)))
			end
		end
	end)
end

---------------------------------------------------------------------
-- ZIEL: Fortschritt anzeigen und prüfen
---------------------------------------------------------------------
local kartenGeschafft -- unten
local kartenAttributeSetzen -- unten

local function zielAktualisieren(lauf)
	local geschafft = 0
	for _, z in lauf.ziel do
		if z.besiegt then
			geschafft += 1
		end
	end
	alleSetzen(lauf, "KarteZielGeschafft", geschafft)
	if not lauf.knoten.boss and not lauf.knoten.festung and not lauf.knoten.endboss
		and geschafft >= #lauf.ziel and not lauf.geschafft then
		kartenGeschafft(lauf, nil)
	end
end

---------------------------------------------------------------------
-- MONSTER-PACKS (wie in den Gebieten von Akt I, plus die Eigenschaften der Karte)
---------------------------------------------------------------------
local function packArtWuerfeln(lauf)
	local anteile = table.clone(lauf.L.Packs or { Gemischt = 1 })
	if lauf.w.Horden then
		anteile.Horde = (anteile.Horde or 1) * 3
	end
	if lauf.w.Rufer then
		anteile.Rufer = (anteile.Rufer or 1) * 3
	end
	local summe = 0
	for _, art in Einstellungen.PackArten do
		summe += anteile[art] or 0
	end
	local wurf = zufall:NextNumber() * summe
	for _, art in Einstellungen.PackArten do
		wurf -= anteile[art] or 0
		if wurf <= 0 then
			return art
		end
	end
	return "Gemischt"
end

local function lagerErwecken(lauf, lager, spielerPos)
	local L, w = lauf.L, lauf.w
	local art = if lager.zielNr or lager.elite then "Selten" else packArtWuerfeln(lauf)
	local groesse = (1 + (w.Packgroesse + Atlas.bonusWert(lauf.stand, "Gruppen")) / 100)
	local anzahl = math.floor((zufall:NextInteger(L.PackGroesse[1], L.PackGroesse[2]) + (if lager.elite then 2 else 0)) * groesse + 0.5)
	local magischChance = ((L.MagischChance or Einstellungen.MagischChance) + lauf.kontrollpunktNr * Einstellungen.EliteProKontrollpunkt) * (1 + w.MehrMagisch / 100)
	local seltenChance = (L.SeltenChance or Einstellungen.SeltenChance) * (1 + w.MehrSelten / 100)

	local liste = {}
	local nahkampf = artMitRolle(L, "Stuermer") or L.Monster[1]
	if art == "Horde" then
		anzahl += 3
		for _ = 1, anzahl do
			local d = monsterDef(lauf, nahkampf)
			d.Leben = math.floor(d.Leben * 0.75)
			table.insert(liste, { def = d })
		end
	elseif art == "Magisch" then
		anzahl = math.max(2, anzahl - 2)
		for _ = 1, anzahl do
			local m = artWuerfeln(L)
			table.insert(liste, { def = elite(lauf, monsterDef(lauf, m), 2), hinten = m.Rolle == "Schuetze" })
		end
	elseif art == "Selten" then
		local anfuehrerArt = artMitRolle(L, "Schildtraeger") or nahkampf
		table.insert(liste, { def = elite(lauf, monsterDef(lauf, anfuehrerArt), 3), anfuehrer = true })
		for _ = 2, anzahl do
			local m = artWuerfeln(L)
			local d = monsterDef(lauf, m)
			if zufall:NextNumber() < 0.4 + w.MehrMagisch / 200 then
				d = elite(lauf, d, 2)
			end
			table.insert(liste, { def = d, hinten = m.Rolle == "Schuetze" })
		end
	elseif art == "Rufer" then
		local rufer = artMitRolle(L, "Rufer") or nahkampf
		table.insert(liste, { def = monsterDef(lauf, rufer), hinten = true })
		for _ = 2, anzahl do
			table.insert(liste, { def = monsterDef(lauf, nahkampf) })
		end
	else
		local schuetze = artMitRolle(L, "Schuetze")
		for i = 1, anzahl do
			local m = if schuetze and i > anzahl - 2 then schuetze else artWuerfeln(L)
			table.insert(liste, { def = monsterDef(lauf, m), hinten = m.Rolle == "Schuetze" or m.Rolle == "Rufer" })
		end
	end
	if art ~= "Magisch" and art ~= "Selten" then
		for i, eintrag in liste do
			if i == 1 and zufall:NextNumber() < seltenChance then
				eintrag.def = elite(lauf, eintrag.def, 3)
			elseif zufall:NextNumber() < magischChance then
				eintrag.def = elite(lauf, eintrag.def, 2)
			end
		end
	end

	local zumSpieler = (spielerPos - lager.pos) * Vector3.new(1, 0, 1)
	zumSpieler = if zumSpieler.Magnitude > 0.1 then zumSpieler.Unit else Vector3.new(0, 0, 1)
	local seite = Vector3.new(-zumSpieler.Z, 0, zumSpieler.X)
	for i, eintrag in liste do
		if not lauf.aktiv then
			return
		end
		local tiefe = if eintrag.hinten then -zufall:NextInteger(6, 9) else zufall:NextInteger(0, 5)
		local p = lager.pos + zumSpieler * tiefe + seite * zufall:NextInteger(-8, 8)
		if i == 1 and (art == "Selten" or art == "Rufer") then
			p = lager.pos + zumSpieler * (if eintrag.hinten then -7 else 0)
		end
		-- kleiner Staubring: das Monster steigt aus dem Boden (wie in Akt I)
		Effekte.ring(p, if eintrag.def.Elite then 5 else 3, if eintrag.def.Elite == 3 then Color3.fromRGB(255, 210, 90)
			elseif eintrag.def.Elite == 2 then Color3.fromRGB(110, 150, 255) else Color3.fromRGB(120, 105, 90))
		local monster = MonsterBauer.erstellen(p, beuteAnpassen(lauf, eintrag.def), lauf.ordner)
		monsterBeobachten(lauf, monster)
		-- Ziel-Anführer: gelb markiert, sein Tod zählt für das Kartenziel
		if eintrag.anfuehrer and lager.zielNr then
			local ziel = lauf.ziel[lager.zielNr]
			ziel.monster = monster
			monster:SetAttribute("KartenZiel", true)
			local humanoid = monster:FindFirstChildOfClass("Humanoid")
			humanoid.Died:Connect(function()
				if lauf.aktiv and not ziel.besiegt then
					ziel.besiegt = true
					anAlle(lauf, "Seltenes Monster besiegt (" .. (function()
						local n = 0
						for _, z in lauf.ziel do
							if z.besiegt then
								n += 1
							end
						end
						return n
					end)() .. "/" .. #lauf.ziel .. ")")
					zielAktualisieren(lauf)
				end
			end)
		end
		task.wait(0.08)
	end
end

---------------------------------------------------------------------
-- NEBENZIELE (Truhen und Schreine) – gleiche Regeln wie in Akt I, Werte der Karte
---------------------------------------------------------------------
local function nebenzielBenutzen(player, lauf, schatz)
	if lauf.geoeffnet[schatz] or not lauf.aktiv then
		return
	end
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	lauf.geoeffnet[schatz] = true
	schatz.prompt.Enabled = false
	local L = lauf.L
	if schatz.art == "Schrein" then
		-- heilt jeden Mitspieler in der Nähe
		for _, p in lauf.spieler do
			local figurP = p.Character
			local h = figurP and figurP:FindFirstChildOfClass("Humanoid")
			local w = figurP and figurP:FindFirstChild("HumanoidRootPart")
			if h and w and h.Health > 0 and (p == player or (w.Position - schatz.pos).Magnitude < 40) then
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
		schatz.deckel.CFrame = schatz.deckelCF * CFrame.new(0, 0.8, 1.2) * CFrame.Angles(math.rad(-70), 0, 0)
		schatz.licht:SetAttribute("Basis", 0.2)
		local f = beuteFaktoren(lauf)
		-- jeder Mitspieler in der Nähe bekommt eigene Beute
		for _, p in Gruppen.empfaenger(player, schatz.pos) do
			if laeufe[p] == lauf then
				Beute.monsterBeute(schatz.pos + Vector3.new(0, 2, 0), p, {
					Gold = math.floor(L.GoldProMonster * Einstellungen.NebenpfadGoldFaktor * (if schatz.elite then 2 else 1) * f.gold),
					Stufe = L.Stufe, BeuteChance = 1, MindestSeltenheit = if schatz.elite then 3 else 2,
					Anzahl = Einstellungen.NebenpfadItems + (if schatz.elite then 1 else 0),
				})
				-- Truhen in Karten enthalten oft eine Karte
				if zufall:NextNumber() < (if schatz.elite then 0.8 else 0.35) then
					karteFallenLassen(schatz.pos, p, Karten.wuerfeln(fundStufe(lauf.karte.T, schatz.elite, lauf.stand), fundSeltenheit(lauf.stand)))
				end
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
-- GESCHAFFT
---------------------------------------------------------------------
function kartenGeschafft(lauf, bossPos)
	if lauf.geschafft then
		return
	end
	lauf.geschafft = true
	local knoten = lauf.knoten
	-- Der Atlas-Fortschritt gehört dem, der die Karte geöffnet hat (falls er noch da ist)
	local player = if lauf.besitzer.Parent then lauf.besitzer else lauf.spieler[1]
	if not player then
		return
	end
	local stand = standLesen(player) -- frisch lesen (könnte sich geändert haben)
	local text
	local neu = not Atlas.abgeschlossen(stand, knoten.id)
	if neu then
		table.insert(stand.F, knoten.id)
	end
	if knoten.festung and not table.find(stand.K, knoten.id) then
		table.insert(stand.K, knoten.id)
	end
	if knoten.endboss then
		stand.E += 1
	end
	standSchreiben(player, stand)
	lauf.stand = stand

	if knoten.endboss then
		text = Atlas.Endboss.Name .. " ist gefallen!\nDer Weltenriss schließt sich … vorerst."
	elseif knoten.festung then
		text = knoten.name .. " erobert!\nKernsplitter " .. #stand.K .. "/" .. #Atlas.Festungen
		if #stand.K >= #Atlas.Festungen then
			text ..= "\nDer Weltenriss ist offen!"
		end
	else
		text = knoten.name .. " abgeschlossen!"
		if neu then
			text ..= "\nNeue Gebiete im Atlas sind offen."
		end
	end
	local verdient, ausgegeben = Atlas.punkte(stand)
	if verdient > ausgegeben then
		text ..= "\nAtlaspunkte frei: " .. (verdient - ausgegeben)
	end
	nachricht:FireClient(player, text)
	for _, p in lauf.spieler do
		if p ~= player then
			nachricht:FireClient(p, knoten.name .. " geschafft!")
		end
	end
	alleSetzen(lauf, "RaumStatus", "Geschafft")

	-- Belohnung: Bonus-Gold und mindestens eine neue Karte (damit man immer weiterspielen kann).
	-- Jeder Mitspieler in der Karte bekommt seine eigene Belohnung.
	local figur = player.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	local ort = bossPos or (wurzel and wurzel.Position - Vector3.new(0, 2.5, 0)) or lauf.gebiet.start
	local f = beuteFaktoren(lauf)
	local istBoss = knoten.boss or knoten.festung or knoten.endboss
	local anzahlKarten = if knoten.endboss then 3 elseif knoten.festung then 2 elseif knoten.boss then 2 else 1
	local basis = if knoten.endboss then Karten.MaxStufe else lauf.karte.T
	for _, p in lauf.spieler do
		Charakter.goldGeben(p, math.floor(lauf.L.BonusGold * f.gold))
		for _ = 1, anzahlKarten do
			karteFallenLassen(ort, p, Karten.wuerfeln(fundStufe(basis, istBoss, stand), fundSeltenheit(stand)))
		end
	end

	-- Portal zurück in die Stadt
	local portalPos = if bossPos then lauf.gebiet.arena.mitte + Vector3.new(0, 4.5, 0) else ort + Vector3.new(6, 4.5, 0)
	local portal = block({
		Name = "Heimportal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 8, 8),
		CFrame = CFrame.new(portalPos) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(200, 200, 255), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false,
	}, lauf.ordner)
	Bauhelfer.schild(portal, "Zurück in die Stadt", 6)
	portal.Touched:Connect(function(teil)
		local p = Players:GetPlayerFromCharacter(teil.Parent)
		if p and laeufe[p] == lauf then
			laufBeenden(p)
			zurLobby(p)
		end
	end)
end

---------------------------------------------------------------------
-- BOSS (Kartenboss, Festungswächter oder Endboss)
---------------------------------------------------------------------
local function bossStarten(player, lauf)
	local gebiet = lauf.gebiet
	-- Boss-Werte mit der Gruppengröße (mehr Spieler = stärker)
	local def = table.clone(lauf.bossDef)
	local gruppeLeben, gruppeSchaden = Gruppenregeln.monsterFaktor(#lauf.spieler)
	def.Leben = math.floor(def.Leben * gruppeLeben)
	def.Schaden *= gruppeSchaden
	def.GruppenFaktor = gruppeLeben
	lauf.boss = true
	GebietBau.torSetzen(gebiet.arena.tor, true)
	GebietBau.runenSetzen(gebiet.arena.runen, "Kampf")
	alleSetzen(lauf, "RaumStatus", "Boss")
	-- (Name und Titel zeigt das Boss-Intro, siehe Bosse.luau / Bosskampf.client.luau)
	task.wait(1.5)
	if not lauf.aktiv or not lauf.boss then
		return
	end
	local arena = gebiet.arena
	local pos = arena.mitte - arena.eingang * (arena.radius * 0.5)
	local boss = MonsterBauer.erstellen(pos, beuteAnpassen(lauf, table.clone(def)), lauf.ordner)
	lauf.bossModell = boss
	monsterBeobachten(lauf, boss)
	Bosse.steuern(boss, def, {
		mitte = arena.mitte, radius = arena.radius, ordner = lauf.ordner, spieler = player,
		alleSpieler = function()
			return table.clone(lauf.spieler)
		end,
	})

	-- Der Endboss bekommt zusätzlich eigene Angriffe: Meteorregen und ein Ring aus Feuer
	if lauf.knoten.endboss then
		task.spawn(function()
			local humanoid = boss:FindFirstChildOfClass("Humanoid")
			local runde = 0
			while lauf.aktiv and boss.Parent and humanoid.Health > 0 do
				task.wait(if humanoid.Health < humanoid.MaxHealth * 0.4 then 5 else 8)
				-- Ziel: ein zufälliger Spieler aus der Karte
				local ziel = if #lauf.spieler > 0 then lauf.spieler[zufall:NextInteger(1, #lauf.spieler)] else player
				local figur = ziel.Character
				local w = figur and figur:FindFirstChild("HumanoidRootPart")
				if not w or not boss.Parent or humanoid.Health <= 0 then
					continue
				end
				runde += 1
				if runde % 2 == 1 then
					-- Meteorregen: viele Kreise rund um den Spieler, kurz nacheinander
					anAlle(lauf, "Der Himmel reißt auf!")
					for _ = 1, 7 do
						local p = w.Position + Vector3.new(zufall:NextNumber(-14, 14), -2.5, zufall:NextNumber(-14, 14))
						task.spawn(Gefahren.kreisAngriff, p, 6, 1.3, def.Schaden * 1.2, "Glut")
						task.wait(0.25)
					end
				else
					-- Feuerring: der Außenrand der Arena brennt, nur die Mitte ist sicher
					for i = 0, 7 do
						local winkel = i / 8 * math.pi * 2
						local p = arena.mitte + Vector3.new(math.cos(winkel), 0, math.sin(winkel)) * (arena.radius * 0.8)
						task.spawn(Gefahren.kreisAngriff, p, 9, 1.6, def.Schaden * 1.4, "Glut")
					end
				end
			end
		end)
	end

	boss:FindFirstChildOfClass("Humanoid").Died:Connect(function()
		if not lauf.aktiv then
			return
		end
		local w = boss:FindFirstChild("HumanoidRootPart")
		local bossPos = if w then w.Position - Vector3.new(0, 3, 0) else arena.mitte
		GebietBau.torSetzen(arena.tor, false)
		GebietBau.runenSetzen(arena.runen, "Frei")
		-- Endboss und Festungen: viel bessere Beute
		if lauf.knoten.endboss or lauf.knoten.festung then
			for _, p in lauf.spieler do
				Beute.monsterBeute(bossPos, p, {
					Stufe = lauf.L.Stufe, Gold = lauf.L.GoldProMonster * 20, BeuteChance = 1,
					MindestSeltenheit = if lauf.knoten.endboss then 4 else 3, Anzahl = if lauf.knoten.endboss then 4 else 2, Boss = true,
				})
			end
		end
		kartenGeschafft(lauf, bossPos)
	end)
end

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
-- ABLAUF EINES LAUFS
---------------------------------------------------------------------
local function laufSteuern(lauf)
	local gebiet = lauf.gebiet
	local hatBoss = lauf.bossDef ~= nil
	local naechsterBrand = {} -- [player] = Zeitpunkt (jeder Spieler hat seinen eigenen "Brand")
	while lauf.aktiv do
		task.wait(0.3)
		-- Jeder Spieler in der Karte kann Monster wecken, Kontrollpunkte erreichen und den Boss starten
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
				for _, k in gebiet.kontrollpunkte do
					if lauf.kontrollpunktNr < k.nr and ((k.zone - p) * Vector3.new(1, 0, 1)).Magnitude < 10 then
						lauf.kontrollpunktNr = k.nr
						lauf.kontrollpunkt = k.position
						k.rune.Color = GebietBau.RUNE_AKTIV
						alleSetzen(lauf, "Checkpoint", k.nr)
						alleSetzen(lauf, "RaeumeGeschafft", k.nr)
						if lauf.w.Duerre then
							anAlle(lauf, "Kontrollpunkt erreicht\n(Dürre: keine Tränke)")
						else
							for _, m in lauf.spieler do
								traenkeAuffuellen(m)
							end
							anAlle(lauf, "Kontrollpunkt erreicht\nTränke aufgefüllt")
						end
					end
				end
				if hatBoss and not lauf.boss and not lauf.geschafft then
					local d = (p - gebiet.arena.mitte) * Vector3.new(1, 0, 1)
					if d.Magnitude < gebiet.arena.radius - 8 and math.abs(p.Y - gebiet.arena.mitte.Y) < 20 then
						task.spawn(bossStarten, player, lauf)
					end
				end
				-- "Brand": immer wieder fängt der Boden um den Spieler Feuer (mit Warnung)
				naechsterBrand[player] = naechsterBrand[player] or (os.clock() + 12)
				if lauf.w.Brand and not lauf.geschafft and os.clock() > naechsterBrand[player] then
					naechsterBrand[player] = os.clock() + zufall:NextNumber(7, 11)
					local mitte = p - Vector3.new(0, 2.8, 0)
					task.spawn(function()
						local getroffen = Gefahren.kreisAngriff(mitte, 7, 1.4, lauf.L.MonsterSchaden * 0.8, "Glut")
						if lauf.aktiv then
							Gefahren.flaeche(CFrame.new(mitte), Vector3.new(12, 0.3, 12), "Glut", 4, lauf.L.MonsterSchaden * 0.15)
						end
						return getroffen
					end)
				end
			end
		end
	end
end

-- Baut die Gebietsdaten (wie ein Eintrag in Einstellungen.Level) für eine Karte
local function kartenGebiet(knoten, karte, stufe)
	local land = Atlas.Landschaften[knoten.land] or Atlas.Landschaften.Felder
	local basis = Einstellungen.Level[land.Level]
	local letztes = Einstellungen.Level[#Einstellungen.Level]
	local L = table.clone(basis)
	L.Aussehen = table.clone(basis.Aussehen)
	L.Form = knoten.form
	L.Stufe = Karten.beuteStufe(stufe)
	-- Stärke: alle Karten bauen auf dem letzten Gebiet von Akt I auf
	L.MonsterLeben = letztes.MonsterLeben * Karten.LebenProStufe ^ stufe
	L.MonsterSchaden = letztes.MonsterSchaden * Karten.SchadenProStufe ^ stufe
	L.MonsterTempo = math.max(basis.MonsterTempo, letztes.MonsterTempo)
	L.GoldProMonster = math.floor(letztes.GoldProMonster * Karten.GoldProStufe ^ stufe)
	L.BonusGold = math.floor(letztes.BonusGold * Karten.GoldProStufe ^ stufe)
	L.PackGroesse = { math.max(basis.PackGroesse[1], 4), math.max(basis.PackGroesse[2], 7) }
	L.MagischChance = math.max(basis.MagischChance or 0, letztes.MagischChance or 0) + stufe * 0.008
	L.SeltenChance = math.max(basis.SeltenChance or 0, letztes.SeltenChance or 0) + stufe * 0.004
	-- Wahrzeichen jedes Mal anders gemischt
	if basis.Aussehen.Wahrzeichen then
		local w = table.clone(basis.Aussehen.Wahrzeichen)
		for i = #w, 2, -1 do
			local j = zufall:NextInteger(1, i)
			w[i], w[j] = w[j], w[i]
		end
		L.Aussehen.Wahrzeichen = w
	end
	-- Boss
	local bossDef
	local fest = knoten.festung and Atlas.Festungen[knoten.festung]
	if knoten.endboss then
		local e = Atlas.Endboss
		L.Boss = { Name = e.Name }
		bossDef = { Name = e.Name, Farbe = e.Farbe, Augen = e.Augen, Element = e.Element, Angriffe = e.Angriffe, LebenFaktor = 40, SchadenFaktor = 2.4, Groesse = 3.2 }
	elseif fest then
		L.Boss = { Name = fest.Boss }
		bossDef = { Name = fest.Boss, Farbe = fest.Farbe, Augen = fest.Augen, Element = fest.Element, Angriffe = fest.Angriffe, LebenFaktor = 26, SchadenFaktor = 2.1, Groesse = 2.8 }
	elseif knoten.boss then
		local namen = BOSSNAMEN[knoten.land] or BOSSNAMEN.Felder
		local name = namen[(knoten.id % #namen) + 1]
		L.Boss = { Name = name }
		-- Der Kartenboss kämpft wie der Boss seiner Landschaft in dessen letzter Phase (alle Angriffe)
		local vorbild = BossDaten.finden(basis.Boss.Name)
		local angriffe = if vorbild and vorbild.Angriffe then vorbild.Angriffe[#vorbild.Angriffe] else basis.Boss.Angriffe
		bossDef = { Name = name, Farbe = basis.Boss.Farbe, Augen = basis.Boss.Augen, Element = basis.Boss.Element,
			Angriffe = angriffe, LebenFaktor = (basis.Boss.LebenFaktor or 14) * 1.25, SchadenFaktor = (basis.Boss.SchadenFaktor or 1.8) * 1.05, Groesse = 2.6 }
	else
		L.Boss = { Name = "Leere Arena" }
	end
	return L, bossDef
end

-- Setzt alle Anzeige-Attribute eines Spielers für diese Karte (beim Öffnen und wenn ein Mitspieler nachkommt)
function kartenAttributeSetzen(player, lauf)
	laeufe[player] = lauf
	if not table.find(lauf.spieler, player) then
		table.insert(lauf.spieler, player)
	end
	local knoten, gebiet = lauf.knoten, lauf.gebiet
	if lauf.grundriss then
		player:SetAttribute("Gebietskarte", lauf.grundriss.Name)
	end
	local geschafft, gefunden = 0, 0
	for _, z in lauf.ziel do
		if z.besiegt then
			geschafft += 1
		end
	end
	for _ in lauf.geoeffnet do
		gefunden += 1
	end
	-- Erst die Karten-Infos, dann ImLevel/Gebiet (so zeigt die Gebietstafel gleich den richtigen Namen)
	player:SetAttribute("KarteName", knoten.name)
	player:SetAttribute("KarteStufe", lauf.stufe)
	player:SetAttribute("AtlasKnoten", knoten.id)
	player:SetAttribute("ImLevel", true)
	player:SetAttribute("Gebiet", (Atlas.Landschaften[knoten.land] or Atlas.Landschaften.Felder).Level) -- Licht, Wetter, Musik
	player:SetAttribute("KarteZiel", lauf.zielText)
	player:SetAttribute("KarteZielGesamt", if lauf.bossDef then 1 else #lauf.ziel)
	player:SetAttribute("KarteZielGeschafft", geschafft)
	player:SetAttribute("KarteVersuche", lauf.versuche)
	player:SetAttribute("KarteMods", lauf.modText)
	player:SetAttribute("RaeumeGesamt", gebiet.kontrollpunkteGesamt)
	player:SetAttribute("RaeumeGeschafft", lauf.kontrollpunktNr)
	player:SetAttribute("RaumStatus", if lauf.geschafft then "Geschafft" elseif lauf.boss then "Boss" else "Bereit")
	player:SetAttribute("NebenGesamt", #gebiet.schaetze)
	player:SetAttribute("NebenGefunden", gefunden)
	player:SetAttribute("Checkpoint", lauf.kontrollpunktNr)
	traenkeAuffuellen(player)
	player:SetAttribute("Mana", player:GetAttribute("W_Mana") or Einstellungen.StartMana)
end

local function karteStarten(player, knoten, karte, stand)
	local platz = platzNehmen(player)
	if not platz then
		nachricht:FireClient(player, "Alle Kartenplätze sind gerade belegt. Versuche es gleich noch einmal.")
		return false
	end
	baut[player] = true
	nachricht:FireClient(player, "Die Karte öffnet sich …")
	local stufe = if knoten.endboss then Atlas.Endboss.Stufe else karte.T
	local L, bossBasis = kartenGebiet(knoten, karte, stufe)
	L.Startwert = zufall:NextInteger(1, 2 ^ 30)
	L.Ursprung = platzUrsprung(platz)
	local ok, gebiet = pcall(GebietBau.bauen, 100 + platz, L)
	baut[player] = nil
	if not ok or not gebiet then
		warn("Karte konnte nicht gebaut werden: " .. tostring(gebiet))
		belegt[platz] = nil
		nachricht:FireClient(player, "Die Karte ist zerfallen (Fehler beim Bauen). Sie bleibt in deinem Beutel.")
		return false
	end
	-- Inzwischen gestorben, gegangen oder schon woanders? Dann wieder abbauen.
	local figur = player.Character
	if not player.Parent or not figur or not figur:FindFirstChild("HumanoidRootPart") or player:GetAttribute("ImLevel") then
		gebiet.ordner:Destroy()
		task.spawn(terrainLeeren, gebiet.bereich)
		belegt[platz] = nil
		return false
	end

	local w = Karten.werte(karte)
	local ordner = Instance.new("Folder")
	ordner.Name = "Karte_" .. player.Name
	ordner.Parent = workspace
	local versuche = (if w.Sterblich then 1 else Karten.Versuche) + Atlas.bonusWert(stand, "Versuch")

	-- Boss-Werte fertig machen
	local bossDef
	if bossBasis then
		bossDef = {
			Name = bossBasis.Name, Rolle = "Stuermer", Farbe = bossBasis.Farbe, Augen = bossBasis.Augen,
			Leben = math.floor(L.MonsterLeben * bossBasis.LebenFaktor * (1 + w.Leben / 100)),
			Schaden = L.MonsterSchaden * bossBasis.SchadenFaktor * (1 + w.Schaden / 100),
			BossLebenFaktor = bossBasis.LebenFaktor, BossSchadenFaktor = bossBasis.SchadenFaktor,
			Tempo = L.MonsterTempo - 1, Groesse = bossBasis.Groesse or Einstellungen.BossGroesse,
			Element = w.Element or bossBasis.Element or "Koerper", Stufe = L.Stufe,
			Gold = L.GoldProMonster * Einstellungen.BossGoldFaktor,
			Res = table.clone(L.Widerstand or {}),
			Boss = true, BeuteChance = 1, MindestSeltenheit = 3, Anzahl = 3, ErfahrungFaktor = 3,
			Angriffe = bossBasis.Angriffe,
		}
	end

	local lauf = {
		knoten = knoten, karte = karte, w = w, stand = stand, L = L, gebiet = gebiet, ordner = ordner, platz = platz,
		aktiv = true, lager = {}, ziel = {}, versuche = versuche, geoeffnet = {},
		kontrollpunkt = gebiet.start, kontrollpunktNr = 0, boss = false, geschafft = false, bossDef = bossDef,
		besitzer = player, spieler = {}, -- Gruppen: wem die Karte gehört, wer gerade drin ist
	}
	for _, l in gebiet.lager do
		table.insert(lauf.lager, { pos = l.pos, elite = l.elite, erwacht = false })
	end
	-- Normale Knoten: einige Lager werden zu Ziel-Lagern mit seltenem Anführer, eins davon in der Arena
	if not bossDef then
		table.insert(lauf.lager, { pos = gebiet.arena.mitte, erwacht = false })
		local kandidaten = {}
		for i, l in lauf.lager do
			if not l.elite then
				table.insert(kandidaten, i)
			end
		end
		local anzahlZiele = math.clamp(3 + math.floor(stufe / 5), 3, 6)
		-- das Arena-Lager ist immer ein Ziel, die anderen zufällig
		local gewaehlt = { #lauf.lager }
		table.remove(kandidaten, #kandidaten)
		while #gewaehlt < anzahlZiele and #kandidaten > 0 do
			table.insert(gewaehlt, table.remove(kandidaten, zufall:NextInteger(1, #kandidaten)))
		end
		for nr, index in gewaehlt do
			lauf.lager[index].zielNr = nr
			lauf.ziel[nr] = { besiegt = false }
		end
		-- Das Nebeltor bleibt offen: es gibt keinen Boss
		GebietBau.torSetzen(gebiet.arena.tor, false)
	end
	-- Endboss: keine Monstergruppen auf dem Weg außer den Elite-Lagern (ein ruhiger, düsterer Weg zum Riss)
	if knoten.endboss then
		for i = #lauf.lager, 1, -1 do
			if not lauf.lager[i].elite and zufall:NextNumber() < 0.5 then
				table.remove(lauf.lager, i)
			end
		end
	end

	-- Truhen und Schreine (jeder Spieler in der Karte darf sie öffnen)
	for _, schatz in gebiet.schaetze do
		schatz.prompt.Triggered:Connect(function(p)
			if laeufe[p] == lauf then
				nebenzielBenutzen(p, lauf, schatz)
			end
		end)
	end

	if knoten.endboss then
		lauf.zielText = "Besiege " .. Atlas.Endboss.Name
	elseif knoten.festung then
		lauf.zielText = "Besiege den Wächter der Festung"
	elseif knoten.boss then
		lauf.zielText = "Besiege den Kartenboss"
	else
		lauf.zielText = "Besiege die seltenen Monster"
	end
	lauf.stufe = stufe
	local modTexte = {}
	for _, mod in karte.M or {} do
		table.insert(modTexte, Karten.modText(mod))
	end
	lauf.modText = table.concat(modTexte, "\n")
	-- Grundriss für die Kartenansicht (Tab, Gebietskarte.client.luau)
	if gebiet.karte then
		local karten = ReplicatedStorage:FindFirstChild("Gebietskarten")
		if karten then
			local wert = Instance.new("StringValue")
			wert.Name = "Karte_" .. player.UserId
			wert.Value = HttpService:JSONEncode(gebiet.karte)
			wert.Parent = karten
			lauf.grundriss = wert
		end
	end
	kartenAttributeSetzen(player, lauf)
	figur:PivotTo(CFrame.lookAt(gebiet.start, gebiet.start + gebiet.startRichtung))
	nachricht:FireClient(player, knoten.name .. "\nGebietsstufe " .. Karten.gebietsStufe(stufe) .. "  ·  " .. lauf.zielText)
	task.spawn(laufSteuern, lauf)
	return true
end

---------------------------------------------------------------------
-- REMOTE: KARTE ÖFFNEN (knotenId, karteId) – nur in der Stadt
---------------------------------------------------------------------
local letzterVersuch = {}
Remotes.KarteOeffnen.OnServerEvent:Connect(function(player, knotenId, karteId)
	if typeof(knotenId) ~= "number" or knotenId ~= knotenId then
		return
	end
	if os.clock() - (letzterVersuch[player] or 0) < 2 or baut[player] or laeufe[player] then
		return
	end
	letzterVersuch[player] = os.clock()
	if not endspielFrei(player) then
		nachricht:FireClient(player, "Das Endspiel ist noch verschlossen.\nBesiege zuerst den letzten Boss von Akt I.")
		return
	end
	if player:GetAttribute("ImLevel") then
		nachricht:FireClient(player, "Karten kannst du nur in der Stadt öffnen.")
		return
	end
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local stand = standLesen(player)
	local knoten = Atlas.Knoten[math.floor(knotenId)]
	if not knoten or not Atlas.offen(stand, knoten.id) then
		nachricht:FireClient(player, "Dieser Ort im Atlas ist noch nicht erreichbar.")
		return
	end
	-- Der Weltenriss braucht keine Karte, alle anderen schon
	local liste = beutelLesen(player)
	local karte, index
	if knoten.endboss then
		karte = { Id = "riss", T = Karten.MaxStufe, S = 3, M = {} }
	else
		for i, k in liste do
			if k.Id == karteId then
				karte, index = k, i
			end
		end
		if not karte then
			nachricht:FireClient(player, "Wähle zuerst eine Karte aus deinem Kartenbeutel.")
			return
		end
	end
	-- Karte wird beim Öffnen verbraucht
	if index then
		table.remove(liste, index)
		beutelSchreiben(player, liste)
	end
	local ok = karteStarten(player, knoten, karte, stand)
	if not ok and index then
		-- nicht geklappt: Karte zurückgeben
		karteGeben(player, karte)
	end
end)

---------------------------------------------------------------------
-- REMOTE: ATLAS-BONUS kaufen (bonusId) oder alle zurücksetzen ("_zurueck")
---------------------------------------------------------------------
Remotes.AtlasBonus.OnServerEvent:Connect(function(player, bonusId)
	if typeof(bonusId) ~= "string" then
		return
	end
	local stand = standLesen(player)
	if bonusId == "_zurueck" then
		if player:GetAttribute("ImLevel") then
			nachricht:FireClient(player, "Atlas-Boni kannst du nur in der Stadt zurücksetzen.")
			return
		end
		stand.B = {}
		standSchreiben(player, stand)
		nachricht:FireClient(player, "Atlaspunkte zurückgesetzt")
		return
	end
	local b = Atlas.bonus(bonusId)
	if not b then
		return
	end
	local verdient, ausgegeben = Atlas.punkte(stand)
	local rang = stand.B[bonusId] or 0
	if verdient <= ausgegeben then
		nachricht:FireClient(player, "Keine Atlaspunkte frei.\nBesiege Kartenbosse und Festungen!")
		return
	end
	if rang >= b.Raenge then
		return
	end
	stand.B[bonusId] = rang + 1
	standSchreiben(player, stand)
	nachricht:FireClient(player, b.Name .. " (Rang " .. (rang + 1) .. ")")
end)

---------------------------------------------------------------------
-- REMOTE: KARTEN-AKTIONEN
--   ("Verschmelzen", stufe)  = 3 Karten dieser Stufe → 1 Karte der nächsten Stufe (magisch)
--   ("Wegwerfen", karteId)   = eine Karte wegwerfen
---------------------------------------------------------------------
Remotes.KartenAktion.OnServerEvent:Connect(function(player, aktion, wert)
	local liste = beutelLesen(player)
	if aktion == "Verschmelzen" and typeof(wert) == "number" then
		local stufe = math.floor(wert)
		if stufe < 1 or stufe >= Karten.MaxStufe then
			return
		end
		-- die drei "schlechtesten" Karten dieser Stufe nehmen (wenigste Eigenschaften)
		local passend = {}
		for i, k in liste do
			if k.T == stufe then
				table.insert(passend, i)
			end
		end
		if #passend < 3 then
			nachricht:FireClient(player, "Du brauchst 3 Karten der Stufe " .. stufe .. ".")
			return
		end
		table.sort(passend, function(a, b)
			return #liste[a].M < #liste[b].M
		end)
		local weg = { passend[1], passend[2], passend[3] }
		table.sort(weg, function(a, b)
			return a > b
		end)
		for _, i in weg do
			table.remove(liste, i)
		end
		local neu = Karten.wuerfeln(stufe + 1, 2)
		table.insert(liste, neu)
		beutelSchreiben(player, liste)
		nachricht:FireClient(player, "Verschmolzen: " .. Karten.name(neu))
	elseif aktion == "Wegwerfen" and typeof(wert) == "string" then
		for i, k in liste do
			if k.Id == wert then
				table.remove(liste, i)
				beutelSchreiben(player, liste)
				return
			end
		end
	end
end)

---------------------------------------------------------------------
-- STADTPORTAL (T) und WELTKARTE (Reisen): Karte verlassen
-- (Gebiete.server.luau hört auf die gleichen Remotes, kümmert sich aber nur um Akt I)
---------------------------------------------------------------------
Remotes.ZurStadt.OnServerEvent:Connect(function(player)
	if laeufe[player] then
		laufBeenden(player)
		zurLobby(player)
		nachricht:FireClient(player, "Zurück in der Stadt\n(Die Karte ist verbraucht)")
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
	-- In die Stadt: hier beenden. In ein Gebiet von Akt I: Gebiete.server.luau setzt den Ort selbst.
	laufBeenden(player, nummer ~= 0)
	if nummer == 0 then
		zurLobby(player)
	end
end)

---------------------------------------------------------------------
-- STERBEN: zurück zum letzten Kontrollpunkt, bis die Versuche aufgebraucht sind
---------------------------------------------------------------------
local function spielerVorbereiten(player)
	player.CharacterAdded:Connect(function(figur)
		local humanoid = figur:WaitForChild("Humanoid")
		local lauf = laeufe[player]
		if lauf and lauf.aktiv then
			task.defer(function()
				local wurzel = figur:WaitForChild("HumanoidRootPart", 5)
				if not wurzel or laeufe[player] ~= lauf then
					return
				end
				if lauf.versuche > 0 then
					figur:PivotTo(CFrame.lookAt(lauf.kontrollpunkt, lauf.kontrollpunkt + Vector3.new(0, 0, -1)))
					player:SetAttribute("ImLevel", true)
				else
					laufBeenden(player)
					nachricht:FireClient(player, "Die Karte ist verloren.\nAlle Versuche sind aufgebraucht.")
				end
			end)
		end
		humanoid.Died:Connect(function()
			local l = laeufe[player]
			if l and not l.geschafft then
				-- Die Versuche gelten für die ganze Gruppe in dieser Karte
				l.versuche -= 1
				alleSetzen(l, "KarteVersuche", l.versuche)
				if l.versuche > 0 then
					nachricht:FireClient(player, "Besiegt!\nNoch " .. l.versuche .. (if l.versuche == 1 then " Versuch" else " Versuche"))
				end
				-- Der Boss setzt sich erst zurück, wenn niemand mehr in der Arena kämpft
				task.delay(0.5, bossZuruecksetzen, l)
			end
		end)
	end)

	-- Wenn das Endspiel frei wird: drei Karten zum Start schenken (nur einmal)
	local function geschenkPruefen()
		if not player:GetAttribute("DatenGeladen") or not endspielFrei(player) then
			return
		end
		local stand = standLesen(player)
		if stand.S then
			return
		end
		stand.S = true
		standSchreiben(player, stand)
		for s = 1, 3 do
			karteGeben(player, Karten.wuerfeln(1, s))
		end
		nachricht:FireClient(player, "DAS ENDSPIEL IST OFFEN!\nWeltkarte (N) → Reiter „Endspiel“\nDu hast 3 Karten bekommen.")
	end
	player:GetAttributeChangedSignal("Freigeschaltet"):Connect(geschenkPruefen)
	player:GetAttributeChangedSignal("DatenGeladen"):Connect(geschenkPruefen)
	task.defer(geschenkPruefen)
end

Players.PlayerAdded:Connect(spielerVorbereiten)
for _, player in Players:GetPlayers() do
	spielerVorbereiten(player)
end

Players.PlayerRemoving:Connect(function(player)
	local lauf = laeufe[player]
	laufBeenden(player)
	if lauf and lauf.aktiv then
		task.delay(0.5, bossZuruecksetzen, lauf)
	end
	letzterVersuch[player] = nil
	baut[player] = nil
end)

---------------------------------------------------------------------
-- GRUPPEN: Mitspieler können in eine offene Karte nachkommen ("Zu … reisen" in der Gruppenleiste)
---------------------------------------------------------------------
Gruppen.dienstAnmelden({
	hat = function(player)
		return laeufe[player] ~= nil
	end,
	gleicherLauf = function(a, b)
		return laeufe[a] ~= nil and laeufe[a] == laeufe[b]
	end,
	verlassen = function(player)
		laufBeenden(player, true)
	end,
	beitreten = function(player, ziel)
		local lauf = laeufe[ziel]
		local figur = player.Character
		if not lauf or not lauf.aktiv or not figur or lauf.versuche <= 0 then
			return false
		end
		kartenAttributeSetzen(player, lauf)
		local ort = lauf.kontrollpunkt
		figur:PivotTo(CFrame.lookAt(ort, ort + (if lauf.kontrollpunktNr == 0 then lauf.gebiet.startRichtung else Vector3.new(0, 0, -1))))
		nachricht:FireClient(player, lauf.knoten.name .. "\nDu bist bei deiner Gruppe · " .. lauf.zielText)
		for _, p in lauf.spieler do
			if p ~= player then
				nachricht:FireClient(p, player.DisplayName .. " ist in die Karte gekommen.\nDie Monster werden stärker.")
			end
		end
		return true
	end,
})

---------------------------------------------------------------------
-- KARTEN AUCH IN AKT I: Nach dem Glutkönig lassen auch Monster in den Gebieten von Akt I
-- ab und zu eine Karte der Stufe 1 fallen. (Die Läufe dort heißen "Lauf_<Name>", siehe Gebiete.server.luau)
---------------------------------------------------------------------
workspace.ChildAdded:Connect(function(ordner)
	if not ordner:IsA("Folder") or ordner.Name:sub(1, 5) ~= "Lauf_" then
		return
	end
	local player = Players:FindFirstChild(ordner.Name:sub(6))
	if not player then
		return
	end
	ordner.ChildAdded:Connect(function(monster)
		if not monster:IsA("Model") or not endspielFrei(player) then
			return
		end
		local humanoid = monster:WaitForChild("Humanoid", 2)
		if not humanoid then
			return
		end
		humanoid.Died:Connect(function()
			local stufeElite = monster:GetAttribute("Elite") or 1
			local chance = Karten.AktFundChance * (if monster:GetAttribute("Boss") then 30 elseif stufeElite >= 3 then 8 elseif stufeElite == 2 then 3 else 1)
			local wurzel = monster:FindFirstChild("HumanoidRootPart")
			if wurzel and zufall:NextNumber() < chance then
				karteFallenLassen(wurzel.Position - Vector3.new(0, 2, 0), player, Karten.wuerfeln(1))
			end
		end)
	end)
end)
