-- Kamera.client.luau
-- Kamera über der Schulter: Die Figur schaut IMMER in die Richtung, in die die Kamera schaut.
--   * In den Leveln: Maus ist in der Bildschirmmitte gefangen (Fadenkreuz),
--     Kamera sitzt leicht rechts hinter der Schulter. Maus bewegen = umsehen.
--   * In der Lobby: Maus ist frei (für Händler und Menü). Umsehen mit gedrückter rechter Maustaste.
--   * Ist ein Fenster offen (Inventar, Fertigkeiten …), ist die Maus auch im Gebiet frei.
--     Die Figur dreht sich trotzdem mit der Kamera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UiStil = require(ReplicatedStorage.UiStil)
local Spielgefuehl = require(script.Parent:WaitForChild("Spielgefuehl"))

local spieler = Players.LocalPlayer
local kamera = workspace.CurrentCamera

-- Fadenkreuz: ein kleiner Punkt mit Ring in der Bildschirmmitte
local gui = Instance.new("ScreenGui")
gui.Name = "Fadenkreuz"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = spieler:WaitForChild("PlayerGui")

local punkt = Instance.new("Frame")
punkt.AnchorPoint = Vector2.new(0.5, 0.5)
punkt.Position = UDim2.fromScale(0.5, 0.5)
punkt.Size = UDim2.fromOffset(6, 6)
punkt.BackgroundColor3 = Color3.fromRGB(230, 210, 170)
punkt.BorderSizePixel = 0
punkt.Parent = gui
local ecke = Instance.new("UICorner")
ecke.CornerRadius = UDim.new(1, 0)
ecke.Parent = punkt

local warGefangen = false

-- KAMERAWACKELN: steckt jetzt in Spielgefuehl.luau ("Trauma"-Wackeln mit weichem Rauschen).
-- Treffer an DIR und Treffer, die DU landest, geben Trauma (siehe Trefferfeedback.client.luau).
local GRUND_FOV = 70

-- Läuft jedes Bild direkt NACH der Kamera-Berechnung von Roblox
RunService:BindToRenderStep("BlickRichtung", Enum.RenderPriority.Camera.Value + 1, function()
	local figur = spieler.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not humanoid or not wurzel or humanoid.Health <= 0 then
		return
	end

	-- Roblox soll die Figur nicht selbst in Laufrichtung drehen, das machen wir
	humanoid.AutoRotate = false

	-- Blickrichtung der Kamera, aber flach (ohne hoch/runter), sonst kippt die Figur
	local blick = kamera.CFrame.LookVector
	local flach = Vector3.new(blick.X, 0, blick.Z)
	if flach.Magnitude > 0.01 then
		wurzel.CFrame = CFrame.lookAt(wurzel.Position, wurzel.Position + flach)
	end

	local imLevel = spieler:GetAttribute("ImLevel") == true
	-- Wackeln (Verschiebung), Kippen um die Blickachse und kurzer Zoom-Ruck
	local wackeln, kippen, fov = Spielgefuehl.kameraWerte()
	if math.abs(kippen) > 0.0001 then
		-- Nur um die Blickachse kippen: so verändert sich die Blickrichtung nicht dauerhaft
		kamera.CFrame = kamera.CFrame * CFrame.Angles(0, 0, kippen)
	end
	kamera.FieldOfView = GRUND_FOV + fov
	-- Ist ein Fenster offen (Inventar, Passivbaum …)? Dann braucht man die Maus frei.
	local fensterOffen = UiStil.fensterOffen(spieler)
	local fangen = imLevel and not fensterOffen
	if fangen then
		-- Maus in der Mitte festhalten und Kamera über die rechte Schulter schieben
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	elseif warGefangen then
		-- Gerade zurück in die Lobby gekommen oder Fenster geöffnet: Maus wieder freigeben
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
	UserInputService.MouseIconEnabled = not fangen
	humanoid.CameraOffset = (if imLevel then Vector3.new(1.75, 0.5, 0) else Vector3.zero) + wackeln
	warGefangen = fangen
	punkt.Visible = fangen
end)
