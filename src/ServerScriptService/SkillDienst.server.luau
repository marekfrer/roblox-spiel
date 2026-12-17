-- SkillDienst.server.luau
-- Führt die Skills aus, die der Spieler über die Leiste auslöst (siehe Leiste.client.luau),
-- dazu Ausweichrolle und Tränke. Außerdem: Skills auf die Leiste legen und Verstärkungen einsetzen.
--
-- So läuft ein Skill ab:
--   1. Das Gerät schickt "Skill" mit Platz-Nummer (1–6), Blickrichtung und Zielpunkt.
--   2. Der Server prüft: lebt der Spieler, ist er in einem Gebiet, liegt der Skill auf dem Platz,
--      ist er abgeklungen, reicht das Mana?
--   3. Der Server rechnet die Skill-Werte aus (Stufe + Verstärkungen) und lässt den Skill wirken.
--      Den Schaden macht Kampf.treffen. Animation und Ton macht das Gerät sofort selbst.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Skills = require(ReplicatedStorage.Skills)
local Edelsteine = require(ReplicatedStorage.Edelsteine)
local Kampf = require(script.Parent.Kampf)
local Effekte = require(script.Parent.Effekte)

local Remotes = ReplicatedStorage.Remotes

local abklingen = {} -- abklingen[player][skillId] = Zeitpunkt, ab dem der Skill wieder geht
local beschaeftigt = {} -- beschaeftigt[player] = Zeitpunkt, bis zu dem der letzte Skill noch läuft
local combo = {} -- combo[player] = { zahl, zeit }
local letzteRolle = {}
local letzterTrank = {}

local function jetzt()
	return os.clock()
end

local function lebendeFigur(player)
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if humanoid and wurzel and humanoid.Health > 0 then
		return figur, humanoid, wurzel
	end
	return nil
end

-- Alle Monster, deren Rand innerhalb von "radius" um "mitte" liegt
local function monsterImUmkreis(mitte, radius)
	local liste = {}
	for _, monster in CollectionService:GetTagged("Monster") do
		local wurzel = monster:FindFirstChild("HumanoidRootPart")
		local humanoid = monster:FindFirstChildOfClass("Humanoid")
		if wurzel and humanoid and humanoid.Health > 0 then
			local d = wurzel.Position - mitte
			local abstand = Vector3.new(d.X, d.Y * 0.5, d.Z).Magnitude - wurzel.Size.X / 2
			if abstand <= radius then
				table.insert(liste, monster)
			end
		end
	end
	return liste
end

-- Alle Monster in einem Kasten (Hitbox)
local function monsterImKasten(cframe, groesse, ausschluss)
	local filter = OverlapParams.new()
	filter.FilterType = Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances = ausschluss
	local gefunden, liste = {}, {}
	for _, teil in workspace:GetPartBoundsInBox(cframe, groesse, filter) do
		local monster = Kampf.monsterVon(teil)
		if monster and not gefunden[monster] then
			gefunden[monster] = true
			table.insert(liste, monster)
		end
	end
	return liste
end

-- Waagerechte Richtung (ohne hoch/runter)
local function flach(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else Vector3.new(0, 0, -1)
end

-- Bodenhöhe unter einem Punkt (für Effekte am Boden)
local function bodenUnter(position, ausschluss)
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances = ausschluss
	local treffer = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), filter)
	return if treffer then treffer.Position else position - Vector3.new(0, 3, 0)
end

local function ausschlussListe(figur)
	local liste = { figur }
	for _, name in { "Effekte", "Beute", "Geschosse" } do
		local o = workspace:FindFirstChild(name)
		if o then
			table.insert(liste, o)
		end
	end
	return liste
end

local geschossOrdner = Instance.new("Folder")
geschossOrdner.Name = "Geschosse"
geschossOrdner.Parent = workspace

---------------------------------------------------------------------
-- GLUTWÄNDE: aktive Wände merken (Geschosse, die hindurchfliegen, nehmen Glut mit)
---------------------------------------------------------------------
local waende = {} -- { { teil, player, w, bis } }

