-- Klaenge.luau (ModuleScript)
-- ALLE Töne und die ganze Musik des Spiels an EINER Stelle.
--
-- So benutzt man es (nur auf dem Gerät des Spielers, also in LocalScripts):
--   local Klaenge = require(game.ReplicatedStorage.Klaenge)
--   Klaenge.spielen("Treffer")                              -- Ton für dich allein (2D)
--   Klaenge.spielen("MonsterTod", { ort = Vector3.new(...) }) -- Ton an einer Stelle in der Welt (3D, wird mit Abstand leiser)
--   Klaenge.spielen("Schwung", { tempo = 1.2, lautstaerke = 0.5, verzoegerung = 0.1 })
--
-- WO KOMMEN DIE TÖNE HER?
--   Alle Nummern unten stammen aus der Audio-Bibliothek, die Roblox selbst für alle Spiele
--   freigegeben hat (Creator Store → Audio):
--     * Geräusche von "ProSoundEffects" (Name endet auf "(SFX)")
--     * Musik von "APMOfficial"
--   Diese Töne darf jedes Roblox-Spiel kostenlos benutzen.
--
-- EINEN TON TAUSCHEN (ganz einfach):
--   1. In Studio: Ansicht → Werkzeugkasten (Toolbox) → oben "Audio" wählen und suchen.
--   2. Rechtsklick auf einen Ton → "Asset-ID kopieren".
--   3. Unten beim passenden Namen die Nummer in "ids" ersetzen oder dazuschreiben.
--      Mehrere Nummern = das Spiel wählt jedes Mal zufällig eine (klingt abwechslungsreicher).
--
-- WAS, WENN EINE NUMMER KAPUTT IST?
--   Nichts geht kaputt. Beim Start prüft das Spiel jede Nummer. Lädt eine nicht, steht im
--   Ausgabe-Fenster (Output) "[Klaenge] Nicht ladbar: …" und das Spiel nimmt stattdessen die
--   anderen Nummern oder den eingebauten Ersatz-Ton ("ersatz"), der immer funktioniert.

local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Klaenge = {}

---------------------------------------------------------------------
-- LAUTSTÄRKE (0 = stumm, 1 = normal). Hier kannst du gefahrlos drehen.
---------------------------------------------------------------------
Klaenge.Lautstaerke = {
	Gesamt = 1,
	Effekte = 1, -- Kampf, Monster, Beute
	Musik = 0.45, -- Hintergrundmusik
	Oberflaeche = 0.8, -- Klicks und Fenster
}
Klaenge.MusikAn = true -- Taste M schaltet die Musik im Spiel an/aus
Klaenge.NurEingebaut = false -- true = nur die eingebauten Ersatz-Töne benutzen (zum Vergleichen)
Klaenge.MaxGleichzeitig = 28 -- mehr Töne auf einmal werden übersprungen (schont den Rechner)

---------------------------------------------------------------------
-- DIE TÖNE
--   ids         Liste von Nummern (eine wird zufällig gewählt)
--   ersatz      eingebauter Roblox-Ton, falls keine Nummer lädt (darf fehlen = dann still)
--   lautstaerke Grundlautstärke (wird mit der Angabe beim Aufruf malgenommen)
--   tempo       Grundtonhöhe (1 = normal, kleiner = tiefer und langsamer)
--   gruppe      "Effekte" oder "Oberflaeche"
--   streuung    wie stark die Tonhöhe zufällig schwankt (0.08 = ±8 %)
---------------------------------------------------------------------
local E = "rbxasset://sounds/" -- Ordner der eingebauten Töne

