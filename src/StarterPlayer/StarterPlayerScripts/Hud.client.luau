-- Hud.client.luau
-- Anzeigen, die während des Spielens am Rand liegen:
--   * oben Mitte:  ZIELANZEIGE. Das Monster unter dem Fadenkreuz mit Name, Seltenheit,
--                  Lebensbalken, Eigenschaften und Zuständen (brennt, unterkühlt, geschockt …).
--                  Bei einem Boss: großer Boss-Balken mit Phase und "Erschöpft"-Hinweis.
--   * oben rechts: Name und Stufe des Gebiets
--   * oben links:  aktive Wirkungen mit Restzeit (Kriegsruf, Tränke, Unterkühlt, Brennt)
--   * Rand:        dunkle Vignette in den Gebieten, rotes Pulsieren bei wenig Leben

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local UiStil = require(ReplicatedStorage.UiStil)

local spieler = Players.LocalPlayer
local kamera = workspace.CurrentCamera
local F = UiStil.Farben

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- unter den Fenstern
gui.Parent = spieler:WaitForChild("PlayerGui")

---------------------------------------------------------------------
-- VIGNETTE (dunkle Ränder). Vier Streifen mit Verlauf.
---------------------------------------------------------------------
local vignette = Instance.new("Frame")
vignette.Size = UDim2.fromScale(1, 1)
vignette.BackgroundTransparency = 1
vignette.ZIndex = -5
vignette.Parent = gui
local roteVignette = {}
for _, rand in {
	{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.25), 90 }, -- oben
	{ UDim2.fromScale(0, 0.75), UDim2.fromScale(1, 0.25), -90 }, -- unten
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.2, 1), 0 }, -- links
	{ UDim2.fromScale(0.8, 0), UDim2.fromScale(0.2, 1), 180 }, -- rechts
} do
	for _, rot in { false, true } do
		local streifen = Instance.new("Frame")
		streifen.Position = rand[1]
		streifen.Size = rand[2]
		streifen.BackgroundColor3 = if rot then Color3.fromRGB(150, 0, 0) else Color3.new(0, 0, 0)
		streifen.BorderSizePixel = 0
		streifen.Parent = vignette
		local verlauf = Instance.new("UIGradient")
		verlauf.Rotation = rand[3]
		verlauf.Transparency = NumberSequence.new(if rot then 0.5 else 0.45, 1)
		verlauf.Parent = streifen
		if rot then
			streifen.BackgroundTransparency = 1
			table.insert(roteVignette, streifen)
		end
	end
end

---------------------------------------------------------------------
-- GEBIET (oben rechts)
---------------------------------------------------------------------
local gebietName = UiStil.text(gui, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 46), Size = UDim2.fromOffset(320, 26),
	Font = Enum.Font.Fantasy, TextSize = 24, TextColor3 = F.Titel, TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.3,
})
local gebietInfo = UiStil.text(gui, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 72), Size = UDim2.fromOffset(320, 18),
	TextSize = 13, TextColor3 = F.TextLeise, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.4,
})
local tastenHilfe = UiStil.text(gui, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 92), Size = UDim2.fromOffset(320, 16),
	TextSize = 11, TextColor3 = Color3.fromRGB(120, 110, 100), TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.6,
	Text = "Leertaste Rolle · 1/2 Tränke · T Stadtportal · Alt Beute-Namen",
})

-- TITELKARTE: Beim Betreten eines Gebiets erscheint sein Name groß in der Bildmitte
-- (mit Zierlinien), bleibt kurz stehen und verblasst wieder. Wie ein Kapitelanfang.
local TweenService = game:GetService("TweenService")
local titelKarte = Instance.new("CanvasGroup")
titelKarte.Name = "Titelkarte"
titelKarte.AnchorPoint = Vector2.new(0.5, 0.5)
titelKarte.Position = UDim2.fromScale(0.5, 0.3)
titelKarte.Size = UDim2.fromOffset(700, 120)
titelKarte.BackgroundTransparency = 1
titelKarte.GroupTransparency = 1
titelKarte.Parent = gui
local titelText = UiStil.text(titelKarte, {
	Size = UDim2.new(1, 0, 0, 64), Font = Enum.Font.Fantasy, TextSize = 56, TextColor3 = F.Titel,
	TextStrokeTransparency = 0.4, TextStrokeColor3 = Color3.fromRGB(20, 10, 5),
})
local titelUnter = UiStil.text(titelKarte, {
	Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.Garamond, TextSize = 22,
	TextColor3 = F.Text, TextStrokeTransparency = 0.5,
})
UiStil.trenner(titelKarte, 68)
local titelSkala = Instance.new("UIScale")
titelSkala.Parent = titelKarte
local titelNummer = 0