local function inGlutwall(position)
	for _, wand in waende do
		if wand.teil.Parent and Effekte.inFlaeche(wand.teil, position) and math.abs(position.Y - wand.teil.Position.Y) < 6 then
			return true
		end
	end
	return false
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local t = jetzt()
		for i = #waende, 1, -1 do
			local wand = waende[i]
			if t > wand.bis or not wand.teil.Parent or not wand.player.Parent then
				table.remove(waende, i)
			else
				for _, monster in CollectionService:GetTagged("Monster") do
					local wurzel = monster:FindFirstChild("HumanoidRootPart")
					if wurzel and Effekte.inFlaeche(wand.teil, wurzel.Position) then
						Kampf.treffen(wand.player, monster, wand.w, { Rueckstoss = 0 })
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- DIE SKILL-ARTEN
---------------------------------------------------------------------
local Arten = {}

-- Nachhall: Flächen wirken nach 0,5 Sekunden ein zweites Mal
-- (Nachhall I mit halbem Schaden, Nachhall III mit 80 %, siehe Skills.luau)
local function mitNachhall(w, wirkung)
	wirkung(1)
	if w.Nachhall then
		task.delay(0.5, function()
			wirkung(w.NachhallFaktor or 0.5)
		end)
	end
end

function Arten.Hieb(player, w, figur, wurzel, tempo)
	local c = combo[player] or { zahl = 0, zeit = 0 }
	c.zahl = if jetzt() - c.zeit < 1.0 + w.Dauer / tempo then (c.zahl % 3) + 1 else 1
	c.zeit = jetzt()
	combo[player] = c
	local finale = c.zahl == 3
	Effekte.schwung(player, "Hieb", c.zahl, tempo, w) -- Leuchtbögen für die anderen Spieler
	task.wait(0.12 / tempo) -- bis der Arm unten ist
	if not lebendeFigur(player) then
		return
	end
	local reichweite = w.Reichweite
	local kasten = wurzel.CFrame * CFrame.new(0, 0, -reichweite / 2)
	for _, monster in monsterImKasten(kasten, Vector3.new(7, 7, reichweite + 1), ausschlussListe(figur)) do
		Kampf.treffen(player, monster, w, {
			Faktor = if finale then w.ComboFaktor else 1,
			WuchtExtra = if finale then w.ComboWucht else 1,
			Schwer = finale,
			Von = wurzel.Position,
			Rueckstoss = if finale then 40 else 18,
		})
	end
end

function Arten.Wirbel(player, w, figur, wurzel)
	Effekte.schwung(player, "Wirbel", 1, 1, w)
	task.wait(0.1)
	mitNachhall(w, function(faktor)
		local mitte = wurzel.Position
		for _, monster in monsterImUmkreis(mitte, w.Radius) do
			Kampf.treffen(player, monster, w, { Faktor = faktor, Von = mitte, Rueckstoss = 35 })
		end
		Effekte.ring(bodenUnter(mitte, ausschlussListe(figur)) + Vector3.new(0, 0.2, 0), w.Radius, Color3.fromRGB(255, 200, 120))
	end)
end

function Arten.Stoss(player, w, figur, wurzel, tempo)
	local richtung = flach(wurzel.CFrame.LookVector)
	Effekte.schwung(player, "Stoss", 1, tempo, w)
	task.wait(w.Aushol / tempo)
	if not lebendeFigur(player) then
		return
	end
	local punkt = bodenUnter(wurzel.Position + richtung * w.Abstand, ausschlussListe(figur))
	mitNachhall(w, function(faktor)
		for _, monster in monsterImUmkreis(punkt + Vector3.new(0, 2, 0), w.Radius) do
			Kampf.treffen(player, monster, w, { Faktor = faktor, Von = wurzel.Position, Rueckstoss = 30, Schwer = true })
		end
		-- Boden bricht in X-Form auf: Scherben, Staub, Glut, Lichtblitz (baut jedes Gerät selbst).
		-- Der Nachhall (faktor 0.5) macht eine kleinere Version.
		Effekte.bodenbruch(punkt, richtung, w.Radius, w.Elemente, faktor >= 1)
	end)
end

function Arten.Sprint(player, w, figur, wurzel)
	Effekte.schwung(player, "Sprint", 1, 1, w)
	local start = wurzel.Position
	local richtung = flach(wurzel.CFrame.LookVector)
	task.wait(0.15)
	local kasten = CFrame.lookAt(start, start + richtung) * CFrame.new(0, 0, -w.Strecke / 2)
	for _, monster in monsterImKasten(kasten, Vector3.new(7, 7, w.Strecke + 2), ausschlussListe(figur)) do
		Kampf.treffen(player, monster, w, { Von = start, Rueckstoss = 25 })
	end
end

