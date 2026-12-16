-- Spielgefuehl.luau (ModuleScript auf dem Gerät)
-- Gemeinsame Werkzeuge für das "Gefühl" von Treffern. Benutzt von Animationen, Kamera,
-- MonsterAnimation und Trefferfeedback.
--
--   * HITSTOP ("Trefferstopp"): Bei einem schweren Treffer bleibt die Zeit der Animationen
--     ganz kurz stehen (30–80 Millisekunden). Das Auge merkt es kaum bewusst, aber der Schlag
--     fühlt sich dadurch viel wuchtiger an. Bekannt aus fast allen Actionspielen.
--     Spielgefuehl.jetzt() ist eine Uhr, die während eines Hitstops anhält. Alle unsere
--     Animationen benutzen diese Uhr statt os.clock().
--
--   * WACKELN mit "Trauma": Jeder Treffer gibt der Kamera etwas Trauma (0 bis 1).
--     Das Wackeln ist Trauma² (kleine Treffer wackeln kaum, große richtig) und baut sich
--     von selbst wieder ab. Statt Zufall benutzen wir math.noise (weiches "Perlin-Rauschen"),
--     dadurch ruckelt die Kamera nicht, sondern schwingt. Idee aus dem GDC-Vortrag
--     "Math for Game Programmers: Juicing Your Cameras With Math" (Squirrel Eiserloh).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)

local Spielgefuehl = {}

---------------------------------------------------------------------
-- HITSTOP-UHR
---------------------------------------------------------------------
local pausiert = 0 -- so viele Sekunden stand die Uhr schon insgesamt still
local stoppAnfang = nil -- wann der aktuelle Stopp begann (nil = kein Stopp)
local stoppEnde = nil

function Spielgefuehl.jetzt()
	local t = os.clock()
	if stoppEnde and t >= stoppEnde then
		pausiert += stoppEnde - stoppAnfang
		stoppAnfang, stoppEnde = nil, nil
	end
	if stoppAnfang then
		return stoppAnfang - pausiert -- Uhr steht
	end
	return t - pausiert
end

function Spielgefuehl.imStopp()
	Spielgefuehl.jetzt() -- räumt einen abgelaufenen Stopp auf
	return stoppAnfang ~= nil
end

-- Hält die Animationen "dauer" Sekunden an (auch die eingebauten Roblox-Animationen der Figur)
function Spielgefuehl.hitstop(dauer)
	if Einstellungen.Hitstop == false then
		return
	end
	local t = os.clock()
	Spielgefuehl.jetzt()
	if stoppAnfang then
		stoppEnde = math.max(stoppEnde, t + dauer) -- laufenden Stopp nur verlängern
	else
		stoppAnfang, stoppEnde = t, t + dauer
	end
	local figur = Players.LocalPlayer.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local spuren = animator:GetPlayingAnimationTracks()
		for _, spur in spuren do
			spur:AdjustSpeed(0)
		end
		task.delay(dauer, function()
			for _, spur in spuren do
				if spur.IsPlaying then
					spur:AdjustSpeed(1)
				end
			end
		end)
	end
end

---------------------------------------------------------------------
-- KAMERA-TRAUMA
---------------------------------------------------------------------
local trauma = 0
local letzteZeit = os.clock()
local fovStoss = 0 -- kurzer "Zoom-Ruck" bei sehr schweren Treffern (in Grad)

function Spielgefuehl.wackeln(menge)
	trauma = math.clamp(trauma + menge * (Einstellungen.Kamerawackeln or 1), 0, 1)
end

function Spielgefuehl.fovStoss(grad)
	fovStoss = math.max(fovStoss, grad * math.min(1, Einstellungen.Kamerawackeln or 1))
end

-- Wird von der Kamera jedes Bild aufgerufen.
-- Gibt zurück: Verschiebung (Vector3), Drehung um die Blickachse (Bogenmaß), FOV-Änderung
function Spielgefuehl.kameraWerte()
	local t = os.clock()
	local dt = math.min(t - letzteZeit, 0.1)
	letzteZeit = t
	trauma = math.max(0, trauma - dt * 1.8) -- baut sich in gut einer halben Sekunde ab
	fovStoss = fovStoss * math.exp(-dt * 14)
	local wackel = trauma * trauma
	if wackel < 0.001 then
		return Vector3.zero, 0, -fovStoss
	end
	local f = t * 22 -- Frequenz des Rauschens
	local versatz = Vector3.new(math.noise(1.3, f), math.noise(7.1, f), 0) * 1.4 * wackel
	local drehung = math.noise(13.7, f) * math.rad(4) * wackel
	return versatz, drehung, -fovStoss
end

return Spielgefuehl
