-- Gruppen.luau (ModuleScript, nur Server)
-- Verwaltet die GRUPPEN (Partys). Andere Server-Skripte fragen hier nach:
--   Gruppen.mitglieder(player)        -> Liste aller Gruppenmitglieder (allein: nur der Spieler selbst)
--   Gruppen.gleicheGruppe(a, b)       -> true, wenn beide in derselben Gruppe sind (oder derselbe Spieler)
--   Gruppen.empfaenger(spieler, pos)  -> wer Beute und Erfahrung für ein Monster bekommt
--   Gruppen.einladen / annehmen / verlassen / entfernen  (benutzt GruppenDienst.server.luau)
--
-- Die Geräte sehen die Gruppe über Attribute am Spieler:
--   "GruppeId"        = Nummer der Gruppe (nil = allein)
--   "GruppeAnfuehrer" = true beim Anführer
-- So braucht die Gruppenleiste (Gruppe.client.luau) keine eigenen Nachrichten.
--
-- LAUF-DIENSTE: Gebiete.server.luau und Endspiel.server.luau melden sich hier an, damit man
-- "Zu einem Mitspieler reisen" kann, egal ob er in einem Gebiet von Akt I oder in einer Karte ist:
--   Gruppen.dienstAnmelden({ hat = function(player) -> bool,
--                            verlassen = function(player),          -- Lauf verlassen, Ort bleibt
--                            beitreten = function(player, ziel) -> bool })

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gruppenregeln = require(ReplicatedStorage.Gruppenregeln)

local Gruppen = {}

local gruppen = {} -- gruppen[id] = { id = Zahl, anfuehrer = Player, mitglieder = { Player, ... } }
local gruppeVon = {} -- gruppeVon[player] = gruppe
local naechsteId = 1
-- einladungen[eingeladener][einladender] = Zeitpunkt (os.clock)
local einladungen = {}

-- Wird bei jeder Änderung einer Gruppe ausgelöst (z. B. um laufende Läufe anzupassen)
local geaendert = Instance.new("BindableEvent")
Gruppen.Geaendert = geaendert.Event

local function attributeSetzen(gruppe)
	for _, p in gruppe.mitglieder do
		p:SetAttribute("GruppeId", gruppe.id)
		p:SetAttribute("GruppeAnfuehrer", p == gruppe.anfuehrer)
	end
end

local function attributeLoeschen(player)
	player:SetAttribute("GruppeId", nil)
	player:SetAttribute("GruppeAnfuehrer", nil)
end

---------------------------------------------------------------------
-- ABFRAGEN
---------------------------------------------------------------------
function Gruppen.von(player)
	return gruppeVon[player]
end

-- Alle Mitglieder (nur Spieler, die noch im Spiel sind). Allein: { player }
function Gruppen.mitglieder(player)
	local g = gruppeVon[player]
	if not g then
		return { player }
	end
	local liste = {}
	for _, p in g.mitglieder do
		if p.Parent then
			table.insert(liste, p)
		end
	end
	return liste
end

function Gruppen.gleicheGruppe(a, b)
	if a == b then
		return true
	end
	local g = gruppeVon[a]
	return g ~= nil and g == gruppeVon[b]
end

function Gruppen.anfuehrer(player)
	local g = gruppeVon[player]
	return if g then g.anfuehrer else player
end

-- Wer bekommt Beute und Erfahrung, wenn "spieler" ein Monster an "position" besiegt?
-- Der Spieler selbst und alle Gruppenmitglieder in der Nähe (auch wenn sie gerade tot sind).
function Gruppen.empfaenger(spieler, position)
	if not spieler then
		return {}
	end
	local liste = { spieler }
	local g = gruppeVon[spieler]
	if not g or not position then
		return liste
	end
	for _, p in g.mitglieder do
		if p ~= spieler and p.Parent then
			local figur = p.Character
			local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
			if wurzel and (wurzel.Position - position).Magnitude <= Gruppenregeln.BeuteReichweite then
				table.insert(liste, p)
			end
		end
	end
	return liste
end

---------------------------------------------------------------------
-- EINLADEN, ANNEHMEN, VERLASSEN
-- Alle Funktionen geben (ok, text) zurück: text ist eine Meldung für den Spieler.
---------------------------------------------------------------------
function Gruppen.einladen(von, ziel)
	if von == ziel or not ziel or not ziel.Parent then
		return false, "Diesen Spieler gibt es nicht."
	end
	local g = gruppeVon[von]
	if g and g.anfuehrer ~= von then
		return false, "Nur der Anführer kann einladen."
	end
	if g and #g.mitglieder >= Gruppenregeln.MaxGroesse then
		return false, "Die Gruppe ist voll (" .. Gruppenregeln.MaxGroesse .. " Spieler)."
	end
	if gruppeVon[ziel] then
		if gruppeVon[ziel] == g then
			return false, ziel.DisplayName .. " ist schon in deiner Gruppe."
		end
		return false, ziel.DisplayName .. " ist schon in einer anderen Gruppe."
	end
	einladungen[ziel] = einladungen[ziel] or {}
	einladungen[ziel][von] = os.clock()
	return true, "Einladung an " .. ziel.DisplayName .. " geschickt."
