-- Passivbaum.luau
-- Der große Passivbaum: ein dichtes Netz aus rund 600 Knoten, das alle Klassen teilen.
-- Für jede Charakterstufe bekommt man einen Punkt und wählt einen Knoten, der an einen
-- schon gewählten Knoten (oder den Startpunkt der eigenen Klasse) grenzt.
--
-- AUFBAU (von innen nach außen, wie ein Spinnennetz):
--   * HERZKREIS: ein Ring in der Mitte. Auf ihm liegen die Startpunkte der Klassen.
--   * SPEICHEN: 12 lange, gerade Wege, die vom Herzkreis nach außen laufen.
--   * QUERWEGE: 2 runde Wege, die alle Speichen miteinander verbinden.
--   * KNOTENGRUPPEN: In jedem Feld zwischen zwei Speichen liegt eine runde Gruppe:
--     ein Kreis aus kleinen Knoten, in der Mitte 1 bis 3 BEDEUTENDE Knoten (stark, mit Namen).
--     Die Gruppe hängt an beiden Speichen daneben, man kann also auch quer durchlaufen.
--   * REGELKNOTEN ganz außen am Ende der 6 Hauptspeichen: ändern eine Spielregel
--     (mit Vorteil UND Nachteil).
--
-- Jede Himmelsrichtung ("Bereich") verstärkt etwas anderes:
--   oben (-90°)          = Schärfe: Nahkampf und Körperschaden        (Kraft)
--   oben rechts (-30°)   = Präzision: Krit und Angriffstempo          (Gewandtheit)
--   unten rechts (30°)   = Klarer Geist: Mana und Schutzschild         (Geist)
--   unten (90°)          = Glutherz: Elementarschaden und Zustände    (Geist)
--   unten links (150°)   = Lebenskraft: Leben und Widerstände         (Kraft)
--   oben links (-150°)   = Bollwerk: Rüstung, Ausweichen, Tempo       (Gewandtheit)
--
-- Knotenarten (Feld "Art"):
--   klein     = kleiner Wert des Bereichs
--   attribut  = +Attribut (Kraft, Gewandtheit oder Geist), oft an Kreuzungen
--   kern      = BEDEUTENDER Knoten in einer Gruppe (großer Effekt, eigener Name)
--   regel     = Regelknoten (ganz außen)
--   start     = Startpunkt einer Klasse
-- Der Baum wird per Rechnung erzeugt (nicht von Hand), so bleibt er ordentlich.
-- Alle Abstände sind in Pixeln für das Baumfenster (Mitte des Baums = 0, 0).

local Passivbaum = {}

-- Größen des Netzes (Pixel)
local HERZ_RADIUS = 170 -- Radius des Herzkreises in der Mitte
local SCHRITT = 66 -- Abstand der Knoten auf einer Speiche
local SPEICHEN_KNOTEN = 12 -- so viele Knoten hat eine Speiche (außer dem Herzkreis-Knoten)
local QUERWEG_STUFEN = { 4, 8 } -- auf diesen Speichen-Knoten liegen die runden Querwege
local REGEL_RADIUS = HERZ_RADIUS + SCHRITT * SPEICHEN_KNOTEN + 90

