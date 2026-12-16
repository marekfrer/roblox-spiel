-- Skills.luau
-- Alle Fertigkeiten ("Skills") und ihre Verstärkungen. Liegt in ReplicatedStorage, weil
-- der Server (Ausführen, Schaden) und das Gerät (Leiste, Fertigkeiten-Fenster) es brauchen.
--
-- EIGENES SYSTEM "RUNENSTEINE":
--   * Jeder Skill ist ein Runenstein. Neue Runensteine lassen Monster fallen (oder der Händler verkauft sie).
--   * Skills gehören keiner Klasse: Jeder kann jeden Skill auf einen der 6 Plätze der Leiste legen.
--   * Ein Skill in der Leiste wächst mit: Er bekommt dieselbe Erfahrung wie der Charakter.
--     Stufe 1 bis 10, jede Stufe macht ihn stärker.
--   * Verstärkungen verändern einen Skill (mehr Geschosse, größere Fläche, Glut dazu …).
--     Stufe 1 = 1 Platz für eine Verstärkung, ab Stufe 4 = 2 Plätze, ab Stufe 7 = 3 Plätze.
--     Jede Verstärkung darf pro Charakter nur in EINEM Skill stecken. Das zwingt zu Entscheidungen.
--
-- Wörter, die oft vorkommen:
--   Faktor   = so viel mal der Grundschaden (W_Schaden) des Charakters
--   Elemente = woraus der Schaden besteht: Koerper, Glut, Frost, Sturm (Anteile, zusammen 1)
--   Tags     = Schlagworte, z. B. "Geschoss" oder "Flaeche". Verstärkungen passen nur zu bestimmten Tags.
--   Wucht    = wie stark der Treffer die Betäubungsleiste füllt

local Skills = {}

Skills.MaxStufe = 10
Skills.PlaetzeLeiste = 6
-- Tasten der 6 Plätze (nur für die Anzeige, die Eingabe steht in Leiste.client.luau)
Skills.Tasten = { "LMT", "RMT", "Q", "E", "R", "F" }

-- Farben der Elemente (für Effekte und Anzeige)
Skills.ElementFarben = {
	Koerper = Color3.fromRGB(230, 220, 200),
	Glut = Color3.fromRGB(255, 138, 43),
	Frost = Color3.fromRGB(127, 227, 240),
	Sturm = Color3.fromRGB(191, 227, 255),
}
Skills.ElementNamen = { Koerper = "Körper", Glut = "Glut", Frost = "Frost", Sturm = "Sturm" }

