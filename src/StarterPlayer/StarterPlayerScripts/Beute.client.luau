-- Beute.client.luau
-- Alles rund um Beute am Boden, nur auf dem Gerät des Spielers (dadurch ganz flüssig):
--   * Items schweben nach der Landung leicht auf und ab und drehen sich
--   * Namensschilder: wichtige Beute (magisch, selten, Währung, Runensteine) zeigt ihren Namen immer,
--     unwichtige (gewöhnliche Items, Gold) nur, solange man die ALT-Taste hält.
--   * BEUTEFILTER (Einstellungen mit Taste O, siehe Beutefilter.client.luau):
--     Ausgeblendete Beute wird fast unsichtbar, hat kein Licht und keine Lichtsäule.
--     Mit ALT sieht man trotzdem ihren Namen (etwas blasser).
--   * Eigene Klänge für wertvolle Beute: je kostbarer, desto heller und auffälliger.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Klaenge = require(ReplicatedStorage:WaitForChild("Klaenge"))
local Waehrung = require(ReplicatedStorage:WaitForChild("Waehrung"))

local spieler = Players.LocalPlayer
local schweben = {} -- schweben[teil] = { start = Position, ab = Zeitpunkt }
local altGedrueckt = false
local filter = Waehrung.filter(spieler)

-- Angaben eines Drops für den Filter (stehen als Attribute am Beute-Modell, gesetzt von Beute.luau)
local function angaben(modell)
	return {
		Seltenheit = modell:GetAttribute("Seltenheit"),
		IL = modell:GetAttribute("IL"),
		Wert = modell:GetAttribute("Wert"),
		Splitter = modell:GetAttribute("Splitter"),
		Gold = modell:GetAttribute("Gold"),
	}
end

-- Zeigt der Filter diesen Drop?
local function sichtbar(modell)
	local art = modell:GetAttribute("Art")
	if not art then
		return true
	end
	return Waehrung.zeigt(filter, art, angaben(modell))
end

-- Passt einen Drop an Filter und Alt-Taste an
local function anpassen(modell)
	-- Karten aus dem Endspiel und andere fremde Drops kümmern sich selbst um ihr Aussehen
	if modell:GetAttribute("Beute") == "Karte" then
		return
	end
	local zone = modell:FindFirstChild("Zone")
	local schild = zone and zone:FindFirstChild("Namensschild")
	local zeigen = sichtbar(modell)
	if schild then
		schild.Enabled = altGedrueckt or (zeigen and modell:GetAttribute("Wichtig") ~= nil)
		local platte = schild:FindFirstChild("Platte")
		if platte then
			-- ausgeblendete Beute: mit Alt blass anzeigen
			platte.BackgroundTransparency = if zeigen then 0.15 else 0.5
			local text = platte:FindFirstChild("Text")
			if text then
				text.TextTransparency = if zeigen then 0 else 0.45
			end
		end
	end
	local aussehen = modell:FindFirstChild("Aussehen")
	if aussehen then
		aussehen.LocalTransparencyModifier = if zeigen then 0 else 0.85
		local licht = aussehen:FindFirstChildOfClass("PointLight")
		if licht then
			licht.Enabled = zeigen
		end
	end
	local saeule = modell:FindFirstChild("Lichtsaeule")
	if saeule then
		saeule.LocalTransparencyModifier = if zeigen and filter.Saeulen then 0 else 1
	end
end

local function alleAnpassen()
	local ordner = workspace:FindFirstChild("Beute")
	if ordner then
		for _, modell in ordner:GetChildren() do
			anpassen(modell)
		end
	end
end

