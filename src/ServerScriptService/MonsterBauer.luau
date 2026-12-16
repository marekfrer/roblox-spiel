-- MonsterBauer.luau (ModuleScript)
-- Ein "Baukasten" für Monster. Andere Skripte laden ihn mit require()
-- und rufen MonsterBauer.erstellen(position, levelWerte, ordner) auf, um ein Monster zu bauen.
-- So steht der Bauplan nur an EINER Stelle, auch wenn später viele Monster kommen.
--
-- Ein Monster kann:
--   * Lebenspunkte haben (mit eigenem Namensschild und Lebensbalken über dem Kopf)
--   * auf den nächsten Spieler zulaufen
--   * sichtbar ausholen und dann zuschlagen (wer rechtzeitig weggeht oder rollt, wird nicht getroffen)
--   * als Elite besondere Eigenschaften haben (schnell, zäh, wuchtig, vampirisch, glühend)
--   * beim Sterben dem Spieler, der zuletzt zugeschlagen hat, Gold, Erfahrung und manchmal ein Item geben

local CollectionService = game:GetService("CollectionService") -- verteilt "Etiketten" (Tags) an Dinge
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Beute = require(script.Parent.Beute)
local Effekte = require(script.Parent.Effekte)
local Kampf = require(script.Parent.Kampf)
local Charakter = require(script.Parent.Charakter)