Klaenge.Liste = {
	-- SCHWERT UND KAMPF
	Schwerthieb = { ids = { 9119749044, 9119749263 }, ersatz = E .. "swordslash.wav", lautstaerke = 1.1 }, -- Sword Swish 201 / 5
	Schwung = { ids = { 9120742716, 9120742710 }, ersatz = E .. "swoosh.wav", lautstaerke = 1 }, -- Whoosh Thick Quick 2 / 3
	Wucht = { ids = { 9126229280 }, ersatz = E .. "swordlunge.wav", lautstaerke = 1 }, -- Whoosh By Fast … Thuds
	Treffer = { ids = { 9119746592, 9119746751 }, ersatz = E .. "hit.wav", lautstaerke = 1 }, -- Sword Hit 2 / 4
	Kritisch = { ids = { 9119072660 }, ersatz = E .. "hit.wav", lautstaerke = 0.9, tempo = 1.1 }, -- Shield Clang Hit Metal Sword
	Blut = { ids = { 9120643399 }, ersatz = E .. "splat.wav", lautstaerke = 1 }, -- Wet Impacts 4
	SpielerGetroffen = { ids = { 9113513680, 9118167124 }, ersatz = E .. "hit.wav", lautstaerke = 1 }, -- Body Hits / Ribcage Hit
	Einschlag = { ids = { 9125869504, 9125869138 }, ersatz = E .. "collide.wav", lautstaerke = 1 }, -- Rock Cracks … Debris
	Splitter = { ids = { 9114856749 }, ersatz = E .. "glassbreak.wav", lautstaerke = 0.8 }, -- Ice Block … Shatter 9
	Rolle = { ids = { 9113470969 }, ersatz = E .. "swoosh.wav", lautstaerke = 0.9, tempo = 1.2 }, -- Body Fall Heavy Rustle 3
	Trank = { ids = { 9114171855, 9114171960 }, ersatz = E .. "swoosh.wav", lautstaerke = 1.4 }, -- Drinking Gulping 2 / 5

	-- SKILLS / ELEMENTE
	Zauber = { ids = { 9114446852, 9114446802 }, ersatz = E .. "swoosh.wav", lautstaerke = 1 }, -- Fire Whoosh 15 / 13
	Eis = { ids = { 9114855870, 9114856215 }, ersatz = E .. "glassbreak.wav", lautstaerke = 1 }, -- Ice Block … Shatter 1 / 2
	Blitz = { ids = { 9114277757, 9114277528 }, ersatz = E .. "snap.wav", lautstaerke = 1 }, -- Electric Zaps 12 / 7
	Explosion = { ids = { 9114554567 }, ersatz = E .. "impact_explosion_03.mp3", lautstaerke = 0.9 }, -- Gas Fire Explosion 3
	Stufe = { ids = { 9116420445 }, ersatz = E .. "electronicpingshort.wav", lautstaerke = 0.9, streuung = 0 }, -- Magic Tone Shimmer
	Portal = { ids = { 9125646917 }, ersatz = E .. "swoosh.wav", lautstaerke = 0.8, streuung = 0 }, -- Magic Whooshes Shimmering

	-- MONSTER
	MonsterAngriff = { ids = { 9114624510, 9114624345 }, lautstaerke = 0.9, streuung = 0.12 }, -- Goblin Growl 4 / 1
	MonsterLaut = { ids = { 9114623727, 9114625192 }, lautstaerke = 0.6, streuung = 0.15 }, -- Goblin Croak / Stutter
	MonsterTod = { ids = { 9113987782, 9113988191, 9113988331 }, lautstaerke = 0.8, tempo = 0.6, streuung = 0.12 }, -- Death Shriek (tief)
	Koerperfall = { ids = { 9113480915 }, ersatz = E .. "collide.wav", lautstaerke = 0.7 }, -- Body Fall Thud 2

	-- BOSS
	BossBruellen = { ids = { 9113987603, 9113980644 }, lautstaerke = 1.2, tempo = 0.8, streuung = 0.05 }, -- Giant Monster Roars
	BossAngriff = { ids = { 9116302323 }, lautstaerke = 1, tempo = 0.7 }, -- Lion Roar Short Blast (tief)
	BossTod = { ids = { 9113980319 }, lautstaerke = 1.3, tempo = 0.6, streuung = 0 }, -- Giant Monster Roar Growl 1 (tief)

	-- BEUTE UND GOLD
	Gold = { ids = { 9113849492, 9113849651 }, ersatz = E .. "electronicpingshort.wav", lautstaerke = 0.6 }, -- Coins Jingle / Coin Throws
	Beute = { ids = { 9119744901 }, ersatz = E .. "electronicpingshort.wav", lautstaerke = 0.6 }, -- Sword Drop 2 (Item fällt)
	BeuteSelten = { ids = { 9125647212 }, ersatz = E .. "electronicpingshort.wav", lautstaerke = 0.8, streuung = 0 }, -- Magic Whooshes Shimmering
	Jubel = { ids = { 9116418035 }, ersatz = E .. "electronicpingshort.wav", lautstaerke = 0.7, streuung = 0 }, -- Magic Tone Falling Shimmer 3
	SpielerTod = { ids = { 9125669000 }, ersatz = E .. "collide.wav", lautstaerke = 0.8, tempo = 0.8, streuung = 0 }, -- Metal Impact Deep Boom

	-- OBERFLÄCHE
	UiKlick = { ids = { 9119717529 }, ersatz = E .. "clickfast.wav", lautstaerke = 0.6, gruppe = "Oberflaeche", streuung = 0.05 }, -- Switch Click 1
	UiOeffnen = { ids = { 9125780166 }, ersatz = E .. "swoosh.wav", lautstaerke = 0.5, gruppe = "Oberflaeche", streuung = 0.05 }, -- Paper vom Buch
}

