-- Atlas.luau (ModuleScript, Server UND Gerät)
-- Der ATLAS ist die Karte des Endspiels (Reiter "Endspiel" auf der Weltkarte, Taste N).
-- Er besteht aus vielen KNOTEN, die durch Wege verbunden sind. Jeder Knoten ist ein Gebiet.
--   * Am Anfang ist nur der Startknoten offen.
--   * Schließt du einen Knoten mit einer Karte ab, werden alle Nachbarn offen.
--   * Manche Knoten haben einen KARTENBOSS (Totenkopf). Sie geben Atlaspunkte.
--   * Drei FESTUNGEN liegen tief im Atlas. Ihre Wächter tragen je einen KERNSPLITTER.
--   * Wer alle drei Kernsplitter hat, kann den WELTENRISS betreten: den Endboss.
-- Die Knoten werden mit einem festen Zufalls-Startwert erzeugt: Der Atlas sieht immer gleich aus,
-- auf dem Server genauso wie auf dem Gerät.
--
-- Fortschritt des Spielers (Attribut "Atlas", JSON):
--   { F = { 1, 5, 7 }      -- abgeschlossene Knoten
--     K = { 41, 44 }       -- besiegte Festungen (= Kernsplitter)
--     B = { Fund = 2 }     -- gekaufte Atlas-Boni (Name = Rang)
--     E = 0 }              -- wie oft der Endboss besiegt wurde

local Atlas = {}

Atlas.BREITE = 820 -- Zeichenfläche auf der Weltkarte (Pixel)
Atlas.HOEHE = 600
Atlas.FREI_AB = 5 -- Endspiel öffnet sich, wenn "Freigeschaltet" mindestens so groß ist (= Glutkönig besiegt)

-- Landschaften: Welches Gebiet aus Akt I liefert die Bausteine (Boden, Monster, Licht, Deko)
Atlas.Landschaften = {
	Felder = { Level = 1, Farbe = Color3.fromRGB(150, 128, 66) },
	Moor = { Level = 2, Farbe = Color3.fromRGB(60, 110, 100) },
	Hoehle = { Level = 3, Farbe = Color3.fromRGB(110, 100, 150) },
	Glut = { Level = 4, Farbe = Color3.fromRGB(190, 70, 40) },
}
Atlas.Formen = { "Pfad", "Ring", "Raute", "U" }

local NAMEN = {
	Felder = {
		A = { "Verdorrte", "Stille", "Verlassene", "Rote", "Graue", "Bleiche" },
		B = { "Äcker", "Weiden", "Höfe", "Hügel", "Mühlen", "Gräben", "Stoppeln" },
	},
	Moor = {
		A = { "Faulende", "Nebelnde", "Ertrunkene", "Grüne", "Kalte", "Stumme" },
		B = { "Sümpfe", "Senken", "Tümpel", "Marschen", "Gräber", "Schilfe", "Weiher" },
	},
	Hoehle = {
		A = { "Glitzernde", "Tiefe", "Hallende", "Finstere", "Hohle", "Vergessene" },
		B = { "Stollen", "Grotten", "Schächte", "Klüfte", "Kammern", "Adern", "Gänge" },
	},
	Glut = {
		A = { "Brennende", "Schwarze", "Glühende", "Rußige", "Berstende", "Heiße" },
		B = { "Schmieden", "Gräben", "Mauern", "Kessel", "Halden", "Essen", "Krater" },
	},
}

