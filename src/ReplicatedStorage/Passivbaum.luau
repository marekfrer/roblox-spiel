-- Passivbaum.luau
-- Der große Passivbaum: ein rundes Netz aus Knoten. Für jede Charakterstufe bekommt man
-- einen Punkt und kann einen Knoten wählen, der an einen schon gewählten grenzt.
--
-- Eigenes Layout: 5 Ringe um eine Mitte, dazu außen je ein Startpunkt pro Klasse.
-- Jede Himmelsrichtung ("Bereich") verstärkt etwas anderes:
--   oben           = Schaden            oben rechts  = Krit und Angriffstempo
--   unten rechts   = Mana               unten        = Laufgeschwindigkeit und Mana-Fluss
--   unten links    = Leben              oben links   = Rüstung und Lebensraub
-- Auf Ring 3 und 5 sitzen in der Mitte jedes Bereichs große "Kernknoten".
-- Der Baum wird hier per Rechnung erzeugt (nicht von Hand), so bleibt er ordentlich.

local Passivbaum = {}

local RINGE = 5
local RING_ABSTAND = 58 -- Pixel zwischen zwei Ringen im Fenster

-- Bereiche: Mitte in Grad (-90 = oben), Name der kleinen Knoten, ihre Werte, Kernknoten
local bereiche = {
	{ mitte = -90, name = "Schärfe", werte = { SchadenProzent = 4 }, kerne = {
		{ "Schlachtruf", { SchadenProzent = 12, Schaden = 4 } },
		{ "Blutklinge", { SchadenProzent = 20, Lebensraub = 2 } },
	} },
	{ mitte = -30, name = "Präzision", werte = { Krit = 2 }, kerne = {
		{ "Raubtierauge", { Krit = 6, Angriffstempo = 5 } },
		{ "Klingensturm", { Angriffstempo = 12, Krit = 4 } },
	} },
	{ mitte = 30, name = "Klarer Geist", werte = { Mana = 10 }, kerne = {
		{ "Runenquelle", { Mana = 30, ManaReg = 2 } },
		{ "Arkane Flut", { Mana = 50, SchadenProzent = 10 } },
	} },
	{ mitte = 90, name = "Leichtfuß", werte = { Tempo = 2, ManaReg = 0.5 }, kerne = {
		{ "Windläufer", { Tempo = 8, Angriffstempo = 4 } },
		{ "Sturmgeist", { Tempo = 10, ManaReg = 2, Mana = 20 } },
	} },
	{ mitte = 150, name = "Lebenskraft", werte = { Leben = 10 }, kerne = {
		{ "Unbeugsam", { Leben = 40, Ruestung = 15 } },
		{ "Titanenherz", { Leben = 80 } },
	} },
	{ mitte = -150, name = "Panzerung", werte = { Ruestung = 10 }, kerne = {
		{ "Eisenhaut", { Ruestung = 50, Leben = 15 } },
		{ "Festung", { Ruestung = 90, Lebensraub = 1 } },
	} },
}

-- Zu welchem Bereich gehört ein Winkel?
local function bereichFuer(winkel)
	local bester, besterAbstand = bereiche[1], math.huge
	for _, b in bereiche do
		local diff = math.abs(((winkel - b.mitte + 180) % 360) - 180)
		if diff < besterAbstand then
			bester, besterAbstand = b, diff
		end
	end
	return bester, besterAbstand
end

local knoten = {}
local verbindungen = {}

local function neu(id, name, x, y, werte, art)
	local k = { Id = id, Name = name, x = x, y = y, Werte = werte, Art = art or "klein" }
	table.insert(knoten, k)
	return k
end

-- Die Mitte
neu("Mitte", "Ursprung", 0, 0, { Leben = 5, Mana = 5 }, "mitte")

