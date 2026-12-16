-- Schwert.server.luau
-- Gibt jedem Spieler bei jedem (Wieder-)Erscheinen ein Schwert.
-- Klick = Schlag. Getroffen wird jedes Monster, das kurz vor dem Spieler steht.
-- Mit jeder Schaden-Stufe wird das Schwert länger, goldener und leuchtet stärker.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Kampf = require(script.Parent.Kampf)

-- Aufbau des Schwerts: Klinge ("Handle") + Parierstange + Griff + Knauf.
-- Die Hand hält den Griff unterhalb der Klinge, die Spitze zeigt nach oben.
-- Den Schwung (Arm-Bewegung) macht SchwertAnimation.client.luau.

local GRIFF_LAENGE = 1.2

-- Passt Länge, Farbe und Leuchten an die Schaden-Stufe an.
-- seltenheitsFarbe (optional): Farbe der angelegten Waffe, färbt die Klinge mit ein.
local function aussehenAnpassen(schwert, stufe, seltenheitsFarbe)
	local klinge = schwert:FindFirstChild("Handle")
	if not klinge then
		return
	end
	local laenge = math.min(4 + stufe * 0.6, 12) -- jede Stufe ein Stück länger, höchstens 12
	local dicke = 0.35 + stufe * 0.03
	klinge.Size = Vector3.new(dicke, laenge, dicke * 2.2) -- flach wie eine echte Klinge

	-- Von dunklem Stahl langsam zu glühendem Gold
	local anteil = math.min(stufe / 8, 1)
	klinge.Color = Color3.fromRGB(150, 150, 160):Lerp(Color3.fromRGB(255, 190, 60), anteil)
	if seltenheitsFarbe then
		klinge.Color = klinge.Color:Lerp(seltenheitsFarbe, 0.6)
	end
	klinge.Material = if stufe >= 3 then Enum.Material.Neon else Enum.Material.Metal -- ab Stufe 3 leuchtet sie
	local licht = klinge:FindFirstChildOfClass("PointLight")
	if licht then
		licht.Brightness = stufe * 0.4
		licht.Color = klinge.Color
	end

	-- Parierstange, Griff und Knauf an das untere Ende der Klinge setzen
	local unten = -laenge / 2
	local function anbringen(name, abstand)
		local teil = schwert:FindFirstChild(name)
		local naht = teil and teil:FindFirstChild("Naht")
		if naht then
			naht.C0 = CFrame.new(0, unten - abstand, 0)
		end
	end
	anbringen("Parierstange", 0.15)
	anbringen("Griff", 0.3 + GRIFF_LAENGE / 2)
	anbringen("Knauf", 0.3 + GRIFF_LAENGE + 0.2)

	-- Leuchtspur: von der Spitze bis kurz über der Parierstange
	local oben = klinge:FindFirstChild("SpurOben")
	local spurUnten = klinge:FindFirstChild("SpurUnten")
	if oben and spurUnten then
		oben.Position = Vector3.new(0, laenge / 2, 0)
		spurUnten.Position = Vector3.new(0, unten + 0.5, 0)
	end
	local spur = klinge:FindFirstChild("Spur")
	if spur then
		spur.Color = ColorSequence.new(klinge.Color:Lerp(Color3.new(1, 1, 1), 0.4))
	end

	-- Griff-Position: Die Hand sitzt in der Mitte des Griffs
	schwert.Grip = CFrame.new(0, unten - 0.3 - GRIFF_LAENGE / 2, 0)
end

-- Baut ein Teil, das per "Naht" (Weld) an der Klinge hängt
local function anbauen(schwert, name, groesse, farbe, material)
	local teil = Instance.new("Part")
	teil.Name = name
	teil.Size = groesse
	teil.Color = farbe
	teil.Material = material
	teil.CanCollide = false
	teil.Massless = true
	teil.Parent = schwert
	local naht = Instance.new("Weld")
	naht.Name = "Naht"
	naht.Part0 = schwert.Handle
	naht.Part1 = teil
	naht.Parent = teil
	return teil
end

-- Baut ein neues Schwert (ein "Tool", also ein Gegenstand, den man in der Hand hält)
local function schwertBauen()
	local schwert = Instance.new("Tool")
	schwert.Name = "Schwert"
	schwert.CanBeDropped = false -- man soll es nicht aus Versehen fallen lassen

	-- Der "Handle" ist das Teil, das die Figur hält (muss so heißen!). Bei uns ist es die Klinge.
	local klinge = Instance.new("Part")
	klinge.Name = "Handle"
	klinge.CanCollide = false
	klinge.Massless = true
	klinge.Parent = schwert

	local licht = Instance.new("PointLight")
	licht.Range = 8
	licht.Parent = klinge

	anbauen(schwert, "Parierstange", Vector3.new(0.4, 0.3, 1.8), Color3.fromRGB(110, 85, 40), Enum.Material.Metal)
	anbauen(schwert, "Griff", Vector3.new(0.35, GRIFF_LAENGE, 0.35), Color3.fromRGB(50, 30, 20), Enum.Material.Fabric)
	anbauen(schwert, "Knauf", Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(110, 85, 40), Enum.Material.Metal)

	-- Leuchtspur ("Trail") zwischen zwei Punkten der Klinge.
	-- Sie ist aus und wird nur während des Schwungs eingeschaltet (vom Spieler-Gerät).
	local oben = Instance.new("Attachment")
	oben.Name = "SpurOben"
	oben.Parent = klinge
	local unten = Instance.new("Attachment")
	unten.Name = "SpurUnten"
	unten.Parent = klinge
	local spur = Instance.new("Trail")
	spur.Name = "Spur"
	spur.Attachment0 = oben
	spur.Attachment1 = unten
	spur.Lifetime = 0.18
	spur.LightEmission = 1
	spur.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	spur.Enabled = false
	spur.Parent = klinge

	return schwert
