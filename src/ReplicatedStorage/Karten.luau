-- Karten.luau (ModuleScript, Server UND Gerät)
-- Die KARTEN des Endspiels. Eine Karte ist ein Gegenstand, mit dem man ein zufälliges Gebiet
-- im Atlas öffnet (Plan: ideen/endspiel-masterprompt.md).
--
-- Eine Karte hat:
--   Id = eindeutige Kennung (Text)
--   T  = Stufe (1 bis 16). Höhere Stufe = stärkere Monster, bessere Beute.
--   S  = Seltenheit: 1 = Gewöhnlich (keine Eigenschaften), 2 = Magisch (1–2), 3 = Selten (3–5)
--   M  = Liste der Eigenschaften: { { A = "Packgroesse", W = 30 }, ... }
-- Gespeichert wird alles als JSON im Spieler-Attribut "Karten" (eine Liste, der "Kartenbeutel").
--
-- Jede Eigenschaft macht die Karte GEFÄHRLICHER und gibt dafür MEHR BEUTE
-- (Beutemenge und Beuteseltenheit steigen mit jeder Eigenschaft). Hier kann man alles feintunen.

local Karten = {}

---------------------------------------------------------------------
-- GRUNDZAHLEN
---------------------------------------------------------------------
Karten.MaxStufe = 16
Karten.BeutelPlaetze = 40 -- so viele Karten passen in den Kartenbeutel
Karten.Versuche = 3 -- so oft darf man in einer Karte sterben (danach ist die Karte verloren)

-- Monsterwerte einer Karte: Grundwerte des letzten Gebiets aus Akt I mal Faktor ^ Stufe
Karten.LebenProStufe = 1.17 -- Stufe 16: etwa 12-mal so viel Leben wie in der Glutfeste
Karten.SchadenProStufe = 1.09 -- Stufe 16: etwa 4-mal so viel Schaden
Karten.GoldProStufe = 1.12
-- Gebietsstufe für die Beute (Item-Stärke): 4 + Kartenstufe / 2 (Stufe 16 = Gebietsstufe 12)
function Karten.beuteStufe(stufe)
	return 4 + math.ceil(stufe / 2)
end
-- Angezeigte Gebietsstufe (für Spieler wie in Akt I: "Gebietsstufe ...")
function Karten.gebietsStufe(stufe)
	return 4 + stufe
end

-- KARTEN-FUNDE: Chance pro Monster (normal / magisch / selten / Boss), eine Karte fallen zu lassen
Karten.FundChance = { 0.012, 0.04, 0.25, 1 }
-- Welche Stufe hat eine gefundene Karte? (Stufe der aktuellen Karte + ...)
--   meist gleich, manchmal +1, Bosse öfter +1 oder +2
Karten.StufeHoch = { Normal = 0.2, Boss = 0.6, ZweiHoch = 0.15 }
-- Seltenheit gefundener Karten (Anteile)
Karten.SeltenheitAnteile = { 55, 33, 12 }
-- Für Akt-I-Monster: Ab hier (Freigeschaltet >= 5, also nach dem Glutkönig) fallen auch dort Karten der Stufe 1
Karten.AktFundChance = 0.01

Karten.SeltenheitNamen = { "Gewöhnlich", "Magisch", "Selten" }
Karten.SeltenheitFarben = {
	Color3.fromRGB(200, 200, 200),
	Color3.fromRGB(110, 140, 255),
	Color3.fromRGB(255, 220, 90),
}
Karten.Farbe = Color3.fromRGB(225, 225, 235) -- Grundfarbe der Karten (fast weiß, wie Pergament mit Silber)

