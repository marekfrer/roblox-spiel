-- SchwertVfx.luau (ModuleScript auf dem Gerät)
-- Die großen SCHWERT-EFFEKTE im Stil von Mareks Referenzvideo:
--   * Glühende rote SICHEL-BÖGEN bei jedem Schwerthieb (heller, fast weißer Kern,
--     roter Schein außen herum, dünn an den Enden, dick in der Mitte)
--   * Beim Finale der Combo: drei Bögen auf einmal (Mitte, links, rechts) plus Bodenbruch
--   * WIRBEL: ein kompletter leuchtender Kreis um die Figur
--   * BODENBRUCH (Erdstoß): Der Boden bricht in X-Form auf. Rote und schwarze Scherben
--     stecken schräg im Boden, andere fliegen hoch, prallen auf und versinken. Dazu Staub,
--     Glut, Funken, kleine weiße Splitter, ein Lichtblitz und Kamerawackeln.
--   * SCHNITT: kleiner Sichelblitz direkt am getroffenen Monster
--
-- Alles hier existiert NUR auf diesem Gerät (der Server schickt nur kurze Nachrichten,
-- siehe Effekte.luau). Deshalb darf es reichlich Licht und Teile geben.
--
-- WIE IST DER LEUCHTBOGEN GEBAUT?
--   Ein Bogen besteht aus vielen kurzen "Beams" (leuchtende Bänder zwischen zwei Punkten).
--   Jeder Beam dreht sich immer zur Kamera (FaceCamera), deshalb sieht man den Bogen von
--   jeder Seite. Drei Lagen übereinander: dunkelroter breiter Schein, rote Mitte,
--   weißer dünner Kern. LightEmission = 1 heißt "Licht addieren": Wo sich Lagen
--   überdecken, wird es heller. Das ergibt den Glüh-Look (plus Bloom im Lighting).
--   Der Bogen wird nicht auf einmal gezeigt, sondern in Schlagrichtung "gezeichnet",
--   und jedes Stück verblasst kurz danach wieder. So sieht es aus wie eine Klinge, die
--   durch die Luft schneidet.
--
-- LEISTUNG ("Performance"):
--   * POOLING: Beams, Punkte und Scherben werden nicht ständig neu gebaut und gelöscht,
--     sondern nach Gebrauch in eine Kiste gelegt und wiederverwendet.
--   * Höchstens MAX_SCHERBEN Scherben gleichzeitig. Einstellungen.VfxMenge macht alles weniger.
--   * Scherben haben eine kleine EIGENE Physik (Flugbahn, Aufprallen, Liegenbleiben), keine
--     echte Roblox-Physik. So schubsen sie nie den Spieler weg und kosten kaum Rechenzeit.
--   * Alle Scherben werden pro Bild mit EINEM Befehl (workspace:BulkMoveTo) bewegt.
--   * Alle Effekte benutzen die Hitstop-Uhr (Spielgefuehl.jetzt): Bei einem schweren Treffer
--     friert auch der Bogen kurz ein. Das macht den Schlag noch wuchtiger.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage:WaitForChild("Einstellungen"))
local Spielgefuehl = require(script.Parent:WaitForChild("Spielgefuehl"))

local SchwertVfx = {}

local spieler = Players.LocalPlayer
local rad = math.rad
local OBEN = Vector3.yAxis
local FERN = Vector3.new(0, -5000, 0) -- hier "parken" wir unbenutzte Teile aus dem Pool
local MAX_SCHERBEN = 280

-- Wie viel von allem? (1 = voll, 0.5 = halb so viele Scherben und Teilchen)
local function menge()
	return math.clamp(Einstellungen.VfxMenge or 1, 0.2, 1.5)
end

---------------------------------------------------------------------
-- FARBEN
-- kern = fast weiß (Mitte des Bogens), glut = Hauptfarbe, tief = dunkler Schein außen,
-- scherbe = Farbe der Bodenscherben, dunkel = schwarze Scherben und Brandflecken
---------------------------------------------------------------------
local PALETTEN = {
	Rot = {
		kern = Color3.fromRGB(255, 226, 234),
		glut = Color3.fromRGB(255, 34, 64),
		tief = Color3.fromRGB(165, 0, 24),
		scherbe = Color3.fromRGB(190, 14, 32),
		dunkel = Color3.fromRGB(26, 20, 22),
	},
	Glut = {
		kern = Color3.fromRGB(255, 242, 214),
		glut = Color3.fromRGB(255, 122, 28),
		tief = Color3.fromRGB(190, 46, 0),
		scherbe = Color3.fromRGB(205, 72, 12),
		dunkel = Color3.fromRGB(30, 22, 18),
	},
	Frost = {
		kern = Color3.fromRGB(236, 255, 255),
		glut = Color3.fromRGB(92, 214, 255),
		tief = Color3.fromRGB(18, 88, 190),
		scherbe = Color3.fromRGB(120, 200, 240),
		dunkel = Color3.fromRGB(24, 30, 42),
	},
	Sturm = {
		kern = Color3.fromRGB(246, 246, 255),
		glut = Color3.fromRGB(172, 150, 255),
		tief = Color3.fromRGB(80, 40, 200),
		scherbe = Color3.fromRGB(150, 140, 240),
		dunkel = Color3.fromRGB(26, 22, 36),
	},
}
SchwertVfx.Paletten = PALETTEN

-- Welche Farbe bekommt ein Skill?
-- Standard (Einstellungen.SchwertVfxFarbe = "Rot"): immer Rot wie im Video.
-- Mit "Element": Hat der Skill Glut/Frost/Sturm (z. B. durch die Verstärkung Glutfunke),
-- nimmt der Bogen die Farbe des stärksten Elements an.
function SchwertVfx.palette(elemente)
	if Einstellungen.SchwertVfxFarbe == "Element" and type(elemente) == "table" then
		local bestes, anteil = nil, 0
		for element, a in elemente do
			if element ~= "Koerper" and PALETTEN[element] and a > anteil then
				bestes, anteil = element, a
			end
		end
		if bestes then
			return PALETTEN[bestes]
		end
	end
	return PALETTEN.Rot
