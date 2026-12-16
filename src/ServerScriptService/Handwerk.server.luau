-- Handwerk.server.luau
-- Amboss und Truhe in der Lobby:
--   * HANDWERK: eine Währung auf ein Item anwenden (Liste: Waehrung.luau, Wirkung: Handwerkskunst.luau)
--     oder ein Item ZERLEGEN (gibt Splitter und Qualitäts-Währung zurück, je seltener, desto mehr)
--   * TRUHE: Items einlagern und wieder herausholen (gespeichert wie das Inventar)
-- Alles nur in der Lobby. Der Server prüft, ob der Spieler die Währung wirklich hat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Inventar = require(ReplicatedStorage.Inventar)
local Waehrung = require(ReplicatedStorage.Waehrung)
local Handwerkskunst = require(script.Parent.Handwerkskunst)
local Effekte = require(script.Parent.Effekte)

local Remotes = ReplicatedStorage.Remotes
local nachricht = Remotes.Nachricht

-- Schickt die Nachricht "neu zusammengesetzt" (Splitter → ganze Währung)
local function zusammengesetztMelden(player, neu)
	for _, eintrag in neu or {} do
		nachricht:FireClient(player, eintrag.menge .. "× " .. Waehrung.Liste[eintrag.id].Name .. " aus Splittern zusammengesetzt!")
	end
end

-- Merkt sich kurz, wer gerade handwerkt: Wer sehr schnell klickt, wird gebremst
-- (sonst könnten zwei Klicks gleichzeitig dieselbe Währung zweimal ausgeben)
local letzterKlick = {}

Remotes.Handwerk.OnServerEvent:Connect(function(player, itemId, waehrung)
	if player:GetAttribute("ImLevel") or typeof(itemId) ~= "string" or typeof(waehrung) ~= "string" then
		return
	end
	local jetzt = os.clock()
	if jetzt - (letzterKlick[player] or 0) < 0.12 then
		return
	end
	letzterKlick[player] = jetzt

	local liste = Inventar.lesen(player)
	local item, position = Inventar.finden(liste, itemId)
	if not item then
		return
	end

	if waehrung == "Zerlegen" then
		if Inventar.istAngelegt(player, itemId) then
			nachricht:FireClient(player, "Lege das Item zuerst ab.")
			return
		end
		table.remove(liste, position)
		Inventar.schreiben(player, liste)
		local text = {}
		for id, menge in Handwerkskunst.zerlegen(item) do
			zusammengesetztMelden(player, Inventar.materialAendern(player, id, menge))
			table.insert(text, menge .. "× " .. Waehrung.Liste[id].Name)
		end
		nachricht:FireClient(player, "Zerlegt: " .. table.concat(text, ", "))
		return
	end

	local def = Waehrung.Liste[waehrung]
	if not def then
		return
	end
	if (Inventar.material(player)[waehrung] or 0) < 1 then
		nachricht:FireClient(player, "Du hast kein " .. def.Name .. ".")
		return
	end
	-- Schicksalsmünze kann das Item zerstören: angelegte Items vorher ablegen
	if waehrung == "Schicksalsmuenze" and Inventar.istAngelegt(player, itemId) then
		nachricht:FireClient(player, "Lege das Item zuerst ab, die Schicksalsmünze könnte es zerstören.")
		return
	end
	local ok, text, zerstoert = Handwerkskunst.anwenden(item, waehrung)
	if ok then
		Inventar.materialAendern(player, waehrung, -1)
		if zerstoert then
			table.remove(liste, position)
		end
		Inventar.schreiben(player, liste)
		Effekte.funkeln(player.Character)
		-- das Gerät spielt einen passenden Klang und lässt das Item im Amboss aufleuchten
		Remotes.HandwerkErgebnis:FireClient(player, itemId, waehrung, zerstoert == true, text)
	end
	nachricht:FireClient(player, text)
end)

Players.PlayerRemoving:Connect(function(player)
	letzterKlick[player] = nil
end)

Remotes.Truhe.OnServerEvent:Connect(function(player, aktion, itemId)
	if player:GetAttribute("ImLevel") or typeof(itemId) ~= "string" then
		return
	end
	local inventar = Inventar.lesen(player)
	local truhe = Inventar.truheLesen(player)
	if aktion == "einlagern" then
		local item, position = Inventar.finden(inventar, itemId)
		if not item or #truhe >= Einstellungen.TruhePlaetze then
			return
		end
		local platz = Inventar.platzVon(player, itemId)
		if platz then
			local ids = Inventar.ausruestungIds(player)
			ids[platz] = nil
			Inventar.ausruestungSchreiben(player, ids)
		end
		table.remove(inventar, position)
		table.insert(truhe, item)
	elseif aktion == "holen" then
		local item, position = Inventar.finden(truhe, itemId)
		if not item or #inventar >= Einstellungen.InventarPlaetze then
			return
		end
		table.remove(truhe, position)
		table.insert(inventar, item)
	else
		return
	end
	Inventar.schreiben(player, inventar)
	Inventar.truheSchreiben(player, truhe)
end)
