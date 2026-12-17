-- Tests für die Aufstiegsklassen ohne Studio:
--   python3 tests/buendeln.py . tests/test_aufstieg.luau > /tmp/aufstieg.luau && luau /tmp/aufstieg.luau
-- Prüft die Daten (8 Aufstiegsklassen, Bäume, Nachbarn, Texte), die Regeln zum Verteilen
-- (erreichbar, gültig, Punkte) und dass Werte.berechnen die Knoten und Mechaniken richtig einrechnet.

-- JSON für die Attrappe (nur Listen aus Texten, mehr brauchen Werte und Aufstieg nicht)
local HS = game:GetService("HttpService")
HS.JSONEncode = function(_, liste)
	local teile = {}
	for _, v in liste do
		table.insert(teile, '"' .. tostring(v) .. '"')
	end
	return "[" .. table.concat(teile, ",") .. "]"
end
HS.JSONDecode = function(_, text)
	if string.sub(text, 1, 1) == "{" then
		return {}
	end
	local liste = {}
	for wort in string.gmatch(text, '"([^"]*)"') do
		table.insert(liste, wort)
	end
	return liste
end

local Aufstieg = require(RS.Aufstieg)
local Einstellungen = require(RS.Einstellungen)
local Items = require(RS.Items)
local Werte = require(RS.Werte)

local fehler = 0
local function pruefe(bedingung, text)
	if not bedingung then
		fehler += 1
		print("FEHLER: " .. text)
	end
end

