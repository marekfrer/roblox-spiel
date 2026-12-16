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
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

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

-- KAMERAWACKELN: Wenn man getroffen wird, wackelt die Kamera kurz (stärker bei viel Schaden)
local wackelnBis = 0
local wackelStaerke = 0
local function figurBeobachten(figur)
	local humanoid = figur:WaitForChild("Humanoid")
	local letztes = humanoid.Health
	humanoid.HealthChanged:Connect(function(leben)
		local verlust = letztes - leben
		if verlust > 1 then
			wackelnBis = os.clock() + 0.25
			wackelStaerke = math.clamp(verlust / humanoid.MaxHealth * 3, 0.15, 0.8)
		end
		letztes = leben
	end)
end
spieler.CharacterAdded:Connect(figurBeobachten)
if spieler.Character then
	task.spawn(figurBeobachten, spieler.Character)
end

-- TREFFER-GEFÜHL: Wenn DU ein Monster triffst, schickt der Server "Treffer".
--   * kleines Wackeln (stärker bei kritischen und schweren Treffern)
--   * "Hitstop": bei schweren Treffern frieren die Animationen der Figur 0,06 s ein.
--     Das kennt man aus Actionspielen, es macht Schläge viel wuchtiger.
Remotes.Treffer.OnClientEvent:Connect(function(krit, schwer)
	local staerke = if schwer then 0.35 elseif krit then 0.22 else 0.08
	if os.clock() > wackelnBis or staerke > wackelStaerke then
		wackelStaerke = staerke
	end
	wackelnBis = os.clock() + (if schwer then 0.18 else 0.1)
	if schwer or krit then
		local figur = spieler.Character
		local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local spuren = animator:GetPlayingAnimationTracks()
			for _, spur in spuren do
				spur:AdjustSpeed(0)
			end
			task.delay(if schwer then 0.06 else 0.035, function()
				for _, spur in spuren do
					spur:AdjustSpeed(1)
				end
			end)
		end
	end
end)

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
	local wackeln = Vector3.zero
	if os.clock() < wackelnBis then
		wackeln = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * wackelStaerke
	end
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
