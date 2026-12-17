-- Klassenwahl.client.luau
-- Die KLASSENWAHL: beim ersten Spielen (und in der Stadt über das Menü "Klasse wechseln").
-- Aufbau (wie bei großen Action-RPGs, Grafik ganz eigen):
--   * links groß: DEINE FIGUR auf einem Steinsockel, angestrahlt in der Farbe der Klasse, dreht sich langsam
--   * unten: vier runde MEDAILLONS, eins pro Klasse (anklicken = ansehen, noch nicht wählen)
--   * rechts: alles über die Klasse: Leitspruch, Beschreibung, Attribut-Balken, Grundwerte,
--     Start-Skill, Spielweise und die zwei AUFSTIEGSKLASSEN, die später warten
--   * unten rechts: "Als … beginnen" bestätigt die Wahl
-- Beim Wechsel wird der Passivbaum zurückgesetzt (jede Klasse startet woanders), die Aufstiegsklasse auch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Aufstieg = require(ReplicatedStorage.Aufstieg)
local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Items = require(ReplicatedStorage.Items)
local Skills = require(ReplicatedStorage.Skills)
local UiStil = require(ReplicatedStorage.UiStil)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local F = UiStil.Farben

-- Zusatztexte nur für diesen Bildschirm (Leitspruch, Spielweise, Schwierigkeit 1–3, Zeichen im Medaillon)
local EXTRA = {
	Waechter = { Spruch = "„Ich weiche nicht.“", Spielweise = "Nahkampf, schwere Treffer, viel aushalten", Schwierigkeit = 1, Zeichen = "W" },
	Klingentaenzer = { Spruch = "„Bevor du blinzelst, ist es vorbei.“", Spielweise = "Schnell, kritische Treffer, ausweichen", Schwierigkeit = 3, Zeichen = "K" },
	Runenwirker = { Spruch = "„Jede Rune ist ein Versprechen.“", Spielweise = "Fernkampf, Frost, Schutzschild", Schwierigkeit = 2, Zeichen = "R" },
	Aschenrufer = { Spruch = "„Aus Asche wird Glut.“", Spielweise = "Mittlere Reichweite, Brand, zäh", Schwierigkeit = 2, Zeichen = "A" },
}

local gui = Instance.new("ScreenGui")
gui.Name = "Klassenwahl"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10 -- über allem anderen
gui.Parent = spieler:WaitForChild("PlayerGui")

-- Dunkler Hintergrund über dem ganzen Bildschirm, zu den Rändern hin schwärzer
local schleier = Instance.new("Frame")
schleier.Name = "Klassenwahl"
schleier.Size = UDim2.fromScale(1, 1)
schleier.BackgroundColor3 = Color3.fromRGB(10, 8, 7)
schleier.BackgroundTransparency = 0.05
schleier.Visible = false
schleier:SetAttribute("Fenster", true) -- Maus frei, solange die Auswahl offen ist
schleier.Parent = gui
local schleierVerlauf = Instance.new("UIGradient")
schleierVerlauf.Rotation = 90
schleierVerlauf.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 32, 26)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(20, 16, 13)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 4, 4)),
})
schleierVerlauf.Parent = schleier

-- Alles liegt auf einer 1280 × 720 großen Bühne, die sich an den Bildschirm anpasst
local buehne = Instance.new("Frame")
buehne.AnchorPoint = Vector2.new(0.5, 0.5)
buehne.Position = UDim2.fromScale(0.5, 0.5)
buehne.Size = UDim2.fromOffset(1280, 720)
buehne.BackgroundTransparency = 1
buehne.Parent = schleier
local skala = Instance.new("UIScale")
skala.Parent = buehne
local function anpassen()
	local bild = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	skala.Scale = math.clamp(math.min(bild.X / 1300, bild.Y / 740), 0.5, 1.4)
end
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(anpassen)
end
anpassen()

