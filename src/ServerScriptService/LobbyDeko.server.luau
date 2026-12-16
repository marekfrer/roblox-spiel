-- LobbyDeko.server.luau
-- Baut die STADT (Lobby) „Die Goldene Halle“: hell, prächtig und übersichtlich.
-- Marmorboden mit Goldstreifen, rote Teppiche als Wege, Marmorbögen, goldene Feuerschalen.
-- Jede Station hat ihren eigenen Platz, man sieht sofort, wo was ist.
-- (Startpunkt und Portale baut Gebiete.server.luau. Plan: ideen/level-masterprompt.md)
--
-- Grundriss (von oben, Norden = Portale):
--
--   ┌──────────── Rückwand mit Bannern ────────────┐                 z = -64
--   │  Portal1   Portal2   Portal3   Portal4       │  Portalhalle     z = -54
--   │ ═══════════ Querteppich der Halle ══════════ │                  z = -46
--   │                    ║                          │
--   │                 Marmorbogen                   │                  z = -24
--   │ Händler ═══ goldenes Podest + Feuer ═══ Truhe │                  z =   0
--   │                    ║                 Amboss   │
--   │                 Marmorbogen                   │                  z =  22
--   │                 Startpunkt                    │                  z =  40
--   └──────────── Balustrade ──────────────────────┘                  z =  60
--   links und rechts: Säulengang (x = ±49), außen Zypressen

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Bauhelfer = require(script.Parent.Bauhelfer)
local Modelle = require(script.Parent.Modelle) -- echte 3D-Modelle, falls vorhanden (sonst Bausteine)
local block = Bauhelfer.block

local BODEN = 0.5 -- Oberkante der Wiese
local OBEN = BODEN + 0.2 -- Oberkante des Marmorbodens

local deko = Instance.new("Folder")
deko.Name = "LobbyDeko"
deko.Parent = workspace

-- Farben der Stadt
local MARMOR = Color3.fromRGB(196, 186, 170) -- nicht zu hell, sonst blendet der Boden
local MARMOR_DUNKEL = Color3.fromRGB(128, 118, 106)
local GOLD = Color3.fromRGB(212, 172, 88)
local GOLD_DUNKEL = Color3.fromRGB(150, 112, 50)
local TEPPICH = Color3.fromRGB(150, 24, 24)
local TEPPICH_DUNKEL = Color3.fromRGB(105, 16, 18)
local HOLZ = Color3.fromRGB(86, 56, 36)
local METALL = Color3.fromRGB(45, 42, 40)

-- Zufall mit festem Startwert: Die Stadt sieht bei jedem Start gleich aus
local zufall = Random.new(42)

-- Gold glänzt ein wenig
local function gold(eigenschaften, eltern)
	eigenschaften.Color = eigenschaften.Color or GOLD
	eigenschaften.Material = Enum.Material.Metal
	eigenschaften.Reflectance = 0.08
	return block(eigenschaften, eltern)
end

