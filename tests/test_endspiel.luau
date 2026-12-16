-- Test für das Endspiel: Atlas-Netz, Karten würfeln und zufällige Kartengebiete bauen
local Einstellungen = require({ _modul = "Einstellungen" })
local GebietBau = require({ _modul = "GebietBau" })
local Atlas = require({ _modul = "Atlas" })
local Karten = require({ _modul = "Karten" })

-- 1) ATLAS: alle Knoten vom Start erreichbar, 3 Festungen, Endboss, eindeutige Namen
local n = #Atlas.Knoten
local festungen, bosse, namen = 0, 0, {}
for _, k in Atlas.Knoten do
	assert(k.abstand, "Knoten " .. k.id .. " nicht erreichbar")
	assert(#k.nachbarn > 0, "Knoten ohne Weg: " .. k.id)
	assert(Atlas.Landschaften[k.land], "Landschaft fehlt: " .. tostring(k.land))
	assert(not namen[k.name], "Name doppelt: " .. k.name)
	namen[k.name] = true
	if k.festung then festungen += 1 end
	if k.boss then bosse += 1 end
	assert(k.x >= 0 and k.x <= Atlas.BREITE and k.y >= 0 and k.y <= Atlas.HOEHE, "Knoten außerhalb: " .. k.id)
end
assert(festungen == 3, "Festungen: " .. festungen)
local riss = Atlas.Knoten[Atlas.EndbossId]
print(string.format("Atlas: %d Knoten, %d Kartenbosse, %d Festungen, Weltenriss %d Wege, Abstand %d", n, bosse, festungen, #riss.nachbarn, riss.abstand))

-- Regeln: am Anfang nur Start (und nicht der Riss) offen
local stand = Atlas.stand({})
local offen = 0
for _, k in Atlas.Knoten do if Atlas.offen(stand, k.id) then offen += 1 end end
assert(offen == 1, "Am Anfang offen: " .. offen)
table.insert(stand.F, Atlas.StartId)
offen = 0
for _, k in Atlas.Knoten do if Atlas.offen(stand, k.id) then offen += 1 end end
print("Nach dem Start offen: " .. offen)
-- alles abschließen ohne Festungen: Riss bleibt zu
for _, k in Atlas.Knoten do if not k.endboss then table.insert(stand.F, k.id) end end
assert(not Atlas.offen(stand, Atlas.EndbossId), "Riss ohne Splitter offen!")
for _, k in Atlas.Knoten do if k.festung then table.insert(stand.K, k.id) end end
assert(Atlas.offen(stand, Atlas.EndbossId), "Riss mit Splittern zu!")
local verdient = Atlas.punkte(stand)
print("Atlaspunkte, wenn alles geschafft: " .. verdient)
print("ATLAS OK")

-- 2) KARTEN würfeln
for stufe = 1, Karten.MaxStufe do
	for s = 1, 3 do
		local k = Karten.wuerfeln(stufe, s)
		assert(Karten.gueltig(k))
		local w = Karten.werte(k)
		local anzahl = #k.M
		assert((s == 1 and anzahl == 0) or (s == 2 and anzahl >= 1 and anzahl <= 2) or (s == 3 and anzahl >= 3), "Falsche Anzahl Eigenschaften")
		for _, m in k.M do assert(Karten.modText(m) ~= "?", "Text fehlt") end
		local gl, fr = false, false
		for _, m in k.M do if m.A == "Glut" then gl = true elseif m.A == "Frost" then fr = true end end
		assert(not (gl and fr), "Glut und Frost zusammen")
		assert(#Karten.beschreibung(k) >= 1)
		local _ = w
	end
end
local probe = Karten.wuerfeln(8, 3)
print("Beispielkarte: " .. Karten.name(probe))
for _, z in Karten.beschreibung(probe) do print("   " .. z) end
print("KARTEN OK")

-- 3) KARTENGEBIETE: jede Landschaft mit jeder Form an einem Kartenplatz bauen
local fehler = 0
local nr = 0
for landName, land in Atlas.Landschaften do
	for _, form in Atlas.Formen do
		nr += 1
		local basis = Einstellungen.Level[land.Level]
		local L = table.clone(basis)
		L.Aussehen = table.clone(basis.Aussehen)
		L.Form = form
		L.Startwert = 1000 + nr * 13
		L.Ursprung = Vector3.new(1400 * (8 + (nr % 6) + 1), 100, 0)
		L.Boss = { Name = "Testboss" }
		local ok, g = pcall(GebietBau.bauen, 100 + nr, L)
		if not ok then
			print("FEHLER " .. landName .. "/" .. form .. ": " .. tostring(g))
			fehler += 1
		else
			assert(g.bereich and g.bereich.groesse, "bereich fehlt")
			assert(g.karte, "Grundriss fehlt")
			assert(math.abs(g.start.X - L.Ursprung.X) < 400, "Start liegt nicht beim Ursprung")
			print(string.format("Karte %-6s %-5s Lager=%d Schätze=%d Kontrollpunkte=%d Bereich=%.0fx%.0f",
				landName, form, #g.lager, #g.schaetze, g.kontrollpunkteGesamt, g.bereich.groesse.X, g.bereich.groesse.Z))
		end
	end
end
print(fehler == 0 and "KARTENGEBIETE OK" or ("FEHLER: " .. fehler))
