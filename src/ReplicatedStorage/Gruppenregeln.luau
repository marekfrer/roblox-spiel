-- Gruppenregeln.luau (ModuleScript, Server und Geräte)
-- Alle Zahlen rund ums GEMEINSAME SPIELEN an einer Stelle. Hier kann man leicht drehen.
--
--   * Gruppe: bis zu MaxGroesse Spieler. Wer einlädt, ist Anführer (sieht man an der Krone).
--   * Gebiete und Karten: Jede Gruppe bekommt ihre EIGENE Kopie eines Gebiets.
--     Wer allein spielt, ist eine Gruppe aus einer Person.
--   * Monster werden stärker, je mehr Spieler im Gebiet sind (LebenProSpieler / SchadenProSpieler).
--   * Beute: Jeder Spieler bekommt seine EIGENE Beute (andere sehen sie gar nicht).
--   * Erfahrung: Jeder in der Nähe bekommt Erfahrung, in der Gruppe gibt es einen kleinen Bonus.

local Gruppenregeln = {}

Gruppenregeln.MaxGroesse = 6 -- so viele Spieler passen in eine Gruppe
Gruppenregeln.EinladungDauer = 30 -- Sekunden, bis eine Einladung verfällt

-- Monsterstärke: Bei 2 Spielern haben Monster +70 % Leben und +10 % Schaden, bei 3 Spielern +140 % / +20 % usw.
Gruppenregeln.LebenProSpieler = 0.7
Gruppenregeln.SchadenProSpieler = 0.1

-- Beute und Erfahrung bekommt jeder Mitspieler, der höchstens so weit (Studs) vom Monster entfernt ist
Gruppenregeln.BeuteReichweite = 150
-- Erfahrung pro Spieler in der Gruppe: 1 Spieler = 100 %, 2 Spieler je 70 %, 3 Spieler je 60 % …
-- (zusammen also mehr als allein, aber jeder einzeln etwas weniger)
function Gruppenregeln.erfahrungsAnteil(anzahl)
	anzahl = math.max(1, anzahl)
	if anzahl == 1 then
		return 1
	end
	return (1 + 0.4 * (anzahl - 1)) / anzahl
end

-- Faktoren für die Monsterstärke bei "anzahl" Spielern im Gebiet
function Gruppenregeln.monsterFaktor(anzahl)
	anzahl = math.max(1, anzahl or 1)
	return 1 + Gruppenregeln.LebenProSpieler * (anzahl - 1), 1 + Gruppenregeln.SchadenProSpieler * (anzahl - 1)
end

-- So viele Kopien eines Gebiets darf es gleichzeitig geben (eine je Gruppe)
Gruppenregeln.MaxKopienProGebiet = 6
-- Abstand der Kopien voneinander (in Z-Richtung, damit sie die Endspiel-Karten in X-Richtung nicht stören)
Gruppenregeln.KopieAbstand = 2400

-- HANDEL
Gruppenregeln.HandelAnfrageDauer = 30 -- Sekunden, bis eine Handelsanfrage verfällt
Gruppenregeln.HandelSperre = 2 -- nach jeder Änderung so viele Sekunden warten, bevor man annehmen kann (Schutz vor Tricks)
Gruppenregeln.HandelMaxItems = 12 -- so viele Items darf jeder höchstens anbieten

return Gruppenregeln
