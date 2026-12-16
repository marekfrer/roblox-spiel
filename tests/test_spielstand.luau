-- Test für Spielstand.luau (zentrales Speichersystem). Läuft ohne Studio:
--   python3 tests/spielstand_buendeln.py . > /tmp/spielstand.luau && luau /tmp/spielstand.luau

local fehler = 0
local function pruefe(bedingung, text)
	if bedingung then
		print("  ok    " .. text)
	else
		fehler += 1
		print("  FEHLER " .. text)
	end
end

Spielstand.WARTEN_FAKTOR = 0
local function frisch()
	local ds = neuerSpeicher()
	local sich = neuerSpeicher()
	Spielstand._speicherSetzen(ds, sich)
	verzoegert = {}
	return ds, sich
end

print("1) Neuer Spieler")
local ds, sich = frisch()
local p = neuerSpieler(1)
local ok, daten = Spielstand.laden(p)
pruefe(ok and daten == nil, "neuer Spieler lädt ohne Daten")
pruefe(ds.daten.Spieler_1.Sitzung.Job == "server-A", "Spielstand ist für diesen Server belegt")
pruefe(p:GetAttribute("Speicherstatus") == "ok", "Status ok")
Spielstand.anwenden(p, daten)
pruefe(p:GetAttribute("Stufe") == 1 and p:GetAttribute("Inventar") == "[]", "Startwerte gesetzt")

print("2) Speichern (Autosave)")
p:SetAttribute("Stufe", 7)
p:SetAttribute("Inventar", '[{"Id":"x1"}]')
p:SetAttribute("Atlas", '{"F":[1,2]}')
p.gold.Value = 345
pruefe(Spielstand.speichern(p, "auto"), "Autosave klappt")
local d = ds.daten.Spieler_1
pruefe(d.Stufe == 7 and d.Gold == 345 and d.Atlas == '{"F":[1,2]}', "Werte stehen im Speicher")
pruefe(d.Version == Spielstand.VERSION, "Versionsnummer gespeichert")
pruefe(d.Sitzung and d.Sitzung.Job == "server-A", "Sitzung bleibt belegt")
pruefe(p:GetAttribute("ZuletztGespeichert") ~= nil, "Zeitpunkt für die Anzeige gesetzt")

print("3) Verlassen")
pruefe(Spielstand.speichern(p, "verlassen"), "Speichern beim Verlassen klappt")
pruefe(ds.daten.Spieler_1.Sitzung == nil, "Sitzung freigegeben")
pruefe(Spielstand._zustand[p] == nil, "Zustand aufgeräumt")
local vorher = ds.schreibvorgaenge
pruefe(not Spielstand.speichern(p, "verlassen"), "zweites Verlassen-Speichern wird übersprungen")
pruefe(ds.schreibvorgaenge == vorher, "nichts doppelt geschrieben")

print("4) Wieder beitreten")
local p2 = neuerSpieler(1)
ok, daten = Spielstand.laden(p2)
pruefe(ok and daten and daten.Stufe == 7 and daten.Gold == 345, "Fortschritt ist wieder da")
pruefe(sich.daten.Spieler_1 and sich.daten.Spieler_1.Stufe == 7, "Sicherungskopie angelegt")
Spielstand.anwenden(p2, daten)
pruefe(p2:GetAttribute("Inventar") == '[{"Id":"x1"}]', "Inventar angewendet")
pruefe(p2:GetAttribute("Karten") == "[]", "fehlendes Feld bekommt Startwert")

print("5) Alter Spielstand (Version 1)")
ds, sich = frisch()
ds.daten.Spieler_2 = { Stufe = 12, Gold = 50, Ausgeruestet = "w9", Ausruestung = "{}", Inventar = '[{"Id":"w9"}]' }
local p3 = neuerSpieler(2)
ok, daten = Spielstand.laden(p3)
pruefe(ok and daten.Version == Spielstand.VERSION, "auf neue Version gehoben")
pruefe(daten.Ausgeruestet == nil, "altes Feld entfernt")
pruefe(daten.Ausruestung == '{"Waffe":"w9"}', "alte Waffe in Ausrüstung übernommen: " .. tostring(daten.Ausruestung))
pruefe(daten.Stufe == 12, "übrige Werte bleiben")

print("6) Spielstand aus neuerer Version")
ds = frisch()
ds.daten.Spieler_3 = { Version = 99, Stufe = 30 }
local p4 = neuerSpieler(3)
ok = Spielstand.laden(p4)
pruefe(not ok and p4:GetAttribute("Speicherstatus") == "fehler", "wird nicht geladen")
Spielstand.anwenden(p4, nil)
pruefe(not Spielstand.speichern(p4, "auto"), "und NICHT überschrieben")
pruefe(ds.daten.Spieler_3.Stufe == 30 and ds.daten.Spieler_3.Sitzung == nil, "Speicher unverändert")

