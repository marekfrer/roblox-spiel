-- Passivbaum.luau
-- Der große Passivbaum: ein rundes Netz aus rund 180 Knoten, das alle Klassen teilen.
-- Für jede Charakterstufe bekommt man einen Punkt und wählt einen Knoten, der an einen
-- schon gewählten Knoten (oder den Startpunkt der eigenen Klasse) grenzt.
--
-- Eigenes Layout: 7 Ringe um eine Mitte. Jede Himmelsrichtung ("Bereich") verstärkt etwas anderes:
--   oben (-90°)          = Schärfe: Nahkampf und Körperschaden        (Kraft)
--   oben rechts (-30°)   = Präzision: Krit und Angriffstempo          (Gewandtheit)
--   unten rechts (30°)   = Klarer Geist: Mana und Schutzschild         (Geist)
--   unten (90°)          = Glutherz: Elementarschaden und Zustände    (Geist)
--   unten links (150°)   = Lebenskraft: Leben und Widerstände         (Kraft)
--   oben links (-150°)   = Bollwerk: Rüstung, Ausweichen, Tempo       (Gewandtheit)
--
-- Knotenarten:
--   klein    = kleiner Wert des Bereichs
--   attribut = +6 auf das Attribut des Bereichs (Kraft, Gewandtheit oder Geist)
--   kern     = großer Knoten mit starkem Effekt (Ringe 3, 5 und 7, in der Mitte jedes Bereichs)
--   regel    = Regelknoten: ändert eine Spielregel, mit Vorteil UND Nachteil (ganz außen)
--   start    = Startpunkt einer Klasse
-- Der Baum wird per Rechnung erzeugt (nicht von Hand), so bleibt er ordentlich.

local Passivbaum = {}

local RINGE = 7
local RING_ABSTAND = 52 -- Pixel zwischen zwei Ringen im Fenster

local bereiche = {
	{ mitte = -90, name = "Schärfe", attribut = "Kraft", werte = { NahkampfProzent = 5 }, kerne = {
		{ "Schlachtruf", { NahkampfProzent = 15, WuchtProzent = 20 } },
		{ "Blutklinge", { SchadenProzent = 15, Lebensraub = 2 } },
		{ "Henkersgriff", { KoerperProzent = 25, Krit = 3 } },
	} },
	{ mitte = -30, name = "Präzision", attribut = "Gewandtheit", werte = { Krit = 1, Angriffstempo = 2 }, kerne = {
		{ "Raubtierauge", { Krit = 5, KritBonus = 20 } },
		{ "Klingensturm", { Angriffstempo = 10, Krit = 3 } },
		{ "Todesstoß", { KritBonus = 40, Krit = 2 } },
	} },
	{ mitte = 30, name = "Klarer Geist", attribut = "Geist", werte = { Mana = 6, Schild = 5 }, kerne = {
		{ "Runenquelle", { Mana = 30, ManaReg = 2 } },
		{ "Arkane Hülle", { Schild = 40, SchildLaden = 30 } },
		{ "Sternenfeuer", { GeschossProzent = 20, SturmProzent = 15 } },
	} },
	{ mitte = 90, name = "Glutherz", attribut = "Geist", werte = { GlutProzent = 3, FrostProzent = 3, SturmProzent = 3 }, kerne = {
		{ "Funkenschlag", { Brandchance = 10, GlutProzent = 12 } },
		{ "Frostbann", { FrostProzent = 20, ResFrost = 10 } },
		{ "Sturmruf", { SturmProzent = 20, Schockchance = 10 } },
	} },
	{ mitte = 150, name = "Lebenskraft", attribut = "Kraft", werte = { Leben = 8 }, kerne = {
		{ "Unbeugsam", { Leben = 30, Ruestung = 15 } },
		{ "Titanenherz", { Leben = 60, LebenReg = 2 } },
		{ "Weltenwurzel", { Leben = 40, ResGlut = 8, ResFrost = 8, ResSturm = 8 } },
	} },
	{ mitte = -150, name = "Bollwerk", attribut = "Gewandtheit", werte = { Ruestung = 6, Ausweichen = 1 }, kerne = {
		{ "Eisenhaut", { Ruestung = 40, Leben = 15 } },
		{ "Windläufer", { Tempo = 8, Ausweichen = 5 } },
		{ "Festung", { Ruestung = 60, ResGlut = 10, ResFrost = 10, ResSturm = 10 } },
	} },
}

