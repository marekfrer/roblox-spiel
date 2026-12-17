-- Aufstieg.luau (ModuleScript)
-- AUFSTIEGSKLASSEN: Jede der 4 Klassen kann sich später auf eine von ZWEI Aufstiegsklassen
-- spezialisieren (Plan: ideen/aufstieg-masterprompt.md). Vorbild sind große Action-RPGs,
-- Namen, Knoten und Werte sind hier aber alle eigen.
--
-- So funktioniert es (für Marek erklärt):
--   1. PRÜFUNG DER AHNEN: eine Arena mit Monsterwellen und einem Wächter am Ende.
--      Es gibt 4 Prüfungen. Jede geschaffte Prüfung gibt 2 AUFSTIEGSPUNKTE (höchstens 8).
--   2. Nach der ersten Prüfung wählt man EINE Aufstiegsklasse. Die Wahl gilt, bis man die Klasse wechselt.
--   3. Jede Aufstiegsklasse hat einen kleinen eigenen Baum: ein Startpunkt und 3 Zweige mit je
--      4 Knoten (klein → BEDEUTEND → klein → BEDEUTEND). Mit 8 Punkten bekommt man also nie alles:
--      Man muss sich entscheiden, wie im großen Passivbaum.
--   4. Bedeutende Knoten haben echte MECHANIKEN (z. B. "Besiegte Gegner explodieren").
--      Diese stecken als "A_…"-Werte in Werte.berechnen und werden in Kampf.luau / SkillDienst benutzt.
--
-- Liegt in ReplicatedStorage, weil Server (Regeln) und Gerät (Anzeige) dieselben Daten brauchen.

local Aufstieg = {}

Aufstieg.PunkteProPruefung = 2

---------------------------------------------------------------------
-- MECHANIKEN ("A_"-Werte). Alle werden addiert. Werte.berechnen gibt jeden als "A_Name" aus
-- (0 = aus), der Server legt sie als Attribut "W_A_Name" an den Spieler.
---------------------------------------------------------------------
Aufstieg.Mechaniken = {
	"SchadenMehr", -- % mehr Schaden (immer)
	"LebenMehr", "RuestungMehr", "SchildMehr", "ManaMehr", -- % mehr von diesem Wert
	"LebenRegProzent", -- % des höchsten Lebens pro Sekunde
	"SchwerMehr", -- % mehr Schaden mit schweren Treffern
	"WehrlosMehr", -- % mehr gegen betäubte, eingefrorene oder gebrochene Gegner
	"HinrichtenMehr", -- % mehr gegen Gegner unter 35 % Leben
	"VolleLebenMehr", -- % mehr, solange du (fast) volles Leben hast
	"NiedrigLebenMehr", -- % mehr, solange du unter 50 % Leben hast
	"KritMehr", -- kritische Treffer machen % mehr Schaden
	"RauschMehr", -- nach jedem Sieg 4 Sekunden lang % mehr Schaden ("Rausch")
	"TotLeben", -- jeder Sieg heilt % deines Lebens
	"TotMana", -- jeder Sieg gibt % deines Manas zurück
	"TotExplosion", -- besiegte Gegner explodieren mit % ihres Lebens als Glutschaden
	"TotKriegsruf", -- % Chance, bei einem Sieg 4 Sekunden Kriegsruf zu bekommen
	"KriegsrufMehr", -- % mehr Schaden zusätzlich, solange der Kriegsruf wirkt
	"Kettenblitz", -- % Chance, dass ein Sturmtreffer auf einen zweiten Gegner überspringt
	"KaelteMehr", -- % mehr Kälteaufbau (Gegner frieren schneller ein)
	"UnterkuehltMehr", "BrennendMehr", "GeschocktMehr", -- % mehr gegen Gegner in diesem Zustand
	"BrandMehr", -- Brand macht % mehr Schaden
	"WenigerKoerper", "WenigerElement", -- % weniger erlittener Körper- bzw. Elementarschaden
	"SchildWeniger", -- % weniger erlittener Schaden, solange der Schutzschild nicht leer ist
	"Block", -- % Chance, einen Angriff ganz zu blocken
	"Zeitumkehr", -- 1 = an: unter 35 % Leben bekommst du 40 % zurück (alle 20 Sekunden)
	"Abklingzeit", -- Abklingzeiten laufen % schneller ab
	"ManaKosten", -- Fertigkeiten kosten % weniger Mana
	"Blutmagie", -- 1 = an: Fertigkeiten kosten Leben statt Mana
}