-- Die 6 Bereiche mit ihren kleinen Werten und je 12 BEDEUTENDEN Knoten (Name, Werte)
local bereiche = {
	{ mitte = -90, name = "Schärfe", attribut = "Kraft", werte = { NahkampfProzent = 4 }, werte2 = { KoerperProzent = 4 },
		bedeutend = {
			{ "Schlachtruf", { NahkampfProzent = 12, WuchtProzent = 10 } },
			{ "Blutklinge", { SchadenProzent = 10, Lebensraub = 2 } },
			{ "Henkersgriff", { KoerperProzent = 16, Krit = 2 } },
			{ "Eisenfaust", { Schaden = 4, KoerperProzent = 10 } },
			{ "Wilder Hieb", { NahkampfProzent = 16, Angriffstempo = 3 } },
			{ "Brecher", { WuchtProzent = 20, Ruestung = 15 } },
			{ "Blutrausch", { Lebensraub = 3, Leben = 15 } },
			{ "Kriegsherz", { SchadenProzent = 12, Kraft = 8 } },
			{ "Klingenwall", { NahkampfProzent = 12, Ruestung = 25 } },
			{ "Schädelspalter", { KoerperProzent = 20, KritBonus = 15 } },
			{ "Schlächter", { SchadenProzent = 16, NahkampfProzent = 10 } },
			{ "Unaufhaltsam", { WuchtProzent = 25, Leben = 25 } },
		} },
	{ mitte = -30, name = "Präzision", attribut = "Gewandtheit", werte = { Krit = 1 }, werte2 = { Angriffstempo = 2 },
		bedeutend = {
			{ "Raubtierauge", { Krit = 3, KritBonus = 12 } },
			{ "Klingensturm", { Angriffstempo = 7, Krit = 2 } },
			{ "Todesstoß", { KritBonus = 25, Krit = 1 } },
			{ "Falkenblick", { GeschossProzent = 14, Krit = 2 } },
			{ "Flinke Hände", { Angriffstempo = 8 } },
			{ "Schwachstelle", { Krit = 4, SchadenProzent = 6 } },
			{ "Pfeilregen", { GeschossProzent = 18, FlaecheProzent = 8 } },
			{ "Tänzerschritt", { Angriffstempo = 5, Ausweichen = 3 } },
			{ "Nadelstich", { Krit = 3, Gewandtheit = 8 } },
			{ "Gnadenlos", { KritBonus = 30, Angriffstempo = 3 } },
			{ "Jägerinstinkt", { GeschossProzent = 16, Tempo = 3 } },
			{ "Messerschneide", { Krit = 5, KritBonus = 20 } },
		} },
	{ mitte = 30, name = "Klarer Geist", attribut = "Geist", werte = { Mana = 6 }, werte2 = { Schild = 6 },
		bedeutend = {
			{ "Runenquelle", { Mana = 25, ManaReg = 1 } },
			{ "Arkane Hülle", { Schild = 30, SchildLaden = 20 } },
			{ "Sternenfeuer", { GeschossProzent = 14, SturmProzent = 10 } },
			{ "Stille Tiefe", { ManaReg = 2, Mana = 10 } },
			{ "Glasbarriere", { Schild = 40 } },
			{ "Gedankenschild", { Schild = 20, Mana = 15 } },
			{ "Quellwasser", { ManaReg = 2, LebenReg = 1 } },
			{ "Spiegelhaut", { Schild = 25, ResSturm = 8 } },
			{ "Weisheit", { Geist = 10, Mana = 10 } },
			{ "Runenwall", { Schild = 35, SchildLaden = 25 } },
			{ "Klarheit", { Mana = 35, ManaReg = 2 } },
			{ "Sternenmantel", { Schild = 50, Geist = 6 } },
		} },
	{ mitte = 90, name = "Glutherz", attribut = "Geist", werte = { GlutProzent = 3, FrostProzent = 3 }, werte2 = { SturmProzent = 3, FlaecheProzent = 2 },
		bedeutend = {
			{ "Funkenschlag", { Brandchance = 8, GlutProzent = 10 } },
			{ "Frostbann", { FrostProzent = 15, ResFrost = 8 } },
			{ "Sturmruf", { SturmProzent = 15, Schockchance = 8 } },
			{ "Glutkern", { GlutProzent = 16 } },
			{ "Eissplitter", { FrostProzent = 12, GeschossProzent = 6 } },
			{ "Donnerhall", { SturmProzent = 12, FlaecheProzent = 8 } },
			{ "Flächenbrand", { FlaecheProzent = 14, Brandchance = 5 } },
			{ "Kältewelle", { FrostProzent = 16, FlaecheProzent = 6 } },
			{ "Blitzader", { Schockchance = 12, SturmProzent = 8 } },
			{ "Aschenregen", { GlutProzent = 14, FlaecheProzent = 10 } },
			{ "Dreifaltigkeit", { GlutProzent = 8, FrostProzent = 8, SturmProzent = 8 } },
			{ "Elementarfürst", { GlutProzent = 12, FrostProzent = 12, SturmProzent = 12 } },
		} },
	{ mitte = 150, name = "Lebenskraft", attribut = "Kraft", werte = { Leben = 8 }, werte2 = { Leben = 5, ResGlut = 2 },
		bedeutend = {
			{ "Unbeugsam", { Leben = 25, Ruestung = 12 } },
			{ "Titanenherz", { Leben = 45, LebenReg = 1 } },
			{ "Weltenwurzel", { Leben = 30, ResGlut = 6, ResFrost = 6, ResSturm = 6 } },
			{ "Zähes Blut", { LebenReg = 2, Leben = 10 } },
			{ "Feuerfest", { ResGlut = 15, Leben = 10 } },
			{ "Frostfest", { ResFrost = 15, Leben = 10 } },
			{ "Sturmfest", { ResSturm = 15, Leben = 10 } },
			{ "Bärenkraft", { Kraft = 10, Leben = 15 } },
			{ "Lebensquell", { LebenReg = 3 } },
			{ "Eichenherz", { Leben = 40, Ruestung = 10 } },
			{ "Allwiderstand", { ResGlut = 8, ResFrost = 8, ResSturm = 8 } },
			{ "Riesenblut", { Leben = 60, Kraft = 6 } },
		} },
	{ mitte = -150, name = "Bollwerk", attribut = "Gewandtheit", werte = { Ruestung = 6 }, werte2 = { Ausweichen = 1 },
		bedeutend = {
			{ "Eisenhaut", { Ruestung = 30, Leben = 12 } },
			{ "Windläufer", { Tempo = 6, Ausweichen = 4 } },
			{ "Festung", { Ruestung = 45, ResGlut = 6, ResFrost = 6, ResSturm = 6 } },
			{ "Schattengang", { Ausweichen = 6 } },
			{ "Schildmauer", { Ruestung = 40 } },
			{ "Leichtfuß", { Tempo = 5, Gewandtheit = 6 } },
			{ "Ausweichkunst", { Ausweichen = 5, Angriffstempo = 3 } },
			{ "Stahlwille", { Ruestung = 25, LebenReg = 1 } },
			{ "Nebelkleid", { Ausweichen = 4, Schild = 15 } },
			{ "Bastion", { Ruestung = 50, Leben = 15 } },
			{ "Sturmlauf", { Tempo = 8 } },
			{ "Unberührbar", { Ausweichen = 8, Tempo = 3 } },
		} },
}
Passivbaum.Bereiche = bereiche

