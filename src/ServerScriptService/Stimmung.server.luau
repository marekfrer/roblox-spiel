-- Stimmung.server.luau
-- Stellt Licht, Nebel und Farben ein. Das sind die Werte für die STADT (Lobby):
-- warme, helle Abendsonne auf Marmor und Gold, leichter Dunst. Prächtig und gut lesbar. In den Gebieten stellt das Gerät eigene Werte ein
-- (Stimmung.client.luau, Werte in Einstellungen.Level[...].Licht).
-- WICHTIG (einmal in Studio einstellen, per Skript geht es nicht überall):
--   Lighting → LightingStyle = Realistic und PrioritizeLightingQuality = an
--   (ältere Studio-Versionen: Lighting → Technology = Future).
--   Dann werfen Laternen, Fackeln und Zauber echte Schatten.

local Lighting = game:GetService("Lighting")

-- Tageszeit: kurz nach Sonnenuntergang (18.5 = 18:30 Uhr)
Lighting.ClockTime = 16.8 -- später Nachmittag: goldenes, schräges Licht
Lighting.Brightness = 2.6
Lighting.ExposureCompensation = 0.15
Lighting.GlobalShadows = true
Lighting.Ambient = Color3.fromRGB(92, 82, 72) -- Licht im Schatten: warm, nicht schwarz
Lighting.OutdoorAmbient = Color3.fromRGB(138, 124, 108)
Lighting.ColorShift_Top = Color3.fromRGB(255, 196, 140) -- warmer Schimmer der tiefen Sonne
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 1
-- Neuere Lichteinstellungen von Roblox. pcall = "versuch es", falls die Studio-Version sie
-- (noch) nicht kennt oder Skripte sie nicht ändern dürfen. Dann bitte von Hand einstellen.
pcall(function()
	Lighting.LightingStyle = Enum.LightingStyle.Realistic
end)
pcall(function()
	Lighting.PrioritizeLightingQuality = true
end)
pcall(function()
	Lighting.ShadowSoftness = 0.3
end)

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
dunst.Density = 0.28
dunst.Offset = 0.15
dunst.Color = Color3.fromRGB(190, 180, 160)
dunst.Decay = Color3.fromRGB(90, 80, 70)
dunst.Glare = 0
dunst.Haze = 1.2

-- Leuchten: helle Dinge (Feuer, Portale, Neon) strahlen weich
local leuchten = effekt("BloomEffect", "Leuchten")
leuchten.Intensity = 0.7
leuchten.Size = 28
leuchten.Threshold = 1.5 -- nur helle Effekte leuchten

-- Farben: etwas weniger bunt, mehr Kontrast, leicht warm getönt
local farben = effekt("ColorCorrectionEffect", "Farben")
farben.Saturation = -0.05 -- in der Stadt dürfen Rot und Gold leuchten
farben.Contrast = 0.12
farben.Brightness = 0
farben.TintColor = Color3.fromRGB(255, 240, 225)

-- Sonnenstrahlen: ganz schwach
local strahlen = effekt("SunRaysEffect", "Strahlen")
strahlen.Intensity = 0.08
strahlen.Spread = 0.6

-- Tiefenunschärfe: ganz weit Entferntes wird minimal weich, das wirkt wie ein gemaltes Bild
local tiefe = effekt("DepthOfFieldEffect", "Tiefe")
tiefe.FarIntensity = 0.12
tiefe.FocusDistance = 45
tiefe.InFocusRadius = 50
tiefe.NearIntensity = 0

-- Wolkendecke: tief hängend und grau (Wolken gehören zum Terrain)
pcall(function()
	local wolken = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	wolken.Cover = 0.6
	wolken.Density = 0.55
	wolken.Color = Color3.fromRGB(70, 64, 62)
	wolken.Parent = workspace.Terrain
end)

-- Wasser im Moor: dunkel, trüb und spiegelnd
local terrain = workspace.Terrain
terrain.WaterColor = Color3.fromRGB(24, 34, 30)
terrain.WaterTransparency = 0.35
terrain.WaterReflectance = 0.7
terrain.WaterWaveSize = 0.05
terrain.WaterWaveSpeed = 3
-- Gras auf dem Terrain (wiegt sich im Wind). Ist in manchen Studio-Versionen nur von Hand einstellbar.
pcall(function()
	terrain.Decoration = true
end)
pcall(function()
	terrain.GrassLength = 0.8
end)

