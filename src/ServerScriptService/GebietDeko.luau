-- GebietDeko.luau (ModuleScript)
-- Mehr Leben in den Gebieten: zusätzliche Deko-Stücke, WAHRZEICHEN (große Bauwerke zum Orientieren)
-- und MONSTERLAGER (Lagerfeuer, Kisten, Fässer … dort, wo eine Monstergruppe wohnt).
--
-- Alles ist aus einfachen Teilen gebaut (eigene Entwürfe). Liegt in ServerStorage > Modelle > Deko
-- ein echtes 3D-Modell mit gleichem Namen (z. B. "Fass"), stellt GebietBau.luau das Modell auf
-- statt der Bausteine (siehe MODELL_HOEHE dort und ModellListe.luau).
--
-- Jede Funktion bekommt: ordner (wohin), pos (Bodenpunkt), z (Zufallsgenerator), stil (Farben des Gebiets).

local Bauhelfer = require(script.Parent.Bauhelfer)
local Modelle = require(script.Parent.Modelle)
local block = Bauhelfer.block

local GebietDeko = {}

-- Kleine Helfer ------------------------------------------------------
local HOLZ = Color3.fromRGB(66, 50, 36)
local HOLZ_DUNKEL = Color3.fromRGB(44, 34, 26)
local EISEN = Color3.fromRGB(52, 50, 50)

local function drehung(z)
	return CFrame.Angles(0, z:NextNumber(0, math.pi * 2), 0)
end

local function licht(teil, farbe, reichweite, helligkeit)
	local l = Instance.new("PointLight")
	l.Color = farbe
	l.Range = reichweite
	l.Brightness = helligkeit
	l.Shadows = false -- Schatten kosten viel Leistung, die Lagerfeuer brauchen keine
	l.Parent = teil
	l:AddTag("Flackern")
	return l
end

local function feuer(teil, groesse)
	local f = Instance.new("Fire")
	f.Size = groesse
	f.Heat = groesse * 1.5
	f.Color = Color3.fromRGB(255, 120, 30)
	f.SecondaryColor = Color3.fromRGB(255, 200, 80)
	f.Parent = teil
end

-- Ein Teil, das nur aussieht (man läuft hindurch, Kamera und Treffer ignorieren es)
local function nurDeko(eigenschaften, ordner)
	eigenschaften.CanCollide = false
	eigenschaften.CanQuery = false
	return block(eigenschaften, ordner)
end

---------------------------------------------------------------------
-- DEKO-STÜCKE (klein bis mittel)
---------------------------------------------------------------------
local S = {}
GebietDeko.Stuecke = S

function S.Heuballen(ordner, pos, z)
	local cf = CFrame.new(pos) * drehung(z)
	for i = 0, z:NextInteger(0, 1) do
		block({ Name = "Heuballen", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 3.2, 3.2),
			CFrame = cf * CFrame.new(i * 3.4, 1.5, 0), Color = Color3.fromRGB(150, 128, 70):Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.25)),
			Material = Enum.Material.Grass }, ordner)
	end
end

function S.Vogelscheuche(ordner, pos, z)
	local cf = CFrame.new(pos) * drehung(z) * CFrame.Angles(0, 0, z:NextNumber(-0.12, 0.12))
	block({ Name = "Pfahl", Size = Vector3.new(0.5, 7, 0.5), CFrame = cf * CFrame.new(0, 3.5, 0), Color = HOLZ, Material = Enum.Material.Wood }, ordner)
	nurDeko({ Name = "Querholz", Size = Vector3.new(5, 0.4, 0.4), CFrame = cf * CFrame.new(0, 5.4, 0), Color = HOLZ, Material = Enum.Material.Wood }, ordner)
	nurDeko({ Name = "Lumpen", Size = Vector3.new(3, 2.6, 0.8), CFrame = cf * CFrame.new(0, 4.6, 0), Color = Color3.fromRGB(85, 70, 55), Material = Enum.Material.Fabric }, ordner)
	nurDeko({ Name = "Sackkopf", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = cf * CFrame.new(0, 6.6, 0), Color = Color3.fromRGB(150, 130, 95), Material = Enum.Material.Fabric }, ordner)
	nurDeko({ Name = "Hut", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.6, 2.6), CFrame = cf * CFrame.new(0, 7.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = HOLZ_DUNKEL, Material = Enum.Material.Fabric }, ordner)
