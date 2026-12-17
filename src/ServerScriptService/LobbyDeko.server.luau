-- LobbyDeko.server.luau
-- Baut die STADT (Lobby) „Die Goldene Halle“: hell, prächtig und aufgeräumt.
-- Marmorboden mit Goldstreifen, rote Teppiche als Wege, Marmorbögen, goldene Feuerschalen.
-- Jede Station hat ihren eigenen Platz und eine Figur (NPC), man sieht sofort, wo was ist.
-- Reisen geht nur noch über den WEGPUNKT im Norden (Weltkarte, Taste N). Portale gibt es keine mehr.
-- (Startpunkt baut Gebiete.server.luau, den Wegpunkt Wegpunkt.server.luau.)
--
-- Grundriss (von oben, Norden = Wegpunkt):
--
--   ┌──────────── Rückwand mit Bannern ─────────────┐                z = -66
--   │   Chronistin       WEGPUNKT                   │                z = -44
--   │                    ║                           │
--   │                 Marmorbogen                    │                z = -24
--   │ Händlerin ══ goldenes Podest + Feuer ══ Truhe  │                z =   0
--   │                    ║                 Schmied   │
--   │                 Marmorbogen                    │                z =  22
--   │                 Startpunkt                     │                z =  40
--   └──────────── Balustrade ───────────────────────┘                z =  60
--   links und rechts: Säulengang (x = ±49), außen Zypressen
--
-- WICHTIG gegen FLACKERN (Z-Fighting): Zwei Flächen dürfen nie genau in derselben Ebene liegen und
-- sich überlappen. Darum hat jede flache Schicht ihre eigene Höhe (siehe HOEHE unten, immer mindestens
-- 0.06 Studs Abstand) und Teile, die sich berühren, sind leicht unterschiedlich groß.
-- Prüfen ohne Studio: tests/test_flackern.luau (Anleitung in tests/README.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Bauhelfer = require(script.Parent.Bauhelfer)
local Modelle = require(script.Parent.Modelle) -- echte 3D-Modelle, falls vorhanden (sonst Bausteine)
local block = Bauhelfer.block
local _ = ReplicatedStorage

local BODEN = 0.5 -- Oberkante der Wiese
local OBEN = BODEN + 0.2 -- Oberkante des Marmorbodens

-- Oberkanten der flachen Schichten auf dem Boden (von unten nach oben)
local HOEHE = {
	rand = BODEN + 0.1, -- dunkler Randstreifen, liegt tiefer als der Marmor
	linieQuer = OBEN + 0.1, -- Goldlinien von Ost nach West
	linieLang = OBEN + 0.16, -- Goldlinien von Nord nach Süd (an Kreuzungen höher, sonst flackern sie)
	teppich = OBEN + 0.26, -- roter Teppich
	teppichInnen = OBEN + 0.34, -- dunkle Mitte des Teppichs
	teppichKante = OBEN + 0.36, -- Goldkante (liegt nur auf dem roten Teil)
	teppichRaute = OBEN + 0.42, -- goldene Rauten (liegen auf der dunklen Mitte)
	plattform = OBEN + 0.3, -- Plattformen der Stationen
}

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

-- Flache Schicht auf dem Boden: Unterkante = Marmor, Oberkante = oben
local function schicht(eigenschaften, eltern, oben, cf)
	local dicke = oben - OBEN
	eigenschaften.Size = Vector3.new(eigenschaften.Size.X, dicke, eigenschaften.Size.Z)
	eigenschaften.CFrame = cf + Vector3.new(0, OBEN + dicke / 2, 0)
	eigenschaften.Position = nil
	return block(eigenschaften, eltern)
end

---------------------------------------------------------------------
-- BODEN: heller Marmor mit Goldstreifen (wie Einlegearbeit) und dunklem Rand
---------------------------------------------------------------------
block({ Name = "Marmorboden", Size = Vector3.new(110, OBEN - BODEN, 130), Position = Vector3.new(0, (BODEN + OBEN) / 2, -5), Color = MARMOR, Material = Enum.Material.Marble }, deko)
-- Der Rand ist breiter, aber niedriger als der Marmor: so liegen die Oberseiten nie auf gleicher Höhe
block({ Name = "Randstreifen", Size = Vector3.new(114, HOEHE.rand - BODEN, 134), Position = Vector3.new(0, (BODEN + HOEHE.rand) / 2, -5), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, deko)
for x = -40, 40, 20 do
	if x ~= 0 then -- in der Mitte liegt der Teppich
		schicht({ Name = "Goldlinie", Size = Vector3.new(0.4, 0, 128), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.08, CanCollide = false }, deko, HOEHE.linieLang, CFrame.new(x, 0, -5))
	end
end
for zz = -60, 50, 22 do
	schicht({ Name = "Goldlinie", Size = Vector3.new(108, 0, 0.4), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.08, CanCollide = false }, deko, HOEHE.linieQuer, CFrame.new(0, 0, zz))
end

---------------------------------------------------------------------
-- TEPPICHE: die "Wege" der Stadt. Rot mit Goldkante und goldenen Rauten.
---------------------------------------------------------------------
-- von/bis = Mittelpunkte der Enden (auf dem Boden), breite = Breite des Teppichs
local function teppich(von, bis, breite)
	local mitte = (von + bis) / 2
	local laenge = (bis - von).Magnitude
	local cf = CFrame.lookAt(mitte, bis)
	schicht({ Name = "Teppich", Size = Vector3.new(breite, 0, laenge), Color = TEPPICH, Material = Enum.Material.Fabric, CanCollide = false }, deko, HOEHE.teppich, cf)
	schicht({ Name = "TeppichInnen", Size = Vector3.new(breite - 3, 0, laenge - 2), Color = TEPPICH_DUNKEL, Material = Enum.Material.Fabric, CanCollide = false }, deko, HOEHE.teppichInnen, cf)
	for _, seite in { -1, 1 } do
		schicht({ Name = "Teppichkante", Size = Vector3.new(0.5, 0, laenge - 0.2), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.08, CanCollide = false }, deko, HOEHE.teppichKante, cf * CFrame.new(seite * (breite / 2 - 0.8), 0, 0))
	end
	-- Goldene Rauten in der Mitte, alle 8 Studs
	for t = -laenge / 2 + 5, laenge / 2 - 5, 8 do
		schicht({ Name = "Teppichraute", Size = Vector3.new(1.6, 0, 1.6), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.08, CanCollide = false }, deko, HOEHE.teppichRaute, cf * CFrame.new(0, 0, t) * CFrame.Angles(0, math.rad(45), 0))
	end
end
teppich(Vector3.new(0, 0, 50), Vector3.new(0, 0, 11.2), 10) -- vom Start zum Podest
teppich(Vector3.new(0, 0, -11.2), Vector3.new(0, 0, -36), 10) -- vom Podest zum Wegpunkt
teppich(Vector3.new(-34.6, 0, 0), Vector3.new(-11.2, 0, 0), 8) -- zur Händlerin
teppich(Vector3.new(11.2, 0, 0), Vector3.new(34.6, 0, 0), 8) -- zu Truhe und Schmied
teppich(Vector3.new(-8, 0, -44), Vector3.new(-17.7, 0, -44), 6) -- vom Wegpunkt zur Chronistin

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
for _, zz in { 32, 16, -16, -30 } do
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
	-- Achteck-Muster aus Gold im Podest (kurze Striche, die sich nicht berühren)
	for i = 1, 8 do
		local w = i / 8 * math.pi * 2
		gold({ Name = "Podestmuster", Size = Vector3.new(0.4, 0.1, 4.2), CFrame = CFrame.new(math.cos(w) * 6.6, OBEN + 0.8, math.sin(w) * 6.6) * CFrame.Angles(0, -w, 0), CanCollide = false }, podest)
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
		gold({ Name = "Pfeilerring", Size = Vector3.new(3.3, 0.5, 3.3), Position = Vector3.new(x, OBEN + hoehe - 1.2, zz) }, modell)
		-- Banner am Pfeiler (zur Teppichseite hin)
		local bannerX = x - math.sign(x) * 1.6
		block({ Name = "Banner", Size = Vector3.new(0.15, 7, 2.6), Position = Vector3.new(bannerX, OBEN + hoehe - 5, zz), Color = TEPPICH, Material = Enum.Material.Fabric, CanCollide = false }, modell)
		gold({ Name = "Bannerzeichen", Size = Vector3.new(0.05, 1.2, 1.2), CFrame = CFrame.new(bannerX - math.sign(x) * 0.12, OBEN + hoehe - 4, zz) * CFrame.Angles(math.rad(45), 0, 0), CanCollide = false }, modell)
	end
	-- Halbkreis aus Marmorsteinen (der eigentliche Bogen), oben ein goldener Schlussstein.
	-- Die Steine überlappen sich: darum ist jeder zweite etwas dicker, sonst flackern Vorder- und Rückseite.
	local stuecke = 9
	for k = 0, stuecke - 1 do
		local w = (k + 0.5) / stuecke * math.pi
		local p = Vector3.new(math.cos(w) * weite, OBEN + hoehe + math.sin(w) * weite * 0.55, zz)
		local tangente = Vector3.new(-math.sin(w) * weite, math.cos(w) * weite * 0.55, 0).Unit
		local laenge = weite * math.pi / stuecke * 1.15
		local teil = block({
			Name = "Bogenstein", Size = Vector3.new(laenge, if k % 2 == 0 then 1.8 else 1.95, if k % 2 == 0 then 3 else 3.2),
			CFrame = CFrame.fromMatrix(p, tangente, Vector3.new(0, 0, 1):Cross(tangente)),
			Color = MARMOR, Material = Enum.Material.Marble,
		}, modell)
		if k == math.floor(stuecke / 2) then
			gold({ Name = "Schlussstein", Size = Vector3.new(1.8, 2.4, 3.5), CFrame = teil.CFrame }, modell)
		end
	end
end
bogen(22, 9)
bogen(-24, 9)

---------------------------------------------------------------------
-- RÜCKWAND im Norden mit Pilastern und Bannern (Hintergrund für den Wegpunkt)
---------------------------------------------------------------------
do
	local wand = Instance.new("Model")
	wand.Name = "Rueckwand"
	wand.Parent = deko
	local zWand = -66
	block({ Name = "Rueckwand", Size = Vector3.new(110, 20, 3), Position = Vector3.new(0, OBEN + 10, zWand), Color = MARMOR, Material = Enum.Material.Marble }, wand)
	gold({ Name = "Wandfries", Size = Vector3.new(110.4, 0.8, 3.3), Position = Vector3.new(0, OBEN + 17, zWand) }, wand)
	gold({ Name = "Wandsockel", Size = Vector3.new(110.4, 0.6, 3.3), Position = Vector3.new(0, OBEN + 1.5, zWand), Color = GOLD_DUNKEL }, wand)
	-- 6 Pilaster, dazwischen 5 Banner; das mittlere Banner (hinter dem Wegpunkt) ist grün wie der Wegpunkt
	for i = 0, 5 do
		local x = (i - 2.5) * 20
		block({ Name = "Pilaster", Size = Vector3.new(3, 20.4, 1.6), Position = Vector3.new(x, OBEN + 10.2, zWand + 2), Color = MARMOR_DUNKEL:Lerp(MARMOR, 0.5), Material = Enum.Material.Marble }, wand)
		gold({ Name = "Kapitell", Size = Vector3.new(3.6, 1, 2), Position = Vector3.new(x, OBEN + 19.2, zWand + 2) }, wand)
	end
	for i = 1, 5 do
		local x = (i - 3) * 20
		local farbe = if i == 3 then Color3.fromRGB(40, 110, 60) else TEPPICH
		block({ Name = "Wandbanner", Size = Vector3.new(5, 12, 0.15), Position = Vector3.new(x, OBEN + 10, zWand + 1.75), Color = farbe, Material = Enum.Material.Fabric, CanCollide = false }, wand)
		gold({ Name = "Bannerzeichen", Size = Vector3.new(2, 2, 0.05), CFrame = CFrame.new(x, OBEN + 12, zWand + 1.87) * CFrame.Angles(0, 0, math.rad(45)), CanCollide = false }, wand)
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
	gold({ Name = "Gebaelkband", Size = Vector3.new(4.7, 0.4, 108.3), Position = Vector3.new(x, OBEN + 17.2, -3) }, deko)
end

local function balustrade(von, bis)
	local mitte = (von + bis) / 2
	local laenge = (bis - von).Magnitude
	local cf = CFrame.lookAt(mitte, bis)
	block({ Name = "Handlauf", Size = Vector3.new(1.4, 0.6, laenge), CFrame = cf + Vector3.new(0, OBEN + 3, 0), Color = MARMOR, Material = Enum.Material.Marble }, deko)
	block({ Name = "Sockelleiste", Size = Vector3.new(1.4, 0.6, laenge), CFrame = cf + Vector3.new(0, OBEN + 0.3, 0), Color = MARMOR_DUNKEL, Material = Enum.Material.Marble }, deko)
	-- unsichtbare Wand, damit niemand darüberspringt
	block({ Name = "Grenze", Size = Vector3.new(1.4, 14, laenge), CFrame = cf + Vector3.new(0, OBEN + 7, 0), Transparency = 1 }, deko)
	for t = -laenge / 2 + 0.8, laenge / 2 - 0.8, 1.6 do
		block({ Name = "Docke", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 0.7, 0.7), CFrame = cf * CFrame.new(0, OBEN + 1.6, t) * CFrame.Angles(0, 0, math.rad(90)), Color = MARMOR, Material = Enum.Material.Marble }, deko)
	end
end
balustrade(Vector3.new(-55.7, 0, 60), Vector3.new(55.7, 0, 60)) -- Süden
-- West und Ost enden an der Innenseite der Südseite (sonst überlappen sich die Ecken und flackern)
balustrade(Vector3.new(-55, 0, 59.3), Vector3.new(-55, 0, -64.5)) -- Westen
balustrade(Vector3.new(55, 0, 59.3), Vector3.new(55, 0, -64.5)) -- Osten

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
-- FIGUREN (NPCs): einfache Menschen aus Bausteinen, ganz ohne fremde Modelle.
-- Sie stehen still; Lobby.client.luau dreht ihren Kopf zum Spieler, wenn man näher kommt.
-- fuss = Punkt am Boden, blick = Richtung, in die die Figur schaut
-- aussehen = { gewand, oberteil, haut, haar, kapuze (true/false), schuerze (Farbe oder nil) }
---------------------------------------------------------------------
local function figur(name, titel, fuss, blick, aussehen)
	local modell = Instance.new("Model")
	modell.Name = "Npc_" .. name
	local cf = CFrame.lookAt(fuss, fuss + Vector3.new(blick.X, 0, blick.Z))
	local function teil(eig)
		eig.CanCollide = false
		return block(eig, modell)
	end
	-- Körper: langes Gewand unten, Oberteil darüber, Gürtel (jedes Teil etwas anders breit)
	teil({ Name = "Gewand", Size = Vector3.new(2.2, 3.2, 1.4), CFrame = cf * CFrame.new(0, 1.6, 0), Color = aussehen.gewand, Material = Enum.Material.Fabric })
	teil({ Name = "Oberteil", Size = Vector3.new(2, 1.7, 1.15), CFrame = cf * CFrame.new(0, 3.95, 0), Color = aussehen.oberteil, Material = Enum.Material.Fabric })
	gold({ Name = "Guertel", Size = Vector3.new(2.36, 0.3, 1.56), CFrame = cf * CFrame.new(0, 3.2, 0), Color = GOLD_DUNKEL, CanCollide = false }, modell)
	if aussehen.schuerze then
		teil({ Name = "Schuerze", Size = Vector3.new(1.7, 3.2, 0.12), CFrame = cf * CFrame.new(0, 2.5, -0.78), Color = aussehen.schuerze, Material = Enum.Material.Leather })
	end
	-- Arme leicht schräg nach vorn, Hände als Kugeln
	for _, seite in { -1, 1 } do
		local arm = cf * CFrame.new(seite * 1.32, 4.2, 0) * CFrame.Angles(math.rad(18), 0, math.rad(seite * 6)) * CFrame.new(0, -1.05, 0)
		teil({ Name = "Arm", Size = Vector3.new(0.62, 2.1, 0.62), CFrame = arm, Color = aussehen.oberteil, Material = Enum.Material.Fabric })
		teil({ Name = "Hand", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = arm * CFrame.new(0, -1.2, 0), Color = aussehen.haut, Material = Enum.Material.SmoothPlastic })
	end
	-- KOPF als eigenes Modell, damit der Client ihn drehen kann. "Hals" = Drehpunkt.
	local kopf = Instance.new("Model")
	kopf.Name = "Kopf"
	kopf.Parent = modell
	local hals = cf * CFrame.new(0, 4.8, 0)
	local function kopfteil(eig)
		eig.CanCollide = false
		return block(eig, kopf)
	end
	local gesicht = kopfteil({ Name = "Gesicht", Size = Vector3.new(1.1, 1.2, 1.1), CFrame = hals * CFrame.new(0, 0.7, 0), Color = aussehen.haut, Material = Enum.Material.SmoothPlastic })
	for _, x in { -0.24, 0.24 } do
		kopfteil({ Name = "Auge", Size = Vector3.new(0.16, 0.16, 0.08), CFrame = hals * CFrame.new(x, 0.82, -0.58), Color = Color3.fromRGB(25, 20, 18), Material = Enum.Material.SmoothPlastic })
	end
	if aussehen.kapuze then
		kopfteil({ Name = "Kapuze", Size = Vector3.new(1.4, 1.5, 1.3), CFrame = hals * CFrame.new(0, 0.78, 0.18), Color = aussehen.haar, Material = Enum.Material.Fabric })
	else
		kopfteil({ Name = "Haar", Size = Vector3.new(1.3, 0.42, 1.3), CFrame = hals * CFrame.new(0, 1.42, 0), Color = aussehen.haar, Material = Enum.Material.Fabric })
		kopfteil({ Name = "Hinterkopf", Size = Vector3.new(1.0, 1.0, 0.3), CFrame = hals * CFrame.new(0, 0.95, 0.66), Color = aussehen.haar, Material = Enum.Material.Fabric })
	end
	kopf.PrimaryPart = gesicht
	kopf:SetAttribute("Hals", hals.Position)
	modell:SetAttribute("Titel", titel)
	modell:AddTag("StadtNpc")
	-- Namensschild über dem Kopf
	Bauhelfer.schild(gesicht, titel, 2.2, Color3.fromRGB(240, 214, 150))
	modell.Parent = deko
	return modell, gesicht, cf
end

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

---------------------------------------------------------------------
-- HÄNDLERIN (Westen): Stand mit rot-goldenem Baldachin, sie steht hinter dem Tisch
---------------------------------------------------------------------
do
	local stand = Instance.new("Model")
	stand.Name = "Haendlerstand"
	stand.Parent = deko
	local mitte = Vector3.new(-41, OBEN, 0)

	-- Kleine Marmorplattform, damit die Station als eigener Platz wirkt
	block({ Name = "Plattform", Size = Vector3.new(12, HOEHE.plattform - OBEN, 14), Position = mitte + Vector3.new(0, (HOEHE.plattform - OBEN) / 2, 0), Color = MARMOR_DUNKEL:Lerp(MARMOR, 0.4), Material = Enum.Material.Marble }, stand)
	local p = Vector3.new(mitte.X, HOEHE.plattform, mitte.Z) -- Oberkante der Plattform
	block({ Name = "Tisch", Size = Vector3.new(3, 0.5, 8), Position = p + Vector3.new(2, 2.9, 0), Color = HOLZ, Material = Enum.Material.WoodPlanks }, stand)
	gold({ Name = "Tischkante", Size = Vector3.new(3.2, 0.2, 8.2), Position = p + Vector3.new(2, 2.6, 0) }, stand)
	block({ Name = "Tischfront", Size = Vector3.new(0.3, 2.5, 7.8), Position = p + Vector3.new(3.2, 1.25, 0), Color = TEPPICH, Material = Enum.Material.Fabric }, stand)

	-- Goldene Pfosten und Baldachin mit Fransen
	for _, ecke in { Vector3.new(-3.5, 0, -5), Vector3.new(3.5, 0, -5), Vector3.new(-3.5, 0, 5), Vector3.new(3.5, 0, 5) } do
		gold({ Name = "Pfosten", Size = Vector3.new(0.5, 9, 0.5), Position = p + ecke + Vector3.new(0, 4.5, 0) }, stand)
	end
	block({ Name = "Dach", Size = Vector3.new(8.5, 0.3, 11.5), CFrame = CFrame.new(p + Vector3.new(0, 9.1, 0)) * CFrame.Angles(0, 0, math.rad(8)), Color = TEPPICH, Material = Enum.Material.Fabric }, stand)
	gold({ Name = "Dachkante", Size = Vector3.new(8.7, 0.5, 0.2), CFrame = CFrame.new(p + Vector3.new(0, 8.8, 5.85)) * CFrame.Angles(0, 0, math.rad(8)) }, stand)
	gold({ Name = "Dachkante", Size = Vector3.new(8.7, 0.5, 0.2), CFrame = CFrame.new(p + Vector3.new(0, 8.8, -5.85)) * CFrame.Angles(0, 0, math.rad(8)) }, stand)

	-- Waren: Kisten, Tränke, Schriftrollen
	block({ Name = "Kiste", Size = Vector3.new(1.4, 1.4, 1.4), Position = p + Vector3.new(2, 3.85, -2.6), Color = HOLZ, Material = Enum.Material.WoodPlanks }, stand)
	for i, farbe in { Color3.fromRGB(190, 25, 25), Color3.fromRGB(35, 70, 210), Color3.fromRGB(210, 170, 40) } do
		block({ Name = "Trank", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Position = p + Vector3.new(2, 3.5, i * 0.9 - 0.5), Color = farbe, Material = Enum.Material.Glass, Transparency = 0.2 }, stand)
	end
	block({ Name = "Rolle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 0.4, 0.4), Position = p + Vector3.new(2, 3.35, 2.8), Color = Color3.fromRGB(220, 205, 170), Material = Enum.Material.SmoothPlastic }, stand)

	local laterne = gold({ Name = "Laterne", Size = Vector3.new(0.8, 1, 0.8), Position = p + Vector3.new(3.5, 7.1, -5) }, stand)
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 190, 110)
	licht.Range = 18
	licht.Brightness = 1.6
	licht.Parent = laterne
	licht:AddTag("Flackern")

	-- Die Händlerin hinter dem Tisch, sie schaut zur Stadtmitte
	figur("Haendlerin", "Mirela · Händlerin", p + Vector3.new(-0.6, 0, 0), Vector3.new(1, 0, 0), {
		gewand = Color3.fromRGB(120, 30, 40), oberteil = Color3.fromRGB(150, 110, 60),
		haut = Color3.fromRGB(224, 180, 140), haar = Color3.fromRGB(70, 40, 25),
	})
	prompt(stand:FindFirstChild("Tisch"), "HaendlerPrompt", "Handeln", "Händlerin").MaxActivationDistance = 12
end

---------------------------------------------------------------------
-- TRUHE und SCHMIED mit Amboss (Osten)
-- Truhe und Amboss haben ein "ProximityPrompt": Wer davorsteht, sieht "[F] Öffnen".
-- Das Fenster öffnet dann das Gerät (Truhe.client.luau, Handwerk.client.luau).
---------------------------------------------------------------------
do
	-- Plattform für beide Stationen
	block({ Name = "Plattform", Size = Vector3.new(12, HOEHE.plattform - OBEN, 26), Position = Vector3.new(41, (OBEN + HOEHE.plattform) / 2, 0), Color = MARMOR_DUNKEL:Lerp(MARMOR, 0.4), Material = Enum.Material.Marble }, deko)
	local y = HOEHE.plattform

	-- Truhe: große beschlagene Kiste mit Goldbeschlägen
	local truhe = Instance.new("Model")
	truhe.Name = "Truhe"
	truhe.Parent = deko
	local mitte = Vector3.new(41, y, -7)
	local kiste = block({ Name = "Kiste", Size = Vector3.new(2.8, 2.4, 4.2), Position = mitte + Vector3.new(0, 1.2, 0), Color = HOLZ, Material = Enum.Material.WoodPlanks }, truhe)
	block({ Name = "Deckel", Size = Vector3.new(3, 0.6, 4.4), Position = mitte + Vector3.new(0, 2.7, 0), Color = HOLZ:Lerp(Color3.new(0, 0, 0), 0.2), Material = Enum.Material.WoodPlanks }, truhe)
	for _, zz in { -1.7, 1.7 } do
		-- Beschläge sind breiter und höher als der Deckel (sonst flackern ihre Seiten)
		gold({ Name = "Beschlag", Size = Vector3.new(3.2, 3.3, 0.3), Position = mitte + Vector3.new(0, 1.55, zz) }, truhe)
	end
	gold({ Name = "Schloss", Size = Vector3.new(0.2, 0.8, 0.7), Position = mitte + Vector3.new(-1.62, 2.2, 0) }, truhe)
	prompt(kiste, "TruhePrompt", "Öffnen", "Truhe")
	Bauhelfer.schild(kiste, "Truhe", 3)

	-- Amboss mit Esse (Glut) daneben
	local schmiede = Instance.new("Model")
	schmiede.Name = "Amboss"
	schmiede.Parent = deko
	local m2 = Vector3.new(40, y, 7)
	block({ Name = "Klotz", Size = Vector3.new(2, 2, 2), Position = m2 + Vector3.new(0, 1, 0), Color = Color3.fromRGB(70, 50, 35), Material = Enum.Material.Wood }, schmiede)
	local amboss = block({ Name = "AmbossKopf", Size = Vector3.new(1.4, 1, 3.4), Position = m2 + Vector3.new(0, 2.5, 0), Color = METALL, Material = Enum.Material.Metal }, schmiede)
	block({ Name = "Horn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 0.8, 0.8), CFrame = CFrame.new(m2 + Vector3.new(0, 2.55, 2.3)) * CFrame.Angles(0, math.rad(90), 0), Color = METALL, Material = Enum.Material.Metal }, schmiede)
	block({ Name = "Esse", Size = Vector3.new(3, 2.5, 3), Position = m2 + Vector3.new(3.5, 1.25, 0), Color = MARMOR_DUNKEL, Material = Enum.Material.Brick }, schmiede)
	local glut = block({ Name = "Glut", Size = Vector3.new(2.2, 0.3, 2.2), Position = m2 + Vector3.new(3.5, 2.6, 0), Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon, CanCollide = false }, schmiede)
	Bauhelfer.feuer(glut, 2)
	prompt(amboss, "AmbossPrompt", "Schmieden", "Amboss")

	-- Der Schmied steht hinter dem Amboss (zwischen Amboss und Esse), Lederschürze, Blick zur Stadt
	local _, _, schmiedCf = figur("Schmied", "Brann · Schmied", m2 + Vector3.new(1.9, 0, 3.0), Vector3.new(-1, 0, 0), {
		gewand = Color3.fromRGB(60, 52, 46), oberteil = Color3.fromRGB(95, 80, 66),
		haut = Color3.fromRGB(200, 150, 110), haar = Color3.fromRGB(40, 32, 28), schuerze = Color3.fromRGB(80, 50, 30),
	})
	-- Hammer in der rechten Hand
	local hand = schmiedCf * CFrame.new(1.32, 1.6, -0.95)
	block({ Name = "Hammerstiel", Size = Vector3.new(0.22, 1.8, 0.22), CFrame = hand * CFrame.new(0, 0.3, 0), Color = HOLZ, Material = Enum.Material.Wood, CanCollide = false }, schmiede)
	block({ Name = "Hammerkopf", Size = Vector3.new(0.5, 0.5, 1.0), CFrame = hand * CFrame.new(0, 1.25, 0), Color = METALL, Material = Enum.Material.Metal, CanCollide = false }, schmiede)
end

---------------------------------------------------------------------
-- CHRONISTIN (Nordwesten, neben dem Wegpunkt): sagt, was als Nächstes zu tun ist.
-- Ihr Fenster baut Lobby.client.luau ("GespraechPrompt").
---------------------------------------------------------------------
do
	local platz = Instance.new("Model")
	platz.Name = "Chronistin"
	platz.Parent = deko
	local mitte = Vector3.new(-22, OBEN, -44)
	-- Runde Plattform mit Lesepult und einem Stapel Bücher
	block({ Name = "Plattform", Shape = Enum.PartType.Cylinder, Size = Vector3.new(HOEHE.plattform - OBEN, 9, 9), CFrame = CFrame.new(mitte + Vector3.new(0, (HOEHE.plattform - OBEN) / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = MARMOR_DUNKEL:Lerp(MARMOR, 0.4), Material = Enum.Material.Marble }, platz)
	local p = Vector3.new(mitte.X, HOEHE.plattform, mitte.Z)
	block({ Name = "Pultfuss", Size = Vector3.new(0.7, 3, 0.7), Position = p + Vector3.new(1.8, 1.5, 0), Color = HOLZ, Material = Enum.Material.Wood }, platz)
	local pult = block({ Name = "Pult", Size = Vector3.new(1.6, 0.25, 2.2), CFrame = CFrame.new(p + Vector3.new(1.8, 3.15, 0)) * CFrame.Angles(0, 0, math.rad(-20)), Color = HOLZ, Material = Enum.Material.WoodPlanks }, platz)
	block({ Name = "Buch", Size = Vector3.new(1.1, 0.16, 1.6), CFrame = pult.CFrame * CFrame.new(0, 0.2, 0), Color = Color3.fromRGB(230, 220, 190), Material = Enum.Material.SmoothPlastic, CanCollide = false }, platz)
	for i, farbe in { Color3.fromRGB(90, 30, 30), Color3.fromRGB(30, 50, 90), Color3.fromRGB(40, 70, 40) } do
		block({ Name = "Buecherstapel", Size = Vector3.new(1.2 - i * 0.1, 0.35, 0.9 - i * 0.05), CFrame = CFrame.new(p + Vector3.new(-2, 0.175 + (i - 1) * 0.35, 2)) * CFrame.Angles(0, i * 0.4, 0), Color = farbe, Material = Enum.Material.Fabric }, platz)
	end
	local kerze = block({ Name = "Kerze", Size = Vector3.new(0.25, 0.25, 0.25), Position = p + Vector3.new(-2, 1.25, 2), Color = Color3.fromRGB(255, 200, 120), Material = Enum.Material.Neon, CanCollide = false }, platz)
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 190, 120)
	licht.Range = 12
	licht.Brightness = 1.2
	licht.Parent = kerze
	licht:AddTag("Flackern")

	local _, gesicht = figur("Chronistin", "Ysolde · Chronistin", p + Vector3.new(-0.2, 0, 0), Vector3.new(1, 0, 0.35), {
		gewand = Color3.fromRGB(40, 48, 78), oberteil = Color3.fromRGB(58, 66, 98),
		haut = Color3.fromRGB(236, 200, 170), haar = Color3.fromRGB(30, 34, 58), kapuze = true,
	})
	local gespraech = prompt(gesicht, "GespraechPrompt", "Sprechen", "Chronistin")
	gespraech.MaxActivationDistance = 11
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
	-- Unter der Stadt (und der Wiese, 220 x 220) KEIN Gras-Terrain: Roblox lässt auf Gras echte
	-- Grashalme wachsen (Terrain.Decoration), und die stechen durch den Marmorboden (Mareks Screenshot 17.12.).
	-- Darum dort nackte Erde, ein Stück größer als die Wiese, und eine Lage tiefer.
	terrain:FillBlock(CFrame.new(0, gelaende - 6, 0), Vector3.new(236, 12.5, 236), Enum.Material.Ground)
	terrain:FillBlock(CFrame.new(0, gelaende + 2, 0), Vector3.new(236, 4, 236), Enum.Material.Air)
	-- Felsbrocken und sanfte Hügel zwischen Stadt und Bergen
	for _ = 1, 40 do
		local winkel = zufall:NextNumber(0, math.pi * 2)
		local abstand = zufall:NextNumber(132, 180) -- außerhalb der Wiese (bis 110), sonst ragt Gras durch sie
		local r = zufall:NextNumber(8, 18)
		terrain:FillBall(Vector3.new(math.cos(winkel) * abstand, gelaende - r * 0.6, -5 + math.sin(winkel) * abstand), r, Enum.Material.Grass)
	end
	for _ = 1, 30 do
		local winkel = zufall:NextNumber(0, math.pi * 2)
		local abstand = zufall:NextNumber(135, 190)
		local b = zufall:NextNumber(6, 14)
		terrain:FillBlock(CFrame.new(math.cos(winkel) * abstand, gelaende + b * 0.2, -5 + math.sin(winkel) * abstand)
			* CFrame.Angles(zufall:NextNumber(-0.5, 0.5), zufall:NextNumber(0, 6.28), zufall:NextNumber(-0.5, 0.5)), Vector3.new(b, b, b), Enum.Material.Rock)
	end
	-- Schroffes Gebirge aus dunklem Fels mit Schnee auf den hohen Gipfeln
	Bauhelfer.bergring(Vector3.new(0, gelaende, -5), 110, 110, 90, zufall, Enum.Material.Rock, 1.3, true)
end
