-- Edelsteine.server.luau
-- Nimmt die Knöpfe aus dem Fenster "Fertigkeiten" (Taste G) entgegen:
--   "Rune",   stufe, skillId  -> rohen Runenstein zu einem neuen Skill schleifen
--   "Verst",  rang,  verstId  -> rohen Verstärkungsstein zu einer Verstärkung schleifen
--   "Stufe",  skillId         -> Skill um 1 Stufe heben (kostet einen rohen Runenstein)
--   "Fassung", skillId        -> eine Fassung mehr (kostet einen Fassungsmeißel)
--   "Qualitaet", skillId      -> +5 % Qualität (kostet Schleifstaub)
-- Die Regeln selbst stehen in ReplicatedStorage/Edelsteine.luau. Geht überall, auch im Gebiet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Inventar = require(ReplicatedStorage.Inventar)
local Skills = require(ReplicatedStorage.Skills)
local Edelsteine = require(ReplicatedStorage.Edelsteine)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht

local letzterKlick = {} -- gegen Doppelklicks, die denselben Stein zweimal ausgeben würden

Remotes.Edelstein.OnServerEvent:Connect(function(player, aktion, a, b)
	if typeof(aktion) ~= "string" then
		return
	end
	if os.clock() - (letzterKlick[player] or 0) < 0.15 then
		return
	end
	letzterKlick[player] = os.clock()

	local beutel = Inventar.json(player, "Edelsteine")
	local skills = Inventar.skills(player)
	local charStufe = player:GetAttribute("Stufe") or 1
	local ok, grund, text

	if aktion == "Rune" and typeof(a) == "number" and typeof(b) == "string" then
		ok, grund = Edelsteine.runeSchleifen(beutel, skills, math.floor(a), b, charStufe)
		if ok then
			text = "Neuer Skill: " .. Skills.Liste[b].Name .. " (Stufe " .. skills[b].S .. ")!\nLege ihn unten auf einen Platz der Leiste."
		end
	elseif aktion == "Verst" and typeof(a) == "number" and typeof(b) == "string" then
		local liste = Inventar.verstaerkungen(player)
		ok, grund = Edelsteine.verstSchleifen(beutel, liste, math.floor(a), b)
		if ok then
			Inventar.jsonSchreiben(player, "Verstaerkungen", liste)
			text = "Neue Verstärkung: " .. Skills.Verstaerkungen[b].Name .. "!"
		end
	elseif aktion == "Stufe" and typeof(a) == "string" then
		ok, grund = Edelsteine.stufeErhoehen(beutel, skills, a, charStufe)
		if ok then
			text = Skills.Liste[a].Name .. " ist jetzt Stufe " .. skills[a].S .. "!"
		end
	elseif aktion == "Fassung" and typeof(a) == "string" then
		ok, grund = Edelsteine.fassungHinzu(beutel, skills, a)
		if ok then
			text = Skills.Liste[a].Name .. " hat jetzt " .. Skills.fassungen(skills[a]) .. " Fassungen!"
		end
	elseif aktion == "Qualitaet" and typeof(a) == "string" then
		ok, grund = Edelsteine.qualitaetErhoehen(beutel, skills, a)
		if ok then
			text = Skills.Liste[a].Name .. ": Qualität " .. skills[a].Q .. " %"
		end
	end

	if ok then
		Inventar.jsonSchreiben(player, "Edelsteine", beutel)
		Inventar.jsonSchreiben(player, "Skills", skills)
		if text then
			nachricht:FireClient(player, text)
		end
	elseif grund then
		nachricht:FireClient(player, grund)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	letzterKlick[player] = nil
end)
