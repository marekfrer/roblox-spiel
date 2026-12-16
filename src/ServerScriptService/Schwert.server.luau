-- Schwert.server.luau
-- Gibt jedem Spieler bei jedem (Wieder-)Erscheinen ein Schwert in die rechte Hand.
-- Das Schwert ist nur noch AUSSEHEN: Angriffe laufen über die Skills (SkillDienst.server.luau).
-- Mit jeder Schaden-Stufe wird es länger und goldener, die angelegte Waffe färbt die Klinge
-- in ihrer Seltenheitsfarbe.
-- Das Schwert ist kein "Tool" mehr, sondern mit einer Naht (Weld) an der Hand festgemacht.
-- So gibt es keine Werkzeugleiste und keine Klicks, die etwas anderes auslösen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Modelle = require(script.Parent.Modelle)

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
		spur.Color = ColorSequence.new(Color3.new(1, 1, 1), klinge.Color:Lerp(Color3.new(1, 1, 1), 0.3))
	end

	-- ECHTES 3D-MODELL (falls vorhanden): Die Teile oben werden unsichtbar, bleiben aber da
	-- (Leuchtspur und Licht hängen an der Klinge). Das Modell wird auf die gleiche Länge gebracht
	-- und wächst so mit jeder Schaden-Stufe mit.
	local aussehen = schwert:FindFirstChild("Aussehen")
	if aussehen then
		for _, name in { "Handle", "Parierstange", "Griff", "Knauf" } do
			local teil = schwert:FindFirstChild(name)
			if teil then
				teil.Transparency = 1
			end
		end
		Modelle.waffeAusrichten(aussehen, klinge, unten - 0.3 - GRIFF_LAENGE - 0.4, laenge / 2)
	end

	-- Griff-Position: Die Hand sitzt in der Mitte des Griffs (wird als Attribut gemerkt)
	schwert:SetAttribute("Griff", CFrame.new(0, unten - 0.3 - GRIFF_LAENGE / 2, 0))
	local naht = schwert:FindFirstChild("Handnaht", true)
	if naht then
		naht.C1 = schwert:GetAttribute("Griff")
	end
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

-- Baut ein neues Schwert (ein Model mit der Klinge "Handle" und angebauten Teilen)
local function schwertBauen()
	local schwert = Instance.new("Model")
	schwert.Name = "Schwert"

	local klinge = Instance.new("Part")
	klinge.Name = "Handle"
	klinge.CanCollide = false
	klinge.CanQuery = false
	klinge.CanTouch = false
	klinge.Massless = true
	klinge.Parent = schwert
	schwert.PrimaryPart = klinge

	local licht = Instance.new("PointLight")
	licht.Range = 8
	licht.Parent = klinge

	for _, teil in {
		anbauen(schwert, "Parierstange", Vector3.new(0.4, 0.3, 1.8), Color3.fromRGB(110, 85, 40), Enum.Material.Metal),
		anbauen(schwert, "Griff", Vector3.new(0.35, GRIFF_LAENGE, 0.35), Color3.fromRGB(50, 30, 20), Enum.Material.Fabric),
		anbauen(schwert, "Knauf", Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(110, 85, 40), Enum.Material.Metal),
	} do
		teil.CanQuery = false
		teil.CanTouch = false
	end

	-- Leuchtspur ("Trail") zwischen zwei Punkten der Klinge, nur während eines Schwungs an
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
	-- Leuchtspur ("Smear"): zeigt den Bogen des Schlags. Vorne hell, hinten schnell durchsichtig
	-- und schmaler, so wirkt der Hieb schnell und scharf.
	spur.Lifetime = 0.2
	spur.MinLength = 0.05
	spur.LightEmission = 1
	spur.LightInfluence = 0
	spur.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.35, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	spur.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
	spur.Enabled = false
	spur.Parent = klinge

	-- Gibt es ein Schwert-Modell (ServerStorage > Modelle > Waffen > "Schwert")? Dann kommt es dazu.
	local modell = Modelle.holen("Waffen", "Schwert")
	if modell then
		modell.Name = "Aussehen"
		modell.Parent = schwert
	end
	return schwert
end

-- Farbe der Seltenheit der angelegten Waffe (oder nil)
local function waffenFarbe(player)
	local waffe = Inventar.angelegt(player).Waffe
	local s = waffe and Einstellungen.Seltenheiten[waffe.Seltenheit]
	return s and s.Farbe
end

-- Schwert an die rechte Hand der Figur machen
local function schwertGeben(player, figur)
	local hand = figur:WaitForChild("RightHand", 5)
	local griffPunkt = hand and hand:WaitForChild("RightGripAttachment", 5)
	if not hand or not griffPunkt then
		return -- Figur ohne R15-Hand (sollte nicht vorkommen)
	end
	local alt = figur:FindFirstChild("Schwert")
	if alt then
		alt:Destroy()
	end
	local schwert = schwertBauen()
	aussehenAnpassen(schwert, player:GetAttribute("SchadenStufe") or 0, waffenFarbe(player))
	-- Wie bei einem Tool: Griffpunkt der Hand + Griff-Verschiebung des Schwerts
	local naht = Instance.new("Weld")
	naht.Name = "Handnaht"
	naht.Part0 = hand
	naht.Part1 = schwert.Handle
	naht.C0 = griffPunkt.CFrame
	naht.C1 = schwert:GetAttribute("Griff")
	naht.Parent = schwert.Handle
	schwert.Parent = figur
end

local function spielerVorbereiten(player)
	player.CharacterAdded:Connect(function(figur)
		schwertGeben(player, figur)
	end)
	if player.Character then
		task.spawn(schwertGeben, player, player.Character)
	end
	local function aktualisieren()
		local schwert = player.Character and player.Character:FindFirstChild("Schwert")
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