end

---------------------------------------------------------------------
-- POOLS (Kisten mit wiederverwendbaren Teilen)
---------------------------------------------------------------------
local ordner = Instance.new("Folder")
ordner.Name = "SchwertVfxLokal"
ordner.Parent = workspace
local terrain = workspace.Terrain -- Punkte (Attachments) im Terrain haben Weltkoordinaten

-- Kann ein Beam "Brightness" (heller als normal, löst Bloom aus)? Ältere Versionen nicht.
local HAT_HELLIGKEIT = pcall(function()
	local b = Instance.new("Beam")
	b.Brightness = 2
	b:Destroy()
end)

local freiePunkte = {}
local function punktHolen(position)
	local a = table.remove(freiePunkte)
	if not a then
		a = Instance.new("Attachment")
		a.Name = "SchwertVfxPunkt"
		a.Parent = terrain
	end
	a.WorldPosition = position
	return a
end
local function punktWeg(a)
	a.WorldPosition = FERN
	if #freiePunkte < 500 then
		table.insert(freiePunkte, a)
	else
		a:Destroy()
	end
end

local freieStrahlen = {}
local function strahlHolen(a0, a1)
	local b = table.remove(freieStrahlen)
	if not b then
		b = Instance.new("Beam")
		b.FaceCamera = true -- dreht sich immer zur Kamera
		b.Segments = 1
		b.LightEmission = 1 -- Licht addieren = Glühen
		b.LightInfluence = 0 -- vom Umgebungslicht unabhängig
		b.Parent = ordner
	end
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Enabled = false
	return b
end
local function strahlWeg(b)
	b.Enabled = false
	b.Attachment0 = nil
	b.Attachment1 = nil
	if #freieStrahlen < 1200 then
		table.insert(freieStrahlen, b)
	else
		b:Destroy()
	end
end

local freieTeile = { Part = {}, WedgePart = {} }
local function teilHolen(klasse)
	local t = table.remove(freieTeile[klasse])
	if not t then
		t = Instance.new(klasse)
		t.Anchored = true
		t.CanCollide = false
		t.CanQuery = false
		t.CanTouch = false
		t.CastShadow = false
		t.TopSurface = Enum.SurfaceType.Smooth
		t.BottomSurface = Enum.SurfaceType.Smooth
		t.Parent = ordner
	end
	t.Transparency = 0
	return t
end
local function teilWeg(t)
	t.Transparency = 1
	t.CFrame = CFrame.new(FERN)
	local kiste = freieTeile[t.ClassName]
	if #kiste < 320 then
		table.insert(kiste, t)
	else
		t:Destroy()
	end
end

---------------------------------------------------------------------
-- TEILCHEN: Pro Sorte gibt es nur EINEN Teilchen-Sender. Für jeden Ausbruch wird er an die
-- richtige Stelle geschoben und feuert mit Emit(anzahl). Fertige Teilchen bleiben in der
-- Welt, auch wenn der Sender danach weiterwandert.
---------------------------------------------------------------------
local TEX_FUNKE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_RAUCH = "rbxasset://textures/particles/smoke_main.dds"

local SORTEN = {
	-- lange, glühende Funkenstreifen
	funke = {
		Texture = TEX_FUNKE,
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(1, 0) }),
		Squash = NumberSequence.new(-2), -- langgezogen
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.18, 0.5),
		Speed = NumberRange.new(22, 48),
		SpreadAngle = Vector2.new(55, 55),
		Drag = 4,
		Acceleration = Vector3.new(0, -34, 0),
	},
	-- Glut: kleine Punkte, die langsam aufsteigen und lange glimmen
	glut = {
		Texture = TEX_FUNKE,
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.8, 1.8),
		Speed = NumberRange.new(2, 8),
		SpreadAngle = Vector2.new(70, 70),
		Drag = 1.5,
		Acceleration = Vector3.new(0, 5, 0),
		RotSpeed = NumberRange.new(-200, 200),
	},
	-- dunkler Staub und Rauch (wird vom Licht der Welt angeleuchtet)
	staub = {
		Texture = TEX_RAUCH,
		LightEmission = 0,
		LightInfluence = 0.8,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 5) }),
		Lifetime = NumberRange.new(0.9, 1.8),
		Speed = NumberRange.new(2, 7),
		SpreadAngle = Vector2.new(55, 55),
		Drag = 3,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	},
	-- winzige helle Splitter, die in alle Richtungen fliegen und runterfallen
	splitter = {
		Texture = TEX_FUNKE,
		LightEmission = 0.5,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0.08) }),
		Lifetime = NumberRange.new(0.4, 0.9),
		Speed = NumberRange.new(14, 34),
		SpreadAngle = Vector2.new(80, 80),
		Acceleration = Vector3.new(0, -60, 0),
		RotSpeed = NumberRange.new(-400, 400),
		Rotation = NumberRange.new(0, 360),
	},
	-- ein greller Stern genau am Einschlag (nur ein paar Hundertstel Sekunden)
	stern = {
		Texture = TEX_FUNKE,
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 0.5) }),
		Transparency = NumberSequence.new(0, 1),
		Lifetime = NumberRange.new(0.1),
		Speed = NumberRange.new(0),
		Rotation = NumberRange.new(0, 360),
	},
}

