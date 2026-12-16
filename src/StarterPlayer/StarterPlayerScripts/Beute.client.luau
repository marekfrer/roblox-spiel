-- Beute.client.luau
-- Alles rund um Beute am Boden, nur auf dem Gerät des Spielers (dadurch ganz flüssig):
--   * Items schweben nach der Landung leicht auf und ab und drehen sich
--   * Namensschilder: wichtige Beute (selten, Runensteine, Verstärkungen) zeigt ihren Namen immer,
--     unwichtige (gewöhnliche Items, Gold, Materialien) nur, solange man die ALT-Taste hält.
--     So bleibt der Bildschirm im Kampf übersichtlich.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local schweben = {} -- schweben[teil] = { start = Position, ab = Zeitpunkt }
local altGedrueckt = false

local function schildAnpassen(modell)
	local zone = modell:FindFirstChild("Zone")
	local schild = zone and zone:FindFirstChild("Namensschild")
	if schild then
		schild.Enabled = modell:GetAttribute("Wichtig") ~= nil or altGedrueckt
	end
end

local function alleSchilder()
	local ordner = workspace:FindFirstChild("Beute")
	if ordner then
		for _, modell in ordner:GetChildren() do
			schildAnpassen(modell)
		end
	end
end

-- Klang, wenn wertvolle Beute fällt (je wertvoller, desto heller)
local function lootKlang(wichtig)
	local ton = Instance.new("Sound")
	ton.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	ton.Volume = if wichtig == "sehr" then 0.7 else 0.35
	ton.PlaybackSpeed = if wichtig == "sehr" then 1.5 else 1.15
	ton.Parent = SoundService
	SoundService:PlayLocalSound(ton)
	Debris:AddItem(ton, 2)
end

local function neu(teil, beimStart)
	-- Erst nach dem Sprung im Bogen (0,4 s) mit dem Schweben anfangen
	schweben[teil] = { ab = os.clock() + 0.45 }
	if teil.Parent then
		schildAnpassen(teil.Parent)
		local wichtig = teil.Parent:GetAttribute("Wichtig")
		if wichtig and not beimStart then
			task.delay(0.4, lootKlang, wichtig) -- erklingt bei der Landung
		end
	end
end
CollectionService:GetInstanceAddedSignal("Beute"):Connect(neu)
for _, teil in CollectionService:GetTagged("Beute") do
	neu(teil, true)
end
CollectionService:GetInstanceRemovedSignal("Beute"):Connect(function(teil)
	schweben[teil] = nil
end)

UserInputService.InputBegan:Connect(function(eingabe)
	if eingabe.KeyCode == Enum.KeyCode.LeftAlt or eingabe.KeyCode == Enum.KeyCode.RightAlt then
		altGedrueckt = true
		alleSchilder()
	end
end)
UserInputService.InputEnded:Connect(function(eingabe)
	if eingabe.KeyCode == Enum.KeyCode.LeftAlt or eingabe.KeyCode == Enum.KeyCode.RightAlt then
		altGedrueckt = false
		alleSchilder()
	end
end)

RunService.RenderStepped:Connect(function()
	local zeit = os.clock()
	for teil, d in schweben do
		if not teil.Parent then
			schweben[teil] = nil
			continue
		end
		if zeit < d.ab then
			continue
		end
		if not d.start then
			local zone = teil.Parent:FindFirstChild("Zone")
			d.start = if zone then zone.Position - Vector3.new(0, 1, 0) else teil.Position
		end
		-- auf und ab schweben, dabei langsam drehen
		local hoehe = math.sin(zeit * 2 + d.start.X) * 0.3
		teil.CFrame = CFrame.new(d.start + Vector3.new(0, hoehe, 0)) * CFrame.Angles(0, zeit * 1.5, math.rad(30))
	end
end)