---------------------------------------------------------------------
-- DIE SKILLS
-- Typ sagt dem Server, WIE der Skill wirkt (siehe SkillDienst.server.luau):
--   Hieb      = Schlag vor sich (Hitbox-Kasten), 3er-Combo
--   Wirbel    = Drehung, trifft alles ringsum
--   Stoss     = Schlag auf den Boden vor sich, Fläche, bricht Rüstung
--   Sprint    = Satz nach vorne, trifft alles auf dem Weg
--   Geschoss  = fliegende Glutkugel, explodiert
--   Lanze     = schnelles Geschoss, fliegt durch Gegner hindurch
--   Kegel     = Welle in einem Kegel vor sich
--   Wand      = Feuerwand am Boden, brennt Gegner; Geschosse, die hindurchfliegen, nehmen Glut mit
--   Ruf       = Kriegsruf: stärkt dich, betäubt schwache Gegner in der Nähe
-- Farbe des Runensteins: rot = Kraft, grün = Gewandtheit, blau = Geist (nur zur Orientierung)
---------------------------------------------------------------------
Skills.Liste = {
	Klingenhieb = {
		Name = "Klingenhieb", Typ = "Hieb", Attribut = "Kraft",
		Tags = { "Angriff", "Nahkampf" },
		Beschreibung = "Schneller Schwerthieb. Der dritte Schlag einer Kette ist ein starker Finisher mit viel Wucht.",
		Faktor = 1.0, Elemente = { Koerper = 1 }, Mana = 0, Abklingzeit = 0, Dauer = 0.42,
		Reichweite = 7, Wucht = 1, ComboFaktor = 1.6, ComboWucht = 3,
	},
	Wirbelklinge = {
		Name = "Wirbelklinge", Typ = "Wirbel", Attribut = "Kraft",
		Tags = { "Angriff", "Nahkampf", "Flaeche" },
		Beschreibung = "Eine schnelle Drehung, trifft alle Gegner ringsum.",
		Faktor = 1.4, Elemente = { Koerper = 1 }, Mana = 16, Abklingzeit = 4, Dauer = 0.4,
		Radius = 12, Wucht = 1.5,
	},
	Erdstoss = {
		Name = "Erdstoß", Typ = "Stoss", Attribut = "Kraft",
		Tags = { "Angriff", "Nahkampf", "Flaeche" },
		Beschreibung = "Schwerer Schlag in den Boden vor dir. Viel Wucht, bricht die Rüstung der Getroffenen.",
		Faktor = 2.2, Elemente = { Koerper = 1 }, Mana = 20, Abklingzeit = 5, Dauer = 0.75, Aushol = 0.4,
		Radius = 9, Abstand = 8, Wucht = 4, Bricht = true,
	},
	Klingensprint = {
		Name = "Klingensprint", Typ = "Sprint", Attribut = "Gewandtheit",
		Tags = { "Angriff", "Nahkampf", "Bewegung" },
		Beschreibung = "Ein blitzschneller Satz nach vorne, der alle Gegner auf dem Weg schneidet.",
		Faktor = 1.3, Elemente = { Koerper = 1 }, Mana = 12, Abklingzeit = 3, Dauer = 0.3,
		Strecke = 16, Wucht = 1,
	},
	Glutgeschoss = {
		Name = "Glutgeschoss", Typ = "Geschoss", Attribut = "Geist",
		Tags = { "Zauber", "Geschoss", "Flaeche" },
		Beschreibung = "Eine Glutkugel, die beim Aufprall explodiert. Kann Gegner in Brand setzen.",
		Faktor = 1.3, Elemente = { Glut = 1 }, Mana = 10, Abklingzeit = 0.5, Dauer = 0.35,
		Radius = 6, Tempo = 90, Anzahl = 1, Wucht = 0.8,
	},
	Sturmlanze = {
		Name = "Sturmlanze", Typ = "Lanze", Attribut = "Gewandtheit",
		Tags = { "Zauber", "Geschoss" },
		Beschreibung = "Ein Blitzspeer, der durch alle Gegner in einer Linie fährt. Kann Gegner schocken.",
		Faktor = 1.1, Elemente = { Sturm = 1 }, Mana = 9, Abklingzeit = 0.4, Dauer = 0.3,
		Tempo = 150, Anzahl = 1, Wucht = 0.4, Schockchance = 15,
	},
	Frostwelle = {
		Name = "Frostwelle", Typ = "Kegel", Attribut = "Geist",
		Tags = { "Zauber", "Flaeche" },
		Beschreibung = "Eine Welle aus Eis im Kegel vor dir. Verlangsamt stark und friert Gegner schnell ein.",
		Faktor = 1.5, Elemente = { Frost = 1 }, Mana = 16, Abklingzeit = 2.5, Dauer = 0.45,
		Radius = 16, Winkel = 70, Wucht = 0.8, KaelteFaktor = 1.6,
	},
	Glutwall = {
		Name = "Glutwall", Typ = "Wand", Attribut = "Geist",
		Tags = { "Zauber", "Flaeche", "Dauer" },
		Beschreibung = "Eine Feuerwand vor dir. Gegner darin brennen. Geschosse, die hindurchfliegen, nehmen Glut mit (+40 % als Glut).",
		Faktor = 0.45, Elemente = { Glut = 1 }, Mana = 22, Abklingzeit = 6, Dauer = 0.5,
		Laenge = 16, Abstand = 10, WirkDauer = 5, Takt = 0.5, Wucht = 0.2,
	},
	Kriegsruf = {
		Name = "Kriegsruf", Typ = "Ruf", Attribut = "Kraft",
		Tags = { "Ruf", "Flaeche" },
		Beschreibung = "Ein Schrei, der dich 6 Sekunden stärkt (+25 % mehr Schaden, +50 % Wucht) und Gegner in der Nähe erschüttert.",
		Faktor = 0.5, Elemente = { Koerper = 1 }, Mana = 18, Abklingzeit = 12, Dauer = 0.5,
		Radius = 11, Wucht = 3, BuffDauer = 6,
	},
}

-- Reihenfolge für Listen in der Oberfläche
Skills.Reihenfolge = {
	"Klingenhieb", "Wirbelklinge", "Erdstoss", "Klingensprint", "Kriegsruf",
	"Glutgeschoss", "Sturmlanze", "Frostwelle", "Glutwall",
}

Skills.AttributFarben = {
	Kraft = Color3.fromRGB(200, 70, 60),
	Gewandtheit = Color3.fromRGB(90, 190, 90),
	Geist = Color3.fromRGB(90, 130, 230),
}

