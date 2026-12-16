-- Zustaende.luau (ModuleScript)
-- Zustände von Monstern, die durch Schadensarten entstehen:
--   Glut   → BRAND: Schaden über Zeit
--   Frost  → UNTERKÜHLT: langsamer. Die Kälteleiste füllt sich, ist sie voll: EINGEFROREN (kann nichts tun)
--   Sturm  → GESCHOCKT: nimmt mehr Schaden von allem
--   Wucht  → die Wuchtleiste füllt sich mit schweren Treffern, ist sie voll: BETÄUBT (kann nichts tun)
--   Erdstoß → GEBROCHEN: Rüstung kaputt, nimmt mehr Körperschaden
--
-- Alles steht als Attribut am Monster (Endzeitpunkt in Server-Zeit), damit die Monster-KI
-- (MonsterBauer.luau) und das Gerät (Effekte, Symbole) es lesen können:
--   Brennt, Unterkuehlt, Eingefroren, Geschockt, Betaeubt, Gebrochen  = Zeitpunkt, bis wann
--   Kaelte, WuchtLeiste = 0 bis 100

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)

local Zustaende = {}

local function jetzt()
	return workspace:GetServerTimeNow()
end

-- Ist ein Zustand gerade aktiv?
function Zustaende.aktiv(monster, name)
	return (monster:GetAttribute(name) or 0) > jetzt()
end

-- Kann das Monster gerade nichts tun (eingefroren oder betäubt)?
function Zustaende.handlungsunfaehig(monster)
	return Zustaende.aktiv(monster, "Eingefroren") or Zustaende.aktiv(monster, "Betaeubt")
end

-- Laufgeschwindigkeit passend zu den Zuständen setzen
function Zustaende.tempoAktualisieren(monster)
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local tempo = monster:GetAttribute("Grundtempo") or humanoid.WalkSpeed
	if Zustaende.aktiv(monster, "Unterkuehlt") then
		tempo *= 1 - Einstellungen.Kaelte.Verlangsamung
	end
	if Zustaende.handlungsunfaehig(monster) or Zustaende.aktiv(monster, "Steht") then
		tempo = 0
	end
	humanoid.WalkSpeed = tempo
end

local verfolgt = {} -- Monster mit aktiven Zuständen: verfolgt[monster] = { brand = {...}, letzteWucht = Zeit }

local function daten(monster)
	local d = verfolgt[monster]
	if not d then
		d = { letzteWucht = 0 }
		verfolgt[monster] = d
	end
	return d
end

-- BRAND: dps Schaden pro Sekunde für "dauer" Sekunden. Der stärkste Brand zählt.
function Zustaende.brennen(monster, dps, dauer, player)
	local d = daten(monster)
	local bis = jetzt() + dauer
	if not d.brand or d.brand.dps < dps or d.brand.bis < jetzt() then
		d.brand = { dps = dps, bis = bis, player = player }
	else
		d.brand.bis = math.max(d.brand.bis, bis)
	end
	monster:SetAttribute("Brennt", d.brand.bis)
end

-- KÄLTE: anteil = Frostschaden geteilt durch das maximale Leben
function Zustaende.kaelte(monster, anteil)
	local k = Einstellungen.Kaelte
	monster:SetAttribute("Unterkuehlt", jetzt() + k.VerlangsamungDauer)
	local wert = (monster:GetAttribute("Kaelte") or 0) + anteil * k.Aufbau * (if monster:GetAttribute("Boss") then 0.4 else 1)
	if wert >= 100 then
		wert = 0
		local dauer = k.FrierDauer * (if monster:GetAttribute("Boss") then 0.35 else 1)
		monster:SetAttribute("Eingefroren", jetzt() + dauer)
	end
	monster:SetAttribute("Kaelte", wert)
	daten(monster)
	Zustaende.tempoAktualisieren(monster)
end

function Zustaende.schocken(monster)
	monster:SetAttribute("Geschockt", jetzt() + Einstellungen.Schock.Dauer)
	daten(monster)
end

-- WUCHT: menge = wie viel Prozent der Leiste dazukommen
function Zustaende.wucht(monster, menge)
	local d = daten(monster)
	d.letzteWucht = jetzt()
	local faktor = if monster:GetAttribute("Boss") then 0.35 else 1
	local wert = (monster:GetAttribute("WuchtLeiste") or 0) + menge * faktor
	if wert >= 100 then
		wert = 0
		local dauer = Einstellungen.Wucht.BetaeubtDauer * (if monster:GetAttribute("Boss") then 0.5 else 1)
		monster:SetAttribute("Betaeubt", jetzt() + dauer)
	end
	monster:SetAttribute("WuchtLeiste", wert)
	Zustaende.tempoAktualisieren(monster)
end

function Zustaende.brechen(monster)
	monster:SetAttribute("Gebrochen", jetzt() + Einstellungen.Gebrochen.Dauer)
	daten(monster)
end

-- Schleife: Brand-Schaden, Wuchtleiste und Kälteleiste langsam abbauen, Tempo anpassen
task.spawn(function()
	local takt = 0.25
	local brandTakt = 0
	while true do
		task.wait(takt)
		brandTakt += takt
		local brandJetzt = brandTakt >= 0.5
		if brandJetzt then
			brandTakt = 0
		end
		local t = jetzt()
		for monster, d in verfolgt do
			local humanoid = monster.Parent and monster:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				verfolgt[monster] = nil
				continue
			end
			-- Brand: alle halbe Sekunde Schaden
			if d.brand and brandJetzt then
				if d.brand.bis > t then
					local player = d.brand.player
					if player and player.Parent == Players then
						monster:SetAttribute("LetzterAngreifer", player.UserId)
					end
					local schaden = d.brand.dps * 0.5
					if humanoid.Health - schaden <= 0 then
						monster:SetAttribute("TodElement", "Glut")
					end
					humanoid:TakeDamage(schaden)
				else
					d.brand = nil
				end
			end
			-- Wuchtleiste: nach 2 Sekunden ohne Wucht-Treffer langsam leeren
			local wucht = monster:GetAttribute("WuchtLeiste") or 0
			if wucht > 0 and t - d.letzteWucht > 2 then
				monster:SetAttribute("WuchtLeiste", math.max(0, wucht - 12 * takt))
			end
			local kaelte = monster:GetAttribute("Kaelte") or 0
			if kaelte > 0 and not Zustaende.aktiv(monster, "Unterkuehlt") then
				monster:SetAttribute("Kaelte", math.max(0, kaelte - 20 * takt))
			end
			Zustaende.tempoAktualisieren(monster)
		end
	end
end)

return Zustaende