---------------------------------------------------------------------
-- BODEN: heller Marmor mit Goldstreifen (wie Einlegearbeit) und dunklem Rand
---------------------------------------------------------------------
block({ Name = "Marmorboden", Size = Vector3.new(110, 0.2, 130), Position = Vector3.new(0, BODEN + 0.1, -5), Color = MARMOR, Material = Enum.Material.Marble }, deko)
block({ Name = "Randstreifen", Size = Vector3.new(114, 0.18, 134), Position = Vector3.new(0, BODEN + 0.09, -5), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, deko)
for x = -40, 40, 20 do
	gold({ Name = "Goldlinie", Size = Vector3.new(0.4, 0.04, 128), Position = Vector3.new(x, OBEN + 0.02, -5), CanCollide = false }, deko)
end
for zz = -60, 50, 22 do
	gold({ Name = "Goldlinie", Size = Vector3.new(108, 0.04, 0.4), Position = Vector3.new(0, OBEN + 0.02, zz), CanCollide = false }, deko)
end

---------------------------------------------------------------------
-- TEPPICHE: die "Wege" der Stadt. Rot mit Goldkante und goldenen Rauten.
---------------------------------------------------------------------
-- von/bis = Mittelpunkte der Enden (auf dem Boden), breite = Breite des Teppichs
local function teppich(von, bis, breite)
	local mitte = (von + bis) / 2
	local laenge = (bis - von).Magnitude
	local cf = CFrame.lookAt(mitte, bis) + Vector3.new(0, OBEN + 0.05, 0)
	block({ Name = "Teppich", Size = Vector3.new(breite, 0.1, laenge), CFrame = cf, Color = TEPPICH, Material = Enum.Material.Fabric, CanCollide = false }, deko)
	block({ Name = "TeppichInnen", Size = Vector3.new(breite - 3, 0.1, laenge - 2), CFrame = cf + Vector3.new(0, 0.02, 0), Color = TEPPICH_DUNKEL, Material = Enum.Material.Fabric, CanCollide = false }, deko)
	for _, seite in { -1, 1 } do
		gold({ Name = "Teppichkante", Size = Vector3.new(0.5, 0.12, laenge), CFrame = cf * CFrame.new(seite * (breite / 2 - 0.8), 0.03, 0), CanCollide = false }, deko)
	end
	-- Goldene Rauten in der Mitte, alle 8 Studs
	for t = -laenge / 2 + 5, laenge / 2 - 5, 8 do
		gold({ Name = "Teppichraute", Size = Vector3.new(1.6, 0.12, 1.6), CFrame = cf * CFrame.new(0, 0.05, t) * CFrame.Angles(0, math.rad(45), 0), CanCollide = false }, deko)
	end
end
teppich(Vector3.new(0, 0, 50), Vector3.new(0, 0, 11), 10) -- vom Start zum Podest
teppich(Vector3.new(0, 0, -11), Vector3.new(0, 0, -42), 10) -- vom Podest zur Portalhalle
teppich(Vector3.new(-44, 0, -47), Vector3.new(44, 0, -47), 8) -- quer durch die Portalhalle
teppich(Vector3.new(-36, 0, 0), Vector3.new(-11, 0, 0), 8) -- zum Händler
teppich(Vector3.new(11, 0, 0), Vector3.new(36, 0, 0), 8) -- zu Truhe und Amboss

---------------------------------------------------------------------
-- FEUERSCHALEN aus Gold (warmes Licht entlang der Teppiche)
---------------------------------------------------------------------
local function goldSchale(position, groesse, schatten)
	local modell = Instance.new("Model")
	modell.Name = "Feuerschale"
	modell.Parent = deko
	local s = groesse or 1
	block({ Name = "Sockel", Size = Vector3.new(2.4, 0.6, 2.4) * Vector3.new(s, 1, s), Position = position + Vector3.new(0, 0.3, 0), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, modell)
	gold({ Name = "Staender", Size = Vector3.new(0.8 * s, 3.6 * s, 0.8 * s), Position = position + Vector3.new(0, 0.6 + 1.8 * s, 0) }, modell)
	local schale = gold({
		Name = "Schale", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9 * s, 3.4 * s, 3.4 * s),
		CFrame = CFrame.new(position + Vector3.new(0, 0.6 + 3.8 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)),
	}, modell)
	local _, licht = Bauhelfer.feuer(schale, 3.5 * s)
	licht.Range = 18 * s
	licht.Brightness = 0.8
	licht.Shadows = schatten == true
	return schale
end
for _, zz in { 32, 16, -16, -34 } do
	for _, x in { -8, 8 } do
		goldSchale(Vector3.new(x, OBEN, zz), 1, zz == 16 and x == 8)
	end
end

---------------------------------------------------------------------
-- DAS HERZ DER STADT: goldenes Podest mit großer Feuerschale
---------------------------------------------------------------------
do
	local podest = Instance.new("Model")
	podest.Name = "Podest"
	podest.Parent = deko
	gold({ Name = "Podestrand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 22, 22), CFrame = CFrame.new(0, OBEN + 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = GOLD_DUNKEL }, podest)
	block({ Name = "Podest", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 19, 19), CFrame = CFrame.new(0, OBEN + 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = MARMOR, Material = Enum.Material.Marble }, podest)
	-- Achteck-Muster aus Gold im Podest
	for i = 1, 8 do
		local w = i / 8 * math.pi * 2
		gold({ Name = "Podestmuster", Size = Vector3.new(0.4, 0.06, 7), CFrame = CFrame.new(math.cos(w) * 6.6, OBEN + 0.77, math.sin(w) * 6.6) * CFrame.Angles(0, -w, 0), CanCollide = false }, podest)
	end
	local schale = goldSchale(Vector3.new(0, OBEN + 0.75, 0), 1.7, true)
	local licht = schale:FindFirstChildOfClass("PointLight")
	licht.Range = 32
	licht.Brightness = 1.2
	-- Funken, die aufsteigen
	local funken = Instance.new("ParticleEmitter")
	funken.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	funken.Color = ColorSequence.new(Color3.fromRGB(255, 180, 70))
	funken.LightEmission = 1
	funken.Size = NumberSequence.new(0.15)
	funken.Lifetime = NumberRange.new(1.5, 3)
	funken.Rate = 14
	funken.Speed = NumberRange.new(3, 6)
	funken.SpreadAngle = Vector2.new(25, 25)
	funken.Acceleration = Vector3.new(0, 1, 0)
	funken.Parent = schale
end

---------------------------------------------------------------------
-- MARMORBÖGEN über dem Hauptteppich, mit roten Bannern
---------------------------------------------------------------------
local function bogen(zz, weite)
	local modell = Instance.new("Model")
	modell.Name = "Marmorbogen"
	modell.Parent = deko
	local hoehe = 13
	for _, x in { -weite, weite } do
		block({ Name = "Bogenfuss", Size = Vector3.new(3.6, 1.2, 3.6), Position = Vector3.new(x, OBEN + 0.6, zz), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, modell)
		block({ Name = "Bogenpfeiler", Size = Vector3.new(2.6, hoehe, 2.6), Position = Vector3.new(x, OBEN + hoehe / 2, zz), Color = MARMOR, Material = Enum.Material.Marble }, modell)
		gold({ Name = "Pfeilerring", Size = Vector3.new(3, 0.5, 3), Position = Vector3.new(x, OBEN + hoehe - 0.5, zz) }, modell)
		-- Banner am Pfeiler (zur Teppichseite hin)
		local bannerX = x - math.sign(x) * 1.6
		block({ Name = "Banner", Size = Vector3.new(0.15, 7, 2.6), Position = Vector3.new(bannerX, OBEN + hoehe - 5, zz), Color = TEPPICH, Material = Enum.Material.Fabric, CanCollide = false }, modell)
		gold({ Name = "Bannerzeichen", Size = Vector3.new(0.05, 1.2, 1.2), CFrame = CFrame.new(bannerX - math.sign(x) * 0.1, OBEN + hoehe - 4, zz) * CFrame.Angles(math.rad(45), 0, 0), CanCollide = false }, modell)
	end
	-- Halbkreis aus Marmorsteinen (der eigentliche Bogen), oben ein goldener Schlussstein
	local stuecke = 9
	for k = 0, stuecke - 1 do
		local w = (k + 0.5) / stuecke * math.pi
		local p = Vector3.new(math.cos(w) * weite, OBEN + hoehe + math.sin(w) * weite * 0.55, zz)
		local tangente = Vector3.new(-math.sin(w) * weite, math.cos(w) * weite * 0.55, 0).Unit
		local laenge = weite * math.pi / stuecke * 1.15
		local teil = block({
			Name = "Bogenstein", Size = Vector3.new(laenge, 1.8, 3),
			CFrame = CFrame.fromMatrix(p, tangente, Vector3.new(0, 0, 1):Cross(tangente)),
			Color = MARMOR, Material = Enum.Material.Marble,
		}, modell)
		if k == math.floor(stuecke / 2) then
			gold({ Name = "Schlussstein", Size = Vector3.new(1.8, 2.4, 3.3), CFrame = teil.CFrame }, modell)
		end
	end
end
bogen(22, 9)
bogen(-24, 9)

---------------------------------------------------------------------
-- PORTALHALLE: Rückwand mit Pilastern und Bannern hinter den Portalen
---------------------------------------------------------------------
do
	local halle = Instance.new("Model")
	halle.Name = "Portalhalle"
	halle.Parent = deko
	local zWand = -66
	block({ Name = "Rueckwand", Size = Vector3.new(110, 20, 3), Position = Vector3.new(0, OBEN + 10, zWand), Color = MARMOR, Material = Enum.Material.Marble }, halle)
	gold({ Name = "Wandfries", Size = Vector3.new(110, 0.8, 3.3), Position = Vector3.new(0, OBEN + 17, zWand) }, halle)
	gold({ Name = "Wandsockel", Size = Vector3.new(110, 0.6, 3.3), Position = Vector3.new(0, OBEN + 1.5, zWand), Color = GOLD_DUNKEL }, halle)
	-- Pilaster zwischen den Portalen, Banner dazwischen
	local anzahl = #Einstellungen.Level
	for i = 0, anzahl do
		local x = (i - anzahl / 2) * 20
		block({ Name = "Pilaster", Size = Vector3.new(3, 20, 1.6), Position = Vector3.new(x, OBEN + 10, zWand + 2), Color = MARMOR_DUNKEL:Lerp(MARMOR, 0.5), Material = Enum.Material.Marble }, halle)
		gold({ Name = "Kapitell", Size = Vector3.new(3.6, 1, 2), Position = Vector3.new(x, OBEN + 19, zWand + 2) }, halle)
	end
	for i = 1, anzahl do
		local x = (i - (anzahl + 1) / 2) * 20
		block({ Name = "Wandbanner", Size = Vector3.new(5, 12, 0.15), Position = Vector3.new(x, OBEN + 11, zWand + 1.6), Color = TEPPICH, Material = Enum.Material.Fabric, CanCollide = false }, halle)
		gold({ Name = "Bannerzeichen", Size = Vector3.new(2, 2, 0.05), CFrame = CFrame.new(x, OBEN + 13, zWand + 1.7) * CFrame.Angles(0, 0, math.rad(45)), CanCollide = false }, halle)
	end
end

---------------------------------------------------------------------
-- SÄULENGANG links und rechts, BALUSTRADE ringsum
---------------------------------------------------------------------
local function saeule(position, hoehe)
	-- Mit Modell "Saeule" (ServerStorage > Modelle > Deko) steht dort eine echte Säule
	if Modelle.dekoAufstellen("Saeule", deko, position, hoehe, 0) then
		return
	end
	block({ Name = "Saeulenfuss", Size = Vector3.new(4, 1.2, 4), Position = position + Vector3.new(0, 0.6, 0), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, deko)
	block({ Name = "Saeule", Shape = Enum.PartType.Cylinder, Size = Vector3.new(hoehe, 2.6, 2.6), CFrame = CFrame.new(position + Vector3.new(0, hoehe / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = MARMOR, Material = Enum.Material.Marble }, deko)
	gold({ Name = "Kapitell", Size = Vector3.new(3.6, 1.2, 3.6), Position = position + Vector3.new(0, hoehe + 0.6, 0) }, deko)
end
for zz = -54, 48, 17 do
	saeule(Vector3.new(-49, OBEN, zz), 16)
	saeule(Vector3.new(49, OBEN, zz), 16)
end
-- Dach des Säulengangs (Gebälk), damit es wie eine Halle wirkt
for _, x in { -49, 49 } do
	block({ Name = "Gebaelk", Size = Vector3.new(4.5, 1.6, 108), Position = Vector3.new(x, OBEN + 17.9, -3), Color = MARMOR, Material = Enum.Material.Marble }, deko)
	gold({ Name = "Gebaelkband", Size = Vector3.new(4.7, 0.4, 108), Position = Vector3.new(x, OBEN + 17.2, -3) }, deko)
end

local function balustrade(von, bis)
	local mitte = (von + bis) / 2
	local laenge = (bis - von).Magnitude
	local cf = CFrame.lookAt(mitte, bis)
	block({ Name = "Handlauf", Size = Vector3.new(1.4, 0.6, laenge), CFrame = cf + Vector3.new(0, OBEN + 3, 0), Color = MARMOR, Material = Enum.Material.Marble }, deko)
	block({ Name = "Sockelleiste", Size = Vector3.new(1.4, 0.6, laenge), CFrame = cf + Vector3.new(0, OBEN + 0.3, 0), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, deko)
	-- unsichtbare Wand, damit niemand darüberspringt
	block({ Name = "Grenze", Size = Vector3.new(1.4, 14, laenge), CFrame = cf + Vector3.new(0, OBEN + 7, 0), Transparency = 1 }, deko)
	for t = -laenge / 2, laenge / 2, 1.6 do
		block({ Name = "Docke", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 0.7, 0.7), CFrame = cf * CFrame.new(0, OBEN + 1.6, t) * CFrame.Angles(0, 0, math.rad(90)), Color = MARMOR, Material = Enum.Material.Marble }, deko)
	end
end
balustrade(Vector3.new(-55, 0, 60), Vector3.new(55, 0, 60)) -- Süden
balustrade(Vector3.new(-55, 0, 60), Vector3.new(-55, 0, -66)) -- Westen
balustrade(Vector3.new(55, 0, 60), Vector3.new(55, 0, -66)) -- Osten

-- Zwei goldene Obelisken am Startpunkt
for _, x in { -14, 14 } do
	block({ Name = "Obeliskfuss", Size = Vector3.new(3.4, 1.4, 3.4), Position = Vector3.new(x, OBEN + 0.7, 44), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, deko)
	gold({ Name = "Obelisk", Size = Vector3.new(1.8, 9, 1.8), Position = Vector3.new(x, OBEN + 5.9, 44) }, deko)
	gold({ Name = "Obeliskspitze", Size = Vector3.new(1.3, 1.3, 1.3), CFrame = CFrame.new(x, OBEN + 10.8, 44) * CFrame.Angles(math.rad(45), 0, math.rad(45)) }, deko)
end

---------------------------------------------------------------------
-- ZYPRESSEN außerhalb der Balustrade (dunkelgrün, schlank)
---------------------------------------------------------------------
local function zypresse(position)
	local h = zufall:NextNumber(12, 17)
	block({ Name = "Stamm", Size = Vector3.new(0.8, 3, 0.8), Position = position + Vector3.new(0, 1.5, 0), Color = Color3.fromRGB(60, 44, 32), Material = Enum.Material.Wood }, deko)
	-- Krone aus drei übereinander gestapelten, nach oben schmaler werdenden Zylindern
	-- (eine "Ball"-Form bleibt in Roblox immer rund, deshalb schwebten früher Kugeln)
	local gruen = Color3.fromRGB(78, 104, 62):Lerp(Color3.fromRGB(58, 82, 48), zufall:NextNumber())
	for i, breite in { 4.6, 3.4, 1.8 } do
		local stueck = h / 3
		block({
			Name = "Krone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(stueck + 0.5, breite, breite),
			CFrame = CFrame.new(position + Vector3.new(0, 2.5 + stueck * (i - 0.5), 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = gruen, Material = Enum.Material.LeafyGrass,
		}, deko)
	end
end
for zz = -60, 56, 14 do
	zypresse(Vector3.new(-62, BODEN, zz))
	zypresse(Vector3.new(62, BODEN, zz))
end
for x = -50, 50, 14 do
	zypresse(Vector3.new(x, BODEN, 67))
end

---------------------------------------------------------------------
-- HÄNDLER (Westen): Stand mit rot-goldenem Baldachin
---------------------------------------------------------------------
do
	local stand = Instance.new("Model")
	stand.Name = "Haendlerstand"
	stand.Parent = deko
	local mitte = Vector3.new(-41, OBEN, 0)

	-- Kleine Marmorplattform, damit die Station als eigener Platz wirkt
	block({ Name = "Plattform", Size = Vector3.new(12, 0.3, 14), Position = mitte + Vector3.new(0, 0.15, 0), Color = MARMOR_DUNKEL:Lerp(MARMOR, 0.4), Material = Enum.Material.Marble }, stand)
	block({ Name = "Tisch", Size = Vector3.new(3, 0.5, 8), Position = mitte + Vector3.new(2, 3.2, 0), Color = HOLZ, Material = Enum.Material.WoodPlanks }, stand)
	gold({ Name = "Tischkante", Size = Vector3.new(3.2, 0.2, 8.2), Position = mitte + Vector3.new(2, 2.9, 0) }, stand)
	block({ Name = "Tischfront", Size = Vector3.new(0.3, 2.6, 8), Position = mitte + Vector3.new(3.4, 1.6, 0), Color = TEPPICH, Material = Enum.Material.Fabric }, stand)

	-- Goldene Pfosten und Baldachin mit Fransen
	for _, ecke in { Vector3.new(-3.5, 0, -5), Vector3.new(3.5, 0, -5), Vector3.new(-3.5, 0, 5), Vector3.new(3.5, 0, 5) } do
		gold({ Name = "Pfosten", Size = Vector3.new(0.5, 9, 0.5), Position = mitte + ecke + Vector3.new(0, 4.8, 0) }, stand)
	end
	block({ Name = "Dach", Size = Vector3.new(8.5, 0.3, 11.5), CFrame = CFrame.new(mitte + Vector3.new(0, 9.4, 0)) * CFrame.Angles(0, 0, math.rad(8)), Color = TEPPICH, Material = Enum.Material.Fabric }, stand)
	gold({ Name = "Dachkante", Size = Vector3.new(8.7, 0.5, 0.2), CFrame = CFrame.new(mitte + Vector3.new(0, 9.1, 5.8)) * CFrame.Angles(0, 0, math.rad(8)) }, stand)
	gold({ Name = "Dachkante", Size = Vector3.new(8.7, 0.5, 0.2), CFrame = CFrame.new(mitte + Vector3.new(0, 9.1, -5.8)) * CFrame.Angles(0, 0, math.rad(8)) }, stand)

	-- Waren: Kisten, Tränke, Schriftrollen
	block({ Name = "Kiste", Size = Vector3.new(1.4, 1.4, 1.4), Position = mitte + Vector3.new(2, 4.15, -2.6), Color = HOLZ, Material = Enum.Material.WoodPlanks }, stand)
	for i, farbe in { Color3.fromRGB(190, 25, 25), Color3.fromRGB(35, 70, 210), Color3.fromRGB(210, 170, 40) } do
		block({ Name = "Trank", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Position = mitte + Vector3.new(2, 3.8, i * 0.9 - 0.5), Color = farbe, Material = Enum.Material.Glass, Transparency = 0.2 }, stand)
	end
	block({ Name = "Rolle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 0.4, 0.4), Position = mitte + Vector3.new(2, 3.65, 2.8), Color = Color3.fromRGB(220, 205, 170), Material = Enum.Material.SmoothPlastic }, stand)

	local laterne = gold({ Name = "Laterne", Size = Vector3.new(0.8, 1, 0.8), Position = mitte + Vector3.new(3.5, 7.4, -5) }, stand)
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 190, 110)
	licht.Range = 18
	licht.Brightness = 1.6
	licht.Parent = laterne
	licht:AddTag("Flackern")

	Bauhelfer.schild(stand:FindFirstChild("Dach"), "Händler", 3)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HaendlerPrompt"
	prompt.ActionText = "Handeln"
	prompt.ObjectText = "Händler"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = stand:FindFirstChild("Tisch")
end

---------------------------------------------------------------------
-- TRUHE und AMBOSS (Osten)
-- Truhe und Amboss haben ein "ProximityPrompt": Wer davorsteht, sieht "[F] Öffnen".
-- Das Fenster öffnet dann das Gerät (Truhe.client.luau, Handwerk.client.luau).
---------------------------------------------------------------------
local function prompt(teil, name, text, objekt)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = text
	p.ObjectText = objekt
	p.KeyboardKeyCode = Enum.KeyCode.F
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.Parent = teil
	return p
end

do
	-- Plattform für beide Stationen
	block({ Name = "Plattform", Size = Vector3.new(12, 0.3, 26), Position = Vector3.new(41, OBEN + 0.15, 0), Color = MARMOR_DUNKEL:Lerp(MARMOR, 0.4), Material = Enum.Material.Marble }, deko)

	-- Truhe: große beschlagene Kiste mit Goldbeschlägen
	local truhe = Instance.new("Model")
	truhe.Name = "Truhe"
	truhe.Parent = deko
	local mitte = Vector3.new(41, OBEN + 0.3, -7)
	local kiste = block({ Name = "Kiste", Size = Vector3.new(2.8, 2.4, 4.2), Position = mitte + Vector3.new(0, 1.2, 0), Color = HOLZ, Material = Enum.Material.WoodPlanks }, truhe)
	block({ Name = "Deckel", Size = Vector3.new(3, 0.6, 4.4), Position = mitte + Vector3.new(0, 2.7, 0), Color = HOLZ:Lerp(Color3.new(0, 0, 0), 0.2), Material = Enum.Material.WoodPlanks }, truhe)
	for _, zz in { -1.7, 1.7 } do
		gold({ Name = "Beschlag", Size = Vector3.new(3.1, 3.1, 0.3), Position = mitte + Vector3.new(0, 1.5, zz) }, truhe)
	end
	gold({ Name = "Schloss", Size = Vector3.new(0.2, 0.8, 0.7), Position = mitte + Vector3.new(-1.5, 2.2, 0) }, truhe)
	prompt(kiste, "TruhePrompt", "Öffnen", "Truhe")
	Bauhelfer.schild(kiste, "Truhe", 3)

	-- Amboss mit Esse (Glut) daneben
	local schmiede = Instance.new("Model")
	schmiede.Name = "Amboss"
	schmiede.Parent = deko
	local m2 = Vector3.new(40, OBEN + 0.3, 7)
	block({ Name = "Klotz", Size = Vector3.new(2, 2, 2), Position = m2 + Vector3.new(0, 1, 0), Color = Color3.fromRGB(70, 50, 35), Material = Enum.Material.Wood }, schmiede)
	local amboss = block({ Name = "AmbossKopf", Size = Vector3.new(1.4, 1, 3.4), Position = m2 + Vector3.new(0, 2.5, 0), Color = METALL, Material = Enum.Material.Metal }, schmiede)
	block({ Name = "Horn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 0.8, 0.8), CFrame = CFrame.new(m2 + Vector3.new(0, 2.6, 2.3)) * CFrame.Angles(0, math.rad(90), 0), Color = METALL, Material = Enum.Material.Metal }, schmiede)
	local esse = block({ Name = "Esse", Size = Vector3.new(3, 2.5, 3), Position = m2 + Vector3.new(3.5, 1.25, 0), Color = MARMOR_DUNKEL, Material = Enum.Material.Brick }, schmiede)
	local glut = block({ Name = "Glut", Size = Vector3.new(2.2, 0.3, 2.2), Position = m2 + Vector3.new(3.5, 2.6, 0), Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon, CanCollide = false }, schmiede)
	Bauhelfer.feuer(glut, 2)
	prompt(amboss, "AmbossPrompt", "Schmieden", "Amboss")
	Bauhelfer.schild(esse, "Amboss", 5)
end

---------------------------------------------------------------------
-- LAND UND BERGE rund um die Stadt (statt Meer und Himmel bis zum Horizont)
---------------------------------------------------------------------
do
	local terrain = workspace.Terrain
	-- Grasland um die Stadt. WICHTIG: deutlich UNTER dem Marmorboden, sonst wächst das Gelände
	-- (Terrain rechnet in 4er-Blöcken) über den Boden der Stadt (so war es am 16.12.).
	local gelaende = BODEN - 2.5
	terrain:FillBlock(CFrame.new(0, gelaende - 6, -5), Vector3.new(800, 12, 800), Enum.Material.Grass)
	-- Felsbrocken und sanfte Hügel zwischen Stadt und Bergen
	for _ = 1, 40 do
		local winkel = zufall:NextNumber(0, math.pi * 2)
		local abstand = zufall:NextNumber(115, 175)
		local r = zufall:NextNumber(8, 18)
		terrain:FillBall(Vector3.new(math.cos(winkel) * abstand, gelaende - r * 0.6, -5 + math.sin(winkel) * abstand), r, Enum.Material.Grass)
	end
	for _ = 1, 30 do
		local winkel = zufall:NextNumber(0, math.pi * 2)
		local abstand = zufall:NextNumber(120, 190)
		local b = zufall:NextNumber(6, 14)
		terrain:FillBlock(CFrame.new(math.cos(winkel) * abstand, gelaende + b * 0.2, -5 + math.sin(winkel) * abstand)
			* CFrame.Angles(zufall:NextNumber(-0.5, 0.5), zufall:NextNumber(0, 6.28), zufall:NextNumber(-0.5, 0.5)), Vector3.new(b, b, b), Enum.Material.Rock)
	end
	-- Schroffes Gebirge aus dunklem Fels mit Schnee auf den hohen Gipfeln
	Bauhelfer.bergring(Vector3.new(0, gelaende, -5), 110, 110, 90, zufall, Enum.Material.Rock, 1.3, true)
end
