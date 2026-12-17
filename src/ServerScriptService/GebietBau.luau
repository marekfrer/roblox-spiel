-- GebietBau.luau (ModuleScript)
-- Baut die Gebiete ("Level") als OFFENE LANDSCHAFTEN wie in großen Action-RPGs
-- (Plan: ideen/level-masterprompt-2.md):
--
--   * Jedes Gebiet hat eine GRUNDFORM (Pfad, Ring, Raute oder U). Die Form legt fest, wo Lichtungen,
--     Wege, Nebenpfade, Kontrollpunkte und die Boss-Arena liegen.
--   * Bauweise: Erst wird ein großer Felsblock aus Roblox-"Terrain" gefüllt, dann werden Wege und
--     Lichtungen mit "Luft" herausgeschnitten. So entstehen unregelmäßige Klippen wie in echter Landschaft.
--     In der Höhle bleibt oben Fels stehen: eine echte Höhlendecke.
--   * Nebenpfade enden an einer Schatztruhe, einem Schrein oder einem Elite-Lager.
--   * Laternen und leuchtende Dinge säumen den HAUPTWEG, so findet man immer zum Boss.
--   * Vor dem Boss ein enger Trichter, dann eine runde Arena mit Säulenring und Nebeltor.
-- Alles wird mit einem festen Zufalls-Startwert erzeugt: Jedes Gebiet sieht jedes Mal gleich aus.
-- Gibt eine Beschreibung zurück (Start, Packs, Kontrollpunkte, Schätze, Arena …) für Gebiete.server.luau.

local Bauhelfer = require(script.Parent.Bauhelfer)
local Modelle = require(script.Parent.Modelle)
local GebietDeko = require(script.Parent.GebietDeko)
local block = Bauhelfer.block

local GebietBau = {}

-- Maße (in Studs). Hier kann man das Leveldesign grob verändern.
local WEG_BREITE = 20 -- Hauptweg
local NEBEN_BREITE = 15 -- Nebenpfade
local TRICHTER_BREITE = 11 -- enger Weg kurz vor dem Boss
local FELS_HOEHE = 16 -- Höhe der Klippen (Höhle: bis zur Decke)
local ARENA_RADIUS = 40 -- Größe der Boss-Arena

-- Ursprung eines Gebiets (weit weg von der Lobby und voneinander)
function GebietBau.ursprung(nummer)
	return Vector3.new(1400 * nummer, 100, 0)
end

---------------------------------------------------------------------
-- DEKO-STÜCKE (alle aus einfachen Teilen, eigene Entwürfe)
---------------------------------------------------------------------
local Deko = {}

function Deko.Fels(ordner, pos, z, farbe)
	local h = z:NextNumber(3, 8)
	block({
		Name = "Fels",
		Size = Vector3.new(z:NextNumber(4, 9), h, z:NextNumber(4, 9)),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2 - 0.5, 0)) * CFrame.Angles(z:NextNumber(-0.25, 0.25), z:NextNumber(0, 6.28), z:NextNumber(-0.25, 0.25)),
		Color = (if typeof(farbe) == "Color3" then farbe else Color3.fromRGB(90, 85, 78)):Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.35)),
		Material = Enum.Material.Rock,
	}, ordner)
end

function Deko.ToterBaum(ordner, pos, z)
	local holz = Color3.fromRGB(45, 36, 30)
	local h = z:NextNumber(8, 14)
	local stamm = block({
		Name = "Baumstamm",
		Size = Vector3.new(1.3, h, 1.3),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(z:NextNumber(-0.1, 0.1), 0, z:NextNumber(-0.1, 0.1)),
		Color = holz,
		Material = Enum.Material.Wood,
	}, ordner)
	for _ = 1, 3 do
		local l = z:NextNumber(3, 6)
		block({
			Name = "Ast",
			Size = Vector3.new(0.45, l, 0.45),
			CFrame = stamm.CFrame * CFrame.new(0, z:NextNumber(0, h / 2), 0) * CFrame.Angles(0, z:NextNumber(0, 6.28), math.rad(z:NextNumber(35, 70))) * CFrame.new(0, l / 2, 0),
			Color = holz,
			Material = Enum.Material.Wood,
			CanCollide = false,
		}, ordner)
	end
end

function Deko.Zaun(ordner, pos, z)
	local holz = Color3.fromRGB(70, 55, 40)
	local dreh = CFrame.Angles(0, z:NextNumber(0, 6.28), 0)
	for i = -1, 1 do
		block({ Name = "Pfosten", Size = Vector3.new(0.5, 3, 0.5), CFrame = CFrame.new(pos) * dreh * CFrame.new(i * 3, 1.5, 0) * CFrame.Angles(0, 0, z:NextNumber(-0.2, 0.2)), Color = holz, Material = Enum.Material.Wood }, ordner)
	end
	block({ Name = "Latte", Size = Vector3.new(6.5, 0.3, 0.3), CFrame = CFrame.new(pos) * dreh * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, z:NextNumber(-0.15, 0.15)), Color = holz, Material = Enum.Material.Wood }, ordner)
end

function Deko.Grabstein(ordner, pos, z)
	local stein = Color3.fromRGB(95, 92, 88):Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.3))
	block({
		Name = "Grabstein",
		Size = Vector3.new(2.2, z:NextNumber(2.5, 3.5), 0.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 1.3, 0)) * CFrame.Angles(z:NextNumber(-0.2, 0.2), z:NextNumber(0, 6.28), z:NextNumber(-0.15, 0.15)),
		Color = stein,
		Material = Enum.Material.Slate,
	}, ordner)
end

function Deko.Karren(ordner, pos, z)
	local holz = Color3.fromRGB(60, 45, 32)
	local dreh = CFrame.new(pos) * CFrame.Angles(0, z:NextNumber(0, 6.28), math.rad(z:NextNumber(-12, 12)))
	block({ Name = "Karren", Size = Vector3.new(4, 1.5, 6), CFrame = dreh * CFrame.new(0, 1.8, 0), Color = holz, Material = Enum.Material.WoodPlanks }, ordner)
	for _, seite in { -1, 1 } do
		block({ Name = "Rad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2.4, 2.4), CFrame = dreh * CFrame.new(seite * 2.2, 1.2, 1.5), Color = holz, Material = Enum.Material.Wood }, ordner)
	end
end

function Deko.Kerze(ordner, pos)
	local kerze = block({ Name = "Kerze", Size = Vector3.new(0.4, 0.9, 0.4), Position = pos + Vector3.new(0, 0.45, 0), Color = Color3.fromRGB(220, 210, 180), Material = Enum.Material.SmoothPlastic, CanCollide = false }, ordner)
	local flamme = block({ Name = "Flamme", Size = Vector3.new(0.2, 0.35, 0.2), Position = pos + Vector3.new(0, 1.05, 0), Color = Color3.fromRGB(255, 180, 80), Material = Enum.Material.Neon, CanCollide = false }, ordner)
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 170, 90)
	licht.Range = 10
	licht.Brightness = 1.2
	licht.Parent = flamme
	licht:AddTag("Flackern")
	return kerze
end

function Deko.Tropfstein(ordner, pos, z)
	local h = z:NextNumber(6, 16)
	block({
		Name = "Tropfstein",
		Size = Vector3.new(z:NextNumber(2, 4), h, z:NextNumber(2, 4)),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(z:NextNumber(-0.1, 0.1), z:NextNumber(0, 6.28), 0),
		Color = Color3.fromRGB(70, 65, 80),
		Material = Enum.Material.Slate,
	}, ordner)
end

function Deko.Kristall(ordner, pos, z)
	local farbe = Color3.fromRGB(110, 210, 255):Lerp(Color3.fromRGB(170, 120, 255), z:NextNumber())
	local h = z:NextNumber(2, 5)
	local k = block({
		Name = "Kristall",
		Size = Vector3.new(1, h, 1),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(z:NextNumber(-0.5, 0.5), z:NextNumber(0, 6.28), z:NextNumber(-0.5, 0.5)),
		Color = farbe,
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, ordner)
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = 14
	licht.Brightness = 1.2
	licht.Parent = k
end

function Deko.Basalt(ordner, pos, z)
	local h = z:NextNumber(4, 12)
	block({
		Name = "Basaltsaeule",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, z:NextNumber(2.5, 4), z:NextNumber(2.5, 4)),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(42, 36, 34),
		Material = Enum.Material.Basalt,
	}, ordner)
end

function Deko.Feuerschale(ordner, pos)
	local schale = block({ Name = "Feuerschale", Size = Vector3.new(2.5, 3.5, 2.5), Position = pos + Vector3.new(0, 1.75, 0), Color = Color3.fromRGB(40, 35, 35), Material = Enum.Material.CorrodedMetal }, ordner)
	Bauhelfer.feuer(schale, 4)
end

function Deko.Lavariss(ordner, pos, z)
	local riss = block({
		Name = "Lavariss",
		-- dick genug und etwas über dem Boden: Terrain ist nie ganz glatt, ein dünner Riss flackert darin
		Size = Vector3.new(z:NextNumber(0.6, 1.4), 0.3, z:NextNumber(6, 14)),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, z:NextNumber(0, 6.28), 0),
		Color = Color3.fromRGB(255, 90, 20),
		Material = Enum.Material.Neon,
		CanCollide = false,
	}, ordner)
	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 100, 30)
	licht.Range = 12
	licht.Brightness = 1.3
	licht.Parent = riss
