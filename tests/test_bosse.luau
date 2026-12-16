-- Tests für die Bosskämpfe ohne Studio:
--   python3 tests/buendeln.py . tests/test_bosse.luau > /tmp/bosse.luau && luau /tmp/bosse.luau
-- Ruft jeden Angriff jedes Bosses einmal in jeder Phase auf (mit Attrappen für Effekte, Kampf usw.)
-- und prüft, dass dabei keine Fehler passieren und alle Angaben gültige Zahlen/Vektoren sind.
-- Dazu: Phasenwechsel, Boss ohne eigenen Eintrag (Endspiel) und die einzigartigen Boss-Items.

TweenInfo = { new = function() return {} end }
NumberSequenceKeypoint = { new = function(...) return { ... } end }
ColorSequenceKeypoint = NumberSequenceKeypoint

local function istV3(v, was) assert(typeof(v) == "Vector3", was .. ": kein Vector3, sondern " .. typeof(v)) end
local function istZahl(x, was) assert(type(x) == "number" and x == x and x > -1e9 and x < 1e9, was .. ": keine gültige Zahl: " .. tostring(x)) end
local function istPlus(x, was) istZahl(x, was); assert(x > 0, was .. " muss größer als 0 sein: " .. tostring(x)) end

local zaehle = {}
local function merke(name) zaehle[name] = (zaehle[name] or 0) + 1 end

ERSATZ.Effekte = setmetatable({}, { __index = function(_, name)
	return function(...) merke("Effekte." .. name) end
end })
ERSATZ.Gefahren = {
	spielerListe = function() return {} end,
	kreisAngriff = function(mitte, radius, dauer, schaden, element)
		merke("kreis"); istV3(mitte, "Kreis-Mitte"); istPlus(radius, "Kreis-Radius"); istPlus(dauer, "Kreis-Dauer"); istPlus(schaden, "Kreis-Schaden")
		assert(type(element) == "string", "Kreis-Element fehlt")
		return {}
	end,
	linienAngriff = function(start, richtung, breite, laenge, dauer, schaden, element)
		merke("linie"); istV3(start, "Linie-Start"); istV3(richtung, "Linie-Richtung"); assert(richtung.Magnitude > 0.01, "Linie ohne Richtung")
		istPlus(breite, "Linie-Breite"); istPlus(laenge, "Linie-Länge"); istPlus(dauer, "Linie-Dauer"); istPlus(schaden, "Linie-Schaden")
		assert(type(element) == "string", "Linie-Element fehlt")
	end,
	kegelAngriff = function(spitze, richtung, radius, winkel, dauer, schaden, element)
		merke("kegel"); istV3(spitze, "Kegel-Spitze"); istV3(richtung, "Kegel-Richtung"); istPlus(radius, "Kegel-Radius")
		istPlus(winkel, "Kegel-Winkel"); istPlus(dauer, "Kegel-Dauer"); istPlus(schaden, "Kegel-Schaden")
	end,
	ringAngriff = function(mitte, innen, aussen, dauer, schaden, element)
		merke("ring"); istV3(mitte, "Ring-Mitte"); istZahl(innen, "Ring-innen"); istPlus(aussen, "Ring-außen")
		assert(aussen > innen, "Ring: außen muss größer als innen sein"); istPlus(dauer, "Ring-Dauer"); istPlus(schaden, "Ring-Schaden")
	end,
	flaeche = function(cf, groesse, element, dauer, schaden)
		merke("flaeche"); assert(typeof(cf) == "CFrame", "Fläche braucht CFrame"); istV3(groesse, "Flächen-Größe")
		istPlus(dauer, "Flächen-Dauer"); istPlus(schaden, "Flächen-Schaden"); assert(element == "Glut" or element == "Frost" or element == "Sturm", "Flächen-Element: " .. tostring(element))
		return Instance.new("Part")
	end,
	geschoss = function(start, richtung, tempo, schaden)
		merke("geschoss"); istV3(start, "Geschoss-Start"); istV3(richtung, "Geschoss-Richtung"); istPlus(tempo, "Geschoss-Tempo"); istPlus(schaden, "Geschoss-Schaden")
	end,
}
ERSATZ.Kampf = { spielerTreffen = function(_, schaden) istPlus(schaden, "Treffer-Schaden"); return schaden end }
ERSATZ.Zustaende = { tempoAktualisieren = function() end, handlungsunfaehig = function() return false end, aktiv = function() return false end }

