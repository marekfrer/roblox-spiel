-- ItemWuerfel.luau (ModuleScript)
-- Würfelt Items aus: Grundtyp, Seltenheit, Eigenschaften (Vorsilben und Nachsilben) und Namen.
-- Benutzt von Beute.luau (Drops) und Handwerk.server.luau (Materialien am Amboss).
--
-- Eigenschafts-Stufen: Jede Eigenschaft hat Stufe 1 bis 3. Höhere Stufen = höhere Werte,
-- sie sind aber erst in späteren Gebieten möglich (Gebiet 1: nur Stufe 1, Gebiet 3+: bis Stufe 3).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Items = require(ReplicatedStorage.Items)

local ItemWuerfel = {}

local zufall = Random.new()

local function auswahl(liste)
	return liste[zufall:NextInteger(1, #liste)]
end

-- Namen
local BEIWOERTER = {
	{ "Rostige(r)", "Alte(r)", "Schlichte(r)", "Grobe(r)" },
	{ "Geschärfte(r)", "Schwere(r)", "Funkelnde(r)", "Kalte(r)", "Gezeichnete(r)" },
}
local NAME_ANFANG = { "Grabes", "Aschen", "Sturm", "Blut", "Dorn", "Nacht", "Eis", "Glut", "Knochen", "Mond", "Raben", "Moder" }
local NAME_ENDE = { "Krone", "Biss", "Ruf", "Schwur", "Sang", "Fall", "Zorn", "Herz", "Fluch", "Wacht", "Schrei", "Griff" }
local LEGENDAER_ZUSATZ = { "der Verdammten", "des Weltenendes", "der Dämmerung", "der Seelen", "der letzten Wacht" }

function ItemWuerfel.name(seltenheit, basis)
	if seltenheit <= 2 then
		local beiwort = string.gsub(auswahl(BEIWOERTER[seltenheit]), "%(r%)", "")
		return beiwort .. " " .. basis
	end
	-- Seltene Items: zufälliger Zwei-Wort-Name wie "Grabes Krone"
	local name = auswahl(NAME_ANFANG) .. " " .. auswahl(NAME_ENDE)
	if seltenheit == 4 then
		name ..= " " .. auswahl(LEGENDAER_ZUSATZ)
	end
	return name
end

function ItemWuerfel.seltenheit()
	local summe = 0
	for _, s in Einstellungen.Seltenheiten do
		summe += s.Chance
	end
	local wurf = zufall:NextNumber(0, summe)
	for nummer, s in Einstellungen.Seltenheiten do
		wurf -= s.Chance
		if wurf <= 0 then
			return nummer
		end
	end
	return 1
end

local function gebietsFaktor(stufe)
	return 1 + (stufe - 1) * Einstellungen.BeuteBonusProLevel
end

-- Würfelt den Wert einer Eigenschaft
local function modWert(art, stufe, tier, legendaer)
	local def = Items.Mods[art]
	local basis = zufall:NextNumber(def.Min, def.Max)
	local wert = basis * gebietsFaktor(stufe) * (1 + (tier - 1) * 0.35) * (if legendaer then 1.3 else 1)
	return math.max(1, math.floor(wert))
end

-- Fügt einem Item EINE neue zufällige Eigenschaft hinzu (wenn noch Platz ist). Gibt true zurück, wenn es klappte.
function ItemWuerfel.modHinzufuegen(item)
	local s = item.Seltenheit
	local vor, nach = 0, 0
	local vorhanden = {}
	for _, mod in item.Mods do
		vorhanden[mod.A] = true
		if mod.P then
			vor += 1
		else
			nach += 1
		end
	end
	local moeglich = {}
	for art, def in Items.Mods do
		if not vorhanden[art] and table.find(def.Arten, item.Typ) then
			if (def.P and vor < Items.MaxVorsilben[s]) or (not def.P and nach < Items.MaxNachsilben[s]) then
				table.insert(moeglich, art)
			end
		end
	end
	if #moeglich == 0 then
		return false
	end
	table.sort(moeglich) -- feste Reihenfolge, dann ist das Würfeln fair
	local art = auswahl(moeglich)
	local maxTier = math.clamp(item.Stufe or 1, 1, 3)
	local tier = zufall:NextInteger(1, maxTier)
	table.insert(item.Mods, { A = art, W = modWert(art, item.Stufe or 1, tier, s == 4), T = tier, P = Items.Mods[art].P or nil })
	return true
end

-- Würfelt alle Eigenschaften neu (Anzahl passend zur Seltenheit)
function ItemWuerfel.modsNeu(item, anzahl)
	item.Mods = {}
	local s = item.Seltenheit
	anzahl = anzahl or zufall:NextInteger(Items.ModAnzahl[s][1], Items.ModAnzahl[s][2])
	for _ = 1, anzahl do
		if not ItemWuerfel.modHinzufuegen(item) then
			break
		end
	end
end

-- Erzeugt ein neues Item.
-- stufe = Gebietsstufe (1–4), mindestSeltenheit (optional), typ (optional, sonst zufällig)
function ItemWuerfel.item(stufe, mindestSeltenheit, typ)
	local seltenheit = math.max(ItemWuerfel.seltenheit(), mindestSeltenheit or 1)
	typ = typ or auswahl(Items.Arten)
	local basis = auswahl(Items.Basen[typ])
	local grund = zufall:NextInteger(basis[3], basis[4]) * gebietsFaktor(stufe)
	if basis[2] == "Ausweichen" or basis[2] == "Krit" then
		grund = zufall:NextInteger(basis[3], basis[4]) + (stufe - 1) -- Prozentwerte wachsen langsamer
	end
	local item = {
		Id = string.sub(HttpService:GenerateGUID(false), 2, 9),
		Typ = typ,
		Basis = basis[1],
		Seltenheit = seltenheit,
		Stufe = stufe,
		Qualitaet = 0,
		Grund = math.max(1, math.floor(grund)),
		GrundArt = basis[2],
		Mods = {},
	}
	ItemWuerfel.modsNeu(item)
	item.Name = ItemWuerfel.name(seltenheit, basis[1])
	return item
end

return ItemWuerfel
