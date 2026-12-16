-- Waehrung.luau
-- Die WÄHRUNG des Spiels: kleine Gegenstände, die Items verändern (Mechanik wie in großen
-- Action-RPGs, aber eigene Namen und eigene Symbole). Gold bleibt für Händler und Ausbildung,
-- die "echte" Beute-Währung sind diese Steine, Siegel, Splitter und Essenzen.
--
-- Hier steht nur, WAS es gibt (Namen, Farben, Texte, Drop-Gewichte, Preise, Symbole) und
-- wie der Beutefilter eingestellt ist. Was die Währung mit einem Item MACHT, steht auf dem Server
-- in ServerScriptService/Handwerkskunst.luau.
--
-- Gespeichert wird die Währung im Spieler-Attribut "Material" (z. B. { Funkenstaub = 3 }),
-- dadurch bleiben alte Spielstände gültig.
--
-- Liegt in ReplicatedStorage: Server (Drops, Handwerk) und Gerät (Anzeige, Filter) brauchen es.

local HttpService = game:GetService("HttpService")

local Waehrung = {}

---------------------------------------------------------------------
-- ALLE WÄHRUNGEN
---------------------------------------------------------------------
-- Felder:
--   Name     = Anzeigename          Kurz  = kurzer Name fürs kleine Kästchen
--   Farbe    = Grundfarbe           Form  = Symbol (siehe Waehrung.symbol unten)
--   Text     = was sie macht        Wert  = 1 (häufig) bis 5 (sehr kostbar): Filter, Klang, Lichtsäule
--   Gewicht  = wie oft sie fällt (relativ zu den anderen; 0 = fällt nie)
--   AbStufe  = fällt erst ab dieser Gebietsstufe
--   Preis    = Gold beim Händler (nil = nicht käuflich)
--   Splitter = true: wird aus Splittern zusammengesetzt (Noetig Stück ergeben 1× Ergibt)
--   Gruppe   = Reihe im Währungsfenster (1 = Grundwährung, 2 = Seltenes, 3 = Essenzen, 4 = Splitter)
--   Essenz   = Eigenschaft, die eine Essenz sicher gibt
Waehrung.Liste = {
	-- GRUPPE 1: GRUNDWÄHRUNG -------------------------------------------------
	Funkenstaub = {
		Name = "Funkenstaub", Kurz = "Funken", Farbe = Color3.fromRGB(255, 190, 80), Form = "Raute",
		Text = "Macht ein gewöhnliches Item magisch, mit 1 zufälligen Eigenschaft.",
		Wert = 1, Gewicht = 40, Preis = 12, Gruppe = 1,
	},
	Glimmsplitter = {
		Name = "Glimmsplitter", Kurz = "Glimm", Farbe = Color3.fromRGB(120, 190, 255), Form = "Splitter",
		Text = "Fügt einem magischen Item eine Eigenschaft hinzu (höchstens 1 Vorsilbe und 1 Nachsilbe).",
		Wert = 1, Gewicht = 30, Preis = 18, Gruppe = 1,
	},
	Kronsiegel = {
		Name = "Kronsiegel", Kurz = "Krone", Farbe = Color3.fromRGB(255, 215, 90), Form = "Muenze",
		Text = "Macht ein magisches Item selten. Es behält seine Eigenschaften und bekommt eine dazu.",
		Wert = 3, Gewicht = 9, Gruppe = 1,
	},
	Wandelsand = {
		Name = "Wandelsand", Kurz = "Wandel", Farbe = Color3.fromRGB(215, 175, 110), Form = "Kreis",
		Text = "Macht ein gewöhnliches Item sofort selten, mit 4 zufälligen Eigenschaften.",
		Wert = 3, Gewicht = 7, Gruppe = 1,
	},
	Runenkern = {
		Name = "Runenkern", Kurz = "Rune", Farbe = Color3.fromRGB(170, 110, 255), Form = "Wuerfel",
		Text = "Entfernt eine zufällige Eigenschaft eines seltenen Items und würfelt eine neue dazu.",
		Wert = 3, Gewicht = 7, Gruppe = 1,
	},
	Haerteoel = {
		Name = "Härteöl", Kurz = "Öl", Farbe = Color3.fromRGB(160, 200, 225), Form = "Tropfen",
		Text = "Erhöht die Qualität einer WAFFE (gewöhnlich +5 %, magisch +2 %, selten +1 %, höchstens 20 %).",
		Wert = 1, Gewicht = 22, Preis = 8, Gruppe = 1,
	},
	Nietblech = {
		Name = "Nietblech", Kurz = "Blech", Farbe = Color3.fromRGB(175, 165, 150), Form = "Block",
		Text = "Erhöht die Qualität eines RÜSTUNGSTEILS (Helm, Brustpanzer, Handschuhe, Stiefel, Gürtel). Wie Härteöl.",
		Wert = 1, Gewicht = 26, Preis = 6, Gruppe = 1,
	},

	-- GRUPPE 2: SELTENE WÄHRUNG -----------------------------------------------
	Sterntraene = {
		Name = "Sternträne", Kurz = "Stern", Farbe = Color3.fromRGB(235, 235, 255), Form = "Stern",
		Text = "Fügt einem seltenen Item eine zufällige Eigenschaft hinzu (höchstens 3 Vorsilben und 3 Nachsilben).",
		Wert = 4, Gewicht = 3, Gruppe = 2,
	},
	Leerenasche = {
		Name = "Leerenasche", Kurz = "Asche", Farbe = Color3.fromRGB(150, 150, 165), Form = "Ring",
		Text = "Entfernt eine zufällige Eigenschaft eines magischen oder seltenen Items.",
		Wert = 4, Gewicht = 2, AbStufe = 2, Gruppe = 2,
	},
	Segensperle = {
		Name = "Segensperle", Kurz = "Segen", Farbe = Color3.fromRGB(255, 245, 200), Form = "Perle",
		Text = "Würfelt die ZAHLEN aller Eigenschaften neu (innerhalb ihrer Stufe). Die Eigenschaften selbst bleiben.",
		Wert = 5, Gewicht = 1, AbStufe = 2, Gruppe = 2,
	},
	Blutopal = {
		Name = "Blutopal", Kurz = "Opal", Farbe = Color3.fromRGB(220, 40, 50), Form = "Opal",
		Text = "VERDIRBT ein Item. Danach kann es nicht mehr verändert werden. Ergebnis zufällig: nichts passiert, "
			.. "eine Eigenschaft wird stärker, alle Zahlen neu, oder eine zusätzliche verderbte Eigenschaft.",
		Wert = 4, Gewicht = 1.5, AbStufe = 2, Gruppe = 2,
	},
	Schicksalsmuenze = {
		Name = "Schicksalsmünze", Kurz = "Schicksal", Farbe = Color3.fromRGB(205, 130, 70), Form = "Muenze",
		Text = "Auf ein gewöhnliches Item: kleine Chance (15 %), dass es LEGENDÄR wird. Sonst zerfällt es zu Staub!",
		Wert = 3, Gewicht = 2.5, Gruppe = 2,
	},
	Bannkristall = {
		Name = "Bannkristall", Kurz = "Bann", Farbe = Color3.fromRGB(90, 230, 220), Form = "Kristall",
		Text = "BANNT eine zufällige Eigenschaft eines seltenen Items mit mindestens 4 Eigenschaften. "
			.. "Gebannte Eigenschaften bleiben für immer (Runenkern und Leerenasche entfernen sie nicht).",
		Wert = 5, Gewicht = 0.5, AbStufe = 3, Gruppe = 2,
	},

	-- GRUPPE 3: ESSENZEN (magisch → selten, mit einer SICHEREN Eigenschaft) -----
	EssenzLeben = {
		Name = "Essenz des Lebens", Kurz = "Leben", Farbe = Color3.fromRGB(230, 70, 70), Form = "Essenz",
		Text = "Macht ein magisches Rüstungsteil oder Schmuckstück selten und gibt sicher: + Leben.",
		Essenz = "Leben", Wert = 3, Gewicht = 1.6, Gruppe = 3,
	},
	EssenzGlut = {
		Name = "Essenz der Glut", Kurz = "Glut", Farbe = Color3.fromRGB(255, 120, 40), Form = "Essenz",
		Text = "Macht eine magische Waffe, Handschuhe oder Schmuck selten und gibt sicher: + Glutschaden.",
		Essenz = "GlutSchaden", Wert = 3, Gewicht = 1.6, Gruppe = 3,
	},
	EssenzFrost = {
		Name = "Essenz des Frosts", Kurz = "Frost", Farbe = Color3.fromRGB(110, 200, 255), Form = "Essenz",
		Text = "Macht eine magische Waffe, Handschuhe oder Schmuck selten und gibt sicher: + Frostschaden.",
		Essenz = "FrostSchaden", Wert = 3, Gewicht = 1.6, Gruppe = 3,
	},
	EssenzSturm = {
		Name = "Essenz des Sturms", Kurz = "Sturm", Farbe = Color3.fromRGB(240, 230, 90), Form = "Essenz",
		Text = "Macht eine magische Waffe, Handschuhe oder Schmuck selten und gibt sicher: + Sturmschaden.",
		Essenz = "SturmSchaden", Wert = 3, Gewicht = 1.6, Gruppe = 3,
	},
	EssenzSchaerfe = {
		Name = "Essenz der Schärfe", Kurz = "Schärfe", Farbe = Color3.fromRGB(200, 255, 160), Form = "Essenz",
		Text = "Macht eine magische Waffe, Helm oder Ring/Amulett selten und gibt sicher: + kritische Trefferchance.",
		Essenz = "Krit", Wert = 3, Gewicht = 1.2, AbStufe = 2, Gruppe = 3,
	},
	EssenzWacht = {
		Name = "Essenz der Wacht", Kurz = "Wacht", Farbe = Color3.fromRGB(200, 180, 150), Form = "Essenz",
		Text = "Macht ein magisches Rüstungsteil selten und gibt sicher: + Rüstung.",
		Essenz = "Ruestung", Wert = 3, Gewicht = 1.4, Gruppe = 3,
	},

	-- GRUPPE 4: SPLITTER (entstehen beim Zerlegen, 10 Stück = 1 ganze Währung) -----
	Funkensplitter = {
		Name = "Funkensplitter", Kurz = "F-Splitt.", Farbe = Color3.fromRGB(255, 190, 80), Form = "Splitter",
		Text = "10 Splitter werden von selbst zu 1 Funkenstaub.", Splitter = true, Ergibt = "Funkenstaub", Noetig = 10,
		Wert = 0, Gewicht = 0, Gruppe = 4,
	},
	Kronsplitter = {
		Name = "Kronsplitter", Kurz = "K-Splitt.", Farbe = Color3.fromRGB(255, 215, 90), Form = "Splitter",
		Text = "10 Splitter werden von selbst zu 1 Kronsiegel.", Splitter = true, Ergibt = "Kronsiegel", Noetig = 10,
		Wert = 0, Gewicht = 0, Gruppe = 4,
	},
	Schicksalssplitter = {
		Name = "Schicksalssplitter", Kurz = "S-Splitt.", Farbe = Color3.fromRGB(205, 130, 70), Form = "Splitter",
		Text = "10 Splitter werden von selbst zu 1 Schicksalsmünze.", Splitter = true, Ergibt = "Schicksalsmuenze", Noetig = 10,
		Wert = 0, Gewicht = 0, Gruppe = 4,
	},
}