end

-- Laternenpfahl mit warmem, flackerndem Licht (wirft echte Schatten). Licht ist DER Schlüssel
-- für düstere Stimmung: dunkle Welt, wenige warme Lichtinseln.
function Deko.Laterne(ordner, pos, z, kalt)
	local holz = Color3.fromRGB(40, 32, 26)
	local schief = CFrame.Angles(z:NextNumber(-0.08, 0.08), z:NextNumber(0, 6.28), z:NextNumber(-0.08, 0.08))
	local fuss = CFrame.new(pos) * schief
	block({ Name = "Pfahl", Size = Vector3.new(0.6, 9, 0.6), CFrame = fuss * CFrame.new(0, 4.5, 0), Color = holz, Material = Enum.Material.Wood }, ordner)
	block({ Name = "Arm", Size = Vector3.new(0.35, 0.35, 2.4), CFrame = fuss * CFrame.new(0, 8.6, -1), Color = holz, Material = Enum.Material.Wood, CanCollide = false }, ordner)
	block({ Name = "Kette", Size = Vector3.new(0.08, 0.8, 0.08), CFrame = fuss * CFrame.new(0, 8, -2), Color = Color3.fromRGB(50, 48, 46), Material = Enum.Material.Metal, CanCollide = false }, ordner)
	local gehaeuse = block({ Name = "Laterne", Size = Vector3.new(0.8, 1, 0.8), CFrame = fuss * CFrame.new(0, 7.2, -2), Color = Color3.fromRGB(35, 32, 30), Material = Enum.Material.CorrodedMetal, Transparency = 0.2, CanCollide = false }, ordner)
	local farbe = if kalt then Color3.fromRGB(150, 220, 200) else Color3.fromRGB(255, 170, 90)
	local flamme = block({ Name = "Flamme", Size = Vector3.new(0.35, 0.5, 0.35), CFrame = gehaeuse.CFrame, Color = farbe, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }, ordner)
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = 20
	licht.Brightness = 1.4
	licht.Shadows = true
	licht.Parent = flamme
	licht:AddTag("Flackern")
end

-- Galgen (nur Holz und ein Strick, schaurig am Wegesrand)
function Deko.Galgen(ordner, pos, z)
	local holz = Color3.fromRGB(48, 38, 30)
	local fuss = CFrame.new(pos) * CFrame.Angles(0, z:NextNumber(0, 6.28), 0)
	block({ Name = "Pfosten", Size = Vector3.new(0.9, 11, 0.9), CFrame = fuss * CFrame.new(0, 5.5, 0), Color = holz, Material = Enum.Material.Wood }, ordner)
	block({ Name = "Balken", Size = Vector3.new(0.7, 0.7, 5), CFrame = fuss * CFrame.new(0, 10.45, -2.1), Color = holz, Material = Enum.Material.Wood }, ordner)
	block({ Name = "Stuetze", Size = Vector3.new(0.4, 0.4, 2.6), CFrame = fuss * CFrame.new(0, 9.3, -0.9) * CFrame.Angles(math.rad(45), 0, 0), Color = holz, Material = Enum.Material.Wood, CanCollide = false }, ordner)
	block({ Name = "Strick", Size = Vector3.new(0.12, 3, 0.12), CFrame = fuss * CFrame.new(0, 8.9, -4.2) * CFrame.Angles(0, 0, z:NextNumber(-0.1, 0.1)), Color = Color3.fromRGB(110, 95, 70), Material = Enum.Material.Fabric, CanCollide = false }, ordner)
	block({ Name = "Schlinge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 0.9, 0.9), CFrame = fuss * CFrame.new(0, 7.2, -4.2) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(110, 95, 70), Material = Enum.Material.Fabric, CanCollide = false }, ordner)
end

-- Schädel auf einem Pfahl: eine Warnung an Wanderer
function Deko.Schaedelpfahl(ordner, pos, z)
	local fuss = CFrame.new(pos) * CFrame.Angles(z:NextNumber(-0.15, 0.15), z:NextNumber(0, 6.28), z:NextNumber(-0.15, 0.15))
	block({ Name = "Pfahl", Size = Vector3.new(0.4, 5, 0.4), CFrame = fuss * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(50, 40, 32), Material = Enum.Material.Wood, CanCollide = false }, ordner)
	local knochen = Color3.fromRGB(201, 185, 154)
	local schaedel = block({ Name = "Schaedel", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), CFrame = fuss * CFrame.new(0, 5.3, 0), Color = knochen, Material = Enum.Material.Slate, CanCollide = false }, ordner)
	block({ Name = "Kiefer", Size = Vector3.new(0.7, 0.35, 0.6), CFrame = schaedel.CFrame * CFrame.new(0, -0.5, -0.15), Color = knochen, Material = Enum.Material.Slate, CanCollide = false }, ordner)
	for _, x in { -0.22, 0.22 } do
		block({ Name = "Augenhoehle", Size = Vector3.new(0.25, 0.25, 0.1), CFrame = schaedel.CFrame * CFrame.new(x, 0.05, -0.52), Color = Color3.fromRGB(15, 10, 10), Material = Enum.Material.SmoothPlastic, CanCollide = false }, ordner)
	end
end

-- Eingewickelte Leiche am Wegesrand
function Deko.Leiche(ordner, pos, z)
	local dreh = CFrame.new(pos) * CFrame.Angles(0, z:NextNumber(0, 6.28), 0)
	local tuch = Color3.fromRGB(95, 85, 70):Lerp(Color3.fromRGB(60, 50, 40), z:NextNumber())
	block({ Name = "Leichentuch", Size = Vector3.new(1.6, 0.9, 5), CFrame = dreh * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, z:NextNumber(-0.15, 0.15)), Color = tuch, Material = Enum.Material.Fabric, CanCollide = false }, ordner)
	block({ Name = "Kopfende", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.1, 1.3), CFrame = dreh * CFrame.new(0, 0.55, -2.6), Color = tuch, Material = Enum.Material.Fabric, CanCollide = false }, ordner)
	for _, zpos in { -1.2, 0.6, 1.8 } do
		block({ Name = "Schnur", Size = Vector3.new(1.8, 1.05, 0.15), CFrame = dreh * CFrame.new(0, 0.48, zpos), Color = Color3.fromRGB(60, 50, 38), Material = Enum.Material.Fabric, CanCollide = false }, ordner)
	end
