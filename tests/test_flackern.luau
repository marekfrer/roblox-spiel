-- test_flackern.luau
-- Sucht FLACKERNDE FLÄCHEN (Z-Fighting): Zwei Teile haben eine Fläche, die in dieselbe Richtung zeigt,
-- genau (oder fast genau) in derselben Ebene liegt und sich überlappt. Die Grafikkarte kann dann nicht
-- entscheiden, welche Fläche vorne ist, und der Boden „buggt ineinander“.
-- Außerdem: flache Teile, die genau auf Höhe des Terrain-Bodens liegen (Terrain ist nie ganz glatt).
--
-- Aufruf:  python3 tests/buendeln.py . tests/test_flackern.luau > /tmp/f.luau && luau /tmp/f.luau

ZEIGEN = 40 -- wie viele Funde höchstens angezeigt werden
local MIN_ABSTAND = 0.06 -- so weit müssen parallele Flächen mindestens auseinanderliegen
local TERRAIN_ABSTAND = 0.35 -- flache Teile brauchen so viel Abstand zur Terrain-Oberfläche

-- Alle gebauten Teile mitschreiben
local alleTeile = {}
local altNeu = Instance.new
Instance.new = function(klasse, eltern)
	local i = altNeu(klasse, eltern)
	if klasse == "Part" or klasse == "SpawnLocation" then
		table.insert(alleTeile, i)
	end
	return i
end

-- Terrain-Böden mitschreiben (nur waagrechte FillBlocks, deren Oberkante ein Boden ist)
local terrainBoeden = {}
rawset(workspace.Terrain, "FillBlock", function(_, cf, groesse, material)
	if material ~= "Material.Air" and math.abs(cf.R[2][2] - 1) < 1e-6 then
		local oben = cf.P.Y + groesse.Y / 2
		table.insert(terrainBoeden, { y = oben, x0 = cf.P.X - groesse.X / 2, x1 = cf.P.X + groesse.X / 2, z0 = cf.P.Z - groesse.Z / 2, z1 = cf.P.Z + groesse.Z / 2 })
	end
end)

local function spalte(R, i)
	return Vector3.new(R[1][i], R[2][i], R[3][i])
end

-- Liefert alle ebenen Flächen eines Teils: { n = Normale, c = Mitte, a, b = Achsen in der Fläche, ha, hb = halbe Längen }
local function flaechen(teil)
	if rawget(teil, "_weg") or (rawget(teil, "Transparency") or 0) >= 1 then
		return {}
	end
	local cf, g = rawget(teil, "CFrame"), rawget(teil, "Size")
	if not cf or not g then
		return {}
	end
	local form = rawget(teil, "Shape")
	if form == "PartType.Ball" then
		return {}
	end
	local achsen = { spalte(cf.R, 1), spalte(cf.R, 2), spalte(cf.R, 3) }
	local masse = { g.X, g.Y, g.Z }
	local liste = {}
	for i = 1, 3 do
		-- Zylinder: nur die beiden runden Enden (X-Achse) sind eben, als Quadrat genähert (etwas kleiner)
		if form ~= "PartType.Cylinder" or i == 1 then
			local j, k = i % 3 + 1, (i + 1) % 3 + 1
			local faktor = if form == "PartType.Cylinder" then 0.8 else 1
			for _, s in { -1, 1 } do
				table.insert(liste, {
					teil = teil, n = achsen[i] * s, c = cf.P + achsen[i] * (s * masse[i] / 2),
					a = achsen[j], b = achsen[k], ha = masse[j] / 2 * faktor, hb = masse[k] / 2 * faktor,
				})
			end
		end
	end
	return liste
end

-- Überlappen sich zwei Rechtecke in derselben Ebene? (Trennachsen-Test in 2D)
local function ueberlappen(f1, f2)
	local d = f2.c - f1.c
	for _, achse in { f1.a, f1.b, f2.a, f2.b } do
		local r1 = f1.ha * math.abs(f1.a:Dot(achse)) + f1.hb * math.abs(f1.b:Dot(achse))
		local r2 = f2.ha * math.abs(f2.a:Dot(achse)) + f2.hb * math.abs(f2.b:Dot(achse))
		if math.abs(d:Dot(achse)) >= r1 + r2 - 0.05 then
			return false
		end
	end
	return true
end

-- Liegt der Punkt p im Inneren des Teils? (dann ist eine Fläche dort verdeckt und stört kaum)
local function innen(teil, p)
	local cf, g = rawget(teil, "CFrame"), rawget(teil, "Size")
	local d = p - cf.P
	for i, h in { g.X / 2, g.Y / 2, g.Z / 2 } do
		if math.abs(d:Dot(spalte(cf.R, i))) > h - 0.001 then
			return false
		end
	end
	return true
end