-- Regelknoten: ändern Spielregeln (die Wirkung steckt in Werte.luau, Kampf.luau und SkillDienst)
Passivbaum.Regeln = {
	Blutpreis = "Skills kosten Leben statt Mana. 15 % mehr Schaden.",
	ScharfesAuge = "Kritische Trefferchance verdoppelt, aber kritische Treffer machen nur halb so viel Bonusschaden.",
	StilleMitte = "Mana lädt doppelt so schnell, aber 20 % weniger Leben.",
	EwigeGlut = "Brand macht doppelten Schaden, aber du triffst nie kritisch.",
	EiserneHaut = "Rüstung verdoppelt, aber du hast keinen Schutzschild.",
	Schattenschritt = "Die Ausweichrolle macht dich 0,3 Sekunden unverwundbar, aber 15 % weniger Leben.",
}
-- Welcher Regelknoten am Ende welcher Hauptspeiche sitzt (Winkel, Id, Anzeigename)
local REGEL_PLAETZE = {
	{ -90, "Blutpreis", "Blutpreis" },
	{ -30, "ScharfesAuge", "Scharfes Auge" },
	{ 30, "StilleMitte", "Stille Mitte" },
	{ 90, "EwigeGlut", "Ewige Glut" },
	{ 150, "Schattenschritt", "Schattenschritt" },
	{ -150, "EiserneHaut", "Eiserne Haut" },
}

-- Startpunkte der Klassen: auf dem Herzkreis, in der Mitte "ihres" Bereichs
Passivbaum.Startpunkte = {
	Klingentaenzer = -30,
	Runenwirker = 30,
	Aschenrufer = 90,
	Waechter = 150,
}

