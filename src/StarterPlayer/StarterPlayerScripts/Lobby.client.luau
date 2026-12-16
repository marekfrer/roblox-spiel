-- Lobby.client.luau
-- Kleine Dinge in der Stadt, die auf dem Gerät des Spielers laufen (dadurch ganz flüssig):
--   * alle Lichter mit dem Etikett "Flackern" flackern wie echtes Feuer
--   * die Figuren (NPCs, Etikett "StadtNpc") drehen den Kopf zu dir, wenn du näher kommst
--   * die Chronistin (F drücken) sagt dir, was als Nächstes zu tun ist
-- (Portale gibt es nicht mehr: gereist wird nur über den Wegpunkt bzw. die Weltkarte, Taste N.)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Einstellungen = require(ReplicatedStorage:WaitForChild("Einstellungen"))
local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local F = UiStil.Farben

---------------------------------------------------------------------
-- CHRONISTIN: kleines Gesprächsfenster mit dem nächsten Ziel
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "ChronistinFenster"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = spieler:WaitForChild("PlayerGui")

local fenster, inhalt = UiStil.fenster(gui, "YSOLDE · CHRONISTIN", 520, 300)
local textFeld = UiStil.text(inhalt, {
	Size = UDim2.new(1, 0, 1, 0), RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 16, TextColor3 = F.Text,
})

-- Gold-Text für wichtige Wörter
local function hervor(text)
	return "<font color=\"" .. UiStil.hex(F.GoldHell) .. "\">" .. text .. "</font>"
end

-- Was soll der Spieler als Nächstes tun? (hängt davon ab, welche Gebiete schon frei sind)
local function gespraech()
	local frei = spieler:GetAttribute("Freigeschaltet") or 1
	local zeilen = {}
	local gebiet = Einstellungen.Level[frei]
	if gebiet then
		if frei == 1 then
			table.insert(zeilen, "Willkommen in der Goldenen Halle, Wanderer.")
		end
		table.insert(zeilen, "Dein nächstes Ziel: Reise in " .. hervor(gebiet.Name) .. " und besiege " .. hervor(gebiet.Boss.Name) .. ".")
	else
		table.insert(zeilen, "Alle Gebiete sind befreit. Der " .. hervor("Atlas") .. " wartet auf dich: Öffne die Weltkarte, Reiter „Endspiel“.")
	end
	table.insert(zeilen, "")
	table.insert(zeilen, "• Der grüne " .. hervor("Wegpunkt") .. " im Norden öffnet die Weltkarte (oder überall Taste " .. hervor("N") .. "). Von dort reist du in jedes freie Gebiet.")
	table.insert(zeilen, "• " .. hervor("Mirela") .. " (Westen) kauft und verkauft Waren und bildet dich aus.")
	table.insert(zeilen, "• Bei " .. hervor("Brann") .. " am Amboss (Osten) verbesserst du Items mit Währung, die " .. hervor("Truhe") .. " daneben verwahrt deine Schätze.")
	table.insert(zeilen, "• Mit Taste " .. hervor("T") .. " kommst du aus jedem Gebiet zurück in die Stadt.")
	return table.concat(zeilen, "\n")
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "GespraechPrompt" then
		textFeld.Text = gespraech()
		fenster.Visible = true
	end
end)
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	if spieler:GetAttribute("ImLevel") then
		fenster.Visible = false
	end
end)

---------------------------------------------------------------------
-- FIGUREN: Kopf zum Spieler drehen
---------------------------------------------------------------------
-- versatz[teil] = Lage des Kopfteils relativ zum Hals (beim ersten Sehen gemerkt)
local versatz = {}
local blick = {} -- blick[npc] = aktueller Drehwinkel des Kopfes (in Bogenmaß)

local function kopfDrehen(npc, dt, wurzel)
	local kopf = npc:FindFirstChild("Kopf")
	local hals = kopf and kopf:GetAttribute("Hals")
	if not hals then
		return
	end
	-- Die Grundrichtung des Körpers steckt im Gewand (schaut nach vorn = -Z des Gewands)
	local gewand = npc:FindFirstChild("Gewand")
	if not gewand then
		return
	end
	local vorne = gewand.CFrame.LookVector
	local basis = CFrame.lookAt(hals, hals + Vector3.new(vorne.X, 0, vorne.Z))
	-- Offsets merken (auch neu, wenn per Streaming später noch Teile dazukommen)
	for _, teil in kopf:GetChildren() do
		if teil:IsA("BasePart") and not versatz[teil] then
			versatz[teil] = basis:ToObjectSpace(teil.CFrame)
		end
	end
	-- Zielwinkel: zum Spieler, wenn er nah ist (höchstens 70° zur Seite), sonst geradeaus
	local ziel = 0
	if wurzel then
		local zuMir = basis:PointToObjectSpace(wurzel.Position)
		local abstand = Vector2.new(zuMir.X, zuMir.Z).Magnitude
		if abstand < 18 and abstand > 0.5 then
			ziel = math.clamp(math.atan2(-zuMir.X, -zuMir.Z), math.rad(-70), math.rad(70))
		end
	end
	local jetzt = blick[npc] or 0
	jetzt += (ziel - jetzt) * math.min(1, dt * 4) -- weich hinterherdrehen
	blick[npc] = jetzt
	local gedreht = basis * CFrame.Angles(0, jetzt, 0)
	for teil, lage in versatz do
		if teil.Parent == kopf then
			teil.CFrame = gedreht * lage
		end
	end
end

---------------------------------------------------------------------
-- JEDES BILD (ca. 60-mal pro Sekunde)
---------------------------------------------------------------------
RunService.RenderStepped:Connect(function(dt)
	local zeit = os.clock()

	-- FIGUREN (nur in der Stadt, im Gebiet sieht man sie ohnehin nicht)
	if not spieler:GetAttribute("ImLevel") then
		local figur = spieler.Character
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
		for _, npc in CollectionService:GetTagged("StadtNpc") do
			kopfDrehen(npc, dt, wurzel)
		end
	end

	-- FLACKERNDE LICHTER: Helligkeit schwankt unregelmäßig (zwei Wellen gemischt)
	for _, licht in CollectionService:GetTagged("Flackern") do
		local basis = licht:GetAttribute("Basis")
		if not basis then
			basis = licht.Brightness
			licht:SetAttribute("Basis", basis)
		end
		local versatzLicht = (licht:GetAttribute("Versatz") or 0)
		if versatzLicht == 0 then
			versatzLicht = math.random() * 100
			licht:SetAttribute("Versatz", versatzLicht)
		end
		-- math.noise = weiches Zufallsrauschen: flackert unregelmäßig wie echtes Feuer,
		-- mit ab und zu einem kurzen "Einknicken" der Flamme
		local flackern = math.noise(zeit * 4, versatzLicht) * 0.25 + math.noise(zeit * 13, versatzLicht + 50) * 0.12
		licht.Brightness = basis * math.max(0.4, 0.9 + flackern)
	end
end)
