-- Gebietskarte.client.luau
-- KARTENANSICHT im Gebiet (Taste Tab): ein durchsichtiger Grundriss mitten über dem Spiel,
-- wie man es aus großen Action-RPGs kennt. Man sieht nur, wo man schon war (Nebel des Krieges):
--   helle Flächen = Lichtungen und Wege   ◆ grün = Wegpunkt   ◆ blau = Kontrollpunkt
--   ★ gold = Truhe   ✚ türkis = Schrein   ☠ rot = Boss-Arena   ▲ = du
-- Den Grundriss liefert der Server in ReplicatedStorage > Gebietskarten (GebietBau.luau baut ihn).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")

local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))
local F = UiStil.Farben

local spieler = Players.LocalPlayer
local GROESSE = 560 -- Kantenlänge der Karte in Pixeln
local SICHT = 55 -- so weit um dich herum wird die Karte aufgedeckt (Studs)

local gui = Instance.new("ScreenGui")
gui.Name = "Gebietskarte"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -2 -- unter Leisten und Fenstern
gui.Enabled = false
gui.Parent = spieler:WaitForChild("PlayerGui")

local flaeche = Instance.new("Frame")
flaeche.Name = "Karte"
flaeche.AnchorPoint = Vector2.new(0.5, 0.5)
flaeche.Position = UDim2.fromScale(0.5, 0.5)
flaeche.Size = UDim2.fromOffset(GROESSE, GROESSE)
flaeche.BackgroundTransparency = 1
flaeche.Parent = gui
UiStil.hudSkala(flaeche)

local hinweis = UiStil.text(gui, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(400, 20),
	Text = UiStil.gross("Karte  ·  Tab zum Schließen"), TextSize = 14, TextColor3 = F.GoldHell, Font = UiStil.Schrift.Schild,
})
hinweis.TextTransparency = 0.2

-- Zustand
local karte = nil -- Grundriss des aktuellen Gebiets
local nummer = 0
local aufgedeckt = {} -- aufgedeckt[ort-Index] = true
local teile = {} -- gezeichnete Frames je Ort/Weg/Punkt
local pfeil = nil
local minX, minZ, mass = 0, 0, 1

-- Weltposition (x/z) → Pixel auf der Karte
local function aufKarte(x, z)
	return (x - minX) * mass, (z - minZ) * mass
end

local function leeren()
	for _, t in flaeche:GetChildren() do
		t:Destroy()
	end
	teile = { orte = {}, wege = {}, punkte = {} }
	pfeil = nil
end

-- Ein Kreis (Lichtung, Arena)
local function kreis(x, z, r, farbe, transparenz)
	local px, pz = aufKarte(x, z)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(px, pz)
	f.Size = UDim2.fromOffset(r * 2 * mass, r * 2 * mass)
	f.BackgroundColor3 = farbe
	f.BackgroundTransparency = transparenz
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = flaeche
	UiStil.ecken(f, 999)
	return f
end

-- Ein Weg als gedrehter Balken
local function balken(ax, az, bx, bz, breite, farbe, transparenz)
	local x1, z1 = aufKarte(ax, az)
	local x2, z2 = aufKarte(bx, bz)
	local laenge = math.sqrt((x2 - x1) ^ 2 + (z2 - z1) ^ 2)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset((x1 + x2) / 2, (z1 + z2) / 2)
	f.Size = UDim2.fromOffset(laenge, math.max(3, breite * mass))
	f.Rotation = math.deg(math.atan2(z2 - z1, x2 - x1))
	f.BackgroundColor3 = farbe
	f.BackgroundTransparency = transparenz
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = flaeche
	return f
end

local ZEICHEN = {
	Wegpunkt = { "◆", Color3.fromRGB(110, 255, 150) },
	Kontrollpunkt = { "◆", Color3.fromRGB(120, 200, 255) },
	Truhe = { "★", Color3.fromRGB(255, 210, 110) },
	Schrein = { "✚", Color3.fromRGB(120, 230, 255) },
	Boss = { "☠", Color3.fromRGB(235, 80, 60) },
}
local function zeichen(x, z, art)
	local px, pz = aufKarte(x, z)
	local z_ = ZEICHEN[art] or ZEICHEN.Truhe
	local t = UiStil.text(flaeche, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px, pz), Size = UDim2.fromOffset(24, 24),
		Text = z_[1], TextSize = if art == "Boss" then 26 else 18, TextColor3 = z_[2], Font = UiStil.Schrift.Titel,
	})
	t.TextStrokeTransparency = 0.3
	t.ZIndex = 3
	t.Visible = false
	return t
end