local sender = {}
for name, eigenschaften in SORTEN do
	local a = Instance.new("Attachment")
	a.Name = "SchwertVfx_" .. name
	a.Parent = terrain
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 0
	e.EmissionDirection = Enum.NormalId.Top
	for k, v in eigenschaften do
		e[k] = v
	end
	e.Parent = a
	sender[name] = { punkt = a, e = e }
end

-- CFrame an Stelle p, dessen "Oben" in Richtung dir zeigt (Teilchen fliegen nach "oben")
local function zeigtNach(p, dir)
	if dir.Magnitude < 0.01 then
		return CFrame.new(p)
	end
	dir = dir.Unit
	local hilfe = if math.abs(dir.Y) > 0.95 then Vector3.xAxis else OBEN
	local rechts = hilfe:Cross(dir).Unit
	return CFrame.fromMatrix(p, rechts, dir)
end

-- Teilchen ausstoßen: sorte, Stelle, Richtung, Anzahl, Farbe von/bis
local function teilchen(sorte, p, dir, anzahl, farbe1, farbe2)
	anzahl = math.floor(anzahl * menge() + 0.5)
	if anzahl <= 0 then
		return
	end
	local s = sender[sorte]
	s.punkt.WorldCFrame = zeigtNach(p, dir or OBEN)
	if farbe1 then
		s.e.Color = ColorSequence.new(farbe1, farbe2 or farbe1)
	end
	s.e:Emit(anzahl)
end

