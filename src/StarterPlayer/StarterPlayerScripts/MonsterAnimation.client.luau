-- MonsterAnimation.client.luau
-- Bewegt die Monster auf dem Gerät des Spielers, damit sie lebendig und bedrohlich wirken:
--   * Erscheinen: kriechen aus dem Boden (mit Staub), blenden sich dabei ein
--   * Gehen: Beine schreiten, Arme schwingen gegengleich, der Rumpf wippt und beugt sich nach vorne
--   * Stehen: geduckte Lauerhaltung, Atmen, Kopf schaut sich um (je nach Rolle anders)
--   * Angriff: erst deutliches AUSHOLEN (roter Umriss = "Achtung, gleich kommt was!"),
--     dann ein schneller Schlag mit dem ganzen Körper. Je nach Art: Schlag, Stampfer, Wurf, Ruf, Sprung.
--     Wer das Ausholen sieht, kann rechtzeitig wegrollen.
--   * Treffer: blitzen kurz weiß auf und ZUCKEN vom Treffer weg (Feder, die zurückschwingt)
--   * Zustände: Brennt (Flammen), Unterkühlt (bläulich), Eingefroren (Eis, steif),
--     Geschockt (Funken), Betäubt (Sterne über dem Kopf), Erschöpft (Boss leuchtet golden)
--   * Sterben je nach Element:
--       Körper  = fällt als schlaffe Leiche ("Ragdoll") vom Treffer weg um und bleibt kurz liegen
--       Glut    = verkohlt, glüht und zerfällt zu Asche
--       Frost   = gefriert und zerspringt in Eissplitter
--       Sturm   = Blitz, die Leiche raucht
--       sehr viel Schaden = zerplatzt in Stücke
--
-- So funktioniert es: Jedes Monster hat Gelenke (Motor6D) für Rumpf, Kopf, Arme und Beine.
-- Wir verändern jedes Bild deren "Transform" (eine zusätzliche Drehung/Verschiebung).
-- Das passiert nur hier auf dem Gerät, deshalb ist es ganz flüssig.
-- Die Uhr kommt aus Spielgefuehl: Bei einem Hitstop frieren auch die Monster kurz ein.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Spielgefuehl = require(script.Parent:WaitForChild("Spielgefuehl"))

local spieler = Players.LocalPlayer
local rad = math.rad

local monster = {} -- monster[model] = { Daten für die Animation }

-- Ordner für Effekte, die nur dieser Spieler sieht (Splitter, Asche, Leichen …)
local lokal = Instance.new("Folder")
lokal.Name = "LokaleEffekte"
lokal.Parent = workspace

local function R(x, y, z)
	return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0))
end

-- Kurze Wolke an einem Teil
local function wolke(teil, farbe, anzahl, textur, groesse)
	local w = Instance.new("ParticleEmitter")
	w.Texture = textur or "rbxasset://textures/particles/smoke_main.dds"
	w.Color = ColorSequence.new(farbe)
	w.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, groesse or 1), NumberSequenceKeypoint.new(1, (groesse or 1) * 4) })
	w.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	w.Lifetime = NumberRange.new(0.6, 1.2)
	w.Speed = NumberRange.new(2, 6)
	w.SpreadAngle = Vector2.new(180, 180)
	w.Rotation = NumberRange.new(0, 360)
	w.Rate = 0 -- nicht dauernd, nur einmal ausstoßen
	w.Parent = teil
	w:Emit(anzahl)
	Debris:AddItem(w, 2.5)
end

-- Splitter / Stücke, die auseinanderfliegen (nur auf diesem Gerät)
local function splitter(mitte, farbe, anzahl, material, groesse)
	for _ = 1, anzahl do
		local s = Instance.new("Part")
		s.Size = Vector3.new(math.random() + 0.3, math.random() + 0.3, math.random() + 0.3) * (groesse or 1)
		s.CFrame = CFrame.new(mitte + Vector3.new(math.random() - 0.5, math.random() * 2, math.random() - 0.5) * 2)
			* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		s.Color = farbe
		s.Material = material or Enum.Material.SmoothPlastic
		s.CanCollide = true
		s.CanQuery = false
		s.CanTouch = false
		s.CollisionGroup = "Monster" -- fliegen nicht gegen Spieler, die gerade rollen
		s.Parent = lokal
		s.AssemblyLinearVelocity = Vector3.new(math.random() - 0.5, 0.8 + math.random(), math.random() - 0.5) * 30
		s.AssemblyAngularVelocity = Vector3.new(math.random(), math.random(), math.random()) * 10
		TweenService:Create(s, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.6), { Transparency = 1 }):Play()
		Debris:AddItem(s, 2)
	end
