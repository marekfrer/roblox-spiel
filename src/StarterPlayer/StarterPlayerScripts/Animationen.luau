-- Animationen.luau (ModuleScript auf dem Gerät)
-- Bewegt die Figur des Spielers: Schwerthiebe, Zauber, Wirbel, Erdstoß, Rolle, Trinken …
-- Benutzt von Leiste.client.luau und Trefferfeedback.client.luau.
-- Den Schaden macht der Server, hier geht es nur ums Aussehen.
--
-- WIE FUNKTIONIERT DAS? ("prozedurale Animation", ganz ohne hochgeladene Animationen)
--   Eine Roblox-Figur (R15) hat Gelenke (Motor6D): Schultern, Ellbogen, Hüften, Knie, Hals …
--   Jedes Gelenk hat eine Eigenschaft "Transform" = wie weit es gerade gedreht ist.
--   Roblox' eigene Animationen (Laufen, Stehen) schreiben jedes Bild in "Transform".
--   Direkt DANACH (im Ereignis RunService.PreSimulation) schreiben wir unsere eigene Pose
--   hinein und mischen sie mit der von Roblox. So kann man z. B. beim Laufen zuschlagen:
--   die Beine laufen weiter, der Oberkörper schlägt.
--
--   Eine Aktion (z. B. ein Schwerthieb) besteht aus SCHLÜSSELPOSEN ("Keyframes"):
--     Ausholen  →  Schlag  →  Nachschwung  →  zurück in die normale Haltung
--   Dazwischen wird weich übergeblendet ("Easing"). Das sind die drei Grundregeln guter
--   Animation: Vorbereitung (Ausholen), Aktion (schnell!), Nachschwung (langsam auslaufen).
--
--   Dazu kommen Dinge, die IMMER mitlaufen ("Overlays"):
--     * Die Figur neigt sich in die Laufrichtung.
--     * Kopf und Oberkörper schauen ein wenig mit der Kamera hoch und runter.
--     * Im Gebiet hält die Figur das Schwert kampfbereit und atmet.
--     * Wird man getroffen, zuckt der Oberkörper vom Treffer weg (Feder, die zurückschwingt).
--
-- Gelenk-Kürzel unten: Root (ganzer Körper), Waist (Hüfte/Oberkörper), Neck (Hals),
--   RS/RE/RW = rechte Schulter/Ellbogen/Handgelenk, LS/LE/LW = links,
--   RH/RK = rechte Hüfte/Knie, LH/LK = links.
-- Drehrichtungen (in Grad): Arm "heben" = nach vorne/oben, Oberkörper X negativ = nach vorne beugen,
--   Y positiv = nach links drehen.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Spielgefuehl = require(script.Parent:WaitForChild("Spielgefuehl"))
local SchwertVfx = require(script.Parent:WaitForChild("SchwertVfx")) -- leuchtende Schwertbögen

local Animationen = {}

local spieler = Players.LocalPlayer
local kamera = workspace.CurrentCamera

---------------------------------------------------------------------
-- HILFEN FÜR POSEN
---------------------------------------------------------------------
local rad = math.rad
local ID = CFrame.identity

-- Drehung in Grad (x = nicken, y = drehen, z = kippen)
local function R(x, y, z)
	return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0))
end

-- Arm-Haltung, gut lesbar:
--   heben    = Arm nach vorne hoch (90 = waagerecht nach vorne, 180 = senkrecht nach oben)
--   schwenk  = danach waagerecht schwenken (+ = nach links, - = nach rechts)
--   spreizen = seitlich abspreizen (beim rechten Arm + = nach außen, beim linken - = nach außen)
local function A(heben, schwenk, spreizen)
	return CFrame.Angles(0, rad(schwenk or 0), 0) * CFrame.Angles(rad(heben or 0), 0, 0) * CFrame.Angles(0, 0, rad(spreizen or 0))
end

-- Verschiebung (z. B. den ganzen Körper absenken) plus Drehung
local function V(y, z, dreh)
	return CFrame.new(0, y or 0, z or 0) * (dreh or ID)
end

-- Weiche Übergänge ("Easing"): t läuft von 0 bis 1
local EASING = {
	linear = function(t)
		return t
	end,
	weich = function(t) -- langsam rein, langsam raus
		return t * t * (3 - 2 * t)
	end,
	schnell = function(t) -- schneller Start, weiches Ende (für Schläge!)
		return 1 - (1 - t) ^ 4
	end,
	zoegernd = function(t) -- langsamer Start (fürs Ausholen)
		return t * t
	end,
	federnd = function(t) -- schießt etwas über das Ziel hinaus und federt zurück
		local c = 1.7
		return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2
	end,
}