-- Kurzer Lichtblitz (beleuchtet Boden und Wände)
local function lichtBlitz(p, farbe, reichweite, helligkeit, dauer)
	local a = punktHolen(p)
	local l = Instance.new("PointLight")
	l.Color = farbe
	l.Range = math.min(reichweite, 60)
	l.Brightness = helligkeit
	l.Shadows = false
	l.Parent = a
	TweenService:Create(l, TweenInfo.new(dauer, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	task.delay(dauer + 0.05, function()
		l:Destroy()
		punktWeg(a)
	end)
end

-- 3D-Ton an einer Stelle
local function ton(p, id, lautstaerke, hoehe)
	local a = punktHolen(p)
	local t = Instance.new("Sound")
	t.SoundId = id
	t.Volume = lautstaerke
	t.PlaybackSpeed = hoehe * (0.94 + math.random() * 0.12)
	t.RollOffMinDistance = 12
	t.RollOffMaxDistance = 140
	t.Parent = a
	t:Play()
	task.delay(3, function()
		t:Destroy()
		punktWeg(a)
	end)
end

local function flach(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else Vector3.new(0, 0, -1)
end

local function abstandZuMir(p)
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	return if wurzel then (wurzel.Position - p).Magnitude else math.huge
end

---------------------------------------------------------------------
-- BODEN finden (Strahl nach unten, Figuren, Monster und Effekte werden ignoriert)
---------------------------------------------------------------------
local bodenFilter = RaycastParams.new()
bodenFilter.FilterType = Enum.RaycastFilterType.Exclude

local function filterAuffrischen()
	local liste = { ordner }
	for _, name in { "VfxLokal", "Effekte", "Geschosse", "LokaleEffekte", "Beute" } do
		local o = workspace:FindFirstChild(name)
		if o then
			table.insert(liste, o)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(liste, p.Character)
		end
	end
	for _, monster in CollectionService:GetTagged("Monster") do
		table.insert(liste, monster)
	end
	bodenFilter.FilterDescendantsInstances = liste
end

-- Gibt den Bodenpunkt unter p zurück (oder p selbst, wenn da nichts ist)
local function bodenBei(p)
	local treffer = workspace:Raycast(p + Vector3.new(0, 5, 0), Vector3.new(0, -22, 0), bodenFilter)
	return if treffer then treffer.Position else p
end

---------------------------------------------------------------------
-- BILDBLITZ: ganz kurz heller und rötlicher Bildschirm + starkes Leuchten (Bloom).
-- Eigene Effekte im Lighting, die normalerweise auf 0 stehen (stört Stimmung.server nicht).
---------------------------------------------------------------------
local blitzLeuchten = Instance.new("BloomEffect")
blitzLeuchten.Name = "SchwertBlitzLeuchten"
blitzLeuchten.Intensity = 0
blitzLeuchten.Size = 40
blitzLeuchten.Threshold = 0.9
blitzLeuchten.Parent = Lighting

local blitzFarbe = Instance.new("ColorCorrectionEffect")
blitzFarbe.Name = "SchwertBlitzFarbe"
blitzFarbe.Parent = Lighting

local blitzStaerke = 0
local blitzTon = Color3.new(1, 1, 1)

-- staerke 0 bis 1
function SchwertVfx.blitz(staerke, farbe)
	if Einstellungen.Bildblitz == false then
		return
	end
	blitzStaerke = math.clamp(math.max(blitzStaerke, staerke), 0, 1)
	blitzTon = farbe or PALETTEN.Rot.glut
end

---------------------------------------------------------------------
-- LEUCHTSTRICH: die Grundlage für Bögen, Kreise und gerade Schnitte
---------------------------------------------------------------------
-- Drei Lagen übereinander (Breite und Helligkeit relativ)
local LAGEN = {
	{ breite = 2.1, farbe = "tief", transparenz = 0.5, hell = 1.4, z = 0 }, -- breiter roter Schein
	{ breite = 1.0, farbe = "glut", transparenz = 0.05, hell = 3, z = 0.05 }, -- kräftiges Rot
	{ breite = 0.3, farbe = "kern", transparenz = 0, hell = 6, z = 0.1 }, -- weißer Kern
}

-- Form entlang des Strichs (f von 0 bis 1): 1 = volle Breite
local FORMEN = {
	sichel = function(f) -- dünn an den Enden, dick in der Mitte (Halbmond)
		return math.max(0.06, math.sin(math.pi * f)) ^ 0.65
	end,
	voll = function(_f) -- überall gleich (Ring)
		return 1
	end,
	spitze = function(f) -- dünn hinten, dick vorne (Speerspitze, Riss)
		return 0.08 + 0.92 * math.sin(math.pi * 0.5 * f) ^ 0.8
	end,
}

local striche = {} -- alle Striche, die gerade laufen

-- punktFn(f, k) gibt die Weltposition eines Punktes zurück:
--   f = wo auf dem Strich (0 = Anfang, 1 = Ende), k = wie alt der Punkt ist (0 = neu, 1 = verblasst)
-- o = Optionen:
--   verzoegerung  Sekunden bis zum Start
--   dauer         so lange dauert das "Zeichnen" vom Anfang bis zum Ende
--   leben         so lange leuchtet jedes Stück, bevor es weg ist
--   breite        Breite in Studs
--   punkte        Anzahl Stücke (mehr = runder)
--   hell          Helligkeit 0..1 (für schwächere Neben-Bögen)
--   form          "sichel" (Standard), "voll" oder "spitze"
--   funken        true = am Kopf des Bogens sprühen Funken
local function strich(punktFn, pal, o)
	local n = o.punkte or 16
	local s = {
		start = Spielgefuehl.jetzt() + (o.verzoegerung or 0),
		n = n,
		pal = pal,
		o = o,
		punktFn = punktFn,
		form = FORMEN[o.form or "sichel"] or FORMEN.sichel,
		punkte = {},
		alter = {},
		gezeigt = {},
		strahlen = {},
	}
	for i = 0, n do
		s.punkte[i] = punktHolen(FERN)
	end
	local hell = o.hell or 1
	for i = 1, n do
		local lagen = {}
		for l, lage in LAGEN do
			local b = strahlHolen(s.punkte[i - 1], s.punkte[i])
			b.Color = ColorSequence.new(pal[lage.farbe])
			b.ZOffset = lage.z
			if HAT_HELLIGKEIT then
				b.Brightness = lage.hell * (0.4 + 0.6 * hell)
			end
			lagen[l] = b
		end
		s.strahlen[i] = lagen
	end
	table.insert(striche, s)
	return s
end

local function strichWeg(s)
	for i = 1, s.n do
		for _, b in s.strahlen[i] do
			strahlWeg(b)
		end
	end
	for i = 0, s.n do
		punktWeg(s.punkte[i])
	end
end

-- Ein Bild weiter: gibt false zurück, wenn der Strich fertig ist
local function strichSchritt(s, t)
	local o = s.o
	local alter = t - s.start
	if alter < 0 then
		return true
	end
	local dauer = math.max(o.dauer or 0.1, 0.001)
	local leben = o.leben or 0.25
	if alter > dauer + leben then
		strichWeg(s)
		return false
	end
	local n = s.n
	-- 1) Punkte setzen
	for i = 0, n do
		local f = i / n
		local a = alter - f * dauer
		if a >= 0 then
			local k = math.min(a / leben, 1)
			s.alter[i] = k
			local p = s.punktFn(f, k)
			s.punkte[i].WorldPosition = p
			if not s.gezeigt[i] then
				s.gezeigt[i] = true
				-- Funken am Kopf des Bogens (fliegen in Schlagrichtung weiter)
				if o.funken and i > 0 and i % 2 == 0 then
					local vorher = s.punkte[i - 1].WorldPosition
					local richtung = p - vorher
					teilchen("funke", p, richtung + Vector3.new(0, richtung.Magnitude * 0.3, 0), 2, s.pal.kern, s.pal.glut)
				end
			end
		else
			s.alter[i] = -1
		end
	end
	-- 2) Stücke zeigen, Breite und Durchsichtigkeit anpassen
	local breite = o.breite or 1.4
	local hell = o.hell or 1
	for i = 1, n do
		local k0, k1 = s.alter[i - 1], s.alter[i]
		local lagen = s.strahlen[i]
		if k1 < 0 or k0 >= 1 then
			for _, b in lagen do
				b.Enabled = false
			end
		else
			local w0 = s.form((i - 1) / n) * (1 - k0 * 0.8) * breite
			local w1 = s.form(i / n) * (1 - k1 * 0.8) * breite
			local verblasst = ((k0 + k1) * 0.5) ^ 1.2
			for l, lage in LAGEN do
				local b = lagen[l]
				b.Enabled = true
				b.Width0 = w0 * lage.breite
				b.Width1 = w1 * lage.breite
				local grund = 1 - (1 - lage.transparenz) * hell
				b.Transparency = NumberSequence.new(grund + (1 - grund) * verblasst)
			end
		end
	end
	return true
end

-- BOGEN: ebene = CFrame, der Bogen liegt in deren X-Y-Fläche (Winkel 0° = +X, 90° = +Y).
-- von/bis in Grad, Zeichenrichtung von "von" nach "bis".
-- wachsen = um so viel wird der Bogen beim Verblassen größer (0.15 = 15 %)
function SchwertVfx.bogen(ebene, radius, von, bis, pal, o)
	o = o or {}
	local wachsen = o.wachsen or 0.15
	local a0, a1 = rad(von), rad(bis)
	o.punkte = o.punkte or math.clamp(math.floor(math.abs(bis - von) / 10), 6, 40)
	return strich(function(f, k)
		local w = a0 + (a1 - a0) * f
		local r = radius * (1 + wachsen * k)
		return ebene * Vector3.new(math.cos(w) * r, math.sin(w) * r, 0)
	end, pal, o)
end

-- GERADER SCHNITT von a nach b (z. B. Klingensprint, Risse im Boden)
function SchwertVfx.gerade(a, b, pal, o)
	o = o or {}
	o.punkte = o.punkte or 10
	o.form = o.form or "spitze"
	local drift = o.drift or Vector3.zero -- so weit wandert der Strich beim Verblassen
	return strich(function(f, k)
		return a:Lerp(b, f) + drift * k
	end, pal, o)
end

---------------------------------------------------------------------
-- SCHERBEN: rote, schwarze und glühende Bruchstücke
--   "flug"    fliegt hoch, dreht sich, prallt auf, bleibt liegen, versinkt
--   "stecken" schießt schräg aus dem Boden und bleibt stecken (wie im Video)
--   "flach"   dunkler Brandfleck flach auf dem Boden
---------------------------------------------------------------------
local scherben = {}
local SCHWARZ = Color3.new(0, 0, 0)

local function scherbe(p, modus, pal, groesse, o)
	if #scherben >= MAX_SCHERBEN then
		return
	end
	o = o or {}
	local jetzt = Spielgefuehl.jetzt()
	local s = groesse * (0.6 + math.random() * 0.8)
	local teil
	if modus == "flach" then
		teil = teilHolen("Part")
		teil.Size = Vector3.new(s * (0.8 + math.random() * 0.6), 0.06, s * (0.8 + math.random() * 0.6))
		teil.Material = Enum.Material.Slate
		teil.Color = pal.dunkel
		teil.Reflectance = 0
	else
		teil = teilHolen(if math.random() < 0.7 then "WedgePart" else "Part")
		-- dünne Platten: so sehen sie wie Scherben aus, nicht wie Würfel
		teil.Size = Vector3.new(s * (0.12 + math.random() * 0.22), s * (0.8 + math.random() * 1.0), s * (0.45 + math.random() * 0.55))
		local wahl = math.random()
		if o.leuchtend or wahl > 0.82 then
			teil.Material = Enum.Material.Neon -- glühende Scherbe
			teil.Color = pal.glut
			teil.Reflectance = 0
		elseif wahl < 0.58 then
			teil.Material = Enum.Material.SmoothPlastic -- glänzend rot
			teil.Color = pal.scherbe:Lerp(SCHWARZ, math.random() * 0.4)
			teil.Reflectance = 0.25
		else
			teil.Material = Enum.Material.SmoothPlastic -- schwarz
			teil.Color = pal.dunkel
			teil.Reflectance = 0.1
		end
	end

	local e = {
		teil = teil,
		modus = modus,
		geboren = jetzt,
		leben = o.leben or (1.6 + math.random() * 0.9),
		grundTransparenz = if modus == "flach" then 0.25 else 0,
		sinken = if modus == "flach" then 0 else s * 0.9,
	}
	if modus == "flug" then
		e.pos = p + Vector3.new(0, s * 0.4, 0)
		e.tempo = o.tempo or Vector3.new(0, 20, 0)
		e.dreh = CFrame.Angles(math.random() * 6.3, math.random() * 6.3, math.random() * 6.3)
		e.spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22
		e.boden = (o.boden or p.Y) + s * 0.12
		e.sprung = 0
	elseif modus == "stecken" then
		-- schräg vom Zentrum weg geneigt
		local weg = flach(o.weg or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5))
		local drehung = CFrame.lookAt(Vector3.zero, weg)
			* CFrame.Angles(0, (math.random() - 0.5) * 1.4, 0)
			* CFrame.Angles(-rad(20 + math.random() * 45), 0, (math.random() - 0.5) * 0.8)
		local hoch = drehung.UpVector
		e.oben = CFrame.new(p + hoch * (teil.Size.Y * 0.22)) * drehung
		e.unten = p - hoch * (teil.Size.Y * 0.7)
	else
		e.oben = CFrame.new(p + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, math.random() * 6.3, 0)
		teil.Transparency = e.grundTransparenz
	end
	table.insert(scherben, e)