local function name(teil)
	local p = rawget(teil, "CFrame").P
	return string.format("%s (%.1f, %.2f, %.1f)", tostring(rawget(teil, "Name") or teil.ClassName), p.X, p.Y, p.Z)
end

-- Prüft eine Teile-Liste, gibt die Anzahl der Funde zurück
local function pruefen(titel, teile, boden)
	local alle = {}
	for _, t in teile do
		for _, f in flaechen(t) do
			-- Unterseiten tief unten sieht man nicht (liegen auf Boden oder Terrain)
			if not (f.n.Y < -0.99 and boden and f.c.Y < boden + 3) then
				table.insert(alle, f)
			end
		end
	end
	-- Raster, damit nicht jede Fläche mit jeder verglichen werden muss
	local ZELLE = 16
	local raster = {}
	local funde, gemeldet = 0, {}
	for nr, f in alle do
		local ra = f.ha * f.a + f.hb * f.b
		local ex = math.abs(f.ha * f.a.X) + math.abs(f.hb * f.b.X)
		local ez = math.abs(f.ha * f.a.Z) + math.abs(f.hb * f.b.Z)
		local _ = ra
		for gx = math.floor((f.c.X - ex) / ZELLE), math.floor((f.c.X + ex) / ZELLE) do
			for gz = math.floor((f.c.Z - ez) / ZELLE), math.floor((f.c.Z + ez) / ZELLE) do
				local schluessel = gx .. ":" .. gz
				local zelle = raster[schluessel]
				if not zelle then
					zelle = {}
					raster[schluessel] = zelle
				end
				for _, anderer in zelle do
					local g = alle[anderer]
					if g.teil ~= f.teil and f.n:Dot(g.n) > 0.999 and math.abs(f.n:Dot(g.c - f.c)) < MIN_ABSTAND and ueberlappen(f, g)
						and not innen(g.teil, f.c) and not innen(f.teil, g.c) then
						local paar = if anderer < nr then anderer .. "-" .. nr else nr .. "-" .. anderer
						if not gemeldet[paar] then
							gemeldet[paar] = true
							funde += 1
							if funde <= (ZEIGEN or 25) then
								print(string.format("  FLACKERN %s: %s  <->  %s  (Abstand %.3f)", titel, name(f.teil), name(g.teil), math.abs(f.n:Dot(g.c - f.c))))
							end
						end
					end
				end
				table.insert(zelle, nr)
			end
		end
	end
	-- Flache Teile auf Höhe des Terrain-Bodens
	if boden then
		for _, f in alle do
			if f.n.Y > 0.99 then
				for _, tb in terrainBoeden do
					local h = f.c.Y - tb.y
					if h > -0.2 and h < TERRAIN_ABSTAND and f.c.X > tb.x0 and f.c.X < tb.x1 and f.c.Z > tb.z0 and f.c.Z < tb.z1 then
						funde += 1
						if funde <= (ZEIGEN or 40) then
							print(string.format("  TERRAIN %s: %s liegt nur %.2f über dem Terrain-Boden", titel, name(f.teil), h))
						end
						break
					end
				end
			end
		end
	end
	print(string.format("%s: %d Teile, %d Funde", titel, #teile, funde))
	return funde
end

local gesamt = 0

-- 1) STADT
alleTeile = {}
terrainBoeden = {}
local lobby = Instance.new("Folder")
lobby.Name = "Lobby"
lobby.Parent = workspace
for _, modul in { "LobbyDeko", "Wegpunkt" } do
	local ok, fehler = pcall(require, { _modul = modul })
	assert(ok, modul .. ": " .. tostring(fehler))
end
-- Die Wiese aus src/Workspace/Wiese.model.json (Oberkante 0.5)
local wiese = Instance.new("Part")
wiese.Name = "Wiese"
wiese.Size = Vector3.new(220, 0.5, 220)
wiese.Position = Vector3.new(0, 0.25, 0)
gesamt += pruefen("Stadt", alleTeile, 0.5)

-- 2) GEBIETE
local Einstellungen = require({ _modul = "Einstellungen" })
local GebietBau = require({ _modul = "GebietBau" })
for nummer, L in Einstellungen.Level do
	alleTeile = {}
	terrainBoeden = {}
	local g = GebietBau.bauen(nummer, L)
	-- Boden des Gebiets = Oberkante des untersten Terrain-Blocks (der große Grundblock)
	local boden = g.start.Y - 3.5
	local nurBoden = {}
	for _, tb in terrainBoeden do
		if math.abs(tb.y - boden) < 1 then
			table.insert(nurBoden, tb)
		end
	end
	terrainBoeden = nurBoden
	gesamt += pruefen("Gebiet " .. nummer .. " " .. L.Name, alleTeile, boden)
	GebietBau.zuruecksetzen(g)
end

print(if gesamt == 0 then "KEIN FLACKERN GEFUNDEN" else ("FLACKERN: " .. gesamt .. " Stellen"))
