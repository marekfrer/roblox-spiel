-- Tests für Runensteine, Verstärkungen und Fassungen ohne Studio:
--   python3 tests/buendeln.py . tests/test_edelsteine.luau > /tmp/edel.luau && luau /tmp/edel.luau
-- Prüft: Werte jedes Skills mit jeder passenden Verstärkung, Schleifen, Stufe erhöhen,
-- Fassungen, Qualität, Familien-Regel, alte Spielstände und Drop-Würfel.

local Skills = require(marke("Skills"))
local Edelsteine = require(marke("Edelsteine"))

local function istZahl(x, was)
	assert(type(x) == "number" and x == x and x > -1e9 and x < 1e9, was .. ": keine gültige Zahl: " .. tostring(x))
end
local fehler = 0
local function pruefe(bedingung, text)
	if not bedingung then
		fehler += 1
		print("FEHLER: " .. text)
	end
end

-- 1) Daten vollständig
for _, id in Skills.Reihenfolge do
	local def = Skills.Liste[id]
	pruefe(def ~= nil, "Skill fehlt: " .. id)
	pruefe(def.Typ ~= nil and def.Tags ~= nil and def.Elemente ~= nil, "Skill unvollständig: " .. id)
end
local anzahlV = 0
for id, v in Skills.Verstaerkungen do
	anzahlV += 1
	pruefe(table.find(Skills.VerstaerkungReihenfolge, id) ~= nil, "Verstärkung fehlt in Reihenfolge: " .. id)
	pruefe(v.Rang and v.Rang >= 1 and v.Rang <= 3, "Rang fehlt: " .. id)
end
pruefe(anzahlV == #Skills.VerstaerkungReihenfolge, "Reihenfolge hat doppelte/fehlende Einträge")

-- 2) Werte: jeder Skill, jede Stufe, mit jeder passenden Verstärkung und allen zusammen
local kombis = 0
for _, id in Skills.Reihenfolge do
	for _, stufe in { 1, 10, 20 } do
		local alle = {}
		for _, vid in Skills.VerstaerkungReihenfolge do
			if Skills.passt(id, vid) then
				local w = Skills.werte(id, stufe, { vid }, 20)
				kombis += 1
				istZahl(w.MehrFaktor, id .. "+" .. vid .. " MehrFaktor")
				istZahl(w.Mana, id .. "+" .. vid .. " Mana")
				pruefe(w.MehrFaktor > 0, id .. "+" .. vid .. ": Schaden <= 0")
				pruefe(w.TempoFaktor > 0, id .. "+" .. vid .. ": Tempo <= 0")
				if w.Radius then
					pruefe(w.Radius > 0, id .. "+" .. vid .. ": Radius <= 0")
				end
				pruefe(type(Skills.werteText(w)) == "string", "werteText")
				table.insert(alle, vid)
			end
		end
		local w = Skills.werte(id, stufe, alle, 0)
		istZahl(w.MehrFaktor, id .. " alle Verstärkungen")
	end
end
-- Familie: Mehrfachgeschoss I + II zählen nur einmal
local einzeln = Skills.werte("Glutgeschoss", 1, { "Mehrfachgeschoss" })
local doppelt = Skills.werte("Glutgeschoss", 1, { "Mehrfachgeschoss", "Mehrfachgeschoss2" })
pruefe(einzeln.Anzahl == 3 and doppelt.Anzahl == 3, "Familien-Regel in Skills.werte")
-- Qualität: 20 % = 20 % mehr Schaden
local ohne, mit = Skills.werte("Klingenhieb", 1, {}, 0), Skills.werte("Klingenhieb", 1, {}, 20)
pruefe(math.abs(mit.MehrFaktor / ohne.MehrFaktor - 1.2) < 1e-6, "Qualität wirkt nicht richtig")
-- Nachhall III
pruefe(Skills.werte("Wirbelklinge", 1, { "Nachhall3" }).NachhallFaktor == 0.8, "Nachhall III Faktor")

