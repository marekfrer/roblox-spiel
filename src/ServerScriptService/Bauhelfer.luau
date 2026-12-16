-- Bauhelfer.luau (ModuleScript)
-- Kleine Werkzeuge zum Bauen von Teilen per Skript.
-- Werden von GebietBau.luau, Gebiete.server.luau und LobbyDeko.server.luau benutzt.

local Bauhelfer = {}

-- Baut einen festgeklebten Block.
-- eigenschaften = Tabelle wie { Size = ..., Position = ..., Color = ... }
-- eltern = wo der Block abgelegt wird (Ordner oder Model)
function Bauhelfer.block(eigenschaften, eltern)
	local teil = Instance.new("Part")
	teil.Anchored = true
	teil.TopSurface = Enum.SurfaceType.Smooth
	teil.BottomSurface = Enum.SurfaceType.Smooth
	for name, wert in eigenschaften do
		teil[name] = wert
	end
	teil.Parent = eltern
	return teil
end

-- Hängt ein Namensschild über ein Teil: kleines schwarzes Schild mit heller Schrift
-- in Großbuchstaben (Aussehen kommt aus UiStil.namensschild, damit alle Schilder gleich sind).
-- Das Schild heißt "Schild", der Text darin "Text".
function Bauhelfer.schild(teil, text, hoehe, farbe)
	local UiStil = require(game:GetService("ReplicatedStorage"):WaitForChild("UiStil"))
	local gui = UiStil.namensschild(teil, text, { hoehe = hoehe, farbe = farbe, groesse = 17 })
	return gui
end

-- Baut ein Feuer mit flackerndem Licht (für Lagerfeuer, Fackeln, Feuerschalen)
function Bauhelfer.feuer(teil, groesse)
	local feuer = Instance.new("Fire")
	feuer.Size = groesse
	feuer.Heat = groesse * 1.5
	feuer.Color = Color3.fromRGB(255, 120, 30)
	feuer.SecondaryColor = Color3.fromRGB(255, 200, 80)
	feuer.Parent = teil

	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 150, 70)
	licht.Range = groesse * 4
	licht.Brightness = 2
	licht.Shadows = true
	licht.Parent = teil
	-- Etikett: Das Skript Lobby.client.luau lässt alle Lichter mit diesem Etikett flackern
	licht:AddTag("Flackern")
	return feuer, licht
end

-- EIN BERG aus Roblox-"Terrain": schroffe, gekippte Felsblöcke statt runder Kugeln.
-- Unten breite Felsplatten (Klippen), darüber steile Pfeiler und oben eine Spitze
-- (ein auf die Ecke gestellter Würfel ergibt einen scharfen Gipfel). Optional Schnee obendrauf.
-- p = Fußpunkt, groesse = ungefähre Breite in Studs, zufall = Random-Objekt
function Bauhelfer.berg(p, groesse, zufall, material, schnee)
	local terrain = workspace.Terrain
	local h = groesse * zufall:NextNumber(1.1, 1.7) -- Höhe
	local function kippen(staerke)
		return CFrame.Angles(zufall:NextNumber(-staerke, staerke), zufall:NextNumber(0, math.pi * 2), zufall:NextNumber(-staerke, staerke))
	end
	local function versatz(anteil)
		return Vector3.new(zufall:NextNumber(-anteil, anteil) * groesse, 0, zufall:NextNumber(-anteil, anteil) * groesse)
	end
	-- 1) Sockel: breite, schräg liegende Felsplatten -> Klippen und Kanten
	for _ = 1, 5 do
		local b = groesse * zufall:NextNumber(0.6, 1.0)
		terrain:FillBlock(CFrame.new(p + versatz(0.45) + Vector3.new(0, h * 0.12, 0)) * kippen(0.4), Vector3.new(b, h * 0.45, b * zufall:NextNumber(0.6, 1)), material)
	end
	-- 2) Flanken: schmale, steile Felspfeiler
	for _ = 1, 4 do
		local b = groesse * zufall:NextNumber(0.28, 0.45)
		terrain:FillBlock(CFrame.new(p + versatz(0.28) + Vector3.new(0, h * 0.45, 0)) * kippen(0.25), Vector3.new(b, h * 0.55, b), material)
	end
	-- 3) Gipfel: Würfel auf die Spitze gestellt (zackig), etwas schräg
	local gipfelPos = p + versatz(0.12) + Vector3.new(0, h * 0.78, 0)
	local g = groesse * zufall:NextNumber(0.32, 0.42)
	local spitze = CFrame.new(gipfelPos) * CFrame.Angles(0, zufall:NextNumber(0, math.pi * 2), 0)
		* CFrame.Angles(math.rad(45), 0, math.rad(35.26)) * CFrame.Angles(zufall:NextNumber(-0.15, 0.15), 0, zufall:NextNumber(-0.15, 0.15))
	terrain:FillBlock(spitze, Vector3.new(g, g, g), material)
	if schnee then
		-- kleine Schneekappe ganz oben
		local kappe = g * 0.45
		terrain:FillBlock(spitze + Vector3.new(0, g * 0.55, 0), Vector3.new(kappe, kappe, kappe), Enum.Material.Snow)
	end
end

-- BERGRING: Baut rund um ein Rechteck (mitte, halbX, halbZ) zwei Reihen schroffer Berge.
-- abstand = wie weit die Berge außerhalb des Rechtecks beginnen. Die hintere Reihe ist höher,
-- dadurch wirkt es wie ein echtes Gebirge, das die Welt umschließt.
-- zufall = Random-Objekt (fester Startwert = Berge sehen immer gleich aus), hoehe = Faktor für die Größe
function Bauhelfer.bergring(mitte, halbX, halbZ, abstand, zufall, material, hoehe, schnee)
	for reihe = 1, 2 do
		local ax, az = halbX + abstand + (reihe - 1) * 70, halbZ + abstand + (reihe - 1) * 70
		local umfang = 4 * (ax + az)
		local schritt = if reihe == 1 then 42 else 55
		for t = zufall:NextNumber(0, schritt), umfang, schritt do
			-- Punkt auf dem Rand des Rechtecks und die Richtung nach außen
			local s = t % umfang
			local p, aussen
			if s < 2 * ax then
				p, aussen = Vector3.new(-ax + s, 0, -az), Vector3.new(0, 0, -1)
			elseif s < 2 * ax + 2 * az then
				p, aussen = Vector3.new(ax, 0, -az + (s - 2 * ax)), Vector3.new(1, 0, 0)
			elseif s < 4 * ax + 2 * az then
				p, aussen = Vector3.new(ax - (s - 2 * ax - 2 * az), 0, az), Vector3.new(0, 0, 1)
			else
				p, aussen = Vector3.new(-ax, 0, az - (s - 4 * ax - 2 * az)), Vector3.new(-1, 0, 0)
			end
			local groesse = zufall:NextNumber(40, 62) * hoehe * (if reihe == 2 then 1.35 else 1)
			Bauhelfer.berg(mitte + p + aussen * zufall:NextNumber(0, 25), groesse, zufall, material, schnee and reihe == 2)
		end
	end
end

return Bauhelfer