local ZIEL = Instance.new("Part")
rawset(ZIEL, "CFrame", CFrame.new(10, 103, 12))
ZIEL.Parent = Instance.new("Model") -- die Angriffe prüfen, ob das Ziel noch da ist
local SPIELER = { Name = "Test" }
ERSATZ.MonsterBauer = {
	angriffZeigen = function(_, art, dauer) merke("ausholen"); assert(type(art) == "string"); istPlus(dauer, "Aushol-Dauer") end,
	naechsterSpieler = function() return ZIEL, SPIELER, 14 end,
	erstellen = function(pos, d, ordner)
		merke("gehilfe"); istV3(pos, "Gehilfe-Ort"); assert(type(d.Name) == "string", "Gehilfe ohne Name")
		istPlus(d.Leben, "Gehilfe-Leben"); istPlus(d.Schaden, "Gehilfe-Schaden"); istPlus(d.Tempo, "Gehilfe-Tempo")
		local m = Instance.new("Model"); m.Parent = ordner; return m
	end,
}
local gefallen = {}
ERSATZ.Beute = { itemObjektFallenLassen = function(pos, item) istV3(pos, "Beute-Ort"); table.insert(gefallen, item) end }

local Einstellungen = require({ _modul = "Einstellungen" })
local BossDaten = require({ _modul = "BossDaten" })
local Bosse = require({ _modul = "Bosse" })
local Items = require({ _modul = "Items" })

-- Einen Test-Boss bauen (Model mit Wurzel und Humanoid)
local function bossBauen(name)
	local monster = Instance.new("Model")
	local wurzel = Instance.new("Part")
	wurzel.Name = "HumanoidRootPart"
	wurzel.Size = Vector3.new(7.2, 9.6, 4.8)
	wurzel.CFrame = CFrame.new(0, 3.36 + 4.8 + 100, -20)
	wurzel:SetAttribute("Beinhoehe", 3.36)
	wurzel.Parent = monster
	monster.PrimaryPart = wurzel
	local h = Instance.new("Humanoid")
	h.MaxHealth, h.Health = 10000, 10000
	h.MoveTo = function() end
	h.Parent = monster
	local def = {
		Name = name, Leben = 10000, Schaden = 20, Groesse = Einstellungen.BossGroesse, Element = "Glut", Stufe = 2,
		Farbe = Color3.fromRGB(100, 50, 30), Augen = Color3.fromRGB(255, 200, 50), BossLebenFaktor = 12, BossSchadenFaktor = 1.6,
		Angriffe = { "Stampfer", "Bodenlinie", "Sprung", "Salve", "Adds", "Feuerflaeche" },
	}
	local ordner = Instance.new("Folder")
	-- Parent erst NACH steuern setzen: sonst liefe die Hauptschleife in der Attrappe endlos
	Bosse.steuern(monster, def, { mitte = Vector3.new(0, 100, 0), radius = 38, ordner = ordner, spieler = SPIELER })
	monster.Parent = ordner
	return monster, h, def
end

local fehler = 0
local function versuch(was, f, ...)
	local ok, e = pcall(f, ...)
	if not ok then
		fehler += 1
		print("FEHLER " .. was .. ": " .. tostring(e))
	end
end

