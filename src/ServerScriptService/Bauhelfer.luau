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

-- BERGRING: Baut rund um ein Rechteck (mitte, halbX, halbZ) einen Kranz aus Bergen aus Roblox-"Terrain".
-- abstand = wie weit die Berge außerhalb des Rechtecks beginnen. Jeder Berg ist aus ein paar
-- großen Terrain-Kugeln, die halb im Boden stecken. So wirkt die Welt nicht mehr leer und endet nicht im Nichts.
-- zufall = Random-Objekt (fester Startwert = Berge sehen immer gleich aus), hoehe = Faktor für die Größe
function Bauhelfer.bergring(mitte, halbX, halbZ, abstand, zufall, material, hoehe)
	local terrain = workspace.Terrain
	local ax, az = halbX + abstand, halbZ + abstand
	local umfang = 4 * (ax + az)
	local schritt = 34
	for t = 0, umfang, schritt do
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
		p = mitte + p
		-- Ein breiter Fuß und eine höhere Spitze dahinter
		local r1 = zufall:NextNumber(30, 48) * hoehe
		terrain:FillBall(p + aussen * zufall:NextNumber(10, 30) - Vector3.new(0, r1 * 0.45, 0), r1, material)
		local r2 = zufall:NextNumber(26, 44) * hoehe
		terrain:FillBall(p + aussen * zufall:NextNumber(45, 80) + Vector3.new(zufall:NextNumber(-15, 15), r2 * 0.1, 0), r2, material)
	end
end

return Bauhelfer