-- Feste Zahlen der Mechaniken an einer Stelle (zum Ausprobieren und Feinschleifen)
Aufstieg.Regeln = {
	HinrichtenGrenze = 0.35, -- unter 35 % Leben gilt ein Gegner als "geschwächt"
	VolleLebenGrenze = 0.95,
	NiedrigLebenGrenze = 0.5,
	RauschDauer = 4,
	KriegsrufDauer = 4,
	ExplosionRadius = 9,
	KettenblitzRadius = 14,
	KettenblitzAnteil = 0.6, -- der Sprung macht 60 % des Treffers
	ZeitumkehrGrenze = 0.35,
	ZeitumkehrHeilung = 0.4,
	ZeitumkehrAbklingzeit = 20,
}

---------------------------------------------------------------------
-- BAUSTEINE FÜR DIE BÄUME
---------------------------------------------------------------------
-- kleiner Knoten: nur Werte (Text kommt automatisch aus Items.modText)
local function klein(name, werte)
	return { Name = name, Art = "klein", Werte = werte, A = {} }
end
-- bedeutender Knoten: eigener Text (eine Zeile pro Wirkung), Werte und Mechaniken
local function gross(name, text, werte, a)
	return { Name = name, Art = "gross", Text = text, Werte = werte or {}, A = a or {} }
end

