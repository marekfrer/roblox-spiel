-- MonsterBauer.luau (ModuleScript)
-- Ein "Baukasten" für Monster. Andere Skripte laden ihn mit require()
-- und rufen MonsterBauer.erstellen(position) auf, um ein Monster zu bauen.
-- So steht der Bauplan nur an EINER Stelle, auch wenn später viele Monster kommen.
--
-- Ein Monster kann:
--   * Lebenspunkte haben (mit Lebensbalken über dem Kopf)
--   * auf den nächsten Spieler zulaufen
--   * Spieler bei Berührung verletzen
--   * beim Sterben dem Spieler, der zuletzt zugeschlagen hat, Gold geben

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Einstellungen = require(ReplicatedStorage.Einstellungen)

local MonsterBauer = {}

-- Sucht den Spieler, dessen Figur dem Punkt "position" am nächsten ist.
-- Gibt nur Spieler zurück, die näher als "maxAbstand" sind (sonst nil).
local function naechsterSpieler(position, maxAbstand)
	local bester = nil
	local besterAbstand = maxAbstand
	for _, player in Players:GetPlayers() do
		local figur = player.Character
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
		local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
		if wurzel and humanoid and humanoid.Health > 0 then
			local abstand = (wurzel.Position - position).Magnitude
			if abstand < besterAbstand then
				bester = wurzel
				besterAbstand = abstand
			end
		end
	end
	return bester
end

-- Gibt dem Spieler mit dieser UserId Gold (falls er noch im Spiel ist)
local function goldGeben(userId, menge)
	local player = userId and Players:GetPlayerByUserId(userId)
	if not player then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local gold = leaderstats and leaderstats:FindFirstChild("Gold")
	if gold then
		gold.Value += menge
	end
end

-- Baut ein Monster und stellt es an die angegebene Position (auf den Boden).
-- position = Vector3, z. B. Vector3.new(0, 0.5, -15)
-- werte (optional) = Tabelle, um einzelne Werte zu ändern, z. B. { leben = 300, farbe = Color3.fromRGB(80, 0, 120) }
--   Was nicht angegeben ist, kommt aus Einstellungen.luau.
function MonsterBauer.erstellen(position, werte)
	werte = werte or {}
	local leben = werte.leben or Einstellungen.MonsterLeben
	local schaden = werte.schaden or Einstellungen.MonsterSchaden
	local goldBelohnung = werte.gold or Einstellungen.GoldProMonster
	local farbe = werte.farbe or Color3.fromRGB(200, 40, 40)

	-- Ein "Model" ist eine Gruppe von Teilen, die zusammengehören
	local monster = Instance.new("Model")
	monster.Name = "Monster"

	-- Körper: ein Block. Er MUSS "HumanoidRootPart" heißen,
	-- damit Roblox ihn als Mittelpunkt der Figur erkennt.
	local koerper = Instance.new("Part")
	koerper.Name = "HumanoidRootPart"
	koerper.Size = Vector3.new(4, 5, 2)
	koerper.Color = farbe
	koerper.Position = position + Vector3.new(0, koerper.Size.Y / 2, 0)
	koerper.Parent = monster

	-- Kopf: ein kleinerer Block oben drauf. Er MUSS "Head" heißen,
	-- denn über dem Kopf zeigt Roblox den Namen und den Lebensbalken an.
	local kopf = Instance.new("Part")
	kopf.Name = "Head"
	kopf.Size = Vector3.new(2, 2, 2)
	kopf.Color = farbe:Lerp(Color3.new(0, 0, 0), 0.3) -- etwas dunkler als der Körper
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

	-- Der "Humanoid" macht aus den Blöcken eine Figur mit Lebenspunkten,
	-- die laufen kann (mit MoveTo)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 0.1 -- Abstand vom Boden (das Monster hat keine Beine)
	humanoid.MaxHealth = leben
	humanoid.Health = leben
	humanoid.WalkSpeed = werte.tempo or Einstellungen.MonsterTempo
	humanoid.DisplayName = werte.name or "Monster"
	-- Lebensbalken immer zeigen (normalerweise erst, wenn die Figur verletzt ist)
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	humanoid.Parent = monster

	monster.PrimaryPart = koerper
	monster.Parent = workspace -- erst jetzt erscheint das Monster in der Welt

	-- Der Server steuert das Monster (nicht ein Spieler-Gerät), das macht die Bewegung ruhiger
	koerper:SetNetworkOwner(nil)

	-- ANGRIFF: Wenn ein Spieler den Körper berührt, bekommt er Schaden.
	-- "Abklingzeit" sorgt dafür, dass der Schaden nur einmal pro Sekunde kommt.
	local letzterAngriff = 0
	koerper.Touched:Connect(function(teil)
		if humanoid.Health <= 0 then
			return
		end
		local figur = teil.Parent
		local player = Players:GetPlayerFromCharacter(figur)
		local spielerHumanoid = figur and figur:FindFirstChildOfClass("Humanoid")
		if player and spielerHumanoid and os.clock() - letzterAngriff >= Einstellungen.MonsterAbklingzeit then
			letzterAngriff = os.clock()
			spielerHumanoid:TakeDamage(schaden)
		end
	end)

	-- STERBEN: Gold an den Spieler, der zuletzt zugeschlagen hat, dann verschwinden.
	-- (Das Schwert schreibt die UserId des Angreifers in das Attribut "LetzterAngreifer".)
	humanoid.Died:Connect(function()
		goldGeben(monster:GetAttribute("LetzterAngreifer"), goldBelohnung)
		task.wait(1) -- kurz liegen lassen, damit man sieht, dass es besiegt ist
		monster:Destroy()
	end)

	-- BEWEGEN: Viermal pro Sekunde den nächsten Spieler suchen und hinlaufen.
	task.spawn(function()
		while monster.Parent and humanoid.Health > 0 do
			local ziel = naechsterSpieler(koerper.Position, Einstellungen.MonsterSichtweite)
			if ziel then
				humanoid:MoveTo(ziel.Position)
			end
			task.wait(0.25)
		end
	end)

	return monster
end

return MonsterBauer
