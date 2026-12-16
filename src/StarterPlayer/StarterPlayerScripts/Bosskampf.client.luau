-- Bosskampf.client.luau
-- Alles, was du bei einem Bosskampf auf dem Bildschirm siehst:
--   1. BOSS-INTRO: schwarze Kinobalken oben und unten, die Kamera schwenkt auf den Boss,
--      sein Name und Titel erscheinen groß. (Der Server schickt "BossIntro", siehe Bosse.luau)
--   2. BOSS-LEISTE oben in der Mitte:
--         ─── DER ERNTEBRECHER ───            (Name)
--           Schnitter der verdorrten Felder     (Titel)
--      ◆[████████████|██████████|██████]◆     Lebensbalken mit Phasen-Marken bei 66 % und 33 %
--        ▔▔▔▔▔▔▔▔▔▔▔ (Wucht: voll = betäubt)
--      PHASE II      ERSCHÖPFT       RASEREI IN 1:42
--   3. Ein großes Banner beim Phasenwechsel und bei Raserei.
-- Die Werte liest es aus Attributen am Boss (Phase, BossTitel, Unverwundbar, Erschoepft, WutAb, Wut).
-- Keine CanvasGroups (werden auf manchen Rechnern falsch gezeichnet), Ein-/Ausblenden mit UiStil.blende.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BossDaten = require(ReplicatedStorage:WaitForChild("BossDaten"))
local Einstellungen = require(ReplicatedStorage:WaitForChild("Einstellungen"))
local UiStil = require(ReplicatedStorage:WaitForChild("UiStil"))

local spieler = Players.LocalPlayer
local kamera = workspace.CurrentCamera
local F = UiStil.Farben
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local ROEMISCH = { "I", "II", "III", "IV" }
local BREITE = 760

local gui = Instance.new("ScreenGui")
gui.Name = "Bosskampf"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2
gui.Parent = spieler:WaitForChild("PlayerGui")

---------------------------------------------------------------------
-- BOSS-LEISTE
---------------------------------------------------------------------
local leiste = Instance.new("Frame")
leiste.Name = "BossLeiste"
leiste.AnchorPoint = Vector2.new(0.5, 0)
leiste.Position = UDim2.new(0.5, 0, 0, 48)
leiste.Size = UDim2.fromOffset(BREITE, 110)
leiste.BackgroundTransparency = 1
leiste.Visible = false
leiste.Parent = gui
UiStil.hudSkala(leiste)

-- Name mit feinen Linien links und rechts
local name = UiStil.text(leiste, {
	Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 30), TextWrapped = false,
	Font = UiStil.Schrift.Titel, TextSize = 28, TextColor3 = Color3.fromRGB(255, 150, 70),
	TextStrokeTransparency = 0.2, TextStrokeColor3 = Color3.fromRGB(20, 8, 4),
})
for _, seite in { 0, 1 } do
	local linie = Instance.new("Frame")
	linie.AnchorPoint = Vector2.new(seite, 0.5)
	linie.Position = UDim2.new(seite, 0, 0, 15)
	linie.Size = UDim2.new(0.22, 0, 0, 1)
	linie.BorderSizePixel = 0
	linie.BackgroundColor3 = F.Gold
	linie.Parent = leiste
	local verlauf = Instance.new("UIGradient")
	verlauf.Transparency = NumberSequence.new(if seite == 0 then 1 else 0, if seite == 0 then 0 else 1)
	verlauf.Parent = linie
end
local titel = UiStil.text(leiste, {
	Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 18), TextWrapped = false,
	Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.Pergament, TextStrokeTransparency = 0.4,
})

-- Lebensbalken in Bronzefassung
local balken = Instance.new("Frame")
balken.Position = UDim2.fromOffset(0, 52)
balken.Size = UDim2.new(1, 0, 0, 20)
balken.BackgroundColor3 = Color3.fromRGB(12, 8, 8)
balken.Parent = leiste
UiStil.zierrahmen(balken, { ecken = false, radius = 2 })
if balken:FindFirstChild("Innenlinie") then
	balken.Innenlinie:Destroy()
end
for _, x in { 0, 1 } do
	local r = UiStil.raute(balken, 18, F.Gold, UDim2.fromScale(x, 0.5))
	r.ZIndex = 6
	local kern = UiStil.raute(r, 7, Color3.fromRGB(150, 25, 25))
	kern.Rotation = 0
	kern.ZIndex = 7