---------------------------------------------------------------------
-- DIE ACHT AUFSTIEGSKLASSEN (zwei je Klasse)
-- Zweige = 3 Listen mit je 4 Knoten: klein, bedeutend, klein, bedeutend
---------------------------------------------------------------------
Aufstieg.Liste = {
	-- WÄCHTER ------------------------------------------------------
	{
		Id = "Koloss", Klasse = "Waechter", Name = "Koloss",
		Kurz = "Gewaltige Treffer, Betäubung und ein Körper wie ein Berg.",
		Beschreibung = "Der Riese unter den Kämpfern. Seine schweren Schläge werfen Gegner um, "
			.. "und kaum etwas dringt durch seine Rüstung.",
		Farbe = Color3.fromRGB(196, 160, 104),
		Zweige = {
			{
				klein("Dicke Haut", { Leben = 15 }),
				gross("Riesenwuchs", { "15 % mehr Leben" }, {}, { LebenMehr = 15 }),
				klein("Eisenhaut", { Ruestung = 20 }),
				gross("Fels in der Brandung", { "40 % mehr Rüstung", "10 % weniger erlittener Körperschaden" }, {}, { RuestungMehr = 40, WenigerKoerper = 10 }),
			},
			{
				klein("Schwerer Arm", { WuchtProzent = 15 }),
				gross("Bebenfaust", { "Schwere Treffer machen 30 % mehr Schaden" }, { WuchtProzent = 30 }, { SchwerMehr = 30 }),
				klein("Brecher", { KoerperProzent = 10 }),
				gross("Titanenschlag", { "40 % mehr Schaden gegen betäubte, eingefrorene", "oder gebrochene Gegner" }, {}, { WehrlosMehr = 40 }),
			},
			{
				klein("Zähigkeit", { LebenReg = 2 }),
				gross("Unverwüstlich", { "Regeneriert 1,5 % deines Lebens pro Sekunde" }, {}, { LebenRegProzent = 1.5 }),
				klein("Gestählt", { ResGlut = 8, ResFrost = 8, ResSturm = 8 }),
				gross("Letztes Bollwerk", { "Unter 50 % Leben: 25 % mehr Schaden", "15 % Chance, Angriffe zu blocken" }, {}, { NiedrigLebenMehr = 25, Block = 15 }),
			},
		},
	},
	{
		Id = "Kriegsherold", Klasse = "Waechter", Name = "Kriegsherold",
		Kurz = "Kriegsrufe, Siegesrausch und Kraft aus jedem besiegten Feind.",
		Beschreibung = "Er ruft die Ahnen in die Schlacht. Jeder Sieg treibt ihn weiter an, "
			.. "und die Gefallenen zerbersten in Glut.",
		Farbe = Color3.fromRGB(220, 120, 60),
		Zweige = {
			{
				klein("Kampfeslust", { SchadenProzent = 8 }),
				gross("Schlachtruf der Ahnen", { "Während des Kriegsrufs 25 % mehr Schaden" }, {}, { KriegsrufMehr = 25 }),
				klein("Taktgeber", { Angriffstempo = 4 }),
				gross("Ruf ohne Ende", { "Siege geben mit 20 % Chance 4 Sekunden Kriegsruf" }, {}, { TotKriegsruf = 20 }),
			},
			{
				klein("Kampfeslust", { SchadenProzent = 8 }),
				gross("Siegesrausch", { "Nach jedem Sieg 4 Sekunden lang 20 % mehr Schaden" }, {}, { RauschMehr = 20 }),
				klein("Vorwärts!", { Tempo = 3 }),
				gross("Blut der Gefallenen", { "Jeder Sieg heilt 4 % deines Lebens" }, {}, { TotLeben = 4 }),
			},
			{
				klein("Wappenrock", { Ruestung = 20 }),
				gross("Ahnenschild", { "20 % Chance, Angriffe zu blocken" }, {}, { Block = 20 }),
				klein("Standhaft", { Leben = 15 }),
				gross("Totenwache", { "Besiegte Gegner explodieren:", "10 % ihres Lebens als Glutschaden" }, {}, { TotExplosion = 10 }),
			},
		},
	},
	-- KLINGENTÄNZER ------------------------------------------------
	{
		Id = "Schattenklinge", Klasse = "Klingentaenzer", Name = "Schattenklinge",
		Kurz = "Tödliche kritische Treffer und Hinrichtungen geschwächter Gegner.",
		Beschreibung = "Ein Schatten mit Klinge. Trifft dort, wo es wehtut, "
			.. "und beendet jeden Kampf, sobald der Gegner wankt.",
		Farbe = Color3.fromRGB(170, 70, 200),
		Zweige = {
			{
				klein("Scharfer Blick", { Krit = 2 }),
				gross("Schwachstelle", { "Kritische Treffer machen 25 % mehr Schaden" }, {}, { KritMehr = 25 }),
				klein("Tiefer Schnitt", { KritBonus = 15 }),
				gross("Todesmal", { "40 % mehr Schaden gegen Gegner unter 35 % Leben" }, {}, { HinrichtenMehr = 40 }),
			},
			{
				klein("Leichtfuß", { Ausweichen = 3 }),
				gross("Nebelschritt", { "+12 % Ausweichen", "+8 % Laufgeschwindigkeit" }, { Ausweichen = 12, Tempo = 8 }),
				klein("Flink", { Tempo = 3 }),
				gross("Unberührt", { "30 % mehr Schaden bei vollem Leben" }, {}, { VolleLebenMehr = 30 }),
			},
			{
				klein("Wirbel", { Angriffstempo = 4 }),
				gross("Blutklinge", { "3 % des Schadens als Leben zurück" }, { Lebensraub = 3 }),
				klein("Klingenkunst", { NahkampfProzent = 10 }),
				gross("Jagdfieber", { "Nach jedem Sieg 4 Sekunden lang 15 % mehr Schaden", "Jeder Sieg heilt 2 % deines Lebens" }, {}, { RauschMehr = 15, TotLeben = 2 }),
			},
		},
	},
	{
		Id = "Sturmlaeufer", Klasse = "Klingentaenzer", Name = "Sturmläufer",
		Kurz = "Blitze, die von Feind zu Feind springen, und rasendes Tempo.",
		Beschreibung = "Schneller als der Donner. Seine Klingen tragen den Sturm in sich, "
			.. "und kein Gegner bleibt lange allein getroffen.",
		Farbe = Color3.fromRGB(120, 200, 255),
		Zweige = {
			{
				klein("Funkenflug", { SturmProzent = 10 }),
				gross("Kettenblitz", { "Sturmtreffer springen mit 30 % Chance", "auf einen weiteren Gegner über" }, {}, { Kettenblitz = 30 }),
				klein("Spannung", { Schockchance = 5 }),
				gross("Gewittersturm", { "25 % mehr Schaden gegen geschockte Gegner" }, {}, { GeschocktMehr = 25 }),
			},
			{
				klein("Flink", { Tempo = 3 }),
				gross("Rückenwind", { "+10 % Laufgeschwindigkeit", "+8 % Angriffstempo" }, { Tempo = 10, Angriffstempo = 8 }),
				klein("Wirbel", { Angriffstempo = 4 }),
				gross("Sturmschritt", { "Abklingzeiten laufen 20 % schneller ab" }, {}, { Abklingzeit = 20 }),
			},
			{
				klein("Geerdet", { ResSturm = 12 }),
				gross("Funkenleib", { "+6 Sturmschaden", "20 % erhöhter Sturmschaden" }, { SturmSchaden = 6, SturmProzent = 20 }),
				klein("Klarer Kopf", { Mana = 15 }),
				gross("Gewitterfront", { "Jeder Sieg gibt 6 % Mana zurück", "Nach jedem Sieg 4 Sekunden lang 10 % mehr Schaden" }, {}, { TotMana = 6, RauschMehr = 10 }),
			},
		},
	},
	-- RUNENWIRKER --------------------------------------------------
	{
		Id = "Frostweber", Klasse = "Runenwirker", Name = "Frostweber",
		Kurz = "Gegner frieren schneller ein, ein dicker Schild schützt.",
		Beschreibung = "Webt Eis in seine Runen. Wer ihm zu nahe kommt, erstarrt, "
			.. "und zerspringt beim nächsten Treffer.",
		Farbe = Color3.fromRGB(140, 220, 255),
		Zweige = {
			{
				klein("Raureif", { FrostProzent = 10 }),
				gross("Klirrende Kälte", { "50 % mehr Kälteaufbau (Gegner frieren schneller ein)" }, {}, { KaelteMehr = 50 }),
				klein("Eiskristall", { FrostProzent = 10 }),
				gross("Zersplittern", { "40 % mehr Schaden gegen betäubte, eingefrorene", "oder gebrochene Gegner" }, {}, { WehrlosMehr = 40 }),
			},
			{
				klein("Runenhaut", { Schild = 15 }),
				gross("Eispanzer", { "30 % mehr Schutzschild" }, {}, { SchildMehr = 30 }),
				klein("Schnelle Runen", { SchildLaden = 15 }),
				gross("Winterwacht", { "15 % weniger erlittener Schaden,", "solange dein Schutzschild nicht leer ist" }, {}, { SchildWeniger = 15 }),
			},
			{
				klein("Runenflug", { GeschossProzent = 10 }),
				gross("Frostrunen", { "+6 Frostschaden", "20 % erhöhter Geschossschaden" }, { FrostSchaden = 6, GeschossProzent = 20 }),
				klein("Kaltblütig", { ResFrost = 12 }),
				gross("Kältester Kern", { "25 % mehr Schaden gegen unterkühlte Gegner" }, {}, { UnterkuehltMehr = 25 }),
			},
		},
	},
	{
		Id = "Zeitbieger", Klasse = "Runenwirker", Name = "Zeitbieger",
		Kurz = "Schnellere Abklingzeiten, weniger Manakosten und eine zweite Chance.",
		Beschreibung = "Er biegt die Zeit wie Glas. Seine Runen sind schneller wieder bereit, "
			.. "und einmal im Kampf dreht er die Uhr zurück.",
		Farbe = Color3.fromRGB(230, 200, 120),
		Zweige = {
			{
				klein("Fließende Zeit", { ManaReg = 1 }),
				gross("Beschleunigte Zeit", { "Abklingzeiten laufen 25 % schneller ab" }, {}, { Abklingzeit = 25 }),
				klein("Tiefer Brunnen", { Mana = 15 }),
				gross("Zeitschleife", { "Fertigkeiten kosten 25 % weniger Mana" }, {}, { ManaKosten = 25 }),
			},
			{
				klein("Runenhaut", { Schild = 15 }),
				gross("Zeitumkehr", { "Fällst du unter 35 % Leben, bekommst du 40 % zurück", "(höchstens alle 20 Sekunden)" }, {}, { Zeitumkehr = 1 }),
				klein("Ausweichschritt", { Ausweichen = 3 }),
				gross("Gedehnter Augenblick", { "10 % weniger erlittener Körper- und Elementarschaden" }, {}, { WenigerKoerper = 10, WenigerElement = 10 }),
			},
			{
				klein("Runenkraft", { SchadenProzent = 8 }),
				gross("Zeitriss", { "Jeder Sieg gibt 8 % Mana zurück", "15 % mehr Mana" }, {}, { TotMana = 8, ManaMehr = 15 }),
				klein("Fließende Zeit", { ManaReg = 1 }),
				gross("Stillstand", { "30 % mehr Schaden gegen betäubte, eingefrorene", "oder gebrochene Gegner" }, {}, { WehrlosMehr = 30 }),
			},
		},
	},
	-- ASCHENRUFER --------------------------------------------------
	{
		Id = "Glutfuerst", Klasse = "Aschenrufer", Name = "Glutfürst",
		Kurz = "Feinde brennen länger und heißer, Besiegte explodieren in Glut.",
		Beschreibung = "Herr der Flammen. Was er anzündet, brennt, bis nur Asche bleibt, "
			.. "und selbst die Asche explodiert noch.",
		Farbe = Color3.fromRGB(255, 110, 40),
		Zweige = {
			{
				klein("Funken", { GlutProzent = 10 }),
				gross("Ewiges Feuer", { "Brand macht 50 % mehr Schaden" }, {}, { BrandMehr = 50 }),
				klein("Zunder", { Brandchance = 5 }),
				gross("Aschenregen", { "25 % mehr Schaden gegen brennende Gegner" }, {}, { BrennendMehr = 25 }),
			},
			{
				klein("Glutblut", { Leben = 15 }),
				gross("Glutexplosion", { "Besiegte Gegner explodieren:", "15 % ihres Lebens als Glutschaden" }, {}, { TotExplosion = 15 }),
				klein("Weite Flammen", { FlaecheProzent = 10 }),
				gross("Feuersbrunst", { "25 % erhöhter Flächenschaden", "20 % erhöhter Glutschaden" }, { FlaecheProzent = 25, GlutProzent = 20 }),
			},
			{
				klein("Hitzefest", { ResGlut = 12 }),
				gross("Flammenherz", { "15 % weniger erlittener Elementarschaden" }, {}, { WenigerElement = 15 }),
				klein("Glimmen", { LebenReg = 2 }),
				gross("Brennende Seele", { "Regeneriert 1 % deines Lebens pro Sekunde", "Jeder Sieg heilt 2 % deines Lebens" }, {}, { LebenRegProzent = 1, TotLeben = 2 }),
			},
		},
	},
	{
		Id = "Aschenpriester", Klasse = "Aschenrufer", Name = "Aschenpriester",
		Kurz = "Opfert das eigene Blut für rohe Macht und heilt sich an jedem Treffer.",
		Beschreibung = "Sein Blut ist sein Mana. Je näher er dem Tod ist, desto gefährlicher wird er, "
			.. "und jeder Treffer gibt ihm Leben zurück.",
		Farbe = Color3.fromRGB(200, 40, 60),
		Zweige = {
			{
				klein("Starkes Herz", { Leben = 20 }),
				gross("Blutmagie", { "Fertigkeiten kosten Leben statt Mana", "20 % mehr Leben" }, {}, { Blutmagie = 1, LebenMehr = 20 }),
				klein("Blutdurst", { Lebensraub = 1 }),
				gross("Rote Ernte", { "4 % des Schadens als Leben zurück" }, { Lebensraub = 4 }),
			},
			{
				klein("Opferwille", { SchadenProzent = 8 }),
				gross("Blutrausch", { "Unter 50 % Leben: 35 % mehr Schaden" }, {}, { NiedrigLebenMehr = 35 }),
				klein("Harte Hand", { KoerperProzent = 10 }),
				gross("Opfergabe", { "Jeder Sieg heilt 5 % deines Lebens" }, {}, { TotLeben = 5 }),
			},
			{
				klein("Funken", { GlutProzent = 10 }),
				gross("Aschenblut", { "Brand macht 30 % mehr Schaden", "+10 % Chance, Gegner in Brand zu setzen" }, { Brandchance = 10 }, { BrandMehr = 30 }),
				klein("Wappenrock", { Ruestung = 20 }),
				gross("Dunkler Pakt", { "15 % mehr Schaden", "10 % weniger Leben" }, {}, { SchadenMehr = 15, LebenMehr = -10 }),
			},
		},
	},
}

