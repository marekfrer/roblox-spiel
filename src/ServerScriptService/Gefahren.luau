-- Gefahren.luau (ModuleScript)
-- Dinge, die SPIELER verletzen und nicht direkt ein Schlag sind:
--   * Geschosse der Monster (fliegen sichtbar, man kann ausweichen)
--   * gefährliche Flächen am Boden (brennender Boden, Eisfelder …)
--   * angekündigte Flächenangriffe: erst rote Bodenwarnung, dann Einschlag
-- Benutzt von MonsterBauer.luau und Bosse.luau.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Effekte = require(script.Parent.Effekte)
local Kampf = require(script.Parent.Kampf)

local Gefahren = {}

local ELEMENT_FARBE = {
	Koerper = Color3.fromRGB(220, 200, 170),
	Glut = Color3.fromRGB(255, 120, 30),
	Frost = Color3.fromRGB(140, 230, 255),
	Sturm = Color3.fromRGB(200, 230, 255),
}

-- Alle lebenden Spielerfiguren
local function spielerListe()
	local liste = {}
	for _, player in Players:GetPlayers() do
		local figur = player.Character
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
		local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
		if wurzel and humanoid and humanoid.Health > 0 then
			table.insert(liste, { player = player, wurzel = wurzel })
		end
	end
	return liste
end
Gefahren.spielerListe = spielerListe

---------------------------------------------------------------------
-- GESCHOSSE DER MONSTER
---------------------------------------------------------------------
function Gefahren.geschoss(start, richtung, tempo, schaden, element, ausschluss)
	element = element or "Koerper"
	local farbe = ELEMENT_FARBE[element]
	local kugel = Instance.new("Part")
	kugel.Shape = Enum.PartType.Ball
	kugel.Size = Vector3.new(1, 1, 1)
	kugel.Material = Enum.Material.Neon
	kugel.Color = farbe
	kugel.Anchored = true
	kugel.CanCollide = false
	kugel.CanQuery = false
	kugel.CanTouch = false
	kugel.CFrame = CFrame.new(start)
	kugel.Parent = workspace.Effekte
	local licht = Instance.new("PointLight")
	licht.Color = farbe
	licht.Range = 10
	licht.Brightness = 2
	licht.Parent = kugel
	Effekte.geschossSchmuck(kugel, farbe, element)

	local filter = RaycastParams.new()
	filter.FilterType = Enum.RaycastFilterType.Exclude
	local liste = { workspace.Effekte }
	for _, ding in ausschluss or {} do
		table.insert(liste, ding)
	end
	for _, name in { "Beute", "Geschosse" } do
		local o = workspace:FindFirstChild(name)
		if o then
			table.insert(liste, o)
		end
	end
	filter.FilterDescendantsInstances = liste

	local geflogen = 0
	local verbindung
	verbindung = RunService.Heartbeat:Connect(function(dt)
		if not kugel.Parent then
			verbindung:Disconnect()
			return
		end
		local schritt = richtung * tempo * dt
		-- Trifft es einen Spieler? (Abstand prüfen, das ist großzügiger als ein Strahl)
		for _, s in spielerListe() do
			if (s.wurzel.Position - kugel.Position).Magnitude < 2.2 then
				Kampf.spielerTreffen(s.player, schaden, element, "Angriff")
				verbindung:Disconnect()
				Effekte.funken(kugel.Position, farbe, false)
				kugel:Destroy()
				return
			end
		end
		local treffer = workspace:Raycast(kugel.Position, schritt, filter)
		if treffer then
			local player = Players:GetPlayerFromCharacter(treffer.Instance:FindFirstAncestorOfClass("Model"))
			if player then
				Kampf.spielerTreffen(player, schaden, element, "Angriff")
			end
			verbindung:Disconnect()
			Effekte.funken(treffer.Position, farbe, false)
			kugel:Destroy()
			return
		end
		kugel.CFrame += schritt
		geflogen += schritt.Magnitude
		if geflogen > 90 then
			verbindung:Disconnect()
			kugel:Destroy()
		end
	end)
	Debris:AddItem(kugel, 5)
end

---------------------------------------------------------------------
-- GEFÄHRLICHE FLÄCHEN (z. B. brennender Boden)
---------------------------------------------------------------------
local flaechen = {} -- { { teil, schaden, element, bis } }

-- Legt eine Fläche an. schadenProTakt = Schaden alle 0,5 Sekunden.
function Gefahren.flaeche(cframe, groesse, element, dauer, schadenProTakt)
	local teil = Effekte.bodenFlaeche(cframe, groesse, element, dauer)
	table.insert(flaechen, { teil = teil, schaden = schadenProTakt, element = element, bis = os.clock() + dauer })
	return teil
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local t = os.clock()
		for i = #flaechen, 1, -1 do
			local f = flaechen[i]
			if t > f.bis or not f.teil.Parent then
				table.remove(flaechen, i)
			else
				for _, s in spielerListe() do
					local hoehe = s.wurzel.Position.Y - f.teil.Position.Y
					if hoehe > -2 and hoehe < 6 and Effekte.inFlaeche(f.teil, s.wurzel.Position) then
						Kampf.spielerTreffen(s.player, f.schaden, f.element, "Dauer")
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- ANGEKÜNDIGTE ANGRIFFE: rote Bodenwarnung, nach "dauer" Sekunden der Einschlag
---------------------------------------------------------------------

