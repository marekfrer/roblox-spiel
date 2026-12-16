-- MonsterAnimation.client.luau
-- Bewegt die Monster auf dem Gerät des Spielers, damit sie lebendig wirken:
--   * Erscheinen: blenden sich mit einer Rauchwolke ein
--   * Gehen: Arme schwingen, Kopf wippt (je schneller, desto stärker)
--   * Stehen: leichtes "Atmen"
--   * Angriff: erst AUSHOLEN (Arme weit zurück, roter Umriss = "Achtung, gleich kommt was!"),
--     dann zuschlagen. Wer das Ausholen sieht, kann rechtzeitig wegrollen.
--   * Treffer: blitzen kurz weiß auf
--   * Zustände: Brennt (Flammen), Unterkühlt (bläulich), Eingefroren (Eis, steif),
--     Geschockt (Funken), Betäubt (Sterne über dem Kopf), Erschöpft (Boss leuchtet golden)
--   * Sterben je nach Element: Frost = zerspringt in Eissplitter, Glut = zerfällt zu Asche,
--     Sturm = Blitz und weg, sehr viel Schaden = zerplatzt in Stücke, sonst sackt es zusammen
--
-- So funktioniert es: Jedes Monster hat Gelenke (Motor6D) für Kopf und Arme.
-- Wir verändern jedes Bild deren "Transform" (eine zusätzliche Drehung/Verschiebung).
-- Das passiert nur hier auf dem Gerät, deshalb ist es ganz flüssig.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)

local AUSHOLEN = Einstellungen.MonsterAusholZeit -- so lange holt ein Monster aus, bevor es trifft

local monster = {} -- monster[model] = { Daten für die Animation }

-- Ordner für Effekte, die nur dieser Spieler sieht (Splitter, Asche …)
local lokal = Instance.new("Folder")
lokal.Name = "LokaleEffekte"
lokal.Parent = workspace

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
	w.Rate = 0 -- nicht dauernd, nur einmal ausstoßen
	w.Parent = teil
	w:Emit(anzahl)
	Debris:AddItem(w, 2)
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
		s.CollisionGroup = "Monster" -- fliegen nicht gegen Spieler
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
	text.Font = Enum.Font.GothamBold
	text.Parent = schild
	return schild, text
end