-- 1) Jeder Angriff jedes Bosses, in jeder Phase
local namen = {}
for name in BossDaten.Bosse do table.insert(namen, name) end
table.sort(namen)
for _, name in namen do
	local daten = BossDaten.Bosse[name]
	local monster, h = bossBauen(name)
	assert(monster:GetAttribute("BossTitel") == daten.Titel, "Titel fehlt am Boss")
	local T = Bosse._fuerTests
	local alle = {}
	for phase, liste in daten.Angriffe do
		for _, a in liste do
			assert(T.angriffe[a], name .. ": unbekannter Angriff '" .. a .. "' in Phase " .. phase)
			alle[a] = true
		end
	end
	for nr = 2, 3 do
		local p = daten.Phasen[nr]
		assert(p, name .. ": Phase " .. nr .. " fehlt")
		assert(T.angriffe[p.Angriff], name .. ": unbekannter Phasenangriff " .. tostring(p.Angriff))
		versuch(name .. " Phasenwechsel " .. nr, T.phasenwechsel, nr)
	end
	local anzahl = 0
	for a in alle do
		versuch(name .. " " .. a, T.angriffe[a], ZIEL)
		anzahl += 1
	end
	assert(#daten.Beute >= 1, name .. " hat keine Beute")
	print(string.format("%-18s %d Angriffe ok, Phase jetzt %d", name, anzahl, monster:GetAttribute("Phase")))
end

-- 2) Alle Angriffe einmal (auch die, die kein Boss nutzt), Boss ohne Eintrag (Endspiel)
do
	local monster = bossBauen("Unbekannter Endboss")
	local T = Bosse._fuerTests
	for a, f in T.angriffe do versuch("Endboss " .. a, f, ZIEL) end
	versuch("Endboss Phasenwechsel 2", T.phasenwechsel, 2)
	versuch("Endboss Phasenwechsel 3", T.phasenwechsel, 3)
	assert(monster:GetAttribute("BossTitel") == "", "Endboss sollte keinen Titel haben")
	print("Boss ohne eigenen Eintrag ok")
end

-- 3) Einzigartige Items
local BossBeute = require({ _modul = "BossBeute" })
for _, name in namen do
	for _, vorlage in BossDaten.Bosse[name].Beute do
		for stufe = 1, 4 do
			local item = BossBeute.itemBauen(vorlage, stufe)
			assert(item.Einzigartig and item.Seltenheit == 4 and item.Name == vorlage.Name, "Item falsch: " .. vorlage.Name)
			assert(Items.Basen[item.Typ], "unbekannte Item-Art " .. item.Typ)
			local basisGefunden = false
			for _, b in Items.Basen[item.Typ] do if b[1] == vorlage.Basis then basisGefunden = true end end
			assert(basisGefunden, vorlage.Name .. ": Grundtyp '" .. vorlage.Basis .. "' gibt es nicht bei " .. item.Typ)
			istPlus(item.Grund, vorlage.Name .. " Grundwert")
			for _, m in item.Mods do
				assert(Items.Mods[m.A], vorlage.Name .. ": unbekannte Eigenschaft " .. m.A)
				assert(not string.find(Items.modText(m), "+-", 1, true), "Text mit +-: " .. Items.modText(m))
			end
		end
	end
end
-- Erster Sieg: immer ein Item
BossBeute.fallenLassen(Vector3.new(0, 0, 0), SPIELER, "Der Erntebrecher", BossDaten.Bosse["Der Erntebrecher"], 1)
assert(#gefallen == 1 and gefallen[1].Einzigartig, "Erster Sieg sollte ein einzigartiges Item bringen")
print("Einzigartige Items ok (" .. #namen .. " Bosse)")

-- 4) Die neuen Bodenwarnungen (echtes Effekte.luau): Fächer und Ring bauen ohne Fehler
do
	ERSATZ.Effekte = nil
	local Effekte = require({ _modul = "Effekte" })
	local vorher = zaehler.teile
	versuch("Warnung Kegel", Effekte.warnungKegel, Vector3.new(0, 100, 0), Vector3.new(1, 0, 0.3), 16, 140, 1)
	versuch("Warnung Kegel (nach hinten)", Effekte.warnungKegel, Vector3.new(5, 100, 5), Vector3.new(0, 0, 1), 10, 360, 1)
	versuch("Warnung Ring", Effekte.warnungRing, Vector3.new(0, 100, 0), 7, 44, 1.6)
	versuch("Meteor", Effekte.meteor, Vector3.new(0, 100, 0), 1.3, Color3.fromRGB(255, 140, 40), 3)
	print(string.format("Bodenwarnungen ok (%d Teile)", zaehler.teile - vorher))
end

local teile = {}
for k, v in zaehle do table.insert(teile, k .. "=" .. v) end
table.sort(teile)
print("Aufrufe: " .. table.concat(teile, " "))
print(if fehler == 0 then "ALLE BOSSTESTS OK" else ("FEHLER: " .. fehler))