end

function S.Fass(ordner, pos, z)
	local anzahl = z:NextInteger(1, 3)
	for i = 1, anzahl do
		-- Fässer im Kreis nebeneinander, nicht ineinander (sonst flackern die Deckel)
		local w = z:NextNumber(0, math.pi * 2)
		local p = pos + Vector3.new(math.cos(w), 0, math.sin(w)) * (if i == 1 then 0 else 2.6)
		local liegend = z:NextNumber() < 0.25
		local cf = if liegend then CFrame.new(p + Vector3.new(0, 1.1, 0)) * drehung(z)
			else CFrame.new(p + Vector3.new(0, 1.5, 0)) * drehung(z) * CFrame.Angles(0, 0, math.rad(90))
		local fass = block({ Name = "Fass", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.2, 2.2), CFrame = cf, Color = HOLZ, Material = Enum.Material.WoodPlanks }, ordner)
		for _, x in { -0.9, 0.9 } do
			nurDeko({ Name = "Reif", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2.35, 2.35), CFrame = fass.CFrame * CFrame.new(x, 0, 0), Color = EISEN, Material = Enum.Material.CorrodedMetal }, ordner)
		end
		if i >= 2 then
			break
		end
	end
end

function S.Kiste(ordner, pos, z)
	local cf = CFrame.new(pos) * drehung(z)
	local g = z:NextNumber(2, 3)
	block({ Name = "Kiste", Size = Vector3.new(g, g, g), CFrame = cf * CFrame.new(0, g / 2, 0), Color = HOLZ:Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.3)), Material = Enum.Material.WoodPlanks }, ordner)
	if z:NextNumber() < 0.5 then
		local k = g * 0.7
		block({ Name = "Kiste", Size = Vector3.new(k, k, k), CFrame = cf * CFrame.new(0.2, g + k / 2, 0.1) * CFrame.Angles(0, 0.5, 0), Color = HOLZ, Material = Enum.Material.WoodPlanks }, ordner)
	end
end

function S.Busch(ordner, pos, z, stil)
	local gruen = (stil and stil.pflanze) or Color3.fromRGB(70, 78, 48)
	for _ = 1, z:NextInteger(2, 4) do
		local g = z:NextNumber(1.8, 3.4)
		nurDeko({ Name = "Busch", Shape = Enum.PartType.Ball, Size = Vector3.new(g, g * 0.8, g),
			Position = pos + Vector3.new(z:NextNumber(-1.5, 1.5), g * 0.3, z:NextNumber(-1.5, 1.5)),
			Color = gruen:Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.35)), Material = Enum.Material.Grass }, ordner)
	end
end

function S.Pilz(ordner, pos, z, stil)
	local leuchten = stil and stil.hoehle
	for _ = 1, z:NextInteger(2, 5) do
		local h = z:NextNumber(0.6, 2.4)
		local p = pos + Vector3.new(z:NextNumber(-2, 2), 0, z:NextNumber(-2, 2))
		nurDeko({ Name = "Pilzstiel", Size = Vector3.new(0.35, h, 0.35), Position = p + Vector3.new(0, h / 2, 0), Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.SmoothPlastic }, ordner)
		local hut = nurDeko({ Name = "Pilzhut", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, h * 0.9 + 0.4, h * 0.9 + 0.4),
			CFrame = CFrame.new(p + Vector3.new(0, h, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = if leuchten then Color3.fromRGB(80, 200, 220) else Color3.fromRGB(120, 60, 45),
			Material = if leuchten then Enum.Material.Neon else Enum.Material.SmoothPlastic }, ordner)
		if leuchten and z:NextNumber() < 0.3 then
			licht(hut, Color3.fromRGB(80, 200, 220), 10, 0.8)
		end
	end
end

function S.Baumstumpf(ordner, pos, z)
	local h = z:NextNumber(1, 2.5)
	block({ Name = "Baumstumpf", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 2.6, 2.6),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = HOLZ_DUNKEL, Material = Enum.Material.Wood }, ordner)
	nurDeko({ Name = "Wurzel", Size = Vector3.new(0.5, 0.5, 2.6), CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * drehung(z) * CFrame.new(0, 0, 1.6), Color = HOLZ_DUNKEL, Material = Enum.Material.Wood }, ordner)
