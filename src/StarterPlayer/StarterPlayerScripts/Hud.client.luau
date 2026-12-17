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
		verlauf.Transparency = NumberSequence.new(if rot then 0.5 else 0.62, 1) -- sanfte Ränder, Mitte bleibt hell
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
-- Eine verzierte Tafel oben rechts mit Gebietsname und Stufe. Darunter in klein die Tastenhilfe.
local tafel = Instance.new("Frame")
tafel.Name = "Gebietstafel"
tafel.AnchorPoint = Vector2.new(1, 0)
tafel.Position = UDim2.new(1, -22, 0, 64) -- unter der Roblox-Leiste oben
tafel.Size = UDim2.fromOffset(290, 62)
tafel.BackgroundColor3 = F.Eisen
tafel.BackgroundTransparency = 0.12
tafel.Parent = gui
UiStil.ecken(tafel, 5)
UiStil.verzieren(tafel)
UiStil.hudSkala(tafel)
local gebietName = UiStil.text(tafel, {
	Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 28),
	Font = UiStil.Schrift.Titel, TextSize = 24, TextColor3 = F.GoldHell,
	TextStrokeTransparency = 0.5,
})
UiStil.trenner(tafel, 36, 0.75)
local gebietInfo = UiStil.text(tafel, {
	Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 16),
	Font = UiStil.Schrift.Schild, TextSize = 14, TextColor3 = F.TextLeise,
})
local tastenHilfe = UiStil.text(tafel, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, 8), Size = UDim2.fromOffset(420, 16),
	TextSize = 11, TextColor3 = Color3.fromRGB(130, 120, 108), TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.5,
	Text = "Leertaste Rolle · 1/2 Tränke · T Stadtportal · Alt Beute-Namen · L Gruppe & Handel",
})

-- TITELKARTE: Beim Betreten eines Gebiets erscheint sein Name groß in der Bildmitte
-- (mit Zierlinien), bleibt kurz stehen und verblasst wieder. Wie ein Kapitelanfang.
local TweenService = game:GetService("TweenService")
local titelKarte = Instance.new("Frame")
titelKarte.Name = "Titelkarte"
titelKarte.AnchorPoint = Vector2.new(0.5, 0.5)
titelKarte.Position = UDim2.fromScale(0.5, 0.3)
titelKarte.Size = UDim2.fromOffset(700, 120)
titelKarte.BackgroundTransparency = 1
titelKarte.Parent = gui
local titelText = UiStil.text(titelKarte, {
	Size = UDim2.new(1, 0, 0, 64), Font = Enum.Font.Fantasy, TextSize = 56, TextColor3 = F.Titel,
	TextStrokeTransparency = 0.4, TextStrokeColor3 = Color3.fromRGB(20, 10, 5),
})
local titelUnter = UiStil.text(titelKarte, {
	Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.Garamond, TextSize = 22,
	TextColor3 = F.Text, TextStrokeTransparency = 0.5,
})
UiStil.trenner(titelKarte, 68, 0.8)
-- große Zier-Rauten links und rechts vom Titel
for _, x in { 0.08, 0.92 } do
	UiStil.raute(titelKarte, 12, F.Gold, UDim2.new(x, 0, 0, 34))
end
local titelSkala = Instance.new("UIScale")
titelSkala.Parent = titelKarte
-- Blende für weiches Ein- und Ausblenden (anfangs unsichtbar, siehe UiStil.blende)
local titelBlende = UiStil.blende(titelKarte)
titelBlende.sofortWeg()
local titelNummer = 0

local function titelZeigen(name, unterzeile)
	titelNummer += 1
	local meine = titelNummer
	titelText.Text = name
	titelUnter.Text = unterzeile
	titelBlende.sofortWeg()
	titelSkala.Scale = 1.08
	titelBlende.zeigen(0.9)
	TweenService:Create(titelSkala, TweenInfo.new(3.5, Enum.EasingStyle.Sine), { Scale = 1 }):Play()
	task.delay(3, function()
		if meine == titelNummer then
			titelBlende.verstecken(1.4)
		end
	end)
end

local letztesGebiet = -1
local function gebietAktualisieren()
	local n = spieler:GetAttribute("Gebiet") or 0
	local level = Einstellungen.Level[n]
	-- In einer Karte des Endspiels (Endspiel.server.luau) gelten Name und Stufe der Karte
	local karte = spieler:GetAttribute("KarteName")
	if karte and level then
		level = { Name = karte, Stufe = 4 + (spieler:GetAttribute("KarteStufe") or 1) }
		n = 100 + (spieler:GetAttribute("AtlasKnoten") or 0)
	end
	-- In der Prüfung der Ahnen (Pruefung.server.luau) gilt der Name der Prüfung
	local pruefung = spieler:GetAttribute("PruefungName")
	if pruefung and level then
		level = { Name = pruefung .. " der Ahnen", Stufe = level.Stufe }
		n = 200
	end
	if spieler:GetAttribute("ImLevel") and level then
		gebietName.Text = level.Name
		local cp = spieler:GetAttribute("Checkpoint") or 0
		gebietInfo.Text = "GEBIETSSTUFE " .. level.Stufe .. (if cp > 0 then "   ·   KONTROLLPUNKT " .. cp else "")
		tastenHilfe.Visible = true
	else
		gebietName.Text = Einstellungen.SpielName or "Lobby"
		gebietInfo.Text = "STADT  ·  SICHER"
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
				titelZeigen("Die Goldene Halle", "Sicherer Hafen der Aschenwacht")
			end
		end
		letztesGebiet = jetzt
	end