end

-- Kleine Sterne über dem Kopf (Betäubt)
local function sterneBauen(kopf)
	local schild = Instance.new("BillboardGui")
	schild.Name = "Sterne"
	schild.Size = UDim2.fromOffset(60, 24)
	schild.StudsOffset = Vector3.new(0, 2, 0)
	schild.AlwaysOnTop = false
	schild.Enabled = false
	schild.Parent = kopf
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "✦  ✦  ✦"
	text.TextColor3 = Color3.fromRGB(255, 225, 90)
	text.TextScaled = true
	text.Font = Enum.Font.Merriweather
	text.Parent = schild
	return schild, text
end

---------------------------------------------------------------------
-- LEICHEN ("Ragdoll"): eine Kopie des Monsters, deren Gelenke zu lockeren Kugelgelenken werden.
-- Die Physik lässt sie dann von selbst umfallen. Nur auf diesem Gerät, höchstens 10 gleichzeitig.
---------------------------------------------------------------------
local leichen = {}

local function leicheBauen(model, weg, art)
	if not Einstellungen.Leichen then
		return nil
	end
	local ok, kopie = pcall(function()
		return model:Clone()
	end)
	if not ok or not kopie then
		return nil
	end
	kopie:RemoveTag("Monster") -- sonst hielte dieses Skript die Leiche für ein neues Monster
	kopie.Name = "Leiche"
	for _, ding in kopie:GetDescendants() do
		if ding:IsA("Humanoid") or ding:IsA("BillboardGui") or ding:IsA("Highlight") or ding:IsA("Fire")
			or ding:IsA("ParticleEmitter") or ding:IsA("Light") or ding:IsA("Sound") or ding:IsA("Sparkles") then
			ding:Destroy()
		end
	end
	local wurzel = kopie:FindFirstChild("HumanoidRootPart")
	local rumpf = kopie:FindFirstChild("Rumpf")
	if not wurzel then
		kopie:Destroy()
		return nil
	end
	-- Gelenke ersetzen: Motor6D (fest angetrieben) → Kugelgelenk (locker, mit Grenzen)
	for _, motor in kopie:GetDescendants() do
		if motor:IsA("Motor6D") and motor.Part0 and motor.Part1 then
			if motor.Name == "RumpfGelenk" then
				local fest = Instance.new("WeldConstraint")
				fest.Part0 = motor.Part0
				fest.Part1 = motor.Part1
				fest.Parent = motor.Part1
			else
				local a0 = Instance.new("Attachment")
				a0.CFrame = motor.C0
				a0.Parent = motor.Part0
				local a1 = Instance.new("Attachment")
				a1.CFrame = motor.C1
				a1.Parent = motor.Part1
				local kugel = Instance.new("BallSocketConstraint")
				kugel.Attachment0 = a0
				kugel.Attachment1 = a1
				kugel.LimitsEnabled = true
				kugel.UpperAngle = 55
				kugel.TwistLimitsEnabled = true
				kugel.TwistLowerAngle = -25
				kugel.TwistUpperAngle = 25
				kugel.Parent = motor.Part1
			end
			motor:Destroy()
		end
	end
	for _, teil in kopie:GetDescendants() do
		if teil:IsA("BasePart") then
			teil.Anchored = false
			teil.LocalTransparencyModifier = 0
			teil.CanQuery = false
			teil.CanTouch = false
			teil.CollisionGroup = "Monster"
			-- Nur die großen Körperteile stoßen an (der unsichtbare Kasten und Kleinkram nicht)
			local gross = teil.Name == "Rumpf" or teil.Name == "Head" or teil.Name == "ArmL" or teil.Name == "ArmR"
				or teil.Name == "LegL" or teil.Name == "LegR"
			teil.CanCollide = gross
			if teil == wurzel then
				teil.Transparency = 1
				teil.CanCollide = false
			end
			if art == "verkohlt" and teil ~= wurzel and teil.Material ~= Enum.Material.Neon then
				TweenService:Create(teil, TweenInfo.new(0.6), { Color = Color3.fromRGB(28, 22, 20) }):Play()
				teil.Material = Enum.Material.Basalt
			elseif teil.Material == Enum.Material.Neon and (teil.Name == "Auge" or teil.Name == "Kugel" or teil.Name == "StabKristall") then
				-- Augen erlöschen
				TweenService:Create(teil, TweenInfo.new(0.5), { Color = Color3.fromRGB(30, 25, 25) }):Play()
				teil.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	kopie.Parent = lokal
	-- Schubs vom Treffer weg und nach hinten kippen
	local schubs = weg * 16 + Vector3.new(0, 9, 0)
	for _, teil in kopie:GetDescendants() do
		if teil:IsA("BasePart") then
			teil.AssemblyLinearVelocity = schubs + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 4
		end
	end
	if rumpf then
		local achse = Vector3.yAxis:Cross(weg)
		rumpf.AssemblyAngularVelocity = achse * 7 + Vector3.new(0, (math.random() - 0.5) * 4, 0)
	end
	table.insert(leichen, kopie)
	if #leichen > 10 then
		local alt = table.remove(leichen, 1)
		if alt.Parent then
			alt:Destroy()
		end
	end
	return kopie