---------------------------------------------------------------------
-- GELENKE DER FIGUR FINDEN
---------------------------------------------------------------------
local GELENKE = {
	Root = { "LowerTorso", "Root" },
	Waist = { "UpperTorso", "Waist" },
	Neck = { "Head", "Neck" },
	RS = { "RightUpperArm", "RightShoulder" },
	RE = { "RightLowerArm", "RightElbow" },
	RW = { "RightHand", "RightWrist" },
	LS = { "LeftUpperArm", "LeftShoulder" },
	LE = { "LeftLowerArm", "LeftElbow" },
	LW = { "LeftHand", "LeftWrist" },
	RH = { "RightUpperLeg", "RightHip" },
	RK = { "RightLowerLeg", "RightKnee" },
	LH = { "LeftUpperLeg", "LeftHip" },
	LK = { "LeftLowerLeg", "LeftKnee" },
}

local gelenke = {} -- gelenke.RS = Motor6D usw. (für die aktuelle Figur)
local gelenkFigur = nil

local function gelenkeHolen()
	local figur = spieler.Character
	if figur ~= gelenkFigur then
		gelenkFigur = figur
		table.clear(gelenke)
	end
	if figur and next(gelenke) == nil then
		for kurz, pfad in GELENKE do
			local teil = figur:FindFirstChild(pfad[1])
			local motor = teil and teil:FindFirstChild(pfad[2])
			if motor and motor:IsA("Motor6D") then
				gelenke[kurz] = motor
			end
		end
	end
	return gelenke
end

---------------------------------------------------------------------
-- AKTIONEN (Schlüsselposen-Folgen)
---------------------------------------------------------------------
-- Eine Aktion:
--   schluessel = { { zeit, pose, easing }, ... }   (pose = { Gelenk = CFrame })
--   zusatz     = function(t, dauer) -> pose          (für Drehungen über 180°, z. B. Wirbel/Rolle)
--   halten     = wie lange die letzte Pose stehen bleibt
--   aus        = wie lange das Zurückblenden dauert
local laufend = {} -- Liste aktiver Aktionen (die neueste zuletzt)

local function aktionStarten(a)
	a.start = Spielgefuehl.jetzt()
	a.halten = a.halten or 0.08
	a.aus = a.aus or 0.18
	a.ein = math.max(0.035, (a.schluessel and a.schluessel[1] and a.schluessel[1][1]) or 0.05)
	local letzte = if a.schluessel and #a.schluessel > 0 then a.schluessel[#a.schluessel][1] else 0
	a.ende = math.max(letzte, a.zusatzDauer or 0) + a.halten
	-- Welche Gelenke steuert diese Aktion?
	a.maske = {}
	for _, s in a.schluessel or {} do
		for name in s[2] do
			a.maske[name] = true
		end
	end
	for _, name in a.extraMaske or {} do
		a.maske[name] = true
	end
	-- Ältere Aktionen blenden schnell aus (keine harten Sprünge)
	for _, alt in laufend do
		alt.abbruch = alt.abbruch or (a.start - alt.start)
	end
	table.insert(laufend, a)
end

