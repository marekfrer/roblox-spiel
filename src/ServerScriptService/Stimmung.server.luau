-- Stimmung.server.luau
-- Stellt Licht, Nebel und Farben für die düstere Fantasy-Stimmung ein:
-- Abenddämmerung, kühles Umgebungslicht, warme Feuer, leichter Dunst.
-- Das sind die Werte für die Lobby. In den Gebieten stellt das Gerät eigene Werte ein
-- (Stimmung.client.luau, Werte in Einstellungen.Level[...].Licht).
-- Tipp: Unter Lighting → Technology "Future" einstellen, dann werfen Fackeln echte Schatten.

local Lighting = game:GetService("Lighting")

-- Tageszeit: kurz nach Sonnenuntergang (18.5 = 18:30 Uhr)
Lighting.ClockTime = 18.3
Lighting.Brightness = 1.2
Lighting.GlobalShadows = true
Lighting.Ambient = Color3.fromRGB(40, 38, 36) -- Licht im Schatten: dunkel
Lighting.OutdoorAmbient = Color3.fromRGB(70, 66, 60)
Lighting.ColorShift_Top = Color3.fromRGB(255, 180, 130) -- warmer Schimmer der tiefen Sonne
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 1

-- Hilfsfunktion: holt einen Effekt aus Lighting oder legt ihn neu an
local function effekt(klasse, name)
	local vorhanden = Lighting:FindFirstChild(name)
	if vorhanden then
		return vorhanden
	end
	local neu = Instance.new(klasse)
	neu.Name = name
	neu.Parent = Lighting
	return neu
end

-- Dunst in der Luft: macht Entferntes blasser und bräunlich
local dunst = effekt("Atmosphere", "Dunst")
dunst.Density = 0.4
dunst.Offset = 0.15
dunst.Color = Color3.fromRGB(190, 180, 160)
dunst.Decay = Color3.fromRGB(90, 80, 70)
dunst.Glare = 0
dunst.Haze = 2

-- Leuchten: helle Dinge (Feuer, Portale, Neon) strahlen weich
local leuchten = effekt("BloomEffect", "Leuchten")
leuchten.Intensity = 0.6
leuchten.Size = 24
leuchten.Threshold = 1.5 -- nur helle Effekte leuchten

-- Farben: etwas weniger bunt, mehr Kontrast, leicht warm getönt
local farben = effekt("ColorCorrectionEffect", "Farben")
farben.Saturation = -0.25
farben.Contrast = 0.15
farben.Brightness = -0.02
farben.TintColor = Color3.fromRGB(255, 240, 225)

-- Sonnenstrahlen: ganz schwach
local strahlen = effekt("SunRaysEffect", "Strahlen")
strahlen.Intensity = 0.05
strahlen.Spread = 0.6
