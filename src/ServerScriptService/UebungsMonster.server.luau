-- UebungsMonster.server.luau
-- Stellt ein Übungs-Monster auf die Testwiese. Wird es besiegt,
-- kommt nach ein paar Sekunden ein neues. So kann man Kampf und Gold testen.
-- (Später ersetzen wir das durch richtige Wellen in den Leveln.)

local MonsterBauer = require(script.Parent.MonsterBauer)

-- 25 Schritte vor dem Startpunkt, auf der Wiese (Oberkante der Wiese liegt bei Höhe 0.5)
local STARTPUNKT = Vector3.new(0, 0.5, -25)

while true do
	local monster = MonsterBauer.erstellen(STARTPUNKT, { name = "Übungs-Monster" })
	-- Warten, bis das Monster verschwunden ist ...
	while monster.Parent do
		task.wait(0.5)
	end
	-- ... und dann kurz Pause, bevor das nächste kommt
	task.wait(3)
end
