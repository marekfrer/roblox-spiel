-- Kampf.luau (ModuleScript)
-- Gemeinsame Kampf-Regeln für Schwert, Fähigkeiten und Monster:
--   * wie viel Schaden ein Spieler macht (mit kritischen Treffern und Lebensraub)
--   * was bei einem Treffer auf ein Monster passiert (Zahl, Rückstoß)
--   * wie viel Schaden ein Spieler bekommt (Rüstung, Ausweichrolle)

local Einstellungen = require(game:GetService("ReplicatedStorage").Einstellungen)
local Effekte = require(script.Parent.Effekte)

local Kampf = {}

-- Grundschaden pro Schlag (ausgerechnet in Werte.luau, steht im Attribut "W_Schaden")
function Kampf.schaden(player)
	return player:GetAttribute("W_Schaden") or Einstellungen.SchwertSchaden
end

-- Trifft ein Monster: würfelt einen kritischen Treffer, zieht Leben ab,
-- zeigt die Zahl, schubst das Monster weg und gibt dem Spieler Lebensraub.
-- von = Position, von der der Schlag kommt (für die Richtung des Rückstoßes)
function Kampf.treffen(player, monster, schaden, von, rueckstoss)
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	local wurzel = monster:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		return
	end

	-- Kritischer Treffer?
	local krit = math.random() * 100 < (player:GetAttribute("W_Krit") or Einstellungen.GrundKrit)
	if krit then
		schaden *= Einstellungen.KritFaktor
	end
	-- Ein bisschen Zufall (90 % bis 110 %), dann wirken die Zahlen lebendiger
	schaden = math.max(1, math.floor(schaden * (0.9 + math.random() * 0.2)))

	monster:SetAttribute("LetzterAngreifer", player.UserId) -- merken, wer zugeschlagen hat (für Gold, Beute, Erfahrung)
	humanoid:TakeDamage(schaden)
	Effekte.schadenszahl(monster:FindFirstChild("Head") or wurzel, schaden, krit)

	-- Lebensraub: ein Teil des Schadens heilt den Spieler
	local raub = player:GetAttribute("W_Lebensraub") or 0
	local figur = player.Character
	local spielerHumanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if raub > 0 and spielerHumanoid and spielerHumanoid.Health > 0 then
		spielerHumanoid.Health = math.min(spielerHumanoid.MaxHealth, spielerHumanoid.Health + schaden * raub / 100)
	end

	-- Rückstoß: Das Monster wird ein Stück weggeschubst (schwere Monster und Bosse nicht)
	local weg = wurzel.Position - von
	weg = Vector3.new(weg.X, 0, weg.Z)
	if weg.Magnitude > 0.01 and not monster:GetAttribute("Schwer") then
		wurzel:ApplyImpulse((weg.Unit * (rueckstoss or 25) + Vector3.new(0, 8, 0)) * wurzel.AssemblyMass)
	end
end

-- Ein Monster trifft einen Spieler. Rüstung verringert den Schaden,
-- während der Ausweichrolle passiert gar nichts. Gibt den echten Schaden zurück.
function Kampf.spielerTreffen(player, schaden)
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return 0
	end
	if (player:GetAttribute("UnverwundbarBis") or 0) > workspace:GetServerTimeNow() then
		return 0 -- ausgewichen!
	end
	local schutz = player:GetAttribute("W_Schutz") or 0
	local echt = math.max(1, math.floor(schaden * (1 - schutz)))
	humanoid:TakeDamage(echt)
	return echt
end

return Kampf
