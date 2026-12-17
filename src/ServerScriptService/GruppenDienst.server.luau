-- GruppenDienst.server.luau  (eigener Name, damit es nicht mit dem Modul "Gruppen" verwechselt wird)
-- Nimmt die Wünsche der Geräte zu Gruppen entgegen (Remote "Gruppe") und gibt sie an Gruppen.luau weiter.
--
-- Gerät → Server:  Remotes.Gruppe:FireServer(aktion, spieler)
--   "einladen", ziel      jemanden einladen
--   "annehmen", von       Einladung annehmen
--   "ablehnen", von       Einladung ablehnen
--   "verlassen"           Gruppe verlassen
--   "entfernen", ziel     (Anführer) jemanden hinauswerfen
--   "anfuehrer", ziel     (Anführer) Krone weitergeben
--   "folgen", ziel        zu einem Gruppenmitglied reisen (in sein Gebiet, seine Karte oder in die Stadt)
-- Server → Gerät:  Remotes.Gruppe:FireClient(player, "einladung", von)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gruppen = require(script.Parent.Gruppen)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht

local letzteAktion = {}

local function istSpieler(wert)
	return typeof(wert) == "Instance" and wert:IsA("Player") and wert.Parent == Players
end

local function lebt(player)
	local figur = player.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0, figur
end

-- Zu einem Mitspieler reisen
local function folgen(player, ziel)
	if not Gruppen.gleicheGruppe(player, ziel) or player == ziel then
		return false, "Du kannst nur zu Mitgliedern deiner Gruppe reisen."
	end
	local lebendig, figur = lebt(player)
	if not lebendig then
		return false, "Warte, bis du wieder lebst."
	end
	if ziel:GetAttribute("ImLevel") then
		if Gruppen.zuLauf(player, ziel) then
			return true, "Du reist zu " .. ziel.DisplayName .. "."
		end
		return false, ziel.DisplayName .. " ist gerade an einem Ort, an den man nicht folgen kann."
	end
	-- Mitspieler ist in der Stadt: Lauf verlassen und neben ihm auftauchen
	local zielWurzel = ziel.Character and ziel.Character:FindFirstChild("HumanoidRootPart")
	if not zielWurzel then
		return false, ziel.DisplayName .. " ist gerade nicht zu finden."
	end
	Gruppen.laufVerlassen(player)
	player:SetAttribute("ImLevel", false)
	player:SetAttribute("Gebiet", 0)
	figur:PivotTo(zielWurzel.CFrame * CFrame.new(4, 0, 2))
	return true, "Du bist bei " .. ziel.DisplayName .. " in der Stadt."
end

Remotes.Gruppe.OnServerEvent:Connect(function(player, aktion, ziel)
	if typeof(aktion) ~= "string" then
		return
	end
	-- nicht zu schnell hintereinander (schützt vor Klick-Spam)
	if os.clock() - (letzteAktion[player] or 0) < 0.4 then
		return
	end
	letzteAktion[player] = os.clock()

	local ok, text
	if aktion == "verlassen" then
		ok, text = Gruppen.verlassen(player)
	elseif not istSpieler(ziel) then
		return
	elseif aktion == "einladen" then
		ok, text = Gruppen.einladen(player, ziel)
		if ok then
			Remotes.Gruppe:FireClient(ziel, "einladung", player)
		end
	elseif aktion == "annehmen" then
		ok, text = Gruppen.annehmen(player, ziel)
		if ok then
			for _, p in Gruppen.mitglieder(player) do
				if p ~= player then
					nachricht:FireClient(p, player.DisplayName .. " ist der Gruppe beigetreten.")
				end
			end
		end
	elseif aktion == "ablehnen" then
		Gruppen.ablehnen(player, ziel)
		nachricht:FireClient(ziel, player.DisplayName .. " hat die Einladung abgelehnt.")
		return
	elseif aktion == "entfernen" then
		ok, text = Gruppen.entfernen(player, ziel)
		if ok then
			nachricht:FireClient(ziel, "Du wurdest aus der Gruppe entfernt.")
		end
	elseif aktion == "anfuehrer" then
		ok, text = Gruppen.anfuehrerMachen(player, ziel)
		if ok then
			nachricht:FireClient(ziel, "Du bist jetzt Anführer der Gruppe.")
		end
	elseif aktion == "folgen" then
		ok, text = folgen(player, ziel)
	else
		return
	end
	if text then
		nachricht:FireClient(player, text)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	letzteAktion[player] = nil
end)
