-- ModellLader.server.luau (Script)
-- Lädt beim Serverstart alle Modelle aus ModellListe.luau im Hintergrund vor,
-- damit Monster und Deko später sofort ihr 3D-Aussehen haben.
-- Wer ein Modell braucht, bevor es fertig ist, wartet kurz darauf (siehe Modelle.holen).

local Modelle = require(script.Parent.Modelle)

task.spawn(function()
	Modelle.allesVorladen(20)
end)
