-- Edelsteine.luau
-- Alles rund um ROHE Steine und das Bearbeiten von Skills (Mechanik wie Skill- und
-- Unterstützungs-Edelsteine in großen Action-RPGs, aber eigene Namen):
--
--   * Roher Runenstein (Stufe 1–20)       -> zu einem neuen Skill schleifen ODER einen Skill um 1 Stufe heben
--   * Roher Verstärkungsstein (Rang I–III) -> zu einer Verstärkung dieses Rangs (oder darunter) schleifen
--   * Fassungsmeißel (klein/groß/meisterhaft) -> einem Skill eine Fassung mehr geben (2→3, 3→4, 4→5)
--   * Schleifstaub                          -> +5 % Qualität für einen Skill (höchstens 20 %)
--
-- Gespeichert wird alles im Spieler-Attribut "Edelsteine" als Zählliste, z. B.
--   { R5 = 2, V1 = 1, Meissel1 = 3, Schleifstaub = 4 }
--   R5 = zwei rohe Runensteine der Stufe 5, V1 = ein roher Verstärkungsstein Rang I.
--
-- Die Regeln (was geht, was nicht) stehen hier als reine Funktionen: Sie bekommen Tabellen
-- und ändern sie. Der Server (Edelsteine.server.luau) liest die Attribute, ruft die Funktion auf
-- und schreibt das Ergebnis zurück. So kann man die Regeln auch ohne Studio testen (tests/).

local Skills = require(script.Parent.Skills)

local Edelsteine = {}

---------------------------------------------------------------------
-- WAREN (Meißel und Schleifstaub)
---------------------------------------------------------------------
Edelsteine.Waren = {
	Meissel1 = {
		Name = "Kleiner Fassungsmeißel", Kurz = "Meißel I", Farbe = Color3.fromRGB(200, 190, 175),
		Text = "Gibt einem Skill mit 2 Fassungen eine dritte.", Gewicht = 10, Wert = 3,
	},
	Meissel2 = {
		Name = "Großer Fassungsmeißel", Kurz = "Meißel II", Farbe = Color3.fromRGB(230, 200, 120),
		Text = "Gibt einem Skill mit 3 Fassungen eine vierte.", Gewicht = 4, AbStufe = 3, Wert = 4,
	},
	Meissel3 = {
		Name = "Meisterhafter Fassungsmeißel", Kurz = "Meißel III", Farbe = Color3.fromRGB(255, 150, 70),
		Text = "Gibt einem Skill mit 4 Fassungen eine fünfte (das Höchste).", Gewicht = 1.2, AbStufe = 6, Wert = 5,
	},
	Schleifstaub = {
		Name = "Schleifstaub", Kurz = "Staub", Farbe = Color3.fromRGB(170, 230, 210),
		Text = "+5 % Qualität für einen Skill (höchstens 20 %). Je 1 % Qualität = 1 % mehr Schaden.", Gewicht = 8, Wert = 3,
	},
}
Edelsteine.WarenReihenfolge = { "Meissel1", "Meissel2", "Meissel3", "Schleifstaub" }

-- Farben für die Anzeige
Edelsteine.FarbeRune = Color3.fromRGB(90, 220, 200) -- rohe Runensteine (türkis)
Edelsteine.FarbeVerst = Color3.fromRGB(170, 130, 255) -- rohe Verstärkungssteine (violett)

-- DROP-CHANCEN pro Monster (Elite ×3, Boss ×10, siehe Beute.monsterBeute)
Edelsteine.ChanceRune = 0.05
Edelsteine.ChanceVerst = 0.03
Edelsteine.ChanceWare = 0.04

-- Preise beim Händler (Gold)
Edelsteine.PreisRune1 = 150 -- roher Runenstein Stufe 1
Edelsteine.PreisVerst1 = 250 -- roher Verstärkungsstein Rang I

---------------------------------------------------------------------
-- NAMEN UND SCHLÜSSEL
---------------------------------------------------------------------
function Edelsteine.runeSchluessel(stufe)
	return "R" .. math.floor(stufe)
end
function Edelsteine.verstSchluessel(rang)
	return "V" .. math.floor(rang)
end

