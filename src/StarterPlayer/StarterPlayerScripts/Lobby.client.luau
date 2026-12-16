-- Lobby.client.luau
-- Animationen in der Lobby, die auf dem Gerät des Spielers laufen (dadurch ganz flüssig):
--   * Portale: Runen kreisen um das Tor, die Scheibe pulsiert
--   * gesperrte Portale werden grau, ohne Wirbel, mit Schloss im Namen
--   * alle Lichter mit dem Etikett "Flackern" flackern wie echtes Feuer

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local portale = workspace:WaitForChild("Lobby"):WaitForChild("Portale")

local GRAU = Color3.fromRGB(90, 90, 90)
local originalFarbe = {} -- merkt sich die echte Farbe jedes Teils

-- Ist dieses Portal für den Spieler offen?
local function istOffen(portal)
	local nummer = portal:GetAttribute("LevelNummer") or 1
	return nummer <= (spieler:GetAttribute("Freigeschaltet") or 1)
end

-- Färbt Tor und Runen je nachdem, ob das Portal offen ist
-- (Diese Änderung sieht nur dieser Spieler, weil sie auf seinem Gerät passiert.)
local function portaleAktualisieren()
	for _, portal in portale:GetChildren() do
		local offen = istOffen(portal)
		for _, teil in portal:GetChildren() do
			if teil.Name == "Tor" or teil.Name == "Rune" then
				originalFarbe[teil] = originalFarbe[teil] or teil.Color
				teil.Color = if offen then originalFarbe[teil] else GRAU
				teil.Material = if offen then Enum.Material.Neon else Enum.Material.Slate
			end
		end
		local tor = portal:FindFirstChild("Tor")
		if tor then
			local wirbel = tor:FindFirstChild("Wirbel")
			if wirbel then
				wirbel.Enabled = offen
			end
			local licht = tor:FindFirstChild("Licht")
			if licht then
				licht.Enabled = offen
			end
		end
		local sturz = portal:FindFirstChild("Sturz")
		-- Das Namensschild über dem Portal (Text liegt in einer Platte, deshalb "true" = tief suchen)
		local label = sturz and sturz:FindFirstChild("Schild") and sturz.Schild:FindFirstChild("Text", true)
		if label then
			local titel = UiStil.gross(portal:GetAttribute("Titel") or "")
			label.Text = if offen then titel else "🔒 " .. titel
			label.TextColor3 = if offen then Color3.fromRGB(228, 220, 205) else Color3.fromRGB(140, 132, 120)
		end
	end
end

portale.ChildAdded:Connect(function()
	task.wait() -- kurz warten, bis alle Teile des Portals da sind
	portaleAktualisieren()
end)
spieler:GetAttributeChangedSignal("Freigeschaltet"):Connect(portaleAktualisieren)
portaleAktualisieren()

-- Jedes Bild (ca. 60-mal pro Sekunde) die Animationen weiterdrehen
RunService.RenderStepped:Connect(function()
	local zeit = os.clock()

	-- PORTALE
	for _, portal in portale:GetChildren() do
		local mitte = portal:GetAttribute("Mitte")
		if mitte then
			local offen = istOffen(portal)
			local tempo = if offen then 0.8 else 0.1 -- gesperrte Portale drehen sich kaum
			for _, teil in portal:GetChildren() do
				if teil.Name == "Rune" then
					local winkel = (teil:GetAttribute("Winkel") or 0) + zeit * tempo
					local radius = 5 + math.sin(zeit * 2 + winkel * 3) * 0.25 -- leichtes "Atmen"
					teil.CFrame = CFrame.new(mitte + Vector3.new(math.cos(winkel) * radius, math.sin(winkel) * radius, 0))
						* CFrame.Angles(0, 0, winkel + zeit)
				elseif teil.Name == "Tor" and offen then
					-- Scheibe pulsiert zwischen etwas durchsichtiger und etwas fester
					teil.Transparency = 0.35 + math.sin(zeit * 3) * 0.1
				end
			end
		end
	end

	-- FLACKERNDE LICHTER: Helligkeit schwankt unregelmäßig (zwei Wellen gemischt)
	for _, licht in CollectionService:GetTagged("Flackern") do
		local basis = licht:GetAttribute("Basis")
		if not basis then
			basis = licht.Brightness
			licht:SetAttribute("Basis", basis)
		end
		local versatz = (licht:GetAttribute("Versatz") or 0)
		if versatz == 0 then
			versatz = math.random() * 100
			licht:SetAttribute("Versatz", versatz)
		end
		-- math.noise = weiches Zufallsrauschen: flackert unregelmäßig wie echtes Feuer,
		-- mit ab und zu einem kurzen "Einknicken" der Flamme
		local flackern = math.noise(zeit * 4, versatz) * 0.25 + math.noise(zeit * 13, versatz + 50) * 0.12
		licht.Brightness = basis * math.max(0.4, 0.9 + flackern)
	end
end)