UiStil.text(buehne, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(800, 50),
	Font = UiStil.Schrift.Titel, TextSize = 44, TextColor3 = F.GoldHell, Text = UiStil.gesperrt("Wähle deine Klasse"),
	TextStrokeTransparency = 0.4,
})
local hinweis = UiStil.text(buehne, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(800, 22),
	TextColor3 = F.TextLeise, TextSize = 14,
})

---------------------------------------------------------------------
-- LINKS: deine Figur auf dem Sockel (ViewportFrame = kleine 3D-Bühne im Bild)
---------------------------------------------------------------------
local bild = Instance.new("ViewportFrame")
bild.Name = "Figur"
bild.Position = UDim2.fromOffset(40, 96)
bild.Size = UDim2.fromOffset(560, 470)
bild.BackgroundTransparency = 1
bild.Ambient = Color3.fromRGB(90, 80, 70)
bild.LightColor = Color3.fromRGB(255, 230, 200)
bild.LightDirection = Vector3.new(-0.4, -1, -0.6)
bild.Parent = buehne
local welt = Instance.new("WorldModel")
welt.Parent = bild
local kamera = Instance.new("Camera")
kamera.FieldOfView = 32
kamera.Parent = bild
bild.CurrentCamera = kamera

-- Lichtkegel hinter der Figur (ein Verlauf in der Klassenfarbe)
local schein = Instance.new("Frame")
schein.AnchorPoint = Vector2.new(0.5, 0.5)
schein.Position = UDim2.fromOffset(320, 330)
schein.Size = UDim2.fromOffset(420, 520)
schein.BackgroundColor3 = Color3.fromRGB(200, 160, 90)
schein.BorderSizePixel = 0
schein.ZIndex = 0
schein.Parent = buehne
UiStil.ecken(schein, 210)
local scheinVerlauf = Instance.new("UIGradient")
scheinVerlauf.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.78), NumberSequenceKeypoint.new(1, 1),
})
scheinVerlauf.Parent = schein

-- Sockel und Figur bauen. Die Figur ist eine Kopie deines Avatars (ohne Skripte).
local sockel, figurKopie, wurzelKopie
local function sockelBauen()
	sockel = Instance.new("Part")
	sockel.Anchored = true
	sockel.Shape = Enum.PartType.Cylinder
	sockel.Size = Vector3.new(1, 7, 7)
	sockel.CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(90))
	sockel.Color = Color3.fromRGB(70, 64, 58)
	sockel.Material = Enum.Material.Slate
	sockel.Parent = welt
	local ring = sockel:Clone()
	ring.Size = Vector3.new(0.2, 7.6, 7.6)
	ring.CFrame = CFrame.new(0, -0.55, 0) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = Color3.fromRGB(184, 151, 90)
	ring.Material = Enum.Material.Metal
	ring.Name = "Ring"
	ring.Parent = welt
end
sockelBauen()

local function figurBauen()
	if figurKopie then
		figurKopie:Destroy()
		figurKopie = nil
	end
	local figur = spieler.Character
	if figur then
		local vorher = figur.Archivable
		figur.Archivable = true
		local ok, kopie = pcall(function()
			return figur:Clone()
		end)
		figur.Archivable = vorher
		if ok and kopie then
			for _, d in kopie:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ForceField") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			local wurzel = kopie:FindFirstChild("HumanoidRootPart")
			local hum = kopie:FindFirstChildOfClass("Humanoid")
			if wurzel and hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				kopie.PrimaryPart = wurzel
				kopie:PivotTo(CFrame.new(0, hum.HipHeight + wurzel.Size.Y / 2, 0))
				kopie.Parent = welt
				figurKopie, wurzelKopie = kopie, wurzel
				return
			end
			kopie:Destroy()
		end
	end
	-- Rückfall (Figur noch nicht geladen): eine schlichte Gestalt aus Teilen
	local m = Instance.new("Model")
	local function teil(groesse, pos, farbe)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = groesse
		p.CFrame = CFrame.new(pos)
		p.Color = farbe
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = m
		return p
	end
	local rumpf = teil(Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), Color3.fromRGB(60, 55, 50))
	teil(Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0), Color3.fromRGB(200, 170, 140))
	teil(Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), Color3.fromRGB(60, 55, 50))
	teil(Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), Color3.fromRGB(60, 55, 50))
	teil(Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), Color3.fromRGB(45, 40, 36))
	teil(Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), Color3.fromRGB(45, 40, 36))
	m.PrimaryPart = rumpf
	m.Parent = welt
	figurKopie, wurzelKopie = m, rumpf
