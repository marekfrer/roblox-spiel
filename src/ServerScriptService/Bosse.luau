-- Bosse.luau (ModuleScript)
-- Steuert die Bosse am Ende jedes Gebiets (und alle anderen Bosse, z. B. im Endspiel).
-- Aufruf (unverändert): Bosse.steuern(monster, def, { mitte = Vector3 (Boden), radius = Zahl, ordner = Folder, spieler = Player })
-- Optional: alleSpieler = function() -> Liste aller Spieler im Kampf (Gruppen): Sie bekommen dann alle die
-- Meldungen, das Intro und ihre eigene einzigartige Beute.
--
-- Was ein Bosskampf hat (Ablauf und Angriffe je Boss stehen in ReplicatedStorage/BossDaten.luau):
--   1. INTRO: Der Boss steht still und ist unverwundbar, das Gerät zeigt Name und Titel (Bosskampf.client.luau).
--   2. HAUPTSCHLEIFE: zum Spieler laufen und zuschlagen, alle paar Sekunden ein GROSSER ANGRIFF
--      aus der Liste seiner aktuellen Phase. Jeder große Angriff hat eine rote Bodenwarnung.
--      Danach ist der Boss kurz ERSCHÖPFT (steht still, nimmt 30 % mehr Schaden): dein Schadensfenster!
--   3. PHASEN bei 66 % und 33 % Leben: Brüllen, kurz unverwundbar, Phasenangriff, Gehilfen.
--   4. RASEREI nach "Wut" Sekunden: Der Boss wird schneller und härter. Also nicht trödeln!
--   5. TOD: zusätzlich zur normalen Beute vielleicht ein EINZIGARTIGES Item (BossBeute.luau).
--
-- Attribute am Boss, die das Gerät liest:
--   Phase (1–3), BossTitel, Unverwundbar (bis Zeitpunkt), WutAb (Zeitpunkt), Wut (true/false), Erschoepft

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BossDaten = require(ReplicatedStorage.BossDaten)
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local BossBeute = require(script.Parent.BossBeute)
local Effekte = require(script.Parent.Effekte)
local Gefahren = require(script.Parent.Gefahren)
local Kampf = require(script.Parent.Kampf)
local MonsterBauer = require(script.Parent.MonsterBauer)
local Zustaende = require(script.Parent.Zustaende)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht
local introRemote = Remotes.BossIntro

local Bosse = {}

local MAX_GEHILFEN = 6 -- höchstens so viele Diener eines Bosses gleichzeitig

local function jetzt()
	return workspace:GetServerTimeNow()
end

-- Flache Richtung (ohne hoch/runter), notfalls nach vorne
local function flach(v, ersatz)
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 0.05 then
		return ersatz or Vector3.new(0, 0, -1)
	end
	return f.Unit
end

-- Dreht einen flachen Vektor um "grad" Grad um die senkrechte Achse
local function drehen(v, grad)
	return (CFrame.Angles(0, math.rad(grad), 0) * CFrame.new(v)).Position
end