-- Zerlegt einen Schlüssel: "R5" -> "R", 5 · "V2" -> "V", 2 · "Meissel1" -> "Meissel1", nil
function Edelsteine.zerlegen(schluessel)
	local art, zahl = string.match(schluessel, "^([RV])(%d+)$")
	if art then
		return art, tonumber(zahl)
	end
	return schluessel, nil
end

-- Anzeigename für einen Schlüssel
function Edelsteine.name(schluessel)
	local art, zahl = Edelsteine.zerlegen(schluessel)
	if art == "R" then
		return "Roher Runenstein (Stufe " .. zahl .. ")"
	elseif art == "V" then
		return "Roher Verstärkungsstein (Rang " .. (Skills.RangZeichen[zahl] or zahl) .. ")"
	end
	local ware = Edelsteine.Waren[schluessel]
	return if ware then ware.Name else schluessel
end

---------------------------------------------------------------------
-- DER BEUTEL (Zählliste aus dem Attribut "Edelsteine")
---------------------------------------------------------------------
function Edelsteine.anzahl(beutel, schluessel)
	local n = beutel[schluessel]
	return if typeof(n) == "number" then n else 0
end

function Edelsteine.dazu(beutel, schluessel, menge)
	local n = Edelsteine.anzahl(beutel, schluessel) + (menge or 1)
	beutel[schluessel] = if n > 0 then n else nil
end

-- Alle rohen Steine einer Art ("R" oder "V"), sortiert: { { schluessel, zahl, anzahl }, ... }
function Edelsteine.rohe(beutel, art)
	local liste = {}
	for schluessel, n in beutel do
		local a, zahl = Edelsteine.zerlegen(schluessel)
		if a == art and zahl and typeof(n) == "number" and n > 0 then
			table.insert(liste, { schluessel = schluessel, zahl = zahl, anzahl = n })
		end
	end
	table.sort(liste, function(x, y)
		return x.zahl < y.zahl
	end)
	return liste
end

---------------------------------------------------------------------
-- REGELN
-- Jede Funktion gibt (true) oder (false, Grund als Text) zurück und ändert die Tabellen nur bei Erfolg.
---------------------------------------------------------------------

-- Welche Skills kann ein roher Runenstein dieser Stufe werden? (die man noch nicht hat)
function Edelsteine.skillsZumSchleifen(skills, stufe)
	local liste = {}
	for _, id in Skills.Reihenfolge do
		if not skills[id] and Skills.ab(id) <= stufe then
			table.insert(liste, id)
		end
	end
	return liste
end

-- Höchste Skill-Stufe, die der Charakter benutzen darf
function Edelsteine.hoechsteStufe(charStufe)
	local s = 1
	while s < Skills.MaxStufe and Skills.charStufeFuer(s + 1) <= charStufe do
		s += 1
	end
	return s
end

-- Roher Runenstein -> neuer Skill. Der Skill bekommt die Stufe des rohen Steins
-- (höchstens so hoch, wie die Charakterstufe erlaubt).
function Edelsteine.runeSchleifen(beutel, skills, stufe, skillId, charStufe)
	if typeof(stufe) ~= "number" or typeof(skillId) ~= "string" then
		return false
	end
	local schluessel = Edelsteine.runeSchluessel(stufe)
	if Edelsteine.anzahl(beutel, schluessel) < 1 then
		return false, "Du hast keinen rohen Runenstein dieser Stufe."
	end
	if not Skills.Liste[skillId] then
		return false
	end
	if skills[skillId] then
		return false, "Diesen Skill hast du schon. Nimm den rohen Stein lieber, um seine Stufe zu erhöhen."
	end
	if Skills.ab(skillId) > stufe then
		return false, Skills.Liste[skillId].Name .. " braucht einen rohen Runenstein ab Stufe " .. Skills.ab(skillId) .. "."
	end
	Edelsteine.dazu(beutel, schluessel, -1)
	skills[skillId] = Skills.neuerEintrag(math.min(stufe, Edelsteine.hoechsteStufe(charStufe or 1)))
	return true
end