end

-- Leuchtende Aura in der Klassenfarbe um die Figur
local aura = Instance.new("Highlight")
aura.FillTransparency = 0.88
aura.OutlineTransparency = 0.35
aura.DepthMode = Enum.HighlightDepthMode.Occluded

-- Kamera kreist langsam um die Figur
local drehung = 0
local drehVerbindung
local function drehenStarten()
	if drehVerbindung then
		return
	end
	drehVerbindung = RunService.RenderStepped:Connect(function(dt)
		drehung += dt * 0.35
		local mitte = Vector3.new(0, 2.6, 0)
		local w = math.rad(200) + math.sin(drehung) * 0.6
		kamera.CFrame = CFrame.lookAt(mitte + Vector3.new(math.sin(w) * 13, 1.5, math.cos(w) * 13), mitte)
	end)
end
local function drehenStoppen()
	if drehVerbindung then
		drehVerbindung:Disconnect()
		drehVerbindung = nil
	end
end

---------------------------------------------------------------------
-- RECHTS: Angaben zur Klasse
---------------------------------------------------------------------
local tafel = Instance.new("Frame")
tafel.Position = UDim2.fromOffset(640, 96)
tafel.Size = UDim2.fromOffset(600, 470)
tafel.BackgroundColor3 = F.Hintergrund
tafel.BackgroundTransparency = 0.08
tafel.Parent = buehne
UiStil.ecken(tafel, 6)
UiStil.verzieren(tafel)
local tafelRand = UiStil.rahmen(tafel, F.Bronze, 2)
local tafelSchein = Instance.new("Frame")
tafelSchein.Size = UDim2.new(1, 0, 0, 130)
tafelSchein.BorderSizePixel = 0
tafelSchein.Parent = tafel
UiStil.ecken(tafelSchein, 6)
local tafelVerlauf = Instance.new("UIGradient")
tafelVerlauf.Rotation = 90
tafelVerlauf.Transparency = NumberSequence.new(0.78, 1)
tafelVerlauf.Parent = tafelSchein

local nameText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(24, 14), Size = UDim2.new(1, -48, 0, 44), Font = UiStil.Schrift.Titel, TextSize = 40,
	TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5,
})
local spruchText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(26, 58), Size = UDim2.new(1, -52, 0, 20), Font = UiStil.Schrift.Schild, TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.GoldHell,
})
local beschreibungText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(26, 84), Size = UDim2.new(1, -52, 0, 40), TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})
UiStil.trenner(tafel, 130, 0.9)

-- Attribut-Balken
local balken = {}
for i, name in { "Kraft", "Gewandtheit", "Geist" } do
	local y = 142 + (i - 1) * 24
	UiStil.text(tafel, {
		Position = UDim2.fromOffset(26, y), Size = UDim2.fromOffset(110, 18), TextSize = 13, Font = UiStil.Schrift.Schild,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Skills.AttributFarben[name], Text = UiStil.gross(name),
	})
	local hinten = Instance.new("Frame")
	hinten.Position = UDim2.fromOffset(140, y + 3)
	hinten.Size = UDim2.fromOffset(200, 12)
	hinten.BackgroundColor3 = F.EisenDunkel
	hinten.Parent = tafel
	UiStil.ecken(hinten, 3)
	UiStil.rahmen(hinten, F.BronzeDunkel, 1)
	local voll = Instance.new("Frame")
	voll.Size = UDim2.fromScale(0, 1)
	voll.BackgroundColor3 = Skills.AttributFarben[name]
	voll.BorderSizePixel = 0
	voll.Parent = hinten
	UiStil.ecken(voll, 3)
	local zahl = UiStil.text(tafel, {
		Position = UDim2.fromOffset(348, y), Size = UDim2.fromOffset(30, 18), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	})
	balken[name] = { voll = voll, zahl = zahl }