---------------------------------------------------------------------
-- VERSTÄRKUNGEN
-- Passt = Tags, von denen der Skill mindestens EINEN haben muss (leer = passt überall)
-- Mehr  = "mehr Schaden" in Prozent (wird malgenommen, nicht addiert, siehe Kampf.luau)
---------------------------------------------------------------------
Skills.Verstaerkungen = {
	Mehrfachgeschoss = { Name = "Mehrfachgeschoss", Passt = { "Geschoss" }, Text = "+2 Geschosse im Fächer, 25 % weniger Schaden", Anzahl = 2, Mehr = -25 },
	Springfunke = { Name = "Springfunke", Passt = { "Geschoss" }, Text = "Geschosse springen nach dem Treffer auf 2 weitere Gegner, 20 % weniger Schaden", Ketten = 2, Mehr = -20 },
	Durchschlag = { Name = "Durchschlag", Passt = { "Geschoss" }, Text = "Geschosse fliegen durch 2 Gegner hindurch", Durchschlag = 2 },
	WeiterRadius = { Name = "Weiter Radius", Passt = { "Flaeche" }, Text = "+35 % Wirkungsbereich, 25 % mehr Mana", Radius = 35, ManaProzent = 25 },
	Nachhall = { Name = "Nachhall", Passt = { "Flaeche" }, Text = "Die Fläche wirkt nach 0,5 s ein zweites Mal mit halbem Schaden", Nachhall = true },
	Glutfunke = { Name = "Glutfunke", Passt = {}, Text = "+25 % des Schadens zusätzlich als Glut, +20 % Brandchance", Dazu = { Glut = 0.25 }, Brandchance = 20 },
	Frostbiss = { Name = "Frostbiss", Passt = {}, Text = "+20 % des Schadens zusätzlich als Frost, Gegner frieren schneller ein", Dazu = { Frost = 0.2 }, KaelteFaktor = 1.5 },
	Sturmfunke = { Name = "Sturmfunke", Passt = {}, Text = "+20 % des Schadens zusätzlich als Sturm, +20 % Schockchance", Dazu = { Sturm = 0.2 }, Schockchance = 20 },
	Wuchtschlag = { Name = "Wuchtschlag", Passt = { "Nahkampf", "Ruf" }, Text = "+80 % Wucht, 10 % mehr Schaden", Wucht = 80, Mehr = 10 },
	RoheGewalt = { Name = "Rohe Gewalt", Passt = { "Angriff" }, Text = "35 % mehr Körperschaden, aber kein Elementarschaden", RoheGewalt = true },
	SchnelleHand = { Name = "Schnelle Hand", Passt = {}, Text = "20 % schneller, 20 % kürzere Abklingzeit, 10 % weniger Schaden", Tempo = 20, Abkling = -20, Mehr = -10 },
	Blutdurst = { Name = "Blutdurst", Passt = { "Angriff" }, Text = "3 % des Schadens als Leben zurück", Lebensraub = 3 },
	Zerschmettern = { Name = "Zerschmettern", Passt = {}, Text = "50 % mehr Schaden gegen betäubte, eingefrorene oder gebrochene Gegner", Zerschmettern = 50 },
}

Skills.VerstaerkungReihenfolge = {
	"Mehrfachgeschoss", "Springfunke", "Durchschlag", "WeiterRadius", "Nachhall", "Glutfunke",
	"Frostbiss", "Sturmfunke", "Wuchtschlag", "RoheGewalt", "SchnelleHand", "Blutdurst", "Zerschmettern",
}

---------------------------------------------------------------------
-- HILFSFUNKTIONEN
---------------------------------------------------------------------

-- Benötigte Erfahrung für die nächste Skill-Stufe
function Skills.erfahrungFuer(stufe)
	return math.floor(60 * stufe ^ 1.8)
end

-- Wie viele Verstärkungen passen in einen Skill dieser Stufe?
function Skills.verstPlaetze(stufe)
	return 1 + (if stufe >= 4 then 1 else 0) + (if stufe >= 7 then 1 else 0)
end

-- Hat der Skill einen dieser Tags?
function Skills.hatTag(skill, tag)
	return table.find(skill.Tags, tag) ~= nil
end

-- Passt eine Verstärkung zu einem Skill?
function Skills.passt(skillId, verstId)
	local skill, v = Skills.Liste[skillId], Skills.Verstaerkungen[verstId]
	if not skill or not v then
		return false
	end
	if #v.Passt == 0 then
		return true
	end
	for _, tag in v.Passt do
		if Skills.hatTag(skill, tag) then
			return true
		end
	end
	return false