end

-- Ein Bild weiter für alle Scherben (mit einem einzigen BulkMoveTo)
local bewegTeile, bewegOrte = {}, {}
local function scherbenSchritt(t, dt)
	table.clear(bewegTeile)
	table.clear(bewegOrte)
	local schwerkraft = workspace.Gravity * 0.75
	for i = #scherben, 1, -1 do
		local e = scherben[i]
		local alter = t - e.geboren
		if alter > e.leben + 0.7 then
			teilWeg(e.teil)
			table.remove(scherben, i)
			continue
		end
		local cf
		if e.modus == "flug" then
			if e.sprung < 3 then
				e.tempo += Vector3.new(0, -schwerkraft * dt, 0)
				local neu = e.pos + e.tempo * dt
				if neu.Y < e.boden and e.tempo.Y < 0 then
					-- Aufprall: etwas hochhüpfen, abbremsen
					neu = Vector3.new(neu.X, e.boden, neu.Z)
					e.tempo = Vector3.new(e.tempo.X * 0.45, -e.tempo.Y * 0.3, e.tempo.Z * 0.45)
					e.spin *= 0.4
					e.sprung += 1
					if e.tempo.Y < 2 then
						e.sprung = 3 -- liegt jetzt
					end
				end
				e.pos = neu
				local d = e.spin * dt
				e.dreh = e.dreh * CFrame.Angles(d.X, d.Y, d.Z)
			end
			cf = CFrame.new(e.pos) * e.dreh
		elseif e.modus == "stecken" then
			-- schnell herausschießen und leicht überschießen ("Back"-Easing)
			local k = math.clamp(alter / 0.09, 0, 1) - 1
			local weich = 1 + 2.7 * k * k * k + 1.7 * k * k
			cf = CFrame.new(e.unten:Lerp(e.oben.Position, weich)) * e.oben.Rotation
		else
			cf = e.oben
		end
		if alter > e.leben then
			-- verblassen und in den Boden sinken
			local v = math.clamp((alter - e.leben) / 0.7, 0, 1)
			e.teil.Transparency = e.grundTransparenz + (1 - e.grundTransparenz) * v
			cf -= Vector3.new(0, v * e.sinken, 0)
		end
		table.insert(bewegTeile, e.teil)
		table.insert(bewegOrte, cf)
	end
	if #bewegTeile > 0 then
		workspace:BulkMoveTo(bewegTeile, bewegOrte, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------------
-- HAUPTSCHLEIFE (jedes Bild)
---------------------------------------------------------------------
local letzteZeit = Spielgefuehl.jetzt()
RunService.RenderStepped:Connect(function(echtDt)
	local t = Spielgefuehl.jetzt() -- steht während eines Hitstops still
	local dt = math.clamp(t - letzteZeit, 0, 0.05)
	letzteZeit = t

	for i = #striche, 1, -1 do
		local s = striche[i]
		local ok, weiter = pcall(strichSchritt, s, t)
		if not ok then
			warn("SchwertVfx: " .. tostring(weiter))
			pcall(strichWeg, s)
			table.remove(striche, i)
		elseif not weiter then
			table.remove(striche, i)
		end
	end

	local ok, fehler = pcall(scherbenSchritt, t, dt)
	if not ok then
		warn("SchwertVfx Scherben: " .. tostring(fehler))
	end

	-- Bildblitz klingt schnell ab (echte Zeit, damit er auch im Hitstop verschwindet)
	if blitzStaerke > 0.001 then
		blitzStaerke *= math.exp(-echtDt * 11)
		blitzLeuchten.Intensity = blitzStaerke * 1.6
		blitzFarbe.Brightness = blitzStaerke * 0.09
		blitzFarbe.Contrast = blitzStaerke * 0.12
		blitzFarbe.TintColor = Color3.new(1, 1, 1):Lerp(blitzTon, blitzStaerke * 0.25)
	elseif blitzLeuchten.Intensity ~= 0 then
		blitzStaerke = 0
		blitzLeuchten.Intensity = 0
		blitzFarbe.Brightness = 0
		blitzFarbe.Contrast = 0
		blitzFarbe.TintColor = Color3.new(1, 1, 1)
	end
end)

---------------------------------------------------------------------
-- BODENBRUCH: Der Boden bricht sternförmig (Standard: X-Form) auf
--   mitte    = Einschlagpunkt
--   richtung = Blickrichtung des Angreifers (die Arme des X liegen schräg dazu)
--   groesse  = Radius des Skills
--   o.winkel = Liste der Arm-Winkel in Grad (Standard { 45, 135, 225, 315 } = X)
--   o.stark  = false für eine kleinere Version (ohne Ring, weniger Wackeln)
---------------------------------------------------------------------
local TON_EINSCHLAG = "rbxasset://sounds/collide.wav"
local TON_SPLITTER = "rbxasset://sounds/glassbreak.wav"

function SchwertVfx.bodenbruch(mitte, richtung, groesse, pal, o)
	o = o or {}
	pal = pal or PALETTEN.Rot
	groesse = math.clamp(groesse or 8, 2, 30)
	filterAuffrischen()
	local boden = bodenBei(mitte)
	richtung = flach(richtung or Vector3.new(0, 0, -1))
	local stark = o.stark ~= false
	local m = menge()

	-- 1) Mitte: greller Stern, Licht, Funkenexplosion, Staubwolke, Splitter
	teilchen("stern", boden + Vector3.new(0, 1, 0), OBEN, 1, pal.kern)
	lichtBlitz(boden + Vector3.new(0, 2.5, 0), pal.glut, groesse * 3.5, if stark then 7 else 4, if stark then 0.6 else 0.35)
	teilchen("funke", boden + Vector3.new(0, 0.5, 0), OBEN, if stark then 40 else 16, pal.kern, pal.glut)
	teilchen("splitter", boden + Vector3.new(0, 0.5, 0), OBEN, if stark then 30 else 12, Color3.fromRGB(235, 225, 225), Color3.fromRGB(120, 110, 110))
	teilchen("staub", boden + Vector3.new(0, 0.5, 0), OBEN, if stark then 10 else 4, Color3.fromRGB(40, 34, 34), Color3.fromRGB(20, 18, 18))
	teilchen("glut", boden + Vector3.new(0, 0.5, 0), OBEN, if stark then 20 else 8, pal.kern, pal.glut)

	if stark then
		-- Leuchtender Ring, der sich flach am Boden ausbreitet
		SchwertVfx.bogen(CFrame.new(boden + Vector3.new(0, 0.35, 0)) * CFrame.Angles(rad(-90), 0, 0), 1, 0, 360, pal, {
			dauer = 0.001, leben = 0.4, wachsen = groesse * 1.1, breite = 1.2, punkte = 30, form = "voll", hell = 0.8,
		})
	end

	-- Scherben in der Mitte: ein paar große stecken, viele fliegen weg
	for _ = 1, math.floor((if stark then 5 else 2) * m + 0.5) do
		local weg = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		scherbe(boden + flach(weg) * math.random() * 1.5, "stecken", pal, groesse * 0.22, { weg = weg })
	end
	for _ = 1, math.floor((if stark then 16 else 6) * m + 0.5) do
		local weg = flach(Vector3.new(math.random() - 0.5, 0, math.random() - 0.5))
		scherbe(boden, "flug", pal, groesse * 0.12, {
			tempo = weg * (8 + math.random() * 18) + Vector3.new(0, 18 + math.random() * 22, 0),
			boden = boden.Y,
		})
	end
	scherbe(boden, "flach", pal, groesse * 0.45, { leben = 2.6 })

	-- 2) Die Arme: Der Riss läuft nach außen, Stück für Stück brechen Scherben heraus
	local armLaenge = groesse * (o.laenge or 1.7)
	for _, winkel in o.winkel or { 45, 135, 225, 315 } do
		local dir = CFrame.fromAxisAngle(OBEN, rad(winkel)):VectorToWorldSpace(richtung)
		local seite = OBEN:Cross(dir)
		-- glühender Riss entlang des Arms
		SchwertVfx.gerade(boden + dir * 0.8 + Vector3.new(0, 0.15, 0), boden + dir * armLaenge * 0.85 + Vector3.new(0, 0.15, 0), pal, {
			dauer = 0.2, leben = 0.7, breite = 0.55, hell = 0.75, form = "spitze", punkte = 8,
		})
		task.spawn(function()
			local d = 1.6
			while d < armLaenge do
				local anteil = d / armLaenge
				local quer = (math.random() - 0.5) * 1.8 * (0.4 + anteil) -- Arme werden nach außen breiter
				local p = bodenBei(boden + dir * d + seite * quer)
				local g = groesse * 0.16 * (1.3 - anteil * 0.7) -- außen kleinere Scherben
				for _ = 1, (if math.random() < 0.65 * m then 2 else 1) do
					scherbe(p + seite * (math.random() - 0.5) * 1.4, "stecken", pal, g, {
						weg = dir + seite * (math.random() - 0.5),
						leben = 1.3 + math.random() * 0.9 - anteil * 0.3,
					})
				end
				if math.random() < 0.5 * m then
					scherbe(p, "flug", pal, g * 0.8, {
						tempo = dir * (6 + math.random() * 12) + seite * (math.random() - 0.5) * 10 + Vector3.new(0, 12 + math.random() * 16, 0),
						boden = p.Y,
					})
				end
				scherbe(p + seite * (math.random() - 0.5), "flach", pal, groesse * 0.22, { leben = 2 + math.random() })
				teilchen("staub", p, OBEN + dir * 0.5, 1, Color3.fromRGB(40, 34, 34), Color3.fromRGB(18, 16, 16))
				teilchen("glut", p, OBEN, 2, pal.kern, pal.glut)
				teilchen("splitter", p, OBEN + dir, 2, Color3.fromRGB(235, 225, 225), Color3.fromRGB(120, 110, 110))
				if math.random() < 0.5 then
					teilchen("funke", p, OBEN + dir, 3, pal.kern, pal.glut)
				end
				d += 1.15
				task.wait(0.014)
			end
		end)
	end

	-- 3) Ton, Bildblitz und Kamerawackeln (wenn man nah dran ist)
	ton(boden, TON_EINSCHLAG, if stark then 0.9 else 0.6, 0.5)
	ton(boden, TON_SPLITTER, if stark then 0.45 else 0.3, 0.55)
	local abstand = abstandZuMir(boden)
	if abstand < groesse * 5 then
		local nah = 1 - abstand / (groesse * 5)
		Spielgefuehl.wackeln((if stark then 0.6 else 0.35) * (0.4 + 0.6 * nah))
		if stark then
			Spielgefuehl.fovStoss(3 * nah)
		end
		SchwertVfx.blitz((if stark then 0.8 else 0.45) * (0.5 + 0.5 * nah), pal.glut)
	end
