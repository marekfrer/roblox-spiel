-- Trefferfeedback.client.luau
-- Sorgt dafür, dass sich Treffer WUCHTIG anfühlen ("Game Feel" / "Juice"):
--
--   Wenn DU triffst (der Server schickt "Treffer"):
--     * Hitstop: die Animationen stehen 40–80 ms still (bei schweren/kritischen Treffern und Kills)
--     * Kamerawackeln mit "Trauma" (siehe Spielgefuehl.luau), bei schweren Treffern ein kleiner Zoom-Ruck
--     * dumpfer Trefferton (kritisch: heller und lauter, schwer: tiefer)
--     * optional Schadenszahlen (Einstellungen.Schadenszahlen = true)
--   Wenn DU getroffen wirst:
--     * der Oberkörper zuckt vom Treffer weg (Animationen.getroffen)
--     * die Kamera wackelt, je mehr Schaden, desto stärker
--
-- Hintergrund: Vorträge wie "Juice it or lose it" (Martin Jonasson & Petri Purho) und
-- "The Art of Screenshake" (Jan Willem Nijman) zeigen, wie viel solche kleinen Rückmeldungen
-- ausmachen. Wir übernehmen nur die Ideen, der Code ist eigener.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Spielgefuehl = require(script.Parent:WaitForChild("Spielgefuehl"))
local Animationen = require(script.Parent:WaitForChild("Animationen"))
local SchwertVfx = require(script.Parent:WaitForChild("SchwertVfx"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer

local ELEMENT_FARBE = {
	Koerper = Color3.fromRGB(235, 225, 205),
	Glut = Color3.fromRGB(255, 150, 60),
	Frost = Color3.fromRGB(140, 230, 245),
	Sturm = Color3.fromRGB(200, 230, 255),
}

local function ton(id, hoehe, lautstaerke)
	local t = Instance.new("Sound")
	t.SoundId = id
	t.Volume = lautstaerke
	t.PlaybackSpeed = hoehe * (0.94 + math.random() * 0.12)
	t.Parent = SoundService
	SoundService:PlayLocalSound(t)
	Debris:AddItem(t, 2)
end

---------------------------------------------------------------------
-- SCHADENSZAHLEN (nur wenn eingeschaltet)
---------------------------------------------------------------------
local zahlenSchrift = Font.fromEnum(Enum.Font.Merriweather)
zahlenSchrift.Weight = Enum.FontWeight.Bold

local function schadenszahl(stelle, menge, krit, element, toetlich)
	local anker = Instance.new("Part")
	anker.Anchored = true
	anker.CanCollide = false
	anker.CanQuery = false
	anker.CanTouch = false
	anker.Transparency = 1
	anker.Size = Vector3.new(0.1, 0.1, 0.1)
	-- etwas zufällig versetzt, damit sich mehrere Zahlen nicht überdecken
	anker.Position = stelle + Vector3.new((math.random() - 0.5) * 2, 1.5 + math.random(), (math.random() - 0.5) * 2)
	anker.Parent = workspace
	Debris:AddItem(anker, 1.2)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 50)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.Adornee = anker
	gui.Parent = anker
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = zahlenSchrift
	text.TextScaled = true
	text.Text = tostring(math.floor(menge)) .. (if krit then "!" else "")
	text.TextColor3 = if krit then Color3.fromRGB(255, 205, 80) else (ELEMENT_FARBE[element] or ELEMENT_FARBE.Koerper)
	text.TextStrokeColor3 = Color3.fromRGB(20, 10, 5)
	text.TextStrokeTransparency = 0.1
	text.Parent = gui
	local groesse = Instance.new("UIScale")
	groesse.Scale = 0.2
	groesse.Parent = text

	-- Aufploppen (größer als normal), dann auf Normalgröße, aufsteigen und verblassen
	local ziel = (if krit then 1.15 else 0.75) * (if toetlich then 1.1 else 1)
	TweenService:Create(groesse, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = ziel * 1.35 }):Play()
	task.delay(0.12, function()
		TweenService:Create(groesse, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Scale = ziel }):Play()
	end)
	TweenService:Create(gui, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(text, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.6), {
		TextTransparency = 1, TextStrokeTransparency = 1,
	}):Play()
end

---------------------------------------------------------------------
-- DU TRIFFST
---------------------------------------------------------------------
local letzterTon = 0
local letzterStopp = 0