-- Klang, wenn Beute landet (Töne "Beute", "BeuteSelten", "Jubel", "Gold" in Klaenge.luau).
-- Jede Art von wertvoller Beute klingt anders, damit man sie schon hört, bevor man sie sieht.
local function lootKlang(modell)
	if not filter.Toene or not sichtbar(modell) then
		return
	end
	local art = modell:GetAttribute("Art")
	local ort = modell:FindFirstChild("Zone")
	if art == "Waehrung" then
		local wert = modell:GetAttribute("Wert") or 1
		if wert >= 5 then
			Klaenge.spielen("Jubel", { lautstaerke = 1, tempo = 1.15 })
			Klaenge.spielen("BeuteSelten", { lautstaerke = 0.9, tempo = 1.3 })
		elseif wert >= 4 then
			Klaenge.spielen("BeuteSelten", { lautstaerke = 0.9, tempo = 1.25 })
			Klaenge.spielen("Gold", { lautstaerke = 0.6, tempo = 1.4 })
		elseif wert >= 3 then
			Klaenge.spielen("Gold", { lautstaerke = 0.7, tempo = 1.25 })
			Klaenge.spielen("BeuteSelten", { lautstaerke = 0.5, tempo = 1.1 })
		elseif wert >= 1 then
			Klaenge.spielen("Gold", { lautstaerke = 0.45, tempo = 1.5, ort = ort })
		end
		return
	end
	if art == "Item" then
		local s = modell:GetAttribute("Seltenheit") or 1
		if s >= 4 then
			Klaenge.spielen("Jubel", { lautstaerke = 0.9, tempo = 0.8 })
			Klaenge.spielen("BeuteSelten", { lautstaerke = 0.9, tempo = 0.75 })
		elseif s == 3 then
			Klaenge.spielen("BeuteSelten", { lautstaerke = 0.75 })
		end
		if s >= 2 then
			Klaenge.spielen("Beute", { lautstaerke = if s >= 3 then 0.6 else 0.45, ort = ort })
		end
		return
	end
	-- Runensteine, Verstärkungen und anderes Wichtiges
	local wichtig = modell:GetAttribute("Wichtig")
	if wichtig == "sehr" then
		Klaenge.spielen("BeuteSelten", { lautstaerke = 0.8 })
	end
	if wichtig then
		Klaenge.spielen("Beute", { lautstaerke = 0.5, ort = ort })
	end
end

local function neu(teil, beimStart)
	-- Erst nach dem Sprung im Bogen (0,4 s) mit dem Schweben anfangen
	schweben[teil] = { ab = os.clock() + 0.45 }
	local modell = teil.Parent
	if modell then
		anpassen(modell)
		if not beimStart then
			task.delay(0.4, lootKlang, modell) -- erklingt bei der Landung
		end
	end
end
CollectionService:GetInstanceAddedSignal("Beute"):Connect(neu)
for _, teil in CollectionService:GetTagged("Beute") do
	neu(teil, true)
end
CollectionService:GetInstanceRemovedSignal("Beute"):Connect(function(teil)
	schweben[teil] = nil
end)

-- Filter geändert (Fenster mit Taste O): alles neu anpassen
spieler:GetAttributeChangedSignal("Beutefilter"):Connect(function()
	filter = Waehrung.filter(spieler)
	alleAnpassen()
end)

UserInputService.InputBegan:Connect(function(eingabe)
	if eingabe.KeyCode == Enum.KeyCode.LeftAlt or eingabe.KeyCode == Enum.KeyCode.RightAlt then
		altGedrueckt = true
		alleAnpassen()
	end
end)
UserInputService.InputEnded:Connect(function(eingabe)
	if eingabe.KeyCode == Enum.KeyCode.LeftAlt or eingabe.KeyCode == Enum.KeyCode.RightAlt then
		altGedrueckt = false
		alleAnpassen()
	end
end)

RunService.RenderStepped:Connect(function()
	local zeit = os.clock()
	for teil, d in schweben do
		if not teil.Parent then
			schweben[teil] = nil
			continue
		end
		if zeit < d.ab then
			continue
		end
		if not d.start then
			local zone = teil.Parent:FindFirstChild("Zone")
			d.start = if zone then zone.Position - Vector3.new(0, 1, 0) else teil.Position
		end
		-- auf und ab schweben, dabei langsam drehen
		local hoehe = math.sin(zeit * 2 + d.start.X) * 0.3
		teil.CFrame = CFrame.new(d.start + Vector3.new(0, hoehe, 0)) * CFrame.Angles(0, zeit * 1.5, math.rad(30))
	end
end)
