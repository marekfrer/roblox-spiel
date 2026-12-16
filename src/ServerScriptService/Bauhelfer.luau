-- Bauhelfer.luau (ModuleScript)
-- Kleine Werkzeuge zum Bauen von Teilen per Skript.
-- Werden von GebietBau.luau, Gebiete.server.luau und LobbyDeko.server.luau benutzt.

local Bauhelfer = {}

-- Baut einen festgeklebten Block.
-- eigenschaften = Tabelle wie { Size = ..., Position = ..., Color = ... }
-- eltern = wo der Block abgelegt wird (Ordner oder Model)
function Bauhelfer.block(eigenschaften, eltern)
	local teil = Instance.new("Part")
	teil.Anchored = true
	teil.TopSurface = Enum.SurfaceType.Smooth
	teil.BottomSurface = Enum.SurfaceType.Smooth
	for name, wert in eigenschaften do
		teil[name] = wert
	end
	teil.Parent = eltern
	return teil
end

-- Hängt ein Namensschild über ein Teil: kleines schwarzes Schild mit heller Schrift
-- in Großbuchstaben (Aussehen kommt aus UiStil.namensschild, damit alle Schilder gleich sind).
-- Das Schild heißt "Schild", der Text darin "Text".
function Bauhelfer.schild(teil, text, hoehe, farbe)
	local UiStil = require(game:GetService("ReplicatedStorage"):WaitForChild("UiStil"))
	local gui = UiStil.namensschild(teil, text, { hoehe = hoehe, farbe = farbe, groesse = 17 })
	return gui
end

-- Baut ein Feuer mit flackerndem Licht (für Lagerfeuer, Fackeln, Feuerschalen)
function Bauhelfer.feuer(teil, groesse)
	local feuer = Instance.new("Fire")
	feuer.Size = groesse
	feuer.Heat = groesse * 1.5
	feuer.Color = Color3.fromRGB(255, 120, 30)
	feuer.SecondaryColor = Color3.fromRGB(255, 200, 80)
	feuer.Parent = teil

	local licht = Instance.new("PointLight")
	licht.Color = Color3.fromRGB(255, 150, 70)
	licht.Range = groesse * 4
	licht.Brightness = 2
	licht.Shadows = true
	licht.Parent = teil
	-- Etikett: Das Skript Lobby.client.luau lässt alle Lichter mit diesem Etikett flackern
	licht:AddTag("Flackern")
	return feuer, licht
end

return Bauhelfer
