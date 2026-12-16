-- Upgrades.luau
-- Rechnet aus, was ein Upgrade kostet und was es bringt.
-- Liegt in ReplicatedStorage, weil Server (beim Kaufen) UND Spieler-Gerät
-- (für die Anzeige im Shop) dieselben Zahlen brauchen.

local Einstellungen = require(script.Parent.Einstellungen)

local Upgrades = {}

-- Preis für die NÄCHSTE Stufe. art = "Schaden" oder "Leben", stufe = aktuelle Stufe (0, 1, 2 …)
function Upgrades.preis(art, stufe)
	local start = if art == "Schaden" then Einstellungen.SchadenPreisStart else Einstellungen.LebenPreisStart
	-- Beispiel bei Start 10 und Faktor 1.5: 10, 15, 22, 33, 50 …
	return math.floor(start * Einstellungen.PreisFaktor ^ stufe)
end

-- Schaden pro Schlag bei dieser Schaden-Stufe
function Upgrades.schaden(stufe)
	return Einstellungen.SchwertSchaden + stufe * Einstellungen.SchadenProStufe
end

-- Maximale Lebenspunkte bei dieser Leben-Stufe
function Upgrades.leben(stufe)
	return Einstellungen.StartLeben + stufe * Einstellungen.LebenProStufe
end

return Upgrades
