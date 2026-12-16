-- Skills.luau
-- Alle Fertigkeiten ("Skills") und ihre Verstärkungen. Liegt in ReplicatedStorage, weil
-- der Server (Ausführen, Schaden) und das Gerät (Leiste, Fertigkeiten-Fenster) es brauchen.
--
-- EIGENES SYSTEM "RUNENSTEINE" (Mechanik wie Skill-Edelsteine in großen Action-RPGs, eigene Namen):
--   * Jeder Skill ist ein Runenstein. Monster lassen ROHE Runensteine fallen (mit einer Stufe).
--     Einen rohen Runenstein "schleift" man im Fenster (Taste G) zu einem Skill seiner Wahl,
--     dessen Mindeststufe ("Ab") nicht höher ist als die Stufe des rohen Steins.
--   * Skill-Stufe 1 bis 20: Ein roher Runenstein mit mindestens der neuen Stufe hebt einen Skill
--     um 1 Stufe. Dafür braucht der Charakter eine Mindeststufe (Skills.charStufeFuer).
--   * Skills gehören keiner Klasse: Jeder kann jeden Skill auf einen der 6 Plätze der Leiste legen.
--   * Verstärkungen (Unterstützungs-Steine) verändern einen Skill (mehr Geschosse, Glut dazu …).
--     Sie stecken in FASSUNGEN: Jeder Skill hat 2, mit Fassungsmeißeln bis zu 5 (siehe Edelsteine.luau).
--     Rohe Verstärkungssteine (Rang I–III) schleift man zu einer Verstärkung dieses Rangs oder darunter.
--     Jede Verstärkung darf pro Charakter nur in EINEM Skill stecken, und aus einer Familie
--     (z. B. Mehrfachgeschoss I und II) nur eine pro Skill. Das zwingt zu Entscheidungen.
--   * Qualität (0–20 %, mit Schleifstaub): je 1 % Qualität 1 % mehr Schaden.
--
-- Wörter, die oft vorkommen:
--   Faktor   = so viel mal der Grundschaden (W_Schaden) des Charakters
--   Elemente = woraus der Schaden besteht: Koerper, Glut, Frost, Sturm (Anteile, zusammen 1)
--   Tags     = Schlagworte, z. B. "Geschoss" oder "Flaeche". Verstärkungen passen nur zu bestimmten Tags.
--   Wucht    = wie stark der Treffer die Betäubungsleiste füllt

local Skills = {}

Skills.MaxStufe = 20
Skills.StartFassungen = 2 -- so viele Fassungen hat ein neuer Skill
Skills.MaxFassungen = 5
Skills.MaxQualitaet = 20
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

	-- NEUE SKILLS: brauchen einen höheren rohen Runenstein ("Ab" = Mindeststufe des rohen Steins)
	Eisdorn = {
		Name = "Eisdorn", Typ = "Lanze", Attribut = "Gewandtheit", Ab = 3,
		Tags = { "Zauber", "Geschoss" },
		Beschreibung = "Ein Eisspeer, der durch alle Gegner in einer Linie fährt und sie stark auskühlt.",
		Faktor = 1.15, Elemente = { Frost = 1 }, Mana = 10, Abklingzeit = 0.45, Dauer = 0.3,
		Tempo = 130, Anzahl = 1, Wucht = 0.5, KaelteFaktor = 1.4,
	},
	Glutatem = {
		Name = "Glutatem", Typ = "Kegel", Attribut = "Geist", Ab = 5,
		Tags = { "Zauber", "Flaeche" },
		Beschreibung = "Eine Feuerwelle im Kegel vor dir. Setzt Gegner leicht in Brand.",
		Faktor = 1.6, Elemente = { Glut = 1 }, Mana = 18, Abklingzeit = 2.5, Dauer = 0.45,
		Radius = 15, Winkel = 80, Wucht = 0.8, Brandchance = 25,
	},
	Donnerschlag = {
		Name = "Donnerschlag", Typ = "Stoss", Attribut = "Kraft", Ab = 8,
		Tags = { "Angriff", "Nahkampf", "Flaeche" },
		Beschreibung = "Ein Hammerschlag, der Blitze aus dem Boden reißt. Halb Körper, halb Sturm, kann schocken.",
		Faktor = 2.4, Elemente = { Koerper = 0.5, Sturm = 0.5 }, Mana = 24, Abklingzeit = 5, Dauer = 0.75, Aushol = 0.4,
		Radius = 10, Abstand = 8, Wucht = 4, Schockchance = 25,
	},
	Funkenschwarm = {
		Name = "Funkenschwarm", Typ = "Geschoss", Attribut = "Gewandtheit", Ab = 11,
		Tags = { "Zauber", "Geschoss", "Flaeche" },
		Beschreibung = "Drei kleine Blitzkugeln im Fächer, die beim Aufprall zerplatzen.",
		Faktor = 0.75, Elemente = { Sturm = 1 }, Mana = 14, Abklingzeit = 0.6, Dauer = 0.35,
		Radius = 4.5, Tempo = 110, Anzahl = 3, Wucht = 0.5, Schockchance = 10,
	},
}

