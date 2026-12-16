-- SchwertAnimation.client.luau
-- Lässt den rechten Arm beim Klicken richtig ausholen und zuschlagen,
-- schaltet dabei die Leuchtspur der Klinge ein und spielt ein Schwert-Geräusch.
-- Den Schaden macht der Server (Schwert.server.luau), hier geht es nur ums Aussehen.
--
-- So funktioniert es: Der Arm hängt mit einem Gelenk ("RightShoulder") am Körper.
-- Wir drehen das Gelenk mit einem "Tween" (weicher Übergang) in drei Schritten:
--   1. ausholen (Arm nach oben hinten)  2. zuschlagen (schräg nach unten vorne)  3. zurück

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local spieler = Players.LocalPlayer
local beschaeftigt = false
local verbunden = {} -- welche Schwerter schon "abgehört" werden

local ton = Instance.new("Sound")
ton.SoundId = "rbxasset://sounds/swordslash.wav" -- in Roblox eingebautes Schwert-Geräusch
ton.Volume = 0.5

local function schwingen(schwert)
	if beschaeftigt then
		return
	end
	beschaeftigt = true

	local figur = spieler.Character
	local oberarm = figur and figur:FindFirstChild("RightUpperArm")
	local schulter = oberarm and oberarm:FindFirstChild("RightShoulder")
	local spur = schwert:FindFirstChild("Handle") and schwert.Handle:FindFirstChild("Spur")

	if spur then
		spur.Enabled = true
	end
	ton.PlaybackSpeed = 0.9 + math.random() * 0.25 -- jedes Mal etwas anders, klingt lebendiger
	SoundService:PlayLocalSound(ton)

	if schulter then
		-- Die Ausgangs-Stellung merken wir uns einmal pro Figur
		local normal = schulter:GetAttribute("NormalC0") or schulter.C0
		schulter:SetAttribute("NormalC0", normal)

		local schritte = {
			{ zeit = 0.08, ziel = normal * CFrame.Angles(math.rad(70), 0, math.rad(-25)), stil = Enum.EasingStyle.Quad },
			{ zeit = 0.10, ziel = normal * CFrame.Angles(math.rad(-70), 0, math.rad(30)), stil = Enum.EasingStyle.Quint },
			{ zeit = 0.18, ziel = normal, stil = Enum.EasingStyle.Sine },
		}
		for _, schritt in schritte do
			local tween = TweenService:Create(schulter, TweenInfo.new(schritt.zeit, schritt.stil), { C0 = schritt.ziel })
			tween:Play()
			tween.Completed:Wait()
		end
	else
		task.wait(0.36) -- Figur ohne passenden Arm (z. B. R6): nur kurz warten
	end

	if spur then
		spur.Enabled = false
	end
	beschaeftigt = false
end

-- Neue Schwerter in der Hand finden und auf Klicks hören
local function figurVorbereiten(figur)
	figur.ChildAdded:Connect(function(ding)
		if ding:IsA("Tool") and ding.Name == "Schwert" and not verbunden[ding] then
			verbunden[ding] = true
			ding.Activated:Connect(function()
				schwingen(ding)
			end)
			ding.Destroying:Connect(function()
				verbunden[ding] = nil
			end)
		end
	end)
end

spieler.CharacterAdded:Connect(figurVorbereiten)
if spieler.Character then
	figurVorbereiten(spieler.Character)
end
