-- Animationen.luau (ModuleScript auf dem Gerät)
-- Bewegt die Figur des Spielers für die Skills: Schwerthiebe, Zauber, Wirbel, Erdstoß, Rolle …
-- Benutzt von Leiste.client.luau. Den Schaden macht der Server, hier geht es nur ums Aussehen.
--
-- So funktioniert es:
--   * Arm: Das Gelenk "RightShoulder" (Schulter) wird mit einem Tween (weicher Übergang) gedreht.
--   * Ganzer Körper: Das Gelenk "Root" zwischen Körper und Beinen bekommt eine zusätzliche
--     Drehung ("Transform"), z. B. für die Drehung beim Wirbel oder die Rolle.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Animationen = {}

local spieler = Players.LocalPlayer
local armLaeuft = 0 -- Zähler, damit sich zwei Arm-Animationen nicht stören

local function schulter()
	local figur = spieler.Character
	local oberarm = figur and figur:FindFirstChild("RightUpperArm")
	local gelenk = oberarm and oberarm:FindFirstChild("RightShoulder")
	if gelenk then
		local normal = gelenk:GetAttribute("NormalC0") or gelenk.C0
		gelenk:SetAttribute("NormalC0", normal)
		return gelenk, normal
	end
	return nil
end

local function wurzelGelenk()
	local figur = spieler.Character
	local unterkoerper = figur and figur:FindFirstChild("LowerTorso")
	return unterkoerper and unterkoerper:FindFirstChild("Root")
end

-- Leuchtspur des Schwerts für "dauer" Sekunden einschalten
function Animationen.spur(dauer)
	local figur = spieler.Character
	local schwert = figur and figur:FindFirstChild("Schwert")
	local spur = schwert and schwert:FindFirstChild("Handle") and schwert.Handle:FindFirstChild("Spur")
	if spur then
		spur.Enabled = true
		task.delay(dauer, function()
			spur.Enabled = false
		end)
	end
end

-- Ein Ton aus den eingebauten Roblox-Tönen
function Animationen.ton(id, tempo, lautstaerke)
	local t = Instance.new("Sound")
	t.SoundId = id
	t.Volume = lautstaerke or 0.6
	t.PlaybackSpeed = tempo or 1
	t.Parent = SoundService
	SoundService:PlayLocalSound(t)
	Debris:AddItem(t, 3)
end

-- Arm-Bewegung aus Schritten { { zeit, drehung, stil }, ... }, am Ende zurück in die Ruhe
local function armBewegen(schritte)
	local gelenk, normal = schulter()
	if not gelenk then
		return
	end
	armLaeuft += 1
	local meine = armLaeuft
	task.spawn(function()
		for _, s in schritte do
			if meine ~= armLaeuft then
				return -- eine neuere Animation hat übernommen
			end
			local tween = TweenService:Create(gelenk, TweenInfo.new(s[1], s[3] or Enum.EasingStyle.Quad), { C0 = normal * s[2] })
			tween:Play()
			tween.Completed:Wait()
		end
		if meine == armLaeuft then
			TweenService:Create(gelenk, TweenInfo.new(0.15, Enum.EasingStyle.Sine), { C0 = normal }):Play()
		end
	end)
end

-- Ganzer Körper: f(t) gibt für t von 0 bis 1 eine Verschiebung/Drehung zurück
local function koerperBewegen(dauer, f)
	local gelenk = wurzelGelenk()
	if not gelenk then
		return
	end
	local start = os.clock()
	local verbindung
	verbindung = RunService.Stepped:Connect(function()
		local t = (os.clock() - start) / dauer
		if t >= 1 or not gelenk.Parent then
			verbindung:Disconnect()
			gelenk.Transform = CFrame.new()
			return
		end
		gelenk.Transform = f(t)
	end)
end

-- SCHWERTHIEB: drei verschiedene Schläge für die Combo
function Animationen.hieb(combo, tempo)
	local ausholen, schlagen
	if combo == 1 then
		ausholen, schlagen = CFrame.Angles(math.rad(70), 0, math.rad(-25)), CFrame.Angles(math.rad(-70), 0, math.rad(30))
	elseif combo == 2 then
		ausholen, schlagen = CFrame.Angles(math.rad(-30), 0, math.rad(40)), CFrame.Angles(math.rad(80), 0, math.rad(-35))
	else
		ausholen, schlagen = CFrame.Angles(math.rad(150), 0, 0), CFrame.Angles(math.rad(-80), 0, 0)
		-- Beim Finale lehnt sich der ganze Körper in den Schlag
		koerperBewegen(0.35 / tempo, function(t)
			local k = math.sin(t * math.pi)
			return CFrame.Angles(math.rad(-15) * k, 0, 0)
		end)
	end
	armBewegen({
		{ 0.08 / tempo, ausholen },
		{ 0.10 / tempo, schlagen, Enum.EasingStyle.Quint },
		{ 0.10 / tempo, schlagen },
	})
	Animationen.spur(0.3 / tempo)
	Animationen.ton("rbxasset://sounds/swordslash.wav", (if combo == 3 then 0.75 else 0.9 + math.random() * 0.25), 0.5)