-- Farben der Namen über den Monstern: normal, magisch (blau), selten (gelb), Boss (orange)
local NAMENSFARBE = {
	[1] = Color3.fromRGB(230, 225, 215),
	[2] = Color3.fromRGB(110, 150, 255),
	[3] = Color3.fromRGB(255, 220, 80),
	Boss = Color3.fromRGB(255, 130, 40),
}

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
-- position   = Vector3, wo es stehen soll (Höhe = Oberkante des Bodens)
-- levelWerte = ein Eintrag aus Einstellungen.Level (Leben, Schaden, Farbe … des Monsters)
-- ordner     = wo das Monster in der Welt abgelegt wird (z. B. der Ordner eines Laufs)
function MonsterBauer.erstellen(position, levelWerte, ordner)
	local leben = levelWerte.MonsterLeben
	local schaden = levelWerte.MonsterSchaden
	local goldBelohnung = levelWerte.GoldProMonster
	local farbe = levelWerte.MonsterFarbe
	local g = levelWerte.Groesse or 1 -- Größe: 1 = normal, 2 = doppelt so groß (Boss)

	-- Ein "Model" ist eine Gruppe von Teilen, die zusammengehören
	local monster = Instance.new("Model")
	monster.Name = "Monster"

	-- Körper: ein Block. Er MUSS "HumanoidRootPart" heißen,
	-- damit Roblox ihn als Mittelpunkt der Figur erkennt.
	local koerper = Instance.new("Part")
	koerper.Name = "HumanoidRootPart"
	koerper.Size = Vector3.new(3, 4, 2) * g
	koerper.Color = farbe
	koerper.Material = Enum.Material.Rock -- rau und düster
	koerper.Position = position + Vector3.new(0, koerper.Size.Y / 2 + 0.1, 0)
	koerper.Parent = monster

	-- Baut ein Körperteil, das mit einem "Gelenk" (Motor6D) am Körper hängt.
	-- Gelenke kann das Spieler-Gerät bewegen: So entstehen die Animationen
	-- (Arme schwingen, Kopf wackelt), siehe MonsterAnimation.client.luau.
	-- gelenkPos = wo am Körper das Gelenk sitzt, teilPos = wo am Teil
	local function koerperteil(name, groesse, gelenkPos, teilPos, teilFarbe)
		local teil = Instance.new("Part")
		teil.Name = name
		-- Alles mit der Größe "g" malnehmen, dann passt es auch bei großen Monstern
		groesse *= g
		gelenkPos *= g
		teilPos *= g
		teil.Size = groesse
		teil.Color = teilFarbe
		teil.Material = Enum.Material.Rock
		teil.CanCollide = false
		teil.Massless = true -- wiegt nichts, damit das Monster nicht umkippt
		teil.CFrame = koerper.CFrame * CFrame.new(gelenkPos) * CFrame.new(teilPos):Inverse()
		teil.Parent = monster

		local gelenk = Instance.new("Motor6D")
		gelenk.Name = name .. "Gelenk"
		gelenk.Part0 = koerper
		gelenk.Part1 = teil
		gelenk.C0 = CFrame.new(gelenkPos)
		gelenk.C1 = CFrame.new(teilPos)
		gelenk.Parent = koerper
		return teil
	end

	local dunkler = farbe:Lerp(Color3.new(0, 0, 0), 0.35)

	-- Kopf: Er MUSS "Head" heißen, denn darüber zeigt Roblox Namen und Lebensbalken.
	-- Gelenk oben auf dem Körper, der Kopf sitzt mit seiner Unterseite darauf.
	local kopf = koerperteil("Head", Vector3.new(2, 2, 2), Vector3.new(0, 2, 0), Vector3.new(0, -1, 0), dunkler)

	-- Zwei Arme: Gelenk an der Schulter (oben seitlich), Arm hängt nach unten
	koerperteil("ArmL", Vector3.new(1, 3.5, 1), Vector3.new(-2, 1.5, 0), Vector3.new(0, 1.5, 0), dunkler)
	koerperteil("ArmR", Vector3.new(1, 3.5, 1), Vector3.new(2, 1.5, 0), Vector3.new(0, 1.5, 0), dunkler)

	-- Glühende Augen statt Gesicht
	for _, x in { -0.45, 0.45 } do
		local auge = Instance.new("Part")
		auge.Name = "Auge"
		auge.Size = Vector3.new(0.45, 0.25, 0.1) * g
		auge.Color = levelWerte.AugenFarbe or Color3.fromRGB(255, 60, 30)
		auge.Material = Enum.Material.Neon
		auge.CanCollide = false
		auge.Massless = true
		auge.CFrame = kopf.CFrame * CFrame.new(x * g, 0.2 * g, -1.01 * g)
		auge.Parent = monster
		local kleber = Instance.new("WeldConstraint")
		kleber.Part0 = kopf
		kleber.Part1 = auge
		kleber.Parent = auge
	end

	-- Der "Humanoid" macht aus den Blöcken eine Figur mit Lebenspunkten,
	-- die laufen kann (mit MoveTo)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 0.1 -- Abstand vom Boden (das Monster hat keine Beine)
	humanoid.MaxHealth = leben
	humanoid.Health = leben
	humanoid.WalkSpeed = levelWerte.MonsterTempo
	humanoid.DisplayName = levelWerte.MonsterName
	-- Den normalen Roblox-Namen ausblenden, wir bauen unten ein eigenes, schöneres Schild
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false -- beim Sterben nicht zerfallen, sondern sich auflösen (Animation)
	humanoid.Parent = monster

	-- Bosse: werden kaum weggeschubst und bekommen einen großen Lebensbalken (Oberflaeche.client.luau)
	if levelWerte.Boss then
		monster:SetAttribute("Boss", true)
		monster:SetAttribute("Schwer", true)
	end

	local elite = levelWerte.Elite -- nil, 2 (magisch) oder 3 (selten)
	local eliteMods = levelWerte.EliteMods or {}
	if elite then
		monster:SetAttribute("Elite", elite) -- das Gerät gibt Elite-Monstern einen farbigen Umriss
	end

	-- NAMENSSCHILD mit Lebensbalken über dem Kopf
	local schild = Instance.new("BillboardGui")
	schild.Name = "Namensschild"
	schild.Size = UDim2.fromOffset(170, if #eliteMods > 0 then 46 else 30)
	schild.StudsOffset = Vector3.new(0, 2.2 * g, 0)
	schild.MaxDistance = 70
	schild.AlwaysOnTop = true
	schild.Parent = kopf

	local namensFarbe = if levelWerte.Boss then NAMENSFARBE.Boss else (NAMENSFARBE[elite or 1])
	local nameText = Instance.new("TextLabel")
	nameText.Size = UDim2.new(1, 0, 0, 18)
	nameText.BackgroundTransparency = 1
	nameText.Font = Enum.Font.Fantasy
	nameText.TextSize = 16
	nameText.TextColor3 = namensFarbe
	nameText.TextStrokeTransparency = 0.2
	nameText.Text = levelWerte.MonsterName
	nameText.Parent = schild

	if #eliteMods > 0 then
		local modText = Instance.new("TextLabel")
		modText.Size = UDim2.new(1, 0, 0, 14)
		modText.Position = UDim2.fromOffset(0, 18)
		modText.BackgroundTransparency = 1
		modText.Font = Enum.Font.Gotham
		modText.TextSize = 12
		modText.TextColor3 = Color3.fromRGB(200, 190, 180)
		modText.TextStrokeTransparency = 0.3
		modText.Text = table.concat(eliteMods, " · ")
		modText.Parent = schild
	end

	if not levelWerte.Boss then -- Bosse haben den großen Balken oben am Bildschirm
		local balkenRahmen = Instance.new("Frame")
		balkenRahmen.AnchorPoint = Vector2.new(0.5, 1)
		balkenRahmen.Position = UDim2.fromScale(0.5, 1)
		balkenRahmen.Size = UDim2.new(0.8, 0, 0, 7)
		balkenRahmen.BackgroundColor3 = Color3.fromRGB(20, 10, 10)
		balkenRahmen.BorderSizePixel = 0
		balkenRahmen.Parent = schild
		local balken = Instance.new("Frame")
		balken.Size = UDim2.fromScale(1, 1)
		balken.BackgroundColor3 = Color3.fromRGB(190, 30, 30)
		balken.BorderSizePixel = 0
		balken.Parent = balkenRahmen
		humanoid.HealthChanged:Connect(function(jetzt)
			balken.Size = UDim2.fromScale(math.clamp(jetzt / humanoid.MaxHealth, 0, 1), 1)
		end)
	end

	monster.PrimaryPart = koerper
	-- Etikett "Monster" ankleben: So findet das Schwert alle Monster, egal in welchem Ordner
	CollectionService:AddTag(monster, "Monster")
	monster.Parent = ordner -- erst jetzt erscheint das Monster in der Welt

	-- Der Server steuert das Monster (nicht ein Spieler-Gerät), das macht die Bewegung ruhiger
	koerper:SetNetworkOwner(nil)

	-- STERBEN: Gold an den Spieler, der zuletzt zugeschlagen hat, dann verschwinden.
	-- (Das Schwert schreibt die UserId des Angreifers in das Attribut "LetzterAngreifer".)
	humanoid.Died:Connect(function()
		local angreiferId = monster:GetAttribute("LetzterAngreifer")
		goldGeben(angreiferId, goldBelohnung)
		-- Mit etwas Glück fällt eine Waffe heraus (Bosse: immer, siehe BeuteChance)
		local angreifer = angreiferId and Players:GetPlayerByUserId(angreiferId)
		if angreifer then
			-- Besiegte Monster zählen (füllt den Heiltrank wieder auf, siehe Faehigkeiten.server.luau)
			angreifer:SetAttribute("Kills", (angreifer:GetAttribute("Kills") or 0) + 1)
			-- Erfahrung: stärkere Monster geben mehr
			local erfahrung = math.ceil(leben / 8) * (levelWerte.ErfahrungFaktor or 1)
			Charakter.erfahrungGeben(angreifer, erfahrung)
		end
		local chance = levelWerte.BeuteChance or Einstellungen.BeuteChance
		if angreifer and math.random() < chance then
			local boden = koerper.Position - Vector3.new(0, koerper.Size.Y / 2, 0)
			Beute.fallenLassen(boden, levelWerte.Nummer or 1, angreifer, levelWerte.MindestSeltenheit)
		end
		task.wait(1.2) -- Zeit für die Sterbe-Animation auf dem Spieler-Gerät
		monster:Destroy()
	end)

	-- BEWEGEN UND ANGREIFEN: Viermal pro Sekunde den nächsten Spieler suchen und hinlaufen.
	-- Ist er ganz nah (berührt fast den Körper), bekommt er Schaden,
	-- aber höchstens einmal pro "MonsterAbklingzeit" Sekunden.
	task.spawn(function()
		local letzterAngriff = 0
		local letzterStampf = os.clock()
		local reichweite = 3 + koerper.Size.Z / 2 -- so nah muss der Spieler sein, damit es trifft
		while monster.Parent and humanoid.Health > 0 do
			local ziel = naechsterSpieler(koerper.Position, Einstellungen.MonsterSichtweite)
			if ziel then
				humanoid:MoveTo(ziel.Position)
				local abstand = (ziel.Position - koerper.Position).Magnitude
				if abstand < reichweite and os.clock() - letzterAngriff >= Einstellungen.MonsterAbklingzeit then
					letzterAngriff = os.clock()
					-- AUSHOLEN: Arme hoch (das Spieler-Gerät sieht das Attribut und spielt die Animation),
					-- stehen bleiben und kurz warten. In dieser Zeit kann der Spieler ausweichen.
					monster:SetAttribute("Angriff", workspace:GetServerTimeNow())
					humanoid:MoveTo(koerper.Position)
					task.wait(Einstellungen.MonsterAusholZeit)
					-- ZUSCHLAGEN: Trifft nur, wenn der Spieler noch nah UND vor dem Monster ist (Hitbox)
					local spieler = Players:GetPlayerFromCharacter(ziel.Parent)
					if spieler and humanoid.Health > 0 and ziel.Parent then
						local richtung = ziel.Position - koerper.Position
						local flach = Vector3.new(richtung.X, 0, richtung.Z)
						local vorne = flach.Magnitude < 1 or koerper.CFrame.LookVector:Dot(flach.Unit) > -0.2
						if flach.Magnitude < reichweite + 1 and vorne then
							local echt = Kampf.spielerTreffen(spieler, schaden)
							-- Vampirisch: heilt sich um den Schaden
							if echt > 0 and table.find(eliteMods, "Vampirisch") then
								humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + echt)
							end
						end
					end
				end
			end
			-- BOSS-STAMPFER: alle 5 Sekunden, wenn ein Spieler in der Nähe ist,
			-- holt der Boss aus und schlägt auf den Boden. Wer im Ring steht, bekommt Schaden.
			if levelWerte.Boss and ziel and os.clock() - letzterStampf > 5
				and (ziel.Position - koerper.Position).Magnitude < 18 then
				letzterStampf = os.clock()
				monster:SetAttribute("Angriff", workspace:GetServerTimeNow()) -- Arme hoch (Animation)
				task.wait(0.6) -- Zeit zum Ausweichen!
				if humanoid.Health > 0 then
					local boden = koerper.Position - Vector3.new(0, koerper.Size.Y / 2 - 0.2, 0)
					Effekte.ring(boden, 16, Color3.fromRGB(255, 60, 30))
					for _, player in Players:GetPlayers() do
						local figur = player.Character
						local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
						local spielerHumanoid = figur and figur:FindFirstChildOfClass("Humanoid")
						if wurzel and spielerHumanoid and (wurzel.Position - boden).Magnitude < 16 then
							Kampf.spielerTreffen(player, schaden * 1.5)
						end
					end
				end
			end
			task.wait(0.25)
		end
	end)

	-- GLÜHEND: brennt jede Sekunde alle Spieler in der Nähe
	if table.find(eliteMods, "Glühend") then
		local glut = Instance.new("Fire")
		glut.Size = 4 * g
		glut.Color = Color3.fromRGB(255, 100, 20)
		glut.Parent = koerper
		task.spawn(function()
			while monster.Parent and humanoid.Health > 0 do
				task.wait(1)
				for _, player in Players:GetPlayers() do
					local wurzel = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					if wurzel and (wurzel.Position - koerper.Position).Magnitude < 9 then
						Kampf.spielerTreffen(player, schaden * 0.25)
					end
				end
			end
		end)
	end

	return monster
end

return MonsterBauer