-- Welcher rohe Runenstein würde für die nächste Stufe verbraucht? (der kleinste passende)
function Edelsteine.steinFuerStufe(beutel, neueStufe)
	for _, eintrag in Edelsteine.rohe(beutel, "R") do
		if eintrag.zahl >= neueStufe then
			return eintrag.schluessel, eintrag.zahl
		end
	end
	return nil
end

-- Skill um 1 Stufe heben. Kostet einen rohen Runenstein mit mindestens der neuen Stufe.
function Edelsteine.stufeErhoehen(beutel, skills, skillId, charStufe)
	local d = skills[skillId]
	if typeof(d) ~= "table" then
		return false
	end
	local neu = (d.S or 1) + 1
	if neu > Skills.MaxStufe then
		return false, "Der Skill hat schon die höchste Stufe."
	end
	if (charStufe or 1) < Skills.charStufeFuer(neu) then
		return false, "Für Skill-Stufe " .. neu .. " brauchst du Charakterstufe " .. Skills.charStufeFuer(neu) .. "."
	end
	local schluessel = Edelsteine.steinFuerStufe(beutel, neu)
	if not schluessel then
		return false, "Dafür brauchst du einen rohen Runenstein ab Stufe " .. neu .. "."
	end
	Edelsteine.dazu(beutel, schluessel, -1)
	d.S = neu
	d.E = nil -- alte Skill-Erfahrung gibt es nicht mehr
	return true
end

-- Welche Verstärkungen kann ein roher Verstärkungsstein dieses Rangs werden?
function Edelsteine.verstZumSchleifen(verstListe, rang)
	local liste = {}
	for _, id in Skills.VerstaerkungReihenfolge do
		local v = Skills.Verstaerkungen[id]
		if v and (v.Rang or 1) <= rang and not table.find(verstListe, id) then
			table.insert(liste, id)
		end
	end
	return liste
end

-- Roher Verstärkungsstein -> Verstärkung
function Edelsteine.verstSchleifen(beutel, verstListe, rang, verstId)
	if typeof(rang) ~= "number" or typeof(verstId) ~= "string" then
		return false
	end
	local schluessel = Edelsteine.verstSchluessel(rang)
	local v = Skills.Verstaerkungen[verstId]
	if Edelsteine.anzahl(beutel, schluessel) < 1 or not v then
		return false, "Du hast keinen rohen Verstärkungsstein dieses Rangs."
	end
	if (v.Rang or 1) > rang then
		return false, v.Name .. " braucht einen Stein von Rang " .. Skills.RangZeichen[v.Rang] .. "."
	end
	if table.find(verstListe, verstId) then
		return false, "Diese Verstärkung hast du schon."
	end
	Edelsteine.dazu(beutel, schluessel, -1)
	table.insert(verstListe, verstId)
	return true
end

-- Welcher Meißel macht aus "anzahl" Fassungen eine mehr? (2→Meissel1, 3→Meissel2, 4→Meissel3)
function Edelsteine.meisselFuer(anzahl)
	if anzahl >= Skills.MaxFassungen then
		return nil
	end
	return "Meissel" .. (anzahl - 1)
end

function Edelsteine.fassungHinzu(beutel, skills, skillId)
	local d = skills[skillId]
	if typeof(d) ~= "table" then
		return false
	end
	local anzahl = Skills.fassungen(d)
	local meissel = Edelsteine.meisselFuer(anzahl)
	if not meissel then
		return false, "Der Skill hat schon " .. Skills.MaxFassungen .. " Fassungen."
	end
	if Edelsteine.anzahl(beutel, meissel) < 1 then
		return false, "Dafür brauchst du: " .. Edelsteine.Waren[meissel].Name .. "."
	end
	Edelsteine.dazu(beutel, meissel, -1)
	d.F = anzahl + 1
	return true
end

function Edelsteine.qualitaetErhoehen(beutel, skills, skillId)
	local d = skills[skillId]
	if typeof(d) ~= "table" then
		return false
	end
	local q = d.Q or 0
	if q >= Skills.MaxQualitaet then
		return false, "Der Skill hat schon " .. Skills.MaxQualitaet .. " % Qualität."
	end
	if Edelsteine.anzahl(beutel, "Schleifstaub") < 1 then
		return false, "Dafür brauchst du Schleifstaub."
	end
	Edelsteine.dazu(beutel, "Schleifstaub", -1)
	d.Q = math.min(Skills.MaxQualitaet, q + 5)
	return true