-- Pose einer Aktion zum Zeitpunkt t (Sekunden seit Start)
local function aktionPose(a, t)
	local pose = {}
	local s = a.schluessel
	if s and #s > 0 then
		if t <= s[1][1] then
			for name, cf in s[1][2] do
				pose[name] = cf
			end
		elseif t >= s[#s][1] then
			for name, cf in s[#s][2] do
				pose[name] = cf
			end
		else
			for i = 1, #s - 1 do
				local von, bis = s[i], s[i + 1]
				if t >= von[1] and t < bis[1] then
					local alpha = (t - von[1]) / (bis[1] - von[1])
					alpha = (EASING[bis[3] or "weich"])(alpha)
					for name in a.maske do
						local c0 = von[2][name] or ID
						local c1 = bis[2][name] or ID
						pose[name] = c0:Lerp(c1, alpha)
					end
					break
				end
			end
		end
	end
	if a.zusatz then
		for name, cf in a.zusatz(t) do
			pose[name] = (pose[name] or ID) * cf
		end
	end
	return pose
end

-- Gewicht einer Aktion (0 = unsichtbar, 1 = volle Pose)
local function aktionGewicht(a, t)
	local w = math.clamp(t / a.ein, 0, 1)
	w = w * w * (3 - 2 * w)
	if t > a.ende then
		w *= 1 - math.clamp((t - a.ende) / a.aus, 0, 1)
	end
	if a.abbruch then
		w *= 1 - math.clamp((t - a.abbruch) / 0.07, 0, 1)
	end
	return w
end

---------------------------------------------------------------------
-- OVERLAYS (laufen immer mit)
---------------------------------------------------------------------
local neigung = Vector2.zero -- geglättete Laufneigung (vor/zurück, seitlich)
local kampfHaltung = 0 -- 0..1, wie stark das Schwert kampfbereit gehalten wird
local zucken = Vector3.zero -- Treffer-Zucken (Feder): x = nach hinten, z = seitlich
local zuckenTempo = Vector3.zero

-- Wird bei einem Treffer gegen den Spieler aufgerufen (Trefferfeedback.client.luau)
-- richtung = Weltrichtung, AUS der der Treffer kam (oder nil), staerke 0..1
function Animationen.getroffen(staerke, richtung)
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	local lokal = Vector3.new(0, 0, -1) -- ohne Richtung: von vorne
	if wurzel and richtung and richtung.Magnitude > 0.01 then
		lokal = wurzel.CFrame:VectorToObjectSpace(richtung.Unit)
	end
	-- Der Körper weicht vom Treffer WEG: Treffer von vorne (-Z) = nach hinten kippen
	zuckenTempo += Vector3.new(-lokal.Z, 0, lokal.X) * (6 + staerke * 14)
end

local letzteZeit = os.clock()

RunService.PreSimulation:Connect(function()
	local echt = os.clock()
	local dt = math.min(echt - letzteZeit, 0.1)
	letzteZeit = echt

	local figur = spieler.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		table.clear(laufend)
		return
	end
	local g = gelenkeHolen()
	if not g.Root then
		return
	end

	local jetzt = Spielgefuehl.jetzt()
	local stopp = Spielgefuehl.imStopp()
	local imLevel = spieler:GetAttribute("ImLevel") == true

	-- 1) Ausgangspunkt: das, was Roblox' Animationen gerade geschrieben haben
	local ergebnis = {}
	for name, motor in g do
		ergebnis[name] = motor.Transform
	end

	-- 2) Unsere Aktionen darüber mischen (älteste zuerst)
	local aktionAktiv = 0
	for i = #laufend, 1, -1 do
		local a = laufend[i]
		local t = jetzt - a.start
		if t > a.ende + a.aus or (a.abbruch and t > a.abbruch + 0.07) then
			table.remove(laufend, i)
		end
	end
	for _, a in laufend do
		local t = jetzt - a.start
		local w = aktionGewicht(a, t)
		if w > 0 then
			aktionAktiv = math.max(aktionAktiv, w)
			for name, cf in aktionPose(a, t) do
				if ergebnis[name] then
					ergebnis[name] = ergebnis[name]:Lerp(cf, w)
				end
			end
		end
	end

	-- Während eines Hitstops bewegen sich die Overlays auch nicht weiter
	if not stopp then
		-- 3a) Laufneigung: in die Bewegungsrichtung lehnen
		local v = wurzel.CFrame:VectorToObjectSpace(wurzel.AssemblyLinearVelocity)
		local ziel = Vector2.new(math.clamp(-v.Z / 16, -1, 1), math.clamp(v.X / 16, -1, 1))
		neigung = neigung:Lerp(ziel, 1 - math.exp(-dt * 8))

		-- 3b) Kampfhaltung: im Gebiet und ohne Aktion das Schwert erhoben halten
		local zielHaltung = if imLevel then 1 else 0
		kampfHaltung += (zielHaltung - kampfHaltung) * (1 - math.exp(-dt * 4))

		-- 3c) Treffer-Feder: zieht zurück zu 0 und wird gebremst
		local kraft = -zucken * 260 - zuckenTempo * 18
		zuckenTempo += kraft * dt
		zucken += zuckenTempo * dt
	end

	local laufen = math.clamp(Vector3.new(wurzel.AssemblyLinearVelocity.X, 0, wurzel.AssemblyLinearVelocity.Z).Magnitude / 14, 0, 1)
	local frei = 1 - aktionAktiv -- wie viel die Overlays noch ausmachen dürfen

	-- Laufneigung (ganzer Körper)
	ergebnis.Root = ergebnis.Root * R(-7 * neigung.X, 0, -6 * neigung.Y)

	-- Blick mit der Kamera (nur im Gebiet mit Schulterkamera)
	if imLevel then
		local hoch = math.asin(math.clamp(kamera.CFrame.LookVector.Y, -1, 1))
		if ergebnis.Neck then
			ergebnis.Neck = ergebnis.Neck * CFrame.Angles(hoch * 0.45, 0, 0)
		end
		if ergebnis.Waist then
			ergebnis.Waist = ergebnis.Waist * CFrame.Angles(hoch * 0.25, 0, 0)
		end
	end

	-- Kampfhaltung und Atmen
	local k = kampfHaltung * frei
	if k > 0.01 then
		local atmen = math.sin(echt * 1.7) * 1.5
		local still = 1 - laufen * 0.6
		if ergebnis.RS then
			ergebnis.RS = ergebnis.RS * A(28 * k * still, 0, 8 * k)
		end
		if ergebnis.RE then
			ergebnis.RE = ergebnis.RE * R(35 * k * still, 0, 0)
		end
		if ergebnis.Waist then
			ergebnis.Waist = ergebnis.Waist * R(atmen * k - 4 * k, -6 * k * still, 0)
		end
		if ergebnis.LS then
			ergebnis.LS = ergebnis.LS * A(12 * k * still, 0, -6 * k)
		end
	end

	-- Treffer-Zucken
	if zucken.Magnitude > 0.001 and ergebnis.Waist then
		ergebnis.Waist = ergebnis.Waist * CFrame.Angles(rad(zucken.X * 3), 0, rad(zucken.Z * 3))
		if ergebnis.Neck then
			ergebnis.Neck = ergebnis.Neck * CFrame.Angles(rad(zucken.X * 2), 0, 0)
		end
	end

	-- 4) Zurückschreiben
	for name, motor in g do
		motor.Transform = ergebnis[name]
	end
end)