end

function Gruppen.annehmen(player, von)
	local liste = einladungen[player]
	local zeit = liste and liste[von]
	if not zeit or os.clock() - zeit > Gruppenregeln.EinladungDauer or not von.Parent then
		if liste then
			liste[von] = nil
		end
		return false, "Die Einladung ist abgelaufen."
	end
	liste[von] = nil
	if gruppeVon[player] then
		return false, "Du bist schon in einer Gruppe. Verlasse sie zuerst."
	end
	local g = gruppeVon[von]
	if g and g.anfuehrer ~= von then
		return false, "Die Einladung gilt nicht mehr."
	end
	if not g then
		-- Neue Gruppe: wer eingeladen hat, wird Anführer
		g = { id = naechsteId, anfuehrer = von, mitglieder = { von } }
		naechsteId += 1
		gruppen[g.id] = g
		gruppeVon[von] = g
	end
	if #g.mitglieder >= Gruppenregeln.MaxGroesse then
		return false, "Die Gruppe ist schon voll."
	end
	table.insert(g.mitglieder, player)
	gruppeVon[player] = g
	einladungen[player] = nil -- andere Einladungen verfallen
	attributeSetzen(g)
	geaendert:Fire(g)
	return true, "Du bist jetzt in der Gruppe von " .. g.anfuehrer.DisplayName .. "."
end

function Gruppen.ablehnen(player, von)
	if einladungen[player] then
		einladungen[player][von] = nil
	end
end

-- Spieler verlässt seine Gruppe (auch beim Verlassen des Spiels)
function Gruppen.verlassen(player)
	local g = gruppeVon[player]
	if not g then
		return false, "Du bist in keiner Gruppe."
	end
	gruppeVon[player] = nil
	attributeLoeschen(player)
	local i = table.find(g.mitglieder, player)
	if i then
		table.remove(g.mitglieder, i)
	end
	if #g.mitglieder <= 1 then
		-- Nur noch einer übrig: Gruppe auflösen
		for _, p in g.mitglieder do
			gruppeVon[p] = nil
			attributeLoeschen(p)
		end
		gruppen[g.id] = nil
		g.mitglieder = {}
	else
		if g.anfuehrer == player then
			g.anfuehrer = g.mitglieder[1] -- der Nächste wird Anführer
		end
		attributeSetzen(g)
	end
	geaendert:Fire(g)
	return true, "Du hast die Gruppe verlassen."
end

-- Anführer wirft ein Mitglied hinaus
function Gruppen.entfernen(anfuehrer, ziel)
	local g = gruppeVon[anfuehrer]
	if not g or g.anfuehrer ~= anfuehrer or gruppeVon[ziel] ~= g or ziel == anfuehrer then
		return false, "Das darf nur der Anführer."
	end
	Gruppen.verlassen(ziel)
	return true, ziel.DisplayName .. " ist nicht mehr in der Gruppe."
end

-- Anführer gibt die Krone weiter
function Gruppen.anfuehrerMachen(anfuehrer, ziel)
	local g = gruppeVon[anfuehrer]
	if not g or g.anfuehrer ~= anfuehrer or gruppeVon[ziel] ~= g then
		return false, "Das darf nur der Anführer."
	end
	g.anfuehrer = ziel
	attributeSetzen(g)
	geaendert:Fire(g)
	return true, ziel.DisplayName .. " ist jetzt Anführer."
end

---------------------------------------------------------------------
-- LAUF-DIENSTE (Akt I und Endspiel)
---------------------------------------------------------------------
local dienste = {}
function Gruppen.dienstAnmelden(dienst)
	table.insert(dienste, dienst)
end

-- Verlässt jeden laufenden Lauf (der Ort bleibt, das Ziel setzt ihn neu)
function Gruppen.laufVerlassen(player)
	for _, d in dienste do
		if d.hat(player) then
			d.verlassen(player)
		end
	end
end

-- Versucht, "player" in den Lauf von "ziel" zu bringen. Gibt true zurück, wenn es geklappt hat.
function Gruppen.zuLauf(player, ziel)
	for _, d in dienste do
		if d.hat(ziel) then
			if d.hat(player) and d.gleicherLauf and d.gleicherLauf(player, ziel) then
				return true -- schon dort
			end
			Gruppen.laufVerlassen(player)
			return d.beitreten(player, ziel)
		end
	end
	return false
end

Players.PlayerRemoving:Connect(function(player)
	if gruppeVon[player] then
		Gruppen.verlassen(player)
	end
	einladungen[player] = nil
	for _, liste in einladungen do
		liste[player] = nil
	end
end)

return Gruppen