-- Ein Geschoss fliegt los. Gibt nichts zurück, läuft von selbst.
-- art = "Explosion" (Glutgeschoss) oder "Lanze" (fährt durch Gegner)
local function geschossFliegen(player, w, figur, start, richtung, art, faktor, getroffen, ketten)
	local farbe = Skills.ElementFarben[next(w.Elemente)] or Color3.fromRGB(255, 140, 40)
	local kugel = Instance.new("Part")
	kugel.Shape = if art == "Lanze" then Enum.PartType.Block else Enum.PartType.Ball
	kugel.Size = if art == "Lanze" then Vector3.new(0.4, 0.4, 3.5) else Vector3.new(1.2, 1.2, 1.2)
	kugel.Material = Enum.Material.Neon
	kugel.Color = farbe
	kugel.Anchored = true
	kugel.CanCollide = false
	kugel.CanQuery = false
	kugel.CanTouch = false
	kugel.CFrame = CFrame.lookAt(start, start + richtung)
	kugel.Parent = geschossOrdner
	-- Bewegtes Licht: Das Geschoss beleuchtet Boden und Wände, an denen es vorbeifliegt
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = 16
	licht.Brightness = 3
	licht.Shadows = true
	licht.Parent = kugel
	Effekte.geschossSchmuck(kugel, farbe, next(w.Elemente))

	local ausschluss = ausschlussListe(figur)
	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Exclude
	filter.FilterDescendantsInstances = ausschluss
	getroffen = getroffen or {}
	local durchschlag = w.Durchschlag + (if art == "Lanze" then 999 else 0)
	local zusatzGlut = nil
	local geflogen = 0
	local tempo = w.Tempo or 90

	-- Springfunke: vom Treffer aus zum nächsten anderen Gegner weiterfliegen
	local function weiterSpringen(punkt)
		if (ketten or 0) <= 0 then
			return
		end
		local bester, besterAbstand = nil, 30
		for _, monster in CollectionService:GetTagged("Monster") do
			local mw = monster:FindFirstChild("HumanoidRootPart")
			local mh = monster:FindFirstChildOfClass("Humanoid")
			if mw and mh and mh.Health > 0 and not getroffen[monster] then
				local d = (mw.Position - punkt).Magnitude
				if d < besterAbstand then
					bester, besterAbstand = mw, d
				end
			end
		end
		if bester then
			local neueRichtung = (bester.Position - punkt).Unit
			task.defer(geschossFliegen, player, w, figur, punkt + neueRichtung * 1.5, neueRichtung, art, faktor * 0.8, getroffen, ketten - 1)
		end
	end

	local function explodieren(punkt)
		local radius = w.Radius or 4
		for _, monster in monsterImUmkreis(punkt, radius) do
			getroffen[monster] = true
			Kampf.treffen(player, monster, w, { Faktor = faktor, Von = punkt, Rueckstoss = 25, ZusatzGlut = zusatzGlut })
		end
		Effekte.explosion(punkt, radius, farbe, next(w.Elemente))
		if w.Nachhall then
			task.delay(0.5, function()
				for _, monster in monsterImUmkreis(punkt, radius) do
					Kampf.treffen(player, monster, w, { Faktor = faktor * (w.NachhallFaktor or 0.5), Von = punkt, ZusatzGlut = zusatzGlut })
				end
				Effekte.explosion(punkt, radius * 0.8, farbe, next(w.Elemente))
			end)
		end
	end

	local verbindung
	verbindung = RunService.Heartbeat:Connect(function(dt)
		if not kugel.Parent then
			verbindung:Disconnect()
			return
		end
		local schritt = richtung * tempo * dt
		local treffer = workspace:Raycast(kugel.Position, schritt, filter)
		if treffer then
			local monster = Kampf.monsterVon(treffer.Instance)
			if monster and not getroffen[monster] then
				if art == "Lanze" then
					getroffen[monster] = true
					Kampf.treffen(player, monster, w, { Faktor = faktor, Von = kugel.Position, Rueckstoss = 10, ZusatzGlut = zusatzGlut })
				else
					explodieren(treffer.Position)
				end
				weiterSpringen(treffer.Position)
				ketten = 0 -- nur einmal springen pro Geschoss
				if durchschlag > 0 then
					durchschlag -= 1
					table.insert(ausschluss, monster) -- durch dieses Monster hindurch
					filter.FilterDescendantsInstances = ausschluss
					kugel.CFrame += schritt
					return
				end
				verbindung:Disconnect()
				kugel:Destroy()
				return
			elseif monster then
				table.insert(ausschluss, monster)
				filter.FilterDescendantsInstances = ausschluss
			else
				-- Wand oder Boden
				verbindung:Disconnect()
				if art ~= "Lanze" then
					explodieren(treffer.Position)
				end
				kugel:Destroy()
				return
			end
		end
		-- Durch eine Glutwall geflogen? Dann nimmt das Geschoss Glut mit
		if not zusatzGlut and inGlutwall(kugel.Position) then
			zusatzGlut = 0.4
			kugel.Color = Color3.fromRGB(255, 120, 30)
			licht.Color = kugel.Color
		end
		kugel.CFrame += schritt
		geflogen += schritt.Magnitude
		if geflogen > 130 then
			verbindung:Disconnect()
			if art ~= "Lanze" then
				explodieren(kugel.Position)
			end
			kugel:Destroy()
		end
	end)
	Debris:AddItem(kugel, 4)
