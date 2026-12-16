-- ItemWuerfel.luau (ModuleScript)
-- Würfelt Items aus: Grundtyp, Seltenheit, Eigenschaften (Vorsilben und Nachsilben) und Namen.
-- Benutzt von Beute.luau (Drops) und Handwerkskunst.luau (Währung am Amboss).
--
-- Eigenschafts-Stufen: Jede Eigenschaft hat bis zu 6 Stufen (angezeigt als T6 … T1, T1 = beste).
-- Welche möglich sind, entscheidet das ITEM-LEVEL des Items (siehe Items.TierAb).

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

-- Würfelt einen Wert innerhalb der Spanne einer Stufe
function ItemWuerfel.modWert(art, tier, legendaer)
	local klein, gross = Items.tierSpanne(art, tier, legendaer)
	return zufall:NextInteger(klein, gross)
end

-- Würfelt eine Stufe für eine Eigenschaft: alle Stufen bis zum Item-Level sind möglich,
-- starke Stufen aber seltener (Items.TierGewicht). mindestTier hebt die untere Grenze an.
function ItemWuerfel.tier(art, il, mindestTier)
	local hoechste = Items.maxTier(art, il)
	local unten = math.clamp(mindestTier or 1, 1, hoechste)
	local summe = 0
	for t = unten, hoechste do
		summe += Items.TierGewicht[t]
	end
	local wurf = zufall:NextNumber(0, summe)
	for t = unten, hoechste do
		wurf -= Items.TierGewicht[t]
		if wurf <= 0 then
			return t
		end
	end
	return unten
end

-- Welche Eigenschaften dürfen noch auf dieses Item? (steht in Items.luau, weil das Gerät es auch braucht)
ItemWuerfel.moeglicheMods = Items.moeglicheMods

-- Baut eine Eigenschaft fertig zusammen (Art, Stufe, Wert)
function ItemWuerfel.mod(item, art, mindestTier)
	local tier = ItemWuerfel.tier(art, Items.il(item), mindestTier)
	return { A = art, W = ItemWuerfel.modWert(art, tier, item.Seltenheit == 4), T = tier, P = Items.Mods[art].P or nil }
end

-- Fügt einem Item EINE neue zufällige Eigenschaft hinzu (wenn noch Platz ist). Gibt true zurück, wenn es klappte.
function ItemWuerfel.modHinzufuegen(item, seite)
	local moeglich = ItemWuerfel.moeglicheMods(item, seite)
	if #moeglich == 0 then
		return false
	end
	table.insert(item.Mods, ItemWuerfel.mod(item, auswahl(moeglich)))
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

-- Würfelt nur die ZAHLEN neu (Stufen und Eigenschaften bleiben). Gebannte bleiben, wie sie sind.
function ItemWuerfel.zahlenNeu(item)
	for _, mod in item.Mods do
		if not mod.F then
			mod.W = ItemWuerfel.modWert(mod.A, mod.T or 1, item.Seltenheit == 4)
		end
	end
end

-- Erzeugt ein neues Item.
-- stufe = Gebietsstufe (1–4), mindestSeltenheit (optional), typ (optional, sonst zufällig),
-- il = Item-Level (optional, sonst aus der Gebietsstufe gewürfelt)
function ItemWuerfel.item(stufe, mindestSeltenheit, typ, il)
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
		IL = il or Items.itemLevel(stufe, false, zufall),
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