-- Reihenfolge in allen Fenstern
Waehrung.Reihenfolge = {
	"Funkenstaub", "Glimmsplitter", "Kronsiegel", "Wandelsand", "Runenkern", "Haerteoel", "Nietblech",
	"Sterntraene", "Leerenasche", "Segensperle", "Blutopal", "Schicksalsmuenze", "Bannkristall",
	"EssenzLeben", "EssenzGlut", "EssenzFrost", "EssenzSturm", "EssenzSchaerfe", "EssenzWacht",
	"Funkensplitter", "Kronsplitter", "Schicksalssplitter",
}
-- Die wichtigsten, die im Inventar-Gürtel direkt zu sehen sind (alle stehen im Reiter "Währung")
Waehrung.Guertel = { "Funkenstaub", "Glimmsplitter", "Kronsiegel", "Runenkern", "Sterntraene", "Segensperle" }

-- Was der Händler verkauft (alles mit Preis)
Waehrung.Haendler = {}
Waehrung.Preise = {}
for _, id in Waehrung.Reihenfolge do
	local def = Waehrung.Liste[id]
	def.Id = id
	if def.Preis then
		table.insert(Waehrung.Haendler, id)
		Waehrung.Preise[id] = def.Preis
	end
end

-- Farbe je Wert-Klasse (Rand des Namensschilds, Lichtsäule, Filter)
Waehrung.WertFarben = {
	[0] = Color3.fromRGB(150, 140, 125), -- Splitter
	[1] = Color3.fromRGB(205, 190, 160), -- häufig
	[2] = Color3.fromRGB(230, 200, 120),
	[3] = Color3.fromRGB(255, 205, 90), -- wertvoll
	[4] = Color3.fromRGB(255, 140, 60), -- selten
	[5] = Color3.fromRGB(255, 70, 60), -- sehr selten
}