---------------------------------------------------------------------
-- DIE MUSIK (spielt Musik.client.luau)
--   Lobby       ruhige, alte Lauten-Musik in der Stadt
--   Gebiet[n]   düstere Musik in Gebiet n (1 = Verfallene Felder, 2 = Nebelmoor, 3 = Dunkle Höhle, 4 = Glutfeste)
--   Boss        laute, treibende Kampfmusik, solange ein Boss in der Nähe lebt
-- Mehrere Nummern spielen nacheinander. Unbekannte Gebiete nehmen die Musik von Gebiet 1.
---------------------------------------------------------------------
Klaenge.Musik = {
	Lobby = { 1847223700, 1847223666 }, -- Prelude For 2 Lutes · Medieval Market D
	Gebiet = {
		[1] = { 1847467209, 1847466981 }, -- Dark Mystery · Death Zone
		[2] = { 1838696582, 1847467075 }, -- Dark Zone (Ambient) · Do Not Be Sad B
		[3] = { 1847466943, 1847467023 }, -- Minds Eye · Mystic Minimalist
		[4] = { 1843789930, 9044886283 }, -- Dead End · Scared Of The Dark (Alt. Mix 2)
	},
	Boss = { 1838626086, 1846428560 }, -- Hell Ride (Light No Choir) · Forces Of Nature B
}
Klaenge.MusikUebergang = 2.5 -- Sekunden zum Überblenden zwischen zwei Stücken

---------------------------------------------------------------------
-- AB HIER DIE TECHNIK (musst du nicht ändern)
---------------------------------------------------------------------
local kaputt = {} -- kaputt["rbxassetid://123"] = true, wenn die Nummer nicht lädt
local gruppen = {} -- SoundGroups für die Lautstärke
local laufend = 0 -- wie viele Töne gerade spielen

-- 123 -> "rbxassetid://123", Texte bleiben wie sie sind
function Klaenge.id(nummer)
	if typeof(nummer) == "number" then
		return "rbxassetid://" .. nummer
	end
	return nummer
end

-- SoundGroup holen (oder anlegen). Nur auf dem Gerät des Spielers.
function Klaenge.gruppe(name)
	if gruppen[name] then
		return gruppen[name]
	end
	local g = SoundService:FindFirstChild("Klang_" .. name)
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = "Klang_" .. name
		g.Parent = SoundService
	end
	g.Volume = (Klaenge.Lautstaerke[name] or 1) * Klaenge.Lautstaerke.Gesamt
	gruppen[name] = g
	return g
end

-- Nach dem Ändern von Klaenge.Lautstaerke im Spiel aufrufen
function Klaenge.lautstaerkeAnwenden()
	for name, g in gruppen do
		g.Volume = (Klaenge.Lautstaerke[name] or 1) * Klaenge.Lautstaerke.Gesamt
	end
end

-- Ist diese Nummer benutzbar? (kaputte werden beim Start erkannt)
function Klaenge.ok(id)
	return not kaputt[Klaenge.id(id)]
end