end

-- Leiche nach einer Weile im Boden versinken lassen
local function leicheVerschwinden(kopie, nach)
	task.delay(nach, function()
		if not kopie.Parent then
			return
		end
		for _, teil in kopie:GetDescendants() do
			if teil:IsA("BasePart") then
				teil.Anchored = true
				teil.CanCollide = false
				TweenService:Create(teil, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = teil.CFrame - Vector3.new(0, 2.5, 0),
					Transparency = 1,
				}):Play()
			end
		end
		Debris:AddItem(kopie, 1.6)
	end)
end

-- Verkohlte Leiche zerfällt nach kurzer Zeit zu Asche
local function zuAscheZerfallen(kopie, nach)
	task.delay(nach, function()
		if not kopie.Parent then
			return
		end
		local mitte = kopie:GetPivot().Position
		local anker = Instance.new("Part")
		anker.Anchored = true
		anker.CanCollide = false
		anker.CanQuery = false
		anker.Transparency = 1
		anker.Size = Vector3.new(3, 1, 3)
		anker.Position = mitte
		anker.Parent = lokal
		Debris:AddItem(anker, 3)
		wolke(anker, Color3.fromRGB(60, 55, 50), 25, nil, 1.5)
		local glut = Instance.new("ParticleEmitter")
		glut.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glut.Color = ColorSequence.new(Color3.fromRGB(255, 140, 40))
		glut.LightEmission = 1
		glut.Size = NumberSequence.new(0.3, 0)
		glut.Lifetime = NumberRange.new(0.8, 1.6)
		glut.Speed = NumberRange.new(1, 3)
		glut.Acceleration = Vector3.new(0, 5, 0)
		glut.SpreadAngle = Vector2.new(180, 180)
		glut.Shape = Enum.ParticleEmitterShape.Box
		glut.Rate = 0
		glut.Parent = anker
		glut:Emit(40)
		for _, teil in kopie:GetDescendants() do
			if teil:IsA("BasePart") then
				teil.Anchored = true
				TweenService:Create(teil, TweenInfo.new(0.5), { Transparency = 1, Size = teil.Size * 0.6 }):Play()
			end
		end
		Debris:AddItem(kopie, 0.6)
	end)
end