end

-- Verstärkung in Fassung "platz" eines Skills stecken ("" = Fassung leeren).
-- Regeln: nur gefundene Verstärkungen, sie muss zum Skill passen, aus jeder Familie nur eine
-- pro Skill, jede Verstärkung nur in EINEM Skill (steckt sie woanders, wird sie dort herausgenommen).
function Edelsteine.verstEinsetzen(skills, verstListe, skillId, platz, verstId)
	local d = skills[skillId]
	if typeof(d) ~= "table" or typeof(platz) ~= "number" or typeof(verstId) ~= "string" then
		return false
	end
	local anzahl = Skills.fassungen(d)
	if platz < 1 or platz > anzahl then
		return false
	end
	d.V = d.V or {}
	if verstId ~= "" then
		if not table.find(verstListe, verstId) then
			return false
		end
		if not Skills.passt(skillId, verstId) then
			return false, Skills.Verstaerkungen[verstId].Name .. " passt nicht zu " .. Skills.Liste[skillId].Name .. "."
		end
		local familie = Skills.familie(verstId)
		for i, andere in d.V do
			if i ~= platz and andere ~= verstId and Skills.familie(andere) == familie then
				return false, "Aus dieser Familie steckt schon " .. Skills.Verstaerkungen[andere].Name .. " im Skill."
			end
		end
		-- aus anderen Skills (und anderen Fassungen dieses Skills) herausnehmen
		for andererId, anderer in skills do
			if typeof(anderer) == "table" and anderer.V then
				for i = #anderer.V, 1, -1 do
					if anderer.V[i] == verstId and not (andererId == skillId and i == platz) then
						if andererId == skillId then
							anderer.V[i] = "" -- Lücke, wird unten zusammengeschoben
						else
							table.remove(anderer.V, i)
						end
					end
				end
			end
		end
	end
	-- Liste neu aufbauen (ohne Lücken, höchstens so lang wie die Fassungen)
	local neu = {}
	for i = 1, anzahl do
		local v = if i == platz then verstId else d.V[i]
		if v and v ~= "" then
			table.insert(neu, v)
		end
	end
	d.V = neu
	return true
end

---------------------------------------------------------------------
-- DROPS
---------------------------------------------------------------------
-- Stufe eines rohen Runensteins, der in einem Gebiet dieser Stufe fällt
-- (Akt-Gebiete 1–4: Stufe 1–8, Karten bis Gebietsstufe 12: bis Stufe 20)
function Edelsteine.runeStufeWuerfeln(gebietsStufe, zufall)
	local basis = 1 + (math.max(1, gebietsStufe) - 1) * 1.6
	return math.clamp(math.floor(basis + zufall:NextNumber() * 2.5), 1, Skills.MaxStufe)
end

-- Rang eines rohen Verstärkungssteins
function Edelsteine.rangWuerfeln(gebietsStufe, zufall)
	local r = zufall:NextNumber()
	local chance3 = math.clamp((gebietsStufe - 5) * 0.08, 0, 0.4)
	local chance2 = math.clamp((gebietsStufe - 1) * 0.15, 0, 0.6)
	if r < chance3 then
		return 3
	elseif r < chance3 + chance2 then
		return 2
	end
	return 1
end

-- Welche Ware (Meißel oder Schleifstaub) fällt?
function Edelsteine.wareWuerfeln(gebietsStufe, zufall)
	local summe, moeglich = 0, {}
	for _, id in Edelsteine.WarenReihenfolge do
		local ware = Edelsteine.Waren[id]
		if (ware.AbStufe or 1) <= gebietsStufe then
			table.insert(moeglich, { id, ware.Gewicht })
			summe += ware.Gewicht
		end
	end
	local wurf = zufall:NextNumber(0, summe)
	for _, eintrag in moeglich do
		wurf -= eintrag[2]
		if wurf <= 0 then
			return eintrag[1]
		end
	end
	return "Meissel1"
end

return Edelsteine