Remotes:WaitForChild("Treffer").OnClientEvent:Connect(function(krit, schwer, stelle, element, menge, toetlich)
	local jetzt = os.clock()
	element = element or "Koerper"

	-- Wirbel und Explosionen treffen oft viele Monster im selben Moment.
	-- Dann nur EINMAL anhalten und EINEN Ton spielen, sonst wird es matschig.
	if jetzt - letzterStopp > 0.09 then
		local stopp = if schwer then 0.09 elseif krit then 0.06 elseif toetlich then 0.045 else 0.02
		if stopp > 0 then
			Spielgefuehl.hitstop(stopp)
			letzterStopp = jetzt
		end
	end
	Spielgefuehl.wackeln(if schwer then 0.32 elseif krit then 0.24 elseif toetlich then 0.16 else 0.09)
	if schwer then
		Spielgefuehl.fovStoss(2.2)
		SchwertVfx.blitz(0.45) -- kurz heller, rötlicher Bildschirm mit starkem Leuchten
	elseif krit then
		SchwertVfx.blitz(0.25)
	end

	if jetzt - letzterTon > 0.05 then
		letzterTon = jetzt
		local hoehe = if schwer then 0.7 elseif krit then 1.15 else 0.95
		ton("rbxasset://sounds/hit.wav", hoehe, if krit or schwer then 0.7 else 0.45)
		if schwer or toetlich then
			-- dumpfe zweite Schicht für Gewicht
			ton("rbxasset://sounds/swordlunge.wav", 0.45, 0.35)
		end
	end

	if Einstellungen.Schadenszahlen and typeof(stelle) == "Vector3" and menge then
		schadenszahl(stelle, menge, krit, element, toetlich)
	end
end)

---------------------------------------------------------------------
-- DU WIRST GETROFFEN
---------------------------------------------------------------------
-- Aus welcher Richtung kam der Treffer? Wir nehmen das nächste Monster (gut genug zum Zucken).
local function naechstesMonster(position)
	local bester, besterAbstand = nil, 14
	for _, monster in CollectionService:GetTagged("Monster") do
		local w = monster:FindFirstChild("HumanoidRootPart")
		if w then
			local d = (w.Position - position).Magnitude
			if d < besterAbstand then
				bester, besterAbstand = w, d
			end
		end
	end
	return bester
end

local function schadenGenommen(menge, maximum)
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return
	end
	local anteil = math.clamp(menge / math.max(1, maximum), 0, 1)
	if anteil < 0.03 then
		-- Kleinkram (z. B. Brandschaden über Zeit): nur ein Hauch von Wackeln
		Spielgefuehl.wackeln(0.04)
		return
	end
	local monster = naechstesMonster(wurzel.Position)
	local richtung = if monster then (wurzel.Position - monster.Position) else nil
	-- "richtung" zeigt VOM Monster ZU mir. getroffen() will die Richtung, aus der es kam:
	Animationen.getroffen(math.clamp(anteil * 4, 0.2, 1), if richtung then -richtung else nil)
	Spielgefuehl.wackeln(math.clamp(anteil * 2.5, 0.12, 0.6))
	if anteil > 0.15 then
		Spielgefuehl.hitstop(0.05) -- große Treffer gegen DICH halten auch kurz an: "Autsch!"
	end
	ton("rbxasset://sounds/hit.wav", 0.55, 0.5)
end

local function figurBeobachten(figur)
	local humanoid = figur:WaitForChild("Humanoid")
	local letztes = humanoid.Health
	humanoid.HealthChanged:Connect(function(neu)
		local verlust = letztes - neu
		letztes = neu
		if verlust > 0.5 and neu > 0 then
			schadenGenommen(verlust, humanoid.MaxHealth)
		end
	end)
end
spieler.CharacterAdded:Connect(figurBeobachten)
if spieler.Character then
	task.spawn(figurBeobachten, spieler.Character)
end

-- Treffer auf den Schutzschild zählen auch (etwas schwächer)
local letzterSchild = spieler:GetAttribute("Schild") or 0
spieler:GetAttributeChangedSignal("Schild"):Connect(function()
	local neu = spieler:GetAttribute("Schild") or 0
	local verlust = letzterSchild - neu
	letzterSchild = neu
	if verlust > 0.5 then
		schadenGenommen(verlust * 0.6, math.max(1, spieler:GetAttribute("W_Schild") or 1))
	end
end)