---------------------------------------------------------------------
-- KNOTEN AUFBAUEN: Ids, Plätze für die Zeichnung und Nachbarn
-- Id eines Knotens = "<Aufstieg>_<Zweig>_<Nr>", Start = "<Aufstieg>_S"
-- Zeichnung: Startpunkt unten in der Mitte, drei Zweige fächern nach oben auf
-- (Fläche 560 × 420, (0, 0) = oben links).
---------------------------------------------------------------------
Aufstieg.BREITE, Aufstieg.HOEHE = 560, 420
local START_X, START_Y = 280, 370
local ABSTAND = 78
local WINKEL = { -52, 0, 52 } -- Grad, 0 = gerade nach oben

Aufstieg.Knoten = {} -- Aufstieg.Knoten[id] = Knoten
Aufstieg.NachId = {} -- Aufstieg.NachId["Koloss"] = Eintrag aus Aufstieg.Liste

for _, a in Aufstieg.Liste do
	Aufstieg.NachId[a.Id] = a
	local start = { Id = a.Id .. "_S", Name = a.Name, Art = "start", Werte = {}, A = {}, x = START_X, y = START_Y,
		Nachbarn = {}, Aufstieg = a.Id }
	a.Start = start
	a.KnotenListe = { start }
	Aufstieg.Knoten[start.Id] = start
	for z, zweig in a.Zweige do
		local w = math.rad(WINKEL[z])
		local vorher = start
		for nr, k in zweig do
			k.Id = a.Id .. "_" .. z .. "_" .. nr
			k.Aufstieg = a.Id
			k.Zweig, k.Nr = z, nr
			-- leicht gebogen: je weiter außen, desto mehr dreht der Zweig zur Seite
			local biegung = w * (1 + nr * 0.06)
			k.x = START_X + math.sin(biegung) * ABSTAND * nr
			k.y = START_Y - math.cos(biegung) * ABSTAND * nr
			k.Nachbarn = { vorher.Id }
			table.insert(vorher.Nachbarn, k.Id)
			Aufstieg.Knoten[k.Id] = k
			table.insert(a.KnotenListe, k)
			vorher = k
		end
	end