print("7) Wiederholungen bei Fehlern")
ds = frisch()
local p5 = neuerSpieler(5)
ds.fehlerNoch = 2
ok = Spielstand.laden(p5)
pruefe(ok and ds.aufrufe == 3, "Laden klappt nach 2 Fehlern im 3. Versuch")
Spielstand.anwenden(p5, nil)
ds.fehlerNoch = 3
pruefe(Spielstand.speichern(p5, "auto"), "Speichern klappt nach 3 Fehlern im 4. Versuch")
ds.fehlerNoch = 10
pruefe(not Spielstand.speichern(p5, "auto"), "zu viele Fehler: nicht gespeichert")
pruefe(p5:GetAttribute("Speicherstatus") == "fehler", "Status zeigt Fehler")
ds.fehlerNoch = 0
pruefe(Spielstand.speichern(p5, "auto") and p5:GetAttribute("Speicherstatus") == "ok", "danach geht es wieder")

print("8) Studio ohne API-Zugriff")
ds = frisch()
ds.fehlerNoch = 99
ds.fehlerText = "403: StudioAccessToApisNotAllowed"
local p6 = neuerSpieler(6)
ok = Spielstand.laden(p6)
pruefe(not ok and ds.aufrufe == 1, "nur ein Versuch, kein sinnloses Warten")
pruefe(p6:GetAttribute("Speicherstatus") == "aus", "Status 'aus' für die Anzeige")

print("9) Sitzungs-Sperre")
ds = frisch()
ds.daten.Spieler_7 = { Version = 2, Stufe = 4, Sitzung = { Job = "server-B", Zeit = os.time() } }
local p7 = neuerSpieler(7)
ok, daten = Spielstand.laden(p7)
pruefe(ok and ds.aufrufe == 5, "wartet auf den anderen Server, übernimmt erst in der 5. Runde")
pruefe(ds.daten.Spieler_7.Sitzung.Job == "server-A", "jetzt gehört er diesem Server")
ds = frisch()
ds.daten.Spieler_7 = { Version = 2, Stufe = 4, Sitzung = { Job = "server-B", Zeit = os.time() - 1000 } }
ok = Spielstand.laden(neuerSpieler(7))
pruefe(ok and ds.aufrufe == 1, "abgelaufene Sperre wird sofort übernommen")

print("10) Anderer Server hat übernommen")
ds = frisch()
local p8 = neuerSpieler(8)
Spielstand.laden(p8)
Spielstand.anwenden(p8, nil)
ds.daten.Spieler_8 = { Version = 2, Stufe = 20, Sitzung = { Job = "server-C", Zeit = os.time() } }
pruefe(not Spielstand.speichern(p8, "auto"), "speichert nicht über den anderen Server")
pruefe(ds.daten.Spieler_8.Stufe == 20, "neuerer Stand bleibt erhalten")
pruefe(p8:GetAttribute("Speicherstatus") == "gesperrt", "Status 'gesperrt'")
pruefe(not Spielstand.speichern(p8, "verlassen"), "auch beim Verlassen nicht")

print("11) Bald speichern nach wichtigen Ereignissen")
ds = frisch()
local p9 = neuerSpieler(9)
Spielstand.laden(p9)
Spielstand.anwenden(p9, nil)
Spielstand.beobachten(p9)
local schreib = ds.schreibvorgaenge
p9:SetAttribute("Inventar", '[{"Id":"a"}]')
p9:SetAttribute("Material", '{"Funkenstaub":3}')
p9:SetAttribute("Stufe", 2)
pruefe(#verzoegert == 1, "drei Änderungen = ein geplanter Speichervorgang")
pruefe(verzoegert[1].s >= Spielstand.BALD_SEKUNDEN, "mit Wartezeit")
verzoegerteAusfuehren()
pruefe(ds.schreibvorgaenge == schreib + 1 and ds.daten.Spieler_9.Material == '{"Funkenstaub":3}', "danach gespeichert")
p9:SetAttribute("Mana", 5)
pruefe(#verzoegert == 0, "unwichtige Werte lösen nichts aus")

print("12) Herunterfahren")
ds = frisch()
local liste = {}
for i = 20, 24 do
	local sp = neuerSpieler(i)
	Spielstand.laden(sp)
	Spielstand.anwenden(sp, nil)
	sp:SetAttribute("Stufe", i)
	table.insert(liste, sp)
end
Spielstand.allesSpeichern(liste)
local alle = true
for i = 20, 24 do
	local e = ds.daten["Spieler_" .. i]
	alle = alle and e.Stufe == i and e.Sitzung == nil
end
pruefe(alle, "alle 5 Spieler gespeichert und freigegeben")

print("13) Alle Felder haben Startwerte und landen im Speicher")
local d2 = Spielstand.sammeln(neuerSpieler(99))
local fehlt = {}
for name in Spielstand.FELDER do
	if d2[name] == nil then table.insert(fehlt, name) end
end
pruefe(#fehlt == 0, "kein Feld fehlt " .. table.concat(fehlt, ","))
for _, name in Spielstand.WICHTIG do
	pruefe(Spielstand.FELDER[name] ~= nil, "WICHTIG-Feld wird auch gespeichert: " .. name)
end

print("")
if fehler == 0 then
	print("ALLES OK")
else
	print(fehler .. " FEHLER")
	error("Test fehlgeschlagen")
end
