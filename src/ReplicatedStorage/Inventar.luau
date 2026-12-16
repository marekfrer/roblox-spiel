-- Inventar.luau
-- Hilfsfunktionen für das Inventar eines Spielers.
--
-- Das Inventar ist eine Liste von Waffen. Jede Waffe ist eine kleine Tabelle:
--   { Id = "a1b2", Name = "Geschärfte Klinge", Seltenheit = 2, Bonus = 9 }
-- Gespeichert wird die Liste als Text (JSON) im Attribut "Inventar" des Spielers.
-- Attribute sieht auch das Gerät des Spielers, so kann die Oberfläche die Liste anzeigen.
-- Die Id der angelegten Waffe steht im Attribut "Ausgeruestet".

local HttpService = game:GetService("HttpService") -- kann Tabellen in Text (JSON) umwandeln und zurück

local Inventar = {}

-- Liest die Waffenliste des Spielers (immer eine Liste, notfalls leer)
function Inventar.lesen(player)
	local text = player:GetAttribute("Inventar")
	if typeof(text) ~= "string" or text == "" then
		return {}
	end
	local ok, liste = pcall(HttpService.JSONDecode, HttpService, text)
	return if ok and typeof(liste) == "table" then liste else {}
end

-- Schreibt die Waffenliste zurück (nur auf dem Server sinnvoll)
function Inventar.schreiben(player, liste)
	player:SetAttribute("Inventar", HttpService:JSONEncode(liste))
end

-- Sucht eine Waffe per Id. Gibt (waffe, position) zurück oder nil.
function Inventar.finden(liste, id)
	for i, waffe in liste do
		if waffe.Id == id then
			return waffe, i
		end
	end
	return nil
end

-- Die gerade angelegte Waffe (oder nil, wenn keine)
function Inventar.ausgeruestet(player)
	local id = player:GetAttribute("Ausgeruestet")
	if not id then
		return nil
	end
	return (Inventar.finden(Inventar.lesen(player), id))
end

-- Schaden-Bonus der angelegten Waffe (0, wenn keine)
function Inventar.bonus(player)
	local waffe = Inventar.ausgeruestet(player)
	return if waffe then waffe.Bonus else 0
end

return Inventar