---------------------------------------------------------------------
-- KLEINE HELFER: Leuchtspur, Ton, Handleuchten
---------------------------------------------------------------------

-- Leuchtspur des Schwerts für "dauer" Sekunden einschalten
local spurBis = 0
function Animationen.spur(dauer, verzoegerung)
	local figur = spieler.Character
	local schwert = figur and figur:FindFirstChild("Schwert")
	local spur = schwert and schwert:FindFirstChild("Handle") and schwert.Handle:FindFirstChild("Spur")
	if not spur then
		return
	end
	task.delay(verzoegerung or 0, function()
		spur.Enabled = true
		local bis = os.clock() + dauer
		spurBis = math.max(spurBis, bis)
		task.delay(dauer, function()
			if os.clock() >= spurBis - 0.01 then
				spur.Enabled = false
			end
		end)
	end)
end

-- Ein Ton aus den eingebauten Roblox-Tönen
function Animationen.ton(id, tempo, lautstaerke, verzoegerung)
	local function spielen()
		local t = Instance.new("Sound")
		t.SoundId = id
		t.Volume = lautstaerke or 0.6
		t.PlaybackSpeed = tempo or 1
		t.Parent = SoundService
		SoundService:PlayLocalSound(t)
		Debris:AddItem(t, 3)
	end
	if verzoegerung and verzoegerung > 0 then
		task.delay(verzoegerung, spielen)
	else
		spielen()
	end
end

-- Leuchten in einer Hand beim Zaubern (Teilchen + Licht, nur auf diesem Gerät)
function Animationen.handLeuchten(handName, farbe, dauer)
	local figur = spieler.Character
	local hand = figur and figur:FindFirstChild(handName)
	if not hand then
		return
	end
	local punkt = Instance.new("Attachment")
	punkt.Position = Vector3.new(0, -0.3, 0)
	punkt.Parent = hand
	local kern = Instance.new("ParticleEmitter")
	kern.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	kern.Color = ColorSequence.new(farbe:Lerp(Color3.new(1, 1, 1), 0.5), farbe)
	kern.LightEmission = 1
	kern.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	kern.Transparency = NumberSequence.new(0.1, 1)
	kern.Lifetime = NumberRange.new(0.15, 0.3)
	kern.Speed = NumberRange.new(0.5, 2)
	kern.SpreadAngle = Vector2.new(180, 180)
	kern.Rate = 60
	kern.LockedToPart = true
	kern.Parent = punkt
	-- Funken, die zur Hand hingezogen werden (sieht aus wie "Kraft sammeln")
	local sog = Instance.new("ParticleEmitter")
	sog.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sog.Color = ColorSequence.new(farbe)
	sog.LightEmission = 1
	sog.Size = NumberSequence.new(0.25, 0)
	sog.Lifetime = NumberRange.new(0.2, 0.25)
	sog.Speed = NumberRange.new(-12, -8) -- negative Geschwindigkeit = fliegen nach innen
	sog.Shape = Enum.ParticleEmitterShape.Sphere
	sog.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sog.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	sog.SpreadAngle = Vector2.new(0, 0)
	sog.Rate = 45
	sog.Parent = punkt
	sog.Enabled = true
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = 10
	licht.Brightness = 0
	licht.Parent = punkt
	TweenService:Create(licht, TweenInfo.new(dauer * 0.6), { Brightness = 3 }):Play()
	task.delay(dauer, function()
		kern.Enabled = false
		sog.Enabled = false
		kern:Emit(12) -- kleiner Blitz beim Loslassen
		TweenService:Create(licht, TweenInfo.new(0.25), { Brightness = 0 }):Play()
	end)
	Debris:AddItem(punkt, dauer + 0.6)
end

---------------------------------------------------------------------
-- DIE ANIMATIONEN
---------------------------------------------------------------------
local TOENE = {
	hieb = "rbxasset://sounds/swordslash.wav",
	stoss = "rbxasset://sounds/swordlunge.wav",
	wusch = "rbxasset://sounds/swoosh.wav",
}