end

-- Die zwei Aufstiegsklassen einer Klasse (in fester Reihenfolge)
function Aufstieg.fuerKlasse(klassenId)
	local liste = {}
	for _, a in Aufstieg.Liste do
		if a.Klasse == klassenId then
			table.insert(liste, a)
		end
	end
	return liste
end

---------------------------------------------------------------------
-- REGELN FÜR DAS VERTEILEN (Server prüft, Gerät zeigt an)
---------------------------------------------------------------------
-- Wie viele Punkte hat jemand mit so vielen geschafften Prüfungen?
function Aufstieg.punkteGesamt(pruefungen)
	return math.clamp(math.floor(tonumber(pruefungen) or 0), 0, #Aufstieg.Pruefungen) * Aufstieg.PunkteProPruefung
end

-- Liste von Ids → Menge { [id] = true }, nur gültige Knoten der richtigen Aufstiegsklasse
function Aufstieg.menge(liste, aufstiegId)
	local m = {}
	if typeof(liste) ~= "table" then
		return m
	end
	for _, id in liste do
		local k = Aufstieg.Knoten[id]
		if k and k.Art ~= "start" and k.Aufstieg == aufstiegId then
			m[id] = true
		end
	end
	return m
end

function Aufstieg.anzahl(menge)
	local n = 0
	for _ in menge do
		n += 1
	end
	return n
end

-- Darf dieser Knoten jetzt gewählt werden? (grenzt an Start oder einen gewählten Knoten)
function Aufstieg.erreichbar(id, menge, aufstiegId)
	local k = Aufstieg.Knoten[id]
	if not k or k.Art == "start" or k.Aufstieg ~= aufstiegId or menge[id] then
		return false
	end
	for _, n in k.Nachbarn do
		if menge[n] or n == aufstiegId .. "_S" then
			return true
		end
	end
	return false
end

-- Ist eine gespeicherte Auswahl zusammenhängend (jeder Knoten über gewählte Knoten mit dem Start verbunden)?
function Aufstieg.gueltig(menge, aufstiegId)
	local start = aufstiegId .. "_S"
	if not Aufstieg.Knoten[start] then
		return next(menge) == nil
	end
	local erreicht = { [start] = true }
	local offen = { start }
	while #offen > 0 do
		local id = table.remove(offen)
		for _, n in Aufstieg.Knoten[id].Nachbarn do
			if menge[n] and not erreicht[n] then
				erreicht[n] = true
				table.insert(offen, n)
			end
		end
	end
	for id in menge do
		if not erreicht[id] then
			return false
		end
	end
	return true
end

---------------------------------------------------------------------
-- DIE PRÜFUNGEN DER AHNEN (gebaut und gesteuert von ServerScriptService/Pruefung.server.luau)
--   Freigeschaltet = so weit muss man in Akt I sein (Attribut "Freigeschaltet": 3 = zwei Bosse besiegt,
--                    5 = Glutkönig besiegt), Stufe = Charakterstufe
--   Level = von welchem Gebiet die Monster kommen, Faktor = Leben und Schaden mal …
--   Wellen = so viele Monsterwellen vor dem Wächter
---------------------------------------------------------------------
Aufstieg.Pruefungen = {
	{ Name = "Erste Prüfung", Freigeschaltet = 3, Stufe = 1, Level = 2, Faktor = 1.0, Wellen = 3,
		Bedingung = "Besiege den Boss des Nebelmoors" },
	{ Name = "Zweite Prüfung", Freigeschaltet = 5, Stufe = 1, Level = 4, Faktor = 1.15, Wellen = 3,
		Bedingung = "Besiege den Glutkönig (Ende von Akt I)" },
	{ Name = "Dritte Prüfung", Freigeschaltet = 5, Stufe = 25, Level = 4, Faktor = 1.8, Wellen = 4,
		Bedingung = "Erreiche Charakterstufe 25" },
	{ Name = "Vierte Prüfung", Freigeschaltet = 5, Stufe = 35, Level = 4, Faktor = 2.6, Wellen = 5,
		Bedingung = "Erreiche Charakterstufe 35" },
}

-- EHRE: In der Prüfung zählt nicht nur das Leben. Jeder Treffer kostet auch Ehre.
-- Ist die Ehre aufgebraucht (oder stirbt man), ist die Prüfung verloren.
Aufstieg.Ehre = {
	Start = 100,
	ProLebensProzent = 0.7, -- verlorene Lebensprozent × 0,7 = verlorene Ehre
	NachWelle = 20, -- nach jeder geschafften Welle kommt so viel Ehre zurück
}

-- FLÜCHE: Vor jeder Welle legt sich ein neuer Fluch auf die Prüfung (sie bleiben bis zum Ende).
Aufstieg.Flueche = {
	{ Id = "Rasend", Name = "Rasende Ahnen", Text = "Monster sind 25 % schneller" },
	{ Id = "Steinhaut", Name = "Steinhaut", Text = "Monster haben 40 % mehr Leben" },
	{ Id = "Ehrlos", Name = "Ehrlose Wunden", Text = "Du verlierst 50 % mehr Ehre" },
	{ Id = "Glutboden", Name = "Glutboden", Text = "Immer wieder brennt der Boden unter dir" },
	{ Id = "Elite", Name = "Ahnengarde", Text = "Viel mehr magische und seltene Monster" },
	{ Id = "Klingen", Name = "Scharfe Klingen", Text = "Monster machen 25 % mehr Schaden" },
}

-- Darf der Spieler diese Prüfung betreten? Gibt (ja/nein, Grund) zurück.
-- stand = { Freigeschaltet, Stufe, Pruefungen }
function Aufstieg.pruefungOffen(nummer, stand)
	local p = Aufstieg.Pruefungen[nummer]
	if not p then
		return false, "Gibt es nicht"
	end
	if (stand.Pruefungen or 0) < nummer - 1 then
		return false, "Schaffe zuerst die " .. Aufstieg.Pruefungen[nummer - 1].Name
	end
	if (stand.Freigeschaltet or 1) < p.Freigeschaltet or (stand.Stufe or 1) < p.Stufe then
		return false, p.Bedingung
	end
	return true, nil
end

return Aufstieg
