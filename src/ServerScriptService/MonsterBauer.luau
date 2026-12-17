-- MonsterBauer.luau (ModuleScript)
-- Baut Monster und steuert ihr Verhalten. Andere Skripte rufen
--   MonsterBauer.erstellen(position, def, ordner)
-- auf. "def" beschreibt das Monster (siehe Gebiete.server.luau), z. B.
--   { Name = "Moderling", Rolle = "Stuermer", Leben = 90, Schaden = 9, Tempo = 10, Farbe = ..., Augen = ...,
--     Element = "Koerper", Stufe = 1, Gold = 4, Elite = nil/2/3, EliteMods = { "Schnell" }, Res = { Frost = 20 } }
--
-- ROLLEN (jede Rolle verhält sich anders):
--   Stuermer      = läuft auf dich zu, holt sichtbar aus und schlägt zu
--   Schuetze      = hält Abstand und schießt Geschosse (man kann ausweichen)
--   Rufer         = bleibt hinten und ruft Diener herbei (oder stärkt andere Monster)
--   Schildtraeger = langsam, blockt Treffer von vorne (von der Seite angreifen oder betäuben!)
-- SELTENHEIT: normal (weißer Name), magisch (blau, 1–2 Eigenschaften), selten (gelb, eigener Name, 3 Eigenschaften)
-- ZUSTAND-ABLAUF eines Monsters: Leerlauf → Verfolgen → Ausholen → Angriff → Erholung → Verfolgen …

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Beute = require(script.Parent.Beute)
local Charakter = require(script.Parent.Charakter)
local Gruppen = require(script.Parent.Gruppen)
local Gruppenregeln = require(ReplicatedStorage.Gruppenregeln)
local Effekte = require(script.Parent.Effekte)
local Gefahren = require(script.Parent.Gefahren)
local Kampf = require(script.Parent.Kampf)
local Modelle = require(script.Parent.Modelle)
local Zustaende = require(script.Parent.Zustaende)

local MonsterBauer = {}

local NAMENSFARBE = {
	[1] = Color3.fromRGB(230, 225, 215),
	[2] = Color3.fromRGB(120, 150, 255),
	[3] = Color3.fromRGB(255, 220, 90),
	Boss = Color3.fromRGB(200, 120, 50),
}

-- ELITE-EIGENSCHAFTEN: Name → was sie an den Werten ändern (die Wirkung im Kampf steckt weiter unten)
MonsterBauer.EliteMods = {
	Schnell = function(d) d.Tempo *= 1.35 end,
	["Zäh"] = function(d) d.Leben = math.floor(d.Leben * 1.8) end,
	Wuchtig = function(d) d.Schaden = math.floor(d.Schaden * 1.5) end,
	Vampirisch = function() end,
	["Glühend"] = function(d) d.Res = d.Res or {}; d.Res.Glut = (d.Res.Glut or 0) + 30 end,
	Frostig = function(d) d.Element = "Frost"; d.Res = d.Res or {}; d.Res.Frost = (d.Res.Frost or 0) + 30 end,
	Schattensprung = function() end,
	Berstend = function() end,
	["Verstärkend"] = function() end,
	Brandspur = function() end,
}
MonsterBauer.EliteNamen = { "Schnell", "Zäh", "Wuchtig", "Vampirisch", "Glühend", "Frostig", "Schattensprung", "Berstend", "Verstärkend", "Brandspur" }

local NAME_A = { "Grab", "Moder", "Blut", "Aschen", "Nacht", "Knochen", "Schatten", "Fäulnis" }
local NAME_B = { "zahn", "fresser", "schlund", "klaue", "wühler", "seele", "schrei", "brut" }