---------------------------------------------------------------------
-- DROPS
---------------------------------------------------------------------
Waehrung.DropChance = 0.14 -- Chance pro normalem Monster auf eine Währung
Waehrung.DropFaktorElite = 3 -- magische/seltene Monster: so viel öfter
Waehrung.DropFaktorBoss = 10 -- Bosse: so viel öfter (und mehrere Würfe)
Waehrung.BossWuerfe = 4

-- Würfelt, welche Währung fällt. stufe = Gebietsstufe, zufall = Random-Objekt
function Waehrung.wuerfeln(stufe, zufall)
	local summe = 0
	local moeglich = {}
	for _, id in Waehrung.Reihenfolge do
		local def = Waehrung.Liste[id]
		if def.Gewicht > 0 and (def.AbStufe or 1) <= stufe then
			-- in späteren Gebieten wird seltene Währung etwas häufiger
			local g = def.Gewicht * (if def.Wert >= 3 then 1 + (stufe - 1) * 0.25 else 1)
			table.insert(moeglich, { id, g })
			summe += g
		end
	end
	local wurf = zufall:NextNumber(0, summe)
	for _, eintrag in moeglich do
		wurf -= eintrag[2]
		if wurf <= 0 then
			return eintrag[1]
		end
	end
	return "Funkenstaub"
