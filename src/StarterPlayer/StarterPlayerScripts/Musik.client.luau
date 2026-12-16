-- Musik.client.luau
-- Spielt die Hintergrundmusik, nur auf deinem Gerät:
--   * in der Lobby ruhige Lauten-Musik
--   * in jedem Gebiet eigene düstere Musik
--   * sobald ein Boss in der Nähe lebt: Boss-Musik (danach wieder die Gebiets-Musik)
-- Zwischen zwei Stücken wird sanft übergeblendet.
-- Taste M schaltet die Musik an und aus.
-- Welche Stücke laufen, steht in ReplicatedStorage/Klaenge.luau unter "Klaenge.Musik".

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Klaenge = require(ReplicatedStorage:WaitForChild("Klaenge"))

local spieler = Players.LocalPlayer
local BOSS_ABSTAND = 170 -- so nah (in Metern) muss ein lebender Boss sein, damit Boss-Musik läuft

Klaenge.pruefen() -- alle Töne vorladen und kaputte Nummern finden

local gruppe = Klaenge.gruppe("Musik")

-- Welche Stücke gehören zu welcher "Spur"?
local function stueckeFuer(spur)
	if spur == "Lobby" then
		return Klaenge.Musik.Lobby
	elseif spur == "Boss" then
		return Klaenge.Musik.Boss
	end
	local nummer = tonumber(string.match(spur, "%d+")) or 1
	return Klaenge.Musik.Gebiet[nummer] or Klaenge.Musik.Gebiet[1] or {}
end

---------------------------------------------------------------------
-- EIN "SPIELER" PRO SPUR: spielt die Stücke der Spur nacheinander ab
---------------------------------------------------------------------
local aktuell = nil -- { spur, ton, platz }
local wunschSpur = nil

local function ausblenden(ton)
	local tw = TweenService:Create(ton, TweenInfo.new(Klaenge.MusikUebergang, Enum.EasingStyle.Sine), { Volume = 0 })
	tw:Play()
	tw.Completed:Connect(function()
		ton:Destroy()
	end)
end

local function spurStarten(spur, platz)
	local stuecke = {}
	for _, n in stueckeFuer(spur) do
		if Klaenge.ok(n) then
			table.insert(stuecke, n)
		end
	end
	if #stuecke == 0 then
		aktuell = { spur = spur }
		return -- keine ladbare Musik für diese Spur: dann eben Stille
	end
	platz = ((platz or math.random(1, #stuecke)) - 1) % #stuecke + 1

	local ton = Instance.new("Sound")
	ton.Name = "Musik_" .. spur
	ton.SoundId = Klaenge.id(stuecke[platz])
	ton.Volume = 0
	ton.Looped = #stuecke == 1 -- nur ein Stück: endlos wiederholen
	ton.SoundGroup = gruppe
	ton.Parent = SoundService
	ton:Play()
	TweenService:Create(ton, TweenInfo.new(Klaenge.MusikUebergang, Enum.EasingStyle.Sine), { Volume = 1 }):Play()

	local meins = { spur = spur, ton = ton, platz = platz }
	aktuell = meins
	-- Stück zu Ende: das nächste Stück derselben Spur
	ton.Ended:Connect(function()
		if aktuell == meins then
			ton:Destroy()
			spurStarten(spur, platz + 1)
		end
	end)
end

local function wechseln(spur)
	if aktuell and aktuell.spur == spur then
		return
	end
	if aktuell and aktuell.ton then
		ausblenden(aktuell.ton)
	end
	aktuell = nil
	if Klaenge.MusikAn then
		spurStarten(spur)
	else
		aktuell = { spur = spur }
	end
end

---------------------------------------------------------------------
-- WELCHE SPUR GEHÖRT GERADE DAZU?
---------------------------------------------------------------------
local function bossInDerNaehe()
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return false
	end
	for _, monster in CollectionService:GetTagged("Monster") do
		if monster:GetAttribute("Boss") and monster:IsDescendantOf(workspace) then
			local hum = monster:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and (monster:GetPivot().Position - wurzel.Position).Magnitude < BOSS_ABSTAND then
				return true
			end
		end
	end
	return false
end

local function spurBestimmen()
	if not spieler:GetAttribute("ImLevel") then
		return "Lobby"
	end
	if bossInDerNaehe() then
		return "Boss"
	end
	return "Gebiet" .. (spieler:GetAttribute("Gebiet") or 1)
end

-- Kurz warten, bis die Prüfung der Nummern durch ist (höchstens 6 Sekunden)
task.wait(2)
for _ = 1, 8 do
	if spieler:GetAttribute("Gebiet") ~= nil then
		break
	end
	task.wait(0.5)
end

-- Taste M: Musik an/aus
UserInputService.InputBegan:Connect(function(eingabe, beschaeftigt)
	if beschaeftigt or eingabe.KeyCode ~= Enum.KeyCode.M then
		return
	end
	Klaenge.MusikAn = not Klaenge.MusikAn
	if Klaenge.MusikAn then
		local spur = wunschSpur or spurBestimmen()
		aktuell = nil
		spurStarten(spur)
	elseif aktuell and aktuell.ton then
		local alt = aktuell
		aktuell = { spur = alt.spur }
		ausblenden(alt.ton)
	end
end)

-- Zweimal pro Sekunde nachsehen, ob die Spur wechseln muss
while true do
	wunschSpur = spurBestimmen()
	wechseln(wunschSpur)
	task.wait(0.5)
end