---------------------------------------------------------------------
-- EIGENSCHAFTEN (Modifikatoren)
-- Text: "#" wird durch den Wert ersetzt. Min/Max = Wertebereich.
-- Menge/Seltenheit = so viel % mehr Beute gibt die Eigenschaft zusätzlich.
-- Art "Vor" = Vorsilbe (mehr Monster), "Nach" = Nachsilbe (gefährliche Effekte).
-- Ohne Min/Max hat die Eigenschaft keinen Wert (nur an oder aus).
---------------------------------------------------------------------
Karten.Mods = {
	-- VORSILBEN: mehr und stärkere Monster
	Packgroesse = { Art = "Vor", Text = "+#% Monster pro Gruppe", Min = 20, Max = 45, Menge = 8, Seltenheit = 4 },
	MehrSelten = { Art = "Vor", Text = "+#% seltene Monster", Min = 30, Max = 70, Menge = 6, Seltenheit = 10 },
	MehrMagisch = { Art = "Vor", Text = "+#% magische Monster", Min = 35, Max = 80, Menge = 6, Seltenheit = 6 },
	Gestaehlt = { Art = "Vor", Text = "Monster haben +#% Leben", Min = 20, Max = 45, Menge = 5, Seltenheit = 5 },
	Wuetend = { Art = "Vor", Text = "Monster verursachen +#% Schaden", Min = 15, Max = 30, Menge = 6, Seltenheit = 6 },
	Hast = { Art = "Vor", Text = "Monster sind #% schneller", Min = 10, Max = 20, Menge = 4, Seltenheit = 4 },
	Horden = { Art = "Vor", Text = "Viel mehr Horden", Menge = 7, Seltenheit = 2 },
	Rufer = { Art = "Vor", Text = "Viel mehr Rufer-Gruppen", Menge = 5, Seltenheit = 5 },
	-- NACHSILBEN: gefährliche Effekte
	Widerstand = { Art = "Nach", Text = "Monster haben +#% Widerstand gegen alle Elemente", Min = 15, Max = 30, Menge = 5, Seltenheit = 4 },
	Glut = { Art = "Nach", Text = "Monster verursachen Glutschaden", Menge = 4, Seltenheit = 4, Gruppe = "Element" },
	Frost = { Art = "Nach", Text = "Monster verursachen Frostschaden", Menge = 4, Seltenheit = 4, Gruppe = "Element" },
	Explosionen = { Art = "Nach", Text = "#% der Monster explodieren beim Tod", Min = 20, Max = 40, Menge = 6, Seltenheit = 6 },
	Brand = { Art = "Nach", Text = "Der Boden fängt immer wieder Feuer", Menge = 7, Seltenheit = 7 },
	Vampire = { Art = "Nach", Text = "Seltene Monster stehlen Leben", Menge = 4, Seltenheit = 5 },
	Duerre = { Art = "Nach", Text = "Kontrollpunkte füllen keine Tränke auf", Menge = 6, Seltenheit = 6 },
	Sterblich = { Art = "Nach", Text = "Nur 1 Versuch (statt " .. Karten.Versuche .. ")", Menge = 10, Seltenheit = 10 },
	Elite = { Art = "Nach", Text = "Seltene Monster haben eine Eigenschaft mehr", Menge = 5, Seltenheit = 8 },
}
-- Reihenfolge (für Anzeige und Zufall)
Karten.ModListe = {
	"Packgroesse", "MehrSelten", "MehrMagisch", "Gestaehlt", "Wuetend", "Hast", "Horden", "Rufer",
	"Widerstand", "Glut", "Frost", "Explosionen", "Brand", "Vampire", "Duerre", "Sterblich", "Elite",
}

---------------------------------------------------------------------
-- ANZEIGE
---------------------------------------------------------------------
function Karten.name(karte)
	return "Karte · Stufe " .. (karte.T or 1)
end

function Karten.farbe(karte)
	return Karten.SeltenheitFarben[karte.S or 1] or Karten.Farbe
end

-- Text einer Eigenschaft, z. B. "+30% Monster pro Gruppe"
function Karten.modText(mod)
	local def = Karten.Mods[mod.A]
	if not def then
		return "?"
	end
	return (def.Text:gsub("#", tostring(mod.W or "")))
end

---------------------------------------------------------------------
-- WERTE: alle Eigenschaften einer Karte zusammengerechnet.
-- Gibt eine Tabelle zurück, die Endspiel.server.luau beim Bauen der Monster benutzt.
---------------------------------------------------------------------
function Karten.werte(karte)
	local w = {
		Packgroesse = 0, MehrSelten = 0, MehrMagisch = 0, Leben = 0, Schaden = 0, Tempo = 0,
		Widerstand = 0, Element = nil, Explosionen = 0,
		Horden = false, Rufer = false, Brand = false, Vampire = false, Duerre = false, Sterblich = false, Elite = false,
		Menge = 0, Seltenheit = 0,
	}
	for _, mod in karte.M or {} do
		local def = Karten.Mods[mod.A]
		if def then
			local wert = mod.W or 0
			if mod.A == "Packgroesse" then w.Packgroesse += wert
			elseif mod.A == "MehrSelten" then w.MehrSelten += wert
			elseif mod.A == "MehrMagisch" then w.MehrMagisch += wert
			elseif mod.A == "Gestaehlt" then w.Leben += wert
			elseif mod.A == "Wuetend" then w.Schaden += wert
			elseif mod.A == "Hast" then w.Tempo += wert
			elseif mod.A == "Widerstand" then w.Widerstand += wert
			elseif mod.A == "Glut" or mod.A == "Frost" then w.Element = mod.A
			elseif mod.A == "Explosionen" then w.Explosionen += wert
			else w[mod.A] = true
			end
			w.Menge += def.Menge or 0
			w.Seltenheit += def.Seltenheit or 0
		end
	end
	-- Seltenheit der Karte selbst gibt auch etwas Bonus (wie bei echten Action-RPGs)
	if (karte.S or 1) == 2 then
		w.Menge += 5
	elseif (karte.S or 1) == 3 then
		w.Menge += 12
		w.Seltenheit += 8
	end
	return w