-- SCHWERTHIEB: drei verschiedene Schläge für die Combo.
-- Der Server prüft den Treffer nach 0,12 s / tempo, der Schlag muss also bis dahin "unten" sein.
function Animationen.hieb(combo, tempo)
	local a, s, n -- Zeitpunkte: ausgeholt, Schlag fertig, Nachschwung fertig
	if combo == 1 then
		-- Schräg von rechts oben nach links unten
		a, s, n = 0.07 / tempo, 0.15 / tempo, 0.27 / tempo
		aktionStarten({
			schluessel = {
				{ a, {
					RS = A(150, -25, 30), RE = R(45), RW = R(0, 0, 0),
					LS = A(35, 15, -15), LE = R(30),
					Waist = R(4, -38, 0), Root = R(0, -8, 0), Neck = R(0, 26, 0),
				}, "zoegernd" },
				{ s, {
					RS = A(25, 60, -15), RE = R(10), RW = R(0, 0, 0),
					LS = A(-25, 0, -30), LE = R(15),
					Waist = R(-14, 42, 0), Root = R(0, 12, 0), Neck = R(0, -32, 0),
				}, "schnell" },
				{ n, {
					RS = A(10, 70, -20), RE = R(15), RW = R(0, 0, 0),
					LS = A(-20, 0, -25), LE = R(20),
					Waist = R(-9, 46, 0), Root = R(0, 14, 0), Neck = R(0, -34, 0),
				}, "weich" },
			},
			halten = 0.05,
			aus = 0.2 / tempo,
		})
	elseif combo == 2 then
		-- Waagerechter Rückhandschlag von links nach rechts
		a, s, n = 0.07 / tempo, 0.15 / tempo, 0.27 / tempo
		aktionStarten({
			schluessel = {
				{ a, {
					RS = A(85, 80, 0), RE = R(70), RW = R(0, 80, 0),
					LS = A(20, 0, -35), LE = R(20),
					Waist = R(0, 42, 0), Root = R(0, 14, 0), Neck = R(0, -30, 0),
				}, "zoegernd" },
				{ s, {
					RS = A(88, -78, 0), RE = R(5), RW = R(0, 80, 0),
					LS = A(30, 20, -20), LE = R(25),
					Waist = R(-6, -46, 0), Root = R(0, -16, 0), Neck = R(0, 34, 0),
				}, "schnell" },
				{ n, {
					RS = A(78, -100, 5), RE = R(10), RW = R(0, 70, 0),
					LS = A(25, 20, -20), LE = R(25),
					Waist = R(-4, -52, 0), Root = R(0, -18, 0), Neck = R(0, 38, 0),
				}, "weich" },
			},
			halten = 0.05,
			aus = 0.2 / tempo,
		})
	else
		-- FINALE: beidhändig über den Kopf, dann mit dem ganzen Körper nach unten (Ausfallschritt)
		a, s, n = 0.1 / tempo, 0.17 / tempo, 0.34 / tempo
		aktionStarten({
			schluessel = {
				{ a, {
					RS = A(172, 0, 12), RE = R(55), LS = A(168, -10, -12), LE = R(55),
					Waist = R(16, 0, 0), Neck = R(-6, 0, 0), Root = V(0.15, 0, R(4, 0, 0)),
					RH = R(-6), RK = R(-8), LH = R(4), LK = R(-8),
				}, "zoegernd" },
				{ s, {
					RS = A(32, 8, 0), RE = R(0), LS = A(32, -12, 0), LE = R(0),
					Waist = R(-36, 0, 0), Neck = R(12, 0, 0), Root = V(-0.85, 0, R(-8, 0, 0)),
					RH = R(48), RK = R(-62), LH = R(-28), LK = R(-42),
				}, "schnell" },
				{ n, {
					RS = A(22, 8, 0), RE = R(5), LS = A(24, -12, 0), LE = R(5),
					Waist = R(-30, 0, 0), Neck = R(10, 0, 0), Root = V(-0.8, 0, R(-7, 0, 0)),
					RH = R(45), RK = R(-58), LH = R(-26), LK = R(-40),
				}, "weich" },
			},
			halten = 0.08,
			aus = 0.28 / tempo,
		})
	end
	Animationen.spur((s - a) + 0.1, a * 0.6)
	local tonHoehe = if combo == 3 then 0.72 else 0.92 + math.random() * 0.2
	Animationen.ton(TOENE.hieb, tonHoehe, if combo == 3 then 0.65 else 0.5, a * 0.5)
end