end

-- Mehrere Geschosse im Fächer losschicken
local function faecher(player, w, figur, wurzel, richtung, art)
	local anzahl = w.Anzahl
	local start = wurzel.Position + Vector3.new(0, 1.2, 0) + flach(richtung) * 2.5
	for i = 1, anzahl do
		local winkel = (i - (anzahl + 1) / 2) * math.rad(12)
		local r = (CFrame.Angles(0, winkel, 0) * CFrame.lookAt(Vector3.zero, richtung)).LookVector
		geschossFliegen(player, w, figur, start, r, art, 1, nil, w.Ketten)
	end
end

function Arten.Geschoss(player, w, figur, wurzel, _, richtung)
	task.wait(0.08)
	faecher(player, w, figur, wurzel, richtung, "Explosion")
end

function Arten.Lanze(player, w, figur, wurzel, _, richtung)
	task.wait(0.06)
	faecher(player, w, figur, wurzel, richtung, "Lanze")
end

function Arten.Kegel(player, w, figur, wurzel)
	task.wait(0.15)
	local richtung = flach(wurzel.CFrame.LookVector)
	local cosGrenze = math.cos(math.rad(w.Winkel / 2))
	mitNachhall(w, function(faktor)
		local mitte = wurzel.Position
		for _, monster in monsterImUmkreis(mitte, w.Radius) do
			local mw = monster:FindFirstChild("HumanoidRootPart")
			local zu = flach(mw.Position - mitte)
			if zu:Dot(richtung) >= cosGrenze or (mw.Position - mitte).Magnitude < 3 then
				Kampf.treffen(player, monster, w, { Faktor = faktor, Von = mitte, Rueckstoss = 12 })
			end
		end
		-- Eiszacken (bei Glut: Flammenzungen), die sich im Kegel ausbreiten
		local glut = (w.Elemente.Glut or 0) > (w.Elemente.Frost or 0)
		local boden = bodenUnter(mitte, ausschlussListe(figur))
		for i = 1, 14 do
			local winkel = (math.random() - 0.5) * math.rad(w.Winkel)
			local abstand = 2 + math.random() * (w.Radius - 2)
			local r = CFrame.Angles(0, winkel, 0) * CFrame.lookAt(Vector3.zero, richtung)
			local pos = boden + r.LookVector * abstand
			local zacke = Instance.new("Part")
			zacke.Anchored = true
			zacke.CanCollide = false
			zacke.CanQuery = false
			zacke.Material = if glut then Enum.Material.Neon else Enum.Material.Ice
			zacke.Color = if glut then Color3.fromRGB(255, 120 + math.random(0, 60), 30) else Color3.fromRGB(160, 230, 255)
			zacke.Transparency = if glut then 0.35 else 0.2
			zacke.Size = Vector3.new(0.8, 1.5 + math.random() * 2.5, 0.8)
			zacke.CFrame = CFrame.new(pos + Vector3.new(0, zacke.Size.Y / 2 - 0.3, 0))
				* CFrame.Angles((math.random() - 0.5) * 0.6, math.random() * 3, (math.random() - 0.5) * 0.6)
			zacke.Parent = workspace.Effekte
			Debris:AddItem(zacke, 0.9 + math.random() * 0.4)
		end
	end)
end