end
for _, a in { "Gebiet", "ImLevel", "Checkpoint", "KarteName", "PruefungName" } do
	spieler:GetAttributeChangedSignal(a):Connect(gebietAktualisieren)
end
gebietAktualisieren()

---------------------------------------------------------------------
-- WIRKUNGEN (oben links)
---------------------------------------------------------------------
local wirkungen = Instance.new("Frame")
wirkungen.Position = UDim2.fromOffset(22, 64)
wirkungen.Size = UDim2.fromOffset(400, 58)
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
	{ Attribut = "KonterBis", Name = "Konter", Farbe = Color3.fromRGB(150, 230, 150), Gut = true },
	{ Attribut = "RauschBis", Name = "Rausch", Farbe = Color3.fromRGB(230, 90, 70), Gut = true }, -- Aufstiegsklassen
	{ Attribut = "ZeitumkehrBereit", Name = "Zeitumkehr", Farbe = Color3.fromRGB(240, 215, 130) }, -- wartet, bis sie wieder bereit ist
	{ Attribut = "UnterkuehltBis", Name = "Unterkühlt", Farbe = Color3.fromRGB(127, 227, 240) },
	{ Attribut = "BrenntBis", Name = "Brennt", Farbe = Color3.fromRGB(255, 120, 30) },
}
UiStil.hudSkala(wirkungen)
-- Jede Wirkung ist ein kleines beschlagenes Kästchen: großer Anfangsbuchstabe, darunter
-- der Name, ganz unten die Restzeit. Ein Schleier wandert von oben nach unten, je mehr
-- von der Wirkung schon abgelaufen ist. Gute Wirkungen = Goldrand, schlechte = Rotrand.
for i, w in WIRKUNGEN do
	local feld = Instance.new("Frame")
	feld.Size = UDim2.fromOffset(48, 58)
	feld.BackgroundColor3 = Color3.fromRGB(12, 10, 9)
	feld.BackgroundTransparency = 0.1
	feld.LayoutOrder = i
	feld.Visible = false
	feld.Parent = wirkungen
	UiStil.ecken(feld, 4)
	UiStil.rahmen(feld, if w.Gut then F.Gold else Color3.fromRGB(170, 40, 40), 1)
	local stein = Instance.new("Frame")
	stein.AnchorPoint = Vector2.new(0.5, 0)
	stein.Position = UDim2.new(0.5, 0, 0, 4)
	stein.Size = UDim2.fromOffset(34, 26)
	stein.BackgroundColor3 = w.Farbe
	stein.BackgroundTransparency = 0.55
	stein.BorderSizePixel = 0
	stein.Parent = feld
	UiStil.ecken(stein, 3)
	UiStil.text(stein, {
		Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Titel, TextSize = 22,
		TextColor3 = w.Farbe:Lerp(Color3.new(1, 1, 1), 0.5), TextStrokeTransparency = 0.3,
		Text = string.sub(w.Name, 1, 1),
	})
	UiStil.text(feld, {
		Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 31), Font = UiStil.Schrift.Schild,
		TextSize = 10, TextColor3 = w.Farbe, Text = w.Name,
	})
	w.zeit = UiStil.text(feld, {
		Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 43), TextSize = 10, TextColor3 = F.Text,
	})
	w.schleier = Instance.new("Frame")
	w.schleier.Size = UDim2.fromScale(1, 0)
	w.schleier.BackgroundColor3 = Color3.new(0, 0, 0)
	w.schleier.BackgroundTransparency = 0.45
	w.schleier.BorderSizePixel = 0
	w.schleier.ZIndex = 3
	w.schleier.Parent = feld
	w.feld = feld
	w.dauer = 1
end

---------------------------------------------------------------------
-- ZIELANZEIGE (oben Mitte)
---------------------------------------------------------------------
-- Aufbau: eine schwarze Namensplatte, darunter der Lebensbalken in einer Bronzefassung
-- mit Rauten an beiden Enden, darunter die dünne Wucht-Leiste und die Zustände.
local ziel = Instance.new("Frame")
ziel.AnchorPoint = Vector2.new(0.5, 0)
ziel.Position = UDim2.new(0.5, 0, 0, 60)
ziel.Size = UDim2.fromOffset(420, 80)
ziel.BackgroundTransparency = 1
ziel.Visible = false
ziel.Parent = gui
UiStil.hudSkala(ziel)