end

-- ZAUBER: Hand nach vorne strecken
function Animationen.zauber(tempo)
	armBewegen({
		{ 0.08 / tempo, CFrame.Angles(math.rad(60), 0, math.rad(10)) },
		{ 0.08 / tempo, CFrame.Angles(math.rad(95), 0, 0), Enum.EasingStyle.Back },
		{ 0.15 / tempo, CFrame.Angles(math.rad(90), 0, 0) },
	})
	Animationen.ton("rbxasset://sounds/swoosh.wav", 0.7, 0.5)
end

-- WIRBEL: einmal schnell im Kreis drehen
function Animationen.wirbel()
	armBewegen({ { 0.06, CFrame.Angles(math.rad(90), 0, math.rad(-80)) }, { 0.3, CFrame.Angles(math.rad(90), 0, math.rad(-80)) } })
	koerperBewegen(0.35, function(t)
		return CFrame.Angles(0, t * math.pi * 2, 0)
	end)
	Animationen.spur(0.4)
	Animationen.ton("rbxasset://sounds/swordlunge.wav", 0.8)
end

-- ERDSTOSS: hoch ausholen, mit dem ganzen Körper in den Boden schlagen
function Animationen.stoss(tempo)
	armBewegen({
		{ 0.25 / tempo, CFrame.Angles(math.rad(170), 0, 0) },
		{ 0.12 / tempo, CFrame.Angles(math.rad(-70), 0, 0), Enum.EasingStyle.Quint },
		{ 0.25 / tempo, CFrame.Angles(math.rad(-70), 0, 0) },
	})
	koerperBewegen(0.7 / tempo, function(t)
		local k = if t < 0.55 then -math.sin(t / 0.55 * math.pi / 2) * 0.4 else (1 - (t - 0.55) / 0.45) * 1
		return CFrame.new(0, -math.max(0, k) * 0.8, 0) * CFrame.Angles(math.rad(-25) * math.max(0, k) + math.rad(10) * math.min(0, k), 0, 0)
	end)
	Animationen.spur(0.6 / tempo)
	task.delay(0.37 / tempo, function()
		Animationen.ton("rbxasset://sounds/swordlunge.wav", 0.5, 0.8)
	end)
end

-- SPRINT: nach vorne geduckt, Schwert seitlich
function Animationen.sprint()
	armBewegen({ { 0.05, CFrame.Angles(math.rad(30), 0, math.rad(-70)) }, { 0.25, CFrame.Angles(math.rad(30), 0, math.rad(-70)) } })
	koerperBewegen(0.3, function(t)
		return CFrame.Angles(math.rad(-30) * math.sin(t * math.pi), 0, 0)
	end)
	Animationen.spur(0.35)
	Animationen.ton("rbxasset://sounds/swoosh.wav", 1.3)
end

-- KRIEGSRUF: Arme hoch, Körper zurück
function Animationen.ruf()
	armBewegen({ { 0.12, CFrame.Angles(math.rad(160), 0, math.rad(20)) }, { 0.3, CFrame.Angles(math.rad(160), 0, math.rad(20)) } })
	koerperBewegen(0.5, function(t)
		return CFrame.Angles(math.rad(15) * math.sin(t * math.pi), 0, 0)
	end)
	Animationen.ton("rbxasset://sounds/swordlunge.wav", 0.4, 0.8)
end

-- AUSWEICHROLLE: Purzelbaum in Rollrichtung (richtung = Richtung relativ zur Figur, flach)
function Animationen.rolle(dauer, richtung)
	richtung = if richtung and richtung.Magnitude > 0.1 then richtung.Unit else Vector3.new(0, 0, -1)
	-- Drehachse steht quer zur Rollrichtung
	local achse = Vector3.new(0, 1, 0):Cross(richtung)
	koerperBewegen(dauer, function(t)
		return CFrame.new(0, -math.sin(t * math.pi) * 1.2, 0) * CFrame.fromAxisAngle(achse, t * math.pi * 2)
	end)
	Animationen.ton("rbxasset://sounds/swoosh.wav", 1.2)
end

-- Passende Animation für einen Skill-Typ
function Animationen.fuerSkill(typ, combo, tempo)
	if typ == "Hieb" then
		Animationen.hieb(combo, tempo)
	elseif typ == "Wirbel" then
		Animationen.wirbel()
	elseif typ == "Stoss" then
		Animationen.stoss(tempo)
	elseif typ == "Sprint" then
		Animationen.sprint()
	elseif typ == "Ruf" then
		Animationen.ruf()
	else
		Animationen.zauber(tempo)
	end
end

return Animationen