-- 3) Alte Spielstände: Fassungen aus der alten Stufe
pruefe(Skills.fassungen({ S = 1, E = 0, V = {} }) == 2, "alter Skill Stufe 1 -> 2 Fassungen")
pruefe(Skills.fassungen({ S = 8, E = 0, V = { "a", "b", "c" } }) == 3, "alter Skill Stufe 8 -> 3 Fassungen")
pruefe(Skills.fassungen({ S = 1, F = 5 }) == 5, "F = 5")
pruefe(Skills.fassungen({ S = 1, F = 99 }) == 5, "F zu groß")

-- 4) Schleifen
local beutel = { R1 = 1, R12 = 1, V1 = 1, V3 = 1 }
local skills = { Klingenhieb = Skills.neuerEintrag(1) }
local ok, grund = Edelsteine.runeSchleifen(beutel, skills, 1, "Funkenschwarm", 40)
pruefe(not ok and grund, "Funkenschwarm (ab 11) aus Stufe 1 darf nicht gehen")
ok = Edelsteine.runeSchleifen(beutel, skills, 1, "Klingenhieb", 40)
pruefe(not ok, "doppelter Skill darf nicht gehen")
ok = Edelsteine.runeSchleifen(beutel, skills, 12, "Funkenschwarm", 10)
pruefe(ok and skills.Funkenschwarm.S == Edelsteine.hoechsteStufe(10), "Funkenschwarm aus Stufe 12, Stufe begrenzt durch Charakter")
pruefe(beutel.R12 == nil, "R12 verbraucht")
pruefe(#Edelsteine.skillsZumSchleifen(skills, 1) > 0, "Auswahl für Stufe 1 leer")

-- 5) Stufe erhöhen
beutel = { R2 = 1, R5 = 1 }
skills = { Klingenhieb = Skills.neuerEintrag(1) }
ok = Edelsteine.stufeErhoehen(beutel, skills, "Klingenhieb", 1)
pruefe(not ok, "Stufe 2 braucht Charakterstufe 3")
ok = Edelsteine.stufeErhoehen(beutel, skills, "Klingenhieb", 60)
pruefe(ok and skills.Klingenhieb.S == 2 and beutel.R2 == nil and beutel.R5 == 1, "kleinster passender Stein wird verbraucht")
for _ = 1, 3 do
	Edelsteine.stufeErhoehen(beutel, skills, "Klingenhieb", 60)
end
pruefe(skills.Klingenhieb.S == 3, "R5 hebt nur um 1 (2 -> 3), dann fehlen Steine")

-- 6) Verstärkungen schleifen
local verst = {}
beutel = { V1 = 2, V3 = 1 }
ok = Edelsteine.verstSchleifen(beutel, verst, 1, "Vernichtung")
pruefe(not ok, "Rang III aus Rang I darf nicht gehen")
ok = Edelsteine.verstSchleifen(beutel, verst, 3, "Mehrfachgeschoss")
pruefe(ok and #verst == 1, "Rang I aus Rang III geht")
ok = Edelsteine.verstSchleifen(beutel, verst, 1, "Mehrfachgeschoss")
pruefe(not ok, "doppelte Verstärkung darf nicht gehen")
Edelsteine.verstSchleifen(beutel, verst, 1, "Mehrfachgeschoss2")
Edelsteine.verstSchleifen(beutel, { "x" }, 1, "Glutfunke") -- egal
pruefe(Edelsteine.anzahl(beutel, "V1") <= 1, "V1 verbraucht")

-- 7) Fassungen und Qualität
beutel = { Meissel1 = 1, Meissel2 = 1, Schleifstaub = 5 }
skills = { Glutgeschoss = Skills.neuerEintrag(1) }
ok = Edelsteine.fassungHinzu(beutel, skills, "Glutgeschoss")
pruefe(ok and Skills.fassungen(skills.Glutgeschoss) == 3, "Meißel I: 2 -> 3")
ok = Edelsteine.fassungHinzu(beutel, skills, "Glutgeschoss")
pruefe(ok and Skills.fassungen(skills.Glutgeschoss) == 4, "Meißel II: 3 -> 4")
ok = Edelsteine.fassungHinzu(beutel, skills, "Glutgeschoss")
pruefe(not ok, "ohne Meißel III kein 5.")
for _ = 1, 6 do
	Edelsteine.qualitaetErhoehen(beutel, skills, "Glutgeschoss")
