-- Werte.luau
-- Rechnet alle Charakterwerte eines Spielers aus. Alles fließt hier zusammen:
--   Grundwerte (Einstellungen) + Shop-Upgrades + Charakterstufe + Klasse (Werte und Attribute)
--   + angelegte Ausrüstung (Grundwerte und Eigenschaften) + gewählte Knoten im Passivbaum
--   + Attribute (Kraft, Gewandtheit, Geist) + Regelknoten
-- Server UND Gerät benutzen dieselbe Rechnung (das Gerät für die Anzeige).
--
-- Wichtig für Builds: "erhöhter" Schaden (…Prozent) wird ADDIERT, "mehr" Schaden wird
-- MALGENOMMEN (siehe Kampf.luau). Zwei mal 50 % erhöht = 100 % erhöht = doppelt.
-- Zwei mal 50 % mehr = 1,5 × 1,5 = 2,25-fach. Deshalb sind "mehr"-Boni so wertvoll.

local HttpService = game:GetService("HttpService")

local Einstellungen = require(script.Parent.Einstellungen)
local Upgrades = require(script.Parent.Upgrades)
local Inventar = require(script.Parent.Inventar)
local Items = require(script.Parent.Items)
local Passivbaum = require(script.Parent.Passivbaum)
local Aufstieg = require(script.Parent.Aufstieg)

local Werte = {}

-- Alle Werte, die summiert werden (Start = 0)
local SUMMEN = {
	"Schaden", "GlutSchaden", "FrostSchaden", "SturmSchaden",
	"SchadenProzent", "KoerperProzent", "GlutProzent", "FrostProzent", "SturmProzent",
	"NahkampfProzent", "GeschossProzent", "FlaecheProzent",
	"Angriffstempo", "Krit", "KritBonus", "Lebensraub", "Leben", "Mana", "ManaReg", "Schild", "SchildLaden",
	"Ruestung", "Ausweichen", "Tempo", "ResGlut", "ResFrost", "ResSturm",
	"Brandchance", "Schockchance", "WuchtProzent", "LebenReg", "Kraft", "Gewandtheit", "Geist",
}

function Werte.klasse(id)
	for _, k in Einstellungen.Klassen do
		if k.Id == id then
			return k
		end
	end
	return nil
end

-- Gewählte Passivknoten als { [id] = true }
function Werte.passiv(player)
	local text = player:GetAttribute("Passiv")
	local gewaehlt = {}
	if typeof(text) == "string" and text ~= "" then
		local ok, liste = pcall(HttpService.JSONDecode, HttpService, text)
		if ok and typeof(liste) == "table" then
			for _, id in liste do
				gewaehlt[id] = true
			end
		end
	end
	return gewaehlt
end

-- AUFSTIEG: gewählte Aufstiegsklasse (Eintrag aus Aufstieg.Liste oder nil) und ihre Knoten { [id] = true }
function Werte.aufstieg(player)
	local a = Aufstieg.NachId[player:GetAttribute("Aufstieg") or ""]
	-- Eine Aufstiegsklasse gehört immer zu einer Klasse: passt sie nicht (mehr), zählt sie nicht
	if a and a.Klasse ~= player:GetAttribute("Klasse") then
		return nil
	end
	return a
end

function Werte.aufstiegKnoten(player)
	local a = Werte.aufstieg(player)
	if not a then
		return {}
	end
	local text = player:GetAttribute("AufstiegPassiv")
	local liste = {}
	if typeof(text) == "string" and text ~= "" then
		local ok, l = pcall(HttpService.JSONDecode, HttpService, text)
		if ok and typeof(l) == "table" then
			liste = l
		end
	end
	return Aufstieg.menge(liste, a.Id)
end

function Werte.freieAufstiegspunkte(player)
	return math.max(0, Aufstieg.punkteGesamt(player:GetAttribute("Pruefungen")) - Aufstieg.anzahl(Werte.aufstiegKnoten(player)))
end

function Werte.freiePunkte(player)
	local anzahl = 0
	for _ in Werte.passiv(player) do
		anzahl += 1
	end
	return math.max(0, (player:GetAttribute("Stufe") or 1) - 1 - anzahl)
end

function Werte.erfahrungFuer(stufe)
	return math.floor(Einstellungen.ErfahrungsBasis * stufe ^ Einstellungen.ErfahrungsKurve)
end

