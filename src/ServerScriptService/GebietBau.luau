-- GebietBau.luau (ModuleScript)
-- Baut die Gebiete ("Level") als KLARE FOLGE VON RÄUMEN (Plan: ideen/level-masterprompt.md):
--
--   Vorhof (Start) → Gang → Raum 1 → Gang → Raum 2 → … → Vorraum mit Brunnen → Gang → BOSSRAUM
--
--   * Jeder Wellenraum ist von Mauern umschlossen und hat zwei Türen mit Fallgittern.
--     Betritt man ihn, schließt sich das Gitter hinter einem, die Gegner kommen in Wellen.
--     (Den Ablauf steuert Gebiete.server.luau, hier wird nur gebaut.)
--   * Drei Raumformen sorgen für Abwechslung: Säulenhalle, Achteck-Saal und Ruinenhof.
--   * Feuerschalen in den Raumecken und Fackeln an den Toren machen die Räume hell und lesbar.
--   * Außen herum liegt Roblox-"Terrain" (Gras, Schlamm, Fels …) mit Hügeln und der Deko des Gebiets.
-- Alles wird mit einem festen Zufalls-Startwert erzeugt: Jedes Gebiet sieht jedes Mal gleich aus.
-- Gibt eine Beschreibung zurück (Start, Räume, Tore, Bossraum …), die Gebiete.server.luau benutzt.

local Bauhelfer = require(script.Parent.Bauhelfer)
local Modelle = require(script.Parent.Modelle)
local block = Bauhelfer.block

local GebietBau = {}

-- Maße (in Studs). Hier kann man das Leveldesign grob verändern.
local WAND_HOEHE = 13 -- Höhe der Raummauern
local TUER_BREITE = 12 -- Breite einer Türöffnung (dort sitzt ein Fallgitter)
local TOR_HOEHE = 11 -- Höhe der Fallgitter
local GANG_BREITE = 16 -- Breite der Gänge zwischen den Räumen
local GANG_LAENGE = 26 -- Länge der Gänge
local BOSS_RADIUS = 46 -- Größe des Bossraums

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
		Color = (farbe or Color3.fromRGB(90, 85, 78)):Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.35)),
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
		Size = Vector3.new(z:NextNumber(0.6, 1.4), 0.1, z:NextNumber(6, 14)),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, z:NextNumber(0, 6.28), 0),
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
	block({ Name = "Balken", Size = Vector3.new(0.7, 0.7, 5), CFrame = fuss * CFrame.new(0, 10.6, -2.1), Color = holz, Material = Enum.Material.Wood }, ordner)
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
		block({ Name = "Schnur", Size = Vector3.new(1.7, 0.95, 0.15), CFrame = dreh * CFrame.new(0, 0.46, zpos), Color = Color3.fromRGB(60, 50, 38), Material = Enum.Material.Fabric, CanCollide = false }, ordner)
	end
end

-- ECHTE 3D-MODELLE: Liegt in ServerStorage > Modelle > Deko ein Modell mit dem Namen eines
-- Deko-Stücks (z. B. "Grabstein"), wird das Modell aufgestellt statt der Bausteine.
-- Zahl = ungefähre Höhe in Studs (wird je Stück etwas zufällig verändert).
-- Laternen, Kerzen, Feuerschalen und Lavarisse bleiben aus Teilen, weil an ihnen Licht und Feuer hängen.
local MODELL_HOEHE = {
	Fels = 5, ToterBaum = 12, Zaun = 3, Grabstein = 3.5, Karren = 4, Tropfstein = 8,
	Kristall = 5, Basalt = 8, Galgen = 10, Schaedelpfahl = 6, Leiche = 1.5,
}
for name, hoehe in MODELL_HOEHE do
	local ausTeilen = Deko[name]
	Deko[name] = function(ordner, pos, z, ...)
		local h = hoehe * z:NextNumber(0.8, 1.25)
		if Modelle.dekoAufstellen(name, ordner, pos, h, z:NextNumber(0, math.pi * 2)) then
			return
		end
		return ausTeilen(ordner, pos, z, ...)
	end
end

-- Kleine Dinge auf dem Weg (nur Deko, man läuft hindurch)
local function knochen(ordner, pos, z)
	for _ = 1, z:NextInteger(2, 4) do
		block({
			Name = "Knochen",
			Size = Vector3.new(0.25, 0.25, z:NextNumber(0.8, 1.6)),
			CFrame = CFrame.new(pos + Vector3.new(z:NextNumber(-1, 1), 0.3, z:NextNumber(-1, 1))) * CFrame.Angles(0, z:NextNumber(0, 6.28), 0),
			Color = Color3.fromRGB(201, 185, 154),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CanQuery = false,
		}, ordner)
	end
end


---------------------------------------------------------------------
-- BAUSTEINE FÜR RÄUME
---------------------------------------------------------------------
local TweenService = game:GetService("TweenService")

-- Farben der Runen: rot = verschlossen/Kampf, gold = offen/geschafft, grau = Ruhe
local RUNE_ZU = Color3.fromRGB(225, 45, 30)
local RUNE_OFFEN = Color3.fromRGB(255, 200, 90)
local RUNE_RUHE = Color3.fromRGB(95, 92, 105)