end

-- Splitter zusammensetzen: { Funkensplitter = 23 } -> { Funkensplitter = 3, Funkenstaub = 2 }
-- Ändert die Tabelle direkt und gibt eine Liste der neu entstandenen Währungen zurück.
function Waehrung.zusammensetzen(beutel)
	local neu = {}
	for id, def in Waehrung.Liste do
		if def.Splitter and (beutel[id] or 0) >= def.Noetig then
			local ganz = math.floor(beutel[id] / def.Noetig)
			beutel[id] -= ganz * def.Noetig
			beutel[def.Ergibt] = (beutel[def.Ergibt] or 0) + ganz
			table.insert(neu, { id = def.Ergibt, menge = ganz })
		end
	end
	return neu
end

---------------------------------------------------------------------
-- BEUTEFILTER
---------------------------------------------------------------------
-- Gespeichert im Spieler-Attribut "Beutefilter" (JSON). Einstellen mit Taste O.
-- Ausgeblendete Beute liegt trotzdem da (drüberlaufen hebt sie auf) und ihr Name
-- erscheint, solange man ALT hält.
Waehrung.FilterStandard = {
	Stufe = "Normal", -- Name der Voreinstellung (nur zur Anzeige)
	Selt1 = true, -- gewöhnliche Items zeigen
	Selt2 = true, -- magische Items
	Selt3 = true, -- seltene Items
	Selt4 = true, -- legendäre Items
	Waehrung1 = true, -- häufige Währung (Wert 1)
	Splitter = true,
	GoldMin = 0, -- Gold-Haufen unter dieser Menge ausblenden
	MinIL = 0, -- gewöhnliche/magische Items unter diesem Item-Level ausblenden
	Saeulen = true, -- Lichtsäulen über wertvoller Beute
	Toene = true, -- eigene Töne für wertvolle Beute
}

