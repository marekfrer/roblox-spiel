-- MonsterBauer.luau (ModuleScript)
-- Ein "Baukasten" für Monster. Andere Skripte laden ihn mit require()
-- und rufen MonsterBauer.erstellen(position) auf, um ein Monster zu bauen.
-- So steht der Bauplan nur an EINER Stelle, auch wenn später viele Monster kommen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Einstellungen = require(ReplicatedStorage.Einstellungen)

local MonsterBauer = {}

-- Baut ein Monster und stellt es an die angegebene Position (auf den Boden).
-- position = Vector3, z. B. Vector3.new(0, 0.5, -15)
function MonsterBauer.erstellen(position)
	-- Ein "Model" ist eine Gruppe von Teilen, die zusammengehören
	local monster = Instance.new("Model")
	monster.Name = "Monster"

	-- Körper: ein roter Block. Er MUSS "HumanoidRootPart" heißen,
	-- damit Roblox ihn als Mittelpunkt der Figur erkennt.
	local koerper = Instance.new("Part")
	koerper.Name = "HumanoidRootPart"
	koerper.Size = Vector3.new(4, 5, 2)
	koerper.Color = Color3.fromRGB(200, 40, 40)
	koerper.Anchored = true -- festgeklebt: das Übungs-Monster bewegt sich (noch) nicht
	koerper.Position = position + Vector3.new(0, koerper.Size.Y / 2, 0)
	koerper.Parent = monster

	-- Kopf: ein kleinerer Block oben drauf. Er MUSS "Head" heißen,
	-- denn über dem Kopf zeigt Roblox den Namen und den Lebensbalken an.
	local kopf = Instance.new("Part")
	kopf.Name = "Head"
	kopf.Size = Vector3.new(2, 2, 2)
	kopf.Color = Color3.fromRGB(150, 20, 20)
	kopf.Position = koerper.Position + Vector3.new(0, koerper.Size.Y / 2 + kopf.Size.Y / 2, 0)
	kopf.Parent = monster

	-- Ein Gesicht auf den Kopf kleben (Standard-Roblox-Gesicht)
	local gesicht = Instance.new("Decal")
	gesicht.Texture = "rbxasset://textures/face.png"
	gesicht.Face = Enum.NormalId.Front
	gesicht.Parent = kopf

	-- Kopf am Körper festmachen, damit beide zusammenbleiben
	local verbindung = Instance.new("WeldConstraint")
	verbindung.Part0 = koerper
	verbindung.Part1 = kopf
	verbindung.Parent = koerper

	-- Der "Humanoid" macht aus den Blöcken eine Figur mit Lebenspunkten
	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = Einstellungen.MonsterLeben
	humanoid.Health = Einstellungen.MonsterLeben
	humanoid.DisplayName = "Übungs-Monster"
	-- Lebensbalken immer zeigen (normalerweise erst, wenn die Figur verletzt ist)
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid.Parent = monster

	monster.PrimaryPart = koerper
	monster.Parent = workspace -- erst jetzt erscheint das Monster in der Welt
	return monster
end

return MonsterBauer
