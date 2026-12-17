-- Kampf.luau (ModuleScript)
-- Die Kampfregeln an EINER Stelle:
--   * Kampf.treffen:        ein Spieler trifft ein Monster (Schadensformel, Krit, Zustände, Lebensraub)
--   * Kampf.spielerTreffen: ein Monster trifft einen Spieler (Ausweichen, Rüstung, Widerstände, Schutzschild)
--
-- SCHADENSFORMEL (für jede Schadensart einzeln: Körper, Glut, Frost, Sturm)
--   1. Grundschaden = Grundschaden des Charakters (W_Schaden) × Faktor des Skills × Anteil der Schadensart
--      (+ fester Elementarschaden von Items, z. B. "+5 Glutschaden")
--   2. × (1 + Summe aller "erhöht"-Boni / 100)      ← erhöht: wird ADDIERT
--   3. × jeder "mehr"-Bonus einzeln                  ← mehr: wird MALGENOMMEN
--   4. kritischer Treffer: × (1 + Kritbonus / 100)
--   5. Verteidigung des Monsters: Widerstand, Schock, gebrochene Rüstung, Schild von vorne …

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Skills = require(ReplicatedStorage.Skills)
local Werte = require(ReplicatedStorage.Werte)
local Aufstieg = require(ReplicatedStorage.Aufstieg)
local Effekte = require(script.Parent.Effekte)
local Zustaende = require(script.Parent.Zustaende)

local trefferRemote = ReplicatedStorage.Remotes.Treffer -- sagt dem Gerät: du hast getroffen (Trefferstopp, Ton)

local Kampf = {}

local ELEMENTE = { "Koerper", "Glut", "Frost", "Sturm" }
local PROZENT_NAME = { Koerper = "KoerperProzent", Glut = "GlutProzent", Frost = "FrostProzent", Sturm = "SturmProzent" }

local function jetzt()
	return workspace:GetServerTimeNow()
end

local function w(player, name, standard)
	return player:GetAttribute("W_" .. name) or standard or 0
end

-- Mechanik der Aufstiegsklasse (siehe Aufstieg.luau), 0 = nicht vorhanden
local function a(player, name)
	return player:GetAttribute("W_A_" .. name) or 0
end
local R = Aufstieg.Regeln
local CollectionService = game:GetService("CollectionService")

-- Lebensanteil (0 bis 1) eines Humanoids
local function anteil(humanoid)
	return if humanoid and humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 1
end

-- Kurzer leuchtender Blitz zwischen zwei Stellen (Kettenblitz)
local Debris = game:GetService("Debris")
local function blitzZeigen(von, bis)
	local laenge = (bis - von).Magnitude
	if laenge < 0.5 then
		return
	end
	local strahl = Instance.new("Part")
	strahl.Name = "Kettenblitz"
	strahl.Anchored = true
	strahl.CanCollide = false
	strahl.CanQuery = false
	strahl.CanTouch = false
	strahl.Material = Enum.Material.Neon
	strahl.Color = Color3.fromRGB(150, 210, 255)
	strahl.Size = Vector3.new(0.25, 0.25, laenge)
	strahl.CFrame = CFrame.lookAt((von + bis) / 2, bis)
	strahl.Parent = workspace:FindFirstChild("Effekte") or workspace
	Debris:AddItem(strahl, 0.15)
end

-- Lebende Monster in der Nähe einer Stelle (ohne "ausser")
local function monsterInDerNaehe(stelle, radius, ausser)
	local liste = {}
	for _, m in CollectionService:GetTagged("Monster") do
		local h = m:FindFirstChildOfClass("Humanoid")
		local wurzel = m:FindFirstChild("HumanoidRootPart")
		if m ~= ausser and h and wurzel and h.Health > 0 and (wurzel.Position - stelle).Magnitude <= radius then
			table.insert(liste, m)
		end
	end
	return liste
end