-- Reihenfolge für Listen in der Oberfläche
Skills.Reihenfolge = {
	"Klingenhieb", "Wirbelklinge", "Erdstoss", "Klingensprint", "Kriegsruf",
	"Glutgeschoss", "Sturmlanze", "Frostwelle", "Glutwall",
	"Eisdorn", "Glutatem", "Donnerschlag", "Funkenschwarm",
}

Skills.AttributFarben = {
	Kraft = Color3.fromRGB(200, 70, 60),
	Gewandtheit = Color3.fromRGB(90, 190, 90),
	Geist = Color3.fromRGB(90, 130, 230),
}

---------------------------------------------------------------------
-- VERSTÄRKUNGEN (Unterstützungs-Steine)
-- Passt   = Tags, von denen der Skill mindestens EINEN haben muss (leer = passt überall)
-- Mehr    = "mehr Schaden" in Prozent (wird malgenommen, nicht addiert, siehe Kampf.luau)
-- Rang    = 1, 2 oder 3 (I, II, III). Ein roher Verstärkungsstein von Rang N kann zu jeder
--           Verstärkung mit Rang N oder kleiner geschliffen werden.
-- Familie = Verstärkungen derselben Familie dürfen nicht zusammen in einem Skill stecken
--           (ohne Angabe ist die Familie die Id selbst).
---------------------------------------------------------------------
Skills.Verstaerkungen = {
	-- RANG I ----------------------------------------------------------------
	Mehrfachgeschoss = { Name = "Mehrfachgeschoss I", Rang = 1, Familie = "Mehrfach", Passt = { "Geschoss" }, Text = "+2 Geschosse im Fächer, 25 % weniger Schaden", Anzahl = 2, Mehr = -25 },
	Springfunke = { Name = "Springfunke I", Rang = 1, Familie = "Springfunke", Passt = { "Geschoss" }, Text = "Geschosse springen nach dem Treffer auf 2 weitere Gegner, 20 % weniger Schaden", Ketten = 2, Mehr = -20 },
	Durchschlag = { Name = "Durchschlag I", Rang = 1, Familie = "Durchschlag", Passt = { "Geschoss" }, Text = "Geschosse fliegen durch 2 Gegner hindurch", Durchschlag = 2 },
	WeiterRadius = { Name = "Weiter Radius I", Rang = 1, Familie = "Radius", Passt = { "Flaeche" }, Text = "+35 % Wirkungsbereich, 25 % mehr Mana", Radius = 35, ManaProzent = 25 },
	Nachhall = { Name = "Nachhall I", Rang = 1, Familie = "Nachhall", Passt = { "Flaeche" }, Text = "Die Fläche wirkt nach 0,5 s ein zweites Mal mit halbem Schaden", Nachhall = 0.5 },
	Glutfunke = { Name = "Glutfunke I", Rang = 1, Familie = "Glut", Passt = {}, Text = "+25 % des Schadens zusätzlich als Glut, +20 % Brandchance", Dazu = { Glut = 0.25 }, Brandchance = 20 },
	Frostbiss = { Name = "Frostbiss I", Rang = 1, Familie = "Frost", Passt = {}, Text = "+20 % des Schadens zusätzlich als Frost, Gegner frieren schneller ein", Dazu = { Frost = 0.2 }, KaelteFaktor = 1.5 },
	Sturmfunke = { Name = "Sturmfunke I", Rang = 1, Familie = "Sturm", Passt = {}, Text = "+20 % des Schadens zusätzlich als Sturm, +20 % Schockchance", Dazu = { Sturm = 0.2 }, Schockchance = 20 },
	Wuchtschlag = { Name = "Wuchtschlag I", Rang = 1, Familie = "Wucht", Passt = { "Nahkampf", "Ruf" }, Text = "+80 % Wucht, 10 % mehr Schaden", Wucht = 80, Mehr = 10 },
	RoheGewalt = { Name = "Rohe Gewalt", Rang = 1, Passt = { "Angriff" }, Text = "35 % mehr Körperschaden, aber kein Elementarschaden", RoheGewalt = true },
	SchnelleHand = { Name = "Schnelle Hand", Rang = 1, Passt = {}, Text = "20 % schneller, 20 % kürzere Abklingzeit, 10 % weniger Schaden", Tempo = 20, Abkling = -20, Mehr = -10 },
	Blutdurst = { Name = "Blutdurst I", Rang = 1, Familie = "Blutdurst", Passt = { "Angriff" }, Text = "3 % des Schadens als Leben zurück", Lebensraub = 3 },
	Zerschmettern = { Name = "Zerschmettern I", Rang = 1, Familie = "Zerschmettern", Passt = {}, Text = "50 % mehr Schaden gegen betäubte, eingefrorene oder gebrochene Gegner", Zerschmettern = 50 },
	Sparflamme = { Name = "Sparflamme", Rang = 1, Passt = {}, Text = "35 % weniger Mana, 10 % weniger Schaden", ManaProzent = -35, Mehr = -10 },

	-- RANG II ---------------------------------------------------------------
	Mehrfachgeschoss2 = { Name = "Mehrfachgeschoss II", Rang = 2, Familie = "Mehrfach", Passt = { "Geschoss" }, Text = "+3 Geschosse im Fächer, 25 % weniger Schaden", Anzahl = 3, Mehr = -25 },
	Springfunke2 = { Name = "Springfunke II", Rang = 2, Familie = "Springfunke", Passt = { "Geschoss" }, Text = "Geschosse springen auf 3 weitere Gegner, 15 % weniger Schaden", Ketten = 3, Mehr = -15 },
	Durchschlag2 = { Name = "Durchschlag II", Rang = 2, Familie = "Durchschlag", Passt = { "Geschoss" }, Text = "Geschosse fliegen durch 4 Gegner hindurch, 10 % mehr Schaden", Durchschlag = 4, Mehr = 10 },
	WeiterRadius2 = { Name = "Weiter Radius II", Rang = 2, Familie = "Radius", Passt = { "Flaeche" }, Text = "+50 % Wirkungsbereich, 25 % mehr Mana", Radius = 50, ManaProzent = 25 },
	Verdichtung = { Name = "Verdichtung", Rang = 2, Familie = "Radius", Passt = { "Flaeche" }, Text = "30 % kleinerer Wirkungsbereich, dafür 40 % mehr Schaden", Radius = -30, Mehr = 40 },
	Glutfunke2 = { Name = "Glutfunke II", Rang = 2, Familie = "Glut", Passt = {}, Text = "+40 % des Schadens zusätzlich als Glut, +30 % Brandchance", Dazu = { Glut = 0.4 }, Brandchance = 30 },
	Frostbiss2 = { Name = "Frostbiss II", Rang = 2, Familie = "Frost", Passt = {}, Text = "+35 % des Schadens zusätzlich als Frost, Gegner frieren viel schneller ein", Dazu = { Frost = 0.35 }, KaelteFaktor = 1.8 },
	Sturmfunke2 = { Name = "Sturmfunke II", Rang = 2, Familie = "Sturm", Passt = {}, Text = "+35 % des Schadens zusätzlich als Sturm, +30 % Schockchance", Dazu = { Sturm = 0.35 }, Schockchance = 30 },
	Wuchtschlag2 = { Name = "Wuchtschlag II", Rang = 2, Familie = "Wucht", Passt = { "Nahkampf", "Ruf" }, Text = "+120 % Wucht, 20 % mehr Schaden", Wucht = 120, Mehr = 20 },
	BedachterSchlag = { Name = "Bedachter Schlag", Rang = 2, Passt = { "Angriff" }, Text = "15 % langsamer, dafür 35 % mehr Schaden", Tempo = -15, Mehr = 35 },
	Blutdurst2 = { Name = "Blutdurst II", Rang = 2, Familie = "Blutdurst", Passt = { "Angriff" }, Text = "5 % des Schadens als Leben zurück, 5 % mehr Schaden", Lebensraub = 5, Mehr = 5 },
	Zerschmettern2 = { Name = "Zerschmettern II", Rang = 2, Familie = "Zerschmettern", Passt = {}, Text = "80 % mehr Schaden gegen betäubte, eingefrorene oder gebrochene Gegner", Zerschmettern = 80 },

	-- RANG III --------------------------------------------------------------
	Mehrfachgeschoss3 = { Name = "Mehrfachgeschoss III", Rang = 3, Familie = "Mehrfach", Passt = { "Geschoss" }, Text = "+4 Geschosse im Fächer, 20 % weniger Schaden", Anzahl = 4, Mehr = -20 },
	Nachhall3 = { Name = "Nachhall III", Rang = 3, Familie = "Nachhall", Passt = { "Flaeche" }, Text = "Die Fläche wirkt nach 0,5 s ein zweites Mal mit 80 % Schaden", Nachhall = 0.8 },
	Glutfunke3 = { Name = "Glutfunke III", Rang = 3, Familie = "Glut", Passt = {}, Text = "+60 % des Schadens zusätzlich als Glut, +40 % Brandchance", Dazu = { Glut = 0.6 }, Brandchance = 40 },
	Vernichtung = { Name = "Vernichtung", Rang = 3, Passt = {}, Text = "30 % mehr Schaden, aber 40 % mehr Mana", Mehr = 30, ManaProzent = 40 },
	Elementarflut = { Name = "Elementarflut", Rang = 3, Passt = { "Zauber" }, Text = "+15 % des Schadens zusätzlich als Glut, Frost UND Sturm", Dazu = { Glut = 0.15, Frost = 0.15, Sturm = 0.15 } },
	Blutrausch = { Name = "Blutrausch", Rang = 3, Familie = "Blutdurst", Passt = { "Angriff" }, Text = "4 % Lebensraub, 15 % schneller, 15 % mehr Schaden", Lebensraub = 4, Tempo = 15, Mehr = 15 },
}