-- Kleine Deko, die auch IN einem Raum stehen darf (blockiert keinen Weg)
local KLEINE_DEKO = { Grabstein = true, Leiche = true, Schaedelpfahl = true, Kerze = true, Kristall = true, Zaun = true }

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

-- Große Feuerschale auf einem Steinfuß: DIE Lichtquelle in jedem Raum (macht den Raum hell)
local function raumFeuer(ordner, pos, stil, schatten)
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
	licht(schale, Color3.fromRGB(255, 170, 90), 36, 1.7, schatten)
	return schale
end

-- Fackel an einer Wand. pos = Punkt auf der Wandfläche (am Boden), blick = von der Wand weg
local function fackel(ordner, pos, blick)
	local cf = CFrame.lookAt(pos, pos + blick)
	block({
		Name = "Fackelhalter", Size = Vector3.new(0.4, 0.4, 1.6), CFrame = cf * CFrame.new(0, 7, -0.8),
		Color = Color3.fromRGB(40, 36, 34), Material = Enum.Material.Metal, CanCollide = false,
	}, ordner)
	local flamme = block({
		Name = "Fackel", Size = Vector3.new(0.6, 1.2, 0.6), CFrame = cf * CFrame.new(0, 7.6, -1.6),
		Color = Color3.fromRGB(255, 150, 50), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false,
	}, ordner)
	feuerAn(flamme, 1.6)
	licht(flamme, Color3.fromRGB(255, 160, 80), 26, 1.4, false)
end

-- MAUER von a nach b (beide auf Bodenhöhe). Bei jedem Punkt in "tueren" bleibt eine Öffnung frei.
-- Die Mauer besteht aus Stücken mit leicht unterschiedlicher Höhe und Pfeilern dazwischen:
-- Das wirkt alt und zerfallen, bleibt aber eine klare Grenze.
local function mauer(ordner, a, b, tueren, stil, z)
	local d = b - a
	local laenge = d.Magnitude
	local r = d.Unit
	local frei = {}
	for _, t in tueren do
		local s = (t - a):Dot(r)
		table.insert(frei, { s - TUER_BREITE / 2, s + TUER_BREITE / 2 })
	end
	table.sort(frei, function(x, y)
		return x[1] < y[1]
	end)
	local stuecke = {}
	local von = -1.5 -- etwas überstehen lassen, damit die Ecken geschlossen sind
	for _, f in frei do
		table.insert(stuecke, { von, f[1] })
		von = f[2]
	end
	table.insert(stuecke, { von, laenge + 1.5 })
	for _, st in stuecke do
		local l = st[2] - st[1]
		if l > 0.5 then
			local n = math.max(1, math.round(l / 12))
			for k = 0, n - 1 do
				local t0 = st[1] + l * k / n
				local t1 = st[1] + l * (k + 1) / n
				local h = WAND_HOEHE + z:NextNumber(-2.5, 1.5)
				local mitte = a + r * ((t0 + t1) / 2)
				block({
					Name = "Mauer",
					Size = Vector3.new(3, h, t1 - t0 + 0.05),
					CFrame = CFrame.lookAt(mitte, mitte + r) + Vector3.new(0, h / 2, 0),
					Color = stil.wand:Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.18)),
					Material = stil.wandMaterial,
				}, ordner)
				if k > 0 then
					local p = a + r * t0
					block({
						Name = "Pfeiler", Size = Vector3.new(4.2, WAND_HOEHE + 2, 4.2),
						CFrame = CFrame.lookAt(p, p + r) + Vector3.new(0, (WAND_HOEHE + 2) / 2, 0),
						Color = stil.wand:Lerp(Color3.new(0, 0, 0), 0.25), Material = stil.wandMaterial,
					}, ordner)
				end
			end
		end
	end
end

-- MAUER EINES VIELECKS (Achteck-Saal, Bossraum). Seite 0 zeigt nach Süden (+Z, dort ist der Eingang),
-- Seite n/2 nach Norden (Ausgang). tuerSeiten = { [0] = true, [4] = true } usw.
local function vieleckMauer(ordner, mitte, apothem, n, tuerSeiten, stil, z)
	local radius = apothem / math.cos(math.pi / n)
	local start = math.rad(90) - math.pi / n
	for k = 0, n - 1 do
		local w0 = start + k * 2 * math.pi / n
		local w1 = w0 + 2 * math.pi / n
		local a = mitte + Vector3.new(math.cos(w0), 0, math.sin(w0)) * radius
		local b = mitte + Vector3.new(math.cos(w1), 0, math.sin(w1)) * radius
		mauer(ordner, a, b, if tuerSeiten[k] then { (a + b) / 2 } else {}, stil, z)
	end
end

-- Schaltet ein Fallgitter: zu = true lässt es herunterkrachen, false zieht es langsam hoch.
-- sofort = true springt ohne Bewegung (beim Bauen und Zurücksetzen).
function GebietBau.torSetzen(tor, zu, sofort)
	if tor.zu == zu and not sofort then
		return
	end
	tor.zu = zu
	local info = if zu
		then TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		else TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for _, stab in tor.staebe do
		local ziel = if zu then tor.grund[stab] else tor.grund[stab] + Vector3.new(0, TOR_HOEHE - 0.5, 0)
		stab.CanCollide = zu
		if sofort then
			stab.CFrame = ziel
		else
			TweenService:Create(stab, info, { CFrame = ziel }):Play()
		end
	end
	for _, rune in tor.runen do
		local farbe = if zu then RUNE_ZU else RUNE_OFFEN
		rune.Color = farbe
		local l = rune:FindFirstChild("Licht")
		if l then
			l.Color = farbe
		end
	end
