-- LobbyDeko.server.luau
-- Verschönert die Lobby im düsteren Fantasy-Stil:
-- Steinplatz, Lagerfeuer in der Mitte, Feuerschalen, Ruinensäulen,
-- tote Bäume, ein Händlerstand und Banner neben den Portalen.
-- (Startpunkt und Portale baut Gebiete.server.luau.)
--
-- Grundriss (von oben, Norden = Portale):
--   Banner  Portal1  Portal2  Portal3  Banner       z = -33
--     Feuerschale                 Feuerschale      z = -12
--  Händler         Lagerfeuer                      z =   0
--     Feuerschale                 Feuerschale      z =   8
--                  Startpunkt                      z =  20
--  ringsum: Ruinensäulen (Abstand 38) und tote Bäume (Abstand 44)

local Bauhelfer = require(script.Parent.Bauhelfer)
local Modelle = require(script.Parent.Modelle) -- echte 3D-Modelle, falls vorhanden (sonst Bausteine)
local block = Bauhelfer.block

local BODEN = 0.5 -- Oberkante der Wiese

local deko = Instance.new("Folder")
deko.Name = "LobbyDeko"
deko.Parent = workspace

-- Farben für den Stil
local STEIN = Color3.fromRGB(85, 82, 78)
local STEIN_DUNKEL = Color3.fromRGB(55, 52, 50)
local HOLZ = Color3.fromRGB(70, 48, 32)
local STOFF_ROT = Color3.fromRGB(100, 20, 20)
local METALL = Color3.fromRGB(45, 42, 40)

-- Zufall mit festem Startwert: Die Lobby sieht bei jedem Start gleich aus
local zufall = Random.new(42)

---------------------------------------------------------------------
-- STEINPLATZ
---------------------------------------------------------------------
-- Ein flacher Zylinder liegt normalerweise auf der Seite. Um 90° gedreht wird er zur runden Scheibe.
block({
	Name = "Steinplatz",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(0.4, 50, 50),
	CFrame = CFrame.new(0, BODEN + 0.2, -2) * CFrame.Angles(0, 0, math.rad(90)),
	Color = STEIN_DUNKEL,
	Material = Enum.Material.Cobblestone,
}, deko)

-- Weg vom Platz zu den Portalen
block({
	Name = "Weg",
	Size = Vector3.new(10, 0.4, 14),
	Position = Vector3.new(0, BODEN + 0.2, -26),
	Color = STEIN_DUNKEL,
	Material = Enum.Material.Cobblestone,
}, deko)

---------------------------------------------------------------------
-- LAGERFEUER IN DER MITTE
---------------------------------------------------------------------
local lagerfeuer = Instance.new("Model")
lagerfeuer.Name = "Lagerfeuer"
lagerfeuer.Parent = deko

-- Steinkreis
for i = 1, 10 do
	local winkel = (i / 10) * math.pi * 2
	block({
		Name = "Stein",
		Size = Vector3.new(1.2, 0.9, 1.2) * zufall:NextNumber(0.8, 1.2),
		CFrame = CFrame.new(math.cos(winkel) * 2.6, BODEN + 0.6, math.sin(winkel) * 2.6)
			* CFrame.Angles(0, zufall:NextNumber(0, math.pi), 0),
		Color = STEIN,
		Material = Enum.Material.Rock,
	}, lagerfeuer)
end

-- Gekreuzte Holzscheite
for i = 1, 3 do
	block({
		Name = "Holzscheit",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3.5, 0.6, 0.6),
		CFrame = CFrame.new(0, BODEN + 0.6, 0) * CFrame.Angles(0, math.rad(i * 60), math.rad(15)),
		Color = HOLZ,
		Material = Enum.Material.Wood,
	}, lagerfeuer)
end

-- Unsichtbarer Block, an dem Feuer und Licht hängen
local glut = block({
	Name = "Glut",
	Size = Vector3.new(1, 1, 1),
	Position = Vector3.new(0, BODEN + 1.2, 0),
	Transparency = 1,
	CanCollide = false,
}, lagerfeuer)
local _, feuerLicht = Bauhelfer.feuer(glut, 7)
feuerLicht.Range = 40
feuerLicht.Brightness = 3

-- Funken, die aufsteigen
local funken = Instance.new("ParticleEmitter")
funken.Texture = "rbxasset://textures/particles/sparkles_main.dds"
funken.Color = ColorSequence.new(Color3.fromRGB(255, 170, 60))
funken.LightEmission = 1
funken.Size = NumberSequence.new(0.15)
funken.Lifetime = NumberRange.new(1.5, 3)
funken.Rate = 12
funken.Speed = NumberRange.new(3, 6)
funken.SpreadAngle = Vector2.new(25, 25)
funken.Acceleration = Vector3.new(0, 1, 0)
funken.Parent = glut