end
local nach = Instance.new("Frame") -- heller Rest, der langsam nachzieht (zeigt den Schaden)
nach.Size = UDim2.fromScale(1, 1)
nach.BackgroundColor3 = Color3.fromRGB(230, 200, 140)
nach.BorderSizePixel = 0
nach.Parent = balken
local fuell = Instance.new("Frame")
fuell.Size = UDim2.fromScale(1, 1)
fuell.BackgroundColor3 = Color3.fromRGB(165, 22, 22)
fuell.BorderSizePixel = 0
fuell.Parent = balken
local glanz = Instance.new("UIGradient")
glanz.Rotation = 90
glanz.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 190)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 90, 90)),
})
glanz.Parent = fuell
-- Schleier über dem Balken, solange der Boss unverwundbar ist
local schleier = Instance.new("Frame")
schleier.Size = UDim2.fromScale(1, 1)
schleier.BackgroundColor3 = Color3.fromRGB(200, 200, 220)
schleier.BackgroundTransparency = 1
schleier.BorderSizePixel = 0
schleier.ZIndex = 3
schleier.Parent = balken
local zahl = UiStil.text(balken, {
	Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Fett, TextSize = 12, TextStrokeTransparency = 0.3, ZIndex = 5,
})
-- Phasen-Marken bei 66 % und 33 %: dünner Strich mit kleiner Raute darüber
for _, anteil in { 0.66, 0.33 } do
	local strich = Instance.new("Frame")
	strich.AnchorPoint = Vector2.new(0.5, 0)
	strich.Position = UDim2.fromScale(anteil, 0)
	strich.Size = UDim2.new(0, 2, 1, 0)
	strich.BackgroundColor3 = F.GoldHell
	strich.BorderSizePixel = 0
	strich.ZIndex = 4
	strich.Parent = balken
	local r = UiStil.raute(balken, 9, F.Gold, UDim2.new(anteil, 0, 0, -3))
	r.ZIndex = 6
end

-- Wucht-Leiste (gelb, dünn): voll = betäubt
local wucht = Instance.new("Frame")
wucht.AnchorPoint = Vector2.new(0.5, 0)
wucht.Position = UDim2.new(0.5, 0, 0, 78)
wucht.Size = UDim2.new(0.7, 0, 0, 5)
wucht.BackgroundColor3 = Color3.fromRGB(12, 10, 8)
wucht.BorderSizePixel = 0
wucht.Parent = leiste
UiStil.rahmen(wucht, F.BronzeDunkel, 1)
local wuchtFuell = Instance.new("Frame")
wuchtFuell.Size = UDim2.fromScale(0, 1)
wuchtFuell.BackgroundColor3 = Color3.fromRGB(240, 200, 70)
wuchtFuell.BorderSizePixel = 0
wuchtFuell.Parent = wucht

-- Untere Zeile: Phase links, Zustand Mitte, Raserei rechts
local function zeilenText(x, ausrichtung)
	return UiStil.text(leiste, {
		Position = UDim2.new(x, 0, 0, 88), Size = UDim2.new(0.33, 0, 0, 18), RichText = true, TextWrapped = false,
		Font = UiStil.Schrift.Schild, TextSize = 15, TextXAlignment = ausrichtung, TextStrokeTransparency = 0.3,
	})
end
local phaseText = zeilenText(0, Enum.TextXAlignment.Left)
local zustandText = zeilenText(0.335, Enum.TextXAlignment.Center)
local wutText = zeilenText(0.67, Enum.TextXAlignment.Right)

---------------------------------------------------------------------
-- GROSSES BANNER (Intro, Phasenwechsel, Raserei)
---------------------------------------------------------------------
local banner = Instance.new("Frame")
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.7)
banner.Size = UDim2.fromOffset(900, 120)
banner.BackgroundTransparency = 1
banner.Parent = gui
UiStil.hudSkala(banner)
local bannerName = UiStil.text(banner, {
	Size = UDim2.new(1, 0, 0, 64), TextWrapped = false, Font = UiStil.Schrift.Titel, TextSize = 58,
	TextColor3 = Color3.fromRGB(255, 150, 70), TextStrokeTransparency = 0.1, TextStrokeColor3 = Color3.fromRGB(15, 6, 2),
})
local bannerLinie = Instance.new("Frame")
bannerLinie.AnchorPoint = Vector2.new(0.5, 0)
bannerLinie.Position = UDim2.new(0.5, 0, 0, 68)
bannerLinie.Size = UDim2.new(0.6, 0, 0, 2)
bannerLinie.BackgroundColor3 = F.Gold
bannerLinie.BorderSizePixel = 0
bannerLinie.Parent = banner
local bannerVerlauf = Instance.new("UIGradient")
bannerVerlauf.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
})
bannerVerlauf.Parent = bannerLinie
local bannerTitel = UiStil.text(banner, {
	Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 0, 26), TextWrapped = false,
	Font = UiStil.Schrift.Schild, TextSize = 24, TextColor3 = F.Pergament, TextStrokeTransparency = 0.3,
})
local bannerBlende = UiStil.blende(banner)
bannerBlende.sofortWeg()
local bannerNummer = 0

