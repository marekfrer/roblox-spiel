-- Stimmung.client.luau
-- Jedes Gebiet hat sein eigenes Licht: Uhrzeit, Farbe im Schatten, Nebel und Farbton.
-- Die Werte stehen in Einstellungen.Level[n].Licht. Weil sich das nur auf DEINEM Gerät
-- ändert, könnte ein Freund gleichzeitig in einem anderen Gebiet mit anderem Licht sein.
-- Außerdem trägt die Figur in den Gebieten ein kleines warmes Licht (wie eine Laterne),
-- damit man auch in der dunklen Höhle etwas sieht.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)

local spieler = Players.LocalPlayer
local dunst = Lighting:WaitForChild("Dunst", 10)
local farben = Lighting:WaitForChild("Farben", 10)

-- Die Werte der Lobby merken (die setzt Stimmung.server.luau)
task.wait(1)
local lobby = {
	Uhrzeit = Lighting.ClockTime,
	Ambient = Lighting.Ambient,
	Draussen = Lighting.OutdoorAmbient,
	Nebel = if dunst then dunst.Color else Color3.new(0.7, 0.7, 0.7),
	Dichte = if dunst then dunst.Density else 0.4,
	Toenung = if farben then farben.TintColor else Color3.new(1, 1, 1),
}

local UEBERGANG = TweenInfo.new(1.5, Enum.EasingStyle.Sine)

local function lichtSetzen(l)
	Lighting.ClockTime = l.Uhrzeit -- Uhrzeit springt (ein Übergang würde den ganzen Tag durchlaufen)
	TweenService:Create(Lighting, UEBERGANG, { Ambient = l.Ambient, OutdoorAmbient = l.Draussen }):Play()
	if dunst then
		TweenService:Create(dunst, UEBERGANG, { Color = l.Nebel, Density = l.Dichte }):Play()
	end
	if farben then
		TweenService:Create(farben, UEBERGANG, { TintColor = l.Toenung }):Play()
	end
end

local function aktualisieren()
	local n = spieler:GetAttribute("Gebiet") or 0
	local level = Einstellungen.Level[n]
	if spieler:GetAttribute("ImLevel") and level and level.Licht then
		lichtSetzen(level.Licht)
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
	licht.Range = 20
	licht.Brightness = 0
	licht.Shadows = false
	licht.Parent = wurzel
	local function an()
		local imLevel = spieler:GetAttribute("ImLevel") == true
		TweenService:Create(licht, TweenInfo.new(0.8), { Brightness = if imLevel then 0.9 else 0 }):Play()
	end
	spieler:GetAttributeChangedSignal("ImLevel"):Connect(an)
	an()
end
spieler.CharacterAdded:Connect(laterne)
if spieler.Character then
	task.spawn(laterne, spieler.Character)
end