function Arten.Wand(player, w, figur, wurzel)
	task.wait(0.2)
	local richtung = flach(wurzel.CFrame.LookVector)
	local mitte = bodenUnter(wurzel.Position + richtung * w.Abstand, ausschlussListe(figur))
	local cframe = CFrame.lookAt(mitte, mitte + richtung) * CFrame.new(0, 2, 0)
	local laenge = w.Laenge * (if w.Radius then 1 else 1)
	local teil = Effekte.bodenFlaeche(cframe, Vector3.new(laenge, 4, 3), "Glut", w.WirkDauer)
	teil.Transparency = 0.7
	table.insert(waende, { teil = teil, player = player, w = w, bis = jetzt() + w.WirkDauer })
end

function Arten.Ruf(player, w, figur, wurzel)
	task.wait(0.15)
	player:SetAttribute("KriegsrufBis", workspace:GetServerTimeNow() + w.BuffDauer)
	local mitte = wurzel.Position
	mitNachhall(w, function(faktor)
		for _, monster in monsterImUmkreis(mitte, w.Radius) do
			Kampf.treffen(player, monster, w, { Faktor = faktor, Von = mitte, Rueckstoss = 30 })
		end
		Effekte.ring(bodenUnter(mitte, ausschlussListe(figur)) + Vector3.new(0, 0.2, 0), w.Radius, Color3.fromRGB(255, 80, 60))
	end)
end

---------------------------------------------------------------------
-- SKILL AUSLÖSEN
---------------------------------------------------------------------
Remotes.Skill.OnServerEvent:Connect(function(player, platz, richtung)
	if typeof(platz) ~= "number" or platz < 1 or platz > Skills.PlaetzeLeiste then
		return
	end
	if typeof(richtung) ~= "Vector3" or richtung.Magnitude < 0.5 or richtung.Magnitude > 2 then
		return
	end
	richtung = richtung.Unit
	if not player:GetAttribute("ImLevel") then
		return -- in der Lobby wird nicht gekämpft
	end
	local figur, humanoid, wurzel = lebendeFigur(player)
	if not figur then
		return
	end
	local skillId = Inventar.leiste(player)[math.floor(platz)]
	local daten = Inventar.skills(player)[skillId]
	if not daten or not Skills.Liste[skillId] then
		return
	end
	local w = Skills.werte(skillId, daten.S, daten.V, daten.Q)

	-- Tempo: Angriffe werden durch Angriffstempo schneller, alle durch "Schnelle Hand"
	local tempo = w.TempoFaktor * (if Skills.hatTag(w, "Angriff") then (player:GetAttribute("W_Angriffstempo") or 1) else 1)
	local t = jetzt()
	abklingen[player] = abklingen[player] or {}
	if t < (beschaeftigt[player] or 0) - 0.08 then
		return -- der letzte Skill läuft noch
	end
	if t < (abklingen[player][skillId] or 0) - 0.08 then
		return -- noch nicht abgeklungen
	end

	-- Bezahlen: Mana (oder Leben mit dem Regelknoten "Blutpreis" bzw. "Blutmagie" der Aufstiegsklasse)
	-- Aufstiegsklasse: "ManaKosten" macht Fertigkeiten billiger, "Abklingzeit" lässt sie schneller zurückkommen
	local kosten = math.floor(w.Mana * (1 - math.clamp(player:GetAttribute("W_A_ManaKosten") or 0, 0, 80) / 100) + 0.5)
	if kosten > 0 then
		if (player:GetAttribute("W_R_Blutpreis") or 0) > 0 or (player:GetAttribute("W_A_Blutmagie") or 0) > 0 then
			if humanoid.Health <= kosten + 1 then
				return
			end
			humanoid.Health -= kosten
		else
			local mana = player:GetAttribute("Mana") or 0
			if mana < kosten then
				return
			end
			player:SetAttribute("Mana", mana - kosten)
		end
	end
	beschaeftigt[player] = t + w.Dauer / tempo
	abklingen[player][skillId] = t + w.Abklingzeit * (1 - math.clamp(player:GetAttribute("W_A_Abklingzeit") or 0, 0, 80) / 100)

	local art = Arten[w.Typ]
	if art then
		art(player, w, figur, wurzel, tempo, richtung)
	end
end)

---------------------------------------------------------------------
-- AUSWEICHROLLE: keine Unverwundbarkeit, aber man rollt durch Monster hindurch
-- (die Bewegung selbst macht das Gerät, das fühlt sich sofort an)
---------------------------------------------------------------------
local function kollisionsGruppe(figur, gruppe)
	for _, teil in figur:GetDescendants() do
		if teil:IsA("BasePart") then
			teil.CollisionGroup = gruppe
		end
	end