-- ZAUBER mit der linken Hand (rechts hält ja das Schwert).
-- art: "Geschoss" (nach vorne stoßen), "Lanze" (werfen), "Kegel" (beide Hände nach vorne),
--      "Wand" (aus der Hocke beide Arme hochreißen)
function Animationen.zauber(tempo, farbe, art)
	farbe = farbe or Color3.fromRGB(255, 140, 40)
	art = art or "Geschoss"
	local aufladen
	if art == "Lanze" then
		aufladen = 0.11 / tempo
		aktionStarten({
			schluessel = {
				{ aufladen, {
					LS = A(160, 0, -35), LE = R(75), RS = A(10, 0, 20), RE = R(20),
					Waist = R(10, -32, 0), Root = R(0, -10, 0), Neck = R(0, 28, 0),
				}, "zoegernd" },
				{ aufladen + 0.07 / tempo, {
					LS = A(72, -22, 0), LE = R(0), RS = A(-15, 0, 25), RE = R(15),
					Waist = R(-16, 26, 0), Root = R(0, 10, 0), Neck = R(0, -22, 0),
				}, "schnell" },
			},
			halten = 0.12,
			aus = 0.2,
		})
	elseif art == "Kegel" then
		aufladen = 0.13 / tempo
		aktionStarten({
			schluessel = {
				{ aufladen, {
					LS = A(35, 0, -60), LE = R(70), RS = A(35, 0, 60), RE = R(70),
					Waist = R(12, 0, 0), Root = V(0.1),
				}, "zoegernd" },
				{ aufladen + 0.07 / tempo, {
					LS = A(92, -22, 0), LE = R(0), RS = A(92, 22, 0), RE = R(0),
					Waist = R(-14, 0, 0), Root = V(-0.35, 0, R(-4, 0, 0)), RH = R(18), RK = R(-25), LH = R(-10), LK = R(-15),
				}, "schnell" },
			},
			halten = 0.15,
			aus = 0.22,
		})
		Animationen.handLeuchten("RightHand", farbe, aufladen + 0.05)
	elseif art == "Wand" then
		aufladen = 0.16 / tempo
		aktionStarten({
			schluessel = {
				{ aufladen, {
					LS = A(-25, 0, -25), LE = R(20), RS = A(-25, 0, 25), RE = R(20),
					Waist = R(-28, 0, 0), Root = V(-0.7, 0, R(-6, 0, 0)), RH = R(45), RK = R(-80), LH = R(45), LK = R(-80),
				}, "zoegernd" },
				{ aufladen + 0.12 / tempo, {
					LS = A(155, -10, -25), LE = R(15), RS = A(155, 10, 25), RE = R(15),
					Waist = R(12, 0, 0), Neck = R(10, 0, 0), Root = V(0.15), RH = R(0), RK = R(0), LH = R(0), LK = R(0),
				}, "schnell" },
			},
			halten = 0.12,
			aus = 0.25,
		})
		Animationen.handLeuchten("RightHand", farbe, aufladen + 0.1)
	else
		-- Geschoss: Hand an die Brust ziehen (aufladen), dann nach vorne stoßen
		aufladen = 0.09 / tempo
		aktionStarten({
			schluessel = {
				{ aufladen, {
					LS = A(30, -10, -40), LE = R(95), LW = R(0, 0, 0), RS = A(5, 0, 20), RE = R(25),
					Waist = R(4, -26, 0), Root = R(0, -8, 0), Neck = R(0, 22, 0),
				}, "zoegernd" },
				{ aufladen + 0.07 / tempo, {
					LS = A(90, -18, 0), LE = R(0), LW = R(-20, 0, 0), RS = A(-15, 0, 22), RE = R(15),
					Waist = R(-7, 22, 0), Root = R(0, 8, 0), Neck = R(0, -16, 0),
				}, "federnd" },
			},
			halten = 0.12,
			aus = 0.2,
		})
	end
	Animationen.handLeuchten("LeftHand", farbe, aufladen + 0.05)
	Animationen.ton(TOENE.wusch, 0.65 + math.random() * 0.1, 0.5, aufladen * 0.7)
end

-- WIRBEL: mit ausgestrecktem Schwert einmal blitzschnell im Kreis drehen
function Animationen.wirbel()
	local dauer = 0.4
	aktionStarten({
		schluessel = {
			{ 0.06, {
				RS = A(10, 0, 88), RE = R(5), LS = A(15, 0, -55), LE = R(20),
				Waist = R(-10, 25, 0), Root = V(-0.5), RH = R(30), RK = R(-45), LH = R(30), LK = R(-45),
			}, "zoegernd" },
			{ dauer, {
				RS = A(10, 0, 85), RE = R(5), LS = A(15, 0, -55), LE = R(20),
				Waist = R(-10, 0, 0), Root = V(-0.45), RH = R(28), RK = R(-42), LH = R(28), LK = R(-42),
			}, "linear" },
		},
		extraMaske = { "Root" },
		zusatzDauer = dauer,
		zusatz = function(t)
			local k = math.clamp(t / dauer, 0, 1)
			k = 1 - (1 - k) ^ 2 -- schnell los, am Ende etwas langsamer
			return { Root = CFrame.Angles(0, -k * math.pi * 2, 0) }
		end,
		halten = 0.02,
		aus = 0.18,
	})
	Animationen.spur(0.45, 0.03)
	Animationen.ton(TOENE.stoss, 0.8, 0.6)
	Animationen.ton(TOENE.wusch, 1.1, 0.4, 0.12)
end

-- ERDSTOSS: in die Hocke, hochspringen, beidhändig in den Boden rammen.
-- aushol = Zeit bis zum Einschlag (wie beim Server)
function Animationen.stoss(tempo, aushol)
	aushol = (aushol or 0.4) / tempo
	local hocke, sprung = aushol * 0.3, aushol * 0.85
	aktionStarten({
		schluessel = {
			{ hocke, {
				RS = A(-30, 0, 30), RE = R(30), LS = A(-30, 0, -30), LE = R(30),
				Waist = R(-20, 0, 0), Root = V(-0.9, 0, R(-6, 0, 0)), RH = R(55), RK = R(-90), LH = R(55), LK = R(-90),
			}, "zoegernd" },
			{ sprung, {
				RS = A(175, 0, 8), RE = R(45), LS = A(175, 0, -8), LE = R(45),
				Waist = R(18, 0, 0), Neck = R(-8, 0, 0), Root = V(1.3, 0, R(6, 0, 0)), RH = R(35), RK = R(-60), LH = R(20), LK = R(-70),
			}, "schnell" },
			{ aushol, {
				RS = A(20, 6, 0), RE = R(0), LS = A(20, -6, 0), LE = R(0),
				Waist = R(-42, 0, 0), Neck = R(15, 0, 0), Root = V(-1.25, 0, R(-10, 0, 0)), RH = R(60), RK = R(-95), LH = R(-15), LK = R(-60),
			}, "schnell" },
			{ aushol + 0.25 / tempo, {
				RS = A(18, 6, 0), RE = R(5), LS = A(18, -6, 0), LE = R(5),
				Waist = R(-36, 0, 0), Neck = R(12, 0, 0), Root = V(-1.15, 0, R(-9, 0, 0)), RH = R(56), RK = R(-90), LH = R(-14), LK = R(-58),
			}, "weich" },
		},
		halten = 0.05,
		aus = 0.3,
	})
	Animationen.spur(aushol - hocke + 0.1, hocke)
	Animationen.ton(TOENE.wusch, 0.8, 0.45, hocke)
	Animationen.ton(TOENE.stoss, 0.5, 0.8, aushol)