end

-- Farbe der Seltenheit der angelegten Waffe (oder nil)
local function waffenFarbe(player)
	local waffe = Inventar.angelegt(player).Waffe
	local s = waffe and Einstellungen.Seltenheiten[waffe.Seltenheit]
	return s and s.Farbe
end

-- Findet zu einem getroffenen Teil das Monster, zu dem es gehört (oder nil)
local function monsterVon(teil)
	local model = teil:FindFirstAncestorOfClass("Model")
	while model do
		if CollectionService:HasTag(model, "Monster") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- HITBOX: Ein unsichtbarer Kasten vor dem Spieler. Alles, was darin steckt, wird getroffen.
-- Das ist genauer als nur den Abstand zu messen: Große Monster trifft man auch am Rand,
-- und Monster hinter dem Spieler werden nicht getroffen.
local function zuschlagen(player, figur, faktor)
	local wurzel = figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return
	end
	local reichweite = Einstellungen.SchwertReichweite
	local kasten = wurzel.CFrame * CFrame.new(0, 0, -reichweite / 2) -- Mitte des Kastens vor dem Spieler
	local groesse = Vector3.new(7, 7, reichweite + 1)

	local filter = OverlapParams.new()
	filter.FilterType = Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances = { figur } -- sich selbst nicht treffen

	local schaden = Kampf.schaden(player) * faktor
	local getroffen = {} -- jedes Monster nur einmal pro Schlag
	for _, teil in workspace:GetPartBoundsInBox(kasten, groesse, filter) do
		local monster = monsterVon(teil)
		if monster and not getroffen[monster] then
			getroffen[monster] = true
			Kampf.treffen(player, monster, schaden, wurzel.Position, if faktor > 1 then 45 else 25)
		end
	end
end

-- Gibt dem Spieler ein Schwert in den Rucksack (die Leiste unten am Bildschirm)
local function schwertGeben(player, figur)
	local schwert = schwertBauen()
	aussehenAnpassen(schwert, player:GetAttribute("SchadenStufe") or 0, waffenFarbe(player))
	local bereit = true -- darf gerade zugeschlagen werden?

	-- COMBO: Schläge kurz hintereinander zählen hoch (1, 2, 3). Der 3. Schlag ist ein starkes Finale.
	local combo = 0
	local letzterSchlag = 0

	-- "Activated" passiert, wenn der Spieler mit dem Schwert in der Hand klickt
	schwert.Activated:Connect(function()
		if not bereit then
			return
		end
		bereit = false

		local jetzt = os.clock()
		combo = if jetzt - letzterSchlag < Einstellungen.ComboZeit then (combo % 3) + 1 else 1
		letzterSchlag = jetzt
		local faktor = if combo == 3 then Einstellungen.ComboFinaleFaktor else 1

		-- Kurz warten, bis der Arm (Animation auf dem Spieler-Gerät) unten angekommen ist
		task.wait(0.12)
		zuschlagen(player, figur, faktor)

		-- Angriffstempo verkürzt die Pause (1.2 = 20 % schneller)
		local tempo = player:GetAttribute("W_Angriffstempo") or 1
		task.wait(Einstellungen.SchwertAbklingzeit / tempo)
		bereit = true
	end)

	schwert.Parent = player:WaitForChild("Backpack")
	-- Gleich in die Hand nehmen (die Roblox-Werkzeugleiste ist ausgeblendet)
	local humanoid = figur:WaitForChild("Humanoid", 5)
	if humanoid then
		humanoid:EquipTool(schwert)
	end
end

-- Sucht das Schwert des Spielers (in der Hand oder im Rucksack)
local function schwertFinden(player)
	local figur = player.Character
	local backpack = player:FindFirstChild("Backpack")
	return (figur and figur:FindFirstChild("Schwert")) or (backpack and backpack:FindFirstChild("Schwert"))
end

local function spielerVorbereiten(player)
	-- Jedes Mal, wenn die Figur erscheint (auch nach dem Sterben), ein neues Schwert
	player.CharacterAdded:Connect(function(figur)
		schwertGeben(player, figur)
	end)
	if player.Character then
		schwertGeben(player, player.Character)
	end

	-- Schaden-Upgrade gekauft, andere Waffe angelegt oder Spielstand geladen?
	-- Dann ändert sich das Schwert sofort.
	local function aktualisieren()
		local schwert = schwertFinden(player)
		if schwert then
			aussehenAnpassen(schwert, player:GetAttribute("SchadenStufe") or 0, waffenFarbe(player))
		end
	end
	player:GetAttributeChangedSignal("SchadenStufe"):Connect(aktualisieren)
	player:GetAttributeChangedSignal("Ausruestung"):Connect(aktualisieren)
	player:GetAttributeChangedSignal("Inventar"):Connect(aktualisieren)
end

Players.PlayerAdded:Connect(spielerVorbereiten)
for _, player in Players:GetPlayers() do
	spielerVorbereiten(player)
end
