-- BossBeute.luau (ModuleScript)
-- EINZIGARTIGE BOSS-ITEMS: Jeder Boss hat eigene Items mit festen Eigenschaften und einem Spruch
-- (Liste in ReplicatedStorage/BossDaten.luau unter "Beute"). Sie leuchten in der Legendär-Farbe.
--   * Der ERSTE Sieg über einen Boss (seit dem Betreten des Spiels) bringt immer eins.
--   * Danach mit der Chance Einstellungen.BossEinzigartigChance.
-- Einzigartige Items kann man nicht umwürfeln (nur Härteöl/Nietblech für Qualität wirken), siehe HandwerkRegeln.luau.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Items = require(ReplicatedStorage.Items)
local Beute = require(script.Parent.Beute)

local BossBeute = {}

local zufall = Random.new()
local schonBesiegt = {} -- schonBesiegt[player][bossName] = true (nur für diese Sitzung)

-- Wie stark wachsen feste Werte (Schaden, Leben …) mit der Gebietsstufe? Wie bei normaler Beute.
local function stufenFaktor(stufe)
	return 1 + (stufe - 1) * Einstellungen.BeuteBonusProLevel
end

-- Baut ein einzigartiges Item aus seiner Beschreibung in BossDaten
function BossBeute.itemBauen(vorlage, stufe)
	-- Grundtyp suchen (z. B. "Henkersklinge" → Schaden 5–9)
	local basis = nil
	for _, b in Items.Basen[vorlage.Typ] or {} do
		if b[1] == vorlage.Basis then
			basis = b
		end
	end
	basis = basis or (Items.Basen[vorlage.Typ] and Items.Basen[vorlage.Typ][1]) or { vorlage.Basis, "Leben", 10, 10 }
	local grund = basis[4] * stufenFaktor(stufe) -- einzigartig = immer der Höchstwert
	if basis[2] == "Ausweichen" or basis[2] == "Krit" then
		grund = basis[4] + (stufe - 1)
	end
	local mods = {}
	for _, m in vorlage.Mods do
		local art, wert, waechst = m[1], m[2], m[3]
		if waechst then
			wert = math.floor(wert * stufenFaktor(stufe))
		end
		local def = Items.Mods[art]
		-- Einzigartige Eigenschaften zählen als stärkste Stufe (Anzeige "T1")
		local stufeMax = if Items.tierAnzahl then Items.tierAnzahl(art) else 3
		table.insert(mods, { A = art, W = wert, T = stufeMax, P = (def and def.P) or nil })
	end
	return {
		Id = string.sub(HttpService:GenerateGUID(false), 2, 9),
		Name = vorlage.Name,
		Typ = vorlage.Typ,
		Basis = basis[1],
		Seltenheit = 4,
		Einzigartig = true,
		Spruch = vorlage.Spruch,
		Stufe = stufe,
		IL = if Items.itemLevel then Items.itemLevel(stufe, true) else nil, -- Item-Level (Boss-Beute etwas höher)
		Qualitaet = 0,
		Grund = math.max(1, math.floor(grund)),
		GrundArt = basis[2],
		Mods = mods,
	}
end

-- Wird aufgerufen, wenn ein Boss stirbt. daten = Eintrag aus BossDaten (kann nil sein).
function BossBeute.fallenLassen(position, player, bossName, daten, stufe)
	if not player or not daten or not daten.Beute or #daten.Beute == 0 then
		return
	end
	schonBesiegt[player] = schonBesiegt[player] or {}
	local erster = not schonBesiegt[player][bossName]
	schonBesiegt[player][bossName] = true
	if erster or zufall:NextNumber() < Einstellungen.BossEinzigartigChance then
		local vorlage = daten.Beute[zufall:NextInteger(1, #daten.Beute)]
		Beute.itemObjektFallenLassen(position, BossBeute.itemBauen(vorlage, stufe or 1), player)
	end
end

Players.PlayerRemoving:Connect(function(player)
	schonBesiegt[player] = nil
end)

return BossBeute