end

---------------------------------------------------------------------
-- SCHNITT: kleiner Sichelblitz direkt am getroffenen Monster
---------------------------------------------------------------------
function SchwertVfx.schnitt(stelle, von, krit, pal)
	pal = pal or PALETTEN.Rot
	local weg = if typeof(von) == "Vector3" then flach(stelle - von) else Vector3.new(0, 0, -1)
	local r = if krit then 2.8 else 2
	-- Ebene quer zur Schlagrichtung, zufällig gedreht: jeder Schnitt sieht anders aus
	local ebene = CFrame.lookAt(stelle, stelle + weg) * CFrame.Angles(0, 0, math.random() * math.pi * 2) * CFrame.new(0, -r * 0.55, 0)
	SchwertVfx.bogen(ebene, r, 200, -20, pal, {
		dauer = 0.05, leben = 0.16, breite = if krit then 0.95 else 0.65, wachsen = 0.35, punkte = 10,
	})
	teilchen("funke", stelle, weg + Vector3.new(0, 0.3, 0), if krit then 22 else 10, pal.kern, pal.glut)
	teilchen("splitter", stelle, weg + Vector3.new(0, 0.5, 0), if krit then 10 else 4, Color3.fromRGB(235, 225, 225), Color3.fromRGB(120, 110, 110))
	if krit then
		teilchen("stern", stelle, OBEN, 1, pal.kern)
	end