-- Regelknoten: ändern Spielregeln (die Wirkung steckt in Werte.luau, Kampf.luau und SkillDienst)
Passivbaum.Regeln = {
	Blutpreis = "Skills kosten Leben statt Mana. 15 % mehr Schaden.",
	ScharfesAuge = "Kritische Trefferchance verdoppelt, aber kritische Treffer machen nur halb so viel Bonusschaden.",
	StilleMitte = "Mana lädt doppelt so schnell, aber 20 % weniger Leben.",
	EwigeGlut = "Brand macht doppelten Schaden, aber du triffst nie kritisch.",
	EiserneHaut = "Rüstung verdoppelt, aber du hast keinen Schutzschild.",
	Schattenschritt = "Die Ausweichrolle macht dich 0,3 Sekunden unverwundbar, aber 15 % weniger Leben.",
}
-- Reihenfolge der Regelknoten rund um den Baum (zwischen den Bereichen)
local REGEL_PLAETZE = {
	{ -60, "ScharfesAuge", "Scharfes Auge" },
	{ 0, "StilleMitte", "Stille Mitte" },
	{ 60, "EwigeGlut", "Ewige Glut" },
	{ 120, "EiserneHaut", "Eiserne Haut" },
	{ 180, "Schattenschritt", "Schattenschritt" },
	{ -120, "Blutpreis", "Blutpreis" },
}

local function winkelAbstand(a, b)
	return math.abs(((a - b + 180) % 360) - 180)
end

local function bereichFuer(winkel)
	local bester, besterAbstand = bereiche[1], math.huge
	for _, b in bereiche do
		local diff = winkelAbstand(winkel, b.mitte)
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

local function punkt(winkel, radius)
	local rad = math.rad(winkel)
	return math.cos(rad) * radius, math.sin(rad) * radius
end

neu("Mitte", "Ursprung", 0, 0, { Leben = 5, Mana = 5 }, "mitte")

-- Ringe: Ring r hat 6 × r Knoten, der erste oben (-90°)
local ringKnoten = {}
for r = 1, RINGE do
	ringKnoten[r] = {}
	local anzahl = 6 * r
	for i = 0, anzahl - 1 do
		local winkel = -90 + i * 360 / anzahl
		local b, abstand = bereichFuer(winkel)
		local id = "R" .. r .. "_" .. i
		local x, y = punkt(winkel, r * RING_ABSTAND)
		if (r == 3 or r == 5 or r == 7) and abstand < 0.5 then
			local kern = b.kerne[(r - 1) / 2]
			neu(id, kern[1], x, y, kern[2], "kern")
		elseif r % 2 == 0 and i % 4 == 2 then
			neu(id, b.attribut, x, y, { [b.attribut] = 6 }, "attribut")
		else
			neu(id, b.name, x, y, b.werte)
		end
		table.insert(ringKnoten[r], { id = id, winkel = winkel })
	end
end

-- Verbindungen: jeder Knoten zum nächsten Knoten weiter innen, ab Ring 2 auch zum Nachbarn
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
	if r >= 2 then
		local liste = ringKnoten[r]
		for i = 1, #liste do
			table.insert(verbindungen, { liste[i].id, liste[(i % #liste) + 1].id })
		end
	end
end

-- Nächster Knoten auf Ring 7 zu einem Winkel
local function aussenKnoten(winkel)
	local bester, besterAbstand = nil, math.huge
	for _, k in ringKnoten[RINGE] do
		local d = winkelAbstand(k.winkel, winkel)
		if d < besterAbstand then
			bester, besterAbstand = k, d
		end
	end
	return bester
end

-- Regelknoten ganz außen, zwischen den Bereichen
for _, r in REGEL_PLAETZE do
	local x, y = punkt(r[1], (RINGE + 1.2) * RING_ABSTAND)
	local k = neu("Regel_" .. r[2], r[3], x, y, {}, "regel")
	k.Regel = r[2]
	table.insert(verbindungen, { aussenKnoten(r[1]).id, k.Id })
end

-- Startpunkte der Klassen: außerhalb von Ring 7, in der Mitte "ihres" Bereichs
Passivbaum.Startpunkte = {
	Klingentaenzer = -90,
	Runenwirker = 30,
	Aschenrufer = 90,
	Waechter = 150,
}
for klasse, winkel in Passivbaum.Startpunkte do
	local x, y = punkt(winkel, (RINGE + 1) * RING_ABSTAND)
	local id = "Start_" .. klasse
	neu(id, "Startpunkt", x, y, {}, "start")
	table.insert(verbindungen, { id, aussenKnoten(winkel).id })
end

Passivbaum.Knoten = {}
Passivbaum.Liste = knoten
Passivbaum.Nachbarn = {}
Passivbaum.Verbindungen = verbindungen
Passivbaum.Radius = (RINGE + 1.4) * RING_ABSTAND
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

-- Kurzer Text für die Werte eines Knotens
function Passivbaum.knotenText(k, Items)
	if k.Regel then
		return Passivbaum.Regeln[k.Regel]
	end
	local teile = {}
	for art, wert in k.Werte do
		table.insert(teile, Items.modText({ A = art, W = wert }))
	end
	table.sort(teile)
	return table.concat(teile, "\n")
end

return Passivbaum
