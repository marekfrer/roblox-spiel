-- Stimmung.server.luau
-- Stellt Licht, Nebel und Farben für die düstere Fantasy-Stimmung ein:
-- Abenddämmerung, kühles Umgebungslicht, warme Feuer, leichter Dunst.
-- Wirkt im ganzen Spiel (Lobby und Level).

local Lighting = game:GetService("Lighting")

-- Tageszeit: kurz nach Sonnenuntergang (18.5 = 18:30 Uhr)
Lighting.ClockTime = 18.5
Lighting.Brightness = 1.2
Lighting.GlobalShadows = true
Lighting.Ambient = Color3.fromRGB(35, 35, 45) -- Licht im Schatten: kühl und dunkel
Lighting.OutdoorAmbient = Color3.fromRGB(70, 65, 80)
Lighting.ColorShift_Top = Color3.fromRGB(255, 180, 130) -- warmer Schimmer der tiefen Sonne
Lighting.EnvironmentDiffuseScale = 0.4
Lighting.EnvironmentSpecularScale = 0.6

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
dunst.Density = 0.42
dunst.Offset = 0.15
dunst.Color = Color3.fromRGB(140, 125, 115)
dunst.Decay = Color3.fromRGB(80, 60, 55)
dunst.Glare = 0
dunst.Haze = 2.2

-- Leuchten: helle Dinge (Feuer, Portale, Neon) strahlen weich
local leuchten = effekt("BloomEffect", "Leuchten")
leuchten.Intensity = 0.7
leuchten.Size = 28
leuchten.Threshold = 1.4

-- Farben: etwas weniger bunt, mehr Kontrast, leicht warm getönt
local farben = effekt("ColorCorrectionEffect", "Farben")
farben.Saturation = -0.25
farben.Contrast = 0.15
farben.Brightness = -0.02
farben.TintColor = Color3.fromRGB(255, 240, 225)