local function titelZeigen(name, unterzeile)
	titelNummer += 1
	local meine = titelNummer
	titelText.Text = name
	titelUnter.Text = unterzeile
	titelKarte.GroupTransparency = 1
	titelSkala.Scale = 1.08
	TweenService:Create(titelKarte, TweenInfo.new(0.9, Enum.EasingStyle.Sine), { GroupTransparency = 0 }):Play()
	TweenService:Create(titelSkala, TweenInfo.new(3.5, Enum.EasingStyle.Sine), { Scale = 1 }):Play()
	task.delay(3, function()
		if meine == titelNummer then
			TweenService:Create(titelKarte, TweenInfo.new(1.4, Enum.EasingStyle.Sine), { GroupTransparency = 1 }):Play()
		end
	end)
end

local letztesGebiet = -1
local function gebietAktualisieren()
	local n = spieler:GetAttribute("Gebiet") or 0
	local level = Einstellungen.Level[n]
	if spieler:GetAttribute("ImLevel") and level then
		gebietName.Text = level.Name
		local cp = spieler:GetAttribute("Checkpoint") or 0
		gebietInfo.Text = "Gebietsstufe " .. level.Stufe .. (if cp > 0 then "   ·   Kontrollpunkt " .. cp else "")
		tastenHilfe.Visible = true
	else
		gebietName.Text = Einstellungen.SpielName or "Lobby"
		gebietInfo.Text = "Lager · sicher"
		tastenHilfe.Visible = false
	end
	vignette.Visible = spieler:GetAttribute("ImLevel") == true
	-- Titelkarte nur, wenn sich das Gebiet wirklich geändert hat
	local jetzt = if spieler:GetAttribute("ImLevel") and level then n else 0
	if jetzt ~= letztesGebiet then
		if letztesGebiet ~= -1 then
			if jetzt > 0 then
				titelZeigen(level.Name, "Gebietsstufe " .. level.Stufe)
			else
				titelZeigen("Das Lager", "Ein Feuer gegen die Dunkelheit")
			end
		end
		letztesGebiet = jetzt
	end
end
for _, a in { "Gebiet", "ImLevel", "Checkpoint" } do
	spieler:GetAttributeChangedSignal(a):Connect(gebietAktualisieren)
end
gebietAktualisieren()

---------------------------------------------------------------------
-- WIRKUNGEN (oben links)
---------------------------------------------------------------------
local wirkungen = Instance.new("Frame")
wirkungen.Position = UDim2.fromOffset(20, 46)
wirkungen.Size = UDim2.fromOffset(400, 44)
wirkungen.BackgroundTransparency = 1
wirkungen.Parent = gui
local wirkListe = Instance.new("UIListLayout")
wirkListe.FillDirection = Enum.FillDirection.Horizontal
wirkListe.Padding = UDim.new(0, 6)
wirkListe.SortOrder = Enum.SortOrder.LayoutOrder
wirkListe.Parent = wirkungen

local WIRKUNGEN = {
	{ Attribut = "KriegsrufBis", Name = "Kriegsruf", Farbe = Color3.fromRGB(230, 170, 70), Gut = true },
	{ Attribut = "TrankLebenBis", Name = "Heilung", Farbe = Color3.fromRGB(220, 50, 50), Gut = true },
	{ Attribut = "TrankManaBis", Name = "Mana", Farbe = Color3.fromRGB(70, 110, 240), Gut = true },
	{ Attribut = "UnverwundbarBis", Name = "Schatten", Farbe = Color3.fromRGB(150, 120, 200), Gut = true },
	{ Attribut = "UnterkuehltBis", Name = "Unterkühlt", Farbe = Color3.fromRGB(127, 227, 240) },
	{ Attribut = "BrenntBis", Name = "Brennt", Farbe = Color3.fromRGB(255, 120, 30) },
}
for i, w in WIRKUNGEN do
	local feld = Instance.new("Frame")
	feld.Size = UDim2.fromOffset(58, 40)
	feld.BackgroundColor3 = Color3.fromRGB(14, 11, 10)
	feld.BackgroundTransparency = 0.15
	feld.LayoutOrder = i
	feld.Visible = false
	feld.Parent = wirkungen
	UiStil.ecken(feld, 4)
	UiStil.rahmen(feld, if w.Gut then w.Farbe else Color3.fromRGB(170, 40, 40), 1)
	UiStil.text(feld, {
		Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 2), Font = Enum.Font.Merriweather,
		TextSize = 10, TextColor3 = w.Farbe, Text = w.Name,
	})
	w.zeit = UiStil.text(feld, {
		Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 21), TextSize = 12, TextColor3 = F.Text,
	})
	w.feld = feld
