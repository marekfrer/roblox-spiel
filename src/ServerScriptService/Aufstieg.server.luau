-- Aufstieg.server.luau
-- Regeln für die AUFSTIEGSKLASSEN (Daten in ReplicatedStorage/Aufstieg.luau):
--   * AufstiegWaehlen(id)      → Aufstiegsklasse wählen (nach der ersten Prüfung, passend zur Klasse, nur einmal)
--   * AufstiegKnoten(id)       → einen Knoten im Aufstiegsbaum nehmen (braucht einen freien Aufstiegspunkt)
--   * AufstiegZuruecksetzen()  → alle Aufstiegspunkte zurück (kostenlos, die Aufstiegsklasse bleibt)
-- Alles nur in der Stadt (nicht in Gebieten oder Prüfungen).
--
-- Gespeicherte Attribute am Spieler:
--   Aufstieg       = Id der Aufstiegsklasse ("" = noch keine)
--   AufstiegPassiv = JSON-Liste der gewählten Knoten
--   Pruefungen     = Anzahl geschaffter Prüfungen der Ahnen (0–4), je Prüfung 2 Punkte

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Aufstieg = require(ReplicatedStorage.Aufstieg)
local Werte = require(ReplicatedStorage.Werte)
local Charakter = require(script.Parent.Charakter)
local Effekte = require(script.Parent.Effekte)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht

local function listeSchreiben(player, menge)
	local liste = {}
	for id in menge do
		table.insert(liste, id)
	end
	table.sort(liste)
	player:SetAttribute("AufstiegPassiv", HttpService:JSONEncode(liste))
end

-- Aufstiegsklasse wählen
Remotes.AufstiegWaehlen.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or player:GetAttribute("ImLevel") then
		return
	end
	local a = Aufstieg.NachId[id]
	if not a or a.Klasse ~= player:GetAttribute("Klasse") then
		return
	end
	if Werte.aufstieg(player) then
		nachricht:FireClient(player, "Du hast schon eine Aufstiegsklasse.\n(Neu wählen geht nur mit einem Klassenwechsel)")
		return
	end
	if (player:GetAttribute("Pruefungen") or 0) < 1 then
		nachricht:FireClient(player, "Schaffe zuerst die Erste Prüfung der Ahnen")
		return
	end
	player:SetAttribute("AufstiegPassiv", "[]")
	player:SetAttribute("Aufstieg", id)
	Effekte.funkeln(player.Character, a.Farbe)
	local wurzel = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if wurzel then
		Effekte.vfx("Stufe", wurzel) -- Lichtsäule wie beim Stufenaufstieg
	end
	nachricht:FireClient(player, "DU BIST AUFGESTIEGEN!\n" .. a.Name .. "\nVerteile deine Aufstiegspunkte (Taste U)")
end)

-- Einen Knoten nehmen
Remotes.AufstiegKnoten.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" or player:GetAttribute("ImLevel") then
		return
	end
	local a = Werte.aufstieg(player)
	if not a or Werte.freieAufstiegspunkte(player) <= 0 then
		return
	end
	local menge = Werte.aufstiegKnoten(player)
	if not Aufstieg.erreichbar(id, menge, a.Id) then
		return
	end
	menge[id] = true
	listeSchreiben(player, menge)
	local k = Aufstieg.Knoten[id]
	if k.Art == "gross" then
		Effekte.funkeln(player.Character, a.Farbe)
	end
end)

-- Alle Punkte zurück
Remotes.AufstiegZuruecksetzen.OnServerEvent:Connect(function(player)
	if player:GetAttribute("ImLevel") then
		return
	end
	player:SetAttribute("AufstiegPassiv", "[]")
end)

-- Werte neu rechnen, sobald sich etwas am Aufstieg ändert. Ungültige Auswahl (z. B. nach einer
-- Änderung am Baum) wird geleert: Dann gibt es alle Punkte zurück.
local function vorbereiten(player)
	for _, name in { "Aufstieg", "AufstiegPassiv", "Pruefungen" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if player:GetAttribute("DatenGeladen") then
				Charakter.werteAnwenden(player, false)
			end
		end)
	end
	local function pruefen()
		if not player:GetAttribute("DatenGeladen") then
			return
		end
		local a = Werte.aufstieg(player)
		if (player:GetAttribute("Aufstieg") or "") ~= "" and not a then
			-- Aufstiegsklasse passt nicht zur Klasse (alter Spielstand): neu wählen lassen
			player:SetAttribute("Aufstieg", "")
			player:SetAttribute("AufstiegPassiv", "[]")
			return
		end
		if a then
			local menge = Werte.aufstiegKnoten(player)
			if not Aufstieg.gueltig(menge, a.Id) or Aufstieg.anzahl(menge) > Aufstieg.punkteGesamt(player:GetAttribute("Pruefungen")) then
				player:SetAttribute("AufstiegPassiv", "[]")
				nachricht:FireClient(player, "Dein Aufstiegsbaum wurde zurückgesetzt.\nVerteile die Punkte neu (Taste U).")
			end
		end
	end
	player:GetAttributeChangedSignal("DatenGeladen"):Connect(pruefen)
	task.defer(pruefen)
end

Players.PlayerAdded:Connect(vorbereiten)
for _, player in Players:GetPlayers() do
	vorbereiten(player)
end