-- DATEN ----------------------------------------------------------------
pruefe(#Aufstieg.Liste == 8, "es sollen 8 Aufstiegsklassen sein")
local mechanik = {}
for _, n in Aufstieg.Mechaniken do
	mechanik[n] = true
end
for _, k in Einstellungen.Klassen do
	pruefe(#Aufstieg.fuerKlasse(k.Id) == 2, k.Id .. " braucht genau 2 Aufstiegsklassen")
end
local knotenZahl = 0
for _, a in Aufstieg.Liste do
	pruefe(Werte.klasse(a.Klasse) ~= nil, a.Id .. ": Klasse gibt es nicht")
	pruefe(#a.KnotenListe == 13, a.Id .. ": 1 Start + 12 Knoten erwartet, sind " .. #a.KnotenListe)
	for _, k in a.KnotenListe do
		knotenZahl += 1
		pruefe(k.x >= 0 and k.x <= Aufstieg.BREITE and k.y >= 0 and k.y <= Aufstieg.HOEHE, k.Id .. " liegt außerhalb der Zeichnung")
		for art in k.Werte do
			pruefe(Items.Mods[art] ~= nil, k.Id .. ": unbekannter Wert " .. art)
			pruefe(Items.modText({ A = art, W = k.Werte[art] }) ~= "?", k.Id .. ": kein Text für " .. art)
		end
		for name in k.A do
			pruefe(mechanik[name], k.Id .. ": unbekannte Mechanik " .. name)
		end
		if k.Art == "gross" then
			pruefe(#k.Text > 0, k.Id .. ": bedeutender Knoten ohne Text")
			pruefe(next(k.A) ~= nil or next(k.Werte) ~= nil, k.Id .. ": bedeutender Knoten ohne Wirkung")
		end
		for _, n in k.Nachbarn do
			local nk = Aufstieg.Knoten[n]
			pruefe(nk ~= nil and table.find(nk.Nachbarn, k.Id) ~= nil, k.Id .. ": Nachbar " .. n .. " nicht beidseitig")
		end
	end
end
print("Knoten: " .. knotenZahl)

-- REGELN ---------------------------------------------------------------
local a = Aufstieg.NachId.Koloss
local m = {}
pruefe(Aufstieg.erreichbar("Koloss_1_1", m, "Koloss"), "erster Knoten am Start muss erreichbar sein")
pruefe(not Aufstieg.erreichbar("Koloss_1_2", m, "Koloss"), "zweiter Knoten darf ohne ersten nicht erreichbar sein")
pruefe(not Aufstieg.erreichbar("Schattenklinge_1_1", m, "Koloss"), "Knoten fremder Aufstiegsklasse darf nicht gehen")
m["Koloss_1_1"] = true
pruefe(Aufstieg.erreichbar("Koloss_1_2", m, "Koloss"), "zweiter Knoten nach dem ersten erreichbar")
pruefe(Aufstieg.gueltig(m, "Koloss"), "Kette ab Start ist gültig")
pruefe(not Aufstieg.gueltig({ Koloss_1_3 = true }, "Koloss"), "lose Knoten sind ungültig")
pruefe(Aufstieg.punkteGesamt(0) == 0 and Aufstieg.punkteGesamt(4) == 8 and Aufstieg.punkteGesamt(9) == 8, "Punkte 0/8/8")
pruefe(Aufstieg.anzahl(Aufstieg.menge({ "Koloss_1_1", "Koloss_S", "Unsinn", "Schattenklinge_1_1" }, "Koloss")) == 1, "menge filtert")
local ok = Aufstieg.pruefungOffen(1, { Freigeschaltet = 1, Stufe = 1, Pruefungen = 0 })
pruefe(not ok, "Prüfung 1 vor dem zweiten Boss gesperrt")
ok = Aufstieg.pruefungOffen(1, { Freigeschaltet = 3, Stufe = 1, Pruefungen = 0 })
pruefe(ok, "Prüfung 1 nach dem zweiten Boss offen")
ok = Aufstieg.pruefungOffen(3, { Freigeschaltet = 5, Stufe = 40, Pruefungen = 1 })
pruefe(not ok, "Prüfung 3 braucht Prüfung 2")
for nr, p in Aufstieg.Pruefungen do
	pruefe(Einstellungen.Level[p.Level] ~= nil, "Prüfung " .. nr .. ": Gebiet fehlt")
end

-- WERTE ----------------------------------------------------------------
-- Ein Spieler als Attrappe: nur Attribute
local function spieler(attribute)
	return {
		GetAttribute = function(_, n)
			return attribute[n]
		end,
	}
end
local ohne = Werte.berechnen(spieler({ Klasse = "Waechter", Stufe = 10, Passiv = "[]", Inventar = "[]", Ausruestung = "{}" }))
local alleKoloss = {}
for _, k in a.KnotenListe do
	if k.Art ~= "start" and k.Zweig == 1 then
		table.insert(alleKoloss, k.Id)
	end
end
local s = spieler({
	Klasse = "Waechter", Stufe = 10, Passiv = "[]", Inventar = "[]", Ausruestung = "{}",
	Aufstieg = "Koloss", AufstiegPassiv = HS:JSONEncode(alleKoloss), Pruefungen = 2,
})
local mit = Werte.berechnen(s)
pruefe(mit.A_LebenMehr == 15, "Riesenwuchs: 15 % mehr Leben, ist " .. tostring(mit.A_LebenMehr))
pruefe(mit.Leben > ohne.Leben * 1.15, "Leben mit Koloss-Zweig muss deutlich höher sein")
pruefe(mit.Ruestung > ohne.Ruestung * 1.4, "Rüstung mit Fels in der Brandung höher")
pruefe(mit.A_WenigerKoerper == 10, "Fels in der Brandung: 10 % weniger Körperschaden")
pruefe(Werte.freieAufstiegspunkte(s) == 0, "4 Knoten bei 2 Prüfungen = 0 frei")
-- falsche Klasse: Aufstieg zählt nicht
local falsch = Werte.berechnen(spieler({
	Klasse = "Runenwirker", Stufe = 10, Passiv = "[]", Inventar = "[]", Ausruestung = "{}",
	Aufstieg = "Koloss", AufstiegPassiv = HS:JSONEncode(alleKoloss), Pruefungen = 2,
}))
pruefe(falsch.A_LebenMehr == 0, "Aufstieg einer fremden Klasse darf nicht wirken")
-- Dunkler Pakt: mehr Schaden und weniger Leben
local pakt = Werte.berechnen(spieler({
	Klasse = "Aschenrufer", Stufe = 10, Passiv = "[]", Inventar = "[]", Ausruestung = "{}",
	Aufstieg = "Aschenpriester", AufstiegPassiv = HS:JSONEncode({ "Aschenpriester_3_1", "Aschenpriester_3_2", "Aschenpriester_3_3", "Aschenpriester_3_4" }), Pruefungen = 2,
}))
pruefe(pakt.MehrSchaden == 15, "Dunkler Pakt: 15 % mehr Schaden, ist " .. tostring(pakt.MehrSchaden))
for name, wert in mit do
	pruefe(type(wert) == "number" and wert == wert, "Wert " .. name .. " ist keine Zahl")
end

if fehler == 0 then
	print("ALLES OK: Aufstiegsklassen")
else
	print(fehler .. " Fehler")
end