end

---------------------------------------------------------------------
-- SCHWUNG: die Bögen zu einem Skill einer Figur
--   figur = Charakter (eigener oder ein anderer Spieler)
--   typ   = "Hieb", "Wirbel", "Stoss", "Sprint" (andere Typen machen hier nichts)
--   combo = Nummer des Schlags bei "Hieb" (3 = Finale)
--   tempo = Angriffstempo (schneller = Bögen kommen früher)
--   info  = Skill-Werte (Aushol, Strecke, Elemente)
-- Die Zeiten passen zu den Posen in Animationen.luau.
---------------------------------------------------------------------
function SchwertVfx.schwung(figur, typ, combo, tempo, info)
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return
	end
	tempo = math.max(tonumber(tempo) or 1, 0.2)
	info = if type(info) == "table" then info else {}
	local pal = SchwertVfx.palette(info.Elemente)
	local w = wurzel.CFrame

	if typ == "Hieb" then
		if combo == 1 then
			-- schräg von rechts oben nach links unten
			local a, s = 0.07 / tempo, 0.15 / tempo
			local ebene = w * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, rad(35)) * CFrame.Angles(rad(-90), 0, 0)
			SchwertVfx.bogen(ebene, 5.2, -15, 200, pal, {
				verzoegerung = a, dauer = s - a, leben = 0.24, breite = 1.4, wachsen = 0.15, funken = true,
			})
		elseif combo == 2 then
			-- waagerecht von links nach rechts (Rückhand)
			local a, s = 0.07 / tempo, 0.15 / tempo
			local ebene = w * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, rad(-12)) * CFrame.Angles(rad(-90), 0, 0)
			SchwertVfx.bogen(ebene, 5.4, 195, -15, pal, {
				verzoegerung = a, dauer = s - a, leben = 0.24, breite = 1.4, wachsen = 0.15, funken = true,
			})
		else
			-- FINALE: großer senkrechter Bogen + zwei Seitenbögen + Bodenbruch nach vorne
			local a, s = 0.1 / tempo, 0.17 / tempo
			local mitte = w * CFrame.new(0, 0.8, -0.5) * CFrame.Angles(0, rad(90), 0)
			SchwertVfx.bogen(mitte, 5.6, 130, -50, pal, {
				verzoegerung = a, dauer = s - a, leben = 0.36, breite = 2, wachsen = 0.18, funken = true,
			})
			for _, seite in { -1, 1 } do
				local ebene = w * CFrame.new(seite * 3.6, 1.2, -1.8) * CFrame.Angles(0, rad(90 - seite * 22), 0)
				SchwertVfx.bogen(ebene, 4, 120, -40, pal, {
					verzoegerung = a + 0.04, dauer = s - a, leben = 0.32, breite = 1.3, wachsen = 0.25, hell = 0.75,
				})
			end
			task.delay(s, function()
				if wurzel.Parent then
					local vorne = wurzel.Position + flach(w.LookVector) * 4.5
					SchwertVfx.bodenbruch(vorne, w.LookVector, 4.5, pal, { stark = false, winkel = { -28, 0, 28 }, laenge = 1.6 })
				end
			end)
		end
	elseif typ == "Wirbel" then
		-- ein ganzer leuchtender Kreis (gleiche Drehrichtung wie die Figur), dazu ein schwächerer äußerer Ring
		local ebene = w * CFrame.new(0, -0.2, 0) * CFrame.Angles(rad(-90), 0, 0)
		SchwertVfx.bogen(ebene, 6, 90, -300, pal, {
			verzoegerung = 0.03, dauer = 0.34, leben = 0.26, breite = 1.7, wachsen = 0.12, funken = true, punkte = 36,
		})
		local unten = w * CFrame.new(0, -1.7, 0) * CFrame.Angles(rad(-90), 0, 0)
		SchwertVfx.bogen(unten, 8.5, 60, -300, pal, {
			verzoegerung = 0.1, dauer = 0.3, leben = 0.3, breite = 1.1, wachsen = 0.2, hell = 0.6, punkte = 34,
		})
		task.delay(0.12, function()
			SchwertVfx.blitz(0.35, pal.glut)
		end)
	elseif typ == "Stoss" then
		-- senkrechter Bogen von hinten oben in den Boden vor der Figur (der Bodenbruch kommt vom Server)
		local aushol = (tonumber(info.Aushol) or 0.4) / tempo
		local hocke = aushol * 0.3
		local ebene = w * CFrame.new(0, 1, -1) * CFrame.Angles(0, rad(90), 0)
		SchwertVfx.bogen(ebene, 6.5, 150, -55, pal, {
			verzoegerung = hocke + (aushol - hocke) * 0.4, dauer = (aushol - hocke) * 0.6, leben = 0.4, breite = 2.1, wachsen = 0.15, funken = true,
		})
	elseif typ == "Sprint" then
		-- langer gerader Schnitt in Laufrichtung + Querhieb am Ende
		local strecke = tonumber(info.Strecke) or 16
		local vor = flach(w.LookVector)
		local start = wurzel.Position + w.RightVector * 0.6 + Vector3.new(0, 0.2, 0)
		local ende = start + vor * strecke
		SchwertVfx.gerade(start, ende, pal, { dauer = 0.24, leben = 0.3, breite = 1.3, punkte = 14, funken = true })
		for _, hoehe in { -1.1, 1.3 } do
			SchwertVfx.gerade(start + Vector3.new(0, hoehe, 0), ende + Vector3.new(0, hoehe, 0), pal, {
				dauer = 0.24, leben = 0.18, breite = 0.4, punkte = 8, hell = 0.45, verzoegerung = 0.03,
			})
		end
		local endEbene = CFrame.lookAt(ende, ende + vor) * CFrame.Angles(rad(-90), 0, 0)
		SchwertVfx.bogen(endEbene, 4.5, -10, 190, pal, {
			verzoegerung = 0.22, dauer = 0.07, leben = 0.22, breite = 1.5, funken = true,
		})
	end
end

---------------------------------------------------------------------
-- NACHRICHTEN VOM SERVER (über VfxSpieler.client.luau, RemoteEvent "Vfx")
---------------------------------------------------------------------
SchwertVfx.Arten = {}

-- Ein anderer Spieler schlägt zu. Den eigenen Schwung zeigt das Gerät schon sofort selbst
-- (Animationen.fuerSkill), deshalb wird der hier übersprungen.
function SchwertVfx.Arten.Schwung(player, typ, combo, tempo, info)
	if player == spieler or typeof(player) ~= "Instance" then
		return
	end
	SchwertVfx.schwung(player.Character, typ, combo, tempo, info)
end

function SchwertVfx.Arten.Bodenbruch(mitte, richtung, groesse, elemente, stark)
	if typeof(mitte) ~= "Vector3" then
		return
	end
	SchwertVfx.bodenbruch(mitte, if typeof(richtung) == "Vector3" then richtung else nil, groesse, SchwertVfx.palette(elemente), {
		stark = stark ~= false,
	})
end

return SchwertVfx