-- Voreinstellungen (Knöpfe oben im Filterfenster)
Waehrung.FilterStufen = {
	{ Name = "Alles", Werte = {} },
	{ Name = "Normal", Werte = {} },
	{ Name = "Streng", Werte = { Selt1 = false, GoldMin = 15 } },
	{ Name = "Sehr streng", Werte = { Selt1 = false, Selt2 = false, Waehrung1 = false, Splitter = false, GoldMin = 40 } },
}

-- Filter des Spielers lesen (immer vollständig, fehlende Felder = Standard)
function Waehrung.filter(player)
	local text = player:GetAttribute("Beutefilter")
	local daten = {}
	if typeof(text) == "string" and text ~= "" then
		local ok, gelesen = pcall(HttpService.JSONDecode, HttpService, text)
		if ok and typeof(gelesen) == "table" then
			daten = gelesen
		end
	end
	local f = table.clone(Waehrung.FilterStandard)
	for schluessel, standard in Waehrung.FilterStandard do
		if typeof(daten[schluessel]) == typeof(standard) then
			f[schluessel] = daten[schluessel]
		end
	end
	return f
end

-- Prüft eine Filter-Tabelle (vom Gerät geschickt) und gibt eine saubere Kopie zurück
function Waehrung.filterPruefen(daten)
	local f = table.clone(Waehrung.FilterStandard)
	if typeof(daten) ~= "table" then
		return f
	end
	for schluessel, standard in Waehrung.FilterStandard do
		if typeof(daten[schluessel]) == typeof(standard) then
			f[schluessel] = daten[schluessel]
		end
	end
	f.GoldMin = math.clamp(math.floor(f.GoldMin), 0, 1000)
	f.MinIL = math.clamp(math.floor(f.MinIL), 0, 100)
	f.Stufe = string.sub(f.Stufe, 1, 20)
	return f
end

-- Soll ein Drop gezeigt werden? attribute = Attribute des Beute-Modells:
--   Art ("Item", "Waehrung", "Gold", "Rune", "Verst"), Seltenheit, IL, Wert, Splitter, Gold
function Waehrung.zeigt(f, art, a)
	if art == "Item" then
		local s = a.Seltenheit or 1
		if not f["Selt" .. s] then
			return false
		end
		if s <= 2 and (a.IL or 0) < f.MinIL then
			return false
		end
		return true
	elseif art == "Waehrung" then
		if a.Splitter then
			return f.Splitter
		end
		if (a.Wert or 1) <= 1 then
			return f.Waehrung1
		end
		return true
	elseif art == "Gold" then
		return (a.Gold or 0) >= f.GoldMin
	end
	return true -- Runensteine, Verstärkungen und alles Unbekannte immer zeigen
end

---------------------------------------------------------------------
-- SYMBOLE (nur Frames, keine Bilder, keine CanvasGroups)
---------------------------------------------------------------------
local function teil(eltern, groesse, position, farbe, drehung, rund)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = groesse
	f.Position = position or UDim2.fromScale(0.5, 0.5)
	f.BackgroundColor3 = farbe
	f.BorderSizePixel = 0
	f.Rotation = drehung or 0
	f.Parent = eltern
	if rund then
		local ecke = Instance.new("UICorner")
		ecke.CornerRadius = if rund == true then UDim.new(0.5, 0) else UDim.new(0, rund)
		ecke.Parent = f
	end
	return f
end

local function glanz(f, hell, dunkel)
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 60
	verlauf.Color = ColorSequence.new(hell, dunkel)
	verlauf.Parent = f
end

local function rand(f, farbe, dicke)
	local s = Instance.new("UIStroke")
	s.Color = farbe
	s.Thickness = dicke or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	return s