end
-- Schwierigkeit und Spielweise
local schwerText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(400, 142), Size = UDim2.fromOffset(180, 20), TextSize = 13, RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left, Font = UiStil.Schrift.Schild,
})
local spielweiseText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(400, 164), Size = UDim2.fromOffset(180, 40), TextSize = 12, TextColor3 = F.TextLeise,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})

-- Grundwerte (links) und Start-Skill (rechts)
UiStil.text(tafel, {
	Position = UDim2.fromOffset(26, 222), Size = UDim2.fromOffset(260, 18), TextSize = 13, Font = UiStil.Schrift.Schild,
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Gold, Text = "GRUNDWERTE",
})
local werteText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(26, 242), Size = UDim2.fromOffset(260, 80), TextSize = 13, TextColor3 = F.Blau,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})
UiStil.text(tafel, {
	Position = UDim2.fromOffset(300, 222), Size = UDim2.fromOffset(280, 18), TextSize = 13, Font = UiStil.Schrift.Schild,
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Gold, Text = "START-SKILL",
})
local skillName = UiStil.text(tafel, {
	Position = UDim2.fromOffset(300, 242), Size = UDim2.fromOffset(280, 20), TextSize = 16, Font = UiStil.Schrift.Schild,
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.GoldHell,
})
local skillText = UiStil.text(tafel, {
	Position = UDim2.fromOffset(300, 264), Size = UDim2.fromOffset(280, 60), TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
})
UiStil.trenner(tafel, 330, 0.9)

-- Die zwei Aufstiegsklassen
UiStil.text(tafel, {
	Position = UDim2.fromOffset(26, 340), Size = UDim2.fromOffset(500, 18), TextSize = 13, Font = UiStil.Schrift.Schild,
	TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = F.Gold, Text = "SPÄTERE AUFSTIEGSKLASSEN (nach der Prüfung der Ahnen)",
})
local aufstiegKarten = {}
for i = 1, 2 do
	local k = Instance.new("Frame")
	k.Position = UDim2.fromOffset(26 + (i - 1) * 280, 364)
	k.Size = UDim2.fromOffset(268, 90)
	k.BackgroundColor3 = F.Feld
	k.Parent = tafel
	UiStil.ecken(k, 5)
	local rand = UiStil.rahmen(k, F.BronzeDunkel, 1)
	local raute = UiStil.raute(k, 12, F.Gold, UDim2.fromOffset(16, 18))
	local name = UiStil.text(k, {
		Position = UDim2.fromOffset(30, 6), Size = UDim2.new(1, -40, 0, 24), Font = UiStil.Schrift.Titel, TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local text = UiStil.text(k, {
		Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 50), TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	})
	aufstiegKarten[i] = { rand = rand, raute = raute, name = name, text = text }
end

---------------------------------------------------------------------
-- UNTEN: Medaillons der Klassen und Knöpfe
---------------------------------------------------------------------
local medaillons = {}
local gewaehlt = Einstellungen.Klassen[1]

local reihe = Instance.new("Frame")
reihe.Position = UDim2.fromOffset(40, 580)
reihe.Size = UDim2.fromOffset(560, 120)
reihe.BackgroundTransparency = 1
reihe.Parent = buehne

local zeigeKlasse -- unten festgelegt
for i, klasse in Einstellungen.Klassen do
	local x = 70 + (i - 1) * 140
	local knopf = Instance.new("TextButton")
	knopf.Text = ""
	knopf.AutoButtonColor = false
	knopf.AnchorPoint = Vector2.new(0.5, 0)
	knopf.Position = UDim2.fromOffset(x, 0)
	knopf.Size = UDim2.fromOffset(84, 84)
	knopf.BackgroundColor3 = klasse.Farbe:Lerp(Color3.new(0, 0, 0), 0.65)
	knopf.Parent = reihe
	UiStil.ecken(knopf, 42)
	local rand = UiStil.rahmen(knopf, F.Bronze, 3)
	local innen = Instance.new("Frame")
	innen.AnchorPoint = Vector2.new(0.5, 0.5)
	innen.Position = UDim2.fromScale(0.5, 0.5)
	innen.Size = UDim2.fromOffset(62, 62)
	innen.BackgroundColor3 = klasse.Farbe:Lerp(Color3.new(0, 0, 0), 0.25)
	innen.Active = false
	innen.Parent = knopf
	UiStil.ecken(innen, 31)
	local innenVerlauf = Instance.new("UIGradient")
	innenVerlauf.Rotation = 90
	innenVerlauf.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(110, 110, 110))
	innenVerlauf.Parent = innen
	UiStil.text(innen, {
		Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Titel, TextSize = 34, TextColor3 = Color3.fromRGB(255, 245, 225),
		TextStrokeTransparency = 0.3, Text = (EXTRA[klasse.Id] or {}).Zeichen or string.sub(klasse.Name, 1, 1),
	})
	local name = UiStil.text(reihe, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, 90), Size = UDim2.fromOffset(130, 22),
		Font = UiStil.Schrift.Schild, TextSize = 16, TextColor3 = F.Pergament, Text = klasse.Name,
	})
	knopf.MouseEnter:Connect(function()
		if gewaehlt ~= klasse then
			rand.Color = F.GoldHell
		end
	end)
	knopf.MouseLeave:Connect(function()
		if gewaehlt ~= klasse then
			rand.Color = F.Bronze
		end
	end)
	knopf.Activated:Connect(function()
		UiStil.klang("Klick")
		zeigeKlasse(klasse)
	end)
	medaillons[klasse.Id] = { knopf = knopf, rand = rand, name = name }