---------------------------------------------------------------------
-- HILFSFUNKTIONEN
---------------------------------------------------------------------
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
	return bester
end

local function punkt(winkel, radius)
	local rad = math.rad(winkel)
	return math.cos(rad) * radius, math.sin(rad) * radius
end

-- Eigener kleiner Zufall mit festem Startwert: Der Baum sieht auf jedem Gerät gleich aus
-- (wichtig! Server und Spieler müssen genau denselben Baum haben).
local saat = 12345
local function zufall()
	saat = (saat * 1103515245 + 12345) % 2147483648
	return saat / 2147483648
end

local knoten = {}
local verbindungen = {}
local gruppen = {} -- Knotengruppen (für die Kreise im Fenster)

local function neu(id, name, x, y, werte, art)
	local k = { Id = id, Name = name, x = x, y = y, Werte = werte, Art = art or "klein" }
	table.insert(knoten, k)
	return k
end

local function verbinden(a, b)
	table.insert(verbindungen, { a.Id, b.Id })
end

local function abstand(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

-- Kleiner Knoten mit den Werten des Bereichs (abwechselnd werte / werte2)
local zaehler = 0
local function kleinerKnoten(id, x, y, winkel)
	zaehler += 1
	local b = bereichFuer(winkel)
	return neu(id, b.name, x, y, if zaehler % 2 == 0 then b.werte else b.werte2, "klein")
end

local function attributKnoten(id, x, y, winkel, groesser)
	local b = bereichFuer(winkel)
	local wert = if groesser then 10 else 6
	return neu(id, b.attribut, x, y, { [b.attribut] = wert }, "attribut")
end

-- Verbindet zwei Knoten. Sind sie weit auseinander, kommen kleine Knoten dazwischen.
local function kette(id, a, b, winkel)
	local d = abstand(a, b)
	local schritte = math.max(1, math.floor(d / 58 + 0.5))
	local vorher = a
	for i = 1, schritte - 1 do
		local t = i / schritte
		local k = kleinerKnoten(id .. "_" .. i, a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, winkel)
		verbinden(vorher, k)
		vorher = k
	end
	verbinden(vorher, b)
end

---------------------------------------------------------------------
-- 1. HERZKREIS mit den Startpunkten (24 Knoten, alle 15°)
---------------------------------------------------------------------
local klasseBeiWinkel = {}
for klasse, winkel in Passivbaum.Startpunkte do
	klasseBeiWinkel[winkel] = klasse
end

local herz = {}
for i = 0, 23 do
	local winkel = -90 + i * 15
	local x, y = punkt(winkel, HERZ_RADIUS)
	local k
	local normal = ((winkel + 180) % 360) - 180 -- Winkel zwischen -180 und 180
	if i % 4 == 0 then
		-- Ecke des Sechsecks: Startpunkt einer Klasse oder Kreuzpunkt
		local klasse = klasseBeiWinkel[normal]
		if klasse then
			k = neu("Start_" .. klasse, "Startpunkt", x, y, {}, "start")
			k.Klasse = klasse
		else
			k = attributKnoten("H_" .. i, x, y, winkel, true)
			k.Kreuz = true
		end
	else
		k = kleinerKnoten("H_" .. i, x, y, winkel)
	end
	herz[i] = k
end
for i = 0, 23 do
	verbinden(herz[i], herz[(i + 1) % 24])
end

---------------------------------------------------------------------
-- 2. SPEICHEN (12 Stück, alle 30°) und 3. QUERWEGE
---------------------------------------------------------------------
local speichen = {} -- speichen[s][j] = Knoten (j = 0 ist der Herzkreis)
for s = 0, 11 do
	local winkel = -90 + s * 30
	local liste = { [0] = herz[s * 2] }
	for j = 1, SPEICHEN_KNOTEN do
		-- Nebenspeichen (zwischen zwei Bereichen) sind etwas kürzer
		if s % 2 == 1 and j == SPEICHEN_KNOTEN then
			break
		end
		local x, y = punkt(winkel, HERZ_RADIUS + j * SCHRITT)
		local id = "S_" .. s .. "_" .. j
		local k
		if table.find(QUERWEG_STUFEN, j) then
			k = attributKnoten(id, x, y, winkel, false)
			k.Kreuz = true
		elseif s % 2 == 1 and j % 3 == 2 then
			k = attributKnoten(id, x, y, winkel, false)
		else
			k = kleinerKnoten(id, x, y, winkel)
		end
		liste[j] = k
		verbinden(liste[j - 1], k)
	end
	speichen[s] = liste
end

-- Querwege: Kreisbögen zwischen den Kreuzungen benachbarter Speichen
for _, j in QUERWEG_STUFEN do
	local radius = HERZ_RADIUS + j * SCHRITT
	local zwischen = math.floor(radius * math.rad(30) / 58) -- so viele Knoten passen auf den Bogen
	for s = 0, 11 do
		local a, b = speichen[s][j], speichen[(s + 1) % 12][j]
		local vorher = a
		for i = 1, zwischen - 1 do
			local winkel = -90 + s * 30 + 30 * i / zwischen
			local x, y = punkt(winkel, radius)
			local k = kleinerKnoten("W_" .. j .. "_" .. s .. "_" .. i, x, y, winkel)
			verbinden(vorher, k)
			vorher = k
		end
		verbinden(vorher, b)
	end
end

---------------------------------------------------------------------
-- 4. KNOTENGRUPPEN (in jedem Feld zwischen zwei Speichen eine)
--   Band 1 (innen):  Kreis aus 8 Knoten, 1 bedeutender Knoten in der Mitte
--   Band 2 (Mitte):  Kreis aus 10 Knoten, 2 bedeutende Knoten
--   Band 3 (außen):  Kreis aus 12 Knoten, 3 bedeutende Knoten im Dreieck
---------------------------------------------------------------------
local BAENDER = {
	{ innen = 0, aussen = 4, ring = 42, anzahl = 8, bedeutend = 1 },
	{ innen = 4, aussen = 8, ring = 66, anzahl = 10, bedeutend = 2 },
	{ innen = 8, aussen = 12, ring = 78, anzahl = 12, bedeutend = 3 },
}
local naechsterBedeutend = {} -- pro Bereich: welcher bedeutende Knoten als Nächstes dran ist
for _, b in bereiche do
	naechsterBedeutend[b] = 0
end

-- nächster Knoten einer Speiche zu einem Punkt (nur zwischen zwei Stufen)
local function naechsterAufSpeiche(s, x, y, vonJ, bisJ)
	local bester, besterAbstand = nil, math.huge
	for j = vonJ, bisJ do
		local k = speichen[s][j]
		if k then
			local d = (k.x - x) ^ 2 + (k.y - y) ^ 2
			if d < besterAbstand then
				bester, besterAbstand = k, d
			end
		end
	end
	return bester
end

local gruppenNummer = 0
for bandNr, band in BAENDER do
	for s = 0, 11 do
		gruppenNummer += 1
		local g = gruppenNummer
		-- Mitte des Feldes, mit etwas Zufall, damit es natürlicher aussieht
		local winkel = -90 + s * 30 + 15 + (zufall() - 0.5) * 4
		local radius = HERZ_RADIUS + (band.innen + band.aussen) / 2 * SCHRITT + (zufall() - 0.5) * 20
		local mx, my = punkt(winkel, radius)
		local b = bereichFuer(winkel)
		local drehung = zufall() * 360

		-- Der Kreis aus kleinen Knoten
		local ring = {}
		for i = 0, band.anzahl - 1 do
			local w = drehung + i * 360 / band.anzahl
			local x, y = mx + math.cos(math.rad(w)) * band.ring, my + math.sin(math.rad(w)) * band.ring
			local k
			if i == 0 and bandNr == 3 then
				k = attributKnoten("G_" .. g .. "_" .. i, x, y, winkel, false)
			else
				k = kleinerKnoten("G_" .. g .. "_" .. i, x, y, winkel)
			end
			ring[i + 1] = k
		end
		for i = 1, #ring do
			verbinden(ring[i], ring[(i % #ring) + 1])
		end

		-- Der nächste Ringknoten zu einem Punkt
		local function ringNaechster(x, y)
			local bester, besterAbstand = ring[1], math.huge
			for _, k in ring do
				local d = (k.x - x) ^ 2 + (k.y - y) ^ 2
				if d < besterAbstand then
					bester, besterAbstand = k, d
				end
			end
			return bester
		end

		-- Bedeutende Knoten in der Mitte
		local innen = {}
		local abstandInnen = if band.bedeutend == 1 then 0 elseif band.bedeutend == 2 then band.ring * 0.36 else band.ring * 0.42
		for i = 1, band.bedeutend do
			local w = drehung + 90 + i * 360 / band.bedeutend
			local x, y = mx + math.cos(math.rad(w)) * abstandInnen, my + math.sin(math.rad(w)) * abstandInnen
			naechsterBedeutend[b] += 1
			local daten = b.bedeutend[((naechsterBedeutend[b] - 1) % #b.bedeutend) + 1]
			local k = neu("G_" .. g .. "_K" .. i, daten[1], x, y, daten[2], "kern")
			k.Gruppe = g
			innen[i] = k
		end
		if band.bedeutend == 1 then
			-- ein bedeutender Knoten: mit zwei gegenüberliegenden Ringknoten verbunden
			verbinden(innen[1], ring[1])
			verbinden(innen[1], ring[band.anzahl // 2 + 1])
		else
			for i, k in innen do
				-- nach außen zum Ring ...
				local rx, ry = mx + (k.x - mx) * 3, my + (k.y - my) * 3
				verbinden(k, ringNaechster(rx, ry))
				-- ... und zum nächsten bedeutenden Knoten (nicht ganz geschlossen)
				if i < #innen then
					verbinden(k, innen[i + 1])
				end
			end
		end

		-- Zugänge: zu beiden Speichen links und rechts des Feldes
		for _, seite in { s, (s + 1) % 12 } do
			local sw = -90 + seite * 30
			-- Punkt auf der Speiche, auf Höhe der Gruppenmitte
			local px, py = punkt(sw, radius)
			local vonRing = ringNaechster(px, py)
			local ziel = naechsterAufSpeiche(seite, vonRing.x, vonRing.y, band.innen, band.aussen)
			if ziel then
				kette("G_" .. g .. "_Z" .. seite, vonRing, ziel, winkel)
			end
		end

		table.insert(gruppen, { x = mx, y = my, radius = band.ring, bereich = b.name, band = bandNr })
	end
end

---------------------------------------------------------------------
-- 5. REGELKNOTEN ganz außen
---------------------------------------------------------------------
for _, r in REGEL_PLAETZE do
	local s = ((r[1] + 90) // 30) % 12
	local ende = speichen[s][SPEICHEN_KNOTEN]
	local x, y = punkt(r[1], REGEL_RADIUS)
	local k = neu("Regel_" .. r[2], r[3], x, y, {}, "regel")
	k.Regel = r[2]
	kette("Regel_" .. r[2] .. "_Weg", ende, k, r[1])
end

---------------------------------------------------------------------
-- NACHSCHLAGE-TABELLEN
---------------------------------------------------------------------
Passivbaum.Knoten = {}
Passivbaum.Liste = knoten
Passivbaum.Nachbarn = {}
Passivbaum.Verbindungen = verbindungen
Passivbaum.Gruppen = gruppen
Passivbaum.HerzRadius = HERZ_RADIUS
Passivbaum.Querwege = {}
for _, j in QUERWEG_STUFEN do
	table.insert(Passivbaum.Querwege, HERZ_RADIUS + j * SCHRITT)
end
Passivbaum.Radius = REGEL_RADIUS + 40
for _, k in knoten do
	assert(not Passivbaum.Knoten[k.Id], "Doppelte Knoten-Id: " .. k.Id)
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

-- Passen gespeicherte Knoten noch zu diesem Baum? (Nach einem Umbau des Baums
-- gibt es alte Knoten nicht mehr. Dann bekommt der Spieler alle Punkte zurück.)
function Passivbaum.gueltig(gewaehlt)
	for id in gewaehlt do
		local k = Passivbaum.Knoten[id]
		if not k or k.Art == "start" then
			return false
		end
	end
	return true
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