function Bosse.steuern(monster, def, arena)
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	local koerper = monster:FindFirstChild("HumanoidRootPart")
	if not humanoid or not koerper then
		return
	end
	local daten = BossDaten.finden(def.Name) -- nil = Boss ohne eigenen Ablauf

	-- Alle Spieler in diesem Kampf (Gruppe) oder nur der eine
	local function kaempfer()
		if arena.alleSpieler then
			return arena.alleSpieler()
		end
		return if arena.spieler then { arena.spieler } else {}
	end
	-- Meldung an alle Spieler im Kampf
	local function melden(text)
		for _, p in kaempfer() do
			nachricht:FireClient(p, text)
		end
	end
	local element = def.Element or "Koerper"
	local g = (def.Groesse or Einstellungen.BossGroesse) / Einstellungen.BossGroesse -- 1 = normale Bossgröße
	local Y = arena.mitte.Y -- Höhe des Arenabodens
	local R = arena.radius
	local phase = 1
	local wartendePhase = nil -- Phasenwechsel, der als Nächstes dran ist
	local wut = false
	local gehilfen = {}

	monster:SetAttribute("Phase", 1)
	monster:SetAttribute("BossTitel", if daten then daten.Titel else "")
	monster:SetAttribute("WutAb", jetzt() + Einstellungen.BossIntro + (if daten then daten.Wut else Einstellungen.BossWutStandard))

	---------------------------------------------------------------------
	-- KLEINE HELFER
	---------------------------------------------------------------------
	local function lebt()
		return monster.Parent ~= nil and humanoid.Health > 0
	end
	local function beinhoehe()
		return koerper.Size.Y / 2 + (koerper:GetAttribute("Beinhoehe") or 0)
	end
	-- Punkt am Boden unter dem Boss
	local function boden()
		return Vector3.new(koerper.Position.X, Y + 0.1, koerper.Position.Z)
	end
	-- Punkt am Boden unter einem Spieler (ziel = seine Wurzel)
	local function amBoden(pos)
		return Vector3.new(pos.X, Y + 0.1, pos.Z)
	end
	-- Zufälliger Punkt in der Arena (gleichmäßig verteilt)
	local function zufallsPunkt(anteil)
		local w = math.random() * math.pi * 2
		local r = math.sqrt(math.random()) * R * (anteil or 0.85)
		return arena.mitte + Vector3.new(math.cos(w) * r, 0.1, math.sin(w) * r)
	end
	local function stehen(dauer)
		monster:SetAttribute("Steht", jetzt() + dauer)
		Zustaende.tempoAktualisieren(monster)
	end
	local function unverwundbar(dauer)
		monster:SetAttribute("Unverwundbar", jetzt() + dauer)
	end
	local function erschoepft(faktor)
		local dauer = Einstellungen.BossErschoepft * (faktor or 1) * (if wut then 0.6 else 1)
		monster:SetAttribute("Erschoepft", jetzt() + dauer)
		stehen(dauer)
		task.wait(dauer)
	end
	-- Zeigt die Aushol-Animation (art und Dauer bis zum Einschlag, siehe MonsterBauer.angriffZeigen)
	local function ausholen(art, dauer)
		MonsterBauer.angriffZeigen(monster, art or "Schlag", dauer or 0.6)
	end
	local function schaden(faktor)
		return def.Schaden * faktor * (if phase == 3 then 1.15 else 1) * (if wut then Einstellungen.BossWutSchaden else 1)
	end
	local function drehenZu(pos)
		local r = flach(pos - koerper.Position, koerper.CFrame.LookVector)
		koerper.CFrame = CFrame.lookAt(koerper.Position, koerper.Position + r)
		return r
	end
	-- Startet einen Angriff nebenher (ohne zu warten), z. B. mehrere Linien gleichzeitig
	local function nebenher(f, ...)
		task.spawn(f, ...)
	end
	-- Den Boss (verankert) an eine Stelle setzen, Blickrichtung bleibt
	local function setzen(pos)
		monster:PivotTo(CFrame.new(pos) * koerper.CFrame.Rotation)
	end
	local function aufBodenHoehe(punkt)
		return Vector3.new(punkt.X, Y + beinhoehe() + 0.1, punkt.Z)
	end

	-- GEHILFEN herbeirufen
	local function gehilfenRufen(anzahl)
		for i = #gehilfen, 1, -1 do
			if not gehilfen[i].Parent then
				table.remove(gehilfen, i)
			end
		end
		local vorlage = (daten and daten.Gehilfe) or {}
		local lebenFaktor = def.BossLebenFaktor or Einstellungen.BossLebenFaktor
		local schadenFaktor = def.BossSchadenFaktor or Einstellungen.BossSchadenFaktor
		for _ = 1, math.min(anzahl, MAX_GEHILFEN - #gehilfen) do
			local d = {
				Name = vorlage.Name or "Brut", Rolle = vorlage.Rolle or "Stuermer",
				Farbe = vorlage.Farbe or (def.Farbe or Color3.new(0.3, 0.3, 0.3)):Lerp(Color3.new(0, 0, 0), 0.3),
				Augen = vorlage.Augen or def.Augen,
				Leben = math.floor(def.Leben / lebenFaktor * 0.6), Schaden = def.Schaden / schadenFaktor,
				Tempo = vorlage.Tempo or 13, Groesse = vorlage.Groesse or 0.8, Element = vorlage.Element or def.Element,
				Stufe = def.Stufe, Gold = 2, BeuteChance = 0, ErfahrungMal = 0.4,
			}
			local winkel = math.random() * math.pi * 2
			local pos = arena.mitte + Vector3.new(math.cos(winkel), 0, math.sin(winkel)) * (R * 0.65)
			Effekte.einschlag(pos + Vector3.new(0, 0.2, 0), 3, def.Augen or Color3.new(1, 0.5, 0.2), element)
			table.insert(gehilfen, MonsterBauer.erstellen(pos, d, arena.ordner))
		end
	end

	-- Brennender (oder eisiger) Boden, der mit dem Lauf verschwindet
	local function bodenFlaeche(cframe, groesse, dauer, schadenFaktor, art)
		local f = Gefahren.flaeche(cframe, groesse, art or (if element == "Frost" then "Frost" else "Glut"), dauer, schaden(schadenFaktor or 0.25))
		f.Parent = arena.ordner -- wird beim Zurücksetzen des Bosses mit aufgeräumt
		return f
	end

	-- Hälfte der Arena (die Seite, in die "seite" zeigt). Wartet bis zum Einschlag.
	local function halbeArena(seite, dauer, faktor)
		Gefahren.linienAngriff(arena.mitte + Vector3.new(0, 0.1, 0), seite, R * 2.3, R + 8, dauer, schaden(faktor), element, lebt)
	end

	---------------------------------------------------------------------
	-- DIE ANGRIFFE
	---------------------------------------------------------------------
	local A = {}

	-- Kreis um den Boss
	function A.Stampfer()
		stehen(1.3)
		ausholen("Stampfer", 1.0)
		Gefahren.kreisAngriff(boden(), 14 * g, 1.0, schaden(1.6), element, lebt)
		erschoepft()
	end

	-- Schockwelle in einer Linie auf den Spieler zu
	function A.Bodenlinie(ziel)
		stehen(1.3)
		ausholen("Schlag", 1.1)
		local r = drehenZu(ziel.Position)
		Gefahren.linienAngriff(boden(), r, 7, 42, 1.1, schaden(1.8), element, lebt)
		erschoepft()
	end

	-- Springt auf die Stelle, an der du stehst
	function A.Sprung(ziel)
		stehen(1.8)
		ausholen("Sprung", 0.6)
		local zielPunkt = amBoden(ziel.Position)
		Effekte.warnung(CFrame.new(zielPunkt), "Kreis", 9 * g, 1.2)
		task.wait(0.6)
		if not lebt() then
			return
		end
		-- Bogen durch die Luft (der Boss wird kurz verankert und bewegt)
		koerper.Anchored = true
		local start = koerper.CFrame
		local ende = CFrame.new(aufBodenHoehe(zielPunkt)) * start.Rotation
		local schritte = 12
		for i = 1, schritte do
			local t = i / schritte
			monster:PivotTo(start:Lerp(ende, t) + Vector3.new(0, math.sin(t * math.pi) * 14, 0))
			task.wait(0.6 / schritte)
		end
		koerper.Anchored = false
		if not lebt() then
			return
		end
		for _, s in Gefahren.spielerListe() do
			if (amBoden(s.wurzel.Position) - zielPunkt).Magnitude < 9 * g + 1 then
				Kampf.spielerTreffen(s.player, schaden(2), element, "Flaeche")
			end
		end
		Effekte.einschlag(zielPunkt + Vector3.new(0, 0.2, 0), 9 * g, Color3.fromRGB(255, 120, 60), element)
		erschoepft()
	end

	-- Fächer aus Geschossen
	function A.Salve(ziel)
		stehen(1.2)
		ausholen("Wurf", 0.7)
		drehenZu(ziel.Position)
		task.wait(0.7)
		if not lebt() then
			return
		end
		local anzahl = if phase >= 2 then 9 else 7
		local start = koerper.Position + Vector3.new(0, 2 * g, 0)
		local richtung = flach(ziel.Position - start)
		for i = 1, anzahl do
			local r = drehen(richtung, (i - (anzahl + 1) / 2) * 11)
			Gefahren.geschoss(start + r * 3, r, 40, schaden(0.8), element, { arena.ordner })
		end
		task.wait(0.4)
	end

	-- Diener herbeirufen
	function A.Gehilfen()
		stehen(1.2)
		ausholen("Ruf", 0.6)
		task.wait(0.6)
		if lebt() then
			gehilfenRufen(3)
		end
	end
	A.Adds = A.Gehilfen -- alter Name

	-- Vier Kreise um dich, danach brennt der Boden
	function A.Feuerflaeche(ziel)
		stehen(1.2)
		ausholen("Ruf", 0.8)
		local punkte = {}
		for i = 1, 4 do
			local versatz = if i == 1 then Vector3.zero else Vector3.new(math.random(-12, 12), 0, math.random(-12, 12))
			table.insert(punkte, amBoden(ziel.Position) + versatz)
		end
		for i, p in punkte do
			if i < #punkte then
				nebenher(Gefahren.kreisAngriff, p, 6, 1.0, schaden(1.2), element, lebt)
			else
				Gefahren.kreisAngriff(p, 6, 1.0, schaden(1.2), element, lebt)
			end
		end
		if lebt() then
			for _, p in punkte do
				bodenFlaeche(CFrame.new(p), Vector3.new(10, 0.3, 10), 5, 0.3)
			end
		end
		erschoepft()
	end

	-- ERNTEBRECHER -------------------------------------------------------
	-- Fächer vor dem Boss, dann dreht er sich um und schneidet hinter sich
	function A.Doppelschnitt(ziel)
		stehen(2.4)
		local r = drehenZu(ziel.Position)
		ausholen("Schlag", 0.9)
		Gefahren.kegelAngriff(boden(), r, 16 * g, 140, 0.9, schaden(1.6), element, lebt)
		if not lebt() then
			return
		end
		ausholen("Schlag", 0.7)
		Gefahren.kegelAngriff(boden(), -r, 16 * g, 140, 0.7, schaden(1.4), element, lebt)
		erschoepft()
	end

	-- Drei Linien im Fächer
	function A.Faecherschnitt(ziel)
		stehen(1.6)
		local r = drehenZu(ziel.Position)
		ausholen("Schlag", 1.1)
		local winkel = if phase >= 3 then { -40, -20, 0, 20, 40 } else { -28, 0, 28 }
		for i, w in winkel do
			if i < #winkel then
				nebenher(Gefahren.linienAngriff, boden(), drehen(r, w), 5, 44, 1.1, schaden(1.5), element, lebt)
			else
				Gefahren.linienAngriff(boden(), drehen(r, w), 5, 44, 1.1, schaden(1.5), element, lebt)
			end
		end
		erschoepft()
	end

	-- Ring: nur ganz nah am Boss ist es sicher … und gleich danach schlägt er um sich (raus!)
	function A.Erntekreis()
		stehen(3)
		ausholen("Ruf", 1.6)
		Gefahren.ringAngriff(boden(), 7 * g, R + 6, 1.6, schaden(1.8), element, lebt)
		if not lebt() then
			return
		end
		ausholen("Stampfer", 0.9)
		Gefahren.kreisAngriff(boden(), 8 * g, 0.9, schaden(1.6), element, lebt)
		erschoepft()
	end

	-- Streifen über die ganze Arena, eine Lücke bleibt sicher. Danach brennt es dort.
	function A.Feldbrand()
		stehen(2.2)
		ausholen("Ruf", 1.6)
		local richtung = drehen(Vector3.new(0, 0, -1), math.random(0, 3) * 45)
		local seite = drehen(richtung, 90)
		local anzahl = 6
		local breite = R * 2 / anzahl
		local luecke = math.random(1, anzahl)
		local streifen = {}
		for i = 1, anzahl do
			if i ~= luecke then
				local versatz = (i - (anzahl + 1) / 2) * breite
				local start = arena.mitte + Vector3.new(0, 0.1, 0) - richtung * (R + 4) + seite * versatz
				table.insert(streifen, start)
			end
		end
		for i, start in streifen do
			if i < #streifen then
				nebenher(Gefahren.linienAngriff, start, richtung, breite - 0.4, R * 2 + 8, 1.6, schaden(1.6), "Glut", lebt)
			else
				Gefahren.linienAngriff(start, richtung, breite - 0.4, R * 2 + 8, 1.6, schaden(1.6), "Glut", lebt)
			end
		end
		if lebt() then
			for _, start in streifen do
				local mitte = start + richtung * (R + 4)
				bodenFlaeche(CFrame.lookAt(mitte, mitte + richtung), Vector3.new(breite - 0.4, 0.3, R * 2 + 8), 4, 0.3, "Glut")
			end
		end
		erschoepft(1.2)
	end

	-- MOORFÜRST -----------------------------------------------------------
	-- Kreise, die dir folgen: in Bewegung bleiben!
	function A.Sumpfblasen(ziel)
		stehen(3.2)
		ausholen("Ruf", 0.6)
		local anzahl = if phase >= 3 then 7 else 5
		for i = 1, anzahl do
			if not lebt() or not ziel.Parent then
				break
			end
			local p = amBoden(ziel.Position)
			if i < anzahl then
				nebenher(Gefahren.kreisAngriff, p, 5, 0.9, schaden(1.1), element, lebt)
				task.wait(0.45)
			else
				Gefahren.kreisAngriff(p, 5, 0.9, schaden(1.1), element, lebt)
			end
		end
		task.wait(0.3)
	end

	-- Kreise unter dir und daneben, danach rutschiger Frostboden (macht langsam)
	function A.Moorgriff(ziel)
		stehen(1.6)
		ausholen("Stampfer", 1.2)
		local punkte = { amBoden(ziel.Position) }
		for _ = 1, 4 do
			table.insert(punkte, zufallsPunkt(0.8))
		end
		for i, p in punkte do
			if i < #punkte then
				nebenher(Gefahren.kreisAngriff, p, 6, 1.2, schaden(1.3), "Frost", lebt)
			else
				Gefahren.kreisAngriff(p, 6, 1.2, schaden(1.3), "Frost", lebt)
			end
		end
		if lebt() then
			for _, p in punkte do
				bodenFlaeche(CFrame.new(p), Vector3.new(9, 0.3, 9), 5, 0.15, "Frost")
			end
		end
		erschoepft()
	end

	-- Taucht ab (unverwundbar), Kreise folgen dir, taucht mit einem großen Schlag wieder auf
	function A.Abtauchen(ziel)
		unverwundbar(6)
		stehen(6)
		ausholen("Stampfer", 0.6)
		task.wait(0.6)
		if not lebt() then
			return
		end
		koerper.Anchored = true
		local oben = koerper.CFrame
		Effekte.einschlag(boden() + Vector3.new(0, 0.2, 0), 8, Color3.fromRGB(90, 110, 80), "Koerper")
		TweenService:Create(koerper, TweenInfo.new(0.5), { CFrame = oben - Vector3.new(0, 18 * g, 0) }):Play()
		task.wait(0.6)
		local letzte = boden()
		for i = 1, 3 do
			if not lebt() or not ziel.Parent then
				break
			end
			letzte = amBoden(ziel.Position)
			if i < 3 then
				nebenher(Gefahren.kreisAngriff, letzte, 6, 1.0, schaden(1.3), element, lebt)
				task.wait(0.7)
			end
		end
		if lebt() then
			-- Auftauchen genau dort, wo die letzte Warnung war
			setzen(aufBodenHoehe(letzte) - Vector3.new(0, 18 * g, 0))
			local ende = CFrame.new(aufBodenHoehe(letzte)) * koerper.CFrame.Rotation
			nebenher(function()
				task.wait(0.8)
				if lebt() then
					TweenService:Create(koerper, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = ende }):Play()
				end
			end)
			Gefahren.kreisAngriff(letzte, 10 * g, 1.1, schaden(2), element, lebt)
			task.wait(0.4)
		end
		koerper.Anchored = false
		monster:SetAttribute("Unverwundbar", 0)
		if lebt() then
			erschoepft(1.3)
		end
	end

	-- Erst die eine Hälfte der Arena (wo du stehst), dann die andere
	function A.Flutwelle(ziel)
		stehen(4)
		ausholen("Ruf", 1.4)
		local seite = flach(ziel.Position - arena.mitte, drehen(koerper.CFrame.LookVector, 90))
		halbeArena(seite, 1.4, 2)
		if not lebt() then
			return
		end
		ausholen("Ruf", 1.2)
		halbeArena(-seite, 1.2, 2)
		erschoepft()
	end

	-- HÖHLENMUTTER ---------------------------------------------------------
	-- Langsame Geschosse und ein Netz am Boden, das bremst
	function A.Netzschuss(ziel)
		stehen(1.4)
		ausholen("Wurf", 0.7)
		local r = drehenZu(ziel.Position)
		local netz = amBoden(ziel.Position)
		task.wait(0.7)
		if not lebt() then
			return
		end
		local start = koerper.Position + Vector3.new(0, 2 * g, 0)
		for _, w in { -14, 0, 14 } do
			local richtung = drehen(r, w)
			Gefahren.geschoss(start + richtung * 3, richtung, 26, schaden(0.9), "Frost", { arena.ordner })
		end
		Gefahren.kreisAngriff(netz, 7, 0.8, schaden(0.6), "Frost", lebt)
		if lebt() then
			bodenFlaeche(CFrame.new(netz), Vector3.new(12, 0.3, 12), 6, 0.1, "Frost")
		end
		erschoepft(0.7)
	end

	-- Ein Ei: zerschlag es schnell, sonst schlüpfen Spinnlinge
	local function eiLegen(pos)
		local ei = Instance.new("Model")
		ei.Name = "Monster"
		local schale = Instance.new("Part")
		schale.Name = "HumanoidRootPart"
		schale.Shape = Enum.PartType.Ball
		schale.Size = Vector3.new(3.2, 3.2, 3.2)
		schale.Color = Color3.fromRGB(190, 200, 215)
		schale.Material = Enum.Material.SmoothPlastic
		schale.Anchored = true
		schale.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0))
		schale:SetAttribute("Beinhoehe", 0)
		schale.Parent = ei
		local glimmen = Instance.new("PointLight")
		glimmen.Color = def.Augen or Color3.fromRGB(100, 230, 255)
		glimmen.Range = 8
		glimmen.Brightness = 1
		glimmen.Parent = schale
		local h = Instance.new("Humanoid")
		local lebenFaktor = def.BossLebenFaktor or Einstellungen.BossLebenFaktor
		h.MaxHealth = math.max(10, math.floor(def.Leben / lebenFaktor * 0.5))
		h.Health = h.MaxHealth
		h.WalkSpeed = 0
		h.DisplayName = "Spinnenei"
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		h.Parent = ei
		ei.PrimaryPart = schale
		ei:SetAttribute("Schwer", true) -- kein Rückstoß
		ei:SetAttribute("Grundtempo", 0)
		ei:AddTag("Monster")
		ei.Parent = arena.ordner
		h.Died:Connect(function()
			Effekte.funken(schale.Position, Color3.fromRGB(200, 230, 255), true)
			task.wait(0.2)
			ei:Destroy()
		end)
		-- Pulsiert immer stärker, bis es schlüpft
		TweenService:Create(glimmen, TweenInfo.new(6), { Brightness = 4, Range = 14 }):Play()
		task.delay(6.5, function()
			if ei.Parent and h.Health > 0 and lebt() then
				Effekte.einschlag(pos + Vector3.new(0, 0.2, 0), 3, Color3.fromRGB(150, 220, 255), "Frost")
				ei:Destroy()
				gehilfenRufen(2)
			end
		end)
	end

	function A.Eiablage()
		stehen(1.6)
		ausholen("Ruf", 1.0)
		task.wait(1.0)
		if not lebt() then
			return
		end
		local anzahl = if phase >= 3 then 4 else 3
		for i = 1, anzahl do
			local w = (i / anzahl) * math.pi * 2 + math.random()
			local pos = boden() + Vector3.new(math.cos(w), 0, math.sin(w)) * (8 + math.random() * 6)
			-- In der Arena bleiben
			local vonMitte = pos - arena.mitte
			if Vector3.new(vonMitte.X, 0, vonMitte.Z).Magnitude > R - 5 then
				pos = arena.mitte + flach(vonMitte) * (R - 5) + Vector3.new(0, 0.1, 0)
			end
			eiLegen(pos)
		end
		melden("Zerschlag die Eier, bevor sie schlüpfen!")
		task.wait(0.4)
	end

	-- Viele kleine Kreise überall in der Arena
	function A.Kristallregen(ziel)
		stehen(1.4)
		ausholen("Ruf", 0.8)
		local punkte = { amBoden(ziel.Position) }
		for _ = 1, (if phase >= 3 then 12 else 9) do
			table.insert(punkte, zufallsPunkt(0.9))
		end
		for i, p in punkte do
			if i < #punkte then
				nebenher(Gefahren.kreisAngriff, p, 4.5, 1.2, schaden(1.2), "Frost", lebt)
				task.wait(0.08)
			else
				Gefahren.kreisAngriff(p, 4.5, 1.2, schaden(1.2), "Frost", lebt)
			end
		end
		erschoepft(0.8)
	end

	-- Klettert an die Decke (unverwundbar), Kristallregen, stürzt auf dich herab
	function A.Deckenflucht(ziel)
		unverwundbar(8)
		stehen(8)
		ausholen("Sprung", 0.5)
		task.wait(0.5)
		if not lebt() then
			return
		end
		koerper.Anchored = true
		local oben = koerper.CFrame + Vector3.new(0, 32, 0)
		TweenService:Create(koerper, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { CFrame = oben }):Play()
		task.wait(0.9)
		for _ = 1, 2 do
			if not lebt() or not ziel.Parent then
				break
			end
			local punkte = { amBoden(ziel.Position) }
			for _ = 1, 8 do
				table.insert(punkte, zufallsPunkt(0.9))
			end
			for _, p in punkte do
				nebenher(Gefahren.kreisAngriff, p, 4.5, 1.1, schaden(1.2), "Frost", lebt)
			end
			task.wait(1.4)
		end
		if lebt() and ziel.Parent then
			local p = amBoden(ziel.Position)
			setzen(aufBodenHoehe(p) + Vector3.new(0, 32, 0))
			nebenher(function()
				task.wait(0.9)
				if lebt() then
					TweenService:Create(koerper, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(aufBodenHoehe(p)) * koerper.CFrame.Rotation }):Play()
				end
			end)
			Gefahren.kreisAngriff(p, 10 * g, 1.2, schaden(2.2), element, lebt)
			task.wait(0.1)
		end
		koerper.Anchored = false
		monster:SetAttribute("Unverwundbar", 0)
		if lebt() then
			erschoepft(1.6)
		end
	end

	-- 8 Linien vom Boss aus, dann um eine halbe Lücke gedreht noch einmal
	function A.Kristallstern()
		stehen(3)
		ausholen("Stampfer", 1.1)
		local grund = koerper.CFrame.LookVector
		for runde = 0, 1 do
			if not lebt() then
				return
			end
			for i = 1, 8 do
				local r = drehen(flach(grund), i * 45 + runde * 22.5)
				if i < 8 then
					nebenher(Gefahren.linienAngriff, boden(), r, 4, R * 1.6, 1.1, schaden(1.5), "Frost", lebt)
				else
					Gefahren.linienAngriff(boden(), r, 4, R * 1.6, 1.1, schaden(1.5), "Frost", lebt)
				end
			end
		end
		erschoepft()
	end

	-- GLUTKÖNIG -------------------------------------------------------------
	-- Drei Linien nacheinander, jede genau auf dich
	function A.Glutspalt(ziel)
		stehen(3.2)
		for i = 1, 3 do
			if not lebt() or not ziel.Parent then
				break
			end
			local r = drehenZu(ziel.Position)
			ausholen("Schlag", 0.9)
			if i < 3 then
				nebenher(Gefahren.linienAngriff, boden(), r, 6, 44, 0.9, schaden(1.5), element, lebt)
				task.wait(0.7)
			else
				Gefahren.linienAngriff(boden(), r, 6, 44, 0.9, schaden(1.5), element, lebt)
			end
		end
		erschoepft()
	end

	-- Meteore fallen auf dich und um dich herum, danach brennt der Boden
	function A.Meteorschauer(ziel)
		stehen(1.4)
		ausholen("Ruf", 0.8)
		task.wait(0.4)
		local anzahl = if phase >= 3 then 8 else 6
		local punkte = {}
		for i = 1, anzahl do
			if not lebt() or not ziel.Parent then
				break
			end
			local p = amBoden(ziel.Position) + (if i == 1 then Vector3.zero else Vector3.new(math.random(-10, 10), 0, math.random(-10, 10)))
			table.insert(punkte, p)
			Effekte.meteor(p, 1.3, Color3.fromRGB(255, 140, 40), 3)
			nebenher(function()
				Gefahren.kreisAngriff(p, 5, 1.3, schaden(1.3), "Glut", lebt)
				if lebt() then
					bodenFlaeche(CFrame.new(p), Vector3.new(8, 0.3, 8), 4, 0.25, "Glut")
				end
			end)
			task.wait(0.35)
		end
		task.wait(1.3)
		erschoepft(0.8)
	end

	-- Ringe laufen vom Boss nach außen: durchrollen oder Abstand halten
	function A.Lavawelle()
		stehen(3.2)
		ausholen("Stampfer", 1.0)
		local mitte = boden()
		local ringe = { { 0, 8, 1.0 }, { 8, 16, 1.4 }, { 16, 24, 1.8 }, { 24, 34, 2.2 } }
		for i, ring in ringe do
			if i < #ringe then
				nebenher(Gefahren.ringAngriff, mitte, ring[1], ring[2], ring[3], schaden(1.6), "Glut", lebt)
			else
				Gefahren.ringAngriff(mitte, ring[1], ring[2], ring[3], schaden(1.6), "Glut", lebt)
			end
		end
		erschoepft()
	end

	-- Kreuz aus Linien, das sich dreht (drei Runden)
	function A.Glutsaeulen()
		stehen(4)
		ausholen("Ruf", 0.9)
		local grund = flach(koerper.CFrame.LookVector)
		for runde = 0, 2 do
			if not lebt() then
				return
			end
			for i = 1, 4 do
				local r = drehen(grund, i * 90 + runde * 30)
				if i < 4 then
					nebenher(Gefahren.linienAngriff, boden(), r, 5, R * 1.8, 0.9, schaden(1.4), "Glut", lebt)
				else
					Gefahren.linienAngriff(boden(), r, 5, R * 1.8, 0.9, schaden(1.4), "Glut", lebt)
				end
			end
		end
		erschoepft()
	end

	-- Trifft die Hälfte der Arena, auf der du stehst, und lässt sie kurz brennen
	function A.Hammerschlag(ziel)
		stehen(2.2)
		local seite = flach(ziel.Position - arena.mitte, koerper.CFrame.LookVector)
		drehenZu(arena.mitte + seite * 10)
		ausholen("Stampfer", 1.4)
		halbeArena(seite, 1.4, 2.2)
		if lebt() then
			local mitte = arena.mitte + seite * (R / 2)
			bodenFlaeche(CFrame.lookAt(mitte, mitte + seite), Vector3.new(R * 2, 0.3, R), 3, 0.35, "Glut")
		end
		erschoepft()
	end

	---------------------------------------------------------------------
	-- PHASENWECHSEL
	---------------------------------------------------------------------
	local function phasenwechsel(neu)
		phase = neu
		monster:SetAttribute("Phase", neu)
		local info = daten and daten.Phasen and daten.Phasen[neu]
		melden(if info then info.Text else def.Name .. (if neu == 2 then " tobt!" else " ist rasend vor Wut!"))
		-- Brüllen: kurz unverwundbar, Druckwelle
		unverwundbar(2)
		stehen(1.6)
		ausholen("Ruf", 1.2)
		Effekte.ring(boden() + Vector3.new(0, 0.3, 0), R, def.Augen or Color3.fromRGB(255, 120, 40))
		task.wait(1.4)
		if not lebt() then
			return
		end
		if neu == 3 then
			monster:SetAttribute("Grundtempo", (monster:GetAttribute("Grundtempo") or 10) * 1.2)
		end
		if info then
			if info.Gehilfen then
				gehilfenRufen(info.Gehilfen)
			end
			local angriff = info.Angriff and A[info.Angriff]
			local ziel = MonsterBauer.naechsterSpieler(koerper.Position, 150)
			if angriff and ziel then
				angriff(ziel)
			end
		else
			-- Bosse ohne eigenen Ablauf: Diener und (Phase 2) brennender Rand wie früher
			gehilfenRufen(3)
			if neu == 2 then
				for i = 1, 16 do
					local w = i / 16 * math.pi * 2
					local pos = arena.mitte + Vector3.new(math.cos(w), 0.1, math.sin(w)) * (R - 4)
					bodenFlaeche(CFrame.new(pos), Vector3.new(8, 0.3, 8), 600, 0.25)
				end
			end
		end
	end

	humanoid.HealthChanged:Connect(function()
		local anteil = humanoid.Health / humanoid.MaxHealth
		local soll = if anteil <= 0.33 then 3 elseif anteil <= 0.66 then 2 else 1
		if soll > phase and (wartendePhase or 0) < soll then
			wartendePhase = soll
		end
	end)

	-- Welcher große Angriff kommt als Nächstes? Zufällig, aber nie zweimal derselbe hintereinander.
	local letzter = nil
	local function naechsterAngriff()
		local liste
		if daten then
			liste = daten.Angriffe[phase] or daten.Angriffe[#daten.Angriffe]
		else
			liste = def.Angriffe or { "Stampfer" }
		end
		local auswahl = {}
		for _, name in liste do
			-- "Gehilfen" bei Bossen ohne eigenen Ablauf erst ab Phase 2 (wie früher)
			local erlaubt = not ((name == "Adds" or name == "Gehilfen") and phase == 1 and not daten)
			if name ~= letzter and erlaubt and A[name] then
				table.insert(auswahl, name)
			end
		end
		local name = if #auswahl > 0 then auswahl[math.random(1, #auswahl)] else "Stampfer"
		letzter = name
		return A[name]
	end

	---------------------------------------------------------------------
	-- TOD: einzigartige Beute
	---------------------------------------------------------------------
	humanoid.Died:Connect(function()
		local id = monster:GetAttribute("LetzterAngreifer")
		local player = id and game:GetService("Players"):GetPlayerByUserId(id)
		-- Jeder Spieler im Kampf würfelt seine eigene einzigartige Beute
		local liste = kaempfer()
		if #liste == 0 and player then
			liste = { player }
		end
		for _, p in liste do
			if p.Parent then
				BossBeute.fallenLassen(boden(), p, def.Name, daten, def.Stufe or 1)
			end
		end
		-- Gehilfen sterben mit ihrem Meister
		for _, m in gehilfen do
			local h = m.Parent and m:FindFirstChildOfClass("Humanoid")
			if h then
				h.Health = 0
			end
		end
	end)

	---------------------------------------------------------------------
	-- HAUPTSCHLEIFE
	---------------------------------------------------------------------
	task.spawn(function()
		-- INTRO
		unverwundbar(Einstellungen.BossIntro)
		stehen(Einstellungen.BossIntro)
		for _, p in kaempfer() do
			introRemote:FireClient(p, monster)
		end
		task.wait(Einstellungen.BossIntro * 0.55)
		ausholen("Ruf", 1.0) -- Brüllen, während der Name eingeblendet ist
		task.wait(Einstellungen.BossIntro * 0.45)

		local letzterGrosser = os.clock() - 2
		local letzterSchlag = 0
		local reichweite = 3 + koerper.Size.Z / 2
		while lebt() do
			-- Phasenwechsel zuerst (läuft nie mitten in einem anderen Angriff)
			if wartendePhase and wartendePhase > phase then
				local neu = phase + 1
				if wartendePhase <= neu then
					wartendePhase = nil
				end
				humanoid:MoveTo(koerper.Position)
				phasenwechsel(neu)
				letzterGrosser = os.clock()
			end
			-- Raserei, wenn der Kampf zu lange dauert
			if not wut and jetzt() >= (monster:GetAttribute("WutAb") or math.huge) then
				wut = true
				monster:SetAttribute("Wut", true)
				monster:SetAttribute("Grundtempo", (monster:GetAttribute("Grundtempo") or 10) * 1.25)
				Zustaende.tempoAktualisieren(monster)
				melden(def.Name .. " gerät in RASEREI!")
				Effekte.ring(boden() + Vector3.new(0, 0.3, 0), R, Color3.fromRGB(255, 40, 30))
			end

			local ziel, player, abstand = MonsterBauer.naechsterSpieler(koerper.Position, 150)
			if lebt() and ziel and player and not Zustaende.handlungsunfaehig(monster) then
				local pause = (if phase == 1 then 4.2 elseif phase == 2 then 3.4 else 2.6) * (if wut then 0.6 else 1)
				if os.clock() - letzterGrosser > pause then
					humanoid:MoveTo(koerper.Position)
					naechsterAngriff()(ziel)
					-- In Phase 3 und in Raserei hängt der Boss manchmal gleich noch einen Angriff an
					if lebt() and (phase == 3 or wut) and math.random() < 0.3 then
						local z = MonsterBauer.naechsterSpieler(koerper.Position, 150)
						if z then
							naechsterAngriff()(z)
						end
					end
					letzterGrosser = os.clock()
				else
					-- Dazwischen: zum Spieler laufen und normal zuschlagen
					if abstand > reichweite then
						humanoid:MoveTo(ziel.Position)
					elseif os.clock() - letzterSchlag > 1.6 then
						letzterSchlag = os.clock()
						humanoid:MoveTo(koerper.Position)
						stehen(0.8)
						drehenZu(ziel.Position)
						ausholen("Schlag", 0.6)
						task.wait(0.6)
						if lebt() and ziel.Parent and (ziel.Position - koerper.Position).Magnitude < reichweite + 2 then
							Kampf.spielerTreffen(player, schaden(1), element, "Angriff")
						end
					end
				end
			elseif lebt() then
				humanoid:MoveTo(koerper.Position)
			end
			task.wait(0.2)
		end
	end)

	-- Für die Tests ohne Studio (tests/test_bosse.luau): Angriffe einzeln aufrufen können
	Bosse._fuerTests = { angriffe = A, phasenwechsel = phasenwechsel }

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