---------------------------------------------------------------------
-- MONSTER AUFNEHMEN
---------------------------------------------------------------------
local function hinzufuegen(model)
	local wurzel = model:WaitForChild("HumanoidRootPart", 5)
	local humanoid = model:WaitForChild("Humanoid", 5)
	if not wurzel or not humanoid then
		return
	end
	local kopfTeil = model:FindFirstChild("Kopf") or model:FindFirstChild("Head") or wurzel
	local jetzt = Spielgefuehl.jetzt()
	local daten = {
		wurzel = wurzel,
		humanoid = humanoid,
		rumpf = wurzel:WaitForChild("RumpfGelenk", 2),
		kopf = wurzel:WaitForChild("HeadGelenk", 5),
		armL = wurzel:WaitForChild("ArmLGelenk", 5),
		armR = wurzel:WaitForChild("ArmRGelenk", 5),
		beinL = wurzel:FindFirstChild("LegLGelenk"),
		beinR = wurzel:FindFirstChild("LegRGelenk"),
		groesse = wurzel.Size.Y / 4,
		rolle = model:GetAttribute("Rolle") or "Stuermer",
		boss = model:GetAttribute("Boss") == true,
		start = jetzt,
		versatz = math.random() * 10, -- damit nicht alle Monster im Gleichtakt wackeln
		schrittPhase = math.random() * 6,
		angriff = -100,
		angriffArt = "Schlag",
		angriffDauer = Einstellungen.MonsterAusholZeit,
		blitz = -100,
		tot = nil,
		teile = {},
		zucken = Vector3.zero, -- Treffer-Feder (x = nach hinten, z = seitlich)
		zuckenTempo = Vector3.zero,
		blick = 0,
	}
	for _, teil in model:GetDescendants() do
		if teil:IsA("BasePart") then
			table.insert(daten.teile, teil)
			teil.LocalTransparencyModifier = 1 -- erst unsichtbar, dann einblenden
		end
	end
	monster[model] = daten
	-- Staub, wo es aus dem Boden kriecht
	wolke(wurzel, Color3.fromRGB(55, 45, 40), 20, nil, 1.5)

	-- EIN Umriss pro Monster für alles (Elite-Farbe, Treffer-Blitz, Zustände).
	-- Roblox erlaubt nur wenige Umrisse gleichzeitig, deshalb teilen sich alle Effekte einen.
	local umriss = Instance.new("Highlight")
	umriss.Name = "Umriss"
	umriss.Enabled = false
	umriss.DepthMode = Enum.HighlightDepthMode.Occluded
	umriss.Parent = model
	daten.umriss = umriss
	local elite = model:GetAttribute("Elite")
	daten.eliteFarbe = if model:GetAttribute("Boss") then Color3.fromRGB(255, 130, 40)
		elseif elite == 3 then Color3.fromRGB(255, 220, 80)
		elseif elite == 2 then Color3.fromRGB(110, 150, 255)
		else nil

	-- Zustands-Effekte (anfangs aus)
	local feuer = Instance.new("Fire")
	feuer.Size = 4
	feuer.Heat = 6
	feuer.Color = Color3.fromRGB(255, 120, 30)
	feuer.SecondaryColor = Color3.fromRGB(120, 30, 10)
	feuer.Enabled = false
	feuer.Parent = wurzel
	daten.feuer = feuer
	local funken = Instance.new("ParticleEmitter")
	funken.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	funken.Color = ColorSequence.new(Color3.fromRGB(200, 230, 255))
	funken.LightEmission = 1
	funken.Size = NumberSequence.new(0.6, 0)
	funken.Lifetime = NumberRange.new(0.15, 0.3)
	funken.Speed = NumberRange.new(4, 8)
	funken.SpreadAngle = Vector2.new(180, 180)
	funken.Rate = 25
	funken.Enabled = false
	funken.Parent = wurzel
	daten.funken = funken
	daten.sterne, daten.sterneText = sterneBauen(kopfTeil)

	-- Angriff: Der Server schreibt den Zeitpunkt ins Attribut "Angriff" (Beginn des Ausholen),
	-- dazu Art und Dauer (MonsterBauer.angriffZeigen)
	model:GetAttributeChangedSignal("Angriff"):Connect(function()
		daten.angriff = Spielgefuehl.jetzt()
		daten.angriffArt = model:GetAttribute("AngriffArt") or "Schlag"
		daten.angriffDauer = model:GetAttribute("AngriffDauer") or Einstellungen.MonsterAusholZeit
	end)

	-- Treffer und Tod erkennen wir an den Lebenspunkten
	local letzteLeben = humanoid.Health
	humanoid.HealthChanged:Connect(function(leben)
		local verlust = letzteLeben - leben
		-- Von wo kam der Treffer? Meistens vom eigenen Spieler (der steht am nächsten).
		local weg = Vector3.new(0, 0, 0)
		local meine = spieler.Character and spieler.Character:FindFirstChild("HumanoidRootPart")
		if meine then
			local d = wurzel.Position - meine.Position
			d = Vector3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.1 then
				weg = d.Unit
			end
		end
		if verlust > 0 then
			daten.blitz = os.clock()
			-- ZUCKEN: Stoß in die Feder, vom Treffer weg (in Monster-Richtung umgerechnet)
			local anteil = math.clamp(verlust / math.max(1, humanoid.MaxHealth), 0, 1)
			local lokalWeg = wurzel.CFrame:VectorToObjectSpace(if weg.Magnitude > 0 then weg else -wurzel.CFrame.LookVector)
			local kraft = (if daten.boss then 4 else 10) + anteil * 60
			daten.zuckenTempo += Vector3.new(lokalWeg.Z, 0, -lokalWeg.X) * kraft
		end
		if leben <= 0 and not daten.tot then
			daten.tot = Spielgefuehl.jetzt()
			daten.todArt = model:GetAttribute("TodElement") or "Koerper"
			if daten.todArt == "Eis" then
				daten.todArt = "Frost"
			end
			if (model:GetAttribute("Ueberschuss") or 0) > 0.6 then
				daten.todArt = "Zerplatzt"
			end
			local mitte = wurzel.Position
			local farbe = model:FindFirstChild("Rumpf") and model.Rumpf.Color or wurzel.Color
			feuer.Enabled = false
			funken.Enabled = false
			daten.sterne.Enabled = false
			if weg.Magnitude < 0.1 then
				weg = -wurzel.CFrame.LookVector
			end
			if daten.todArt == "Zerplatzt" then
				splitter(mitte, farbe, 14, Enum.Material.SmoothPlastic, 0.9)
				wolke(wurzel, Color3.fromRGB(90, 10, 10), 20)
			elseif daten.todArt == "Frost" then
				task.delay(0.45, function()
					splitter(mitte, Color3.fromRGB(190, 240, 255), 16, Enum.Material.Ice, 0.7)
					wolke(wurzel, Color3.fromRGB(220, 250, 255), 15)
				end)
			elseif daten.todArt == "Glut" then
				local kopie = leicheBauen(model, weg, "verkohlt")
				local glut = Instance.new("ParticleEmitter")
				glut.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				glut.Color = ColorSequence.new(Color3.fromRGB(255, 140, 40))
				glut.LightEmission = 1
				glut.Size = NumberSequence.new(0.4, 0)
				glut.Lifetime = NumberRange.new(0.6, 1.2)
				glut.Speed = NumberRange.new(1, 4)
				glut.Acceleration = Vector3.new(0, 6, 0)
				glut.SpreadAngle = Vector2.new(180, 180)
				glut.Rate = if kopie then 25 else 0
				local traeger = (kopie and kopie:FindFirstChild("Rumpf")) or wurzel
				glut.Parent = traeger
				glut:Emit(30)
				if kopie then
					zuAscheZerfallen(kopie, 1.6)
				else
					wolke(wurzel, Color3.fromRGB(40, 30, 25), 35)
				end
			elseif daten.todArt == "Sturm" then
				local licht = Instance.new("PointLight")
				licht.Color = Color3.fromRGB(190, 220, 255)
				licht.Range = 20
				licht.Brightness = 6
				licht.Parent = wurzel
				TweenService:Create(licht, TweenInfo.new(0.4), { Brightness = 0 }):Play()
				funken.Rate = 0
				funken:Emit(40)
				local kopie = leicheBauen(model, weg, "verkohlt")
				if kopie then
					-- raucht noch ein wenig
					local rauch = Instance.new("ParticleEmitter")
					rauch.Texture = "rbxasset://textures/particles/smoke_main.dds"
					rauch.Color = ColorSequence.new(Color3.fromRGB(70, 70, 75))
					rauch.Transparency = NumberSequence.new(0.6, 1)
					rauch.Size = NumberSequence.new(1, 3)
					rauch.Lifetime = NumberRange.new(1, 2)
					rauch.Speed = NumberRange.new(1, 2)
					rauch.Rate = 6
					rauch.Parent = kopie:FindFirstChild("Rumpf") or kopie.PrimaryPart
					leicheVerschwinden(kopie, Einstellungen.LeichenDauer or 6)
				end
			else
				local kopie = leicheBauen(model, weg)
				if kopie then
					leicheVerschwinden(kopie, Einstellungen.LeichenDauer or 6)
				else
					wolke(wurzel, Color3.fromRGB(20, 15, 20), 40)
				end
			end
		end
		letzteLeben = leben
	end)