end

-- SPRINT: tief geduckt nach vorne schießen, Schwert hinten, am Ende zustechen
function Animationen.sprint()
	aktionStarten({
		schluessel = {
			{ 0.05, {
				RS = A(-45, 0, 35), RE = R(20), LS = A(55, 0, -20), LE = R(35),
				Waist = R(-32, 0, 0), Root = V(-0.5, 0, R(-14, 0, 0)), Neck = R(22, 0, 0),
			}, "zoegernd" },
			{ 0.22, {
				RS = A(-40, 0, 38), RE = R(20), LS = A(50, 0, -20), LE = R(35),
				Waist = R(-30, 0, 0), Root = V(-0.5, 0, R(-13, 0, 0)), Neck = R(20, 0, 0),
			}, "linear" },
			{ 0.29, {
				RS = A(88, 8, 0), RE = R(0), LS = A(-25, 0, -30), LE = R(10),
				Waist = R(-14, 28, 0), Root = V(-0.3, 0, R(-6, 14, 0)), Neck = R(5, -20, 0),
			}, "schnell" },
		},
		halten = 0.08,
		aus = 0.2,
	})
	Animationen.spur(0.35)
	Animationen.ton(TOENE.wusch, 1.3, 0.5)
	Animationen.ton(TOENE.stoss, 1.1, 0.4, 0.24)
end

-- KRIEGSRUF: zusammenziehen, dann Arme hoch, Brust raus, Kopf in den Nacken
function Animationen.ruf()
	aktionStarten({
		schluessel = {
			{ 0.12, {
				RS = A(-30, 0, 30), RE = R(60), LS = A(-30, 0, -30), LE = R(60),
				Waist = R(-22, 0, 0), Neck = R(12, 0, 0), Root = V(-0.4),
			}, "zoegernd" },
			{ 0.24, {
				RS = A(150, 0, 45), RE = R(10), LS = A(150, 0, -45), LE = R(10),
				Waist = R(20, 0, 0), Neck = R(-25, 0, 0), Root = V(0.1),
			}, "federnd" },
			{ 0.6, {
				RS = A(145, 0, 48), RE = R(15), LS = A(145, 0, -48), LE = R(15),
				Waist = R(18, 0, 0), Neck = R(-22, 0, 0), Root = V(0.05),
			}, "linear" },
		},
		extraMaske = { "Waist" },
		zusatzDauer = 0.6,
		zusatz = function(t)
			-- Zittern vor Kraft, solange gebrüllt wird
			if t > 0.24 and t < 0.6 then
				return { Waist = R(math.noise(t * 30, 1) * 3, 0, math.noise(t * 30, 2) * 3) }
			end
			return {}
		end,
		halten = 0.05,
		aus = 0.3,
	})
	Animationen.ton(TOENE.stoss, 0.4, 0.8, 0.2)
end

-- AUSWEICHROLLE: zusammenrollen und einen Purzelbaum in Rollrichtung schlagen.
-- richtung = Richtung relativ zur Figur (flach)
function Animationen.rolle(dauer, richtung)
	richtung = if richtung and richtung.Magnitude > 0.1 then richtung.Unit else Vector3.new(0, 0, -1)
	local achse = Vector3.new(0, 1, 0):Cross(richtung) -- Drehachse steht quer zur Rollrichtung
	aktionStarten({
		schluessel = {
			{ 0.06, {
				RS = A(70, 0, 10), RE = R(110), LS = A(70, 0, -10), LE = R(110),
				Waist = R(-35, 0, 0), Neck = R(30, 0, 0), RH = R(100), RK = R(-120), LH = R(100), LK = R(-120),
			}, "schnell" },
			{ dauer * 0.8, {
				RS = A(60, 0, 10), RE = R(100), LS = A(60, 0, -10), LE = R(100),
				Waist = R(-30, 0, 0), Neck = R(25, 0, 0), RH = R(90), RK = R(-110), LH = R(90), LK = R(-110),
			}, "linear" },
		},
		extraMaske = { "Root" },
		zusatzDauer = dauer,
		zusatz = function(t)
			local k = math.clamp(t / dauer, 0, 1)
			local dreh = EASING.weich(k) * math.pi * 2
			return { Root = CFrame.new(0, -math.sin(k * math.pi) * 1.3, 0) * CFrame.fromAxisAngle(achse, dreh) }
		end,
		halten = 0,
		aus = 0.14,
	})
	Animationen.ton(TOENE.wusch, 1.2, 0.5)