end

-- ECHTE 3D-MODELLE: Liegt in ServerStorage > Modelle > Deko ein Modell mit dem Namen eines
-- Deko-Stücks (z. B. "Grabstein"), wird das Modell aufgestellt statt der Bausteine.
-- Zahl = ungefähre Höhe in Studs (wird je Stück etwas zufällig verändert).
-- Laternen, Kerzen, Feuerschalen und Lavarisse bleiben aus Teilen, weil an ihnen Licht und Feuer hängen.
-- Die zusätzlichen Stücke aus GebietDeko.luau (Fass, Busch, Banner …) kommen in dieselbe Liste
for name, f in GebietDeko.Stuecke do
	Deko[name] = f
end
local MODELL_HOEHE = {
	Fels = 5, ToterBaum = 12, Zaun = 3, Grabstein = 3.5, Karren = 4, Tropfstein = 8,
	Kristall = 5, Basalt = 8, Galgen = 10, Schaedelpfahl = 6, Leiche = 1.5,
	Heuballen = 3, Vogelscheuche = 7, Fass = 3, Kiste = 2.5, Busch = 3, Pilz = 2, Baumstumpf = 2,
	Stuetzbalken = 9, Lore = 3, Kette = 10, Banner = 11, Ambos = 3, Knochenhaufen = 1.2,
}
-- Durch diese Modelle läuft man hindurch (sonst bleibt man an jedem Busch hängen)
local OHNE_KOLLISION = { Busch = true, Pilz = true, Knochenhaufen = true, Leiche = true, Banner = true }
for name, hoehe in MODELL_HOEHE do
	local ausTeilen = Deko[name]
	Deko[name] = function(ordner, pos, z, ...)
		local h = hoehe * z:NextNumber(0.8, 1.25)
		if Modelle.dekoAufstellen(name, ordner, pos, h, z:NextNumber(0, math.pi * 2), not OHNE_KOLLISION[name]) then
			return
		end
		return ausTeilen(ordner, pos, z, ...)
	end
end

-- Kleine Dinge auf dem Weg (nur Deko, man läuft hindurch)
local function knochen(ordner, pos, z)
	for nr = 1, z:NextInteger(2, 4) do
		block({
			Name = "Knochen",
			Size = Vector3.new(0.25, 0.25, z:NextNumber(0.8, 1.6)),
			CFrame = CFrame.new(pos + Vector3.new(z:NextNumber(-1, 1), 0.25 + nr * 0.07, z:NextNumber(-1, 1))) * CFrame.Angles(0, z:NextNumber(0, 6.28), 0), -- jeder Knochen etwas höher (Kreuzungen flackern sonst)
			Color = Color3.fromRGB(201, 185, 154),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CanQuery = false,
		}, ordner)
	end
end


---------------------------------------------------------------------
-- BAUSTEINE
---------------------------------------------------------------------
local RUNE_RUHE = Color3.fromRGB(95, 92, 105)
local RUNE_AKTIV = Color3.fromRGB(120, 220, 255)
local RUNE_KAMPF = Color3.fromRGB(225, 45, 30)
local RUNE_FREI = Color3.fromRGB(255, 200, 90)

-- Ein Punktlicht. Schatten nur, wo es sich lohnt: Schatten werfende Lichter kosten viel Leistung.
local function licht(teil, farbe, reichweite, helligkeit, schatten)
	local l = Instance.new("PointLight")
	l.Color = farbe
	l.Range = reichweite
	l.Brightness = helligkeit
	l.Shadows = schatten == true
	l.Parent = teil
	l:AddTag("Flackern") -- Lobby.client.luau lässt alle Lichter mit diesem Etikett flackern
	return l
end

local function feuerAn(teil, groesse)
	local feuer = Instance.new("Fire")
	feuer.Size = groesse
	feuer.Heat = groesse * 1.6
	feuer.Color = Color3.fromRGB(255, 120, 30)
	feuer.SecondaryColor = Color3.fromRGB(255, 200, 80)
	feuer.Parent = teil
end

-- Feuerschale auf einem Steinfuß (Start, Kontrollpunkte, Arena)
local function feuerschale(ordner, pos, stil, schatten)
	block({
		Name = "Feuerschalenfuss", Size = Vector3.new(2, 4, 2), Position = pos + Vector3.new(0, 2, 0),
		Color = stil.wand:Lerp(Color3.new(0, 0, 0), 0.3), Material = stil.wandMaterial,
	}, ordner)
	local schale = block({
		Name = "Feuerschale", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3.6, 3.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 4.4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(45, 40, 36), Material = Enum.Material.CorrodedMetal,
	}, ordner)
	feuerAn(schale, 4)
	licht(schale, Color3.fromRGB(255, 170, 90), 34, 1.6, schatten)
	return schale
end

-- Säule mit Fuß und Kapitell (oder ein echtes Modell "Saeule", falls vorhanden)
local function saeule(ordner, pos, hoehe, stil, z)
	if Modelle.dekoAufstellen("Saeule", ordner, pos, hoehe, z:NextNumber(0, math.pi * 2)) then
		return
	end
	local farbe = stil.wand:Lerp(Color3.new(1, 1, 1), 0.08)
	block({ Name = "Saeulenfuss", Size = Vector3.new(5.5, 1.2, 5.5), Position = pos + Vector3.new(0, 0.6, 0), Color = farbe, Material = stil.wandMaterial }, ordner)
	block({ Name = "Saeule", Size = Vector3.new(3.6, hoehe, 3.6), Position = pos + Vector3.new(0, hoehe / 2, 0), Color = farbe, Material = stil.wandMaterial }, ordner)
	block({ Name = "Kapitell", Size = Vector3.new(5, 1.2, 5), Position = pos + Vector3.new(0, hoehe + 0.6, 0), Color = farbe, Material = stil.wandMaterial }, ordner)
end

-- Runenkreis im Boden (Boss-Arena): grau = Ruhe, rot = Kampf, gold = geschafft
local function runenkreis(ordner, mitte, radius)
	local teile = {}
	for i = 1, 12 do
		local w = i / 12 * math.pi * 2
		table.insert(teile, block({
			Name = "Rune", Size = Vector3.new(1.2, 0.2, 2.2),
			CFrame = CFrame.new(mitte + Vector3.new(math.cos(w) * radius, 0.1, math.sin(w) * radius)) * CFrame.Angles(0, -w, 0),
			Color = RUNE_RUHE, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false,
		}, ordner))
	end
	return teile
end

-- Färbt einen Runenkreis: zustand = "Ruhe", "Kampf" oder "Frei"
function GebietBau.runenSetzen(teile, zustand)
	local farbe = if zustand == "Kampf" then RUNE_KAMPF elseif zustand == "Frei" then RUNE_FREI else RUNE_RUHE
	for _, teil in teile do
		teil.Color = farbe
	end
end