end

CollectionService:GetInstanceAddedSignal("Monster"):Connect(hinzufuegen)
CollectionService:GetInstanceRemovedSignal("Monster"):Connect(function(model)
	monster[model] = nil
end)
for _, model in CollectionService:GetTagged("Monster") do
	task.spawn(hinzufuegen, model)
end

-- Ist ein Zustand (Attribut = Endzeit auf der Server-Uhr) gerade aktiv?
local function aktiv(model, name, jetzt)
	return (model:GetAttribute(name) or 0) > jetzt
end

---------------------------------------------------------------------
-- ANGRIFFS-POSEN
-- a = Sekunden seit Beginn des Ausholens, D = Dauer des Ausholens (bis zum Treffer).
-- Gibt eine Tabelle mit Posen zurück und ob gerade ausgeholt wird (für den roten Umriss).
---------------------------------------------------------------------
local SCHLAG_ZEIT = 0.18 -- so schnell kommt der Schlag nach dem Ausholen
local ERHOLUNG = 0.4 -- danach zurück in die normale Haltung

local function angriffsPose(art, a, D)
	local p = {}
	local holtAus = a < D
	-- k: wie weit das Ausholen ist (langsam), s: wie weit der Schlag ist (schnell), e: Erholung
	local k = math.clamp(a / D, 0, 1)
	k = math.sin(k * math.pi / 2) -- langsam ins Ausholen hinein, oben "hängen" (Spannung!)
	local s = math.clamp((a - D) / SCHLAG_ZEIT, 0, 1)
	s = 1 - (1 - s) ^ 3
	local e = math.clamp((a - D - SCHLAG_ZEIT) / ERHOLUNG, 0, 1)
	e = e * e * (3 - 2 * e)
	local function mix(ausgeholt, geschlagen)
		-- erst zur ausgeholten Pose, dann zur Schlag-Pose, dann (über das Gewicht) zurück
		return CFrame.identity:Lerp(ausgeholt, k):Lerp(geschlagen, s)
	end
	if art == "Wurf" then
		p.armR = mix(R(-70, 0, 20), R(120, 0, -10))
		p.armL = mix(R(40, 0, -20), R(-20, 0, -15))
		p.rumpf = mix(R(8, -35, 0), R(-14, 28, 0))
		p.kopf = mix(R(-5, 25, 0), R(5, -20, 0))
	elseif art == "Ruf" then
		p.armR = mix(R(165, 0, 25), R(170, 0, 45))
		p.armL = mix(R(165, 0, -25), R(170, 0, -45))
		p.rumpf = mix(R(16, 0, 0), R(22, 0, 0))
		p.kopf = mix(R(-25, 0, 0), R(-35, 0, 0))
	elseif art == "Stampfer" or art == "Sprung" then
		p.armR = mix(R(170, 0, 15), R(-10, 0, 25))
		p.armL = mix(R(170, 0, -15), R(-10, 0, -25))
		p.rumpf = mix(CFrame.new(0, -0.4, 0) * R(18, 0, 0), CFrame.new(0, -0.9, 0) * R(-32, 0, 0))
		p.kopf = mix(R(-15, 0, 0), R(20, 0, 0))
		p.beinL = mix(R(-15, 0, -8), R(25, 0, -15))
		p.beinR = mix(R(-15, 0, 8), R(-25, 0, 15))
	else -- "Schlag": mit beiden Klauen von oben schräg nach unten
		p.armR = mix(R(165, 0, 30), R(10, 0, -25))
		p.armL = mix(R(150, 0, -20), R(25, 0, 25))
		p.rumpf = mix(R(14, -22, 0), R(-30, 18, 0))
		p.kopf = mix(R(-12, 15, 0), R(18, -10, 0))
		p.beinL = mix(R(-10, 0, 0), R(-25, 0, 0))
		p.beinR = mix(R(10, 0, 0), R(30, 0, 0))
	end
	return p, holtAus, 1 - e