Skills.VerstaerkungReihenfolge = {
	"Mehrfachgeschoss", "Springfunke", "Durchschlag", "WeiterRadius", "Nachhall", "Glutfunke",
	"Frostbiss", "Sturmfunke", "Wuchtschlag", "RoheGewalt", "SchnelleHand", "Blutdurst", "Zerschmettern", "Sparflamme",
	"Mehrfachgeschoss2", "Springfunke2", "Durchschlag2", "WeiterRadius2", "Verdichtung", "Glutfunke2", "Frostbiss2",
	"Sturmfunke2", "Wuchtschlag2", "BedachterSchlag", "Blutdurst2", "Zerschmettern2",
	"Mehrfachgeschoss3", "Nachhall3", "Glutfunke3", "Vernichtung", "Elementarflut", "Blutrausch",
}

Skills.RangZeichen = { "I", "II", "III" }
Skills.MaxRang = 3

-- Familie einer Verstärkung (ohne Angabe: die Id selbst)
function Skills.familie(verstId)
	local v = Skills.Verstaerkungen[verstId]
	return if v and v.Familie then v.Familie else verstId
end

---------------------------------------------------------------------
-- HILFSFUNKTIONEN
---------------------------------------------------------------------

-- Welche Charakterstufe braucht man für diese Skill-Stufe? (Stufe 20 = Charakterstufe 57)
function Skills.charStufeFuer(stufe)
	return math.max(1, math.floor((stufe - 1) * 3))
