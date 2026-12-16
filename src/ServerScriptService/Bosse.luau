-- Bosse.luau (ModuleScript)
-- Steuert die Bosse am Ende jedes Gebiets. Jeder Boss hat eine Liste von Angriffen
-- (in Einstellungen.Level[...].Boss.Angriffe) und drei PHASEN:
--   Phase 1 (100–66 % Leben): normale Abstände zwischen den großen Angriffen
--   Phase 2 (66–33 %):        der Boss ruft Verstärkung, der Boden der Arena brennt am Rand, schneller
--   Phase 3 (unter 33 %):      noch schneller und wütender
-- Jeder große Angriff wird mit einer roten Bodenwarnung angekündigt. Danach ist der Boss kurz
-- ERSCHÖPFT (steht still, nimmt 30 % mehr Schaden): das ist dein Schadensfenster!
--
-- Die Angriffe:
--   Stampfer    = Schlag auf den Boden, Kreis um den Boss
--   Bodenlinie  = Schockwelle in einer Linie auf den Spieler zu
--   Sprung      = springt auf die Stelle, an der du stehst
--   Salve       = Fächer aus Geschossen
--   Adds        = ruft Diener herbei
--   Feuerflaeche = mehrere Kreise am Boden, danach brennt der Boden dort

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Effekte = require(script.Parent.Effekte)
local Gefahren = require(script.Parent.Gefahren)
local Kampf = require(script.Parent.Kampf)
local MonsterBauer = require(script.Parent.MonsterBauer)
local Zustaende = require(script.Parent.Zustaende)

local nachricht = ReplicatedStorage.Remotes.Nachricht

local Bosse = {}