local namensPlatte = Instance.new("Frame")
namensPlatte.AnchorPoint = Vector2.new(0.5, 0)
namensPlatte.Position = UDim2.fromScale(0.5, 0)
namensPlatte.Size = UDim2.fromOffset(0, 24)
namensPlatte.AutomaticSize = Enum.AutomaticSize.X
namensPlatte.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
namensPlatte.BackgroundTransparency = 0.15
namensPlatte.Parent = ziel
UiStil.rahmen(namensPlatte, Color3.fromRGB(120, 110, 95), 1)
local namensPolster = Instance.new("UIPadding")
namensPolster.PaddingLeft = UDim.new(0, 12)
namensPolster.PaddingRight = UDim.new(0, 12)
namensPolster.Parent = namensPlatte
local zielName = UiStil.text(namensPlatte, {
	Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextWrapped = false,
	Font = UiStil.Schrift.Schild, TextSize = 19, TextStrokeTransparency = 0.4,
})
local balken = Instance.new("Frame")
balken.AnchorPoint = Vector2.new(0.5, 0)
balken.Position = UDim2.new(0.5, 0, 0, 30)
balken.Size = UDim2.new(1, 0, 0, 14)
balken.BackgroundColor3 = Color3.fromRGB(12, 8, 8)
balken.Parent = ziel
UiStil.zierrahmen(balken, { ecken = false, radius = 2 })
balken.Innenlinie:Destroy() -- die feine Innenlinie ist für einen so dünnen Balken zu viel
-- Rauten an den Enden des Balkens
for _, x in { 0, 1 } do
	local r = UiStil.raute(balken, 14, F.Gold, UDim2.fromScale(x, 0.5))
	r.ZIndex = 6
	local kern = UiStil.raute(r, 5, Color3.fromRGB(150, 25, 25))
	kern.Rotation = 0
	kern.ZIndex = 7
end
local balkenNach = Instance.new("Frame") -- heller Rest, der langsam nachzieht (zeigt den Schaden)
balkenNach.Size = UDim2.fromScale(1, 1)
balkenNach.BackgroundColor3 = Color3.fromRGB(230, 200, 140)
balkenNach.BorderSizePixel = 0
balkenNach.Parent = balken
local balkenFuell = Instance.new("Frame")
balkenFuell.Size = UDim2.fromScale(1, 1)
balkenFuell.BackgroundColor3 = Color3.fromRGB(165, 22, 22)
balkenFuell.BorderSizePixel = 0
balkenFuell.Parent = balken
local balkenGlanz = Instance.new("UIGradient")
balkenGlanz.Rotation = 90
balkenGlanz.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 190)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 90, 90)),
})
balkenGlanz.Parent = balkenFuell
local balkenText = UiStil.text(balken, {
	Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Fett, TextSize = 11, TextStrokeTransparency = 0.3, ZIndex = 3,
})
-- Wucht-Leiste (gelb, dünn): voll = betäubt
local wucht = Instance.new("Frame")
wucht.AnchorPoint = Vector2.new(0.5, 0)
wucht.Position = UDim2.new(0.5, 0, 0, 50)
wucht.Size = UDim2.new(0.8, 0, 0, 4)
wucht.BackgroundColor3 = Color3.fromRGB(12, 10, 8)
wucht.BorderSizePixel = 0
wucht.Parent = ziel
UiStil.rahmen(wucht, F.BronzeDunkel, 1)
local wuchtFuell = Instance.new("Frame")
wuchtFuell.Size = UDim2.fromScale(0, 1)
wuchtFuell.BackgroundColor3 = Color3.fromRGB(240, 200, 70)
wuchtFuell.BorderSizePixel = 0
wuchtFuell.Parent = wucht
local zielInfo = UiStil.text(ziel, {
	Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 18), RichText = true,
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
	zielName.Text = UiStil.gross(humanoid.DisplayName) .. (if istBoss then "   ·   PHASE " .. (monster:GetAttribute("Phase") or 1) else "")
	ziel.Size = UDim2.fromOffset(if istBoss then 640 else 420, 80)
	balken.Size = UDim2.new(1, 0, 0, if istBoss then 20 else 14)
	zielName.TextSize = if istBoss then 22 else 19
	wucht.Position = UDim2.new(0.5, 0, 0, if istBoss then 56 else 50)
	zielInfo.Position = UDim2.fromOffset(0, if istBoss then 64 else 58)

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
			-- Wie lang war die Wirkung insgesamt? Wir merken uns die größte Restzeit seit dem Start.
			if not w.aktiv or rest > w.dauer then
				w.dauer = math.max(rest, 0.1)
			end
			w.aktiv = true
			w.zeit.Text = string.format(if rest < 10 then "%.1f s" else "%d s", rest)
			w.schleier.Size = UDim2.fromScale(1, math.clamp(1 - rest / w.dauer, 0, 1))
		else
			w.aktiv = false
		end
	end

	-- Zielanzeige / Boss-Balken
	if imLevel then
		local boss = bossInDerNaehe()
		if boss then
			-- Bosse haben ihre eigene große Leiste oben (Bosskampf.client.luau)
			ziel.Visible = false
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