end

---------------------------------------------------------------------
-- ZIELANZEIGE (oben Mitte)
---------------------------------------------------------------------
local ziel = Instance.new("Frame")
ziel.AnchorPoint = Vector2.new(0.5, 0)
ziel.Position = UDim2.new(0.5, 0, 0, 44)
ziel.Size = UDim2.fromOffset(420, 70)
ziel.BackgroundTransparency = 1
ziel.Visible = false
ziel.Parent = gui

local zielName = UiStil.text(ziel, {
	Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.Garamond, TextSize = 22, TextStrokeTransparency = 0.2,
})
local balken = Instance.new("Frame")
balken.Position = UDim2.fromOffset(0, 26)
balken.Size = UDim2.new(1, 0, 0, 14)
balken.BackgroundColor3 = Color3.fromRGB(12, 8, 8)
balken.Parent = ziel
UiStil.rahmen(balken, F.Rahmen, 1)
local balkenNach = Instance.new("Frame") -- heller Rest, der langsam nachzieht (zeigt den Schaden)
balkenNach.Size = UDim2.fromScale(1, 1)
balkenNach.BackgroundColor3 = Color3.fromRGB(230, 200, 140)
balkenNach.BorderSizePixel = 0
balkenNach.Parent = balken
local balkenFuell = Instance.new("Frame")
balkenFuell.Size = UDim2.fromScale(1, 1)
balkenFuell.BackgroundColor3 = Color3.fromRGB(160, 20, 20)
balkenFuell.BorderSizePixel = 0
balkenFuell.Parent = balken
local balkenText = UiStil.text(balken, {
	Size = UDim2.fromScale(1, 1), Font = Enum.Font.Merriweather, TextSize = 11, TextStrokeTransparency = 0.3, ZIndex = 3,
})
-- Wucht-Leiste (gelb, dünn): voll = betäubt
local wucht = Instance.new("Frame")
wucht.Position = UDim2.fromOffset(0, 42)
wucht.Size = UDim2.new(1, 0, 0, 4)
wucht.BackgroundColor3 = Color3.fromRGB(12, 10, 8)
wucht.BorderSizePixel = 0
wucht.Parent = ziel
local wuchtFuell = Instance.new("Frame")
wuchtFuell.Size = UDim2.fromScale(0, 1)
wuchtFuell.BackgroundColor3 = Color3.fromRGB(240, 200, 70)
wuchtFuell.BorderSizePixel = 0
wuchtFuell.Parent = wucht
local zielInfo = UiStil.text(ziel, {
	Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 18), RichText = true,
	TextSize = 13, TextStrokeTransparency = 0.3,
})

local ZUSTAENDE = {
	{ "Brennt", "Brennt", "#ff8a2b" },
	{ "Unterkuehlt", "Unterkühlt", "#7fe3f0" },
	{ "Eingefroren", "Eingefroren", "#bff4ff" },
	{ "Geschockt", "Geschockt", "#e6f0ff" },
	{ "Betaeubt", "Betäubt", "#f0c846" },
	{ "Gebrochen", "Gebrochen", "#c8a078" },
	{ "Erschoepft", "ERSCHÖPFT", "#ffdc78" },
}

local letztesZiel = nil
local zielSeit = 0

-- Was liegt unter dem Fadenkreuz? (Strahl aus der Bildschirmmitte)
local filter = RaycastParams.new()
filter.FilterType = Enum.RaycastFilterType.Exclude
local function monsterImVisier()
	local figur = spieler.Character
	local ausschluss = { workspace:FindFirstChild("Beute"), workspace:FindFirstChild("Effekte"), workspace:FindFirstChild("Geschosse") }
	if figur then
		table.insert(ausschluss, figur)
	end
	filter.FilterDescendantsInstances = ausschluss
	local mitte = kamera.ViewportSize / 2
	local strahl = kamera:ViewportPointToRay(mitte.X, mitte.Y)
	local treffer = workspace:Raycast(strahl.Origin, strahl.Direction * 140, filter)
	local teil = treffer and treffer.Instance
	while teil and teil ~= workspace do
		if CollectionService:HasTag(teil, "Monster") then
			return teil
		end
		teil = teil.Parent
	end
	return nil