end

-- TRINKEN: Fläschchen in die linke Hand, zum Mund führen, Kopf in den Nacken
function Animationen.trinken(art)
	local figur = spieler.Character
	local hand = figur and figur:FindFirstChild("LeftHand")
	if hand then
		local farbe = if art == "Mana" then Color3.fromRGB(60, 110, 255) else Color3.fromRGB(220, 30, 40)
		local flasche = Instance.new("Part")
		flasche.Name = "Trankflasche"
		flasche.Shape = Enum.PartType.Ball
		flasche.Size = Vector3.new(0.55, 0.55, 0.55)
		flasche.Material = Enum.Material.Glass
		flasche.Transparency = 0.35
		flasche.Color = Color3.fromRGB(200, 220, 230)
		flasche.CanCollide = false
		flasche.CanQuery = false
		flasche.CanTouch = false
		flasche.Massless = true
		local inhalt = flasche:Clone()
		inhalt.Size = Vector3.new(0.4, 0.4, 0.4)
		inhalt.Material = Enum.Material.Neon
		inhalt.Transparency = 0.1
		inhalt.Color = farbe
		local hals = flasche:Clone()
		hals.Shape = Enum.PartType.Cylinder
		hals.Size = Vector3.new(0.3, 0.18, 0.18)
		hals.Color = Color3.fromRGB(110, 80, 50)
		hals.Material = Enum.Material.Wood
		hals.Transparency = 0
		local function kleben(teil, versatz)
			local naht = Instance.new("Weld")
			naht.Part0 = hand
			naht.Part1 = teil
			naht.C0 = versatz
			naht.Parent = teil
			teil.Parent = figur
		end
		kleben(flasche, CFrame.new(0, -0.35, -0.15))
		kleben(inhalt, CFrame.new(0, -0.35, -0.15))
		kleben(hals, CFrame.new(0, -0.7, -0.15) * CFrame.Angles(0, 0, math.rad(90)))
		local licht = Instance.new("PointLight")
		licht.Color = farbe
		licht.Range = 6
		licht.Brightness = 1.2
		licht.Parent = inhalt
		Debris:AddItem(flasche, 0.75)
		Debris:AddItem(inhalt, 0.75)
		Debris:AddItem(hals, 0.75)
	end
	aktionStarten({
		schluessel = {
			{ 0.16, { LS = A(70, -38, 0), LE = R(125), LW = R(0, 0, 0), Neck = R(0, 0, 0) }, "weich" },
			{ 0.32, { LS = A(100, -40, 0), LE = R(120), LW = R(30, 0, 0), Neck = R(-28, 0, 0), Waist = R(8, 0, 0) }, "weich" },
			{ 0.6, { LS = A(104, -40, 0), LE = R(118), LW = R(35, 0, 0), Neck = R(-30, 0, 0), Waist = R(9, 0, 0) }, "linear" },
		},
		halten = 0.02,
		aus = 0.2,
	})
	Animationen.ton("rbxasset://sounds/swoosh.wav", 0.5, 0.25, 0.3)
end

-- Passende Animation für einen Skill.
-- w = Skill-Werte (Typ, Elemente, Aushol …), combo = Nummer des Schlags, tempo = Angriffs-/Zaubertempo
local ELEMENT_FARBE = {
	Glut = Color3.fromRGB(255, 138, 43),
	Frost = Color3.fromRGB(127, 227, 240),
	Sturm = Color3.fromRGB(191, 227, 255),
	Koerper = Color3.fromRGB(230, 220, 200),
}
function Animationen.fuerSkill(w, combo, tempo)
	local typ = if type(w) == "table" then w.Typ else w
	local element = if type(w) == "table" and w.Elemente then next(w.Elemente) else nil
	local farbe = ELEMENT_FARBE[element or "Glut"] or ELEMENT_FARBE.Glut
	if typ == "Hieb" then
		Animationen.hieb(combo, tempo)
	elseif typ == "Wirbel" then
		Animationen.wirbel()
	elseif typ == "Stoss" then
		Animationen.stoss(tempo, if type(w) == "table" then w.Aushol else nil)
	elseif typ == "Sprint" then
		Animationen.sprint()
	elseif typ == "Ruf" then
		Animationen.ruf()
	else
		Animationen.zauber(tempo, farbe, typ)
	end
	-- Leuchtende Schwertbögen sofort auf diesem Gerät (andere Spieler bekommen sie vom Server)
	if typ == "Hieb" or typ == "Wirbel" or typ == "Stoss" or typ == "Sprint" then
		local ok, fehler = pcall(SchwertVfx.schwung, spieler.Character, typ, combo, tempo, if type(w) == "table" then w else nil)
		if not ok then
			warn("Schwert-Effekt ging schief: " .. tostring(fehler))
		end
	end
end

return Animationen