-- Ringe: Ring r hat 6 * r Knoten, gleichmäßig verteilt, der erste oben (-90°)
local ringKnoten = {} -- ringKnoten[r] = { { id, winkel }, ... }
for r = 1, RINGE do
	ringKnoten[r] = {}
	local anzahl = 6 * r
	for i = 0, anzahl - 1 do
		local winkel = -90 + i * 360 / anzahl
		local b, abstand = bereichFuer(winkel)
		local id = "R" .. r .. "_" .. i
		local rad = math.rad(winkel)
		local x, y = math.cos(rad) * r * RING_ABSTAND, math.sin(rad) * r * RING_ABSTAND
		if (r == 3 or r == 5) and abstand < 0.5 then
			local kern = b.kerne[if r == 3 then 1 else 2]
			neu(id, kern[1], x, y, kern[2], "kern")
		else
			neu(id, b.name, x, y, b.werte)
		end
		table.insert(ringKnoten[r], { id = id, winkel = winkel })
	end
end

-- Winkel-Abstand (immer 0 bis 180)
local function winkelAbstand(a, b)
	return math.abs(((a - b + 180) % 360) - 180)
end

-- Verbindungen: jeder Knoten zum nächsten Knoten auf dem Ring weiter innen ...
for r = 1, RINGE do
	for _, k in ringKnoten[r] do
		if r == 1 then
			table.insert(verbindungen, { "Mitte", k.id })
		else
			local bester, besterAbstand = nil, math.huge
			for _, innen in ringKnoten[r - 1] do
				local d = winkelAbstand(k.winkel, innen.winkel)
				if d < besterAbstand then
					bester, besterAbstand = innen, d
				end
			end
			table.insert(verbindungen, { bester.id, k.id })
		end
	end
	-- ... und auf den Ringen 2 bis 5 auch zum Nachbarn auf demselben Ring
	if r >= 2 then
		local liste = ringKnoten[r]
		for i = 1, #liste do
			local naechster = liste[(i % #liste) + 1]
			table.insert(verbindungen, { liste[i].id, naechster.id })
		end
	end
end

-- Startpunkte der Klassen: außerhalb von Ring 5, verbunden mit dem Knoten in ihrer Richtung
Passivbaum.Startpunkte = {
	Klingentaenzer = -90,
	Runenwirker = 30,
	Waechter = 150,
}
for klasse, winkel in Passivbaum.Startpunkte do
	local rad = math.rad(winkel)
	local id = "Start_" .. klasse
	neu(id, "Startpunkt", math.cos(rad) * (RINGE + 1) * RING_ABSTAND, math.sin(rad) * (RINGE + 1) * RING_ABSTAND, {}, "start")
	for _, k in ringKnoten[RINGE] do
		if winkelAbstand(k.winkel, winkel) < 0.5 then
			table.insert(verbindungen, { id, k.id })
		end
	end
end

Passivbaum.Knoten = {} -- Knoten[id] = Knoten
Passivbaum.Liste = knoten -- alle Knoten in fester Reihenfolge
Passivbaum.Nachbarn = {} -- Nachbarn[id] = { id, id, ... }
Passivbaum.Verbindungen = verbindungen
Passivbaum.Radius = (RINGE + 1) * RING_ABSTAND
for _, k in knoten do
	Passivbaum.Knoten[k.Id] = k
	Passivbaum.Nachbarn[k.Id] = {}
end
for _, v in verbindungen do
	table.insert(Passivbaum.Nachbarn[v[1]], v[2])
	table.insert(Passivbaum.Nachbarn[v[2]], v[1])
end

-- Darf dieser Knoten gewählt werden?
-- gewaehlt = { [id] = true }, klasse = Id der Klasse des Spielers
-- Erlaubt ist ein Knoten, der an den eigenen Startpunkt oder einen gewählten Knoten grenzt.
function Passivbaum.erreichbar(id, gewaehlt, klasse)
	local k = Passivbaum.Knoten[id]
	if not k or gewaehlt[id] or k.Art == "start" then
		return false
	end
	local start = "Start_" .. tostring(klasse)
	for _, nachbar in Passivbaum.Nachbarn[id] do
		if nachbar == start or gewaehlt[nachbar] then
			return true
		end
	end
	return false
end

-- Kurzer Text für die Werte eines Knotens, z. B. "+10 Leben, +2 % Krit"
function Passivbaum.werteText(werte, Items)
	local teile = {}
	for art, wert in werte do
		table.insert(teile, Items.modText({ A = art, W = wert }))
	end
	table.sort(teile)
	return table.concat(teile, "\n")
end

return Passivbaum