end

-- Nächster lebender Boss in der Nähe (für den Boss-Balken)
local function bossInDerNaehe()
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return nil
	end
	for _, m in CollectionService:GetTagged("Monster") do
		if m:GetAttribute("Boss") then
			local h = m:FindFirstChildOfClass("Humanoid")
			local w = m:FindFirstChild("HumanoidRootPart")
			if h and w and h.Health > 0 and (w.Position - wurzel.Position).Magnitude < 90 then
				return m
			end
		end
	end
	return nil
end

local function zielZeigen(monster, istBoss)
	local humanoid = monster:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		ziel.Visible = false
		return
	end
	local elite = monster:GetAttribute("Elite") or 1
	local farbe = if istBoss then Color3.fromRGB(255, 140, 50)
		elseif elite == 3 then Color3.fromRGB(255, 220, 90)
		elseif elite == 2 then Color3.fromRGB(120, 150, 255)
		else Color3.fromRGB(230, 225, 215)
	zielName.TextColor3 = farbe
	zielName.Text = humanoid.DisplayName .. (if istBoss then "   ·   Phase " .. (monster:GetAttribute("Phase") or 1) else "")
	ziel.Size = UDim2.fromOffset(if istBoss then 620 else 420, 70)
	balken.Size = UDim2.new(1, 0, 0, if istBoss then 20 else 14)

	local anteil = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
	balkenFuell.Size = UDim2.fromScale(anteil, 1)
	balkenNach.Size = balkenNach.Size:Lerp(UDim2.fromScale(anteil, 1), 0.05)
	if balkenNach.Size.X.Scale < anteil then
		balkenNach.Size = UDim2.fromScale(anteil, 1)
	end
	balkenText.Text = math.ceil(humanoid.Health) .. " / " .. math.floor(humanoid.MaxHealth)
	local w = monster:GetAttribute("WuchtLeiste") or 0
	wuchtFuell.Size = UDim2.fromScale(math.clamp(w / 100, 0, 1), 1)
	wuchtFuell.BackgroundColor3 = if w >= Einstellungen.Wucht.Bereit then Color3.fromRGB(255, 240, 120) else Color3.fromRGB(200, 150, 50)

	-- Zustände und Eigenschaften
	local teile = {}
	local jetzt = workspace:GetServerTimeNow()
	for _, z in ZUSTAENDE do
		if (monster:GetAttribute(z[1]) or 0) > jetzt then
			table.insert(teile, string.format('<font color="%s"><b>%s</b></font>', z[3], z[2]))
		end
	end
	local mods = monster:GetAttribute("Mods") or ""
	if mods ~= "" then
		table.insert(teile, '<font color="#8caaff">' .. mods .. "</font>")
	end
	if (monster:GetAttribute("Gestaerkt") or 0) > jetzt then
		table.insert(teile, '<font color="#c8ff78">Gestärkt</font>')
	end
	zielInfo.Text = table.concat(teile, "   ")
	ziel.Visible = true
end

---------------------------------------------------------------------
-- JEDES BILD
---------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local jetzt = workspace:GetServerTimeNow()
	local imLevel = spieler:GetAttribute("ImLevel") == true

	-- Wirkungen
	for _, w in WIRKUNGEN do
		local rest = (spieler:GetAttribute(w.Attribut) or 0) - jetzt
		w.feld.Visible = rest > 0
		if rest > 0 then
			w.zeit.Text = string.format("%.1f s", rest)
		end
	end

	-- Zielanzeige / Boss-Balken
	if imLevel then
		local boss = bossInDerNaehe()
		if boss then
			zielZeigen(boss, true)
		else
			local m = monsterImVisier()
			if m then
				letztesZiel, zielSeit = m, os.clock()
			end
			local h = letztesZiel and letztesZiel.Parent and letztesZiel:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and os.clock() - zielSeit < 2 then
				zielZeigen(letztesZiel, false)
			else
				ziel.Visible = false
			end
		end
	else
		ziel.Visible = false
	end

	-- Rotes Pulsieren bei wenig Leben (unter 35 %)
	local figur = spieler.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local anteil = if humanoid then humanoid.Health / math.max(1, humanoid.MaxHealth) else 1
	local rot = 1
	if imLevel and humanoid and humanoid.Health > 0 and anteil < 0.35 then
		rot = 0.35 + (math.sin(os.clock() * 5) * 0.5 + 0.5) * 0.4
	end
	for _, s in roteVignette do
		s.BackgroundTransparency = rot
	end
end)