local function bannerZeigen(oben, unten, farbe, dauer)
	bannerNummer += 1
	local meine = bannerNummer
	bannerName.Text = oben
	bannerName.TextColor3 = farbe or Color3.fromRGB(255, 150, 70)
	bannerTitel.Text = unten or ""
	bannerBlende.zeigen(0.5)
	task.delay(dauer or 2.4, function()
		if meine == bannerNummer then
			bannerBlende.verstecken(0.8)
		end
	end)
end

-- Kinobalken oben und unten (nur im Intro)
local kino = {}
for i, anker in { 0, 1 } do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0, anker)
	b.Position = UDim2.fromScale(0, anker)
	b.Size = UDim2.new(1, 0, 0, 0)
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BorderSizePixel = 0
	b.ZIndex = -1
	b.Parent = gui
	kino[i] = b
end
local function kinoBalken(an, dauer)
	for _, b in kino do
		TweenService:Create(b, TweenInfo.new(dauer, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, if an then 0.11 else 0, 0) }):Play()
	end
end

---------------------------------------------------------------------
-- INTRO: Kamera schwenkt auf den Boss
---------------------------------------------------------------------
local introLaeuft = false
Remotes:WaitForChild("BossIntro").OnClientEvent:Connect(function(boss)
	if typeof(boss) ~= "Instance" or introLaeuft then
		return
	end
	local wurzel = boss:WaitForChild("HumanoidRootPart", 3)
	local humanoid = boss:FindFirstChildOfClass("Humanoid")
	if not wurzel or not humanoid then
		return
	end
	introLaeuft = true
	tippZeigen()
	local daten = BossDaten.finden(humanoid.DisplayName)
	local dauer = Einstellungen.BossIntro
	kinoBalken(true, 0.4)
	task.delay(0.5, function()
		bannerZeigen(UiStil.gesperrt(humanoid.DisplayName), if daten then daten.Titel else "",
			if daten then daten.Farbe else nil, dauer - 0.4)
	end)

	local start = kamera.CFrame
	local seit = os.clock()
	RunService:BindToRenderStep("BossIntro", Enum.RenderPriority.Camera.Value + 5, function()
		if not wurzel.Parent then
			return
		end
		local t = math.clamp((os.clock() - seit) / dauer, 0, 1)
		-- Kamera vor dem Boss, etwas seitlich und von unten (wirkt mächtiger), langsam näher
		local groesse = math.max(4, wurzel.Size.Y)
		local blick = wurzel.CFrame
		local fokus = wurzel.Position + Vector3.new(0, groesse * 0.4, 0)
		local abstand = groesse * (4.2 - t * 0.8)
		local stelle = (blick * CFrame.new(groesse * 1.2, -groesse * 0.1, -abstand)).Position
		local ziel = CFrame.lookAt(stelle, fokus)
		-- Weich hin (erste 0,6 s) und am Ende weich zurück zur normalen Kamera
		local hin = math.clamp((os.clock() - seit) / 0.6, 0, 1)
		local zurueck = math.clamp((os.clock() - seit - (dauer - 0.5)) / 0.5, 0, 1)
		local cf = start:Lerp(ziel, hin * hin * (3 - 2 * hin))
		if zurueck > 0 then
			cf = cf:Lerp(start, zurueck)
		end
		kamera.CFrame = cf
	end)
	task.wait(dauer)
	RunService:UnbindFromRenderStep("BossIntro")
	kinoBalken(false, 0.5)
	introLaeuft = false
end)

---------------------------------------------------------------------
-- BOSS FINDEN UND LEISTE AKTUALISIEREN
---------------------------------------------------------------------
local function bossInDerNaehe()
	local figur = spieler.Character
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if not wurzel then
		return nil
	end
	local bester, besterAbstand = nil, 140
	for _, m in CollectionService:GetTagged("Monster") do
		if m:GetAttribute("Boss") then
			local h = m:FindFirstChildOfClass("Humanoid")
			local w = m:FindFirstChild("HumanoidRootPart")
			if h and w and h.Health > 0 then
				local abstand = (w.Position - wurzel.Position).Magnitude
				if abstand < besterAbstand then
					bester, besterAbstand = m, abstand
				end
			end
		end
	end
	return bester
end

---------------------------------------------------------------------
-- SIEG: großes Banner, wenn ein Boss stirbt (einmal je Boss)
---------------------------------------------------------------------
local gesehen = setmetatable({}, { __mode = "k" }) -- Bosse, deren Tod schon beobachtet wird
local function bossBeobachten(boss)
	if gesehen[boss] or not boss:GetAttribute("Boss") then
		return
	end
	local humanoid = boss:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	gesehen[boss] = true
	humanoid.Died:Connect(function()
		local figur = spieler.Character
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
		local w = boss:FindFirstChild("HumanoidRootPart")
		if wurzel and w and (w.Position - wurzel.Position).Magnitude < 200 then
			task.delay(0.8, bannerZeigen, "BESIEGT", humanoid.DisplayName, Color3.fromRGB(230, 200, 140), 3)
		end
	end)
