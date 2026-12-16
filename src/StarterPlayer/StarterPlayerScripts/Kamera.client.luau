-- Kamera.client.luau
-- Kamera über der Schulter: Die Figur schaut IMMER in die Richtung, in die die Kamera schaut.
--   * In den Leveln: Maus ist in der Bildschirmmitte gefangen (Fadenkreuz),
--     Kamera sitzt leicht rechts hinter der Schulter. Maus bewegen = umsehen.
--   * In der Lobby: Maus ist frei (für den Shop). Umsehen mit gedrückter rechter Maustaste.
--     Die Figur dreht sich trotzdem mit der Kamera.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

local warImLevel = false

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
	if imLevel then
		-- Maus in der Mitte festhalten und Kamera über die rechte Schulter schieben
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		humanoid.CameraOffset = Vector3.new(1.75, 0.5, 0)
	elseif warImLevel then
		-- Gerade zurück in die Lobby gekommen: Maus wieder freigeben
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		humanoid.CameraOffset = Vector3.zero
	end
	warImLevel = imLevel
	punkt.Visible = imLevel
end)
