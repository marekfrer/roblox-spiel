-- Beute.client.luau
-- Lässt Waffen am Boden schweben und sich drehen, damit man sie gut sieht.
-- (Nur auf dem Gerät des Spielers, deshalb ganz flüssig.)

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local startPosition = {} -- merkt sich, wo jede Waffe ursprünglich lag

RunService.RenderStepped:Connect(function()
	local zeit = os.clock()
	for _, teil in CollectionService:GetTagged("Beute") do
		local start = startPosition[teil]
		if not start then
			start = teil.Position
			startPosition[teil] = start
		end
		-- auf und ab schweben, dabei langsam drehen
		local hoehe = math.sin(zeit * 2 + start.X) * 0.4
		teil.CFrame = CFrame.new(start + Vector3.new(0, hoehe, 0))
			* CFrame.Angles(0, zeit * 1.5, math.rad(30))
	end
end)

-- Aufräumen, wenn Beute verschwindet
CollectionService:GetInstanceRemovedSignal("Beute"):Connect(function(teil)
	startPosition[teil] = nil
end)