-- Nebeltor vor der Arena: zu = sichtbar und fest
function GebietBau.torSetzen(tor, zu)
	for _, teil in tor do
		teil.CanCollide = zu
		teil.Transparency = if zu then 0.35 else 1
	end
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
-- GRUNDFORMEN
-- Jede Form ist eine Liste von ORTEN (Lichtungen) und WEGEN dazwischen. x/z in Studs relativ zum
-- Gebiet, Norden = -z. r = Radius der Lichtung. kp = Nummer des Kontrollpunkts (Etappe).
-- art: Start, Lichtung, Neben (Ende eines Nebenpfads), Trichter (kurz vor dem Boss)
-- belohnung (nur bei Neben): "Truhe", "Schrein" oder "Elite" (Elite-Lager mit Truhe)
-- Wege: { von, nach, art } mit art = "Haupt", "Neben" oder "Trichter"
-- Der dritte Rückgabewert ist der Mittelpunkt der Boss-Arena.
---------------------------------------------------------------------
local FORMEN = {}

-- PFAD: ein gewundener Weg nach Norden, Nebenpfade zweigen zur Seite ab
function FORMEN.Pfad(z)
	local orte = {
		S = { x = 0, z = 230, r = 20, art = "Start" },
		A = { x = z:NextNumber(35, 55), z = 175, r = 24, art = "Lichtung" },
		B = { x = -z:NextNumber(35, 55), z = 115, r = 26, art = "Lichtung" },
		C = { x = z:NextNumber(25, 45), z = 55, r = 22, art = "Lichtung", kp = 1 },
		D = { x = -z:NextNumber(30, 50), z = -5, r = 28, art = "Lichtung" },
		E = { x = z:NextNumber(25, 45), z = -65, r = 22, art = "Lichtung", kp = 2 },
		F = { x = 0, z = -115, r = 20, art = "Lichtung" },
		T = { x = 0, z = -150, r = 8, art = "Trichter" },
		N1 = { x = -135, z = 150, r = 18, art = "Neben", belohnung = "Truhe" },
		N2 = { x = 135, z = -25, r = 20, art = "Neben", belohnung = "Elite" },
		N3 = { x = -125, z = -55, r = 16, art = "Neben", belohnung = "Schrein" },
	}
	local wege = {
		{ "S", "A", "Haupt" }, { "A", "B", "Haupt" }, { "B", "C", "Haupt" }, { "C", "D", "Haupt" },
		{ "D", "E", "Haupt" }, { "E", "F", "Haupt" }, { "F", "T", "Trichter" },
		{ "B", "N1", "Neben" }, { "E", "N2", "Neben" }, { "D", "N3", "Neben" },
	}
	return orte, wege, { x = 0, z = -195 }
end

-- RING: zwei Wege links und rechts um einen Felsen herum, sie treffen sich vor dem Boss
function FORMEN.Ring(z)
	local orte = {
		S = { x = 0, z = 230, r = 20, art = "Start" },
		H = { x = 0, z = 175, r = 26, art = "Lichtung" },
		L1 = { x = -75, z = 130, r = 22, art = "Lichtung" },
		L2 = { x = -110, z = 60, r = 26, art = "Lichtung", kp = 1 },
		L3 = { x = -80, z = -10, r = 22, art = "Lichtung" },
		R1 = { x = 75, z = 130, r = 22, art = "Lichtung" },
		R2 = { x = 110, z = 60, r = 26, art = "Lichtung", kp = 1 },
		R3 = { x = 80, z = -10, r = 22, art = "Lichtung" },
		J = { x = 0, z = -55, r = 28, art = "Lichtung", kp = 2 },
		T = { x = 0, z = -95, r = 8, art = "Trichter" },
		N1 = { x = -190, z = 75, r = 18, art = "Neben", belohnung = "Truhe" },
		N2 = { x = 190, z = 45, r = 18, art = "Neben", belohnung = "Schrein" },
		N3 = { x = 165, z = -70, r = 20, art = "Neben", belohnung = "Elite" },
	}
	local wege = {
		{ "S", "H", "Haupt" }, { "H", "L1", "Haupt" }, { "L1", "L2", "Haupt" }, { "L2", "L3", "Haupt" }, { "L3", "J", "Haupt" },
		{ "H", "R1", "Haupt" }, { "R1", "R2", "Haupt" }, { "R2", "R3", "Haupt" }, { "R3", "J", "Haupt" },
		{ "J", "T", "Trichter" },
		{ "L2", "N1", "Neben" }, { "R2", "N2", "Neben" }, { "R3", "N3", "Neben" },
	}
	return orte, wege, { x = 0, z = -140 }
end

-- RAUTE: ein Gang führt in eine große Haupthöhle, von dort gehen drei Wege ab
function FORMEN.Raute(z)
	local orte = {
		S = { x = 0, z = 230, r = 18, art = "Start" },
		A = { x = 15, z = 175, r = 20, art = "Lichtung" },
		B = { x = -15, z = 125, r = 20, art = "Lichtung" },
		H = { x = 0, z = 55, r = 36, art = "Lichtung", kp = 1 },
		W = { x = -115, z = 45, r = 22, art = "Neben", belohnung = "Elite" },
		O = { x = 115, z = 70, r = 22, art = "Neben", belohnung = "Truhe" },
		N = { x = 0, z = -40, r = 24, art = "Lichtung", kp = 2 },
		N3 = { x = -95, z = -70, r = 16, art = "Neben", belohnung = "Schrein" },
		T = { x = 0, z = -85, r = 8, art = "Trichter" },
	}
	local wege = {
		{ "S", "A", "Haupt" }, { "A", "B", "Haupt" }, { "B", "H", "Haupt" }, { "H", "N", "Haupt" },
		{ "N", "T", "Trichter" },
		{ "H", "W", "Neben" }, { "H", "O", "Neben" }, { "N", "N3", "Neben" },
	}
	return orte, wege, { x = 0, z = -130 }
end

-- U: links nach Norden, oben quer, rechts zurück nach Süden. Die Arena liegt nahe am Eingang,
-- getrennt durch einen Felsrücken in der Mitte.
function FORMEN.U(z)
	local orte = {
		S = { x = -110, z = 225, r = 20, art = "Start" },
		A = { x = -120, z = 165, r = 24, art = "Lichtung" },
		B = { x = -95, z = 100, r = 26, art = "Lichtung", kp = 1 },
		C = { x = -110, z = 35, r = 24, art = "Lichtung" },
		D = { x = -55, z = -25, r = 26, art = "Lichtung" },
		E = { x = 15, z = -40, r = 28, art = "Lichtung", kp = 2 },
		F = { x = 85, z = -15, r = 24, art = "Lichtung" },
		G = { x = 110, z = 50, r = 24, art = "Lichtung" },
		T = { x = 105, z = 90, r = 8, art = "Trichter" },
		N1 = { x = -195, z = 175, r = 18, art = "Neben", belohnung = "Truhe" },
		N2 = { x = 15, z = -115, r = 20, art = "Neben", belohnung = "Elite" },
		N3 = { x = 185, z = 65, r = 16, art = "Neben", belohnung = "Schrein" },
	}
	local wege = {
		{ "S", "A", "Haupt" }, { "A", "B", "Haupt" }, { "B", "C", "Haupt" }, { "C", "D", "Haupt" },
		{ "D", "E", "Haupt" }, { "E", "F", "Haupt" }, { "F", "G", "Haupt" }, { "G", "T", "Trichter" },
		{ "A", "N1", "Neben" }, { "E", "N2", "Neben" }, { "G", "N3", "Neben" },
	}
	return orte, wege, { x = 105, z = 135 }
end