end
pruefe(skills.Glutgeschoss.Q == 20 and beutel.Schleifstaub == 1, "Qualität endet bei 20 %")

-- 8) Verstärkung einsetzen
verst = { "Mehrfachgeschoss", "Mehrfachgeschoss2", "Glutfunke", "Blutdurst" }
skills = { Glutgeschoss = Skills.neuerEintrag(1), Klingenhieb = Skills.neuerEintrag(1) }
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 1, "Mehrfachgeschoss")
pruefe(ok, "Mehrfachgeschoss einsetzen")
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 2, "Mehrfachgeschoss2")
pruefe(not ok, "gleiche Familie in einem Skill darf nicht gehen")
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 1, "Mehrfachgeschoss2")
pruefe(ok and skills.Glutgeschoss.V[1] == "Mehrfachgeschoss2", "Familie in derselben Fassung austauschen geht")
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 3, "Glutfunke")
pruefe(not ok, "Fassung 3 gibt es noch nicht")
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 2, "Glutfunke")
pruefe(ok and #skills.Glutgeschoss.V == 2, "zweite Fassung")
ok = Edelsteine.verstEinsetzen(skills, verst, "Klingenhieb", 1, "Glutfunke")
pruefe(ok and #skills.Glutgeschoss.V == 1 and skills.Klingenhieb.V[1] == "Glutfunke", "Verstärkung wandert in anderen Skill")
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 1, "Blutdurst")
pruefe(not ok, "Blutdurst passt nicht zu Zauber")
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 1, "")
pruefe(ok and #skills.Glutgeschoss.V == 0, "Fassung leeren")
ok = Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 1, "Vernichtung")
pruefe(not ok, "nicht gefundene Verstärkung")
-- dieselbe Verstärkung innerhalb eines Skills umstecken
skills.Glutgeschoss.F = 3
Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 1, "Mehrfachgeschoss")
Edelsteine.verstEinsetzen(skills, verst, "Glutgeschoss", 2, "Mehrfachgeschoss")
pruefe(#skills.Glutgeschoss.V == 1, "Umstecken im selben Skill verdoppelt nicht")

-- 9) Drop-Würfel
local zufall = Random.new(7)
for stufe = 1, 12 do
	for _ = 1, 200 do
		local s = Edelsteine.runeStufeWuerfeln(stufe, zufall)
		pruefe(s >= 1 and s <= Skills.MaxStufe, "Rohstein-Stufe außerhalb: " .. s)
		local r = Edelsteine.rangWuerfeln(stufe, zufall)
		pruefe(r >= 1 and r <= 3, "Rang außerhalb")
		local ware = Edelsteine.wareWuerfeln(stufe, zufall)
		pruefe(Edelsteine.Waren[ware] ~= nil, "unbekannte Ware " .. tostring(ware))
	end
end
pruefe(Edelsteine.name("R5") == "Roher Runenstein (Stufe 5)", "Name R5")
pruefe(Edelsteine.name("V2") == "Roher Verstärkungsstein (Rang II)", "Name V2")

print(string.format("Edelsteine: %d Skills, %d Verstärkungen, %d Kombinationen geprüft, %d Fehler",
	#Skills.Reihenfolge, anzahlV, kombis, fehler))
assert(fehler == 0, "Tests fehlgeschlagen")