end

local bestaetigen = UiStil.knopf(buehne, "Beginnen", function()
	Remotes.KlasseWaehlen:FireServer(gewaehlt.Id)
	schleier.Visible = false
end, {
	Position = UDim2.fromOffset(640, 590), Size = UDim2.fromOffset(380, 56),
	Font = UiStil.Schrift.Titel, TextSize = 26,
})
local schliessen = UiStil.knopf(buehne, "Abbrechen", function()
	schleier.Visible = false
end, {
	Position = UDim2.fromOffset(1040, 590), Size = UDim2.fromOffset(200, 56), BackgroundColor3 = F.KnopfRot, TextSize = 18,
})

---------------------------------------------------------------------
-- EINE KLASSE ANZEIGEN
---------------------------------------------------------------------
function zeigeKlasse(klasse)
	gewaehlt = klasse
	local extra = EXTRA[klasse.Id] or {}
	for id, m in medaillons do
		local an = id == klasse.Id
		m.rand.Color = if an then F.GoldHell else F.Bronze
		m.rand.Thickness = if an then 4 else 3
		m.name.TextColor3 = if an then klasse.Farbe else F.Pergament
		TweenService:Create(m.knopf, TweenInfo.new(0.15), { Size = if an then UDim2.fromOffset(94, 94) else UDim2.fromOffset(84, 84) }):Play()
	end
	nameText.Text = klasse.Name
	nameText.TextColor3 = klasse.Farbe
	spruchText.Text = extra.Spruch or ""
	beschreibungText.Text = klasse.Beschreibung
	tafelRand.Color = klasse.Farbe:Lerp(F.Bronze, 0.45)
	tafelSchein.BackgroundColor3 = klasse.Farbe
	schein.BackgroundColor3 = klasse.Farbe

	for name, b in balken do
		local wert = klasse.Attribute[name] or 0
		b.zahl.Text = tostring(wert)
		TweenService:Create(b.voll, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(math.clamp(wert / 25, 0, 1), 1) }):Play()
	end
	local sterne = string.rep("◆", extra.Schwierigkeit or 1) .. string.rep("◇", 3 - (extra.Schwierigkeit or 1))
	schwerText.Text = 'SCHWIERIGKEIT  <font color="#e6c88c">' .. sterne .. "</font>"
	spielweiseText.Text = extra.Spielweise or ""

	local zeilen = {}
	for art, wert in klasse.Werte do
		table.insert(zeilen, Items.modText({ A = art, W = wert }))
	end
	table.sort(zeilen)
	werteText.Text = table.concat(zeilen, "\n")
	local skill = Skills.Liste[klasse.StartSkill]
	skillName.Text = if skill then skill.Name else "?"
	skillText.Text = if skill then (skill.Beschreibung or "") else ""

	for i, a in Aufstieg.fuerKlasse(klasse.Id) do
		local k = aufstiegKarten[i]
		if k then
			k.name.Text = a.Name
			k.name.TextColor3 = a.Farbe
			k.text.Text = a.Kurz
			k.raute.BackgroundColor3 = a.Farbe
			k.rand.Color = a.Farbe:Lerp(Color3.new(0, 0, 0), 0.5)
		end
	end

	bestaetigen.Text = if spieler:GetAttribute("Klasse") == klasse.Id then "Deine Klasse" else "Als " .. klasse.Name .. " beginnen"
	bestaetigen.BackgroundColor3 = klasse.Farbe:Lerp(Color3.new(0, 0, 0), 0.5)
	UiStil.rahmen(bestaetigen, klasse.Farbe:Lerp(F.GoldHell, 0.4), 2)

	aura.FillColor = klasse.Farbe
	aura.OutlineColor = klasse.Farbe:Lerp(Color3.new(1, 1, 1), 0.3)
	bild.LightColor = Color3.new(1, 1, 1):Lerp(klasse.Farbe, 0.35)