end

-- FALLGITTER: zwei Torpfosten, ein Torhaus mit Zinnen darüber (darin verschwindet das hochgezogene
-- Gitter) und eine leuchtende Rune: ROT = verschlossen, GOLD = offen. So sieht man sofort, wo es weitergeht.
-- mitte = Boden-Mitte der Türöffnung, richtung = Laufrichtung durch die Tür
local function fallgitter(ordner, mitte, richtung, stil, offen, schildText)
	local cf = CFrame.lookAt(mitte, mitte + richtung)
	local modell = Instance.new("Model")
	modell.Name = "Fallgitter"
	modell.Parent = ordner
	local steinFarbe = stil.wand:Lerp(Color3.new(0, 0, 0), 0.15)
	for _, x in { -1, 1 } do
		block({
			Name = "Torpfosten", Size = Vector3.new(3.5, TOR_HOEHE + 3, 5),
			CFrame = cf * CFrame.new(x * (TUER_BREITE / 2 + 1.5), (TOR_HOEHE + 3) / 2, 0),
			Color = steinFarbe, Material = stil.wandMaterial,
		}, modell)
	end
	local torhaus = block({
		Name = "Torhaus", Size = Vector3.new(TUER_BREITE + 7, TOR_HOEHE + 2, 5),
		CFrame = cf * CFrame.new(0, TOR_HOEHE + (TOR_HOEHE + 2) / 2, 0),
		Color = steinFarbe, Material = stil.wandMaterial,
	}, modell)
	for i = -2, 2 do
		block({
			Name = "Zinne", Size = Vector3.new(2, 2, 5.2), CFrame = torhaus.CFrame * CFrame.new(i * 4, (TOR_HOEHE + 2) / 2 + 1, 0),
			Color = steinFarbe, Material = stil.wandMaterial,
		}, modell)
	end
	local runen = {}
	for _, seite in { -1, 1 } do
		local rune = block({
			Name = "TorRune", Size = Vector3.new(2.6, 2.6, 0.3),
			CFrame = torhaus.CFrame * CFrame.new(0, -2, seite * 2.6) * CFrame.Angles(0, 0, math.rad(45)),
			Color = RUNE_OFFEN, Material = Enum.Material.Neon, CanCollide = false,
		}, modell)
		local l = Instance.new("PointLight")
		l.Name = "Licht"
		l.Range = 18
		l.Brightness = 1.5
		l.Color = RUNE_OFFEN
		l.Parent = rune
		table.insert(runen, rune)
	end
	-- Das Gitter selbst: senkrechte und waagrechte Eisenstäbe (Lücken kleiner als eine Figur)
	local staebe = {}
	local eisen = Color3.fromRGB(42, 40, 38)
	local anzahl = math.floor(TUER_BREITE / 1.5)
	for i = 0, anzahl do
		local x = -TUER_BREITE / 2 + 0.4 + i * (TUER_BREITE - 0.8) / anzahl
		table.insert(staebe, block({
			Name = "Gitterstab", Size = Vector3.new(0.45, TOR_HOEHE, 0.45), CFrame = cf * CFrame.new(x, TOR_HOEHE / 2, 0),
			Color = eisen, Material = Enum.Material.CorrodedMetal,
		}, modell))
	end
	for _, y in { 2, 5.5, 9 } do
		table.insert(staebe, block({
			Name = "Gitterquerstab", Size = Vector3.new(TUER_BREITE, 0.4, 0.6), CFrame = cf * CFrame.new(0, y, 0),
			Color = eisen, Material = Enum.Material.CorrodedMetal,
		}, modell))
	end
	if schildText then
		Bauhelfer.schild(torhaus, schildText, TOR_HOEHE / 2 + 3)
	end
	local tor = { staebe = staebe, runen = runen, grund = {}, zu = true, torhaus = torhaus }
	for _, stab in staebe do
		tor.grund[stab] = stab.CFrame
	end
	GebietBau.torSetzen(tor, not offen, true)
	return tor
end

-- RAUM-RUNE: ein Kreis aus leuchtenden Zeichen im Boden der Raummitte.
-- Grau = Ruhe, Rot = Kampf läuft, Gold = Raum geschafft.
local function raumRune(ordner, mitte, radius)
	block({
		Name = "Runenkreis", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, radius * 2 + 3, radius * 2 + 3),
		CFrame = CFrame.new(mitte + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(42, 40, 42), Material = Enum.Material.Slate, CanCollide = false, CanQuery = false,
	}, ordner)
	local teile = {}
	for i = 1, 12 do
		local w = i / 12 * math.pi * 2
		table.insert(teile, block({
			Name = "RaumRune", Size = Vector3.new(1.2, 0.2, 2.2),
			CFrame = CFrame.new(mitte + Vector3.new(math.cos(w) * radius, 0.32, math.sin(w) * radius)) * CFrame.Angles(0, -w, 0),
			Color = RUNE_RUHE, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false,
		}, ordner))
	end
	return teile
end