---------------------------------------------------------------------
-- FEUERSCHALEN
---------------------------------------------------------------------
local function feuerschale(position)
	local modell = Instance.new("Model")
	modell.Name = "Feuerschale"
	modell.Parent = deko

	block({
		Name = "Sockel",
		Size = Vector3.new(1.6, 3.5, 1.6),
		Position = position + Vector3.new(0, 1.75, 0),
		Color = STEIN,
		Material = Enum.Material.Rock,
	}, modell)
	local schale = block({
		Name = "Schale",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, 3, 3),
		CFrame = CFrame.new(position + Vector3.new(0, 3.9, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = METALL,
		Material = Enum.Material.CorrodedMetal,
	}, modell)
	Bauhelfer.feuer(schale, 3.5)
end

feuerschale(Vector3.new(-18, BODEN, -12))
feuerschale(Vector3.new(18, BODEN, -12))
feuerschale(Vector3.new(-18, BODEN, 8))
feuerschale(Vector3.new(18, BODEN, 8))

---------------------------------------------------------------------
-- RUINENSÄULEN IM KREIS
---------------------------------------------------------------------
for i = 1, 12 do
	local winkel = (i / 12) * math.pi * 2 + 0.2
	local hoehe = zufall:NextNumber(5, 16)
	local kaputt = zufall:NextNumber() < 0.35 -- manche Säulen sind umgekippt
	local position = Vector3.new(math.cos(winkel) * 38, BODEN, math.sin(winkel) * 38)

	local neigung = if kaputt then CFrame.Angles(math.rad(zufall:NextNumber(10, 25)), 0, 0) else CFrame.new()
	-- Mit Modell "Saeule" (ServerStorage > Modelle > Deko) steht dort eine echte Ruinensäule
	local modell = Modelle.dekoAufstellen("Saeule", deko, position, hoehe, -winkel)
	if modell then
		if kaputt then
			-- Umgekippte Säulen: das Modell genauso schräg stellen wie die Bausteine
			modell:PivotTo(CFrame.new(position) * CFrame.Angles(0, -winkel, 0) * neigung * CFrame.Angles(0, winkel, 0) * CFrame.new(position):Inverse() * modell:GetPivot())
		end
		continue
	end
	block({
		Name = "Saeule",
		Size = Vector3.new(2.5, hoehe, 2.5),
		CFrame = CFrame.new(position) * CFrame.Angles(0, -winkel, 0) * neigung * CFrame.new(0, hoehe / 2, 0),
		Color = STEIN:Lerp(STEIN_DUNKEL, zufall:NextNumber()),
		Material = Enum.Material.Slate,
	}, deko)
	-- Säulenfuß
	block({
		Name = "Saeulenfuss",
		Size = Vector3.new(3.5, 1, 3.5),
		CFrame = CFrame.new(position + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, -winkel, 0),
		Color = STEIN_DUNKEL,
		Material = Enum.Material.Slate,
	}, deko)
end

---------------------------------------------------------------------
-- TOTE BÄUME
---------------------------------------------------------------------
local function toterBaum(position)
	-- Mit Modell "ToterBaum" (ServerStorage > Modelle > Deko) steht hier ein echter Baum
	if Modelle.dekoAufstellen("ToterBaum", deko, position, zufall:NextNumber(10, 16), zufall:NextNumber(0, math.pi * 2)) then
		return
	end
	local modell = Instance.new("Model")
	modell.Name = "ToterBaum"
	modell.Parent = deko

	local hoehe = zufall:NextNumber(10, 16)
	local schief = CFrame.Angles(math.rad(zufall:NextNumber(-8, 8)), 0, math.rad(zufall:NextNumber(-8, 8)))
	local stammCFrame = CFrame.new(position) * schief * CFrame.new(0, hoehe / 2, 0)
	block({
		Name = "Stamm",
		Size = Vector3.new(1.4, hoehe, 1.4),
		CFrame = stammCFrame,
		Color = Color3.fromRGB(45, 38, 32),
		Material = Enum.Material.Wood,
	}, modell)
	-- Ein paar kahle Äste
	for i = 1, 4 do
		local laenge = zufall:NextNumber(3, 6)
		local astCFrame = stammCFrame
			* CFrame.new(0, hoehe * zufall:NextNumber(0.1, 0.45), 0)
			* CFrame.Angles(0, math.rad(i * 90 + zufall:NextNumber(-30, 30)), math.rad(zufall:NextNumber(40, 70)))
			* CFrame.new(0, laenge / 2, 0)
		block({
			Name = "Ast",
			Size = Vector3.new(0.5, laenge, 0.5),
			CFrame = astCFrame,
			Color = Color3.fromRGB(45, 38, 32),
			Material = Enum.Material.Wood,
			CanCollide = false,
		}, modell)
	end
end

for i = 1, 7 do
	local winkel = (i / 7) * math.pi * 2 + 0.5
	toterBaum(Vector3.new(math.cos(winkel) * 45, BODEN, math.sin(winkel) * 45))
end

---------------------------------------------------------------------
-- HÄNDLERSTAND (links)
---------------------------------------------------------------------
do
	local stand = Instance.new("Model")
	stand.Name = "Haendlerstand"
	stand.Parent = deko
	local mitte = Vector3.new(-27, BODEN, -2)

	-- Tisch mit Beinen
	block({
		Name = "Tisch",
		Size = Vector3.new(3, 0.4, 7),
		Position = mitte + Vector3.new(0, 3, 0),
		Color = HOLZ,
		Material = Enum.Material.WoodPlanks,
	}, stand)
	for _, ecke in { Vector3.new(-1.2, 0, -3.2), Vector3.new(1.2, 0, -3.2), Vector3.new(-1.2, 0, 3.2), Vector3.new(1.2, 0, 3.2) } do
		block({ Name = "Bein", Size = Vector3.new(0.4, 2.8, 0.4), Position = mitte + ecke + Vector3.new(0, 1.4, 0), Color = HOLZ, Material = Enum.Material.Wood }, stand)
	end

	-- Vier Pfosten und ein schräges Stoffdach
	for _, ecke in { Vector3.new(-2.5, 0, -4), Vector3.new(2.5, 0, -4), Vector3.new(-2.5, 0, 4), Vector3.new(2.5, 0, 4) } do
		block({ Name = "Pfosten", Size = Vector3.new(0.5, 8, 0.5), Position = mitte + ecke + Vector3.new(0, 4, 0), Color = HOLZ, Material = Enum.Material.Wood }, stand)
	end
	block({
		Name = "Dach",
		Size = Vector3.new(6.5, 0.3, 9.5),
		CFrame = CFrame.new(mitte + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, 0, math.rad(-12)),
		Color = STOFF_ROT,
		Material = Enum.Material.Fabric,
	}, stand)

	-- Waren auf dem Tisch: Kisten und Tränke
	block({ Name = "Kiste", Size = Vector3.new(1.4, 1.4, 1.4), Position = mitte + Vector3.new(0, 3.9, -2), Color = HOLZ, Material = Enum.Material.WoodPlanks }, stand)
	for i, farbe in { Color3.fromRGB(180, 20, 20), Color3.fromRGB(30, 60, 200), Color3.fromRGB(200, 160, 30) } do
		block({
			Name = "Trank",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.7, 0.7, 0.7),
			Position = mitte + Vector3.new(0, 3.55, i * 0.9),
			Color = farbe,
			Material = Enum.Material.Glass,
			Transparency = 0.2,
		}, stand)
	end

	-- Laterne mit Licht
	local laterne = block({
		Name = "Laterne",
		Size = Vector3.new(0.8, 1, 0.8),
		Position = mitte + Vector3.new(2.5, 6.5, -4),
		Color = Color3.fromRGB(255, 190, 100),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, stand)
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 180, 100)
	licht.Range = 16
	licht.Brightness = 1.5
	licht.Parent = laterne
	licht:AddTag("Flackern")

	Bauhelfer.schild(laterne, "Händler", 4)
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
-- BANNER NEBEN DEN PORTALEN
---------------------------------------------------------------------
for _, x in { -36, 36 } do
	local stange = block({
		Name = "Bannerstange",
		Size = Vector3.new(0.5, 14, 0.5),
		Position = Vector3.new(x, BODEN + 7, -33),
		Color = METALL,
		Material = Enum.Material.CorrodedMetal,
	}, deko)
	block({
		Name = "Banner",
		Size = Vector3.new(3, 7, 0.15),
		Position = stange.Position + Vector3.new(0, 2.5, 0.4),
		Color = STOFF_ROT,
		Material = Enum.Material.Fabric,
		CanCollide = false,
	}, deko)
	-- Goldenes Zeichen auf dem Banner
	block({
		Name = "Zeichen",
		Size = Vector3.new(1.2, 1.2, 0.05),
		CFrame = CFrame.new(stange.Position + Vector3.new(0, 3.5, 0.5)) * CFrame.Angles(0, 0, math.rad(45)),
		Color = Color3.fromRGB(190, 150, 60),
		Material = Enum.Material.Metal,
		CanCollide = false,
	}, deko)
