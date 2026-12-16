-- Stimmung.client.luau
-- Jedes Gebiet hat sein eigenes Licht: Uhrzeit, Farbe im Schatten, Nebel und Farbton.
-- Die Werte stehen in Einstellungen.Level[n].Licht. Weil sich das nur auf DEINEM Gerät
-- ändert, könnte ein Freund gleichzeitig in einem anderen Gebiet mit anderem Licht sein.
-- Außerdem trägt die Figur in den Gebieten ein warmes Licht (wie eine Laterne),
-- damit man auch in der Höhle und in Ecken ohne Feuerschale alles gut sieht.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)

local spieler = Players.LocalPlayer
local dunst = Lighting:WaitForChild("Dunst", 10)
local farben = Lighting:WaitForChild("Farben", 10)

-- Die Werte der Lobby merken (die setzt Stimmung.server.luau)
task.wait(1)
local lobby = {
	Uhrzeit = Lighting.ClockTime,
	Helligkeit = Lighting.Brightness,
	Belichtung = Lighting.ExposureCompensation,
	Ambient = Lighting.Ambient,
	Draussen = Lighting.OutdoorAmbient,
	Nebel = if dunst then dunst.Color else Color3.new(0.7, 0.7, 0.7),
	Dichte = if dunst then dunst.Density else 0.4,
	Toenung = if farben then farben.TintColor else Color3.new(1, 1, 1),
	Saettigung = if farben then farben.Saturation else -0.25,
	Kontrast = if farben then farben.Contrast else 0.15,
	Dunst = if dunst then dunst.Haze else 2,
	Hall = Enum.ReverbType.Plain,
}

local UEBERGANG = TweenInfo.new(1.5, Enum.EasingStyle.Sine)

local function lichtSetzen(l)
	Lighting.ClockTime = l.Uhrzeit -- Uhrzeit springt (ein Übergang würde den ganzen Tag durchlaufen)
	-- Helligkeit (Sonne/Mond) und Belichtung (wie bei einer Kamera: alles etwas heller) je Gebiet
	TweenService:Create(Lighting, UEBERGANG, {
		Ambient = l.Ambient, OutdoorAmbient = l.Draussen,
		Brightness = l.Helligkeit or lobby.Helligkeit, ExposureCompensation = l.Belichtung or 0,
	}):Play()
	if dunst then
		TweenService:Create(dunst, UEBERGANG, { Color = l.Nebel, Density = l.Dichte, Haze = l.Dunst or 2 }):Play()
	end
	if farben then
		TweenService:Create(farben, UEBERGANG, {
			TintColor = l.Toenung, Saturation = l.Saettigung or -0.25, Contrast = l.Kontrast or 0.15,
		}):Play()
	end
	-- Hall: In der Höhle klingt alles nach (SoundService.AmbientReverb gilt nur auf diesem Gerät)
	SoundService.AmbientReverb = l.Hall or Enum.ReverbType.Plain
end

local function aktualisieren()
	local n = spieler:GetAttribute("Gebiet") or 0
	local level = Einstellungen.Level[n]
	if spieler:GetAttribute("ImLevel") and level and level.Licht then
		local l = table.clone(level.Licht)
		l.Hall = if level.Aussehen and level.Aussehen.Decke then Enum.ReverbType.Cave else Enum.ReverbType.Forest
		lichtSetzen(l)
	else
		lichtSetzen(lobby)
	end
end
spieler:GetAttributeChangedSignal("Gebiet"):Connect(aktualisieren)
spieler:GetAttributeChangedSignal("ImLevel"):Connect(aktualisieren)
aktualisieren()

-- LATERNE: kleines Licht an der Figur
local function laterne(figur)
	local wurzel = figur:WaitForChild("HumanoidRootPart", 10)
	if not wurzel then
		return
	end
	local licht = Instance.new("PointLight")
	licht.Name = "Laterne"
	licht.Color = Color3.fromRGB(255, 210, 160)
	licht.Range = 28
	licht.Brightness = 0
	licht.Shadows = false
	licht.Parent = wurzel
	local function an()
		local imLevel = spieler:GetAttribute("ImLevel") == true
		TweenService:Create(licht, TweenInfo.new(0.8), { Brightness = if imLevel then 1.3 else 0 }):Play()
	end
	spieler:GetAttributeChangedSignal("ImLevel"):Connect(an)
	an()
end
spieler.CharacterAdded:Connect(laterne)
if spieler.Character then
	task.spawn(laterne, spieler.Character)
end
