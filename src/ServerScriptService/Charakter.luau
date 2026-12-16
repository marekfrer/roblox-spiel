-- Charakter.luau (ModuleScript)
-- Charakterwerte anwenden und Erfahrung verbuchen (für den Charakter UND die Skills in der Leiste).
-- Benutzt von Spielerdaten.server.luau, MonsterBauer.luau, Gebiete.server.luau und anderen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Skills = require(ReplicatedStorage.Skills)
local Werte = require(ReplicatedStorage.Werte)
local Effekte = require(script.Parent.Effekte)
local nachricht = ReplicatedStorage.Remotes.Nachricht

local Charakter = {}

-- Rechnet alle Werte neu aus und wendet sie auf die Figur an.
-- heilen = true: Leben, Mana und Schutzschild ganz auffüllen (z. B. bei Stufenaufstieg)
function Charakter.werteAnwenden(player, heilen)
	local w = Werte.berechnen(player)
	for name, wert in w do
		player:SetAttribute("W_" .. name, wert)
	end
	local mana = player:GetAttribute("Mana") or w.Mana
	player:SetAttribute("Mana", if heilen then w.Mana else math.min(mana, w.Mana))
	local schild = player:GetAttribute("Schild") or w.Schild
	player:SetAttribute("Schild", if heilen then w.Schild else math.min(schild, w.Schild))

	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local anteil = if humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 1
		humanoid.MaxHealth = w.Leben
		humanoid.Health = if heilen then w.Leben else math.max(1, w.Leben * anteil)
		humanoid.WalkSpeed = w.Tempo
		-- Springen gibt es nicht (Leertaste = Ausweichrolle)
		humanoid.UseJumpPower = false
		humanoid.JumpHeight = 0
	end
end

-- Erfahrung für die Skills in der Leiste: Sie wachsen mit dem Charakter mit
local function skillErfahrung(player, menge)
	local skills = Inventar.skills(player)
	local leiste = Inventar.leiste(player)
	local geaendert = false
	local schonGezaehlt = {}
	for _, id in leiste do
		local s = skills[id]
		if s and not schonGezaehlt[id] then
			schonGezaehlt[id] = true
			s.S = s.S or 1
			if s.S < Skills.MaxStufe then
				s.E = (s.E or 0) + menge
				while s.S < Skills.MaxStufe and s.E >= Skills.erfahrungFuer(s.S) do
					s.E -= Skills.erfahrungFuer(s.S)
					s.S += 1
					local name = Skills.Liste[id] and Skills.Liste[id].Name or id
					local text = name .. " ist jetzt Stufe " .. s.S .. "!"
					if Skills.verstPlaetze(s.S) > Skills.verstPlaetze(s.S - 1) then
						text ..= "\nNeuer Platz für eine Verstärkung (Taste G)"
					end
					nachricht:FireClient(player, text)
				end
				geaendert = true
			end
		end
	end
	if geaendert then
		Inventar.jsonSchreiben(player, "Skills", skills)
	end
end

-- Erfahrung geben (MonsterBauer ruft das auf, wenn ein Monster besiegt wird)
function Charakter.erfahrungGeben(player, menge)
	local stufe = player:GetAttribute("Stufe") or 1
	local erfahrung = (player:GetAttribute("Erfahrung") or 0) + menge
	local aufgestiegen = false
	while stufe < Einstellungen.MaxStufe and erfahrung >= Werte.erfahrungFuer(stufe) do
		erfahrung -= Werte.erfahrungFuer(stufe)
		stufe += 1
		aufgestiegen = true
	end
	player:SetAttribute("Erfahrung", erfahrung)
	if aufgestiegen then
		player:SetAttribute("Stufe", stufe)
		Charakter.werteAnwenden(player, true)
		nachricht:FireClient(player, "STUFE " .. stufe .. "!\nNeuer Passivpunkt (Taste P in der Lobby)")
		-- Lichtsäule und goldener Funkenregen um die Figur (alle sehen es)
		local wurzel = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if wurzel then
			Effekte.vfx("Stufe", wurzel)
		end
	end
	skillErfahrung(player, menge)
end

-- Gold geben
function Charakter.goldGeben(player, menge)
	local gold = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Gold")
	if gold then
		gold.Value += menge
	end
end

return Charakter