end

-- Baut das Symbol einer Währung in "eltern" (füllt den ganzen Rahmen, quadratisch).
-- Gibt den Rahmen zurück. Jede Form sieht anders aus, damit man sie auch ohne Text erkennt.
function Waehrung.symbol(eltern, id, groesse)
	local def = Waehrung.Liste[id]
	local farbe = def and def.Farbe or Color3.new(1, 1, 1)
	local hell = farbe:Lerp(Color3.new(1, 1, 1), 0.55)
	local dunkel = farbe:Lerp(Color3.new(0, 0, 0), 0.55)
	local schwarz = Color3.fromRGB(12, 10, 9)
	local form = def and def.Form or "Raute"

	local rahmen = Instance.new("Frame")
	rahmen.Name = "Symbol"
	rahmen.AnchorPoint = Vector2.new(0.5, 0.5)
	rahmen.Position = UDim2.fromScale(0.5, 0.5)
	rahmen.Size = groesse or UDim2.fromScale(0.7, 0.7)
	rahmen.BackgroundTransparency = 1
	rahmen.Parent = eltern
	local seiten = Instance.new("UIAspectRatioConstraint")
	seiten.Parent = rahmen

	-- weicher Schein hinter jedem Symbol
	local schein = teil(rahmen, UDim2.fromScale(1.15, 1.15), nil, farbe, 0, true)
	schein.BackgroundTransparency = 0.88

	if form == "Raute" then
		local r = teil(rahmen, UDim2.fromScale(0.62, 0.62), nil, farbe, 45, 2)
		glanz(r, hell, dunkel)
		rand(r, schwarz)
		teil(r, UDim2.fromScale(0.35, 0.35), nil, hell, 0, 1)
	elseif form == "Splitter" then
		for i, d in { -25, 10, 40 } do
			local s = teil(rahmen, UDim2.fromScale(0.16, 0.7 - i * 0.08), UDim2.fromScale(0.3 + i * 0.17, 0.5 + i * 0.04), farbe, d, 2)
			glanz(s, hell, dunkel)
			rand(s, schwarz)
		end
	elseif form == "Muenze" then
		local m = teil(rahmen, UDim2.fromScale(0.78, 0.78), nil, farbe, 0, true)
		glanz(m, hell, dunkel)
		rand(m, dunkel, 2)
		local innen = teil(m, UDim2.fromScale(0.58, 0.58), nil, dunkel, 0, true)
		teil(innen, UDim2.fromScale(0.5, 0.5), nil, hell, 45, 1) -- kleine Raute als Prägung
	elseif form == "Kreis" then
		local k = teil(rahmen, UDim2.fromScale(0.74, 0.74), nil, farbe, 0, true)
		glanz(k, hell, dunkel)
		rand(k, schwarz)
		for i = 1, 3 do -- Sandkörner
			teil(k, UDim2.fromScale(0.14, 0.14), UDim2.fromScale(0.3 + i * 0.12, 0.35 + (i % 2) * 0.25), hell, 0, true)
		end
	elseif form == "Wuerfel" then
		local w = teil(rahmen, UDim2.fromScale(0.66, 0.66), nil, farbe, 12, 4)
		glanz(w, hell, dunkel)
		rand(w, schwarz)
		for _, p in { { 0.28, 0.28 }, { 0.5, 0.5 }, { 0.72, 0.72 } } do
			teil(w, UDim2.fromScale(0.16, 0.16), UDim2.fromScale(p[1], p[2]), hell, 0, true)
		end
	elseif form == "Tropfen" then
		local spitze = teil(rahmen, UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.5, 0.42), farbe, 45, 2)
		glanz(spitze, hell, dunkel)
		local bauch = teil(rahmen, UDim2.fromScale(0.6, 0.6), UDim2.fromScale(0.5, 0.6), farbe, 0, true)
		glanz(bauch, hell, dunkel)
		rand(bauch, schwarz)
		teil(bauch, UDim2.fromScale(0.2, 0.2), UDim2.fromScale(0.35, 0.35), hell, 0, true)
	elseif form == "Block" then
		local b = teil(rahmen, UDim2.fromScale(0.74, 0.56), nil, farbe, -8, 2)
		glanz(b, hell, dunkel)
		rand(b, schwarz)
		for _, p in { { 0.15, 0.2 }, { 0.85, 0.2 }, { 0.15, 0.8 }, { 0.85, 0.8 } } do
			teil(b, UDim2.fromScale(0.12, 0.16), UDim2.fromScale(p[1], p[2]), dunkel, 0, true) -- Nieten
		end
	elseif form == "Stern" then
		local a = teil(rahmen, UDim2.fromScale(0.56, 0.56), nil, farbe, 0, 2)
		glanz(a, hell, dunkel)
		local b = teil(rahmen, UDim2.fromScale(0.56, 0.56), nil, farbe, 45, 2)
		glanz(b, hell, dunkel)
		teil(rahmen, UDim2.fromScale(0.3, 0.3), nil, Color3.new(1, 1, 1), 0, true)
	elseif form == "Ring" then
		local r = teil(rahmen, UDim2.fromScale(0.74, 0.74), nil, farbe, 0, true)
		glanz(r, hell, dunkel)
		rand(r, schwarz)
		teil(r, UDim2.fromScale(0.5, 0.5), nil, schwarz, 0, true) -- Loch in der Mitte: Leere
	elseif form == "Perle" then
		local p = teil(rahmen, UDim2.fromScale(0.66, 0.66), nil, farbe, 0, true)
		glanz(p, Color3.new(1, 1, 1), farbe:Lerp(Color3.fromRGB(180, 150, 90), 0.5))
		rand(p, Color3.fromRGB(255, 230, 150), 1.5)
		teil(p, UDim2.fromScale(0.22, 0.22), UDim2.fromScale(0.35, 0.33), Color3.new(1, 1, 1), 0, true)
	elseif form == "Opal" then
		local o = teil(rahmen, UDim2.fromScale(0.5, 0.78), nil, farbe, 20, true)
		local verlauf = Instance.new("UIGradient")
		verlauf.Rotation = 90
		verlauf.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 140)),
			ColorSequenceKeypoint.new(0.5, farbe),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 0, 10)),
		})
		verlauf.Parent = o
		rand(o, schwarz)
	elseif form == "Kristall" then
		for i, d in { -18, 0, 18 } do
			local k = teil(rahmen, UDim2.fromScale(0.22, if i == 2 then 0.8 else 0.55),
				UDim2.fromScale(0.5 + (i - 2) * 0.2, if i == 2 then 0.5 else 0.6), farbe, d, 3)
			glanz(k, hell, dunkel)
			rand(k, schwarz)
		end
	elseif form == "Essenz" then
		-- Kugel mit hellem Kern und Ring: eingefangene Kraft
		local k = teil(rahmen, UDim2.fromScale(0.72, 0.72), nil, dunkel, 0, true)
		rand(k, farbe, 2)
		local kern = teil(k, UDim2.fromScale(0.62, 0.62), nil, farbe, 0, true)
		glanz(kern, hell, farbe)
		teil(kern, UDim2.fromScale(0.36, 0.36), nil, Color3.new(1, 1, 1), 45, 1)
	end
	return rahmen
end

-- Form des Drops in der 3D-Welt (PartType und Größe)
function Waehrung.dropForm(id)
	local form = (Waehrung.Liste[id] or {}).Form
	if form == "Muenze" or form == "Ring" then
		return { Enum.PartType.Cylinder, Vector3.new(0.25, 0.9, 0.9) }
	elseif form == "Splitter" or form == "Kristall" then
		return { Enum.PartType.Block, Vector3.new(0.3, 0.9, 0.3) }
	elseif form == "Wuerfel" or form == "Block" then
		return { Enum.PartType.Block, Vector3.new(0.6, 0.6, 0.6) }
	end
	return { Enum.PartType.Ball, Vector3.new(0.7, 0.7, 0.7) }
end

return Waehrung