end

-- Rechnet die Werte eines Skills aus (mit Stufe und Verstärkungen).
-- Gibt eine neue Tabelle zurück, das Original in Skills.Liste bleibt unverändert.
function Skills.werte(skillId, stufe, verstIds)
	local def = Skills.Liste[skillId]
	if not def then
		return nil
	end
	stufe = math.clamp(stufe or 1, 1, Skills.MaxStufe)
	local w = table.clone(def)
	w.Id = skillId
	w.Stufe = stufe
	w.Elemente = table.clone(def.Elemente)
	w.Mehr = { (stufe - 1) * 12 } -- jede Stufe: 12 % mehr Schaden (als eigener Faktor)
	w.Mana = def.Mana * (1 + (stufe - 1) * 0.06)
	w.Anzahl = def.Anzahl or 1
	w.Durchschlag = def.Durchschlag or 0
	w.Ketten = 0
	w.Brandchance = 0
	w.Schockchance = def.Schockchance or 0
	w.KaelteFaktor = def.KaelteFaktor or 1
	w.Lebensraub = 0
	w.Zerschmettern = 0
	w.WuchtFaktor = 1
	local tempo, abkling, radius, mana = 0, 0, 0, 0

	for _, vid in verstIds or {} do
		local v = Skills.Verstaerkungen[vid]
		if v and Skills.passt(skillId, vid) then
			if v.Mehr then
				table.insert(w.Mehr, v.Mehr)
			end
			w.Anzahl += v.Anzahl or 0
			w.Ketten += v.Ketten or 0
			w.Durchschlag += v.Durchschlag or 0
			radius += v.Radius or 0
			mana += v.ManaProzent or 0
			tempo += v.Tempo or 0
			abkling += v.Abkling or 0
			w.Brandchance += v.Brandchance or 0
			w.Schockchance += v.Schockchance or 0
			w.KaelteFaktor *= v.KaelteFaktor or 1
			w.Lebensraub += v.Lebensraub or 0
			w.Zerschmettern += v.Zerschmettern or 0
			w.WuchtFaktor *= 1 + (v.Wucht or 0) / 100
			if v.Nachhall then
				w.Nachhall = true
			end
			if v.RoheGewalt then
				w.RoheGewalt = true
			end
			for element, anteil in v.Dazu or {} do
				w.Elemente[element] = (w.Elemente[element] or 0) + anteil
			end
		end
	end

	if w.RoheGewalt then
		-- Aller Elementarschaden fällt weg, dafür 35 % mehr Körperschaden
		w.Elemente = { Koerper = w.Elemente.Koerper or 0 }
		if w.Elemente.Koerper <= 0 then
			w.Elemente.Koerper = 0.5 -- reine Zauber behalten wenigstens etwas Schaden
		end
		table.insert(w.Mehr, 35)
	end
	if w.Radius then
		w.Radius *= 1 + radius / 100
	end
	w.Mana = math.floor(w.Mana * (1 + mana / 100) + 0.5)
	w.TempoFaktor = 1 + tempo / 100
	w.Abklingzeit = def.Abklingzeit * (1 + abkling / 100)
	-- Alle "mehr"-Werte zu einem Faktor malnehmen
	local faktor = 1
	for _, m in w.Mehr do
		faktor *= 1 + m / 100
	end
	w.MehrFaktor = faktor
	return w
end

-- Kurzbeschreibung der Werte für Tooltips
function Skills.werteText(w)
	local teile = {}
	table.insert(teile, string.format("Schaden: %d %% deines Grundschadens", math.floor(w.Faktor * w.MehrFaktor * 100)))
	local elemente = {}
	for element, anteil in w.Elemente do
		table.insert(elemente, string.format("%s %d %%", Skills.ElementNamen[element] or element, math.floor(anteil * 100)))
	end
	table.sort(elemente)
	table.insert(teile, "Art: " .. table.concat(elemente, ", "))
	if w.Mana > 0 then
		table.insert(teile, "Mana: " .. w.Mana)
	end
	if w.Abklingzeit > 0 then
		table.insert(teile, string.format("Abklingzeit: %.1f s", w.Abklingzeit))
	end
	if w.Radius then
		table.insert(teile, string.format("Radius: %.1f", w.Radius))
	end
	if w.Anzahl > 1 then
		table.insert(teile, "Geschosse: " .. w.Anzahl)
	end
	return table.concat(teile, "\n")
end

return Skills