-- Kreis. Gibt nach dem Einschlag die Liste der getroffenen Spieler zurück (wartet!).
function Gefahren.kreisAngriff(mitte, radius, dauer, schaden, element, istLebendig)
	Effekte.warnung(CFrame.new(mitte), "Kreis", radius, dauer)
	task.wait(dauer)
	if istLebendig and not istLebendig() then
		return {}
	end
	local getroffen = {}
	for _, s in spielerListe() do
		local d = s.wurzel.Position - mitte
		if Vector3.new(d.X, 0, d.Z).Magnitude <= radius and math.abs(d.Y) < 8 then
			Kampf.spielerTreffen(s.player, schaden, element, "Flaeche")
			table.insert(getroffen, s.player)
		end
	end
	Effekte.einschlag(mitte + Vector3.new(0, 0.2, 0), radius, ELEMENT_FARBE[element or "Koerper"], element)
	return getroffen
end

-- Linie von "start" in Richtung "richtung" (waagerecht). Wartet bis zum Einschlag.
function Gefahren.linienAngriff(start, richtung, breite, laenge, dauer, schaden, element, istLebendig)
	local flachR = Vector3.new(richtung.X, 0, richtung.Z).Unit
	local cframe = CFrame.lookAt(start, start + flachR)
	Effekte.warnung(cframe, "Linie", Vector2.new(breite, laenge), dauer)
	task.wait(dauer)
	if istLebendig and not istLebendig() then
		return
	end
	for _, s in spielerListe() do
		local lokal = cframe:PointToObjectSpace(s.wurzel.Position)
		if math.abs(lokal.X) <= breite / 2 and lokal.Z <= 0 and lokal.Z >= -laenge and math.abs(lokal.Y) < 8 then
			Kampf.spielerTreffen(s.player, schaden, element, "Flaeche")
		end
	end
	-- Felsbrocken, die nacheinander entlang der Linie aus dem Boden brechen (baut jedes Gerät selbst)
	Effekte.linie(cframe, breite, laenge, element)
end

-- Kegel (Fächer) vor einem Punkt: radius und winkel (Grad). Wartet bis zum Einschlag.
function Gefahren.kegelAngriff(spitze, richtung, radius, winkel, dauer, schaden, element, istLebendig)
	local flach = Vector3.new(richtung.X, 0, richtung.Z)
	flach = if flach.Magnitude > 0.01 then flach.Unit else Vector3.new(0, 0, -1)
	Effekte.warnungKegel(spitze, flach, radius, winkel, dauer)
	task.wait(dauer)
	if istLebendig and not istLebendig() then
		return
	end
	local halb = math.cos(math.rad(winkel / 2))
	for _, s in spielerListe() do
		local d = s.wurzel.Position - spitze
		local dFlach = Vector3.new(d.X, 0, d.Z)
		if math.abs(d.Y) < 8 and dFlach.Magnitude <= radius and (dFlach.Magnitude < 1.5 or dFlach.Unit:Dot(flach) >= halb) then
			Kampf.spielerTreffen(s.player, schaden, element, "Flaeche")
		end
	end
	local farbe = ELEMENT_FARBE[element or "Koerper"]
	Effekte.einschlag(spitze + flach * radius * 0.55 + Vector3.new(0, 0.2, 0), radius * 0.45, farbe, element)
end

-- Ring ("Donut"): trifft alle zwischen innen und aussen. Wartet bis zum Einschlag.
function Gefahren.ringAngriff(mitte, innen, aussen, dauer, schaden, element, istLebendig)
	if innen < 1 then
		Effekte.warnung(CFrame.new(mitte), "Kreis", aussen, dauer) -- ohne Loch = einfacher Kreis
	else
		Effekte.warnungRing(mitte, innen, aussen, dauer)
	end
	task.wait(dauer)
	if istLebendig and not istLebendig() then
		return
	end
	for _, s in spielerListe() do
		local d = s.wurzel.Position - mitte
		local abstand = Vector3.new(d.X, 0, d.Z).Magnitude
		if math.abs(d.Y) < 8 and abstand >= innen and abstand <= aussen then
			Kampf.spielerTreffen(s.player, schaden, element, "Flaeche")
		end
	end
	Effekte.ring(mitte + Vector3.new(0, 0.3, 0), aussen, ELEMENT_FARBE[element or "Koerper"])
end

return Gefahren