-- arena = { mitte = Vector3 (Boden), radius = Zahl, ordner = Folder, spieler = Player }
function Bosse.steuern(monster, def, arena)
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	local koerper = monster:FindFirstChild("HumanoidRootPart")
	local element = def.Element or "Koerper"
	local g = def.Groesse or 1
	local phase = 1

	local function lebt()
		return monster.Parent ~= nil and humanoid.Health > 0
	end
	local function boden()
		return koerper.Position - Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)) - 0.1, 0)
	end
	local function stehen(dauer)
		monster:SetAttribute("Steht", workspace:GetServerTimeNow() + dauer)
		Zustaende.tempoAktualisieren(monster)
	end
	local function erschoepft()
		monster:SetAttribute("Erschoepft", workspace:GetServerTimeNow() + Einstellungen.BossErschoepft)
		stehen(Einstellungen.BossErschoepft)
		task.wait(Einstellungen.BossErschoepft)
	end
	-- Zeigt die Aushol-Animation (art und Dauer bis zum Einschlag, siehe MonsterBauer.angriffZeigen)
	local function ausholen(art, dauer)
		MonsterBauer.angriffZeigen(monster, art or "Schlag", dauer or 0.6)
	end
	local function schaden(faktor)
		return def.Schaden * faktor * (if phase == 3 then 1.15 else 1)
	end

	local Angriffe = {}

	function Angriffe.Stampfer()
		stehen(1.2)
		ausholen("Stampfer", 1.0)
		Gefahren.kreisAngriff(boden(), 14 * g / 2.4, 1.0, schaden(1.6), element, lebt)
		erschoepft()
	end

	function Angriffe.Bodenlinie(ziel)
		stehen(1.3)
		ausholen("Schlag", 1.1)
		local start = boden()
		local richtung = (ziel.Position - start) * Vector3.new(1, 0, 1)
		if richtung.Magnitude < 0.1 then
			richtung = koerper.CFrame.LookVector
		end
		koerper.CFrame = CFrame.lookAt(koerper.Position, koerper.Position + richtung)
		Gefahren.linienAngriff(start, richtung, 7, 42, 1.1, schaden(1.8), element, lebt)
		erschoepft()
	end

	function Angriffe.Sprung(ziel)
		stehen(1.6)
		ausholen("Sprung", 0.6)
		local zielPunkt = ziel.Position - Vector3.new(0, 3, 0)
		Effekte.warnung(CFrame.new(zielPunkt), "Kreis", 9, 1.2)
		task.wait(0.6)
		if not lebt() then
			return
		end
		-- Bogen durch die Luft (der Boss wird kurz verankert und bewegt)
		koerper.Anchored = true
		local start = koerper.CFrame
		local ende = CFrame.new(zielPunkt + Vector3.new(0, (koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)) + 0.1, 0)) * start.Rotation
		local schritte = 12
		for i = 1, schritte do
			local t = i / schritte
			local hoehe = math.sin(t * math.pi) * 14
			koerper.CFrame = start:Lerp(ende, t) + Vector3.new(0, hoehe, 0)
			task.wait(0.6 / schritte)
		end
		koerper.Anchored = false
		if not lebt() then
			return
		end
		for _, s in Gefahren.spielerListe() do
			if (s.wurzel.Position - zielPunkt).Magnitude < 9 + 2 then
				Kampf.spielerTreffen(s.player, schaden(2), element, "Flaeche")
			end
		end
		Effekte.einschlag(zielPunkt + Vector3.new(0, 0.2, 0), 9, Color3.fromRGB(255, 120, 60), element)
		erschoepft()
	end

	function Angriffe.Salve(ziel)
		stehen(1.2)
		ausholen("Wurf", 0.7)
		task.wait(0.7)
		if not lebt() then
			return
		end
		local anzahl = if phase >= 2 then 9 else 7
		local start = koerper.Position + Vector3.new(0, 2 * g, 0)
		local richtung = ((ziel.Position - start) * Vector3.new(1, 0, 1)).Unit
		for i = 1, anzahl do
			local winkel = (i - (anzahl + 1) / 2) * math.rad(11)
			local r = (CFrame.Angles(0, winkel, 0) * CFrame.lookAt(Vector3.zero, richtung)).LookVector
			Gefahren.geschoss(start + r * 3, r, 40, schaden(0.8), element, { arena.ordner })
		end
		task.wait(0.4)
	end

	function Angriffe.Adds()
		stehen(1)
		ausholen("Ruf", 0.6)
		task.wait(0.6)
		for _ = 1, 3 do
			local d = {
				Name = "Brut", Rolle = "Stuermer", Farbe = def.Farbe:Lerp(Color3.new(0, 0, 0), 0.3), Augen = def.Augen,
				Leben = math.floor(def.Leben / (def.BossLebenFaktor or Einstellungen.BossLebenFaktor) * 0.6), Schaden = def.Schaden / (def.BossSchadenFaktor or Einstellungen.BossSchadenFaktor),
				Tempo = 13, Groesse = 0.8, Element = def.Element, Stufe = def.Stufe, Gold = 2, BeuteChance = 0, ErfahrungMal = 0.4,
			}
			local winkel = math.random() * math.pi * 2
			local pos = arena.mitte + Vector3.new(math.cos(winkel), 0, math.sin(winkel)) * (arena.radius * 0.6)
			MonsterBauer.erstellen(pos, d, arena.ordner)
		end
	end

	function Angriffe.Feuerflaeche(ziel)
		stehen(1.2)
		ausholen("Ruf", 0.8)
		local punkte = {}
		for i = 1, 4 do
			local versatz = if i == 1 then Vector3.zero else Vector3.new(math.random(-12, 12), 0, math.random(-12, 12))
			table.insert(punkte, ziel.Position - Vector3.new(0, 3, 0) + versatz)
		end
		for i, p in punkte do
			if i < #punkte then
				task.spawn(Gefahren.kreisAngriff, p, 6, 1.0, schaden(1.2), element, lebt)
			else
				Gefahren.kreisAngriff(p, 6, 1.0, schaden(1.2), element, lebt)
			end
		end
		if lebt() then
			for _, p in punkte do
				Gefahren.flaeche(CFrame.new(p + Vector3.new(0, 0.1, 0)), Vector3.new(10, 0.3, 10), "Glut", 5, schaden(0.3))
			end
		end
		erschoepft()
	end

	-- PHASENWECHSEL
	local function phasePruefen()
		local anteil = humanoid.Health / humanoid.MaxHealth
		if phase == 1 and anteil <= 0.66 then
			phase = 2
			nachricht:FireClient(arena.spieler, def.Name .. " tobt!")
			monster:SetAttribute("Phase", 2)
			task.spawn(Angriffe.Adds)
			-- Der Rand der Arena fängt an zu brennen (Kreis aus Flächen)
			for i = 1, 16 do
				local winkel = i / 16 * math.pi * 2
				local pos = arena.mitte + Vector3.new(math.cos(winkel), 0, math.sin(winkel)) * (arena.radius - 4)
				local flaeche = Gefahren.flaeche(CFrame.new(pos + Vector3.new(0, 0.1, 0)), Vector3.new(8, 0.3, 8),
					if element == "Frost" then "Frost" else "Glut", 600, def.Schaden * 0.25)
				flaeche.Parent = arena.ordner -- verschwindet mit dem Lauf
			end
		elseif phase == 2 and anteil <= 0.33 then
			phase = 3
			nachricht:FireClient(arena.spieler, def.Name .. " ist rasend vor Wut!")
			monster:SetAttribute("Phase", 3)
			monster:SetAttribute("Grundtempo", (monster:GetAttribute("Grundtempo") or 10) * 1.3)
			task.spawn(Angriffe.Adds)
		end
	end
	humanoid.HealthChanged:Connect(phasePruefen)

	-- HAUPTSCHLEIFE
	task.spawn(function()
		local liste = def.Angriffe or { "Stampfer" }
		local letzterGrosser = os.clock() - 2
		local letzterSchlag = 0
		local reichweite = 3 + koerper.Size.Z / 2
		local naechster = 1
		while lebt() do
			local ziel, player, abstand = MonsterBauer.naechsterSpieler(koerper.Position, 120)
			if ziel and player and not Zustaende.handlungsunfaehig(monster) then
				local pause = if phase == 1 then 4.5 elseif phase == 2 then 3.5 else 2.6
				if os.clock() - letzterGrosser > pause then
					-- Nächster großer Angriff (der Reihe nach, "Adds" nur in Phase 2+ zusätzlich)
					local name = liste[naechster]
					naechster = (naechster % #liste) + 1
					if name == "Adds" and phase == 1 then
						name = "Stampfer"
					end
					humanoid:MoveTo(koerper.Position)
					local angriff = Angriffe[name] or Angriffe.Stampfer
					angriff(ziel)
					letzterGrosser = os.clock()
				else
					-- Dazwischen: zum Spieler laufen und normal zuschlagen
					if abstand > reichweite then
						humanoid:MoveTo(ziel.Position)
					elseif os.clock() - letzterSchlag > 1.6 then
						letzterSchlag = os.clock()
						humanoid:MoveTo(koerper.Position)
						stehen(0.8)
						ausholen("Schlag", 0.6)
						task.wait(0.6)
						if lebt() and ziel.Parent and (ziel.Position - koerper.Position).Magnitude < reichweite + 2 then
							Kampf.spielerTreffen(player, schaden(1), element, "Angriff")
						end
					end
				end
			else
				humanoid:MoveTo(koerper.Position)
			end
			task.wait(0.2)
		end
	end)

	-- Leichter Schein, solange er erschöpft ist (das Gerät zeigt zusätzlich einen Hinweis)
	monster:GetAttributeChangedSignal("Erschoepft"):Connect(function()
		local glanz = Instance.new("PointLight")
		glanz.Color = Color3.fromRGB(255, 255, 200)
		glanz.Range = 18
		glanz.Brightness = 2
		glanz.Parent = koerper
		TweenService:Create(glanz, TweenInfo.new(Einstellungen.BossErschoepft), { Brightness = 0 }):Play()
		task.delay(Einstellungen.BossErschoepft, function()
			glanz:Destroy()
		end)
	end)
end

return Bosse