-- Findet zu einem Teil das Monster, zu dem es gehört (oder nil)
function Kampf.monsterVon(teil)
	local model = teil:FindFirstAncestorOfClass("Model")
	while model do
		if model:HasTag("Monster") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- Hat der Spieler gerade den Kriegsruf aktiv?
function Kampf.kriegsrufAktiv(player)
	return (player:GetAttribute("KriegsrufBis") or 0) > jetzt()
end

-- EIN SPIELER TRIFFT EIN MONSTER.
-- skill = ausgerechnete Skill-Werte (Skills.werte), info = Zusatzangaben:
--   Faktor (z. B. 1.6 beim Combo-Finale, 0.5 beim Nachhall), Von (Position des Angreifers),
--   Rueckstoss, WuchtExtra, ZusatzGlut (Anteil, z. B. 0.4 durch die Glutwall), Schwer (schwerer Treffer)
-- Gibt den Schaden zurück.
function Kampf.treffen(player, monster, skill, info)
	info = info or {}
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	local wurzel = monster:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		return 0
	end

	-- Bosse sind während Intro und Phasenwechsel kurz unverwundbar (Bosse.luau)
	if (monster:GetAttribute("Unverwundbar") or 0) > jetzt() then
		if os.clock() - (monster:GetAttribute("ImmunHinweis") or 0) > 0.6 then
			monster:SetAttribute("ImmunHinweis", os.clock())
			Effekte.hinweis(wurzel, "Unverwundbar", Color3.fromRGB(200, 200, 220))
		end
		return 0
	end

	local grund = w(player, "Schaden", Einstellungen.SchwertSchaden) * skill.Faktor * (info.Faktor or 1)
	local istNahkampf = Skills.hatTag(skill, "Nahkampf")
	local istGeschoss = Skills.hatTag(skill, "Geschoss")
	local istFlaeche = Skills.hatTag(skill, "Flaeche")

	-- 1. Grundschaden je Schadensart
	local teile = {}
	for _, element in ELEMENTE do
		teile[element] = grund * (skill.Elemente[element] or 0)
	end
	if not skill.RoheGewalt then
		teile.Glut += w(player, "GlutSchaden") * skill.Faktor * (info.Faktor or 1)
		teile.Frost += w(player, "FrostSchaden") * skill.Faktor * (info.Faktor or 1)
		teile.Sturm += w(player, "SturmSchaden") * skill.Faktor * (info.Faktor or 1)
		if info.ZusatzGlut then
			teile.Glut += grund * info.ZusatzGlut
		end
	end

	-- 2. "erhöht" (addiert) und 3. "mehr" (malgenommen)
	local erhoehtAlle = w(player, "SchadenProzent")
		+ (if istNahkampf then w(player, "NahkampfProzent") else 0)
		+ (if istGeschoss then w(player, "GeschossProzent") else 0)
		+ (if istFlaeche then w(player, "FlaecheProzent") else 0)
	local mehr = skill.MehrFaktor * (1 + w(player, "MehrSchaden") / 100)
	if Kampf.kriegsrufAktiv(player) then
		mehr *= 1.25
	end
	-- KONTER: Wer einem Angriff mit der Rolle ausgewichen ist, macht kurz mehr Schaden
	if (player:GetAttribute("KonterBis") or 0) > jetzt() then
		mehr *= 1 + Einstellungen.KonterBonus
	end

	-- 4. Kritischer Treffer?
	local krit = math.random() * 100 < w(player, "Krit", Einstellungen.GrundKrit)
	local kritFaktor = if krit then 1 + w(player, "KritBonus", Einstellungen.KritBonus) / 100 else 1

	-- AUFSTIEGSKLASSE: bedingte "mehr"-Boni
	local spielerHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local meinLeben = anteil(spielerHum)
	if info.Schwer then
		mehr *= 1 + a(player, "SchwerMehr") / 100
	end
	if krit then
		mehr *= 1 + a(player, "KritMehr") / 100
	end
	if anteil(humanoid) < R.HinrichtenGrenze then
		mehr *= 1 + a(player, "HinrichtenMehr") / 100
	end
	if meinLeben >= R.VolleLebenGrenze then
		mehr *= 1 + a(player, "VolleLebenMehr") / 100
	elseif meinLeben < R.NiedrigLebenGrenze then
		mehr *= 1 + a(player, "NiedrigLebenMehr") / 100
	end
	if (player:GetAttribute("RauschBis") or 0) > jetzt() then
		mehr *= 1 + a(player, "RauschMehr") / 100
	end
	if Kampf.kriegsrufAktiv(player) then
		mehr *= 1 + a(player, "KriegsrufMehr") / 100
	end
	if Zustaende.aktiv(monster, "Unterkuehlt") then
		mehr *= 1 + a(player, "UnterkuehltMehr") / 100
	end
	if Zustaende.aktiv(monster, "Brennt") then
		mehr *= 1 + a(player, "BrennendMehr") / 100
	end
	if Zustaende.aktiv(monster, "Geschockt") then
		mehr *= 1 + a(player, "GeschocktMehr") / 100
	end
	if Zustaende.handlungsunfaehig(monster) or Zustaende.aktiv(monster, "Gebrochen") then
		mehr *= 1 + a(player, "WehrlosMehr") / 100
	end

	-- 5. Verteidigung des Monsters
	local bonus = 1
	if Zustaende.aktiv(monster, "Geschockt") then
		bonus *= 1 + Einstellungen.Schock.MehrSchaden
	end
	if Zustaende.aktiv(monster, "Erschoepft") then
		bonus *= 1.3
	end
	local wehrlos = Zustaende.handlungsunfaehig(monster) or Zustaende.aktiv(monster, "Gebrochen")
	if wehrlos and skill.Zerschmettern > 0 then
		bonus *= 1 + skill.Zerschmettern / 100
	end
	if Zustaende.handlungsunfaehig(monster) and info.Schwer then
		bonus *= 1 + Einstellungen.Zerschmettern
	end
	-- Schildträger blocken Treffer von vorne (außer sie sind betäubt oder eingefroren)
	if monster:GetAttribute("Schildtraeger") and not Zustaende.handlungsunfaehig(monster) and info.Von then
		local zumAngreifer = info.Von - wurzel.Position
		zumAngreifer = Vector3.new(zumAngreifer.X, 0, zumAngreifer.Z)
		if zumAngreifer.Magnitude > 0.1 and wurzel.CFrame.LookVector:Dot(zumAngreifer.Unit) > 0.35 then
			bonus *= 0.3
			Effekte.hinweis(wurzel, "Geblockt", Color3.fromRGB(200, 200, 220))
		end
	end

	local zufall = 0.9 + math.random() * 0.2 -- 90 % bis 110 %, das wirkt lebendiger
	local gesamt = 0
	local staerkstes, staerksterWert = "Koerper", 0
	for _, element in ELEMENTE do
		local wert = teile[element]
		if wert > 0 then
			wert *= 1 + (erhoehtAlle + w(player, PROZENT_NAME[element])) / 100
			wert *= mehr * kritFaktor * bonus * zufall
			local res = monster:GetAttribute("Res_" .. element) or 0
			wert *= 1 - math.clamp(res, -100, 90) / 100
			if element == "Koerper" and Zustaende.aktiv(monster, "Gebrochen") then
				wert *= 1 + Einstellungen.Gebrochen.MehrKoerper
			end
			teile[element] = wert
			gesamt += wert
			if wert > staerksterWert then
				staerkstes, staerksterWert = element, wert
			end
		end
	end
	gesamt = math.max(1, math.floor(gesamt))

	monster:SetAttribute("LetzterAngreifer", player.UserId) -- für Gold, Beute und Erfahrung
	monster:SetAttribute("LetzterTreffer", jetzt())
	if humanoid.Health - gesamt <= 0 then
		-- Woran ist es gestorben? Das Gerät zeigt einen passenden Tod (Eis zerspringt, Asche …)
		monster:SetAttribute("TodElement", if Zustaende.aktiv(monster, "Eingefroren") then "Eis" else staerkstes)
		monster:SetAttribute("Ueberschuss", (gesamt - humanoid.Health) / humanoid.MaxHealth)
	end
	humanoid:TakeDamage(gesamt)

	-- ZUSTÄNDE
	local maxLeben = math.max(1, humanoid.MaxHealth)
	if teile.Glut > 0 then
		local chance = Einstellungen.Brand.Chance + w(player, "Brandchance") + skill.Brandchance
		if math.random() * 100 < chance then
			local dps = teile.Glut * Einstellungen.Brand.Anteil * (if w(player, "R_EwigeGlut") > 0 then 2 else 1)
				* (1 + a(player, "BrandMehr") / 100)
			Zustaende.brennen(monster, dps, Einstellungen.Brand.Dauer, player)
		end
	end
	if teile.Frost > 0 then
		Zustaende.kaelte(monster, teile.Frost / maxLeben * skill.KaelteFaktor * (1 + a(player, "KaelteMehr") / 100))
	end
	if teile.Sturm > 0 then
		local chance = Einstellungen.Schock.Chance + w(player, "Schockchance") + skill.Schockchance
		if math.random() * 100 < chance then
			Zustaende.schocken(monster)
		end
	end
	local wucht = gesamt / maxLeben * Einstellungen.Wucht.Aufbau * (skill.Wucht or 1) * skill.WuchtFaktor
		* (1 + w(player, "WuchtProzent") / 100) * (info.WuchtExtra or 1) * (if Kampf.kriegsrufAktiv(player) then 1.5 else 1)
	-- Auch kleine Treffer füllen die Leiste ein wenig
	Zustaende.wucht(monster, math.max(wucht, (skill.Wucht or 1) * 2))
	if skill.Bricht then
		Zustaende.brechen(monster)
	end

	-- LEBENSRAUB
	local raub = w(player, "Lebensraub") + skill.Lebensraub
	local figur = player.Character
	local spielerHumanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if raub > 0 and spielerHumanoid and spielerHumanoid.Health > 0 then
		spielerHumanoid.Health = math.min(spielerHumanoid.MaxHealth, spielerHumanoid.Health + gesamt * raub / 100)
	end

	-- AUFSTIEG: Kettenblitz (Sturmtreffer springt auf einen zweiten Gegner) und Siege
	if teile.Sturm > 0 and not info.Kette and math.random() * 100 < a(player, "Kettenblitz") then
		local naechste = monsterInDerNaehe(wurzel.Position, R.KettenblitzRadius, monster)
		if #naechste > 0 then
			local ziel = naechste[math.random(#naechste)]
			local zielHum = ziel:FindFirstChildOfClass("Humanoid")
			local zielWurzel = ziel:FindFirstChild("HumanoidRootPart")
			local sprung = math.max(1, math.floor(teile.Sturm * R.KettenblitzAnteil))
			ziel:SetAttribute("LetzterAngreifer", player.UserId)
			zielHum:TakeDamage(sprung)
			blitzZeigen(wurzel.Position, zielWurzel.Position)
			Effekte.treffer(zielWurzel.Position, Skills.ElementFarben.Sturm, false, "Sturm", wurzel.Position, zielHum.Health <= 0)
		end
	end
	if humanoid.Health <= 0 then
		Kampf.sieg(player, monster, wurzel.Position, maxLeben)
	end

	-- RÜCKSTOSS (schwere Monster und Bosse nicht)
	if info.Von and not monster:GetAttribute("Schwer") and not Zustaende.handlungsunfaehig(monster) then
		local weg = wurzel.Position - info.Von
		weg = Vector3.new(weg.X, 0, weg.Z)
		if weg.Magnitude > 0.01 then
			wurzel:ApplyImpulse((weg.Unit * (info.Rueckstoss or 18) + Vector3.new(0, 6, 0)) * wurzel.AssemblyMass)
		end
	end

	-- Funken und Rückmeldung an das Gerät (Trefferstopp, Ton)
	-- Alle Geräte zeigen den Treffer (Funken, Blut, Element-Effekt). Der Angreifer bekommt
	-- zusätzlich "Treffer": Hitstop, Kamerawackeln, Ton und (falls eingeschaltet) die Schadenszahl.
	local farbe = Skills.ElementFarben[staerkstes]
	local stelle = wurzel.Position + Vector3.new(0, 1, 0)
	local toetlich = humanoid.Health <= 0
	Effekte.treffer(stelle, farbe, krit, staerkstes, info.Von, toetlich)
	trefferRemote:FireClient(player, krit, info.Schwer == true or krit, stelle, staerkstes, gesamt, toetlich, monster)
	return gesamt
end

---------------------------------------------------------------------
-- SIEG: Ein Spieler hat ein Monster besiegt. Hier wirken die Sieg-Mechaniken der Aufstiegsklassen.
---------------------------------------------------------------------
function Kampf.sieg(player, monster, stelle, maxLeben)
	if monster:GetAttribute("SiegGezaehlt") then
		return -- nur einmal pro Monster
	end
	monster:SetAttribute("SiegGezaehlt", true)
	local t = jetzt()
	if a(player, "RauschMehr") > 0 then
		player:SetAttribute("RauschBis", t + R.RauschDauer)
	end
	local figur = player.Character
	local hum = figur and figur:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and a(player, "TotLeben") > 0 then
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * a(player, "TotLeben") / 100)
	end
	if a(player, "TotMana") > 0 then
		local max = w(player, "Mana")
		player:SetAttribute("Mana", math.min(max, (player:GetAttribute("Mana") or 0) + max * a(player, "TotMana") / 100))
	end
	if math.random() * 100 < a(player, "TotKriegsruf") then
		player:SetAttribute("KriegsrufBis", math.max(player:GetAttribute("KriegsrufBis") or 0, t + R.KriegsrufDauer))
	end
	-- Explosion: trifft andere Monster in der Nähe mit einem Teil des Lebens des besiegten Monsters
	local explosion = a(player, "TotExplosion")
	if explosion > 0 and not monster:GetAttribute("Boss") then
		local schaden = math.max(1, math.floor(maxLeben * explosion / 100))
		Effekte.explosion(stelle, R.ExplosionRadius, Skills.ElementFarben.Glut, "Glut")
		for _, m in monsterInDerNaehe(stelle, R.ExplosionRadius, monster) do
			local h = m:FindFirstChildOfClass("Humanoid")
			local res = m:GetAttribute("Res_Glut") or 0
			m:SetAttribute("LetzterAngreifer", player.UserId)
			h:TakeDamage(math.max(1, math.floor(schaden * (1 - math.clamp(res, -100, 90) / 100))))
		end
	end
end

---------------------------------------------------------------------
-- EIN MONSTER TRIFFT EINEN SPIELER
-- art = "Angriff" (kann ausgewichen werden), "Flaeche" (Bodenwarnungen, Explosionen) oder "Dauer" (brennender Boden)
-- element = "Koerper", "Glut", "Frost" oder "Sturm"
-- Gibt den echten Schaden zurück (0 = nichts passiert).
---------------------------------------------------------------------
local spielerBrand = {} -- spielerBrand[player] = { dps, bis }

function Kampf.spielerTreffen(player, schaden, element, art)
	element = element or "Koerper"
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		return 0
	end
	if (player:GetAttribute("UnverwundbarBis") or 0) > jetzt() then
		-- Mitten durch einen Angriff gerollt: Das lohnt sich! Kurzer Schadensbonus ("Konter").
		-- (Nicht bei Flächen, die nur langsam brennen: art = "Dauer")
		if art ~= "Dauer" then
			if (player:GetAttribute("KonterBis") or 0) < jetzt() + Einstellungen.KonterDauer - 0.5 then
				Effekte.hinweis(wurzel, "Ausgewichen!", Color3.fromRGB(150, 230, 150))
			end
			player:SetAttribute("KonterBis", jetzt() + Einstellungen.KonterDauer)
		end
		return 0
	end
	-- Ausweichen (nur gegen Angriffe, nicht gegen Flächen)
	if art == "Angriff" and math.random() * 100 < w(player, "Ausweichen") then
		Effekte.hinweis(wurzel, "Ausgewichen", Color3.fromRGB(150, 230, 150))
		return 0
	end

	local echt
	if element == "Koerper" then
		echt = schaden * (1 - Werte.ruestungSchutz(w(player, "Ruestung"), schaden))
	else
		echt = schaden * (1 - w(player, "Res" .. element) / 100)
	end
	-- Aufstiegsklasse: Blocken und weniger erlittener Schaden
	if art == "Angriff" and math.random() * 100 < a(player, "Block") then
		Effekte.hinweis(wurzel, "Geblockt", Color3.fromRGB(220, 200, 150))
		return 0
	end
	local weniger = if element == "Koerper" then a(player, "WenigerKoerper") else a(player, "WenigerElement")
	if (player:GetAttribute("Schild") or 0) > 0 then
		weniger += a(player, "SchildWeniger")
	end
	echt *= 1 - math.clamp(weniger, 0, 60) / 100
	echt = math.max(1, math.floor(echt))

	-- Schutzschild fängt zuerst ab
	player:SetAttribute("LetzterTreffer", jetzt())
	local schild = player:GetAttribute("Schild") or 0
	if schild > 0 then
		local abgefangen = math.min(schild, echt)
		player:SetAttribute("Schild", schild - abgefangen)
		echt -= abgefangen
	end
	if echt > 0 then
		humanoid:TakeDamage(echt)
		Kampf.zeitumkehrPruefen(player, humanoid, wurzel)
	end

	-- Zustände für Spieler: Frost verlangsamt, Glut brennt nach
	if element == "Frost" then
		player:SetAttribute("UnterkuehltBis", jetzt() + 2)
	elseif element == "Glut" then
		spielerBrand[player] = { dps = math.max(1, schaden * 0.08), bis = jetzt() + 3 }
		player:SetAttribute("BrenntBis", jetzt() + 3)
	end
	return echt
end

-- ZEITUMKEHR (Zeitbieger): Fällt das Leben unter die Grenze, kommt ein Teil zurück (mit Abklingzeit)
function Kampf.zeitumkehrPruefen(player, humanoid, wurzel)
	if a(player, "Zeitumkehr") <= 0 or humanoid.Health <= 0 then
		return
	end
	if anteil(humanoid) >= R.ZeitumkehrGrenze or (player:GetAttribute("ZeitumkehrBereit") or 0) > jetzt() then
		return
	end
	player:SetAttribute("ZeitumkehrBereit", jetzt() + R.ZeitumkehrAbklingzeit)
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * R.ZeitumkehrHeilung)
	Effekte.hinweis(wurzel, "Zeitumkehr!", Color3.fromRGB(240, 215, 130))
	Effekte.funkeln(player.Character, Color3.fromRGB(240, 215, 130))
end

-- Brand bei Spielern: jede halbe Sekunde ein wenig Schaden
task.spawn(function()
	while true do
		task.wait(0.5)
		local t = jetzt()
		for player, b in spielerBrand do
			local figur = player.Parent and player.Character
			local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
			if not humanoid or b.bis < t then
				spielerBrand[player] = nil
			elseif humanoid.Health > 0 then
				local schaden = b.dps * 0.5 * (1 - w(player, "ResGlut") / 100)
				humanoid:TakeDamage(schaden)
				player:SetAttribute("LetzterTreffer", t)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	spielerBrand[player] = nil
end)

return Kampf