local function aufbauen()
	leeren()
	aufgedeckt = {}
	-- Karten des Endspiels haben einen eigenen Grundriss (Attribut "Gebietskarte", siehe Endspiel.server.luau)
	local schluessel = spieler:GetAttribute("Gebietskarte") or tostring(nummer)
	local ordner = ReplicatedStorage:FindFirstChild("Gebietskarten")
	local wert = ordner and (ordner:FindFirstChild(schluessel) or ordner:WaitForChild(schluessel, 3))
	if not wert then
		karte = nil
		return
	end
	karte = HttpService:JSONDecode(wert.Value)
	-- Ausschnitt so wählen, dass das ganze Gebiet in die Karte passt
	local maxX, maxZ = -math.huge, -math.huge
	minX, minZ = math.huge, math.huge
	local function dehnen(x, z, r)
		minX, maxX = math.min(minX, x - r), math.max(maxX, x + r)
		minZ, maxZ = math.min(minZ, z - r), math.max(maxZ, z + r)
	end
	for _, o in karte.orte do
		dehnen(o.x, o.z, o.r)
	end
	dehnen(karte.arena.x, karte.arena.z, karte.arena.r)
	local breite = math.max(maxX - minX, maxZ - minZ) + 20
	mass = GROESSE / breite
	-- mittig ausrichten
	minX -= (breite - (maxX - minX)) / 2
	minZ -= (breite - (maxZ - minZ)) / 2

	local hell = Color3.fromRGB(205, 190, 160)
	for i, w in karte.wege do
		teile.wege[i] = balken(w.ax, w.az, w.bx, w.bz, w.b, hell, if w.art == "Neben" then 0.72 else 0.6)
	end
	for i, o in karte.orte do
		teile.orte[i] = kreis(o.x, o.z, o.r, hell, 0.6)
	end
	teile.arena = kreis(karte.arena.x, karte.arena.z, karte.arena.r, Color3.fromRGB(150, 50, 40), 0.55)
	teile.boss = zeichen(karte.arena.x, karte.arena.z, "Boss")
	for i, p in karte.punkte do
		teile.punkte[i] = zeichen(p.x, p.z, p.art)
	end
	-- Pfeil für den Spieler
	pfeil = UiStil.text(flaeche, {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(22, 22), Text = "▲", TextSize = 20,
		TextColor3 = Color3.fromRGB(255, 245, 220), Font = UiStil.Schrift.Titel,
	})
	pfeil.TextStrokeTransparency = 0
	pfeil.ZIndex = 4
end

-- Abstand eines Punkts zu einer Strecke (für das Aufdecken von Wegen)
local function abstandStrecke(px, pz, ax, az, bx, bz)
	local dx, dz = bx - ax, bz - az
	local l2 = dx * dx + dz * dz
	local t = if l2 > 0 then math.clamp(((px - ax) * dx + (pz - az) * dz) / l2, 0, 1) else 0
	local qx, qz = ax + dx * t, az + dz * t
	return math.sqrt((px - qx) ^ 2 + (pz - qz) ^ 2)
end

local function aufdecken(x, z)
	if not karte then
		return
	end
	for i, o in karte.orte do
		if not aufgedeckt["o" .. i] and math.sqrt((x - o.x) ^ 2 + (z - o.z) ^ 2) < o.r + SICHT then
			aufgedeckt["o" .. i] = true
			teile.orte[i].Visible = true
		end
	end
	for i, w in karte.wege do
		if not aufgedeckt["w" .. i] and abstandStrecke(x, z, w.ax, w.az, w.bx, w.bz) < SICHT then
			aufgedeckt["w" .. i] = true
			teile.wege[i].Visible = true
		end
	end
	for i, p in karte.punkte do
		if not aufgedeckt["p" .. i] and math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) < SICHT then
			aufgedeckt["p" .. i] = true
			teile.punkte[i].Visible = true
		end
	end
	local a = karte.arena
	if not aufgedeckt.arena and math.sqrt((x - a.x) ^ 2 + (z - a.z) ^ 2) < a.r + SICHT then
		aufgedeckt.arena = true
		teile.arena.Visible = true
		teile.boss.Visible = true
	end
end

-- Gebiet gewechselt? Dann Karte neu aufbauen (beim Verlassen ausblenden)
local function gebietPruefen()
	local imLevel = spieler:GetAttribute("ImLevel") == true
	-- In der Prüfung der Ahnen (eine runde Halle) gibt es keine Gebietskarte
	local neu = if imLevel and not spieler:GetAttribute("PruefungAktiv") then (spieler:GetAttribute("Gebiet") or 0) else 0
	if neu ~= nummer then
		nummer = neu
		-- Roblox öffnet mit Tab sonst die Spielerliste: im Gebiet gehört Tab der Karte
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, nummer == 0)
		end)
		if nummer > 0 then
			aufbauen()
		else
			karte = nil
			leeren()
			gui.Enabled = false
		end
	end
end
spieler:GetAttributeChangedSignal("ImLevel"):Connect(gebietPruefen)
spieler:GetAttributeChangedSignal("Gebiet"):Connect(gebietPruefen)
spieler:GetAttributeChangedSignal("PruefungAktiv"):Connect(gebietPruefen)
-- Neue Karte im Endspiel: Grundriss neu laden (auch wenn die Landschaft gleich bleibt)
spieler:GetAttributeChangedSignal("Gebietskarte"):Connect(function()
	if spieler:GetAttribute("Gebietskarte") and nummer > 0 then
		aufbauen()
	end
end)
gebietPruefen()

UserInputService.InputBegan:Connect(function(eingabe, beschaeftigt)
	if beschaeftigt or eingabe.KeyCode ~= Enum.KeyCode.Tab then
		return
	end
	if karte then
		gui.Enabled = not gui.Enabled
	end
end)

-- Jeden Frame: Umgebung aufdecken (auch bei geschlossener Karte) und den Pfeil bewegen
local naechstesAufdecken = 0
RunService.RenderStepped:Connect(function()
	if not karte then
		return
	end
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return
	end
	local p = wurzel.Position
	if os.clock() > naechstesAufdecken then
		naechstesAufdecken = os.clock() + 0.25
		aufdecken(p.X, p.Z)
	end
	if gui.Enabled and pfeil then
		local px, pz = aufKarte(p.X, p.Z)
		pfeil.Position = UDim2.fromOffset(px, pz)
		-- Blickrichtung: Norden der Welt (-z) ist oben auf der Karte
		local blick = workspace.CurrentCamera.CFrame.LookVector
		pfeil.Rotation = math.deg(math.atan2(blick.X, -blick.Z))
	end
end)
