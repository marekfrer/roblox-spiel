-- Kampf.luau (ModuleScript)
-- Gemeinsame Kampf-Regeln für Schwert und Fähigkeiten:
-- wie viel Schaden ein Spieler macht und was bei einem Treffer passiert.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage.Upgrades)
local Inventar = require(ReplicatedStorage.Inventar)
local Effekte = require(script.Parent.Effekte)

local Kampf = {}

-- Schaden pro Schlag = Grundschaden mit Upgrades + Bonus der angelegten Waffe
function Kampf.schaden(player)
	return Upgrades.schaden(player:GetAttribute("SchadenStufe") or 0) + Inventar.bonus(player)
end

-- Trifft ein Monster: Schaden, Schadenszahl, Rückstoß.
-- von = Position, von der der Schlag kommt (für die Richtung des Rückstoßes)
function Kampf.treffen(player, monster, schaden, von, rueckstoss)
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	local wurzel = monster:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		return
	end
	schaden = math.floor(schaden)
	monster:SetAttribute("LetzterAngreifer", player.UserId) -- merken, wer zugeschlagen hat (für Gold und Beute)
	humanoid:TakeDamage(schaden)
	Effekte.schadenszahl(monster:FindFirstChild("Head") or wurzel, schaden)

	-- Rückstoß: Das Monster wird ein Stück weggeschubst (Bosse kaum, siehe "Schwer")
	local weg = wurzel.Position - von
	weg = Vector3.new(weg.X, 0, weg.Z)
	if weg.Magnitude > 0.01 and not monster:GetAttribute("Schwer") then
		wurzel:ApplyImpulse((weg.Unit * (rueckstoss or 25) + Vector3.new(0, 8, 0)) * wurzel.AssemblyMass)
	end
end

return Kampf
