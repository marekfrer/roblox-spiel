-- Werte.luau
-- Rechnet alle Charakterwerte eines Spielers aus: Schaden, Leben, Mana, Rüstung, Krit …
-- Alles fließt hier zusammen:
--   Grundwerte (Einstellungen) + Shop-Upgrades + Charakterstufe + Klasse
--   + angelegte Ausrüstung (Grundwerte und Modifikatoren) + gewählte Knoten im Passivbaum
-- Server UND Gerät benutzen dieselbe Rechnung (das Gerät für die Anzeige).

local HttpService = game:GetService("HttpService")

local Einstellungen = require(script.Parent.Einstellungen)
local Upgrades = require(script.Parent.Upgrades)
local Inventar = require(script.Parent.Inventar)
local Passivbaum = require(script.Parent.Passivbaum)

local Werte = {}

-- Klasse per Id finden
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

-- Wie viele Passivpunkte hat der Spieler noch frei?
function Werte.freiePunkte(player)
	local anzahl = 0
	for _ in Werte.passiv(player) do
		anzahl += 1
	end
	return math.max(0, (player:GetAttribute("Stufe") or 1) - 1 - anzahl)
end

-- Benötigte Erfahrung bis zur nächsten Stufe
function Werte.erfahrungFuer(stufe)
	return math.floor(Einstellungen.ErfahrungsBasis * stufe ^ Einstellungen.ErfahrungsKurve)
end

-- Rechnet alles aus. Gibt eine Tabelle zurück, z. B. { Schaden = 42, Leben = 180, ... }
function Werte.berechnen(player)
	local stufe = player:GetAttribute("Stufe") or 1

	-- Summen aller Modifikatoren (aus Klasse, Ausrüstung und Passivbaum)
	local summe = {
		Schaden = 0, SchadenProzent = 0, Angriffstempo = 0, Krit = 0, Lebensraub = 0,
		Leben = 0, Mana = 0, ManaReg = 0, Ruestung = 0, Tempo = 0,
	}
	local function dazu(werte)
		for art, wert in werte do
			if summe[art] then
				summe[art] += wert
			end
		end
	end

	local klasse = Werte.klasse(player:GetAttribute("Klasse"))
	if klasse then
		dazu(klasse.Werte)
	end

	local grundSchaden = 0
	for platz, item in Inventar.angelegt(player) do
		if platz == "Waffe" then
			grundSchaden += item.Grund or 0
		elseif platz == "Helm" or platz == "Ruestung" then
			summe.Ruestung += item.Grund or 0
		end
		for _, mod in item.Mods do
			dazu({ [mod.A] = mod.W })
		end
	end

	for id in Werte.passiv(player) do
		local k = Passivbaum.Knoten[id]
		if k then
			dazu(k.Werte)
		end
	end

	local ergebnis = {}
	local schaden = Upgrades.schaden(player:GetAttribute("SchadenStufe") or 0) + grundSchaden + summe.Schaden
	ergebnis.Schaden = math.floor(schaden * (1 + summe.SchadenProzent / 100))
	ergebnis.Leben = math.floor(Upgrades.leben(player:GetAttribute("LebenStufe") or 0)
		+ (stufe - 1) * Einstellungen.LebenProCharakterStufe + summe.Leben)
	ergebnis.Mana = math.floor(Einstellungen.StartMana + (stufe - 1) * Einstellungen.ManaProCharakterStufe + summe.Mana)
	ergebnis.ManaReg = Einstellungen.ManaProSekunde + summe.ManaReg
	ergebnis.Ruestung = math.floor(summe.Ruestung)
	ergebnis.Krit = math.min(75, Einstellungen.GrundKrit + summe.Krit)
	ergebnis.Lebensraub = math.min(20, summe.Lebensraub)
	ergebnis.Angriffstempo = 1 + summe.Angriffstempo / 100 -- 1 = normal, 1.2 = 20 % schneller
	ergebnis.Tempo = Einstellungen.LaufTempo * (1 + math.min(60, summe.Tempo) / 100)
	-- Wie viel Schaden die Rüstung abhält (0 bis 0.75)
	ergebnis.Schutz = math.min(0.75, ergebnis.Ruestung / (ergebnis.Ruestung + Einstellungen.RuestungsKonstante))
	return ergebnis
end

return Werte