-- Die drei Festungen (eigene Namen und Wächter)
Atlas.Festungen = {
	{ Name = "Aschenbastion", Land = "Glut", Boss = "Varkul, Hüter der Asche", Element = "Glut",
		Farbe = Color3.fromRGB(80, 25, 20), Augen = Color3.fromRGB(255, 150, 40), Angriffe = { "Feuerflaeche", "Bodenlinie", "Sprung", "Glutspalt", "Glutsaeulen", "Hammerschlag", "Adds" } },
	{ Name = "Frostzitadelle", Land = "Hoehle", Boss = "Ysmira, die Eiserne Stille", Element = "Frost",
		Farbe = Color3.fromRGB(70, 90, 120), Augen = Color3.fromRGB(150, 230, 255), Angriffe = { "Salve", "Stampfer", "Kristallregen", "Kristallstern", "Sprung", "Adds", "Bodenlinie" } },
	{ Name = "Moorfeste", Land = "Moor", Boss = "Grauzahn, der Ertrunkene König", Element = "Koerper",
		Farbe = Color3.fromRGB(50, 66, 48), Augen = Color3.fromRGB(170, 255, 140), Angriffe = { "Stampfer", "Sumpfblasen", "Moorgriff", "Flutwelle", "Salve", "Adds", "Sprung" } },
}
Atlas.Endboss = {
	Name = "Morvath, der Weltenfresser", Ort = "Der Weltenriss", Land = "Glut", Element = "Glut",
	Farbe = Color3.fromRGB(40, 20, 45), Augen = Color3.fromRGB(255, 60, 200),
	-- Angriffsnamen aus Bosse.luau (unbekannte Namen werden dort zu "Stampfer")
	Angriffe = { "Feuerflaeche", "Sprung", "Salve", "Bodenlinie", "Meteorschauer", "Lavawelle", "Doppelschnitt", "Faecherschnitt", "Adds" },
	Stufe = 18, -- kämpft wie eine Karte der Stufe 18 (über dem Maximum der Karten)
}

---------------------------------------------------------------------
-- ATLAS-BONI: Atlaspunkte gibt es für Kartenbosse (1), Festungen (2) und den Endboss (3).
-- Jeder Bonus hat Ränge; ein Rang kostet 1 Punkt.
---------------------------------------------------------------------
Atlas.Boni = {
	{ Id = "Fund", Name = "Kartenkunde", Text = "+15% Chance, Karten zu finden", Raenge = 3, Wert = 15 },
	{ Id = "Hoch", Name = "Aufstieg", Text = "+8% Chance, dass gefundene Karten eine Stufe höher sind", Raenge = 3, Wert = 8 },
	{ Id = "Menge", Name = "Plünderer", Text = "+5% Beutemenge in Karten", Raenge = 3, Wert = 5 },
	{ Id = "Seltenheit", Name = "Schatzsucher", Text = "+6% Beuteseltenheit in Karten", Raenge = 3, Wert = 6 },
	{ Id = "Gold", Name = "Goldader", Text = "+12% Gold in Karten", Raenge = 3, Wert = 12 },
	{ Id = "Erfahrung", Name = "Weisheit der Tiefe", Text = "+6% Erfahrung in Karten", Raenge = 3, Wert = 6 },
	{ Id = "Gruppen", Name = "Dichte Welt", Text = "+8% Monster pro Gruppe (mehr Beute!)", Raenge = 3, Wert = 8 },
	{ Id = "Versuch", Name = "Zweite Chance", Text = "+1 Versuch in jeder Karte", Raenge = 1, Wert = 1 },
	{ Id = "Selten", Name = "Edle Karten", Text = "+10% Chance, dass gefundene Karten selten sind", Raenge = 2, Wert = 10 },
}
function Atlas.bonus(id)
	for _, b in Atlas.Boni do
		if b.Id == id then
			return b
		end
	end
	return nil
end

---------------------------------------------------------------------
-- KNOTEN ERZEUGEN (fester Zufall)
-- Knoten: { id, x, y, spalte, land, form, name, boss (true/false), festung (1–3 oder nil),
--           endboss (true/nil), start (true/nil), nachbarn = { ids }, abstand (Wege vom Start), empfohlen }
---------------------------------------------------------------------
local SPALTEN = 9 -- Spalten zwischen Start und Weltenriss
local z = Random.new(4711)
local knoten = {}
local spalten = {} -- [spalte] = { ids }