-- Welche Datei soll für diesen Namen erklingen? (nil = keine)
local function quelleWaehlen(eintrag)
	if not Klaenge.NurEingebaut then
		local gute = {}
		for _, n in eintrag.ids or {} do
			local id = Klaenge.id(n)
			if not kaputt[id] then
				table.insert(gute, id)
			end
		end
		if #gute > 0 then
			return gute[math.random(1, #gute)], false
		end
	end
	return eintrag.ersatz, true
end

-- EINEN TON SPIELEN
--   name: Name aus Klaenge.Liste ODER direkt eine Ton-Adresse ("rbxasset://…" / "rbxassetid://…")
--   o (alles freiwillig):
--     ort          Vector3 oder Teil/Attachment: Ton kommt aus der Welt (3D)
--     tempo        Tonhöhe (malgenommen mit der Grundtonhöhe)
--     lautstaerke  Lautstärke (malgenommen mit der Grundlautstärke), Standard 0.6
--     verzoegerung Sekunden warten, bevor der Ton kommt
--     reichweite   ab wie vielen Metern ein 3D-Ton ganz weg ist (Standard 140)
function Klaenge.spielen(name, o)
	if not RunService:IsClient() then
		return -- Töne baut nur das Gerät des Spielers
	end
	o = o or {}
	if o.verzoegerung and o.verzoegerung > 0 then
		local kopie = table.clone(o)
		kopie.verzoegerung = nil
		task.delay(o.verzoegerung, Klaenge.spielen, name, kopie)
		return
	end
	if laufend >= Klaenge.MaxGleichzeitig then
		return
	end

	local eintrag = Klaenge.Liste[name] or { ids = { name } }
	local quelle, istErsatz = quelleWaehlen(eintrag)
	if not quelle then
		return
	end

	local streuung = eintrag.streuung or 0.08
	local t = Instance.new("Sound")
	t.Name = typeof(name) == "string" and name or "Ton"
	t.SoundId = quelle
	t.Volume = (o.lautstaerke or 0.6) * (eintrag.lautstaerke or 1)
	-- Der Ersatz-Ton bekommt die Tonhöhe des Aufrufs, aber nicht die Grundtonhöhe der echten Datei
	local grund = if istErsatz then 1 else (eintrag.tempo or 1)
	t.PlaybackSpeed = math.max(0.1, (o.tempo or 1) * grund * (1 + (math.random() * 2 - 1) * streuung))
	t.SoundGroup = Klaenge.gruppe(eintrag.gruppe or "Effekte")

	local anker
	if o.ort then
		-- 3D-Ton: an einem Teil hängen oder an einem unsichtbaren Punkt in der Welt
		if typeof(o.ort) == "Vector3" then
			anker = Instance.new("Attachment")
			anker.WorldPosition = o.ort
			anker.Parent = workspace.Terrain
			t.Parent = anker
		else
			t.Parent = o.ort
		end
		t.RollOffMode = Enum.RollOffMode.InverseTapered
		t.RollOffMinDistance = o.nah or 12
		t.RollOffMaxDistance = o.reichweite or 140
		t:Play()
	else
		t.Parent = SoundService
		t:Play() -- 2D: ohne Ort hört man ihn überall gleich laut
	end

	laufend += 1
	local weg = false
	local function aufraeumen()
		if weg then
			return
		end
		weg = true
		laufend -= 1
		t:Destroy()
		if anker then
			anker:Destroy()
		end
	end
	t.Ended:Connect(aufraeumen)
	-- Sicherheit: spätestens nach 12 Sekunden weg (auch wenn die Datei nie lädt)
	task.delay(12, aufraeumen)
	return t
end

---------------------------------------------------------------------
-- PRÜFEN UND VORLADEN beim Start
-- Lädt alle Nummern im Hintergrund. Kaputte oder gesperrte Nummern werden gemerkt
-- und im Ausgabe-Fenster gemeldet, damit du sie tauschen kannst.
---------------------------------------------------------------------
local geprueft = false
function Klaenge.pruefen()
	if geprueft or not RunService:IsClient() then
		return
	end
	geprueft = true
	local liste = {}
	local herkunft = {}
	local function dazu(n, wo)
		local id = Klaenge.id(n)
		if not herkunft[id] then
			herkunft[id] = wo
			table.insert(liste, id)
		end
	end
	for name, eintrag in Klaenge.Liste do
		for _, n in eintrag.ids or {} do
			dazu(n, name)
		end
	end
	for _, n in Klaenge.Musik.Lobby do
		dazu(n, "Musik Lobby")
	end
	for nummer, stuecke in Klaenge.Musik.Gebiet do
		for _, n in stuecke do
			dazu(n, "Musik Gebiet " .. nummer)
		end
	end
	for _, n in Klaenge.Musik.Boss do
		dazu(n, "Musik Boss")
	end

	task.spawn(function()
		local schlecht = {}
		-- PreloadAsync braucht echte Sound-Objekte, damit es Audio richtig prüft
		local objekte = {}
		for _, id in liste do
			local s = Instance.new("Sound")
			s.SoundId = id
			table.insert(objekte, s)
		end
		local ok = pcall(function()
			ContentProvider:PreloadAsync(objekte, function(inhalt, status)
				if status ~= Enum.AssetFetchStatus.Success then
					kaputt[inhalt] = true
					table.insert(schlecht, inhalt .. " (" .. (herkunft[inhalt] or "?") .. ")")
				end
			end)
		end)
		for _, s in objekte do
			s:Destroy()
		end
		if not ok then
			warn("[Klaenge] Konnte die Töne nicht prüfen – sie werden trotzdem versucht.")
		elseif #schlecht > 0 then
			warn("[Klaenge] Nicht ladbar (wird durch Ersatz ersetzt): " .. table.concat(schlecht, ", "))
		else
			print("[Klaenge] Alle " .. #liste .. " Töne und Musikstücke geladen.")
		end
	end)
end

return Klaenge