-- Macht aus einer Monster-Beschreibung ein magisches (2) oder seltenes (3) Monster
function MonsterBauer.eliteMachen(def, stufe)
	local d = table.clone(def)
	d.Art = def.Art or def.Name -- Originalname merken (für das 3D-Modell), der Name ändert sich gleich evtl.
	d.Res = table.clone(def.Res or {})
	d.Elite = stufe
	d.EliteMods = {}
	local frei = table.clone(MonsterBauer.EliteNamen)
	local anzahl = if stufe == 3 then 3 else math.random(1, 2)
	for _ = 1, anzahl do
		local name = table.remove(frei, math.random(1, #frei))
		table.insert(d.EliteMods, name)
		MonsterBauer.EliteMods[name](d)
	end
	local faktor = if stufe == 3 then 2.6 else 1.6
	d.Leben = math.floor(d.Leben * faktor)
	d.Gold = math.floor((d.Gold or 1) * faktor * 1.5)
	d.ErfahrungFaktor = faktor * 1.5
	d.BeuteChance = if stufe == 3 then 1 else 0.5
	d.Anzahl = if stufe == 3 then 2 else 1
	d.MindestSeltenheit = stufe - 1
	d.Groesse = (d.Groesse or 1) * (if stufe == 3 then 1.25 else 1.1)
	if stufe == 3 then
		d.Name = NAME_A[math.random(#NAME_A)] .. NAME_B[math.random(#NAME_B)] .. ", " .. def.Name
	end
	return d
end

-- Zeigt allen Geräten: "Dieses Monster holt jetzt aus!"
-- art = welche Bewegung (Schlag, Stampfer, Wurf, Ruf, Sprung), dauer = Sekunden bis zum Treffer.
-- Die Animation (MonsterAnimation.client.luau) richtet sich nach beidem.
function MonsterBauer.angriffZeigen(monster, art, dauer)
	monster:SetAttribute("AngriffArt", art)
	monster:SetAttribute("AngriffDauer", dauer)
	monster:SetAttribute("Angriff", workspace:GetServerTimeNow()) -- zuletzt setzen: löst die Animation aus
end

-- Nächster lebender Spieler (Wurzel, Spieler, Abstand) innerhalb von maxAbstand
local function naechsterSpieler(position, maxAbstand)
	local bester, besterSpieler, besterAbstand = nil, nil, maxAbstand
	for _, s in Gefahren.spielerListe() do
		local abstand = (s.wurzel.Position - position).Magnitude
		if abstand < besterAbstand then
			bester, besterSpieler, besterAbstand = s.wurzel, s.player, abstand
		end
	end
	return bester, besterSpieler, besterAbstand
end
MonsterBauer.naechsterSpieler = naechsterSpieler

-- KÖRPER BAUEN ------------------------------------------------------
local function koerperBauen(def)
	local g = def.Groesse or 1
	local farbe = def.Farbe or Color3.fromRGB(110, 70, 55)
	local monster = Instance.new("Model")
	monster.Name = "Monster"

	-- Die WURZEL ("HumanoidRootPart") ist ein unsichtbarer Kasten: Sie stößt mit der Welt zusammen
	-- und wird vom Humanoid bewegt. Sichtbar sind die Körperteile, die mit Gelenken (Motor6D)
	-- daran hängen. So kann das Gerät den Rumpf nach vorne beugen, die Beine laufen lassen usw.
	local koerper = Instance.new("Part")
	koerper.Name = "HumanoidRootPart"
	koerper.Size = Vector3.new(3, 4, 2) * g
	koerper.Color = farbe
	koerper.Material = Enum.Material.Rock
	koerper.Transparency = 1
	koerper.CollisionGroup = "Monster"
	koerper.Parent = monster
	-- So weit stehen die Beine unter dem Rumpf hervor (der Humanoid hält die Wurzel so hoch)
	koerper:SetAttribute("Beinhoehe", 1.4 * g)

	local function koerperteil(name, groesse, gelenkPos, teilPos, teilFarbe, material, an)
		local teil = Instance.new("Part")
		teil.Name = name
		groesse *= g
		gelenkPos *= g
		teilPos *= g
		teil.Size = groesse
		teil.Color = teilFarbe
		teil.Material = material or Enum.Material.Rock
		teil.CanCollide = false
		teil.Massless = true
		teil.CollisionGroup = "Monster"
		an = an or koerper
		teil.CFrame = an.CFrame * CFrame.new(gelenkPos) * CFrame.new(teilPos):Inverse()
		teil.Parent = monster
		local gelenk = Instance.new("Motor6D")
		gelenk.Name = name .. "Gelenk"
		gelenk.Part0 = an
		gelenk.Part1 = teil
		gelenk.C0 = CFrame.new(gelenkPos)
		gelenk.C1 = CFrame.new(teilPos)
		gelenk.Parent = koerper
		return teil
	end

	-- Ein Teil fest an ein anderes kleben (für Hörner, Schild, Waffen …)
	local function ankleben(an, name, groesse, versatz, teilFarbe, material, form)
		local teil = Instance.new("Part")
		teil.Name = name
		teil.Shape = form or Enum.PartType.Block
		teil.Size = groesse * g
		teil.Color = teilFarbe
		teil.Material = material or Enum.Material.Rock
		teil.CanCollide = false
		teil.Massless = true
		teil.CanQuery = true
		teil.CFrame = an.CFrame * CFrame.new(versatz.Position * g) * versatz.Rotation
		teil.Parent = monster
		local kleber = Instance.new("WeldConstraint")
		kleber.Part0 = an
		kleber.Part1 = teil
		kleber.Parent = teil
		return teil
	end

	local dunkler = farbe:Lerp(Color3.new(0, 0, 0), 0.35)
	-- Rumpf: dreht sich an der Hüfte (Gelenk unten in der Mitte)
	local rumpf = koerperteil("Rumpf", Vector3.new(3, 4, 2), Vector3.new(0, -1.4, 0), Vector3.new(0, -1.4, 0), farbe)
	-- Beine hängen an der Wurzel (nicht am Rumpf), damit sie stehen bleiben, wenn sich der Rumpf beugt
	local beinL = koerperteil("LegL", Vector3.new(1.1, 2, 1.1), Vector3.new(-0.75, -1.4, 0), Vector3.new(0, 1, 0), dunkler)
	local beinR = koerperteil("LegR", Vector3.new(1.1, 2, 1.1), Vector3.new(0.75, -1.4, 0), Vector3.new(0, 1, 0), dunkler)
	local kopf = koerperteil("Head", Vector3.new(2, 2, 2), Vector3.new(0, 2, 0), Vector3.new(0, -1, 0), dunkler, nil, rumpf)
	local armL = koerperteil("ArmL", Vector3.new(1, 3.5, 1), Vector3.new(-2, 1.5, 0), Vector3.new(0, 1.5, 0), dunkler, nil, rumpf)
	local armR = koerperteil("ArmR", Vector3.new(1, 3.5, 1), Vector3.new(2, 1.5, 0), Vector3.new(0, 1.5, 0), dunkler, nil, rumpf)
	-- Ein paar Details, damit die Silhouette nicht wie ein Kasten wirkt:
	-- zerrissener Lendenschurz, Rippen vorne, Knochenzacken am Rücken
	local knochenFarbe = Color3.fromRGB(190, 180, 155)
	local stoff = farbe:Lerp(Color3.fromRGB(30, 25, 20), 0.6)
	ankleben(rumpf, "Schurz", Vector3.new(2.2, 1.5, 0.15), CFrame.new(0, -2.35, -0.95) * CFrame.Angles(math.rad(8), 0, 0), stoff, Enum.Material.Fabric)
	ankleben(rumpf, "SchurzHinten", Vector3.new(2.4, 1.2, 0.15), CFrame.new(0, -2.2, 0.95) * CFrame.Angles(math.rad(-8), 0, 0), stoff, Enum.Material.Fabric)
	if def.Rolle ~= "Schildtraeger" then
		for i, y in { 0.35, 0.85, 1.35 } do
			ankleben(rumpf, "Rippe", Vector3.new(2.3 - i * 0.2, 0.18, 0.14), CFrame.new(0, y, -1.02), knochenFarbe, Enum.Material.Slate)
		end
	end
	for i, y in { 0.2, 0.9, 1.6 } do
		ankleben(rumpf, "Zacke", Vector3.new(0.35, 0.5 + i * 0.1, 0.5), CFrame.new(0, y, 1.1) * CFrame.Angles(math.rad(-35), 0, 0), knochenFarbe, Enum.Material.Slate)
	end

	-- Glühende Augen
	for _, x in { -0.45, 0.45 } do
		ankleben(kopf, "Auge", Vector3.new(0.45, 0.25, 0.1), CFrame.new(x, 0.2, -1.01), def.Augen or Color3.fromRGB(255, 60, 30), Enum.Material.Neon)
	end

	-- Aussehen je nach Rolle
	local knochen = Color3.fromRGB(200, 190, 165)
	if def.Rolle == "Schuetze" then
		ankleben(armR, "Kugel", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, -1.9, -0.3), def.Augen or Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball)
	elseif def.Rolle == "Rufer" then
		ankleben(kopf, "Kapuze", Vector3.new(2.3, 1.2, 2.3), CFrame.new(0, 0.8, 0.1), dunkler:Lerp(Color3.new(0, 0, 0), 0.4), Enum.Material.Fabric)
		ankleben(armR, "Stab", Vector3.new(0.3, 6, 0.3), CFrame.new(0, -0.5, -0.4), Color3.fromRGB(60, 45, 35), Enum.Material.Wood)
		ankleben(armR, "StabKristall", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 2.7, -0.4), def.Augen or Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball)
	elseif def.Rolle == "Schildtraeger" then
		local schild = ankleben(armL, "Schild", Vector3.new(3.2, 4, 0.5), CFrame.new(0.9, -0.6, -1.0), Color3.fromRGB(70, 60, 55), Enum.Material.CorrodedMetal)
		ankleben(schild, "Buckel", Vector3.new(0.9, 0.9, 0.4), CFrame.new(0, 0, -0.35), Color3.fromRGB(140, 110, 60), Enum.Material.Metal)
	else
		-- Krallen an beiden Armen
		for _, arm in { armL, armR } do
			for i = -1, 1 do
				ankleben(arm, "Kralle", Vector3.new(0.15, 0.8, 0.15), CFrame.new(i * 0.3, -2.0, -0.2) * CFrame.Angles(math.rad(-25), 0, 0), knochen, Enum.Material.Slate)
			end
		end
	end
	if def.Boss then
		-- Hörner und eine Krone aus Zacken
		ankleben(kopf, "HornL", Vector3.new(0.4, 1.8, 0.4), CFrame.new(-0.8, 1.4, 0) * CFrame.Angles(0, 0, math.rad(25)), knochen, Enum.Material.Slate)
		ankleben(kopf, "HornR", Vector3.new(0.4, 1.8, 0.4), CFrame.new(0.8, 1.4, 0) * CFrame.Angles(0, 0, math.rad(-25)), knochen, Enum.Material.Slate)
		ankleben(rumpf, "Schulterplatte", Vector3.new(4.2, 0.8, 2.4), CFrame.new(0, 1.9, 0), Color3.fromRGB(50, 45, 42), Enum.Material.CorrodedMetal)
	end

	-- ECHTES 3D-MODELL (falls vorhanden): Gesucht wird zuerst nach dem Monsternamen (z. B. "Moderling"),
	-- dann nach der Rolle (z. B. "Stuermer"). Bosse: erst ihr Name (z. B. "Der Erntebrecher"), dann "Boss".
	-- Gibt es keins, bleibt der Körper aus Teilen sichtbar (siehe Modelle.luau).
	local hoehe = 7.4 * g -- Füße bis Kopf: Beine 1.4 + Rumpf 4 + Kopf 2
	local fuesse = koerper.CFrame * CFrame.new(0, -(2 + 1.4) * g, 0)
	-- Arme, Beine und Kopf des Modells hängen an unseren Gliedern, damit sie sich mitbewegen.
	-- Elite-Monster bekommen einen leuchtenden Umriss in ihrer Namensfarbe (blau / gold).
	Modelle.monsterEinbauen(monster, {
		rumpf = rumpf,
		glieder = { Head = kopf, ArmL = armL, ArmR = armR, LegL = beinL, LegR = beinR },
		fuesse = fuesse,
		hoehe = hoehe,
		namen = if def.Boss then { def.Name, "Boss" } else { def.Art or def.Name, def.Rolle or "Stuermer" },
		umriss = if def.Elite and not def.Boss then NAMENSFARBE[def.Elite] else nil,
	})
	return monster, koerper, kopf
end

-- NAMENSSCHILD ------------------------------------------------------
local function namensschildBauen(monster, kopf, def, humanoid)
	local g = def.Groesse or 1
	local mods = def.EliteMods or {}
	local schild = Instance.new("BillboardGui")
	schild.Name = "Namensschild"
	schild.Size = UDim2.fromOffset(190, if #mods > 0 then 46 else 30)
	schild.StudsOffset = Vector3.new(0, 2.2 * g, 0)
	schild.MaxDistance = 70
	schild.AlwaysOnTop = true
	schild.Parent = kopf

	local nameText = Instance.new("TextLabel")
	nameText.Name = "NameText"
	nameText.Size = UDim2.new(1, 0, 0, 18)
	nameText.BackgroundTransparency = 1
	nameText.Font = Enum.Font.Garamond
	nameText.TextSize = 18
	nameText.TextColor3 = if def.Boss then NAMENSFARBE.Boss else NAMENSFARBE[def.Elite or 1]
	nameText.TextStrokeTransparency = 0.2
	nameText.Text = def.Name
	nameText.Parent = schild

	if #mods > 0 then
		local modText = Instance.new("TextLabel")
		modText.Size = UDim2.new(1, 0, 0, 14)
		modText.Position = UDim2.fromOffset(0, 18)
		modText.BackgroundTransparency = 1
		modText.Font = Enum.Font.Garamond
		modText.TextSize = 14
		modText.TextColor3 = Color3.fromRGB(200, 190, 180)
		modText.TextStrokeTransparency = 0.3
		modText.Text = table.concat(mods, " · ")
		modText.Parent = schild
	end

	if not def.Boss then
		-- Lebensbalken: erst sichtbar, wenn das Monster verletzt ist
		local rahmen = Instance.new("Frame")
		rahmen.Name = "Balken"
		rahmen.AnchorPoint = Vector2.new(0.5, 1)
		rahmen.Position = UDim2.fromScale(0.5, 1)
		rahmen.Size = UDim2.new(0.7, 0, 0, 6)
		rahmen.BackgroundColor3 = Color3.fromRGB(20, 10, 10)
		rahmen.BorderSizePixel = 0
		rahmen.Visible = false
		rahmen.Parent = schild
		local balken = Instance.new("Frame")
		balken.Size = UDim2.fromScale(1, 1)
		balken.BackgroundColor3 = Color3.fromRGB(180, 25, 25)
		balken.BorderSizePixel = 0
		balken.Parent = rahmen
		humanoid.HealthChanged:Connect(function(jetzt)
			rahmen.Visible = jetzt < humanoid.MaxHealth
			balken.Size = UDim2.fromScale(math.clamp(jetzt / humanoid.MaxHealth, 0, 1), 1)
		end)
	end
end

-- MONSTER ERSTELLEN -------------------------------------------------
function MonsterBauer.erstellen(position, def, ordner)
	local g = def.Groesse or 1
	local monster, koerper, kopf = koerperBauen(def)
	-- Das ganze Model (Körper und alle angehängten Teile) an die Stelle setzen
	monster.PrimaryPart = koerper
	monster:PivotTo(CFrame.new(position + Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)) + 0.1, 0)))

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = koerper:GetAttribute("Beinhoehe") + 0.1 -- Wurzel so hoch halten, dass die Beine den Boden berühren
	humanoid.MaxHealth = def.Leben
	humanoid.Health = def.Leben
	humanoid.WalkSpeed = def.Tempo
	humanoid.DisplayName = def.Name
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	humanoid.Parent = monster

	monster:SetAttribute("Grundtempo", def.Tempo)
	monster:SetAttribute("Rolle", def.Rolle or "Stuermer")
	if def.Boss then
		monster:SetAttribute("Boss", true)
		monster:SetAttribute("Schwer", true)
	end
	if g >= 1.4 then
		monster:SetAttribute("Schwer", true)
	end
	if def.Elite then
		monster:SetAttribute("Elite", def.Elite)
	end
	if def.Rolle == "Schildtraeger" then
		monster:SetAttribute("Schildtraeger", true)
	end
	monster:SetAttribute("Mods", table.concat(def.EliteMods or {}, " · "))
	for element, wert in def.Res or {} do
		monster:SetAttribute("Res_" .. element, wert)
	end

	namensschildBauen(monster, kopf, def, humanoid)
	CollectionService:AddTag(monster, "Monster")
	monster.Parent = ordner
	koerper:SetNetworkOwner(nil) -- der Server steuert das Monster

	local mods = def.EliteMods or {}
	local function hatMod(name)
		return table.find(mods, name) ~= nil
	end
	local element = def.Element or "Koerper"
	local function lebt()
		return monster.Parent ~= nil and humanoid.Health > 0
	end

	-- Schaden mit Verstärkung durch Rufer ("Gestärkt")
	local function schaden(faktor)
		local s = def.Schaden * (faktor or 1)
		if Zustaende.aktiv(monster, "Gestaerkt") then
			s *= 1.3
		end
		return s
	end

	-- STERBEN --------------------------------------------------------
	humanoid.Died:Connect(function()
		local angreiferId = monster:GetAttribute("LetzterAngreifer")
		local angreifer = angreiferId and Players:GetPlayerByUserId(angreiferId)
		local boden = koerper.Position - Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)), 0)
		if angreifer then
			angreifer:SetAttribute("Kills", (angreifer:GetAttribute("Kills") or 0) + 1)
			-- GRUPPEN: Erfahrung und Beute bekommen alle Mitspieler in der Nähe, jeder seine EIGENE Beute.
			-- Das zusätzliche Leben durch die Gruppe (GruppenFaktor) zählt nicht für die Erfahrung.
			local empfaenger = Gruppen.empfaenger(angreifer, boden)
			local erfahrung = math.ceil(def.Leben / (def.GruppenFaktor or 1) / 7) * (def.ErfahrungFaktor or 1) * (def.ErfahrungMal or 1)
			local anteil = Gruppenregeln.erfahrungsAnteil(#empfaenger)
			for _, p in empfaenger do
				Charakter.erfahrungGeben(p, math.ceil(erfahrung * anteil))
				Beute.monsterBeute(boden, p, {
					Stufe = def.Stufe or 1,
					Gold = def.Gold or 0,
					BeuteChance = def.BeuteChance,
					MindestSeltenheit = def.MindestSeltenheit,
					Anzahl = def.Anzahl,
					Boss = def.Boss,
				})
			end
		end
		-- Berstend: explodiert nach einer kurzen Warnung
		if hatMod("Berstend") then
			task.spawn(Gefahren.kreisAngriff, boden, 7, 0.9, def.Schaden * 2, element)
		end
		task.wait(1.2)
		monster:Destroy()
	end)

	if def.Boss then
		-- Bosse steuert Bosse.luau (Phasen, große Angriffe)
		return monster
	end

	-- VERHALTEN -----------------------------------------------------
	local reichweite = 3 + koerper.Size.Z / 2
	local diener = {}

	-- Ein normaler Nahkampf-Schlag: ausholen, dann treffen, wer noch nah und vorne steht
	local function schlagen(ziel, player)
		MonsterBauer.angriffZeigen(monster, "Schlag", Einstellungen.MonsterAusholZeit) -- Animation auf dem Gerät
		monster:SetAttribute("Steht", workspace:GetServerTimeNow() + Einstellungen.MonsterAusholZeit + 0.1)
		Zustaende.tempoAktualisieren(monster)
		task.wait(Einstellungen.MonsterAusholZeit)
		if not lebt() or Zustaende.handlungsunfaehig(monster) or not ziel.Parent then
			return
		end
		local richtung = ziel.Position - koerper.Position
		local flachR = Vector3.new(richtung.X, 0, richtung.Z)
		local vorne = flachR.Magnitude < 1 or koerper.CFrame.LookVector:Dot(flachR.Unit) > -0.2
		if flachR.Magnitude < reichweite + 1.5 and vorne then
			local echt = Kampf.spielerTreffen(player, schaden(), element, "Angriff")
			if echt > 0 and hatMod("Vampirisch") then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + echt * 2)
			end
		end
	end

	-- Schwerer Schlag (nur seltene Monster): rote Bodenwarnung um sich herum
	local function schwererSchlag()
		MonsterBauer.angriffZeigen(monster, "Stampfer", 0.9)
		monster:SetAttribute("Steht", workspace:GetServerTimeNow() + 1.1)
		Zustaende.tempoAktualisieren(monster)
		local boden = koerper.Position - Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)) - 0.1, 0)
		Gefahren.kreisAngriff(boden, 7 * g, 0.9, schaden(1.6), element, lebt)
	end

	local function schiessen(ziel)
		MonsterBauer.angriffZeigen(monster, "Wurf", 0.6)
		monster:SetAttribute("Steht", workspace:GetServerTimeNow() + 0.8)
		Zustaende.tempoAktualisieren(monster)
		task.wait(0.6)
		if not lebt() or Zustaende.handlungsunfaehig(monster) or not ziel.Parent then
			return
		end
		local start = koerper.Position + Vector3.new(0, 1.5 * g, 0) + koerper.CFrame.LookVector * 2
		local richtung = (ziel.Position - start).Unit
		Gefahren.geschoss(start, richtung, 45, schaden(), element, { ordner })
	end

	local function rufen()
		MonsterBauer.angriffZeigen(monster, "Ruf", 0.6)
		if def.Staerkt then
			-- Stärkt alle Monster in der Nähe für 5 Sekunden
			for _, anderes in CollectionService:GetTagged("Monster") do
				local w = anderes:FindFirstChild("HumanoidRootPart")
				if w and (w.Position - koerper.Position).Magnitude < 22 then
					anderes:SetAttribute("Gestaerkt", workspace:GetServerTimeNow() + 5)
				end
			end
			Effekte.ring(koerper.Position - Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)) - 0.2, 0), 22, def.Augen or Color3.new(1, 1, 0.5))
			return
		end
		-- Diener herbeirufen (höchstens 4 gleichzeitig)
		for i = #diener, 1, -1 do
			if not diener[i].Parent then
				table.remove(diener, i)
			end
		end
		for _ = 1, math.min(2, 4 - #diener) do
			local d = {
				Name = "Diener", Rolle = "Stuermer", Farbe = (def.Farbe or Color3.new(0.4, 0.3, 0.3)):Lerp(Color3.new(0, 0, 0), 0.3),
				Augen = def.Augen, Leben = math.floor(def.Leben * 0.45), Schaden = def.Schaden * 0.7, Tempo = def.Tempo + 2,
				Groesse = 0.75, Element = def.Element, Stufe = def.Stufe, Gold = 1, BeuteChance = 0, ErfahrungMal = 0.4,
			}
			local versatz = Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))
			local boden = koerper.Position - Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)), 0) + versatz
			table.insert(diener, MonsterBauer.erstellen(boden, d, ordner))
		end
	end

	-- Hauptschleife des Monsters
	task.spawn(function()
		local letzterAngriff = 0
		local angriffe = 0
		local letzterRuf = os.clock() - 4
		local letzterSprung = os.clock()
		local letzteSpur = 0
		while lebt() do
			local ziel, player, abstand = naechsterSpieler(koerper.Position, Einstellungen.MonsterSichtweite)
			if Zustaende.handlungsunfaehig(monster) then
				humanoid:MoveTo(koerper.Position)
			elseif ziel and player then
				local rolle = def.Rolle or "Stuermer"
				local bereit = os.clock() - letzterAngriff >= Einstellungen.MonsterErholung + 0.6

				-- Schattensprung: taucht hinter dem Spieler auf
				if hatMod("Schattensprung") and os.clock() - letzterSprung > 7 and abstand < 30 then
					letzterSprung = os.clock()
					local hinter = ziel.CFrame * CFrame.new(0, 0, 4)
					Effekte.funken(koerper.Position, Color3.fromRGB(120, 60, 160), true)
					monster:PivotTo(CFrame.lookAt(hinter.Position, ziel.Position))
					Effekte.funken(hinter.Position, Color3.fromRGB(120, 60, 160), true)
				end

				if rolle == "Schuetze" then
					-- Abstand halten: zu nah → zurückweichen, zu weit → näher kommen
					local weg = (koerper.Position - ziel.Position) * Vector3.new(1, 0, 1)
					if abstand < 12 and weg.Magnitude > 0.1 then
						humanoid:MoveTo(koerper.Position + weg.Unit * 8)
					elseif abstand > 30 then
						humanoid:MoveTo(ziel.Position)
					else
						humanoid:MoveTo(koerper.Position)
						koerper.CFrame = CFrame.lookAt(koerper.Position, Vector3.new(ziel.Position.X, koerper.Position.Y, ziel.Position.Z))
						if os.clock() - letzterAngriff > 2.2 then
							letzterAngriff = os.clock()
							schiessen(ziel)
						end
					end
				elseif rolle == "Rufer" then
					local weg = (koerper.Position - ziel.Position) * Vector3.new(1, 0, 1)
					if abstand < 14 and weg.Magnitude > 0.1 then
						humanoid:MoveTo(koerper.Position + weg.Unit * 8)
					elseif abstand > 28 then
						humanoid:MoveTo(ziel.Position)
					else
						humanoid:MoveTo(koerper.Position)
					end
					if os.clock() - letzterRuf > 8 then
						letzterRuf = os.clock()
						rufen()
					end
				else
					-- Stürmer und Schildträger
					if abstand > reichweite - 0.5 then
						humanoid:MoveTo(ziel.Position)
					else
						humanoid:MoveTo(koerper.Position)
						koerper.CFrame = CFrame.lookAt(koerper.Position, Vector3.new(ziel.Position.X, koerper.Position.Y, ziel.Position.Z))
					end
					if abstand < reichweite + 0.5 and bereit then
						letzterAngriff = os.clock()
						angriffe += 1
						if def.Elite == 3 and angriffe % 3 == 0 then
							schwererSchlag()
						else
							schlagen(ziel, player)
						end
						letzterAngriff = os.clock()
					end
				end

				-- Verstärkend: stärkt Monster in der Nähe dauernd
				if hatMod("Verstärkend") then
					for _, anderes in CollectionService:GetTagged("Monster") do
						local w = anderes:FindFirstChild("HumanoidRootPart")
						if w and anderes ~= monster and (w.Position - koerper.Position).Magnitude < 15 then
							anderes:SetAttribute("Gestaerkt", workspace:GetServerTimeNow() + 1)
						end
					end
				end
				-- Brandspur: hinterlässt brennenden Boden
				if hatMod("Brandspur") and os.clock() - letzteSpur > 1.5 and koerper.AssemblyLinearVelocity.Magnitude > 3 then
					letzteSpur = os.clock()
					local boden = koerper.Position - Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)) - 0.1, 0)
					Gefahren.flaeche(CFrame.new(boden), Vector3.new(5, 0.3, 5), "Glut", 3, def.Schaden * 0.3)
				end
			else
				humanoid:MoveTo(koerper.Position)
			end
			task.wait(0.2)
		end
	end)

	-- Glühend: brennt jede Sekunde alle Spieler in der Nähe
	if hatMod("Glühend") then
		local glut = Instance.new("Fire")
		glut.Size = 4 * g
		glut.Color = Color3.fromRGB(255, 100, 20)
		glut.Parent = koerper
		task.spawn(function()
			while lebt() do
				task.wait(1)
				for _, s in Gefahren.spielerListe() do
					if (s.wurzel.Position - koerper.Position).Magnitude < 9 then
						Kampf.spielerTreffen(s.player, def.Schaden * 0.25, "Glut", "Flaeche")
					end
				end
			end
		end)
	end

	return monster
end

return MonsterBauer