end

---------------------------------------------------------------------
-- JEDES BILD: Gelenk-Animation und Zustände (läuft vor der Physik-Berechnung)
---------------------------------------------------------------------
local letzteZeit = os.clock()

RunService.PreSimulation:Connect(function()
	local echt = os.clock()
	local dt = math.min(echt - letzteZeit, 0.1)
	letzteZeit = echt
	local jetzt = Spielgefuehl.jetzt()
	local stopp = Spielgefuehl.imStopp()
	local server = workspace:GetServerTimeNow()

	for model, d in monster do
		if not model.Parent then
			monster[model] = nil
			continue
		end

		local eingefroren = aktiv(model, "Eingefroren", server)
		local betaeubt = aktiv(model, "Betaeubt", server)
		local brennt = aktiv(model, "Brennt", server)
		local unterkuehlt = aktiv(model, "Unterkuehlt", server)
		local geschockt = aktiv(model, "Geschockt", server)
		local erschoepft = aktiv(model, "Erschoepft", server)

		-- Erscheinen: in der ersten 0,7 Sekunden aus dem Boden kriechen und einblenden
		local auftauchen = math.clamp((jetzt - d.start) / 0.7, 0, 1)
		local sichtbar = math.clamp(auftauchen * 2, 0, 1)
		local tiefe = (1 - (1 - (1 - auftauchen) ^ 2)) * -4 * d.groesse -- weich nach oben

		-- Wie schnell läuft das Monster? (nur waagerecht)
		local v = d.wurzel.AssemblyLinearVelocity
		local gehen = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 10, 0, 1)
		if not stopp then
			-- Schrittfrequenz passt sich dem Tempo an (größere Monster machen langsamere Schritte)
			d.schrittPhase += dt * (4 + gehen * 6) / math.max(0.7, d.groesse)
			-- Treffer-Feder
			local kraft = -d.zucken * 220 - d.zuckenTempo * 16
			d.zuckenTempo += kraft * dt
			d.zucken += d.zuckenTempo * dt
		end
		local phase = d.schrittPhase
		local atmen = math.sin(jetzt * 2 + d.versatz)

		-- GRUNDHALTUNG je nach Rolle
		local geduckt = if d.rolle == "Stuermer" then -16 elseif d.rolle == "Rufer" then -4 else -8
		local schwung = math.sin(phase) * 40 * gehen
		local armL = R(-schwung + atmen * 4 + 10, 0, -6)
		local armR = R(schwung + atmen * 4 + 10, 0, 6)
		if d.rolle == "Schildtraeger" then
			armL = R(55 + atmen * 2, 20, -10) -- Schild vorne halten
		elseif d.rolle == "Stuermer" then
			armL = armL * R(25, 0, 0) -- Klauen nach vorne
			armR = armR * R(25, 0, 0)
		end
		local beinL = R(schwung * 0.9, 0, 0)
		local beinR = R(-schwung * 0.9, 0, 0)
		local wippen = math.abs(math.sin(phase)) * 0.25 * gehen
		local rumpf = CFrame.new(0, wippen + tiefe, 0)
			* R(geduckt - 10 * gehen + atmen * 2, math.sin(phase) * 8 * gehen, math.sin(phase) * 3 * gehen)
		-- Kopf schaut sich langsam um (im Stehen), beim Laufen nach vorne
		local umsehen = math.noise(jetzt * 0.3, d.versatz) * 50 * (1 - gehen)
		local kopf = R(-geduckt * 0.6 + atmen * 3, umsehen, 0)

		-- ANGRIFF
		local a = jetzt - d.angriff
		local holtAus = false
		if a < d.angriffDauer + SCHLAG_ZEIT + ERHOLUNG then
			local p, aus, gewicht = angriffsPose(d.angriffArt, a, d.angriffDauer)
			holtAus = aus
			if p.armL then armL = armL:Lerp(p.armL, gewicht) end
			if p.armR then armR = armR:Lerp(p.armR, gewicht) end
			if p.kopf then kopf = kopf:Lerp(p.kopf, gewicht) end
			if p.beinL then beinL = beinL:Lerp(p.beinL, gewicht) end
			if p.beinR then beinR = beinR:Lerp(p.beinR, gewicht) end
			if p.rumpf then rumpf = CFrame.new(0, tiefe, 0) * (CFrame.new(0, wippen, 0) * R(geduckt, 0, 0)):Lerp(p.rumpf, gewicht) end
			-- Beim Ausholen leicht zittern: Spannung!
			if aus then
				rumpf = rumpf * R(math.noise(jetzt * 25, d.versatz) * 2.5, 0, 0)
			end
		end

		-- TREFFER-ZUCKEN
		if d.zucken.Magnitude > 0.01 then
			rumpf = rumpf * R(d.zucken.X * 2.2, 0, d.zucken.Z * 2.2)
			kopf = kopf * R(d.zucken.X * 1.5, 0, d.zucken.Z * 1.2)
		end

		-- Betäubt: wackelt benommen hin und her, Arme hängen
		if betaeubt then
			armL = R(-10, 0, -15)
			armR = R(-10, 0, 15)
			kopf = R(15, 0, math.sin(jetzt * 4) * 20)
			rumpf = CFrame.new(0, -0.2, 0) * R(-25, math.sin(jetzt * 2) * 10, math.sin(jetzt * 3) * 8)
			beinL, beinR = R(10, 0, -6), R(-5, 0, 6)
			holtAus = false
		end

		-- Erschöpft (Boss nach einem großen Angriff): schwer atmend nach vorne gebeugt
		if erschoepft and not betaeubt then
			local schnaufen = math.sin(jetzt * 5) * 4
			rumpf = CFrame.new(0, -0.3, 0) * R(-35 + schnaufen, 0, 0)
			armL = R(-5, 0, -10)
			armR = R(-5, 0, 10)
			kopf = R(15 - schnaufen, 0, 0)
		end

		-- Sterben
		if d.tot then
			local k = math.clamp((jetzt - d.tot) / 1, 0, 1)
			if d.todArt == "Frost" then
				sichtbar = if jetzt - d.tot < 0.45 then 1 else 0 -- erst steif, dann zerspringt es
				eingefroren = true
			elseif d.todArt == "Zerplatzt" or d.todArt == "Sturm" or Einstellungen.Leichen then
				sichtbar = 0 -- sofort weg (die Leiche/Stücke übernehmen)
			else
				-- Ohne Leichen: Kopf sackt nach vorne, Arme hängen, alles wird durchsichtig
				kopf = CFrame.new(0, -1.2 * k, -0.5 * k) * R(50 * k, 0, 0)
				armL = R(-20 * k, 0, -30 * k)
				armR = R(-20 * k, 0, 30 * k)
				rumpf = R(-30 * k, 0, 0)
				sichtbar = 1 - k
			end
		end

		-- Gelenke setzen. Eingefroren: Gelenke bleiben, wie sie sind (steif)
		if not eingefroren then
			if d.rumpf then
				d.rumpf.Transform = rumpf
			end
			if d.kopf then
				d.kopf.Transform = kopf
			end
			if d.armL then
				d.armL.Transform = armL
			end
			if d.armR then
				d.armR.Transform = armR
			end
			if d.beinL then
				d.beinL.Transform = CFrame.new(0, tiefe, 0) * beinL
			end
			if d.beinR then
				d.beinR.Transform = CFrame.new(0, tiefe, 0) * beinR
			end
		end

		for _, teil in d.teile do
			teil.LocalTransparencyModifier = 1 - sichtbar
		end

		-- Zustands-Effekte
		local lebt = not d.tot
		d.feuer.Enabled = lebt and brennt
		d.funken.Enabled = lebt and geschockt
		d.sterne.Enabled = lebt and betaeubt
		if betaeubt then
			d.sterneText.Rotation = math.sin(jetzt * 3) * 15
		end

		-- Ein Umriss für alles: was gerade am wichtigsten ist, gewinnt
		local u = d.umriss
		local fuellung, fuellFarbe = 1, Color3.new(1, 1, 1)
		local randFarbe, rand = d.eliteFarbe, if d.eliteFarbe then 0.1 else 1
		if echt - d.blitz < 0.08 then
			fuellung, fuellFarbe = 0.2, Color3.new(1, 1, 1)
		elseif eingefroren then
			fuellung, fuellFarbe = 0.3, Color3.fromRGB(190, 240, 255)
		elseif erschoepft then
			fuellung, fuellFarbe = 0.55 + math.sin(jetzt * 8) * 0.15, Color3.fromRGB(255, 230, 130)
		elseif unterkuehlt then
			fuellung, fuellFarbe = 0.65, Color3.fromRGB(127, 227, 240)
		elseif brennt then
			fuellung, fuellFarbe = 0.75, Color3.fromRGB(255, 110, 30)
		elseif geschockt then
			fuellung, fuellFarbe = 0.6 + math.random() * 0.3, Color3.fromRGB(220, 235, 255)
		end
		if holtAus and lebt then
			-- Warnung: gleich kommt ein Schlag! Der Rand pulsiert immer schneller.
			local takt = 6 + a / math.max(0.1, d.angriffDauer) * 14
			randFarbe, rand = Color3.fromRGB(255, 40, 30), 0
			fuellung = math.min(fuellung, 0.75 + math.sin(jetzt * takt) * 0.12)
			fuellFarbe = Color3.fromRGB(255, 60, 40)
		end
		local brauchtUmriss = fuellung < 1 or rand < 1
		u.Enabled = brauchtUmriss and sichtbar > 0.05
		if brauchtUmriss then
			u.FillTransparency = fuellung
			u.FillColor = fuellFarbe
			u.OutlineTransparency = rand
			u.OutlineColor = randFarbe or Color3.new(1, 1, 1)
		end
	end
end)