end

---------------------------------------------------------------------
-- LAGER: Truhe, Amboss, Zelte und Palisade (rechts)
-- Truhe und Amboss haben ein "ProximityPrompt": Wer davorsteht, sieht "E drücken".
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
	-- Truhe: eine große beschlagene Holzkiste
	local truhe = Instance.new("Model")
	truhe.Name = "Truhe"
	truhe.Parent = deko
	local mitte = Vector3.new(27, BODEN, -6)
	local kiste = block({ Name = "Kiste", Size = Vector3.new(4, 2.4, 2.6), Position = mitte + Vector3.new(0, 1.2, 0), Color = HOLZ, Material = Enum.Material.WoodPlanks }, truhe)
	block({ Name = "Deckel", Size = Vector3.new(4.2, 0.6, 2.8), Position = mitte + Vector3.new(0, 2.7, 0), Color = HOLZ:Lerp(Color3.new(0, 0, 0), 0.2), Material = Enum.Material.WoodPlanks }, truhe)
	for _, x in { -1.6, 1.6 } do
		block({ Name = "Beschlag", Size = Vector3.new(0.3, 3.1, 2.9), Position = mitte + Vector3.new(x, 1.5, 0), Color = METALL, Material = Enum.Material.CorrodedMetal }, truhe)
	end
	block({ Name = "Schloss", Size = Vector3.new(0.6, 0.7, 0.2), Position = mitte + Vector3.new(0, 2.2, -1.4), Color = Color3.fromRGB(190, 150, 60), Material = Enum.Material.Metal }, truhe)
	prompt(kiste, "TruhePrompt", "Öffnen", "Truhe")
	Bauhelfer.schild(kiste, "Truhe", 3)

	-- Amboss mit Esse (Glut) daneben
	local schmiede = Instance.new("Model")
	schmiede.Name = "Amboss"
	schmiede.Parent = deko
	local m2 = Vector3.new(27, BODEN, 6)
	block({ Name = "Klotz", Size = Vector3.new(2, 2, 2), Position = m2 + Vector3.new(0, 1, 0), Color = Color3.fromRGB(70, 50, 35), Material = Enum.Material.Wood }, schmiede)
	local amboss = block({ Name = "AmbossKopf", Size = Vector3.new(3.4, 1, 1.4), Position = m2 + Vector3.new(0, 2.5, 0), Color = METALL, Material = Enum.Material.Metal }, schmiede)
	block({ Name = "Horn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 0.8, 0.8), Position = m2 + Vector3.new(2.3, 2.6, 0), Color = METALL, Material = Enum.Material.Metal }, schmiede)
	local esse = block({ Name = "Esse", Size = Vector3.new(3, 2.5, 3), Position = m2 + Vector3.new(0, 1.25, 4), Color = STEIN_DUNKEL, Material = Enum.Material.Brick }, schmiede)
	local glut = block({ Name = "Glut", Size = Vector3.new(2.2, 0.3, 2.2), Position = m2 + Vector3.new(0, 2.6, 4), Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon, CanCollide = false }, schmiede)
	Bauhelfer.feuer(glut, 2)
	prompt(amboss, "AmbossPrompt", "Schmieden", "Amboss")
	Bauhelfer.schild(esse, "Amboss", 5)

	-- Zwei Zelte hinter dem Lager
	local function zelt(pos, drehung, farbe)
		-- Mit Modell "Zelt" (ServerStorage > Modelle > Deko) steht hier ein echtes Zelt
		if Modelle.dekoAufstellen("Zelt", deko, pos, 7, drehung) then
			return
		end
		local cf = CFrame.new(pos) * CFrame.Angles(0, drehung, 0)
		for _, seite in { -1, 1 } do
			block({
				Name = "Zeltplane", Size = Vector3.new(0.3, 7, 8),
				CFrame = cf * CFrame.new(seite * 2.4, 3, 0) * CFrame.Angles(0, 0, math.rad(seite * 35)),
				Color = farbe, Material = Enum.Material.Fabric,
			}, deko)
		end
		block({ Name = "Zeltstange", Size = Vector3.new(0.3, 6, 0.3), CFrame = cf * CFrame.new(0, 3, 4), Color = HOLZ, Material = Enum.Material.Wood }, deko)
	end
	zelt(Vector3.new(30, BODEN, 20), math.rad(-20), Color3.fromRGB(90, 75, 55))
	zelt(Vector3.new(-30, BODEN, 20), math.rad(20), Color3.fromRGB(70, 40, 35))

	-- Palisade hinten: angespitzte Pfähle
	for x = -40, 40, 2 do
		local h = zufall:NextNumber(5, 7)
		block({
			Name = "Pfahl", Size = Vector3.new(1.4, h, 1.4),
			CFrame = CFrame.new(x, BODEN + h / 2, 34) * CFrame.Angles(zufall:NextNumber(-0.06, 0.06), 0, zufall:NextNumber(-0.06, 0.06)),
			Color = HOLZ:Lerp(Color3.new(0, 0, 0), zufall:NextNumber(0, 0.3)), Material = Enum.Material.Wood,
		}, deko)
	end
end
