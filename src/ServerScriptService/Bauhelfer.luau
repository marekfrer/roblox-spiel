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

-- Hängt ein Schild mit Text über ein Teil (dreht sich immer zur Kamera)
function Bauhelfer.schild(teil, text, hoehe, farbe)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Schild"
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = Vector3.new(0, hoehe, 0)
	gui.MaxDistance = 120
	gui.Parent = teil

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.Fantasy -- verschnörkelte Schrift passend zum düsteren Stil
	label.TextColor3 = farbe or Color3.fromRGB(230, 210, 170)
	label.TextStrokeTransparency = 0
	label.Parent = gui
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