local function hinzufuegen(model)
	local wurzel = model:WaitForChild("HumanoidRootPart", 5)
	local humanoid = model:WaitForChild("Humanoid", 5)
	if not wurzel or not humanoid then
		return
	end
	local kopfTeil = model:FindFirstChild("Kopf") or model:FindFirstChild("Head") or wurzel
	local daten = {
		wurzel = wurzel,
		humanoid = humanoid,
		kopf = wurzel:WaitForChild("HeadGelenk", 5),
		armL = wurzel:WaitForChild("ArmLGelenk", 5),
		armR = wurzel:WaitForChild("ArmRGelenk", 5),
		start = os.clock(),
		versatz = math.random() * 10, -- damit nicht alle Monster im Gleichtakt wackeln
		angriff = -100,
		blitz = -100,
		tot = nil,
		teile = {},
		farben = {},
	}
	for _, teil in model:GetDescendants() do
		if teil:IsA("BasePart") then
			table.insert(daten.teile, teil)
			teil.LocalTransparencyModifier = 1 -- erst unsichtbar, dann einblenden
		end
	end
	monster[model] = daten
	wolke(wurzel, Color3.fromRGB(40, 30, 40), 25)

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

	-- Angriff: Der Server schreibt den Zeitpunkt ins Attribut "Angriff" (Beginn des Ausholens)
	model:GetAttributeChangedSignal("Angriff"):Connect(function()
		daten.angriff = os.clock()
	end)

	-- Treffer und Tod erkennen wir an den Lebenspunkten
	local letzteLeben = humanoid.Health
	humanoid.HealthChanged:Connect(function(leben)
		if leben < letzteLeben then
			daten.blitz = os.clock()
		end
		if leben <= 0 and not daten.tot then
			daten.tot = os.clock()
			daten.todArt = model:GetAttribute("TodElement") or "Koerper"
			if (model:GetAttribute("Ueberschuss") or 0) > 0.6 then
				daten.todArt = "Zerplatzt"
			end
			local mitte = wurzel.Position
			local farbe = (daten.teile[1] and daten.teile[1].Color) or Color3.fromRGB(80, 60, 50)
			feuer.Enabled = false
			funken.Enabled = false
			daten.sterne.Enabled = false
			if daten.todArt == "Zerplatzt" then
				splitter(mitte, farbe, 14, Enum.Material.SmoothPlastic, 0.9)
				wolke(wurzel, Color3.fromRGB(90, 10, 10), 20)
			elseif daten.todArt == "Frost" then
				task.delay(0.45, function()
					splitter(mitte, Color3.fromRGB(190, 240, 255), 16, Enum.Material.Ice, 0.7)
					wolke(wurzel, Color3.fromRGB(220, 250, 255), 15)
				end)
			elseif daten.todArt == "Glut" then
				wolke(wurzel, Color3.fromRGB(40, 30, 25), 35)
				local glut = Instance.new("ParticleEmitter")
				glut.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				glut.Color = ColorSequence.new(Color3.fromRGB(255, 140, 40))
				glut.LightEmission = 1
				glut.Size = NumberSequence.new(0.4, 0)
				glut.Lifetime = NumberRange.new(0.6, 1.2)
				glut.Speed = NumberRange.new(1, 4)
				glut.Acceleration = Vector3.new(0, 6, 0)
				glut.SpreadAngle = Vector2.new(180, 180)
				glut.Rate = 0
				glut.Parent = wurzel
				glut:Emit(40)
			elseif daten.todArt == "Sturm" then
				local licht = Instance.new("PointLight")
				licht.Color = Color3.fromRGB(190, 220, 255)
				licht.Range = 20
				licht.Brightness = 6
				licht.Parent = wurzel
				TweenService:Create(licht, TweenInfo.new(0.4), { Brightness = 0 }):Play()
				funken.Rate = 0
				funken:Emit(40)
			else
				wolke(wurzel, Color3.fromRGB(20, 15, 20), 40)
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

-- Gelenk-Animation und Zustände: läuft vor jeder Physik-Berechnung
RunService.Stepped:Connect(function()
	local jetzt = os.clock()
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

		-- Einblenden in der ersten halben Sekunde
		local sichtbar = math.clamp((jetzt - d.start) / 0.5, 0, 1)

		-- Wie schnell läuft das Monster? (nur waagerecht)
		local v = d.wurzel.AssemblyLinearVelocity
		local gehen = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 10, 0, 1)

		local phase = jetzt * 9 + d.versatz
		local atmen = math.sin(jetzt * 2 + d.versatz) * math.rad(6)
		local schwung = math.sin(phase) * math.rad(45) * gehen

		local armL = CFrame.Angles(schwung + atmen, 0, math.rad(-5))
		local armR = CFrame.Angles(-schwung + atmen, 0, math.rad(5))
		local kopf = CFrame.new(0, math.abs(math.sin(phase)) * 0.15 * gehen, 0)
			* CFrame.Angles(atmen, math.sin(jetzt * 1.3 + d.versatz) * math.rad(12), 0)

		-- Angriff: AUSHOLEN (Arme weit nach hinten oben), dann schneller SCHLAG nach vorne
		local a = jetzt - d.angriff
		local holtAus = a < AUSHOLEN
		if a < AUSHOLEN + 0.25 then
			local winkel
			if holtAus then
				local k = math.sin(a / AUSHOLEN * math.pi / 2) -- langsam hoch
				winkel = math.rad(160) * k
			else
				local k = (a - AUSHOLEN) / 0.25 -- ganz schnell runter
				winkel = math.rad(160) - math.rad(220) * math.min(1, k * 2) + math.rad(60) * math.max(0, k * 2 - 1)
			end
			armL = CFrame.Angles(winkel, 0, math.rad(-10))
			armR = CFrame.Angles(winkel, 0, math.rad(10))
			kopf = kopf * CFrame.Angles(if holtAus then math.rad(10) else math.rad(-20), 0, 0)
		end

		-- Betäubt: wackelt benommen hin und her, Arme hängen
		if betaeubt then
			armL = CFrame.Angles(math.rad(-10), 0, math.rad(-15))
			armR = CFrame.Angles(math.rad(-10), 0, math.rad(15))
			kopf = CFrame.Angles(math.rad(15), 0, math.sin(jetzt * 4) * math.rad(20))
			holtAus = false
		end

		-- Sterben
		if d.tot then
			local k = math.clamp((jetzt - d.tot) / 1, 0, 1)
			if d.todArt == "Zerplatzt" or d.todArt == "Sturm" then
				sichtbar = 0 -- sofort weg (die Stücke/der Blitz übernehmen)
			elseif d.todArt == "Frost" then
				sichtbar = if jetzt - d.tot < 0.45 then 1 else 0 -- erst steif, dann zerspringt es
				eingefroren = true
			else
				-- Kopf sackt nach vorne, Arme hängen, alles wird durchsichtig
				kopf = CFrame.new(0, -1.2 * k, -0.5 * k) * CFrame.Angles(math.rad(50) * k, 0, 0)
				armL = CFrame.Angles(math.rad(-20) * k, 0, math.rad(-30) * k)
				armR = CFrame.Angles(math.rad(-20) * k, 0, math.rad(30) * k)
				sichtbar = 1 - k
			end
		end

		-- Eingefroren: Gelenke bleiben, wie sie sind (steif)
		if not eingefroren then
			if d.kopf then
				d.kopf.Transform = kopf
			end
			if d.armL then
				d.armL.Transform = armL
			end
			if d.armR then
				d.armR.Transform = armR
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
		if jetzt - d.blitz < 0.08 then
			fuellung, fuellFarbe = 0.2, Color3.new(1, 1, 1)
		elseif eingefroren then
			fuellung, fuellFarbe = 0.3, Color3.fromRGB(190, 240, 255)
		elseif d.tot and d.todArt == "Glut" then
			fuellung, fuellFarbe = 0.2, Color3.fromRGB(30, 20, 15) -- verkohlt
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
			randFarbe, rand = Color3.fromRGB(255, 40, 30), 0 -- Warnung: gleich kommt ein Schlag!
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