---------------------------------------------------------------------
-- GEBIET BAUEN
---------------------------------------------------------------------
function GebietBau.bauen(nummer, L)
	local a = L.Aussehen
	-- Karten im Endspiel (Endspiel.server.luau) geben eigenen Zufall und eigenen Platz mit
	local z = Random.new(L.Startwert or (nummer * 77 + 5))
	local o = L.Ursprung or GebietBau.ursprung(nummer)
	local ordner = Instance.new("Folder")
	ordner.Name = "Gebiet" .. nummer
	ordner.Parent = workspace
	local deko = Instance.new("Folder")
	deko.Name = "Deko"
	deko.Parent = ordner
	local stil = {
		wand = a.Wand or Color3.fromRGB(100, 95, 88), wandMaterial = a.WandMaterial or Enum.Material.Cobblestone,
		pflanze = a.Boden:Lerp(Color3.fromRGB(60, 80, 40), 0.4), -- Büsche passend zum Boden
		hoehle = a.Decke == true, -- Pilze leuchten in der Höhle
		banner = (L.PortalFarbe or Color3.fromRGB(110, 22, 20)):Lerp(Color3.new(0, 0, 0), 0.45),
	}
	local terrain = workspace.Terrain
	terrain:SetMaterialColor(a.BodenMaterial, a.Boden)
	terrain:SetMaterialColor(a.WegMaterial, a.Weg)
	local fels = a.Berg or Enum.Material.Rock
	local hoehle = a.Decke == true
	local felsHoehe = if hoehle then 40 else FELS_HOEHE
	local freiHoehe = if hoehle then 22 else 44 -- so hoch wird herausgeschnitten (Höhle: darüber bleibt die Decke)

	-----------------------------------------------------------------
	-- 1) PLAN: Orte der Grundform in Weltpositionen umrechnen (manchmal gespiegelt)
	-----------------------------------------------------------------
	local orte, wege, arenaXZ = FORMEN[L.Form or "Pfad"](z)
	local spiegel = if z:NextNumber() < 0.5 then -1 else 1
	for id, ort in orte do
		ort.id = id
		local wackeln = if ort.art == "Start" or ort.art == "Trichter" then 0 else 6
		ort.pos = o + Vector3.new((ort.x + z:NextNumber(-wackeln, wackeln)) * spiegel, 0, ort.z + z:NextNumber(-wackeln, wackeln))
	end
	local arenaMitte = o + Vector3.new(arenaXZ.x * spiegel, 0, arenaXZ.z)
	local trichter = orte.T
	local arenaRichtung = ((arenaMitte - trichter.pos) * Vector3.new(1, 0, 1)).Unit
	local arenaEingang = arenaMitte - arenaRichtung * ARENA_RADIUS
	for _, w in wege do
		w.a, w.b = orte[w[1]], orte[w[2]]
		w.art = w[3]
		w.breite = if w.art == "Neben" then NEBEN_BREITE elseif w.art == "Trichter" then TRICHTER_BREITE else WEG_BREITE
	end
	-- Der letzte Trichter-Teil führt vom Trichter-Ort in die Arena
	table.insert(wege, { a = trichter, b = { pos = arenaEingang + arenaRichtung * 3, r = 0 }, art = "Trichter", breite = TRICHTER_BREITE })

	-- Größe des Gebiets
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	local function ausdehnen(p, r)
		minX, maxX = math.min(minX, p.X - r), math.max(maxX, p.X + r)
		minZ, maxZ = math.min(minZ, p.Z - r), math.max(maxZ, p.Z + r)
	end
	for _, ort in orte do
		ausdehnen(ort.pos, ort.r)
	end
	ausdehnen(arenaMitte, ARENA_RADIUS)
	local mitteGebiet = Vector3.new((minX + maxX) / 2, o.Y, (minZ + maxZ) / 2)
	local breiteX, breiteZ = maxX - minX, maxZ - minZ

	-- Ist ein Punkt im begehbaren Bereich (Lichtung, Weg, Arena)? rand = zusätzlicher Abstand
	local function begehbar(p, rand)
		local flach = p * Vector3.new(1, 0, 1)
		for _, ort in orte do
			if (flach - ort.pos * Vector3.new(1, 0, 1)).Magnitude < ort.r + rand then
				return true
			end
		end
		if (flach - arenaMitte * Vector3.new(1, 0, 1)).Magnitude < ARENA_RADIUS + 2 + rand then
			return true
		end
		for _, w in wege do
			local s, e = w.a.pos * Vector3.new(1, 0, 1), w.b.pos * Vector3.new(1, 0, 1)
			local d = e - s
			local t = math.clamp((flach - s):Dot(d) / d:Dot(d), 0, 1)
			if (flach - (s + d * t)).Magnitude < w.breite / 2 + rand then
				return true
			end
		end
		return false
	end

	-----------------------------------------------------------------
	-- 2) GELÄNDE: Boden, Felsmasse, dann Wege und Lichtungen herausschneiden
	-----------------------------------------------------------------
	local RAND = 200
	terrain:FillBlock(CFrame.new(mitteGebiet - Vector3.new(0, 6, 0)), Vector3.new(breiteX + RAND * 2, 12, breiteZ + RAND * 2), a.BodenMaterial)
	terrain:FillBlock(CFrame.new(mitteGebiet + Vector3.new(0, felsHoehe / 2, 0)), Vector3.new(breiteX + 120, felsHoehe, breiteZ + 120), fels)

	local LUFT = Enum.Material.Air
	local function kreisFrei(p, r)
		terrain:FillCylinder(CFrame.new(p + Vector3.new(0, freiHoehe / 2, 0)), freiHoehe, r, LUFT)
	end
	local function wegFrei(p1, p2, b)
		local m = (p1 + p2) / 2
		terrain:FillBlock(CFrame.lookAt(m, p2) + Vector3.new(0, freiHoehe / 2, 0), Vector3.new(b, freiHoehe, (p2 - p1).Magnitude + 2), LUFT)
	end
	-- Lichtungen: 2–3 überlappende Kreise ergeben eine unregelmäßige, natürliche Form
	for _, ort in orte do
		kreisFrei(ort.pos, ort.r)
		if ort.art ~= "Trichter" then
			for _ = 1, 2 do
				local w = z:NextNumber(0, math.pi * 2)
				kreisFrei(ort.pos + Vector3.new(math.cos(w), 0, math.sin(w)) * ort.r * 0.45, ort.r * z:NextNumber(0.6, 0.8))
			end
		end
	end
	for _, w in wege do
		wegFrei(w.a.pos, w.b.pos, w.breite)
	end
	kreisFrei(arenaMitte, ARENA_RADIUS + 2)

	-- Boden bemalen: Wege und Lichtungsmitten bekommen das Weg-Material (ausgetretene Pfade)
	for _, w in wege do
		local m = (w.a.pos + w.b.pos) / 2
		terrain:FillBlock(CFrame.lookAt(m, w.b.pos) - Vector3.new(0, 2, 0), Vector3.new(w.breite * 0.65, 4, (w.b.pos - w.a.pos).Magnitude), a.WegMaterial)
	end
	-- Unter dem Arenaboden (ein Bauteil) kein Gras: Grashalme würden durch den Boden stechen
	terrain:FillCylinder(CFrame.new(arenaMitte - Vector3.new(0, 2, 0)), 4, ARENA_RADIUS + 3, a.WegMaterial)
	for _, ort in orte do
		terrain:FillCylinder(CFrame.new(ort.pos - Vector3.new(0, 2, 0)), 4, ort.r * 0.6, a.WegMaterial)
	end

	-- FELSVORSPRÜNGE in die Lichtungen: brechen die runden Kanten auf
	local function vorsprung(p)
		local b = z:NextNumber(6, 10)
		local h = z:NextNumber(8, if hoehle then 22 else 18)
		terrain:FillBlock(CFrame.new(p + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(z:NextNumber(-0.3, 0.3), z:NextNumber(0, 6.28), z:NextNumber(-0.3, 0.3)), Vector3.new(b, h, b * z:NextNumber(0.6, 1)), fels)
	end
	for _, ort in orte do
		if ort.art ~= "Trichter" then
			for _ = 1, math.floor(ort.r / 5) do
				local w = z:NextNumber(0, math.pi * 2)
				local p = ort.pos + Vector3.new(math.cos(w), 0, math.sin(w)) * (ort.r + 1.5)
				-- nicht in einen Weg hinein bauen
				local imWeg = false
				for _, weg in wege do
					if (weg.a == ort or weg.b == ort) then
						local anderer = if weg.a == ort then weg.b else weg.a
						local richtung = ((anderer.pos - ort.pos) * Vector3.new(1, 0, 1)).Unit
						if richtung:Dot(Vector3.new(math.cos(w), 0, math.sin(w))) > 0.75 then
							imWeg = true
						end
					end
				end
				if not imWeg then
					vorsprung(p)
				end
			end
		end
	end
	-- Felszacken oben auf den Klippen (zackige Silhouette statt glatter Kante)
	if not hoehle then
		for _ = 1, 140 do
			local p = mitteGebiet + Vector3.new(z:NextNumber(-breiteX / 2 - 50, breiteX / 2 + 50), felsHoehe, z:NextNumber(-breiteZ / 2 - 50, breiteZ / 2 + 50))
			if not begehbar(p, 6) then
				local b = z:NextNumber(5, 12)
				terrain:FillBlock(CFrame.new(p + Vector3.new(0, b * 0.3, 0)) * CFrame.Angles(z:NextNumber(-0.5, 0.5), z:NextNumber(0, 6.28), z:NextNumber(-0.5, 0.5)), Vector3.new(b, b * z:NextNumber(1, 1.8), b), fels)
			end
		end
	end

	-- WASSER im Moor: flache Tümpel am Rand der Lichtungen (spiegeln das Laternenlicht)
	if a.Wasser then
		for _, ort in orte do
			if ort.art == "Lichtung" then
				local w = z:NextNumber(0, math.pi * 2)
				terrain:FillCylinder(CFrame.new(ort.pos + Vector3.new(math.cos(w), 0, math.sin(w)) * ort.r * 0.7 - Vector3.new(0, 1.5, 0)), 3, z:NextNumber(4, 6), Enum.Material.Water)
			end
		end
	end

	-- BERGE rund um alles (hinter den Klippen)
	Bauhelfer.bergring(mitteGebiet - Vector3.new(0, 1, 0), breiteX / 2 + 60, breiteZ / 2 + 60, 30, z, fels, if hoehle then 0.6 else 1.1, false)

	-----------------------------------------------------------------
	-- 3) PLÄTZE VERGEBEN: Wo stehen Monsterlager, Kontrollpunkte, Start und Schätze?
	--    Die Deko weicht diesen Plätzen aus, damit nichts im Weg steht.
	-----------------------------------------------------------------
	-- MONSTER-PACKS: auf den Lichtungen und den längeren Wegstücken (nicht am Start)
	local lager = {}
	for _, ort in orte do
		if ort.art == "Lichtung" then
			for _ = 1, if ort.r >= 26 then 2 else 1 do
				local w = z:NextNumber(0, math.pi * 2)
				table.insert(lager, { pos = ort.pos + Vector3.new(math.cos(w), 0.5, math.sin(w)) * ort.r * 0.35 })
			end
		elseif ort.art == "Neben" and ort.belohnung == "Elite" then
			table.insert(lager, { pos = ort.pos + Vector3.new(0, 0.5, 0), elite = true })
		end
	end
	for _, w in wege do
		local laenge = (w.b.pos - w.a.pos).Magnitude
		if w.art ~= "Trichter" and laenge > 55 then
			table.insert(lager, { pos = (w.a.pos + w.b.pos) / 2 + Vector3.new(0, 0.5, 0) })
		end
	end

	local belegt = {} -- { pos, r }
	local function belegen(p, r)
		table.insert(belegt, { pos = p * Vector3.new(1, 0, 1), r = r })
	end
	local function platzFrei(p, r)
		local flach = p * Vector3.new(1, 0, 1)
		for _, b in belegt do
			if (flach - b.pos).Magnitude < b.r + r then
				return false
			end
		end
		return true
	end
	for _, l in lager do
		belegen(l.pos, 11)
	end
	for _, ort in orte do
		if ort.kp then
			belegen(ort.pos + Vector3.new(ort.r * 0.5, 0, 0), 7)
		end
		if ort.art == "Start" then
			belegen(ort.pos, 13)
		elseif ort.art == "Neben" then
			belegen(ort.pos, 9)
		end
	end
	-- Richtung eines Punkts am Lichtungsrand: zeigt sie in einen abgehenden Weg?
	local function richtungImWeg(ort, richtung)
		for _, weg in wege do
			if weg.a == ort or weg.b == ort then
				local anderer = if weg.a == ort then weg.b else weg.a
				local r = ((anderer.pos - ort.pos) * Vector3.new(1, 0, 1)).Unit
				if r:Dot(richtung) > 0.7 then
					return true
				end
			end
		end
		return false
	end

	-- MONSTERLAGER: Lagerfeuer mit Kisten, Fässern … je nach Gebiet (die Monster "wohnen" hier)
	-- Liegen zwei Lager fast an derselben Stelle, bekommt nur das erste ein Lagerfeuer
	-- (zwei Feuerringe ineinander flackern). Die Monster beider Lager bleiben.
	local feuerStellen = {}
	for _, l in lager do
		local frei = true
		for _, p in feuerStellen do
			if ((p - l.pos) * Vector3.new(1, 0, 1)).Magnitude < 9 then
				frei = false
			end
		end
		if frei then
			table.insert(feuerStellen, l.pos)
			GebietDeko.lager(deko, l.pos - Vector3.new(0, 0.5, 0), z, a.Lager or "Bauern", Deko, stil)
		end
	end

	-- WAHRZEICHEN: an den größten Lichtungen ein großes Bauwerk am Rand (Mühle, Gruft, Kristall …)
	local lichtungen = {}
	for _, ort in orte do
		if ort.art == "Lichtung" then
			table.insert(lichtungen, ort)
		end
	end
	table.sort(lichtungen, function(x, y)
		return x.r > y.r
	end)
	local wahrzeichen = a.Wahrzeichen or {}
	for i, name in wahrzeichen do
		local ort = lichtungen[i]
		if not ort then
			break
		end
		for _ = 1, 10 do
			local w = z:NextNumber(0, math.pi * 2)
			local richtung = Vector3.new(math.cos(w), 0, math.sin(w))
			local p = ort.pos + richtung * ort.r * 0.78
			if not richtungImWeg(ort, richtung) and platzFrei(p, 9) then
				GebietDeko.wahrzeichen(name, deko, p, z, stil)
				belegen(p, 10)
				break
			end
		end
	end

	-----------------------------------------------------------------
	-- 4) DEKO: oben auf den Klippen große Dinge (Bäume, Galgen …), in den Lichtungen und an den
	--    Wegrändern kleine (Felsen, Büsche, Fässer …). Dichter = glaubwürdiger.
	-----------------------------------------------------------------
	local KLEIN = {
		Grabstein = true, Leiche = true, Schaedelpfahl = true, Kerze = true, Kristall = true, Zaun = true, Karren = true,
		Heuballen = true, Fass = true, Kiste = true, Busch = true, Pilz = true, Baumstumpf = true, Knochenhaufen = true,
		Ambos = true, Netz = true, Lore = true, Vogelscheuche = true, Stuetzbalken = true, Kette = true, Banner = true,
	}
	local kleineDeko, grosseDeko = {}, {}
	for _, art in a.Deko do
		if Deko[art] and art ~= "Lavariss" then
			table.insert(if KLEIN[art] then kleineDeko else grosseDeko, art)
		end
	end
	if #kleineDeko == 0 then
		kleineDeko = { "Fels" }
	end
	if #grosseDeko == 0 then
		grosseDeko = { "Fels" }
	end
	for _, ort in orte do
		if ort.art ~= "Trichter" then
			-- am Rand der Lichtung (innen), nicht vor den Wegen und nicht auf belegten Plätzen
			for _ = 1, math.floor(ort.r / 3.5) do
				local w = z:NextNumber(0, math.pi * 2)
				local richtung = Vector3.new(math.cos(w), 0, math.sin(w))
				local p = ort.pos + richtung * ort.r * z:NextNumber(0.72, 0.92)
				if not richtungImWeg(ort, richtung) and platzFrei(p, 2) then
					Deko[kleineDeko[z:NextInteger(1, #kleineDeko)]](deko, p, z, stil)
				end
			end
			knochen(deko, ort.pos + Vector3.new(z:NextNumber(-6, 6), 0, z:NextNumber(-6, 6)), z)
			-- oben auf der Klippe
			if not hoehle then
				for _ = 1, 6 do
					local w = z:NextNumber(0, math.pi * 2)
					local p = ort.pos + Vector3.new(math.cos(w), 0, math.sin(w)) * (ort.r + z:NextNumber(8, 22))
					if not begehbar(p, 4) then
						Deko[grosseDeko[z:NextInteger(1, #grosseDeko)]](deko, p + Vector3.new(0, felsHoehe, 0), z)
					end
				end
			end
		end
	end

	-- WEGRÄNDER: alle paar Schritte etwas am Fuß der Klippe (Felsbrocken, Büsche, Deko des Gebiets)
	local randDeko = table.clone(kleineDeko)
	table.insert(randDeko, "Fels")
	if not hoehle then
		table.insert(randDeko, "Busch")
	end
	for _, w in wege do
		local s, e = w.a.pos, w.b.pos
		local d = (e - s) * Vector3.new(1, 0, 1)
		local laenge = d.Magnitude
		local r = d.Unit
		local seite = Vector3.new(-r.Z, 0, r.X)
		local t = 0
		while t < laenge do
			t += z:NextNumber(6, 11)
			local p = s + r * t + seite * (w.breite / 2 - z:NextNumber(0.5, 2)) * (if z:NextNumber() < 0.5 then 1 else -1)
			-- nur auf dem Wegstück, nicht schon in einer Lichtung
			local inLichtung = false
			for _, ort in orte do
				if ((p - ort.pos) * Vector3.new(1, 0, 1)).Magnitude < ort.r then
					inLichtung = true
					break
				end
			end
			if not inLichtung and platzFrei(p, 2) and z:NextNumber() < 0.75 then
				local name = randDeko[z:NextInteger(1, #randDeko)]
				Deko[name](deko, p, z, if name == "Fels" then nil else stil)
			end
		end
	end

	-----------------------------------------------------------------
	-- 5) LICHT ENTLANG DES HAUPTWEGS: zeigt die Richtung zum Boss
	-----------------------------------------------------------------
	for i, w in wege do
		if w.art == "Haupt" then
			local s, e = w.a.pos, w.b.pos
			local r = ((e - s) * Vector3.new(1, 0, 1)).Unit
			local seite = Vector3.new(-r.Z, 0, r.X) * (if i % 2 == 0 then 1 else -1)
			local p = (s + e) / 2 + seite * (w.breite / 2 - 2)
			if hoehle then
				Deko.Kristall(deko, p, z)
				Deko.Kristall(deko, p + r * 3, z)
			else
				Deko.Laterne(deko, p, z, a.Wasser)
			end
			if table.find(a.Deko, "Lavariss") then
				Deko.Lavariss(deko, (s + e) / 2 + seite * -2, z)
			end
		end
	end

	-----------------------------------------------------------------
	-- 6) START, KONTROLLPUNKTE, NEBENZIELE
	-----------------------------------------------------------------
	local start = orte.S
	-- Wegpunkt: grüner Stein (wie die grünen Punkte auf der Weltkarte)
	local wp = block({ Name = "Wegpunkt", Size = Vector3.new(3, 7, 3), Position = start.pos + Vector3.new(-8, 3.5, 4), Color = Color3.fromRGB(60, 64, 60), Material = Enum.Material.Slate }, deko)
	local wpLicht = block({ Name = "WegpunktRune", Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(wp.Position + Vector3.new(0, 4.6, 0)) * CFrame.Angles(math.rad(45), 0, math.rad(45)), Color = Color3.fromRGB(110, 255, 150), Material = Enum.Material.Neon, CanCollide = false }, deko)
	licht(wpLicht, Color3.fromRGB(110, 255, 150), 22, 1.4, false)
	Bauhelfer.schild(wp, "Wegpunkt", 6)
	feuerschale(deko, start.pos + Vector3.new(9, 0, -6), stil, true)

	local kontrollpunkte = {}
	local kpGesamt = 0
	for _, ort in orte do
		if ort.kp then
			kpGesamt = math.max(kpGesamt, ort.kp)
			local pos = ort.pos + Vector3.new(ort.r * 0.5, 0, 0)
			local stein = block({ Name = "Kontrollpunkt", Size = Vector3.new(2, 6, 2), Position = pos + Vector3.new(0, 3, 0), Color = Color3.fromRGB(70, 66, 64), Material = Enum.Material.Slate }, deko)
			local rune = block({ Name = "Rune", Size = Vector3.new(0.3, 2.5, 1), CFrame = stein.CFrame * CFrame.new(-1.05, 0.5, 0), Color = RUNE_RUHE, Material = Enum.Material.Neon, CanCollide = false }, deko)
			feuerschale(deko, pos + Vector3.new(0, 0, 5), stil, false)
			table.insert(kontrollpunkte, { nr = ort.kp, zone = pos, rune = rune, position = ort.pos + Vector3.new(0, 3.5, 0) })
		end
	end

	-- NEBENZIELE am Ende der Nebenpfade
	local schaetze = {}
	for _, ort in orte do
		if ort.art == "Neben" then
			local p = ort.pos
			if ort.belohnung == "Schrein" then
				-- Schrein: Steinaltar mit leuchtender Kugel. F = volle Heilung und Tränke
				block({ Name = "Altar", Size = Vector3.new(5, 3, 3), Position = p + Vector3.new(0, 1.5, 0), Color = stil.wand, Material = stil.wandMaterial }, deko)
				for _, x in { -3.5, 3.5 } do
					block({ Name = "Schreinsaeule", Size = Vector3.new(1.4, 9, 1.4), Position = p + Vector3.new(x, 4.5, 0), Color = stil.wand, Material = stil.wandMaterial }, deko)
				end
				local kugel = block({ Name = "Schreinkugel", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), Position = p + Vector3.new(0, 4.6, 0), Color = Color3.fromRGB(120, 230, 255), Material = Enum.Material.Neon, CanCollide = false }, deko)
				local l = licht(kugel, Color3.fromRGB(120, 230, 255), 26, 1.6, false)
				local pr = prompt(kugel, "SchreinPrompt", "Beten", "Schrein")
				table.insert(schaetze, { art = "Schrein", pos = p, prompt = pr, kugel = kugel, licht = l })
			else
				-- Schatztruhe (beim Elite-Lager größer, mit Bannern und Fackeln)
				local elite = ort.belohnung == "Elite"
				local holz = Color3.fromRGB(80, 54, 34)
				local kiste = block({ Name = "Schatztruhe", Size = Vector3.new(4, 2.4, 2.6) * (if elite then 1.2 else 1), Position = p + Vector3.new(0, 1.2, -ort.r * 0.4), Color = holz, Material = Enum.Material.WoodPlanks }, deko)
				local deckel = block({ Name = "Deckel", Size = Vector3.new(kiste.Size.X + 0.2, 0.6, kiste.Size.Z + 0.2), Position = kiste.Position + Vector3.new(0, kiste.Size.Y / 2 + 0.3, 0), Color = holz:Lerp(Color3.new(0, 0, 0), 0.2), Material = Enum.Material.WoodPlanks }, deko)
				for _, x in { -1, 1 } do
					block({ Name = "Beschlag", Size = Vector3.new(0.3, kiste.Size.Y + 0.85, kiste.Size.Z + 0.45), Position = kiste.Position + Vector3.new(x * (kiste.Size.X / 2 - 0.5), 0.35, 0), Color = Color3.fromRGB(190, 150, 60), Material = Enum.Material.Metal }, deko)
				end
				local glanz = licht(deckel, Color3.fromRGB(255, 210, 120), 14, 1, false)
				local pr = prompt(kiste, "SchatzPrompt", "Öffnen", if elite then "Elite-Truhe" else "Schatztruhe")
				if elite then
					for _, x in { -6, 6 } do
						local stange = block({ Name = "Bannerstange", Size = Vector3.new(0.5, 10, 0.5), Position = kiste.Position + Vector3.new(x, 4, 0), Color = Color3.fromRGB(45, 40, 36), Material = Enum.Material.CorrodedMetal }, deko)
						block({ Name = "Banner", Size = Vector3.new(2.6, 5, 0.15), Position = stange.Position + Vector3.new(0, 2, 0.4), Color = Color3.fromRGB(110, 20, 20), Material = Enum.Material.Fabric, CanCollide = false }, deko)
						feuerAn(block({ Name = "Fackel", Size = Vector3.new(0.6, 0.6, 0.6), Position = stange.Position + Vector3.new(0, 5.3, 0), Color = Color3.fromRGB(255, 140, 50), Material = Enum.Material.Neon, CanCollide = false }, deko), 2)
					end
				end
				table.insert(schaetze, { art = "Truhe", elite = elite, pos = kiste.Position, prompt = pr, deckel = deckel, deckelCF = deckel.CFrame, licht = glanz })
			end
		end
	end

	-----------------------------------------------------------------
	-- 7) BOSS-ARENA: runder Platz, Säulenring mit Feuer, Runenkreis, Nebeltor am Trichter
	-----------------------------------------------------------------
	block({
		Name = "ArenaBoden", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, ARENA_RADIUS * 2 + 3, ARENA_RADIUS * 2 + 3),
		CFrame = CFrame.new(arenaMitte + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = a.Weg:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Cobblestone,
	}, ordner)
	local arenaRunen = runenkreis(deko, arenaMitte + Vector3.new(0, 0.5, 0), 13)
	for k = 0, 7 do
		local w = math.rad(22.5 + 45 * k)
		local p = arenaMitte + Vector3.new(math.cos(w), 0, math.sin(w)) * (ARENA_RADIUS - 6)
		if (p - arenaEingang).Magnitude > 14 then
			saeule(deko, p, 16, stil, z)
			local schale = block({ Name = "Saeulenfeuer", Size = Vector3.new(2.4, 1.2, 2.4), Position = p + Vector3.new(0, 17.8, 0), Color = Color3.fromRGB(45, 40, 36), Material = Enum.Material.CorrodedMetal }, deko)
			feuerAn(schale, 4)
			licht(schale, Color3.fromRGB(255, 160, 80), 42, 1.7, k % 4 == 0)
		end
	end
	local tor = {}
	local torCF = CFrame.lookAt(arenaEingang, arenaEingang + arenaRichtung) + Vector3.new(0, 6, 0)
	table.insert(tor, block({ Name = "Nebeltor", Size = Vector3.new(TRICHTER_BREITE + 4, 12, 1.5), CFrame = torCF, Color = Color3.fromRGB(190, 190, 210), Material = Enum.Material.ForceField, Transparency = 1, CanCollide = false }, ordner))
	Bauhelfer.schild(tor[1], L.Boss.Name, 8)

	-- KARTE für die Kartenansicht (Tab): nur Grundriss in Weltkoordinaten (x/z), siehe Gebietskarte.client.luau
	local karte = { orte = {}, wege = {}, punkte = {}, arena = { x = arenaMitte.X, z = arenaMitte.Z, r = ARENA_RADIUS } }
	for _, ort in orte do
		table.insert(karte.orte, { x = ort.pos.X, z = ort.pos.Z, r = ort.r, art = ort.art })
	end
	for _, w in wege do
		table.insert(karte.wege, { ax = w.a.pos.X, az = w.a.pos.Z, bx = w.b.pos.X, bz = w.b.pos.Z, b = w.breite, art = w.art })
	end
	table.insert(karte.punkte, { x = start.pos.X, z = start.pos.Z, art = "Wegpunkt" })
	for _, k in kontrollpunkte do
		table.insert(karte.punkte, { x = k.zone.X, z = k.zone.Z, art = "Kontrollpunkt", nr = k.nr })
	end
	for _, sz in schaetze do
		table.insert(karte.punkte, { x = sz.pos.X, z = sz.pos.Z, art = sz.art })
	end

	return {
		karte = karte,
		ordner = ordner,
		-- Bereich der Landschaft (zum Wegräumen des Terrains, wenn eine Karte geschlossen wird)
		bereich = { mitte = mitteGebiet + Vector3.new(0, 90, 0), groesse = Vector3.new(breiteX + 560, 420, breiteZ + 560) },
		start = start.pos + Vector3.new(0, 3.5, 0),
		startRichtung = ((wege[1].b.pos - start.pos) * Vector3.new(1, 0, 1)).Unit,
		lager = lager,
		kontrollpunkte = kontrollpunkte,
		kontrollpunkteGesamt = kpGesamt,
		schaetze = schaetze,
		arena = {
			mitte = arenaMitte + Vector3.new(0, 0.5, 0), radius = ARENA_RADIUS - 4, tor = tor,
			eingang = -arenaRichtung, runen = arenaRunen,
		},
	}
end

-- Setzt Truhen, Schreine, Runen und das Nebeltor eines Gebiets zurück (bei Laufbeginn und -ende)
function GebietBau.zuruecksetzen(gebiet)
	for _, s in gebiet.schaetze do
		s.prompt.Enabled = true
		if s.deckel then
			s.deckel.CFrame = s.deckelCF
		end
		if s.licht then
			s.licht:SetAttribute("Basis", if s.art == "Schrein" then 1.6 else 1)
		end
		if s.kugel then
			s.kugel.Transparency = 0
		end
	end
	for _, k in gebiet.kontrollpunkte do
		k.rune.Color = RUNE_RUHE
	end
	GebietBau.runenSetzen(gebiet.arena.runen, "Ruhe")
	GebietBau.torSetzen(gebiet.arena.tor, false)
end

GebietBau.RUNE_AKTIV = RUNE_AKTIV

return GebietBau