-- Rechnet alles aus. Gibt eine Tabelle mit Zahlen zurück, z. B. { Schaden = 42, Leben = 180, ... }
function Werte.berechnen(player)
	local stufe = player:GetAttribute("Stufe") or 1
	local s = {}
	for _, name in SUMMEN do
		s[name] = 0
	end
	local function dazu(werte)
		for art, wert in werte do
			if s[art] then
				s[art] += wert
			end
		end
	end

	local klasse = Werte.klasse(player:GetAttribute("Klasse"))
	if klasse then
		dazu(klasse.Werte)
		dazu(klasse.Attribute)
	else
		dazu({ Kraft = 10, Gewandtheit = 10, Geist = 10 })
	end

	-- Ausrüstung: Grundwerte und Eigenschaften
	for _, item in Inventar.angelegt(player) do
		local art = Items.grundArt(item)
		if art and s[art] then
			s[art] += Items.grundWert(item)
		end
		for _, mod in item.Mods do
			dazu({ [mod.A] = mod.W })
		end
	end

	-- Passivbaum
	local regeln = {}
	for id in Werte.passiv(player) do
		local k = Passivbaum.Knoten[id]
		if k then
			dazu(k.Werte)
			if k.Regel then
				regeln[k.Regel] = true
			end
		end
	end

	-- Aufstiegsklasse: Werte der Knoten und ihre Mechaniken ("A_…")
	local mech = {}
	for _, name in Aufstieg.Mechaniken do
		mech[name] = 0
	end
	for id in Werte.aufstiegKnoten(player) do
		local k = Aufstieg.Knoten[id]
		dazu(k.Werte)
		for name, wert in k.A do
			if mech[name] then
				mech[name] += wert
			end
		end
	end

	-- Attribute wirken sich auf andere Werte aus
	s.Leben += s.Kraft * Einstellungen.KraftLeben
	s.KoerperProzent += s.Kraft * Einstellungen.KraftKoerperProzent
	s.Angriffstempo += s.Gewandtheit * Einstellungen.GewandtheitAngriffstempo
	s.Ausweichen += s.Gewandtheit * Einstellungen.GewandtheitAusweichen
	s.Mana += s.Geist * Einstellungen.GeistMana
	s.Schild += s.Geist * Einstellungen.GeistSchild

	local e = {}
	e.Kraft, e.Gewandtheit, e.Geist = s.Kraft, s.Gewandtheit, s.Geist
	e.Schaden = math.floor(Upgrades.schaden(player:GetAttribute("SchadenStufe") or 0) + s.Schaden)
	e.GlutSchaden, e.FrostSchaden, e.SturmSchaden = s.GlutSchaden, s.FrostSchaden, s.SturmSchaden
	for _, name in { "SchadenProzent", "KoerperProzent", "GlutProzent", "FrostProzent", "SturmProzent",
		"NahkampfProzent", "GeschossProzent", "FlaecheProzent", "Brandchance", "Schockchance", "WuchtProzent" } do
		e[name] = math.floor(s[name] * 10) / 10
	end

	local leben = Upgrades.leben(player:GetAttribute("LebenStufe") or 0)
		+ (stufe - 1) * Einstellungen.LebenProCharakterStufe + s.Leben
	local manaReg = Einstellungen.ManaProSekunde + s.ManaReg
	local krit = Einstellungen.GrundKrit + s.Krit
	local kritBonus = Einstellungen.KritBonus + s.KritBonus
	local ruestung = s.Ruestung
	local schild = s.Schild

	-- REGELKNOTEN
	e.MehrSchaden = 0
	if regeln.Blutpreis then
		e.MehrSchaden += 15
	end
	if regeln.ScharfesAuge then
		krit *= 2
		kritBonus *= 0.5
	end
	if regeln.StilleMitte then
		manaReg *= 2
		leben *= 0.8
	end
	if regeln.EwigeGlut then
		krit = 0
	end
	if regeln.EiserneHaut then
		ruestung *= 2
		schild = 0
	end
	if regeln.Schattenschritt then
		leben *= 0.85
	end
	-- AUFSTIEG: "mehr"-Werte (malgenommen) und Mechaniken
	e.MehrSchaden += mech.SchadenMehr
	leben *= 1 + mech.LebenMehr / 100
	ruestung *= 1 + mech.RuestungMehr / 100
	schild *= 1 + mech.SchildMehr / 100
	for name, wert in mech do
		e["A_" .. name] = wert
	end
	-- Jede Regel als eigener Wert (1 = an, 0 = aus), damit sie auch wieder ausgeht
	for name in Passivbaum.Regeln do
		e["R_" .. name] = if regeln[name] then 1 else 0
	end

	e.Leben = math.floor(leben)
	e.Mana = math.floor((Einstellungen.StartMana + (stufe - 1) * Einstellungen.ManaProCharakterStufe + s.Mana) * (1 + mech.ManaMehr / 100))
	e.ManaReg = math.floor(manaReg * 10) / 10
	e.LebenReg = s.LebenReg + e.Leben * mech.LebenRegProzent / 100
	e.Schild = math.floor(schild)
	e.SchildLaden = s.SchildLaden
	e.Ruestung = math.floor(ruestung)
	e.Ausweichen = math.min(Einstellungen.MaxAusweichen, math.floor(s.Ausweichen * 10) / 10)
	e.Krit = math.min(75, math.floor(krit * 10) / 10)
	e.KritBonus = math.floor(kritBonus)
	e.Lebensraub = math.min(20, s.Lebensraub)
	e.Angriffstempo = 1 + s.Angriffstempo / 100 -- 1 = normal, 1.2 = 20 % schneller
	e.Tempo = Einstellungen.LaufTempo * (1 + math.min(60, s.Tempo) / 100)
	e.ResGlut = math.min(Einstellungen.MaxWiderstand, s.ResGlut)
	e.ResFrost = math.min(Einstellungen.MaxWiderstand, s.ResFrost)
	e.ResSturm = math.min(Einstellungen.MaxWiderstand, s.ResSturm)
	return e
end

-- Wie viel einer Rüstung gegen einen Treffer dieser Größe abhält (0 bis 0.9)
function Werte.ruestungSchutz(ruestung, schaden)
	if ruestung <= 0 or schaden <= 0 then
		return 0
	end
	return math.min(Einstellungen.MaxRuestungSchutz, ruestung / (ruestung + Einstellungen.RuestungFaktor * schaden))
end

return Werte