local function neuerKnoten(x, y, spalte)
	local k = { id = #knoten + 1, x = x, y = y, spalte = spalte, nachbarn = {} }
	table.insert(knoten, k)
	spalten[spalte] = spalten[spalte] or {}
	table.insert(spalten[spalte], k.id)
	return k
end
local function verbinden(a, b)
	if a == b or table.find(a.nachbarn, b.id) then
		return
	end
	table.insert(a.nachbarn, b.id)
	table.insert(b.nachbarn, a.id)
end

-- Start ganz links
local start = neuerKnoten(46, Atlas.HOEHE / 2, 0)
start.start = true

-- Spalten 1..SPALTEN mit 4 bis 6 Knoten, leicht verwackelt
for s = 1, SPALTEN do
	local anzahl = if s <= 1 then 3 elseif s <= 2 then 4 else z:NextInteger(5, 6)
	local x0 = 46 + s * 76
	for i = 1, anzahl do
		local y = (i - 0.5) / anzahl * (Atlas.HOEHE - 70) + 35
		neuerKnoten(x0 + z:NextNumber(-16, 16), y + z:NextNumber(-22, 22), s)
	end
end
-- Weltenriss ganz rechts
local riss = neuerKnoten(46 + (SPALTEN + 1) * 76 - 10, Atlas.HOEHE / 2, SPALTEN + 1)
riss.endboss = true

-- Wege: jeder Knoten mit dem nächstgelegenen der Spalte davor, oft noch mit einem zweiten,
-- und manchmal mit dem Nachbarn darüber in der gleichen Spalte
local function naechste(k, liste, anzahl)
	local sortiert = table.clone(liste)
	table.sort(sortiert, function(a, b)
		return math.abs(knoten[a].y - k.y) < math.abs(knoten[b].y - k.y)
	end)
	local ergebnis = {}
	for i = 1, math.min(anzahl, #sortiert) do
		table.insert(ergebnis, knoten[sortiert[i]])
	end
	return ergebnis
end
for s = 1, SPALTEN + 1 do
	for _, id in spalten[s] do
		local k = knoten[id]
		local vorher = spalten[s - 1]
		local wie = if k.endboss then 0 elseif z:NextNumber() < 0.45 then 2 else 1
		if k.endboss then
			-- Der Weltenriss ist mit den drei mittleren Knoten der letzten Spalte verbunden
			for _, n in naechste(k, vorher, 3) do
				verbinden(k, n)
			end
		else
			for _, n in naechste(k, vorher, wie) do
				verbinden(k, n)
			end
		end
	end
	-- jeder Knoten der Spalte davor braucht mindestens einen Weg nach rechts
	if s <= SPALTEN then
		for _, id in spalten[s - 1] do
			local k = knoten[id]
			local rechts = false
			for _, n in k.nachbarn do
				if knoten[n].spalte == s then
					rechts = true
				end
			end
			if not rechts then
				verbinden(k, naechste(k, spalten[s], 1)[1])
			end
		end
		-- Querwege innerhalb der Spalte
		for i = 1, #spalten[s] - 1 do
			if z:NextNumber() < 0.3 then
				verbinden(knoten[spalten[s][i]], knoten[spalten[s][i + 1]])
			end
		end
	end
end

-- Landschaft je nach Lage: oben links Felder, unten links Moor, oben rechts Höhle, unten rechts Glut
for _, k in knoten do
	local rechts = k.x + z:NextNumber(-90, 90) > Atlas.BREITE * 0.5
	local unten = k.y + z:NextNumber(-80, 80) > Atlas.HOEHE * 0.5
	k.land = if rechts then (if unten then "Glut" else "Hoehle") else (if unten then "Moor" else "Felder")
	k.form = Atlas.Formen[z:NextInteger(1, #Atlas.Formen)]
end
start.land = "Felder"

-- Abstand vom Start (Breitensuche) → empfohlene Kartenstufe
do
	start.abstand = 0
	local schlange = { start }
	local kopf = 1
	while kopf <= #schlange do
		local k = schlange[kopf]
		kopf += 1
		for _, n in k.nachbarn do
			local nk = knoten[n]
			if not nk.abstand then
				nk.abstand = k.abstand + 1
				table.insert(schlange, nk)
			end
		end
	end
	for _, k in knoten do
		k.empfohlen = math.clamp(1 + math.floor((k.abstand or 0) * 1.6), 1, 16)
	end
end

-- Festungen: in den hinteren Spalten oben, unten und in der Mitte
do
	local plaetze = { { SPALTEN - 2, "oben" }, { SPALTEN - 1, "unten" }, { SPALTEN, "mitte" } }
	for nr, platz in plaetze do
		local liste = spalten[platz[1]]
		table.sort(liste, function(a, b)
			return knoten[a].y < knoten[b].y
		end)
		local k = if platz[2] == "oben" then knoten[liste[1]] elseif platz[2] == "unten" then knoten[liste[#liste]] else knoten[liste[math.ceil(#liste / 2)]]
		if k.festung then
			k = knoten[liste[math.ceil(#liste / 2) + 1]] or k
		end
		k.festung = nr
		k.land = Atlas.Festungen[nr].Land
		k.form = "Raute"
		k.name = Atlas.Festungen[nr].Name
	end
end

-- Kartenbosse auf etwa jedem vierten Knoten (nicht Start, nicht Festungen)
for _, k in knoten do
	if not k.start and not k.festung and not k.endboss and k.spalte >= 1 and z:NextNumber() < 0.24 then
		k.boss = true
	end
end

-- Namen
do
	local benutzt = {}
	for _, k in knoten do
		if k.start then
			k.name = "Erster Schritt"
		elseif k.endboss then
			k.name = Atlas.Endboss.Ort
			k.land = Atlas.Endboss.Land
			k.form = "Raute"
		elseif not k.name then
			local n = NAMEN[k.land]
			for _ = 1, 30 do
				local name = n.A[z:NextInteger(1, #n.A)] .. " " .. n.B[z:NextInteger(1, #n.B)]
				if not benutzt[name] then
					k.name = name
					break
				end
			end
			k.name = k.name or ("Gebiet " .. k.id)
			benutzt[k.name] = true
		end
	end
end

Atlas.Knoten = knoten
Atlas.StartId = start.id
Atlas.EndbossId = riss.id

---------------------------------------------------------------------
-- REGELN (gleich auf Server und Gerät)
---------------------------------------------------------------------

-- Fortschritt aufräumen: fehlende Teile ergänzen
function Atlas.stand(daten)
	daten = if typeof(daten) == "table" then daten else {}
	daten.F = daten.F or {}
	daten.K = daten.K or {}
	daten.B = daten.B or {}
	daten.E = daten.E or 0
	return daten
end

function Atlas.abgeschlossen(stand, id)
	return table.find(stand.F, id) ~= nil
end

-- Darf man diesen Knoten betreten? (Start oder Nachbar eines abgeschlossenen Knotens)
-- Der Weltenriss braucht zusätzlich alle drei Kernsplitter.
function Atlas.offen(stand, id)
	local k = knoten[id]
	if not k then
		return false
	end
	if k.endboss and #stand.K < #Atlas.Festungen then
		return false
	end
	if k.start or Atlas.abgeschlossen(stand, id) then
		return true
	end
	for _, n in k.nachbarn do
		if Atlas.abgeschlossen(stand, n) then
			return true
		end
	end
	return false
end

-- Sichtbar = offen, abgeschlossen oder Nachbar von etwas Offenem (dahinter liegt Nebel)
function Atlas.sichtbar(stand, id)
	if Atlas.offen(stand, id) then
		return true
	end
	for _, n in knoten[id].nachbarn do
		if Atlas.offen(stand, n) and Atlas.abgeschlossen(stand, n) then
			return true
		end
	end
	return false
end

-- Atlaspunkte: verdient und schon ausgegeben
function Atlas.punkte(stand)
	local verdient = 0
	for _, id in stand.F do
		local k = knoten[id]
		if k and k.boss then
			verdient += 1
		end
	end
	verdient += #stand.K * 2
	verdient += math.min(stand.E, 3) * 3
	local ausgegeben = 0
	for _, rang in stand.B do
		ausgegeben += rang
	end
	return verdient, ausgegeben
end

-- Summe eines Bonus (z. B. Atlas.bonusWert(stand, "Fund") = 30 bei Rang 2)
function Atlas.bonusWert(stand, id)
	local b = Atlas.bonus(id)
	return if b then (stand.B[id] or 0) * b.Wert else 0
end

return Atlas
