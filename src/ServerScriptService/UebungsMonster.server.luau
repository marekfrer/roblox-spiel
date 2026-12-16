-- UebungsMonster.server.luau
-- Stellt beim Spielstart ein einzelnes Übungs-Monster auf die Testwiese.
-- (Später ersetzen wir das durch richtige Wellen in den Leveln.)

local MonsterBauer = require(script.Parent.MonsterBauer)

-- 15 Schritte vor dem Startpunkt, auf der Wiese (Oberkante der Wiese liegt bei Höhe 0.5)
MonsterBauer.erstellen(Vector3.new(0, 0.5, -15))
