-- Einstellungen.luau
-- Alle wichtigen Zahlen des Spiels an EINER Stelle.
-- Server und Spieler-Geräte lesen sie mit:
--   local Einstellungen = require(game.ReplicatedStorage.Einstellungen)
--
-- Tipp: Hier kannst du gefahrlos Zahlen ändern, um das Spiel leichter
-- oder schwerer zu machen. Speichern, und Rojo schickt es nach Studio.

local Einstellungen = {
	SpielName = "Aschenwacht", -- Arbeitstitel (eigener Name, kein fremdes Spiel)

	---------------------------------------------------------------------
	-- GEFÜHL & AUSSEHEN (nur Anzeige, ändert nichts an den Spielwerten)
	---------------------------------------------------------------------
	Schadenszahlen = true, -- true = Schadenszahlen fliegen über getroffenen Monstern hoch (false = aus)
	Hitstop = true, -- kurzes Anhalten der Animationen bei schweren Treffern
	Kamerawackeln = 1, -- Stärke des Kamerawackelns (0 = aus, 1 = normal, 1.5 = stark)
	-- Schwert-Effekte (SchwertVfx.luau): leuchtende Bögen, Bodenbruch, Scherben
	SchwertVfxFarbe = "Rot", -- "Rot" = immer rot wie im Video, "Element" = Farbe von Glut/Frost/Sturm
	VfxMenge = 1, -- weniger Scherben und Teilchen bei schwachem Rechner: 0.5
	Bildblitz = true, -- kurzer heller Blitz und starkes Leuchten bei schweren Treffern
	Leichen = true, -- besiegte Monster fallen um und bleiben ein paar Sekunden liegen
	LeichenDauer = 6, -- so viele Sekunden

	---------------------------------------------------------------------
	-- CHARAKTER
	---------------------------------------------------------------------
	StartLeben = 100, -- Lebenspunkte ohne Upgrades
	StartGold = 0,
	StartMana = 50,
	ManaProSekunde = 4,
	LebenProCharakterStufe = 6,
	ManaProCharakterStufe = 3,
	GrundKrit = 5, -- 5 % Chance auf einen kritischen Treffer
	KritBonus = 100, -- kritische Treffer machen +100 % Schaden (also doppelt)
	LaufTempo = 14, -- etwas langsamer als normal: jede Aktion zählt
	MaxWiderstand = 75, -- Widerstände gegen Glut, Frost, Sturm höchstens 75 %
	MaxAusweichen = 50, -- höchstens 50 % Chance, einem Angriff auszuweichen

	-- ATTRIBUTE: Kraft, Gewandtheit, Geist (kommen von Klasse, Passivbaum und Ausrüstung)
	-- So viel bringt EIN Punkt:
	KraftLeben = 1, -- +1 Leben
	KraftKoerperProzent = 0.2, -- +0,2 % Körperschaden
	GewandtheitAngriffstempo = 0.1, -- +0,1 % Angriffstempo
	GewandtheitAusweichen = 0.1, -- +0,1 % Ausweichen
	GeistMana = 1, -- +1 Mana
	GeistSchild = 0.5, -- +0,5 Schutzschild

	-- SCHUTZSCHILD: eine zweite Lebensleiste, die zuerst Schaden abfängt
	SchildWartezeit = 3, -- so viele Sekunden ohne Treffer, dann lädt der Schild
	SchildLadenProSekunde = 0.25, -- lädt 25 % des Maximums pro Sekunde

	-- RÜSTUNG: hält Körperschaden ab. Abgehalten = Rüstung / (Rüstung + 10 × Schaden).
	-- Gegen kleine Treffer wirkt Rüstung also stärker als gegen große!
	RuestungFaktor = 10,
	MaxRuestungSchutz = 0.9,

	---------------------------------------------------------------------
	-- KLASSEN: Startwerte, Attribute, ein eigener Start-Skill und ein eigener Startpunkt
	-- im Passivbaum. Welche Skills man benutzt, entscheidet trotzdem jeder selbst.
	---------------------------------------------------------------------
	Klassen = {
		{
			Id = "Waechter",
			Name = "Wächter",
			Beschreibung = "Ein Bollwerk aus Stahl. Viel Leben und Rüstung, schwere Schläge, die Gegner betäuben.",
			Farbe = Color3.fromRGB(210, 170, 80),
			Attribute = { Kraft = 20, Gewandtheit = 10, Geist = 10 },
			Werte = { Leben = 30, Ruestung = 30, FlaecheProzent = 15 },
			StartSkill = "Erdstoss",
		},
		{
			Id = "Klingentaenzer",
			Name = "Klingentänzer",
			Beschreibung = "Schnell und tödlich. Schlägt schneller zu, trifft öfter kritisch und weicht Angriffen aus.",
			Farbe = Color3.fromRGB(220, 70, 60),
			Attribute = { Kraft = 12, Gewandtheit = 20, Geist = 8 },
			Werte = { Angriffstempo = 10, Krit = 5, Tempo = 5, Ausweichen = 8 },
			StartSkill = "Klingensprint",
		},
		{
			Id = "Runenwirker",
			Name = "Runenwirker",
			Beschreibung = "Meister der Runen. Viel Mana und Schutzschild, starke Geschosse und Frost.",
			Farbe = Color3.fromRGB(90, 150, 255),
			Attribute = { Kraft = 10, Gewandtheit = 10, Geist = 20 },
			Werte = { Mana = 40, ManaReg = 2, GeschossProzent = 20, Schild = 20 },
			StartSkill = "Frostwelle",
		},
		{
			Id = "Aschenrufer",
			Name = "Aschenrufer",
			Beschreibung = "Halb Krieger, halb Feuerbeschwörer. Setzt alles in Brand und hält selbst viel aus.",
			Farbe = Color3.fromRGB(255, 120, 40),
			Attribute = { Kraft = 15, Gewandtheit = 10, Geist = 15 },
			Werte = { GlutProzent = 25, Brandchance = 10, ResGlut = 15 },
			StartSkill = "Glutwall",
		},
	},
	-- Diese Skills hat jeder Charakter von Anfang an (dazu der Start-Skill der Klasse)
	StartSkills = { "Klingenhieb", "Glutgeschoss", "Wirbelklinge" },

	---------------------------------------------------------------------
	-- ERFAHRUNG UND STUFEN
	---------------------------------------------------------------------
	ErfahrungsBasis = 40, -- Erfahrung für die nächste Stufe = Basis × Stufe ^ Kurve
	ErfahrungsKurve = 1.6,
	MaxStufe = 60,

	---------------------------------------------------------------------
	-- WAFFE UND SHOP-UPGRADES
	---------------------------------------------------------------------
	SchwertSchaden = 25, -- Grundschaden ohne Upgrades
	SchadenProStufe = 10,
	LebenProStufe = 25,
	SchadenPreisStart = 10,
	LebenPreisStart = 10,
	PreisFaktor = 1.5,
	UmskillenProKnoten = 3, -- Passivbaum zurücksetzen kostet 3 Gold pro Knoten

	---------------------------------------------------------------------
	-- ZUSTÄNDE (siehe Zustaende.luau)
	---------------------------------------------------------------------
	Brand = { Chance = 20, Dauer = 4, Anteil = 0.4 }, -- 40 % des Glutschadens pro Sekunde
	Kaelte = { Aufbau = 200, Verlangsamung = 0.3, VerlangsamungDauer = 2, FrierDauer = 1.5 },
	Schock = { Chance = 20, Dauer = 4, MehrSchaden = 0.2 }, -- geschockte Ziele nehmen 20 % mehr Schaden
	Wucht = { Aufbau = 60, BetaeubtDauer = 2, Bereit = 70 }, -- ab 70 % ist ein Ziel "bereit" zum Betäuben
	Gebrochen = { Dauer = 6, MehrKoerper = 0.25 }, -- gebrochene Rüstung: 25 % mehr Körperschaden
	Zerschmettern = 0.3, -- Bonus gegen betäubte oder eingefrorene Ziele bei schweren Treffern

	---------------------------------------------------------------------
	-- AUSWEICHROLLE (Leertaste): keine Unverwundbarkeit, aber man rollt durch Gegner hindurch
	---------------------------------------------------------------------
	RolleStrecke = 12,
	RolleDauer = 0.35,
	RolleErholung = 0.2,

	---------------------------------------------------------------------
	-- TRÄNKE (Taste 1 = Leben, Taste 2 = Mana). Laden sich durch Kills auf.
	---------------------------------------------------------------------
	Traenke = {
		Leben = { Heilung = 0.5, Dauer = 2, Max = 3 },
		Mana = { Heilung = 0.6, Dauer = 2, Max = 3 },
	},
	TrankProKill = 0.25, -- jeder Kill füllt eine Viertel-Ladung auf

	---------------------------------------------------------------------
	-- BEUTE
	---------------------------------------------------------------------
	BeuteChance = 0.22, -- Chance auf ein Item pro normalem Monster
	RunensteinChance = 0.04, -- Chance auf einen Runenstein (neuer Skill)
	VerstaerkungChance = 0.03, -- Chance auf eine Verstärkung
	MaterialChance = 0.12, -- Chance auf ein Handwerks-Material
	BeuteLebensdauer = 90,
	InventarPlaetze = 60, -- 12 × 5 Felder
	TruhePlaetze = 60,
	Seltenheiten = {
		{ Name = "Gewöhnlich", Farbe = Color3.fromRGB(200, 200, 200), Chance = 60 },
		{ Name = "Magisch", Farbe = Color3.fromRGB(110, 140, 255), Chance = 28 },
		{ Name = "Selten", Farbe = Color3.fromRGB(255, 220, 90), Chance = 10 },
		{ Name = "Legendär", Farbe = Color3.fromRGB(200, 120, 50), Chance = 2 },
	},
	BeuteBonusProLevel = 0.6, -- Items aus späteren Gebieten sind stärker

	---------------------------------------------------------------------
	-- MONSTER
	---------------------------------------------------------------------
	MonsterSichtweite = 60, -- ab dieser Entfernung bemerkt es dich
	MonsterAusholZeit = 0.55, -- Zeit zum Ausweichen vor einem normalen Schlag
	MonsterErholung = 0.6, -- nach einem Schlag kurz verwundbar
	MaxAktiveMonster = 40, -- höchstens so viele Monster gleichzeitig
	MagischChance = 0.14, -- Grundwert; jedes Gebiet hat unten eigene Chancen
	SeltenChance = 0.05,
	EliteBonusProLevel = 0.03,

	-- Boss-Grundwerte (mal die normalen Monsterwerte des Gebiets).
	-- Jeder Boss kann in Level[...].Boss eigene LebenFaktor/SchadenFaktor haben, die gelten dann.
	BossLebenFaktor = 14,
	BossSchadenFaktor = 1.8,
	BossGoldFaktor = 15,
	BossGroesse = 2.4,
	BossErschoepft = 1.6, -- nach großen Angriffen so lange verwundbar (+30 % Schaden)
	-- BOSSKÄMPFE (Ablauf und Angriffe je Boss: ReplicatedStorage/BossDaten.luau, Steuerung: Bosse.luau)
	BossIntro = 3.2, -- so lange zeigt die Kamera den Boss mit Namen, bevor der Kampf losgeht
	BossWutStandard = 180, -- nach so vielen Sekunden gerät ein Boss in RASEREI (schneller, härter)
	BossWutSchaden = 1.5, -- Schaden in Raserei (mal)
	BossEinzigartigChance = 0.4, -- Chance auf ein einzigartiges Boss-Item (der erste Sieg pro Boss bringt immer eins)
	KonterDauer = 4, -- Wer mit der Rolle durch einen Angriff rollt, macht so lange mehr Schaden …
	KonterBonus = 0.25, -- … nämlich 25 % mehr

	---------------------------------------------------------------------
	-- GEBIETE ALS LANDSCHAFT (Plan: ideen/level-masterprompt-2.md)
	-- Monster stehen in Gruppen ("Packs") in der Welt und werden aktiv, wenn man näher kommt.
	---------------------------------------------------------------------
	PackAktivierung = 85, -- so nah muss man an ein Pack kommen, damit es erscheint (Nebel verdeckt das Auftauchen)

	-- SCHWIERIGKEIT: oben umschalten, alles andere passt sich an.
	-- Leben/Schaden = mal die Werte der Gebiete, Elite = mal die Chance auf magische/seltene Monster.
	Schwierigkeit = "Normal", -- "Leicht", "Normal" oder "Schwer"
	SchwierigkeitStufen = {
		Leicht = { Leben = 0.7, Schaden = 0.65, Elite = 0.6, Beute = 0.8 },
		Normal = { Leben = 1, Schaden = 1, Elite = 1, Beute = 1 },
		Schwer = { Leben = 1.4, Schaden = 1.35, Elite = 1.5, Beute = 1.4 },
	},
	-- Je tiefer im Gebiet, desto gefährlicher: pro erreichtem Kontrollpunkt +7 % Leben und Schaden
	-- und mehr Elite-Monster. So steigt die Spannung bis zum Boss.
	GefahrProKontrollpunkt = 0.07,
	EliteProKontrollpunkt = 0.03,

	-- PACK-ARTEN (Zusammensetzung einer Monstergruppe). Jedes Gebiet würfelt mit eigenen Anteilen.
	--   Horde    = viele schwache Nahkämpfer einer Art (zum Wegmähen, fühlt sich stark an)
	--   Gemischt = Nahkämpfer vorne, Schützen dahinter (muss man sortieren)
	--   Magisch  = kleine Gruppe, alle magisch (blau, je eine Eigenschaft)
	--   Selten   = ein seltener Anführer (gelb, 3 Eigenschaften) mit Gefolge
	--   Rufer    = ein Rufer mit Leibwache (Rufer zuerst töten!)
	PackArten = { "Horde", "Gemischt", "Magisch", "Selten", "Rufer" },
	NebenpfadGoldFaktor = 8, -- Gold in einer Schatztruhe = GoldProMonster × Faktor
	NebenpfadItems = 2, -- so viele Items (mindestens magisch) liegen in einer Truhe (Elite: +1)

	---------------------------------------------------------------------
	-- GEBIETE ("Level"). Jedes Gebiet ist eine Landschaft mit einer Grundform und einer Boss-Arena am Ende.
	-- Form: "Pfad" (gewunden), "Ring" (zwei Wege um einen Felsen), "Raute" (Haupthöhle mit Abzweigen), "U"
	-- Rollen der Monster: Stuermer (Nahkampf), Schuetze (Fernkampf), Rufer (holt Verstärkung
	-- oder stärkt andere), Schildtraeger (blockt Treffer von vorne).
	---------------------------------------------------------------------
	Level = {
		{
			Name = "Verfallene Felder",
			Stufe = 1,
			PortalFarbe = Color3.fromRGB(255, 140, 50),
			MonsterLeben = 70, MonsterSchaden = 8, MonsterTempo = 10, GoldProMonster = 4, BonusGold = 25,
			Form = "Pfad", PackGroesse = { 3, 5 },
			-- Erstes Gebiet: viele Horden zum Reinkommen, kaum Elite
			Packs = { Horde = 5, Gemischt = 3, Magisch = 1, Selten = 0.5, Rufer = 1 },
			MagischChance = 0.06, SeltenChance = 0.02,
			Widerstand = {}, -- Monster-Widerstände (z. B. { Glut = 30 })
			Monster = {
				{ Name = "Moderling", Rolle = "Stuermer", Farbe = Color3.fromRGB(110, 75, 55), Augen = Color3.fromRGB(255, 90, 30), Anteil = 6 },
				{ Name = "Knochenschleuderer", Rolle = "Schuetze", Farbe = Color3.fromRGB(170, 160, 135), Augen = Color3.fromRGB(255, 200, 80), Anteil = 2, LebenFaktor = 0.7 },
				{ Name = "Grabrufer", Rolle = "Rufer", Farbe = Color3.fromRGB(80, 70, 90), Augen = Color3.fromRGB(180, 255, 120), Anteil = 1, LebenFaktor = 0.9 },
			},
			Boss = { Name = "Der Erntebrecher", Farbe = Color3.fromRGB(95, 70, 45), Augen = Color3.fromRGB(255, 70, 20),
				Angriffe = { "Stampfer", "Bodenlinie", "Sprung" }, LebenFaktor = 10, SchadenFaktor = 1.5 },
			Aussehen = {
				-- Boden aus Roblox-"Terrain": verdorrtes Gras (wiegt sich im Wind), Weg aus Schlamm
				Boden = Color3.fromRGB(88, 80, 54), BodenMaterial = Enum.Material.Grass,
				Weg = Color3.fromRGB(72, 60, 46), WegMaterial = Enum.Material.Mud,
				Wetter = "Staub", -- schwebender Staub, ein paar Funken von Feuern
				Huegel = Enum.Material.Ground,
				Wand = Color3.fromRGB(118, 110, 96), WandMaterial = Enum.Material.Cobblestone, -- alte Feldsteinmauern
				Deko = { "Fels", "ToterBaum", "Zaun", "Grabstein", "Karren", "Galgen", "Schaedelpfahl", "Leiche", "Heuballen", "Vogelscheuche", "Fass", "Busch" },
				-- Wahrzeichen: große Bauwerke an Lichtungen, an denen man sich orientiert
				Wahrzeichen = { "Muehle", "Ruine", "Bogen" },
				Lager = "Bauern", -- wie die Monsterlager aussehen (Lagerfeuer, Kisten, Fässer)
				Teilchen = Color3.fromRGB(200, 190, 150),
			},
			-- Licht: heller als früher (Marek: "zu dunkel"), aber weiter Abendstimmung.
			-- Helligkeit = Lighting.Brightness, Belichtung = Lighting.ExposureCompensation
			Licht = { Uhrzeit = 17.4, Ambient = Color3.fromRGB(84, 78, 70), Draussen = Color3.fromRGB(128, 120, 106),
				Nebel = Color3.fromRGB(200, 190, 170), Dichte = 0.3, Toenung = Color3.fromRGB(255, 242, 228),
				Saettigung = -0.12, Kontrast = 0.12, Dunst = 1.4, Bodennebel = Color3.fromRGB(165, 155, 135),
				Helligkeit = 1.8, Belichtung = 0.1 },
		},
		{
			Name = "Nebelmoor",
			Stufe = 2,
			PortalFarbe = Color3.fromRGB(120, 200, 160),
			MonsterLeben = 170, MonsterSchaden = 14, MonsterTempo = 10, GoldProMonster = 9, BonusGold = 70,
			Form = "Ring", PackGroesse = { 3, 6 },
			Packs = { Horde = 4, Gemischt = 3, Magisch = 2, Selten = 1, Rufer = 2 },
			MagischChance = 0.1, SeltenChance = 0.04,
			Widerstand = { Frost = 20 },
			Monster = {
				{ Name = "Moorleiche", Rolle = "Stuermer", Farbe = Color3.fromRGB(70, 85, 65), Augen = Color3.fromRGB(160, 255, 140), Anteil = 5, LebenFaktor = 1.2 },
				{ Name = "Irrlicht", Rolle = "Schuetze", Farbe = Color3.fromRGB(120, 170, 190), Augen = Color3.fromRGB(150, 240, 255), Anteil = 3, LebenFaktor = 0.6, Element = "Frost" },
				{ Name = "Totenglöckner", Rolle = "Rufer", Farbe = Color3.fromRGB(60, 55, 50), Augen = Color3.fromRGB(255, 230, 120), Anteil = 1, Staerkt = true },
			},
			Boss = { Name = "Der Moorfürst", Farbe = Color3.fromRGB(55, 70, 50), Augen = Color3.fromRGB(150, 255, 160),
				Angriffe = { "Stampfer", "Salve", "Adds" }, Element = "Frost", LebenFaktor = 13, SchadenFaktor = 1.7 },
			Aussehen = {
				Boden = Color3.fromRGB(44, 54, 40), BodenMaterial = Enum.Material.LeafyGrass,
				Weg = Color3.fromRGB(64, 62, 50), WegMaterial = Enum.Material.Ground,
				Wetter = "Regen", -- Nieselregen, Irrlichter, Wasserlöcher neben dem Weg
				Wasser = true,
				Huegel = Enum.Material.Ground,
				Wand = Color3.fromRGB(86, 94, 82), WandMaterial = Enum.Material.Slate, -- moosiger Schiefer
				Deko = { "Grabstein", "Grabstein", "ToterBaum", "Kerze", "Fels", "Schaedelpfahl", "Leiche", "ToterBaum", "Busch", "Pilz", "Baumstumpf" },
				Wahrzeichen = { "Gruft", "Ruine", "Bogen" },
				Lager = "Gruft",
				Teilchen = Color3.fromRGB(170, 255, 190),
			},
			Licht = { Uhrzeit = 18.6, Ambient = Color3.fromRGB(66, 78, 82), Draussen = Color3.fromRGB(104, 120, 124),
				Nebel = Color3.fromRGB(150, 170, 170), Dichte = 0.38, Toenung = Color3.fromRGB(225, 242, 238),
				Saettigung = -0.22, Kontrast = 0.14, Dunst = 2, Bodennebel = Color3.fromRGB(160, 185, 180),
				Helligkeit = 1.6, Belichtung = 0.15 },
		},
		{
			Name = "Dunkle Höhle",
			Stufe = 3,
			PortalFarbe = Color3.fromRGB(110, 90, 255),
			MonsterLeben = 330, MonsterSchaden = 22, MonsterTempo = 12, GoldProMonster = 18, BonusGold = 150,
			Form = "Raute", PackGroesse = { 4, 6 },
			Packs = { Horde = 3, Gemischt = 4, Magisch = 3, Selten = 1.5, Rufer = 1 },
			MagischChance = 0.14, SeltenChance = 0.06,
			Widerstand = { Frost = 30 },
			Monster = {
				{ Name = "Höhlengeist", Rolle = "Stuermer", Farbe = Color3.fromRGB(75, 55, 95), Augen = Color3.fromRGB(80, 220, 255), Anteil = 5, Tempo = 13 },
				{ Name = "Kristallspucker", Rolle = "Schuetze", Farbe = Color3.fromRGB(90, 120, 150), Augen = Color3.fromRGB(140, 230, 255), Anteil = 3, LebenFaktor = 0.7, Element = "Frost" },
				{ Name = "Schildkriecher", Rolle = "Schildtraeger", Farbe = Color3.fromRGB(85, 80, 95), Augen = Color3.fromRGB(255, 120, 200), Anteil = 2, LebenFaktor = 1.4, Tempo = 8 },
			},
			Boss = { Name = "Die Höhlenmutter", Farbe = Color3.fromRGB(70, 50, 90), Augen = Color3.fromRGB(100, 230, 255),
				Angriffe = { "Sprung", "Salve", "Adds", "Stampfer" }, Element = "Frost", LebenFaktor = 15, SchadenFaktor = 1.8 },
			Aussehen = {
				Boden = Color3.fromRGB(48, 46, 54), BodenMaterial = Enum.Material.Slate,
				Weg = Color3.fromRGB(62, 60, 70), WegMaterial = Enum.Material.Rock,
				Wetter = "Hoehle", -- Sporen und glitzernder Kristallstaub
				Huegel = Enum.Material.Slate,
				Wand = Color3.fromRGB(82, 76, 94), WandMaterial = Enum.Material.Rock, -- Höhlenfels
				Berg = Enum.Material.Slate, -- Material der Berge rundherum (sonst Fels)
				Deko = { "Tropfstein", "Kristall", "Fels", "Fels", "Pilz", "Stuetzbalken", "Lore", "Netz" },
				Wahrzeichen = { "Kristallherz", "Stollen", "Bogen" },
				Lager = "Mine",
				Teilchen = Color3.fromRGB(120, 200, 255),
				Decke = true,
			},
			Licht = { Uhrzeit = 0, Ambient = Color3.fromRGB(72, 68, 92), Draussen = Color3.fromRGB(76, 76, 100),
				Nebel = Color3.fromRGB(80, 80, 115), Dichte = 0.3, Toenung = Color3.fromRGB(228, 230, 255),
				Saettigung = -0.12, Kontrast = 0.14, Dunst = 1, Bodennebel = Color3.fromRGB(85, 85, 120),
				Helligkeit = 1.4, Belichtung = 0.3 },
		},
		{
			Name = "Glutfeste",
			Stufe = 4,
			PortalFarbe = Color3.fromRGB(255, 50, 30),
			MonsterLeben = 640, MonsterSchaden = 34, MonsterTempo = 13, GoldProMonster = 35, BonusGold = 300,
			Form = "U", PackGroesse = { 4, 7 },
			Packs = { Horde = 3, Gemischt = 4, Magisch = 3, Selten = 2.5, Rufer = 2 },
			MagischChance = 0.18, SeltenChance = 0.08,
			Widerstand = { Glut = 40 },
			Monster = {
				{ Name = "Glutdämon", Rolle = "Stuermer", Farbe = Color3.fromRGB(90, 30, 25), Augen = Color3.fromRGB(255, 200, 50), Anteil = 5, Element = "Glut" },
				{ Name = "Aschenschütze", Rolle = "Schuetze", Farbe = Color3.fromRGB(60, 50, 45), Augen = Color3.fromRGB(255, 120, 40), Anteil = 3, LebenFaktor = 0.7, Element = "Glut" },
				{ Name = "Glutpriester", Rolle = "Rufer", Farbe = Color3.fromRGB(110, 40, 30), Augen = Color3.fromRGB(255, 230, 140), Anteil = 1 },
				{ Name = "Basaltwächter", Rolle = "Schildtraeger", Farbe = Color3.fromRGB(45, 40, 40), Augen = Color3.fromRGB(255, 90, 30), Anteil = 2, LebenFaktor = 1.5, Tempo = 9 },
			},
			Boss = { Name = "Der Glutkönig", Farbe = Color3.fromRGB(80, 25, 20), Augen = Color3.fromRGB(255, 220, 60),
				Angriffe = { "Bodenlinie", "Feuerflaeche", "Stampfer", "Sprung" }, Element = "Glut", LebenFaktor = 16, SchadenFaktor = 2 },
			Aussehen = {
				Boden = Color3.fromRGB(34, 30, 30), BodenMaterial = Enum.Material.Basalt,
				Weg = Color3.fromRGB(52, 44, 40), WegMaterial = Enum.Material.CrackedLava,
				Wetter = "Asche", -- fallende Asche und aufsteigende Glut
				Huegel = Enum.Material.Basalt,
				Wand = Color3.fromRGB(58, 50, 48), WandMaterial = Enum.Material.Basalt, -- schwarzer Festungsstein
				Berg = Enum.Material.Basalt,
				Deko = { "Basalt", "Feuerschale", "Fels", "Lavariss", "Kette", "Banner", "Ambos", "Knochenhaufen" },
				Wahrzeichen = { "Esse", "Ruine", "Bogen" },
				Lager = "Kriegslager",
				Teilchen = Color3.fromRGB(255, 120, 40),
			},
			Licht = { Uhrzeit = 18.4, Ambient = Color3.fromRGB(90, 62, 52), Draussen = Color3.fromRGB(132, 92, 74),
				Nebel = Color3.fromRGB(175, 115, 85), Dichte = 0.34, Toenung = Color3.fromRGB(255, 230, 212),
				Saettigung = -0.08, Kontrast = 0.15, Dunst = 1.8, Bodennebel = Color3.fromRGB(135, 85, 65),
				Helligkeit = 1.7, Belichtung = 0.1 },
		},
	},
}

return Einstellungen