end

-- Mindeststufe eines rohen Runensteins, um diesen Skill zu schleifen
function Skills.ab(skillId)
	local def = Skills.Liste[skillId]
	return if def then def.Ab or 1 else 99
end

-- Wie viele Fassungen hat ein Skill? daten = Eintrag aus dem Attribut "Skills" ({ S, V, F, Q })
-- Alte Spielstände ohne F: früher gab es 1 Platz, ab Stufe 4 zwei und ab Stufe 7 drei Plätze.
function Skills.fassungen(daten)
	if typeof(daten) ~= "table" then
		return Skills.StartFassungen
	end
	if typeof(daten.F) == "number" then
		return math.clamp(math.floor(daten.F), Skills.StartFassungen, Skills.MaxFassungen)
	end
	local s = daten.S or 1
	local alt = 1 + (if s >= 4 then 1 else 0) + (if s >= 7 then 1 else 0)
	return math.max(Skills.StartFassungen, alt)
end

-- Alter Name (andere Skripte benutzen ihn vielleicht noch): Plätze für eine Stufe ohne Meißel
function Skills.verstPlaetze(_stufe)
	return Skills.StartFassungen
end

-- Ein neuer Skill-Eintrag für das Attribut "Skills"
function Skills.neuerEintrag(stufe)
	return { S = stufe or 1, V = {}, F = Skills.StartFassungen, Q = 0 }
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
function Skills.werte(skillId, stufe, verstIds, qualitaet)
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
	w.Qualitaet = math.clamp(math.floor(qualitaet or 0), 0, Skills.MaxQualitaet)
	if w.Qualitaet > 0 then
		table.insert(w.Mehr, w.Qualitaet) -- je 1 % Qualität 1 % mehr Schaden
	end
	w.Mana = def.Mana * (1 + (stufe - 1) * 0.06)
	w.Anzahl = def.Anzahl or 1
	w.Durchschlag = def.Durchschlag or 0
	w.Ketten = 0
	w.Brandchance = def.Brandchance or 0
	w.Schockchance = def.Schockchance or 0
	w.KaelteFaktor = def.KaelteFaktor or 1
	w.Lebensraub = 0
	w.Zerschmettern = 0
	w.WuchtFaktor = 1
	local tempo, abkling, radius, mana = 0, 0, 0, 0
	local familien = {} -- aus jeder Familie zählt nur die erste Verstärkung

	for _, vid in verstIds or {} do
		local v = Skills.Verstaerkungen[vid]
		local familie = Skills.familie(vid)
		if v and Skills.passt(skillId, vid) and not familien[familie] then
			familien[familie] = true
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
				-- Nachhall-Faktor: wie stark der zweite Treffer ist (true = alter Wert 0,5)
				w.Nachhall = true
				w.NachhallFaktor = math.max(w.NachhallFaktor or 0, if v.Nachhall == true then 0.5 else v.Nachhall)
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
		w.Radius *= math.max(0.3, 1 + radius / 100)
	end
	w.Mana = math.max(0, math.floor(w.Mana * math.max(0.2, 1 + mana / 100) + 0.5))
	w.TempoFaktor = math.max(0.5, 1 + tempo / 100)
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
	if w.Qualitaet and w.Qualitaet > 0 then
		table.insert(teile, "Qualität: " .. w.Qualitaet .. " %")
	end
	return table.concat(teile, "\n")
end

return Skills