end

---------------------------------------------------------------------
-- ÖFFNEN UND SCHLIESSEN
---------------------------------------------------------------------
local function zeigen()
	if spieler:GetAttribute("ImLevel") then
		return
	end
	local meine = spieler:GetAttribute("Klasse") or ""
	local hatKlasse = meine ~= ""
	hinweis.Text = if hatKlasse
		then "Achtung: Beim Wechsel werden Passivbaum und Aufstiegsklasse zurückgesetzt (kostenlos neu verteilen)."
		else "Klicke auf ein Medaillon, um eine Klasse anzusehen. Jede hat eigene Stärken, einen Start-Skill und zwei Aufstiegsklassen."
	schliessen.Visible = hatKlasse
	schleier:SetAttribute("NichtSchliessen", not hatKlasse) -- ohne Klasse kann Esc nicht schließen
	figurBauen()
	aura.Adornee = figurKopie
	aura.Parent = figurKopie
	local start = Einstellungen.Klassen[1]
	for _, k in Einstellungen.Klassen do
		if k.Id == meine then
			start = k
		end
	end
	zeigeKlasse(start)
	schleier.Visible = true
	drehenStarten()
end

schleier:GetPropertyChangedSignal("Visible"):Connect(function()
	if not schleier.Visible then
		drehenStoppen()
	end
end)

UiStil.menueKnopf(spieler, "Klasse wechseln", 4, zeigen, true) -- nur in der Lobby

-- Neuer Spieler ohne Klasse: Auswahl sofort zeigen, sobald der Spielstand geladen ist
local function pruefen()
	if spieler:GetAttribute("DatenGeladen") and (spieler:GetAttribute("Klasse") or "") == "" then
		-- kurz warten, damit die Figur da ist (sie erscheint auf dem Sockel)
		if not spieler.Character then
			spieler.CharacterAdded:Wait()
		end
		task.wait(0.5)
		zeigen()
	end
end
spieler:GetAttributeChangedSignal("DatenGeladen"):Connect(pruefen)
task.spawn(pruefen)
