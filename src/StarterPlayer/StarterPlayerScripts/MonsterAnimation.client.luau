-- MonsterAnimation.client.luau
-- Bewegt die Monster auf dem Gerät des Spielers, damit sie lebendig wirken:
--   * Erscheinen: blenden sich mit einer Rauchwolke ein
--   * Gehen: Arme schwingen, Kopf wippt (je schneller, desto stärker)
--   * Stehen: leichtes "Atmen"
--   * Angriff: beide Arme schlagen nach vorne
--   * Treffer: blitzen kurz weiß auf
--   * Sterben: sacken zusammen, lösen sich in Rauch auf
--
-- So funktioniert es: Jedes Monster hat Gelenke (Motor6D) für Kopf und Arme.
-- Wir verändern jedes Bild deren "Transform" (eine zusätzliche Drehung/Verschiebung).
-- Das passiert nur hier auf dem Gerät, deshalb ist es ganz flüssig.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local monster = {} -- monster[model] = { Daten für die Animation }

-- Kurze Rauchwolke an einem Teil
local function rauch(teil, farbe, anzahl)
	local wolke = Instance.new("ParticleEmitter")
	wolke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	wolke.Color = ColorSequence.new(farbe)
	wolke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4) })
	wolke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	wolke.Lifetime = NumberRange.new(0.6, 1.2)
	wolke.Speed = NumberRange.new(2, 5)
	wolke.SpreadAngle = Vector2.new(180, 180)
	wolke.Rate = 0 -- nicht dauernd, nur einmal ausstoßen
	wolke.Parent = teil
	wolke:Emit(anzahl)
	Debris:AddItem(wolke, 2)
end

local function hinzufuegen(model)
	local wurzel = model:WaitForChild("HumanoidRootPart", 5)
	local humanoid = model:WaitForChild("Humanoid", 5)
	if not wurzel or not humanoid then
		return
	end
	local daten = {
		wurzel = wurzel,
		humanoid = humanoid,
		kopf = wurzel:WaitForChild("HeadGelenk", 5),
		armL = wurzel:WaitForChild("ArmLGelenk", 5),
		armR = wurzel:WaitForChild("ArmRGelenk", 5),
		start = os.clock(),
		versatz = math.random() * 10, -- damit nicht alle Monster im Gleichtakt wackeln
		angriff = -100,
		tot = nil,
		teile = {},
	}
	for _, teil in model:GetDescendants() do
		if teil:IsA("BasePart") then
			table.insert(daten.teile, teil)
			teil.LocalTransparencyModifier = 1 -- erst unsichtbar, dann einblenden
		end
	end
	monster[model] = daten
	rauch(wurzel, Color3.fromRGB(40, 30, 40), 25)

	-- Elite-Monster und Bosse bekommen einen leuchtenden Umriss in ihrer Farbe
	local elite = model:GetAttribute("Elite")
	if elite or model:GetAttribute("Boss") then
		local umriss = Instance.new("Highlight")
		umriss.Name = "Umriss"
		umriss.FillTransparency = 1
		umriss.OutlineTransparency = 0.1
		umriss.OutlineColor = if model:GetAttribute("Boss") then Color3.fromRGB(255, 130, 40)
			elseif elite == 3 then Color3.fromRGB(255, 220, 80)
			else Color3.fromRGB(110, 150, 255)
		umriss.Parent = model
	end

	-- Angriff: Der Server schreibt den Zeitpunkt ins Attribut "Angriff"
	model:GetAttributeChangedSignal("Angriff"):Connect(function()
		daten.angriff = os.clock()
	end)

	-- Treffer und Tod erkennen wir an den Lebenspunkten
	local letzteLeben = humanoid.Health
	humanoid.HealthChanged:Connect(function(leben)
		if leben < letzteLeben then
			-- Weißer Blitz für einen Moment
			local blitz = Instance.new("Highlight")
			blitz.FillColor = Color3.new(1, 1, 1)
			blitz.FillTransparency = 0.2
			blitz.OutlineTransparency = 1
			blitz.Parent = model
			Debris:AddItem(blitz, 0.08)
		end
		if leben <= 0 and not daten.tot then
			daten.tot = os.clock()
			rauch(wurzel, Color3.fromRGB(20, 15, 20), 40)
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

-- Gelenk-Animation: läuft vor jeder Physik-Berechnung
RunService.Stepped:Connect(function()
	local jetzt = os.clock()
	for model, d in monster do
		if not model.Parent then
			monster[model] = nil
			continue
		end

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

		-- Angriff (0,4 Sekunden): beide Arme hoch und nach vorne schlagen
		local a = jetzt - d.angriff
		if a < 0.4 then
			local kurve = math.sin(a / 0.4 * math.pi) -- 0 → 1 → 0
			local hoch = CFrame.Angles(math.rad(120) * kurve, 0, 0)
			armL = hoch
			armR = hoch
			kopf = kopf * CFrame.Angles(math.rad(-15) * kurve, 0, 0)
		end

		-- Sterben (1 Sekunde): Kopf sackt nach vorne, Arme hängen, alles wird durchsichtig
		if d.tot then
			local k = math.clamp((jetzt - d.tot) / 1, 0, 1)
			kopf = CFrame.new(0, -1.2 * k, -0.5 * k) * CFrame.Angles(math.rad(50) * k, 0, 0)
			armL = CFrame.Angles(math.rad(-20) * k, 0, math.rad(-30) * k)
			armR = CFrame.Angles(math.rad(-20) * k, 0, math.rad(30) * k)
			sichtbar = 1 - k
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

		for _, teil in d.teile do
			teil.LocalTransparencyModifier = 1 - sichtbar
		end
	end
end)