end

---------------------------------------------------------------------
-- TIPP beim ersten Bosskampf (einmal pro Spielsitzung)
---------------------------------------------------------------------
local tippGezeigt = false
local function tippZeigen()
	if tippGezeigt then
		return
	end
	tippGezeigt = true
	task.delay(Einstellungen.BossIntro + 0.6, function()
		bannerZeigen("TIPP", "Leertaste: durch rote Flächen rollen = kein Schaden + Konter",
			F.GoldHell, 4)
	end)
end

local aktuellerBoss = nil
local letztePhase = 1
local warWut = false
local blende = UiStil.blende(leiste)
blende.sofortWeg()

local function zeit(sekunden)
	sekunden = math.max(0, math.floor(sekunden))
	return string.format("%d:%02d", sekunden // 60, sekunden % 60)
end

RunService.RenderStepped:Connect(function()
	local boss = if spieler:GetAttribute("ImLevel") then bossInDerNaehe() else nil
	if boss ~= aktuellerBoss then
		aktuellerBoss = boss
		if boss then
			bossBeobachten(boss)
			letztePhase = boss:GetAttribute("Phase") or 1
			warWut = boss:GetAttribute("Wut") == true
			nach.Size = UDim2.fromScale(1, 1)
			blende.zeigen(0.4)
		else
			blende.verstecken(0.6)
		end
	end
	if not boss then
		return
	end
	local humanoid = boss:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local daten = BossDaten.finden(humanoid.DisplayName)
	local jetzt = workspace:GetServerTimeNow()

	name.Text = UiStil.gesperrt(humanoid.DisplayName)
	name.TextColor3 = if daten then daten.Farbe else Color3.fromRGB(255, 150, 70)
	titel.Text = boss:GetAttribute("BossTitel") or ""

	local anteil = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
	fuell.Size = UDim2.fromScale(anteil, 1)
	nach.Size = nach.Size:Lerp(UDim2.fromScale(anteil, 1), 0.04)
	if nach.Size.X.Scale < anteil then
		nach.Size = UDim2.fromScale(anteil, 1)
	end
	zahl.Text = string.format("%d / %d", math.ceil(humanoid.Health), math.floor(humanoid.MaxHealth))
	local unverwundbar = (boss:GetAttribute("Unverwundbar") or 0) > jetzt
	schleier.BackgroundTransparency = if unverwundbar then 0.45 else 1

	local w = boss:GetAttribute("WuchtLeiste") or 0
	wuchtFuell.Size = UDim2.fromScale(math.clamp(w / 100, 0, 1), 1)

	-- Phase
	local phase = boss:GetAttribute("Phase") or 1
	phaseText.Text = string.format('<font color="#b8975a">PHASE</font> <b>%s</b>', ROEMISCH[phase] or tostring(phase))
	if phase > letztePhase then
		letztePhase = phase
		bannerZeigen("PHASE " .. (ROEMISCH[phase] or phase), nil, Color3.fromRGB(255, 120, 60), 1.8)
	end

	-- Zustand in der Mitte (das Wichtigste zuerst)
	local zustand = ""
	if unverwundbar then
		zustand = '<font color="#c8c8dc"><b>UNVERWUNDBAR</b></font>'
	elseif (boss:GetAttribute("Betaeubt") or 0) > jetzt then
		zustand = '<font color="#f0c846"><b>BETÄUBT</b></font>'
	elseif (boss:GetAttribute("Erschoepft") or 0) > jetzt then
		zustand = '<font color="#ffdc78"><b>ERSCHÖPFT – JETZT ZUSCHLAGEN!</b></font>'
	elseif (boss:GetAttribute("Eingefroren") or 0) > jetzt then
		zustand = '<font color="#bff4ff"><b>EINGEFROREN</b></font>'
	end
	zustandText.Text = zustand

	-- Raserei
	local wut = boss:GetAttribute("Wut") == true
	if wut then
		local puls = math.sin(os.clock() * 6) * 0.5 + 0.5
		wutText.Text = string.format('<font color="#%02x2a1e"><b>RASEREI</b></font>', math.floor(200 + puls * 55))
		if not warWut then
			warWut = true
			bannerZeigen("RASEREI", "Der Kampf hat zu lange gedauert!", Color3.fromRGB(230, 40, 30), 2.2)
		end
	else
		local rest = (boss:GetAttribute("WutAb") or jetzt) - jetzt
		local farbe = if rest < 20 then "#e65a3c" else "#a0968c"
		wutText.Text = string.format('<font color="%s">Raserei in %s</font>', farbe, zeit(rest))
	end
end)
