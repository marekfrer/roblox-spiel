-- GebietBau.luau (ModuleScript)
-- Baut die Gebiete ("Level") als WEGE durch eine düstere Landschaft:
--   * ein großer dunkler Untergrund (damit niemand herunterfällt)
--   * ein gewundener Weg aus mehreren Abschnitten, gesäumt von Felsen, toten Bäumen, Gräbern …
--   * zwei Kontrollpunkte unterwegs (dort startet man nach dem Tod neu)
--   * am Ende eine runde Boss-Arena mit einem Tor aus Nebel, das sich hinter dir schließt
-- Der Weg wird mit einem festen Zufalls-Startwert erzeugt: Jedes Gebiet sieht jedes Mal gleich aus.
-- Gibt eine Beschreibung zurück (Startpunkt, Lagerplätze der Gegner, Arena …), die Gebiete.server.luau benutzt.

local Bauhelfer = require(script.Parent.Bauhelfer)
local block = Bauhelfer.block

local GebietBau = {}

local WEG_BREITE = 30
local ABSCHNITTE = 7
local ABSCHNITT_LAENGE = 52
local ARENA_RADIUS = 38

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
-- GEBIET BAUEN
---------------------------------------------------------------------
function GebietBau.bauen(nummer, L)
	local a = L.Aussehen
	local z = Random.new(nummer * 77 + 5)
	local o = GebietBau.ursprung(nummer)
	local ordner = Instance.new("Folder")
	ordner.Name = "Gebiet" .. nummer
	ordner.Parent = workspace

	-- Untergrund: groß und dunkel, mit unsichtbaren Wänden außen herum
	local groesse = 700
	local mitteUntergrund = o + Vector3.new(0, 0, 60)
	block({ Name = "Untergrund", Size = Vector3.new(groesse, 4, groesse), Position = mitteUntergrund - Vector3.new(0, 2, 0), Color = a.Boden, Material = a.BodenMaterial }, ordner)
	for _, w in {
		{ Vector3.new(0, 20, groesse / 2), Vector3.new(groesse, 40, 2) }, { Vector3.new(0, 20, -groesse / 2), Vector3.new(groesse, 40, 2) },
		{ Vector3.new(groesse / 2, 20, 0), Vector3.new(2, 40, groesse) }, { Vector3.new(-groesse / 2, 20, 0), Vector3.new(2, 40, groesse) },
	} do
		block({ Name = "Grenze", Size = w[2], Position = mitteUntergrund + w[1], Transparency = 1 }, ordner)
	end
	if a.Decke then
		block({ Name = "Decke", Size = Vector3.new(groesse, 4, groesse), Position = mitteUntergrund + Vector3.new(0, 34, 0), Color = Color3.fromRGB(40, 36, 44), Material = Enum.Material.Rock }, ordner)
	end

	-- Den Weg erzeugen: Knotenpunkte mit leichten Kurven
	local punkte = { o + Vector3.new(0, 0, 250) }
	local winkel = 0
	for _ = 1, ABSCHNITTE do
		winkel = math.clamp(winkel + math.rad(z:NextNumber(-38, 38)), math.rad(-55), math.rad(55))
		local letzter = punkte[#punkte]
		local richtung = Vector3.new(math.sin(winkel), 0, -math.cos(winkel))
		local neu = letzter + richtung * ABSCHNITT_LAENGE
		if math.abs(neu.X - o.X) > 220 then
			winkel = -winkel * 0.5
			richtung = Vector3.new(math.sin(winkel), 0, -math.cos(winkel))
			neu = letzter + richtung * ABSCHNITT_LAENGE
		end
		table.insert(punkte, neu)
	end
	local letzteRichtung = (punkte[#punkte] - punkte[#punkte - 1]).Unit
	local arenaMitte = punkte[#punkte] + letzteRichtung * (ARENA_RADIUS + 6)

	-- Wegstücke (etwas heller als der Untergrund) und runde Stücke an den Knicken
	local function wegStueck(von, bis)
		local laenge = (bis - von).Magnitude
		block({
			Name = "Weg",
			Size = Vector3.new(WEG_BREITE, 0.4, laenge + 4),
			CFrame = CFrame.lookAt((von + bis) / 2, bis) + Vector3.new(0, 0.2, 0),
			Color = a.Weg,
			Material = a.WegMaterial,
		}, ordner)
	end
	for i = 1, #punkte - 1 do
		wegStueck(punkte[i], punkte[i + 1])
		block({
			Name = "WegKnick", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, WEG_BREITE, WEG_BREITE),
			CFrame = CFrame.new(punkte[i + 1] + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = a.Weg, Material = a.WegMaterial,
		}, ordner)
	end
	wegStueck(punkte[#punkte], arenaMitte - letzteRichtung * ARENA_RADIUS)

	-- Ränder: Felsen und Deko links und rechts des Weges (bilden Wände)
	local dekoOrdner = Instance.new("Folder")
	dekoOrdner.Name = "Deko"
	dekoOrdner.Parent = ordner
	local function istZuNahAmWeg(p)
		-- Nicht auf dem Weg selbst bauen (Abstand zu allen Wegstücken prüfen)
		for i = 1, #punkte - 1 do
			local s, e = punkte[i], punkte[i + 1]
			local d = e - s
			local t = math.clamp((p - s):Dot(d) / d:Dot(d), 0, 1)
			if (p - (s + d * t)).Magnitude < WEG_BREITE / 2 + 1 then
				return true
			end
		end
		return (p - arenaMitte).Magnitude < ARENA_RADIUS + 2
	end
	for i = 1, #punkte - 1 do
		local s, e = punkte[i], punkte[i + 1]
		local richtung = (e - s).Unit
		local seite = Vector3.new(-richtung.Z, 0, richtung.X)
		local schritte = math.floor((e - s).Magnitude / 5)
		for k = 0, schritte do
			for _, vorzeichen in { -1, 1 } do
				local p = s + richtung * (k * 5) + seite * vorzeichen * (WEG_BREITE / 2 + z:NextNumber(3, 7))
				if not istZuNahAmWeg(p) then
					Deko.Fels(dekoOrdner, p, z, if a.Decke then Color3.fromRGB(70, 66, 78) else nil)
					-- Weiter außen: die Deko des Gebiets
					local p2 = p + seite * vorzeichen * z:NextNumber(5, 12)
					if z:NextNumber() < 0.55 and not istZuNahAmWeg(p2) then
						local art = a.Deko[z:NextInteger(1, #a.Deko)]
						if art ~= "Lavariss" and Deko[art] then
							Deko[art](dekoOrdner, p2, z)
						end
					end
				end
			end
			-- Kleinkram auf dem Weg
			local mitteWeg = s + richtung * (k * 5) + seite * z:NextNumber(-WEG_BREITE / 2 + 3, WEG_BREITE / 2 - 3)
			local w = z:NextNumber()
			if w < 0.12 then
				knochen(dekoOrdner, mitteWeg, z)
			elseif w < 0.18 and table.find(a.Deko, "Lavariss") then
				Deko.Lavariss(dekoOrdner, mitteWeg, z)
			elseif w < 0.22 then
				Deko.Kerze(dekoOrdner, mitteWeg + Vector3.new(0, 0.4, 0))
			end
		end
	end
	-- Fackeln in der Höhle, damit man etwas sieht
	if a.Decke then
		for i = 1, #punkte do
			local fackel = block({ Name = "Fackel", Size = Vector3.new(1, 1, 1), Position = punkte[i] + Vector3.new(WEG_BREITE / 2 - 1, 9, 0), Color = Color3.fromRGB(255, 140, 40), Material = Enum.Material.Neon, CanCollide = false }, dekoOrdner)
			Bauhelfer.feuer(fackel, 2.5)
		end
	end

	-- Schwebende Teilchen (Staub, Glut, Irrlichter) über dem ganzen Gebiet
	local himmel = block({
		Name = "Teilchenquelle", Size = Vector3.new(400, 1, 500), Position = o + Vector3.new(0, 22, 80),
		Transparency = 1, CanCollide = false, CanTouch = false, CanQuery = false,
	}, ordner)
	local teilchen = Instance.new("ParticleEmitter")
	teilchen.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	teilchen.Color = ColorSequence.new(a.Teilchen)
	teilchen.LightEmission = 0.8
	teilchen.Size = NumberSequence.new(0.18)
	teilchen.Lifetime = NumberRange.new(8, 12)
	teilchen.Rate = 120
	teilchen.Speed = NumberRange.new(0.5, 1.5)
	teilchen.SpreadAngle = Vector2.new(180, 180)
	teilchen.EmissionDirection = Enum.NormalId.Bottom
	teilchen.Parent = himmel

	-- KONTROLLPUNKTE (bei Knoten 3 und 6): ein Runenstein am Wegrand
	local kontrollpunkte = {}
	for _, index in { 3, 6 } do
		local p = punkte[index]
		local richtung = (punkte[index + 1] - p).Unit
		local seite = Vector3.new(-richtung.Z, 0, richtung.X)
		local pos = p + seite * (WEG_BREITE / 2 - 3)
		local stein = block({ Name = "Kontrollpunkt", Size = Vector3.new(2, 6, 2), Position = pos + Vector3.new(0, 3, 0), Color = Color3.fromRGB(70, 66, 64), Material = Enum.Material.Slate }, ordner)
		local rune = block({ Name = "Rune", Size = Vector3.new(0.3, 2.5, 1), CFrame = stein.CFrame * CFrame.new(-1.05, 0.5, 0), Color = Color3.fromRGB(80, 80, 90), Material = Enum.Material.Neon, CanCollide = false }, ordner)
		local zone = block({ Name = "KontrollZone", Size = Vector3.new(14, 6, 14), Position = pos + Vector3.new(0, 3, 0), Transparency = 1, CanCollide = false, CanQuery = false }, ordner)
		table.insert(kontrollpunkte, { zone = zone, rune = rune, position = p + Vector3.new(0, 3, 0) })
	end

	-- LAGERPLÄTZE der Gegner: gleichmäßig auf dem Weg verteilt (nicht ganz am Anfang)
	local lager = {}
	local gesamt = 0
	local laengen = {}
	for i = 1, #punkte - 1 do
		laengen[i] = (punkte[i + 1] - punkte[i]).Magnitude
		gesamt += laengen[i]
	end
	for k = 1, L.Packs do
		local strecke = 40 + (gesamt - 60) * (k - 0.5) / L.Packs
		local i = 1
		while strecke > laengen[i] and i < #laengen do
			strecke -= laengen[i]
			i += 1
		end
		local s, e = punkte[i], punkte[i + 1]
		local richtung = (e - s).Unit
		local seite = Vector3.new(-richtung.Z, 0, richtung.X)
		local pos = s + richtung * math.min(strecke, laengen[i]) + seite * z:NextNumber(-7, 7) + Vector3.new(0, 0.4, 0)
		table.insert(lager, pos)
	end

	-- BOSS-ARENA: runder Platz, Säulen, Mauerring mit Eingang, Nebeltor
	local arenaBoden = arenaMitte + Vector3.new(0, 0.45, 0)
	block({
		Name = "ArenaBoden", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, ARENA_RADIUS * 2, ARENA_RADIUS * 2),
		CFrame = CFrame.new(arenaMitte + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = a.Weg:Lerp(Color3.new(0, 0, 0), 0.2), Material = Enum.Material.Cobblestone,
	}, ordner)
	local eingangRichtung = -letzteRichtung
	local tor = {}
	local mauerTeile = 32
	for i = 1, mauerTeile do
		local w = i / mauerTeile * math.pi * 2
		local richtung = Vector3.new(math.cos(w), 0, math.sin(w))
		local pos = arenaMitte + richtung * (ARENA_RADIUS + 1)
		local cf = CFrame.lookAt(pos, arenaMitte) + Vector3.new(0, 5, 0)
		local breite = 2 * math.pi * (ARENA_RADIUS + 1) / mauerTeile + 0.6
		if richtung:Dot(eingangRichtung) > 0.93 then
			-- Eingang: hier entsteht später das Nebeltor
			table.insert(tor, block({ Name = "Nebeltor", Size = Vector3.new(breite, 10, 1.5), CFrame = cf, Color = Color3.fromRGB(190, 190, 210), Material = Enum.Material.ForceField, Transparency = 1, CanCollide = false }, ordner))
		else
			block({ Name = "ArenaMauer", Size = Vector3.new(breite, 10, 2.5), CFrame = cf, Color = Color3.fromRGB(60, 56, 54):Lerp(a.Boden, 0.3), Material = Enum.Material.Rock }, ordner)
			if i % 4 == 0 then
				local saeule = block({ Name = "Saeule", Size = Vector3.new(3, 16, 3), CFrame = cf + Vector3.new(0, 3, 0) - richtung * 1.5, Color = Color3.fromRGB(70, 66, 64), Material = Enum.Material.Slate }, ordner)
				Bauhelfer.feuer(block({ Name = "Feuer", Size = Vector3.new(1.5, 1.5, 1.5), CFrame = saeule.CFrame * CFrame.new(0, 8.8, 0), Color = Color3.fromRGB(40, 35, 35), Material = Enum.Material.CorrodedMetal }, ordner), 3)
			end
		end
	end
	local arenaZone = block({ Name = "ArenaZone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(12, (ARENA_RADIUS - 6) * 2, (ARENA_RADIUS - 6) * 2), CFrame = CFrame.new(arenaMitte + Vector3.new(0, 6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1, CanCollide = false, CanQuery = false }, ordner)

	return {
		ordner = ordner,
		start = punkte[1] + Vector3.new(0, 3.5, 0),
		startRichtung = (punkte[2] - punkte[1]).Unit,
		punkte = punkte,
		lager = lager,
		kontrollpunkte = kontrollpunkte,
		arena = { mitte = arenaBoden, radius = ARENA_RADIUS, zone = arenaZone, tor = tor, eingang = eingangRichtung },
	}
end

return GebietBau