end

Remotes.Rolle.OnServerEvent:Connect(function(player)
	local figur = lebendeFigur(player)
	if not figur then
		return
	end
	local t = jetzt()
	if t - (letzteRolle[player] or -99) < Einstellungen.RolleDauer + Einstellungen.RolleErholung - 0.1 then
		return
	end
	letzteRolle[player] = t
	beschaeftigt[player] = t + Einstellungen.RolleDauer -- die Rolle bricht laufende Skills ab
	kollisionsGruppe(figur, "Rollend")
	if (player:GetAttribute("W_R_Schattenschritt") or 0) > 0 then
		player:SetAttribute("UnverwundbarBis", workspace:GetServerTimeNow() + 0.3)
	end
	task.delay(Einstellungen.RolleDauer + 0.05, function()
		if figur.Parent then
			kollisionsGruppe(figur, "Default")
		end
	end)
end)

---------------------------------------------------------------------
-- TRÄNKE: Taste 1 = Leben, Taste 2 = Mana. Wirken über 2 Sekunden.
---------------------------------------------------------------------
Remotes.Trank.OnServerEvent:Connect(function(player, art)
	local werte = Einstellungen.Traenke[art]
	if not werte then
		return
	end
	local figur, humanoid = lebendeFigur(player)
	if not figur then
		return
	end
	letzterTrank[player] = letzterTrank[player] or {}
	if jetzt() - (letzterTrank[player][art] or -99) < 0.5 then
		return
	end
	local name = "Trank" .. art
	local ladungen = player:GetAttribute(name) or 0
	if ladungen < 1 then
		return
	end
	if art == "Leben" and humanoid.Health >= humanoid.MaxHealth then
		return
	end
	letzterTrank[player][art] = jetzt()
	player:SetAttribute(name, ladungen - 1)
	player:SetAttribute("Trank" .. art .. "Bis", workspace:GetServerTimeNow() + werte.Dauer) -- für das Symbol oben links
	local schritte = 10
	for _ = 1, schritte do
		task.wait(werte.Dauer / schritte)
		if humanoid.Health <= 0 then
			return
		end
		if art == "Leben" then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * werte.Heilung / schritte)
		else
			local max = player:GetAttribute("W_Mana") or 0
			player:SetAttribute("Mana", math.min(max, (player:GetAttribute("Mana") or 0) + max * werte.Heilung / schritte))
		end
	end
end)

---------------------------------------------------------------------
-- SKILLS AUF DIE LEISTE LEGEN UND VERSTÄRKUNGEN EINSETZEN
---------------------------------------------------------------------
Remotes.SkillLegen.OnServerEvent:Connect(function(player, platz, skillId)
	if typeof(platz) ~= "number" or platz < 1 or platz > Skills.PlaetzeLeiste or typeof(skillId) ~= "string" then
		return
	end
	platz = math.floor(platz)
	if skillId ~= "" and not Inventar.skills(player)[skillId] then
		return
	end
	local leiste = Inventar.leiste(player)
	-- Liegt der Skill schon woanders? Dann tauschen die beiden Plätze
	local alt = table.find(leiste, skillId)
	if alt and skillId ~= "" then
		leiste[alt] = leiste[platz]
	end
	leiste[platz] = skillId
	Inventar.jsonSchreiben(player, "Leiste", leiste)
end)

-- Verstärkung in eine Fassung eines Skills stecken (verstId = "" leert die Fassung).
-- Geht überall, auch im Gebiet. Regeln stehen in Edelsteine.verstEinsetzen.
Remotes.Verstaerkung.OnServerEvent:Connect(function(player, skillId, platz, verstId)
	if typeof(skillId) ~= "string" or typeof(platz) ~= "number" or typeof(verstId) ~= "string" then
		return
	end
	local skills = Inventar.skills(player)
	local ok, grund = Edelsteine.verstEinsetzen(skills, Inventar.verstaerkungen(player), skillId, math.floor(platz), verstId)
	if ok then
		Inventar.jsonSchreiben(player, "Skills", skills)
	elseif grund then
		Remotes.Nachricht:FireClient(player, grund)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	abklingen[player] = nil
	beschaeftigt[player] = nil
	combo[player] = nil
	letzteRolle[player] = nil
	letzterTrank[player] = nil
end)