end

-- Liste von Textzeilen für den Infokasten (mit RichText-Farben)
function Karten.beschreibung(karte, atlasBonus)
	local zeilen = {}
	local w = Karten.werte(karte)
	table.insert(zeilen, "Gebietsstufe " .. Karten.gebietsStufe(karte.T or 1))
	local menge = w.Menge + (atlasBonus and atlasBonus.Menge or 0)
	local selten = w.Seltenheit + (atlasBonus and atlasBonus.Seltenheit or 0)
	if menge > 0 then
		table.insert(zeilen, "<font color=\"#e6c88c\">+" .. menge .. "% Beutemenge</font>")
	end
	if selten > 0 then
		table.insert(zeilen, "<font color=\"#e6c88c\">+" .. selten .. "% Beuteseltenheit</font>")
	end
	if #(karte.M or {}) > 0 then
		table.insert(zeilen, "")
		for _, mod in karte.M do
			table.insert(zeilen, "<font color=\"#8ca0ff\">" .. Karten.modText(mod) .. "</font>")
		end
	end
	return zeilen
end

---------------------------------------------------------------------
-- WÜRFELN (nur der Server benutzt das, aber es schadet nicht, dass es hier steht)
---------------------------------------------------------------------
local zufall = Random.new()

local function neueId()
	return string.format("k%08x", zufall:NextInteger(0, 0x7fffffff))
end

-- Eine zufällige Eigenschaft hinzufügen, die die Karte noch nicht hat
function Karten.modHinzufuegen(karte)
	local hat = {}
	local gruppe = {}
	for _, mod in karte.M do
		hat[mod.A] = true
		local g = Karten.Mods[mod.A] and Karten.Mods[mod.A].Gruppe
		if g then
			gruppe[g] = true
		end
	end
	local frei = {}
	for _, name in Karten.ModListe do
		local def = Karten.Mods[name]
		if not hat[name] and not (def.Gruppe and gruppe[def.Gruppe]) then
			table.insert(frei, name)
		end
	end
	if #frei == 0 then
		return false
	end
	local name = frei[zufall:NextInteger(1, #frei)]
	local def = Karten.Mods[name]
	local mod = { A = name }
	if def.Min then
		-- Höhere Kartenstufen würfeln etwas höhere Werte
		local anteil = math.clamp(zufall:NextNumber() * 0.7 + (karte.T or 1) / Karten.MaxStufe * 0.3, 0, 1)
		mod.W = math.floor(def.Min + (def.Max - def.Min) * anteil + 0.5)
	end
	table.insert(karte.M, mod)
	return true
end

-- Neue Karte würfeln. seltenheit optional (sonst nach Anteilen).
function Karten.wuerfeln(stufe, seltenheit)
	stufe = math.clamp(math.floor(stufe or 1), 1, Karten.MaxStufe)
	if not seltenheit then
		local a = Karten.SeltenheitAnteile
		local wurf = zufall:NextNumber() * (a[1] + a[2] + a[3])
		seltenheit = if wurf < a[1] then 1 elseif wurf < a[1] + a[2] then 2 else 3
	end
	local karte = { Id = neueId(), T = stufe, S = seltenheit, M = {} }
	local anzahl = if seltenheit == 2 then zufall:NextInteger(1, 2) elseif seltenheit == 3 then zufall:NextInteger(3, 5) else 0
	for _ = 1, anzahl do
		Karten.modHinzufuegen(karte)
	end
	return karte
end

-- Prüft eine Karte aus den Spielerdaten (falls etwas Kaputtes drinsteht)
function Karten.gueltig(karte)
	return typeof(karte) == "table" and typeof(karte.Id) == "string" and typeof(karte.T) == "number"
		and karte.T >= 1 and karte.T <= Karten.MaxStufe
end

return Karten
