-- Weltkarte.luau
-- Die Daten der WELTKARTE (Taste N oder der Wegpunkt-Stein in der Stadt).
-- Gezeichnet wird sie in Weltkarte.client.luau, gereist wird über das Remote "Reisen"
-- (Gebiete.server.luau). Hier steht nur, WO etwas auf der Karte liegt und WIE die Gegend aussieht.
--
-- Die Karte ist 1096 × 600 Pixel groß, (0, 0) = oben links.
-- Jeder Akt ist ein Reiter oben auf der Karte. Ein Akt hat:
--   Stadt    = Platz der Stadt auf der Karte
--   Gebiete  = Liste: Level = Nummer in Einstellungen.Level, Wegpunkt = Platz des grünen Wegpunkts,
--              Boss = Platz des Boss-Zeichens, Land = Art der Landschaft (siehe Weltkarte.client.luau),
--              Biegung = wie stark der Weg zum nächsten Punkt gebogen ist
-- Neues Gebiet? In Einstellungen.Level eintragen UND hier einen Platz auf der Karte geben.

local Weltkarte = {}

Weltkarte.BREITE = 1096
Weltkarte.HOEHE = 600

Weltkarte.Akte = {
	{
		Name = "Akt I",
		Titel = "Die Grenzlande",
		Stadt = { Name = "Goldene Halle", x = 130, y = 500 },
		Gebiete = {
			{ Level = 1, Wegpunkt = { x = 330, y = 470 }, Boss = { x = 455, y = 395 }, Land = "Felder", Biegung = 40 },
			{ Level = 2, Wegpunkt = { x = 300, y = 245 }, Boss = { x = 420, y = 130 }, Land = "Moor", Biegung = -50 },
			{ Level = 3, Wegpunkt = { x = 640, y = 150 }, Boss = { x = 735, y = 275 }, Land = "Hoehle", Biegung = 45 },
			{ Level = 4, Wegpunkt = { x = 860, y = 420 }, Boss = { x = 975, y = 250 }, Land = "Glut", Biegung = -40 },
		},
	},
	-- Spätere Akte: schon als Reiter sichtbar, aber noch verschlossen
	{ Name = "Akt II", Titel = "Noch verschlossen", Gesperrt = true },
	{ Name = "Akt III", Titel = "Noch verschlossen", Gesperrt = true },
	-- Endspiel: der Atlas (AtlasAnsicht.luau). Öffnet sich, wenn der letzte Boss von Akt I besiegt ist.
	{ Name = "Endspiel", Titel = "Der Atlas", Endspiel = true },
}

-- In welchem Akt liegt ein Level? (gibt Akt-Nummer und Eintrag zurück)
function Weltkarte.finde(levelNummer)
	for aktNr, akt in Weltkarte.Akte do
		for _, g in akt.Gebiete or {} do
			if g.Level == levelNummer then
				return aktNr, g
			end
		end
	end
	return nil
end

return Weltkarte