end

function S.Stuetzbalken(ordner, pos, z)
	-- Grubenstütze: zwei Pfosten und ein Querbalken (in der Höhle an den Wegen)
	local cf = CFrame.new(pos) * drehung(z)
	for _, x in { -4, 4 } do
		block({ Name = "Stuetze", Size = Vector3.new(0.9, 9, 0.9), CFrame = cf * CFrame.new(x, 4.5, 0) * CFrame.Angles(0, 0, z:NextNumber(-0.05, 0.05)), Color = HOLZ, Material = Enum.Material.Wood }, ordner)
	end
	block({ Name = "Querbalken", Size = Vector3.new(10, 1, 1.25), CFrame = cf * CFrame.new(0, 9.2, 0) * CFrame.Angles(0, 0, z:NextNumber(-0.06, 0.06)), Color = HOLZ, Material = Enum.Material.Wood }, ordner)
end

function S.Lore(ordner, pos, z)
	local cf = CFrame.new(pos) * drehung(z) * CFrame.Angles(0, 0, math.rad(z:NextNumber(-8, 8)))
	block({ Name = "Lore", Size = Vector3.new(3, 2, 4.5), CFrame = cf * CFrame.new(0, 1.8, 0), Color = EISEN, Material = Enum.Material.CorrodedMetal }, ordner)
	nurDeko({ Name = "Erz", Size = Vector3.new(2.4, 0.6, 3.8), CFrame = cf * CFrame.new(0, 2.9, 0), Color = Color3.fromRGB(70, 90, 110), Material = Enum.Material.Slate }, ordner)
	for _, x in { -1.6, 1.6 } do
		for _, zz in { -1.4, 1.4 } do
			nurDeko({ Name = "Rad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.3, 1.3), CFrame = cf * CFrame.new(x, 0.65, zz), Color = HOLZ_DUNKEL, Material = Enum.Material.Metal }, ordner)
		end
	end
end

function S.Netz(ordner, pos, z)
	-- Spinnennetz-Fäden zwischen Boden und Wand (nur Deko)
	for _ = 1, z:NextInteger(3, 5) do
		local l = z:NextNumber(4, 9)
		nurDeko({ Name = "Netzfaden", Size = Vector3.new(0.08, l, 0.08), Transparency = 0.35,
			CFrame = CFrame.new(pos + Vector3.new(0, l * 0.4, 0)) * CFrame.Angles(z:NextNumber(-0.9, 0.9), z:NextNumber(0, 6.28), z:NextNumber(-0.9, 0.9)),
			Color = Color3.fromRGB(220, 220, 225), Material = Enum.Material.SmoothPlastic }, ordner)
	end
	S.Knochenhaufen(ordner, pos, z)
end

function S.Kette(ordner, pos, z)
	-- Hängende Ketten an einem Galgenbalken
	local cf = CFrame.new(pos) * drehung(z)
	block({ Name = "Kettenpfahl", Size = Vector3.new(0.9, 10, 0.9), CFrame = cf * CFrame.new(0, 5, 0), Color = EISEN, Material = Enum.Material.CorrodedMetal }, ordner)
	nurDeko({ Name = "Kettenarm", Size = Vector3.new(4, 0.6, 0.6), CFrame = cf * CFrame.new(1.8, 9.6, 0), Color = EISEN, Material = Enum.Material.CorrodedMetal }, ordner)
	for i = 1, 6 do
		nurDeko({ Name = "Kettenglied", Size = Vector3.new(0.25, 0.7, 0.45), CFrame = cf * CFrame.new(3.4, 9.6 - i * 0.65, 0) * CFrame.Angles(0, if i % 2 == 0 then math.rad(90) else 0, 0), Color = EISEN, Material = Enum.Material.Metal }, ordner)
	end
end

function S.Banner(ordner, pos, z, stil)
	local cf = CFrame.new(pos) * drehung(z)
	local farbe = (stil and stil.banner) or Color3.fromRGB(110, 22, 20)
	block({ Name = "Bannerstange", Size = Vector3.new(0.5, 11, 0.5), CFrame = cf * CFrame.new(0, 5.5, 0), Color = EISEN, Material = Enum.Material.CorrodedMetal }, ordner)
	nurDeko({ Name = "Bannerquer", Size = Vector3.new(3.2, 0.3, 0.3), CFrame = cf * CFrame.new(0, 10.75, 0.2), Color = EISEN, Material = Enum.Material.Metal }, ordner)
	-- Banner und Zeichen sind gleich gekippt; das Zeichen liegt 0.13 Studs davor (sonst flackert es im Stoff)
	local tuch = cf * CFrame.new(0, 7.5, 0.4) * CFrame.Angles(math.rad(z:NextNumber(-4, 4)), 0, 0)
	nurDeko({ Name = "Banner", Size = Vector3.new(2.8, 6, 0.12), CFrame = tuch, Color = farbe, Material = Enum.Material.Fabric }, ordner)
	nurDeko({ Name = "Bannerzeichen", Size = Vector3.new(1.2, 1.2, 0.14), CFrame = tuch * CFrame.new(0, 0.8, 0.13) * CFrame.Angles(0, 0, math.rad(45)), Color = Color3.fromRGB(30, 26, 24), Material = Enum.Material.Fabric }, ordner)
end

function S.Ambos(ordner, pos, z)
	local cf = CFrame.new(pos) * drehung(z)
	block({ Name = "Amboskloetz", Size = Vector3.new(1.8, 2, 1.8), CFrame = cf * CFrame.new(0, 1, 0), Color = HOLZ_DUNKEL, Material = Enum.Material.Wood }, ordner)
	block({ Name = "Ambos", Size = Vector3.new(3, 1, 1.4), CFrame = cf * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(40, 38, 40), Material = Enum.Material.Metal }, ordner)
	nurDeko({ Name = "Ambosspitze", Size = Vector3.new(1.2, 0.7, 0.9), CFrame = cf * CFrame.new(1.9, 2.5, 0), Color = Color3.fromRGB(40, 38, 40), Material = Enum.Material.Metal }, ordner)
end

function S.Knochenhaufen(ordner, pos, z)
	local knochen = Color3.fromRGB(205, 192, 162)
	for _ = 1, z:NextInteger(5, 9) do
		nurDeko({ Name = "Knochen", Size = Vector3.new(0.3, 0.3, z:NextNumber(1, 2.2)),
			CFrame = CFrame.new(pos + Vector3.new(z:NextNumber(-1.4, 1.4), z:NextNumber(0.2, 0.8), z:NextNumber(-1.4, 1.4))) * CFrame.Angles(z:NextNumber(-0.6, 0.6), z:NextNumber(0, 6.28), z:NextNumber(-0.6, 0.6)),
			Color = knochen, Material = Enum.Material.SmoothPlastic }, ordner)
	end
	nurDeko({ Name = "Schaedel", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Position = pos + Vector3.new(0, 1, 0), Color = knochen, Material = Enum.Material.SmoothPlastic }, ordner)
end

---------------------------------------------------------------------
-- WAHRZEICHEN: große Bauwerke, die man von weitem sieht (je Gebiet eigene Auswahl)
-- groesse = ungefährer Radius, damit GebietBau weiß, wie viel Platz es braucht.
---------------------------------------------------------------------
local W = {}
GebietDeko.Wahrzeichen = W

-- Mauerstück mit unregelmäßiger Oberkante (aus 3–5 Steinblöcken)
local function mauer(ordner, cf, laenge, hoehe, stil, z)
	local stuecke = math.max(2, math.floor(laenge / 3))
	for i = 0, stuecke - 1 do
		local h = hoehe * z:NextNumber(0.35, 1)
		local x = -laenge / 2 + (i + 0.5) * laenge / stuecke
		-- Nachbarsteine überlappen sich: jeder zweite ist dicker, sonst flackern die Vorderseiten
		block({ Name = "Mauer", Size = Vector3.new(laenge / stuecke + 0.1, h, if i % 2 == 0 then 2.2 else 2.4),
			CFrame = cf * CFrame.new(x, h / 2, 0), Color = stil.wand:Lerp(Color3.new(0, 0, 0), z:NextNumber(0, 0.25)),
			Material = stil.wandMaterial }, ordner)
	end
end

function W.Ruine(ordner, pos, z, stil)
	-- Eckstück eines eingestürzten Hauses: zwei Mauern, ein schiefer Balken, Schutt
	local cf = CFrame.new(pos) * drehung(z)
	mauer(ordner, cf * CFrame.new(0, 0, -5), 12, 10, stil, z)
	mauer(ordner, cf * CFrame.new(-6, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 10, 8, stil, z)
	block({ Name = "Dachbalken", Size = Vector3.new(0.9, 0.9, 13), CFrame = cf * CFrame.new(-1, 5, -1) * CFrame.Angles(math.rad(-28), 0.3, 0), Color = HOLZ_DUNKEL, Material = Enum.Material.Wood }, ordner)
	for _ = 1, 6 do
		local g = z:NextNumber(1, 2.4)
		block({ Name = "Schutt", Size = Vector3.new(g, g * 0.7, g), CFrame = cf * CFrame.new(z:NextNumber(-5, 4), g * 0.3, z:NextNumber(-4, 4)) * drehung(z),
			Color = stil.wand:Lerp(Color3.new(0, 0, 0), 0.2), Material = stil.wandMaterial }, ordner)
	end
	return 9
end

function W.Bogen(ordner, pos, z, stil)
	-- Alter Torbogen: zwei Pfeiler und ein Sturz, einer der Pfeiler halb eingestürzt
	local cf = CFrame.new(pos) * drehung(z)
	local farbe = stil.wand:Lerp(Color3.new(1, 1, 1), 0.05)
	block({ Name = "Pfeiler", Size = Vector3.new(3, 14, 3), CFrame = cf * CFrame.new(-6, 7, 0), Color = farbe, Material = stil.wandMaterial }, ordner)
	block({ Name = "Pfeiler", Size = Vector3.new(3, 9, 3), CFrame = cf * CFrame.new(6, 4.5, 0) * CFrame.Angles(0, 0, 0.05), Color = farbe, Material = stil.wandMaterial }, ordner)
	block({ Name = "Sturz", Size = Vector3.new(10, 2, 3.2), CFrame = cf * CFrame.new(-2.2, 13.2, 0) * CFrame.Angles(0, 0, math.rad(-12)), Color = farbe, Material = stil.wandMaterial }, ordner)
	block({ Name = "Bruchstueck", Size = Vector3.new(4, 2, 3), CFrame = cf * CFrame.new(7, 1, 3) * CFrame.Angles(0.3, 0.6, 0.2), Color = farbe, Material = stil.wandMaterial }, ordner)
	return 8
end

function W.Muehle(ordner, pos, z, stil)
	-- Verfallene Windmühle: runder Steinturm, Holzdach, zwei gebrochene Flügel
	local cf = CFrame.new(pos) * drehung(z)
	block({ Name = "Muehlenturm", Shape = Enum.PartType.Cylinder, Size = Vector3.new(18, 10, 10), CFrame = cf * CFrame.new(0, 9, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = stil.wand, Material = stil.wandMaterial }, ordner)
	block({ Name = "Muehlendach", Size = Vector3.new(9, 5, 9), CFrame = cf * CFrame.new(0, 20, 0) * CFrame.Angles(0, math.rad(45), 0), Color = HOLZ_DUNKEL, Material = Enum.Material.WoodPlanks }, ordner)
	block({ Name = "Dachspitze", Size = Vector3.new(5, 3, 5), CFrame = cf * CFrame.new(0, 23.5, 0) * CFrame.Angles(0, math.rad(45), 0), Color = HOLZ_DUNKEL, Material = Enum.Material.WoodPlanks }, ordner)
	local nabe = cf * CFrame.new(0, 17, -5.6)
	block({ Name = "Nabe", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = nabe, Color = HOLZ, Material = Enum.Material.Wood }, ordner)
	for i, winkel in { 20, 110, 200 } do
		local l = if i == 3 then 6 else 12 -- ein Flügel ist abgebrochen
		local fluegel = nabe * CFrame.Angles(0, 0, math.rad(winkel)) * CFrame.new(0, l / 2, -0.3 - i * 0.1) -- jeder Flügel etwas weiter vorn
		nurDeko({ Name = "Fluegel", Size = Vector3.new(0.6, l, 0.4), CFrame = fluegel, Color = HOLZ, Material = Enum.Material.Wood }, ordner)
		nurDeko({ Name = "Fluegeltuch", Size = Vector3.new(2.6, l * 0.75, 0.1), CFrame = fluegel * CFrame.new(1.5, l * 0.1, 0), Color = Color3.fromRGB(150, 140, 115), Material = Enum.Material.Fabric, Transparency = 0.1 }, ordner)
	end
	block({ Name = "Tuer", Size = Vector3.new(3, 5, 0.4), CFrame = cf * CFrame.new(0, 2.5, 5), Color = HOLZ_DUNKEL, Material = Enum.Material.WoodPlanks }, ordner)
	return 8
end

function W.Gruft(ordner, pos, z, stil)
	-- Grabkapelle: Steinhaus mit Giebel, dunkler Eingang, Kerzen davor
	local cf = CFrame.new(pos) * drehung(z)
	block({ Name = "Gruft", Size = Vector3.new(10, 8, 9), CFrame = cf * CFrame.new(0, 4, 0), Color = stil.wand, Material = stil.wandMaterial }, ordner)
	block({ Name = "Giebel", Size = Vector3.new(7.6, 7.6, 9.6), CFrame = cf * CFrame.new(0, 8, 0) * CFrame.Angles(0, 0, math.rad(45)), Color = stil.wand:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Slate }, ordner)
	nurDeko({ Name = "Eingang", Size = Vector3.new(3.4, 5, 0.3), CFrame = cf * CFrame.new(0, 2.5, 4.55), Color = Color3.fromRGB(10, 10, 12), Material = Enum.Material.SmoothPlastic }, ordner)
	for _, x in { -2.4, 2.4 } do
		local kerze = nurDeko({ Name = "Kerze", Size = Vector3.new(0.4, 1, 0.4), CFrame = cf * CFrame.new(x, 0.5, 5.6), Color = Color3.fromRGB(220, 210, 180), Material = Enum.Material.SmoothPlastic }, ordner)
		local flamme = nurDeko({ Name = "Flamme", Size = Vector3.new(0.22, 0.4, 0.22), CFrame = kerze.CFrame * CFrame.new(0, 0.7, 0), Color = Color3.fromRGB(255, 180, 80), Material = Enum.Material.Neon }, ordner)
		licht(flamme, Color3.fromRGB(255, 170, 90), 12, 1.2)
	end
	nurDeko({ Name = "Kreuz", Size = Vector3.new(0.6, 3, 0.6), CFrame = cf * CFrame.new(0, 14, 0), Color = Color3.fromRGB(60, 58, 55), Material = Enum.Material.Metal }, ordner)
	nurDeko({ Name = "Kreuzquer", Size = Vector3.new(2, 0.6, 0.6), CFrame = cf * CFrame.new(0, 14.6, 0), Color = Color3.fromRGB(60, 58, 55), Material = Enum.Material.Metal }, ordner)
	return 8
end

function W.Kristallherz(ordner, pos, z)
	-- Riesige leuchtende Kristallgruppe in der Höhle: weithin sichtbarer Orientierungspunkt
	local farbe = Color3.fromRGB(110, 210, 255)
	local mitte
	for i = 1, 7 do
		local h = if i == 1 then 16 else z:NextNumber(5, 11)
		local p = pos + (if i == 1 then Vector3.zero else Vector3.new(z:NextNumber(-4, 4), 0, z:NextNumber(-4, 4)))
		local teil = block({ Name = "Riesenkristall", Size = Vector3.new(h * 0.25, h, h * 0.25),
			CFrame = CFrame.new(p + Vector3.new(0, h * 0.4, 0)) * CFrame.Angles(z:NextNumber(-0.35, 0.35), z:NextNumber(0, 6.28), z:NextNumber(-0.35, 0.35)),
			Color = farbe:Lerp(Color3.new(1, 1, 1), z:NextNumber(0, 0.3)), Material = Enum.Material.Neon, Transparency = 0.15 }, ordner)
		if i == 1 then
			mitte = teil
		end
	end
	licht(mitte, farbe, 50, 2.2)
	return 6
end

function W.Stollen(ordner, pos, z, stil)
	-- Verlassener Grubeneingang: Holzrahmen vor der Felswand, Lore auf Schienen, Laterne
	local cf = CFrame.new(pos) * drehung(z)
	S.Stuetzbalken(ordner, pos, z)
	for i = -3, 3 do
		nurDeko({ Name = "Schwelle", Size = Vector3.new(4, 0.5, 0.8), CFrame = cf * CFrame.new(0, 0.3, i * 2.2 + 6), Color = HOLZ_DUNKEL, Material = Enum.Material.Wood }, ordner)
	end
	for _, x in { -1.4, 1.4 } do
		nurDeko({ Name = "Schiene", Size = Vector3.new(0.25, 0.3, 16), CFrame = cf * CFrame.new(x, 0.65, 6), Color = EISEN, Material = Enum.Material.Metal }, ordner)
	end
	S.Lore(ordner, (cf * CFrame.new(0, 0, 9)).Position, z)
	local laterne = nurDeko({ Name = "Grubenlampe", Size = Vector3.new(0.8, 1, 0.8), CFrame = cf * CFrame.new(-4, 8, 0.8), Color = Color3.fromRGB(255, 190, 100), Material = Enum.Material.Neon }, ordner)
	licht(laterne, Color3.fromRGB(255, 180, 100), 22, 1.4)
	S.Kiste(ordner, (cf * CFrame.new(5, 0, 4)).Position, z)
	return 9
end

function W.Esse(ordner, pos, z, stil)
	-- Kriegsschmiede: Steinesse mit Glut, Schornstein, Amboss und Waffengestell
	local cf = CFrame.new(pos) * drehung(z)
	block({ Name = "Esse", Size = Vector3.new(8, 4, 6), CFrame = cf * CFrame.new(0, 2, 0), Color = stil.wand, Material = stil.wandMaterial }, ordner)
	block({ Name = "Schornstein", Size = Vector3.new(3.5, 14, 3.5), CFrame = cf * CFrame.new(0, 11, -1.5), Color = stil.wand:Lerp(Color3.new(0, 0, 0), 0.2), Material = stil.wandMaterial }, ordner)
	local glut = nurDeko({ Name = "Glut", Size = Vector3.new(5, 0.6, 3.5), CFrame = cf * CFrame.new(0, 4.2, 0.6), Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon }, ordner)
	feuer(glut, 5)
	licht(glut, Color3.fromRGB(255, 130, 50), 36, 2)
	S.Ambos(ordner, (cf * CFrame.new(5.5, 0, 4)).Position, z)
	-- Waffengestell
	block({ Name = "Gestell", Size = Vector3.new(6, 0.5, 0.5), CFrame = cf * CFrame.new(-6, 3.5, 3), Color = HOLZ_DUNKEL, Material = Enum.Material.Wood }, ordner)
	for i = -2, 2 do
		nurDeko({ Name = "Klinge", Size = Vector3.new(0.2, 4.5, 0.6), CFrame = cf * CFrame.new(-6 + i * 1.1, 2.3, 3.3) * CFrame.Angles(0, 0, math.rad(z:NextNumber(-6, 6))), Color = Color3.fromRGB(120, 115, 110), Material = Enum.Material.Metal }, ordner)
	end
	return 8
end

---------------------------------------------------------------------
-- MONSTERLAGER: Lagerfeuer in der Mitte, Gegenstände außen herum (nach Thema des Gebiets)
---------------------------------------------------------------------
local LAGER_DINGE = {
	Bauern = { "Heuballen", "Fass", "Kiste", "Karren" },
	Gruft = { "Grabstein", "Knochenhaufen", "Kiste", "Schaedelpfahl" },
	Mine = { "Lore", "Kiste", "Fass", "Stuetzbalken" },
	Kriegslager = { "Banner", "Ambos", "Kette", "Fass" },
}

-- deko = die Deko-Tabelle aus GebietBau (dort sind auch Karren, Grabstein … und die Modell-Weiche)
function GebietDeko.lager(ordner, pos, z, thema, deko, stil)
	-- Lagerfeuer: Steinring, Holzscheite, Feuer und warmes Licht
	for i = 1, 8 do
		local w = i / 8 * math.pi * 2
		block({ Name = "Feuerstein", Size = Vector3.new(1, 0.7, 1), CFrame = CFrame.new(pos + Vector3.new(math.cos(w) * 2, 0.3 + (i % 2) * 0.1, math.sin(w) * 2)) * drehung(z), -- abwechselnd höher, damit sich Nachbarn nicht flackernd überschneiden
			Color = Color3.fromRGB(70, 66, 62), Material = Enum.Material.Slate, CanCollide = false }, ordner)
	end
	for i = 1, 3 do
		nurDeko({ Name = "Scheit", Size = Vector3.new(0.5, 0.5, 2.6), CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, i * 2.1, 0.3), Color = HOLZ_DUNKEL, Material = Enum.Material.Wood }, ordner)
	end
	local glut = nurDeko({ Name = "Lagerfeuer", Size = Vector3.new(1.4, 0.4, 1.4), Position = pos + Vector3.new(0, 0.6, 0), Color = Color3.fromRGB(255, 120, 40), Material = Enum.Material.Neon }, ordner)
	feuer(glut, 3.5)
	licht(glut, Color3.fromRGB(255, 150, 70), 26, 1.5)
	-- Gegenstände im Kreis um das Feuer
	local liste = LAGER_DINGE[thema] or LAGER_DINGE.Bauern
	local anzahl = z:NextInteger(3, 5)
	for i = 1, anzahl do
		local w = i / anzahl * math.pi * 2 + z:NextNumber(-0.4, 0.4)
		local p = pos + Vector3.new(math.cos(w), 0, math.sin(w)) * z:NextNumber(7, 10)
		local name = liste[z:NextInteger(1, #liste)]
		local f = deko[name]
		if f then
			f(ordner, p, z, stil)
		end
	end
	S.Knochenhaufen(ordner, pos + Vector3.new(z:NextNumber(-4, 4), 0, z:NextNumber(3, 5)), z)
end

-- Echtes Modell für ein Wahrzeichen, falls vorhanden (ModellListe.Deko), sonst aus Teilen
local WAHRZEICHEN_HOEHE = { Muehle = 24, Ruine = 10, Bogen = 14, Gruft = 14, Kristallherz = 16, Stollen = 10, Esse = 14 }
function GebietDeko.wahrzeichen(name, ordner, pos, z, stil)
	local hoehe = WAHRZEICHEN_HOEHE[name]
	if hoehe and Modelle.dekoAufstellen(name, ordner, pos, hoehe, z:NextNumber(0, math.pi * 2)) then
		return 8
	end
	local f = W[name] or W.Ruine
	return f(ordner, pos, z, stil)
end

return GebietDeko