-- Färbt eine Raum-Rune: zustand = "Ruhe", "Kampf" oder "Frei"
function GebietBau.runenSetzen(teile, zustand)
	local farbe = if zustand == "Kampf" then RUNE_ZU elseif zustand == "Frei" then RUNE_OFFEN else RUNE_RUHE
	for _, teil in teile do
		teil.Color = farbe
	end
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

-- Ist p in einem Raum? rand = Abstand, den man mindestens von der Mauer haben muss
function GebietBau.imRaum(raum, p, rand)
	local d = p - raum.mitte
	if math.abs(d.Y) > 30 then
		return false
	end
	if raum.form == "vieleck" then
		return Vector2.new(d.X, d.Z).Magnitude < raum.apothem - rand
	end
	return math.abs(d.X) < raum.hb - rand and math.abs(d.Z) < raum.ht - rand
end

-- Abstand eines Punktes zum Grundriss (negativ = innen). Für Hügel und Deko außen herum.
local function abstandZu(flaeche, p)
	local d = p - flaeche.mitte
	if flaeche.radius then
		return Vector2.new(d.X, d.Z).Magnitude - flaeche.radius
	end
	return math.max(math.abs(d.X) - flaeche.hb, math.abs(d.Z) - flaeche.ht)
end

---------------------------------------------------------------------
-- GEBIET BAUEN
---------------------------------------------------------------------
function GebietBau.bauen(nummer, L)
	local a = L.Aussehen
	local z = Random.new(nummer * 77 + 5)
	local o = GebietBau.ursprung(nummer)
	local ordner = Instance.new("Folder")
	ordner.Name = "Gebiet" .. nummer
	ordner.Parent = workspace
	local deko = Instance.new("Folder")
	deko.Name = "Deko"
	deko.Parent = ordner
	local stil = { wand = a.Wand or Color3.fromRGB(100, 95, 88), wandMaterial = a.WandMaterial or Enum.Material.Cobblestone }
	local terrain = workspace.Terrain
	terrain:SetMaterialColor(a.BodenMaterial, a.Boden)
	terrain:SetMaterialColor(a.WegMaterial, a.Weg)
	local NORD = Vector3.new(0, 0, -1)

	-----------------------------------------------------------------
	-- 1) PLAN: wo liegt welcher Raum? (alles läuft nach Norden, also Richtung -Z)
	-----------------------------------------------------------------
	local plan = {}
	local z0 = o.Z + 250
	local vorhof = { art = "Vorhof", form = "rechteck", hb = 18, ht = 16, mitte = Vector3.new(o.X, o.Y, z0 - 16) }
	vorhof.ausgang = Vector3.new(o.X, o.Y, z0 - 32)
	table.insert(plan, vorhof)

	local tuer = vorhof.ausgang
	local arten = { "Halle", "Achteck", "Hof" }
	local letzteArt = nil
	local wellenRaeume = {}
	for i = 1, L.Raeume or 3 do
		-- Raumformen gemischt, aber nie zweimal dieselbe hintereinander
		local art
		repeat
			art = arten[z:NextInteger(1, #arten)]
		until art ~= letzteArt
		letzteArt = art
		local eingang = tuer + NORD * GANG_LAENGE
		local raum = { art = art, nummer = i, eingang = eingang, gangVon = tuer }
		if art == "Achteck" then
			raum.form = "vieleck"
			raum.n = 8
			raum.apothem = z:NextInteger(30, 34)
			raum.mitte = eingang + NORD * raum.apothem
			raum.ausgang = raum.mitte + NORD * raum.apothem
		else
			raum.form = "rechteck"
			raum.hb = if art == "Hof" then z:NextInteger(31, 36) else z:NextInteger(27, 32)
			raum.ht = if art == "Hof" then z:NextInteger(22, 26) else z:NextInteger(24, 29)
			-- Türen sitzen nicht immer in der Mitte: Der Raum ist mal links, mal rechts vom Gang.
			local spiel = raum.hb - 12
			local versatz = z:NextNumber(-spiel, spiel)
			local mx = math.clamp(eingang.X - versatz, o.X - 150, o.X + 150)
			mx = eingang.X - math.clamp(eingang.X - mx, -spiel, spiel)
			raum.mitte = Vector3.new(mx, o.Y, eingang.Z - raum.ht)
			raum.ausgang = Vector3.new(mx + z:NextNumber(-spiel, spiel), o.Y, eingang.Z - 2 * raum.ht)
		end
		table.insert(plan, raum)
		table.insert(wellenRaeume, raum)
		tuer = raum.ausgang
	end
	local eingangV = tuer + NORD * GANG_LAENGE
	local vorraum = { art = "Vorraum", form = "rechteck", hb = 17, ht = 14, eingang = eingangV, gangVon = tuer, mitte = eingangV + NORD * 14 }
	vorraum.ausgang = vorraum.mitte + NORD * 14
	table.insert(plan, vorraum)
	local eingangB = vorraum.ausgang + NORD * GANG_LAENGE
	local bossraum = {
		art = "Boss", form = "vieleck", n = 16, apothem = BOSS_RADIUS,
		eingang = eingangB, gangVon = vorraum.ausgang, mitte = eingangB + NORD * BOSS_RADIUS,
	}
	table.insert(plan, bossraum)

	-- Grundrisse sammeln (Räume UND Gänge), daraus die Größe des ganzen Gebiets
	local flaechen = {}
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, r in plan do
		local f = if r.form == "vieleck"
			then { mitte = r.mitte, radius = r.apothem / math.cos(math.pi / r.n) }
			else { mitte = r.mitte, hb = r.hb, ht = r.ht }
		table.insert(flaechen, f)
		local ex = f.radius or f.hb
		local ez = f.radius or f.ht
		minX, maxX = math.min(minX, r.mitte.X - ex), math.max(maxX, r.mitte.X + ex)
		minZ, maxZ = math.min(minZ, r.mitte.Z - ez), math.max(maxZ, r.mitte.Z + ez)
		if r.gangVon then
			table.insert(flaechen, { mitte = (r.gangVon + r.eingang) / 2, hb = GANG_BREITE / 2 + 2, ht = GANG_LAENGE / 2 })
		end
	end
	local function abstandZumPlan(p)
		local best = math.huge
		for _, f in flaechen do
			best = math.min(best, abstandZu(f, p))
		end
		return best
	end
	local RAND = 230 -- Boden reicht bis unter den Bergring
	local mitteGebiet = Vector3.new((minX + maxX) / 2, o.Y, (minZ + maxZ) / 2)
	local groesse = Vector3.new(maxX - minX + RAND * 2, 12, maxZ - minZ + RAND * 2)
	local streuung = Vector3.new(maxX - minX + 220, 0, maxZ - minZ + 220) -- Bereich für Hügel und Deko

	-----------------------------------------------------------------
	-- 2) BODEN aus Terrain, Räume und Gänge bekommen das Weg-Material (sieht ausgetreten aus)
	-----------------------------------------------------------------
	terrain:FillBlock(CFrame.new(mitteGebiet - Vector3.new(0, 6, 0)), groesse, a.BodenMaterial)
	for _, r in plan do
		if r.form == "vieleck" then
			terrain:FillCylinder(CFrame.new(r.mitte - Vector3.new(0, 2, 0)), 4, r.apothem / math.cos(math.pi / r.n) + 1, a.WegMaterial)
		else
			terrain:FillBlock(CFrame.new(r.mitte - Vector3.new(0, 2, 0)), Vector3.new(r.hb * 2 + 2, 4, r.ht * 2 + 2), a.WegMaterial)
		end
		if r.gangVon then
			terrain:FillBlock(CFrame.lookAt((r.gangVon + r.eingang) / 2, r.eingang) - Vector3.new(0, 2, 0), Vector3.new(GANG_BREITE, 4, GANG_LAENGE + 2), a.WegMaterial)
		end
	end
	if a.Decke then
		block({
			Name = "Decke", Size = Vector3.new(groesse.X, 4, groesse.Z), Position = mitteGebiet + Vector3.new(0, 34, 0),
			Color = Color3.fromRGB(40, 36, 44), Material = Enum.Material.Rock,
		}, ordner)
	end

	-----------------------------------------------------------------
	-- 3) MAUERN, GÄNGE, TORE
	-----------------------------------------------------------------
	local tore = {} -- alle Fallgitter mit ihrem Grundzustand (zum Zurücksetzen)
	local function rechteckMauern(r)
		local m = r.mitte
		local nw = m + Vector3.new(-r.hb, 0, -r.ht)
		local ne = m + Vector3.new(r.hb, 0, -r.ht)
		local sw = m + Vector3.new(-r.hb, 0, r.ht)
		local se = m + Vector3.new(r.hb, 0, r.ht)
		mauer(deko, nw, ne, if r.ausgang then { r.ausgang } else {}, stil, z)
		mauer(deko, sw, se, if r.eingang then { r.eingang } else {}, stil, z)
		mauer(deko, nw, sw, {}, stil, z)
		mauer(deko, ne, se, {}, stil, z)
	end
	for _, r in plan do
		if r.form == "vieleck" then
			vieleckMauer(deko, r.mitte, r.apothem, r.n, { [0] = r.eingang ~= nil, [r.n / 2] = r.ausgang ~= nil }, stil, z)
		else
			rechteckMauern(r)
		end
		-- Gang vom vorigen Raum hierher: zwei Mauern und je eine Fackel
		if r.gangVon then
			local mitteGang = (r.gangVon + r.eingang) / 2
			for _, v in { -1, 1 } do
				local seite = Vector3.new(v * (GANG_BREITE / 2 + 1.5), 0, 0)
				mauer(deko, r.gangVon + seite, r.eingang + seite, {}, stil, z)
				fackel(deko, mitteGang + Vector3.new(v * GANG_BREITE / 2, 0, 0), Vector3.new(-v, 0, 0))
			end
		end
	end

	-- Fallgitter: Wellenräume haben zwei (Eingang offen, Ausgang zu), der Bossraum eins.
	-- Vorhof und Vorraum haben offene Torbögen (Gitter dauerhaft oben).
	local function torBauen(pos, offen, text, merken)
		local t = fallgitter(deko, pos, NORD, stil, offen, text)
		if merken then
			table.insert(tore, { tor = t, offen = offen })
		end
		return t
	end
	torBauen(vorhof.ausgang, true, nil, false)
	for _, r in wellenRaeume do
		r.eingangTor = torBauen(r.eingang, true, "Raum " .. r.nummer, true)
		r.ausgangTor = torBauen(r.ausgang, false, nil, true)
	end
	torBauen(vorraum.eingang, true, "Vorraum", false)
	torBauen(vorraum.ausgang, true, nil, false)
	bossraum.tor = torBauen(bossraum.eingang, true, L.Boss.Name, true)

	-----------------------------------------------------------------
	-- 4) EINRICHTUNG DER RÄUME
	-----------------------------------------------------------------
	-- Deko des Gebiets, die in Räume passt
	local kleineDeko = {}
	for _, art in a.Deko do
		if KLEINE_DEKO[art] then
			table.insert(kleineDeko, art)
		end
	end
	if #kleineDeko == 0 then
		kleineDeko = { "Kerze" }
	end
	local function nahAnTuer(r, p, abstand)
		for _, t in { r.eingang, r.ausgang } do
			if t and ((p - t) * Vector3.new(1, 0, 1)).Magnitude < abstand then
				return true
			end
		end
		return false
	end
	-- Fackeln innen neben jeder Tür (Raumseite)
	local function tuerFackeln(r)
		for _, t in { r.eingang, r.ausgang } do
			if t then
				local innen = if t == r.eingang then NORD else -NORD -- Blickrichtung in den Raum
				for _, v in { -1, 1 } do
					fackel(deko, t + Vector3.new(v * (TUER_BREITE / 2 + 4), 0, 0) + innen * 1.5, innen)
				end
			end
		end
	end
	-- Ein Punkt am Rand (innen) eines Raums: für Spawns und Deko
	local function randPunkte(r, abstand, schritt)
		local liste = {}
		if r.form == "vieleck" then
			local anzahl = math.floor(2 * math.pi * (r.apothem - abstand) / schritt)
			for k = 0, anzahl - 1 do
				local w = k / anzahl * math.pi * 2
				table.insert(liste, r.mitte + Vector3.new(math.cos(w), 0, math.sin(w)) * (r.apothem - abstand))
			end
		else
			for x = -r.hb + abstand, r.hb - abstand, schritt do
				table.insert(liste, r.mitte + Vector3.new(x, 0, -r.ht + abstand))
				table.insert(liste, r.mitte + Vector3.new(x, 0, r.ht - abstand))
			end
			for zz = -r.ht + abstand + schritt, r.ht - abstand - schritt, schritt do
				table.insert(liste, r.mitte + Vector3.new(-r.hb + abstand, 0, zz))
				table.insert(liste, r.mitte + Vector3.new(r.hb - abstand, 0, zz))
			end
		end
		return liste
	end

	for _, r in wellenRaeume do
		local m = r.mitte
		-- Feuerschalen in den vier Ecken (eine davon wirft Schatten, das sieht toll aus)
		local ecken = {}
		if r.form == "vieleck" then
			for k = 0, 3 do
				local w = math.rad(45 + 90 * k)
				table.insert(ecken, m + Vector3.new(math.cos(w), 0, math.sin(w)) * (r.apothem - 5))
			end
		else
			for _, e in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
				table.insert(ecken, m + Vector3.new(e[1] * (r.hb - 4.5), 0, e[2] * (r.ht - 4.5)))
			end
		end
		for i, p in ecken do
			raumFeuer(deko, p, stil, i == 1)
		end
		tuerFackeln(r)

		-- Einrichtung je nach Raumform
		if r.art == "Halle" then
			-- Säulenhalle: vier hohe Säulen, dazwischen freie Kampffläche
			for _, e in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
				saeule(deko, m + Vector3.new(e[1] * r.hb * 0.45, 0, e[2] * r.ht * 0.42), 17, stil, z)
			end
			r.runen = raumRune(deko, m, 6)
		elseif r.art == "Achteck" then
			-- Achteck-Saal: ein Denkmal in der Mitte, der Runenkreis liegt darum
			if not Modelle.dekoAufstellen("Statue", deko, m, 12, z:NextNumber(0, math.pi * 2)) then
				local farbe = stil.wand:Lerp(Color3.new(1, 1, 1), 0.1)
				block({ Name = "Sockel", Size = Vector3.new(6, 2, 6), Position = m + Vector3.new(0, 1, 0), Color = farbe, Material = stil.wandMaterial }, deko)
				block({ Name = "Obelisk", Size = Vector3.new(2.6, 10, 2.6), Position = m + Vector3.new(0, 7, 0), Color = farbe, Material = stil.wandMaterial }, deko)
				local spitze = block({ Name = "Spitze", Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(m + Vector3.new(0, 12.6, 0)) * CFrame.Angles(math.rad(45), 0, math.rad(45)), Color = RUNE_OFFEN, Material = Enum.Material.Neon, CanCollide = false }, deko)
				licht(spitze, RUNE_OFFEN, 22, 0.8, false)
			end
			r.runen = raumRune(deko, m, 8)
		else
			-- Ruinenhof: niedrige, halb eingestürzte Mauerreste als Deckung
			local versuche = 0
			local gebaut = 0
			while gebaut < 4 and versuche < 40 do
				versuche += 1
				local p = m + Vector3.new(z:NextNumber(-r.hb + 12, r.hb - 12), 0, z:NextNumber(-r.ht + 10, r.ht - 10))
				if (p - m).Magnitude > 13 and not nahAnTuer(r, p, 16) then
					gebaut += 1
					local l = z:NextNumber(7, 12)
					local h = z:NextNumber(3, 5.5)
					block({
						Name = "Mauerrest", Size = Vector3.new(2.2, h, l),
						CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, z:NextNumber(0, math.pi), 0),
						Color = stil.wand:Lerp(Color3.new(0, 0, 0), z:NextNumber(0.05, 0.25)), Material = stil.wandMaterial,
					}, deko)
				end
			end
			r.runen = raumRune(deko, m, 6)
		end

		-- Kleine Deko an den Wänden und Knochen auf dem Boden
		for _, p in randPunkte(r, 3.5, 9) do
			if z:NextNumber() < 0.35 and not nahAnTuer(r, p, 11) then
				Deko[kleineDeko[z:NextInteger(1, #kleineDeko)]](deko, p, z)
			end
		end
		for _ = 1, 4 do
			local p = m + Vector3.new(z:NextNumber(-14, 14), 0, z:NextNumber(-14, 14))
			if (p - m).Magnitude > 9 then
				knochen(deko, p, z)
			end
		end
		if table.find(a.Deko, "Lavariss") then
			for _ = 1, 3 do
				Deko.Lavariss(deko, m + Vector3.new(z:NextNumber(-16, 16), 0, z:NextNumber(-16, 16)), z)
			end
		end

		-- SPAWN-PUNKTE: hier brechen die Wellen aus dem Boden (nicht direkt an den Türen)
		r.spawns = {}
		for _, p in randPunkte(r, 7, 11) do
			if not nahAnTuer(r, p, 15) then
				table.insert(r.spawns, p + Vector3.new(0, 0.5, 0))
			end
		end
		-- Kontrollpunkt: kurz vor dem Ausgang (dort geht es nach einem Tod weiter)
		r.kontrollpunkt = r.ausgang + Vector3.new(0, 3.5, 7)
	end

	-- VORHOF (Start): zwei Feuerschalen, ein Runenstein, Kontrollpunkt des Starts
	for _, x in { -1, 1 } do
		raumFeuer(deko, vorhof.mitte + Vector3.new(x * 12, 0, -10), stil, x == 1)
	end
	tuerFackeln(vorhof)
	local startStein = block({ Name = "Runenstein", Size = Vector3.new(2, 6, 2), Position = vorhof.mitte + Vector3.new(-10, 3, 6), Color = Color3.fromRGB(70, 66, 64), Material = Enum.Material.Slate }, deko)
	block({ Name = "Rune", Size = Vector3.new(0.3, 2.5, 1), CFrame = startStein.CFrame * CFrame.new(1.05, 0.5, 0), Color = Color3.fromRGB(120, 220, 255), Material = Enum.Material.Neon, CanCollide = false }, deko)

	-- VORRAUM: Brunnen (füllt die Tränke auf) und ein Runenstein als Kontrollpunkt
	for _, x in { -1, 1 } do
		raumFeuer(deko, vorraum.mitte + Vector3.new(x * 13, 0, -10), stil, false)
	end
	tuerFackeln(vorraum)
	local brunnenPos = vorraum.mitte + Vector3.new(9, 0, 1)
	local brunnenAnker -- unsichtbarer Punkt für Licht und Schild
	if Modelle.dekoAufstellen("Brunnen", deko, brunnenPos, 5, 0) then
		brunnenAnker = block({ Name = "BrunnenAnker", Size = Vector3.new(1, 1, 1), Position = brunnenPos + Vector3.new(0, 4, 0), Transparency = 1, CanCollide = false, CanQuery = false }, deko)
	else
		block({ Name = "Brunnenrand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 7, 7), CFrame = CFrame.new(brunnenPos + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = stil.wand:Lerp(Color3.new(1, 1, 1), 0.1), Material = stil.wandMaterial }, deko)
		block({ Name = "Saeulchen", Size = Vector3.new(1.2, 4, 1.2), Position = brunnenPos + Vector3.new(0, 2.6, 0), Color = stil.wand, Material = stil.wandMaterial }, deko)
		brunnenAnker = block({
			Name = "Brunnenwasser", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5.8, 5.8),
			CFrame = CFrame.new(brunnenPos + Vector3.new(0, 2.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(90, 200, 255), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false,
		}, deko)
	end
	local brunnenLicht = licht(brunnenAnker, Color3.fromRGB(110, 200, 255), 22, 1.4, false)
	Bauhelfer.schild(brunnenAnker, "Brunnen", 4)
	local brunnen = { position = brunnenPos, anker = brunnenAnker, licht = brunnenLicht }
	local vorStein = block({ Name = "Runenstein", Size = Vector3.new(2, 6, 2), Position = vorraum.mitte + Vector3.new(-9, 3, 1), Color = Color3.fromRGB(70, 66, 64), Material = Enum.Material.Slate }, deko)
	local vorRune = block({ Name = "Rune", Size = Vector3.new(0.3, 2.5, 1), CFrame = vorStein.CFrame * CFrame.new(1.05, 0.5, 0), Color = RUNE_RUHE, Material = Enum.Material.Neon, CanCollide = false }, deko)

	-- BOSSRAUM: großer Saal, Pflasterboden, erhöhter Mittelkreis, Säulenring mit Feuer obendrauf
	local bm = bossraum.mitte
	block({
		Name = "ArenaBoden", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, BOSS_RADIUS * 2 + 2, BOSS_RADIUS * 2 + 2),
		CFrame = CFrame.new(bm + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = a.Weg:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Cobblestone,
	}, ordner)
	block({
		Name = "Mittelkreis", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 30, 30),
		CFrame = CFrame.new(bm + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = stil.wand:Lerp(Color3.new(0, 0, 0), 0.1), Material = Enum.Material.Slate,
	}, ordner)
	local bossRunen = raumRune(deko, bm + Vector3.new(0, 0.6, 0), 13)
	for k = 0, 7 do
		local w = math.rad(22.5 + 45 * k)
		local p = bm + Vector3.new(math.cos(w), 0, math.sin(w)) * (BOSS_RADIUS - 9)
		saeule(deko, p, 18, stil, z)
		local schale = block({
			Name = "Saeulenfeuer", Size = Vector3.new(2.4, 1.2, 2.4), Position = p + Vector3.new(0, 19.8, 0),
			Color = Color3.fromRGB(45, 40, 36), Material = Enum.Material.CorrodedMetal,
		}, deko)
		feuerAn(schale, 4)
		licht(schale, Color3.fromRGB(255, 160, 80), 44, 1.8, k % 4 == 0)
	end
	for k = 0, 3 do
		local w = math.rad(45 + 90 * k)
		raumFeuer(deko, bm + Vector3.new(math.cos(w), 0, math.sin(w)) * (BOSS_RADIUS - 4), stil, false)
	end

	-----------------------------------------------------------------
	-- 5) AUSSEN HERUM: Hügel, Deko des Gebiets, Wasserlöcher (nie in Räumen oder Gängen)
	-----------------------------------------------------------------
	for _ = 1, 140 do
		local p = mitteGebiet + Vector3.new(z:NextNumber(-streuung.X / 2 + 20, streuung.X / 2 - 20), 0, z:NextNumber(-streuung.Z / 2 + 20, streuung.Z / 2 - 20))
		local r = z:NextNumber(8, 24)
		if abstandZumPlan(p) > r + 6 then
			terrain:FillBall(p - Vector3.new(0, r * z:NextNumber(0.4, 0.7), 0), r, a.Huegel or a.BodenMaterial)
		end
	end
	for _ = 1, 160 do
		local p = mitteGebiet + Vector3.new(z:NextNumber(-streuung.X / 2 + 10, streuung.X / 2 - 10), 0, z:NextNumber(-streuung.Z / 2 + 10, streuung.Z / 2 - 10))
		local d = abstandZumPlan(p)
		if d > 5 and d < 45 then
			local art = a.Deko[z:NextInteger(1, #a.Deko)]
			if art ~= "Lavariss" and art ~= "Kerze" and Deko[art] then
				Deko[art](deko, p, z)
			else
				Deko.Fels(deko, p, z, if a.Decke then Color3.fromRGB(70, 66, 78) else nil)
			end
		end
	end
	-- BERGE rundherum (Marek: "außen drumherum Berge, sonst sieht es leer aus")
	Bauhelfer.bergring(mitteGebiet - Vector3.new(0, 1, 0), (maxX - minX) / 2, (maxZ - minZ) / 2, 70, z,
		a.Berg or Enum.Material.Rock, if a.Decke then 0.6 else 1.1, false)
	if a.Wasser then
		for _ = 1, 40 do
			local p = mitteGebiet + Vector3.new(z:NextNumber(-streuung.X / 2 + 20, streuung.X / 2 - 20), 0, z:NextNumber(-streuung.Z / 2 + 20, streuung.Z / 2 - 20))
			local r = z:NextNumber(5, 10)
			if abstandZumPlan(p) > r + 4 then
				terrain:FillCylinder(CFrame.new(p - Vector3.new(0, 1.5, 0)), 3, r, Enum.Material.Water)
			end
		end
	end

	return {
		ordner = ordner,
		start = vorhof.mitte + Vector3.new(0, 3.5, 8),
		startRichtung = NORD,
		raeume = wellenRaeume,
		vorraum = { mitte = vorraum.mitte, brunnen = brunnen, kontrollpunkt = vorraum.mitte + Vector3.new(0, 3.5, 0), rune = vorRune },
		arena = {
			mitte = bm + Vector3.new(0, 0.5, 0), radius = BOSS_RADIUS - 4, tor = bossraum.tor,
			eingang = -NORD, runen = bossRunen,
		},
		tore = tore,
	}
end

-- Setzt alle Tore und Runen eines Gebiets in den Anfangszustand (bei Laufbeginn und -ende)
function GebietBau.zuruecksetzen(gebiet)
	for _, eintrag in gebiet.tore do
		GebietBau.torSetzen(eintrag.tor, not eintrag.offen, true)
	end
	for _, r in gebiet.raeume do
		GebietBau.runenSetzen(r.runen, "Ruhe")
	end
	GebietBau.runenSetzen(gebiet.arena.runen, "Ruhe")
	gebiet.vorraum.rune.Color = RUNE_RUHE
	gebiet.vorraum.brunnen.licht:SetAttribute("Basis", 1.4) -- Brunnen leuchtet wieder voll
end

return GebietBau
