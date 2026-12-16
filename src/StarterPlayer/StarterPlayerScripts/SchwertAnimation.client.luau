-- SchwertAnimation.client.luau
-- Lässt den rechten Arm beim Klicken richtig ausholen und zuschlagen (drei Schläge als Combo),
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
local combo = 0 -- 1, 2, 3: jeder Schlag der Kette sieht anders aus (wie auf dem Server gezählt)
local letzterSchlag = 0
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

	if schulter then
		-- Die Ausgangs-Stellung merken wir uns einmal pro Figur
		local normal = schulter:GetAttribute("NormalC0") or schulter.C0
		schulter:SetAttribute("NormalC0", normal)

		-- Drei verschiedene Schläge für die Combo:
		--   1 = schräg von rechts oben nach links unten
		--   2 = schräg von links unten nach rechts oben (Rückhand)
		--   3 = großer Schlag von oben (Finale, stärker)
		local jetzt = os.clock()
		combo = if jetzt - letzterSchlag < 1.0 then (combo % 3) + 1 else 1
		letzterSchlag = jetzt
		local tempo = spieler:GetAttribute("W_Angriffstempo") or 1 -- schneller zuschlagen mit Angriffstempo
		local ausholen, schlagen
		if combo == 1 then
			ausholen = CFrame.Angles(math.rad(70), 0, math.rad(-25))
			schlagen = CFrame.Angles(math.rad(-70), 0, math.rad(30))
		elseif combo == 2 then
			ausholen = CFrame.Angles(math.rad(-30), 0, math.rad(40))
			schlagen = CFrame.Angles(math.rad(80), 0, math.rad(-35))
		else
			ausholen = CFrame.Angles(math.rad(150), 0, 0)
			schlagen = CFrame.Angles(math.rad(-80), 0, 0)
		end
		local schritte = {
			{ zeit = 0.08 / tempo, ziel = normal * ausholen, stil = Enum.EasingStyle.Quad },
			{ zeit = 0.10 / tempo, ziel = normal * schlagen, stil = Enum.EasingStyle.Quint },
			{ zeit = 0.16 / tempo, ziel = normal, stil = Enum.EasingStyle.Sine },
		}
		if combo == 3 then
			ton.PlaybackSpeed = 0.75 -- tieferer Ton beim Finale
		end
		SoundService:PlayLocalSound(ton)
		for _, schritt in schritte do
			local tween = TweenService:Create(schulter, TweenInfo.new(schritt.zeit, schritt.stil), { C0 = schritt.ziel })
			tween:Play()
			tween.Completed:Wait()
		end
	else
		SoundService:PlayLocalSound(ton)
		task.wait(0.34) -- Figur ohne passenden Arm (z. B. R6): nur kurz warten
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
