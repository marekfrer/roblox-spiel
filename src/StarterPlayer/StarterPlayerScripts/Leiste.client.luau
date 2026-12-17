-- Leiste.client.luau
-- Die Skill-Leiste unten rechts (links neben der Manakugel, auf einem verzierten Brett,
-- in zwei Reihen: oben Q / E / R, unten Maustasten und F) und alle Kampf-Tasten.
-- Nur in den Gebieten aktiv, in der Lobby wird nicht gekämpft.
--
--   Linke Maustaste  = Skill auf Platz 1 (gedrückt halten = immer wieder)
--   Rechte Maustaste = Skill auf Platz 2 (gedrückt halten = immer wieder)
--   Q / E / R / F    = Skills auf den Plätzen 3 bis 6
--   Leertaste        = Ausweichrolle (durch Gegner hindurch)
--   1 / 2            = Lebenstrank / Manatrank
--   T                = Stadtportal (zurück in die Lobby)
--   X                = Waffen-Set wechseln (steht in Inventar.client.luau)
--
-- Welcher Skill auf welchem Platz liegt, stellt man im Fertigkeiten-Fenster (Taste G) ein.
-- Den Schaden macht immer der Server. Hier passieren nur Anzeige, Animation und Bewegung,
-- damit sich alles sofort anfühlt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Skills = require(ReplicatedStorage.Skills)
local Inventar = require(ReplicatedStorage.Inventar)
local UiStil = require(ReplicatedStorage.UiStil)
local Animationen = require(script.Parent:WaitForChild("Animationen"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local spieler = Players.LocalPlayer
local kamera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "Leiste"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = spieler:WaitForChild("PlayerGui")

---------------------------------------------------------------------
-- AUSSEHEN DER LEISTE
-- Die Plätze liegen in der Gruppe "Rechts" der Kugel-Anzeige (Kugeln.client.luau),
-- direkt links neben der Manakugel. So schrumpfen sie auf kleinen Bildschirmen mit.
-- Jeder Platz ist eine vertiefte Fassung mit Bronzerand; die Taste steht auf einer
-- kleinen Plakette unten, die Manakosten oben rechts.
---------------------------------------------------------------------
local F = UiStil.Farben
local FELD = 54
local ABSTAND = 10
local REIHEN_ABSTAND = 22 -- Platz für die Tasten-Plaketten zwischen den Reihen
local SPALTEN = 3
local rechteGruppe = spieler.PlayerGui:WaitForChild("Kugeln"):WaitForChild("Rechts")
-- Die Kugel-Anzeige sagt, wo die Manakugel endet (Attribut "KugelRand")
local kugelRand = rechteGruppe:GetAttribute("KugelRand") or 210

-- Zwei Reihen mit je 3 Plätzen. Oben Q, E, R und unten die Maustasten und F.
-- REIHENFOLGE[platz] = Stelle im Raster (1–3 obere Reihe, 4–6 untere Reihe)
local REIHENFOLGE = { 4, 5, 1, 2, 3, 6 }
local REIHEN = math.ceil(Skills.PlaetzeLeiste / SPALTEN)

-- Ein dunkles Metallbrett hinter allen Plätzen
local brett = Instance.new("Frame")
brett.Name = "Skillbrett"
brett.AnchorPoint = Vector2.new(1, 1)
brett.Position = UDim2.new(1, -kugelRand, 1, -16)
brett.Size = UDim2.fromOffset(SPALTEN * FELD + (SPALTEN - 1) * ABSTAND + 26, REIHEN * FELD + (REIHEN - 1) * REIHEN_ABSTAND + 34)
brett.BackgroundColor3 = F.Eisen
brett.BackgroundTransparency = 0.08
brett.Parent = rechteGruppe
UiStil.ecken(brett, 5)
UiStil.zierrahmen(brett, { beschlag = 20 })

local leiste = Instance.new("Frame")
leiste.Name = "Skills"
leiste.AnchorPoint = Vector2.new(0.5, 0)
leiste.Position = UDim2.new(0.5, 0, 0, 10)
leiste.Size = UDim2.fromOffset(SPALTEN * FELD + (SPALTEN - 1) * ABSTAND, REIHEN * FELD + (REIHEN - 1) * REIHEN_ABSTAND)
leiste.BackgroundTransparency = 1
leiste.Parent = brett
local anordnung = Instance.new("UIGridLayout")
anordnung.CellSize = UDim2.fromOffset(FELD, FELD)
anordnung.CellPadding = UDim2.fromOffset(ABSTAND, REIHEN_ABSTAND)
anordnung.FillDirectionMaxCells = SPALTEN
anordnung.SortOrder = Enum.SortOrder.LayoutOrder
anordnung.Parent = leiste

-- WAFFEN-SET-Anzeige über dem Brett: "I  II" (aktives Set leuchtet), Taste X wechselt
local setTafel = Instance.new("Frame")
setTafel.Name = "WaffenSet"
setTafel.AnchorPoint = Vector2.new(0, 1)
setTafel.Position = UDim2.new(0, 6, 0, -4)
setTafel.Size = UDim2.fromOffset(92, 22)
setTafel.BackgroundColor3 = Color3.fromRGB(10, 9, 8)
setTafel.BackgroundTransparency = 0.1
setTafel.Parent = brett
UiStil.ecken(setTafel, 3)
UiStil.rahmen(setTafel, F.BronzeDunkel, 1)
local setTexte = {}
for set, zeichen in { "I", "II" } do
	setTexte[set] = UiStil.text(setTafel, {
		Position = UDim2.fromOffset(4 + (set - 1) * 26, 0), Size = UDim2.fromOffset(24, 22),
		Font = UiStil.Schrift.Titel, TextSize = 15, Text = zeichen,
	})
end
local setTaste = Instance.new("Frame")
setTaste.AnchorPoint = Vector2.new(1, 0.5)
setTaste.Position = UDim2.new(1, -5, 0.5, 0)
setTaste.Size = UDim2.fromOffset(18, 15)
setTaste.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
setTaste.Parent = setTafel
UiStil.ecken(setTaste, 3)
UiStil.rahmen(setTaste, F.Gold, 1)
UiStil.text(setTaste, { Size = UDim2.fromScale(1, 1), Font = UiStil.Schrift.Fett, TextSize = 10, TextColor3 = F.GoldHell, Text = "X" })
local function setZeigen()
	local set = Inventar.waffenSet(spieler)
	for i, t in setTexte do
		t.TextColor3 = if i == set then F.GoldHell else Color3.fromRGB(80, 70, 60)
	end
end
spieler:GetAttributeChangedSignal("Ausruestung"):Connect(setZeigen)
setZeigen()

local info = UiStil.infoKasten(gui)

-- Kurzname für ein kleines Feld: "Glutgeschoss" -> "Glut-\ngeschoss"
local function kurzName(name)
	if #name > 9 then
		local mitte = math.floor(#name / 2)
		-- an einer Stelle trennen, die kein Umlaut-Byte zerschneidet
		while mitte < #name and string.byte(name, mitte + 1) >= 128 and string.byte(name, mitte + 1) < 192 do
			mitte += 1
		end
		return string.sub(name, 1, mitte) .. "-\n" .. string.sub(name, mitte + 1)
	end
	return name
end

local LEER = Color3.fromRGB(12, 10, 9)
local felder = {}
for platz = 1, Skills.PlaetzeLeiste do
	local feld = Instance.new("Frame")
	feld.Size = UDim2.fromOffset(FELD, FELD)
	feld.BackgroundColor3 = LEER
	feld.LayoutOrder = REIHENFOLGE[platz] or platz
	feld.Parent = leiste
	UiStil.ecken(feld, 4)
	local rahmen = UiStil.rahmen(feld, F.Bronze, 2)

	-- Farbiger Edelstein-Schimmer innen (Farbe des Elements), wie ein geschliffener Stein
	local schimmer = Instance.new("Frame")
	schimmer.AnchorPoint = Vector2.new(0.5, 0.5)
	schimmer.Position = UDim2.fromScale(0.5, 0.5)
	schimmer.Size = UDim2.new(1, -8, 1, -8)
	schimmer.BackgroundTransparency = 0.65
	schimmer.BorderSizePixel = 0
	schimmer.Parent = feld
	UiStil.ecken(schimmer, 3)
	local verlauf = Instance.new("UIGradient")
	verlauf.Rotation = 90
	verlauf.Transparency = NumberSequence.new(0.1, 0.95)
	verlauf.Parent = schimmer
	-- Kleine Raute oben in der Mitte (wie eine Fassung für den Runenstein)
	local zier = UiStil.raute(feld, 6, F.Gold, UDim2.new(0.5, 0, 0, 0))
	zier.ZIndex = 3

	local name = UiStil.text(feld, {
		Size = UDim2.new(1, -4, 0.6, 0),
		Position = UDim2.new(0, 2, 0.16, 0),
		Font = UiStil.Schrift.Schild,
		TextSize = 13,
		TextStrokeTransparency = 0.4,
		Text = "",
	})
	-- Taste als Plakette unten in der Mitte
	local taste = Instance.new("Frame")
	taste.AnchorPoint = Vector2.new(0.5, 0.5)
	taste.Position = UDim2.new(0.5, 0, 1, 1)
	taste.Size = UDim2.fromOffset(if #Skills.Tasten[platz] > 1 then 34 else 18, 15)
	taste.BackgroundColor3 = Color3.fromRGB(8, 7, 7)
	taste.ZIndex = 5
	taste.Parent = feld
	UiStil.ecken(taste, 3)
	local tastenRand = Instance.new("UIStroke")
	tastenRand.Color = F.Gold
	tastenRand.Thickness = 1
	tastenRand.Parent = taste
	UiStil.text(taste, {
		Size = UDim2.fromScale(1, 1),
		Font = UiStil.Schrift.Fett,
		TextSize = 10,
		TextColor3 = F.GoldHell,
		Text = Skills.Tasten[platz],
		ZIndex = 6,
	})
	local manaText = UiStil.text(feld, {
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(30, 14),
		Position = UDim2.new(1, -3, 0, 2),
		Font = UiStil.Schrift.Fett,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Color3.fromRGB(130, 165, 255),
		TextStrokeTransparency = 0.3,
		Text = "",
	})

	-- Dunkler Schleier von unten: so hoch, wie noch Abklingzeit übrig ist.
	-- Oben am Schleier eine goldene Kante, die nach unten wandert.
	local schleier = Instance.new("Frame")
	schleier.AnchorPoint = Vector2.new(0, 1)
	schleier.Position = UDim2.fromScale(0, 1)
	schleier.Size = UDim2.fromScale(1, 0)
	schleier.BackgroundColor3 = Color3.new(0, 0, 0)
	schleier.BackgroundTransparency = 0.3
	schleier.BorderSizePixel = 0
	schleier.ZIndex = 3
	schleier.Parent = feld
	local schleierKante = Instance.new("Frame")
	schleierKante.Size = UDim2.new(1, 0, 0, 2)
	schleierKante.BackgroundColor3 = F.GoldHell
	schleierKante.BackgroundTransparency = 0.3
	schleierKante.BorderSizePixel = 0
	schleierKante.ZIndex = 4
	schleierKante.Parent = schleier
	local restText = UiStil.text(feld, {
		Size = UDim2.fromScale(1, 1),
		Font = UiStil.Schrift.Fett,
		TextSize = 18,
		TextColor3 = F.GoldHell,
		TextStrokeTransparency = 0.2,
		ZIndex = 4,
		Text = "",
	})

	-- Maus drüber: Infokasten mit allen Werten des Skills (Kopfband in der Element-Farbe)
	feld.MouseEnter:Connect(function()
		local f = felder[platz]
		if f.werte then
			info.zeigen(Skills.werteText(f.werte), f.schimmer.BackgroundColor3, f.werte.Name .. "  ·  Stufe " .. f.werte.Stufe)
		end
	end)
	feld.MouseLeave:Connect(info.verstecken)

	felder[platz] = {
		platz = platz, feld = feld, rahmen = rahmen, schimmer = schimmer, name = name, manaText = manaText,
		schleier = schleier, restText = restText, skillId = "", werte = nil,
	}
end

---------------------------------------------------------------------
-- LEISTE AUS DEN SPIELERDATEN LESEN
-- (Server speichert Leiste und Skills als Text-Attribute)
---------------------------------------------------------------------
local function leisteAktualisieren()
	local liste = Inventar.leiste(spieler)
	local skills = Inventar.skills(spieler)
	for platz, f in felder do
		local id = liste[platz] or ""
		local daten = skills[id]
		f.skillId = id
		f.werte = if daten then Skills.werte(id, daten.S, daten.V, daten.Q) else nil
		if f.werte then
			local element = next(f.werte.Elemente) or "Koerper"
			-- Das Element mit dem größten Anteil bestimmt die Farbe
			local groesster = 0
			for el, anteil in f.werte.Elemente do
				if anteil > groesster then
					groesster, element = anteil, el
				end
			end
			local farbe = Skills.ElementFarben[element] or UiStil.Farben.Text
			f.schimmer.BackgroundColor3 = farbe
			f.schimmer.Visible = true
			f.name.Text = kurzName(f.werte.Name)
			f.name.TextColor3 = farbe:Lerp(Color3.new(1, 1, 1), 0.4)
			f.manaText.Text = if f.werte.Mana > 0 then tostring(f.werte.Mana) else ""
		else
			f.schimmer.Visible = false
			f.name.Text = ""
			f.name.TextColor3 = UiStil.Farben.TextLeise
			f.manaText.Text = ""
		end
	end
end
spieler:GetAttributeChangedSignal("Leiste"):Connect(leisteAktualisieren)
spieler:GetAttributeChangedSignal("Skills"):Connect(leisteAktualisieren)
leisteAktualisieren()

---------------------------------------------------------------------
-- HILFEN
---------------------------------------------------------------------
local beschaeftigtBis = 0 -- bis wann der letzte Skill noch läuft (Uhr des Geräts)
local abklingBis = {} -- abklingBis[skillId] = Zeitpunkt
local abklingDauer = {} -- für die Höhe des Schleiers
local combo = { zahl = 0, zeit = 0 }
local letzteRolle = -99

local function lebendeFigur()
	local figur = spieler.Character
	local humanoid = figur and figur:FindFirstChildOfClass("Humanoid")
	local wurzel = figur and figur:FindFirstChild("HumanoidRootPart")
	if humanoid and wurzel and humanoid.Health > 0 then
		return figur, humanoid, wurzel
	end
	return nil
end

-- Darf man gerade kämpfen? (im Gebiet, kein Fenster offen)
local function kampfErlaubt()
	return spieler:GetAttribute("ImLevel") == true and not UiStil.fensterOffen(spieler)
end

-- Schiebt die Figur für "dauer" Sekunden mit fester Geschwindigkeit
local function schieben(wurzel, geschwindigkeit, dauer)
	local punkt = Instance.new("Attachment")
	punkt.Parent = wurzel
	local schub = Instance.new("LinearVelocity")
	schub.Attachment0 = punkt
	schub.MaxForce = 1e6
	schub.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	schub.LineDirection = geschwindigkeit.Unit
	schub.LineVelocity = geschwindigkeit.Magnitude
	schub.RelativeTo = Enum.ActuatorRelativeTo.World
	schub.Parent = wurzel
	Debris:AddItem(schub, dauer)
	Debris:AddItem(punkt, dauer)
end

local function flach(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else Vector3.new(0, 0, -1)
end

---------------------------------------------------------------------
-- SKILL BENUTZEN
---------------------------------------------------------------------
local function skillBenutzen(platz)
	if not kampfErlaubt() then
		return
	end
	local figur, humanoid, wurzel = lebendeFigur()
	if not figur then
		return
	end
	local f = felder[platz]
	local w = f.werte
	if not w then
		return
	end
	local jetzt = os.clock()
	if jetzt < beschaeftigtBis or jetzt < (abklingBis[f.skillId] or 0) then
		return
	end
	-- Genug Mana? (mit "Blutpreis" zahlt man mit Leben, das prüft dann der Server)
	-- (Aufstiegsklasse: "Blutmagie" zahlt auch mit Leben, "ManaKosten" macht billiger, "Abklingzeit" schneller)
	local kosten = math.floor(w.Mana * (1 - math.clamp(spieler:GetAttribute("W_A_ManaKosten") or 0, 0, 80) / 100) + 0.5)
	local mitLeben = (spieler:GetAttribute("W_R_Blutpreis") or 0) > 0 or (spieler:GetAttribute("W_A_Blutmagie") or 0) > 0
	if kosten > 0 and not mitLeben and (spieler:GetAttribute("Mana") or 0) < kosten then
		f.feld.BackgroundColor3 = Color3.fromRGB(70, 15, 15)
		return
	end

	local tempo = w.TempoFaktor * (if Skills.hatTag(w, "Angriff") then (spieler:GetAttribute("W_Angriffstempo") or 1) else 1)
	beschaeftigtBis = jetzt + w.Dauer / tempo
	if w.Abklingzeit > 0 then
		local abkling = w.Abklingzeit * (1 - math.clamp(spieler:GetAttribute("W_A_Abklingzeit") or 0, 0, 80) / 100)
		abklingBis[f.skillId] = jetzt + abkling
		abklingDauer[f.skillId] = abkling
	end

	-- Combo zählen (genau wie der Server), damit die richtige Schlag-Animation kommt
	local zahl = 1
	if w.Typ == "Hieb" then
		zahl = if jetzt - combo.zeit < 1.0 + w.Dauer / tempo then (combo.zahl % 3) + 1 else 1
		combo.zahl, combo.zeit = zahl, jetzt
	end

	-- Richtung: dahin, wo das Fadenkreuz in der Bildschirmmitte hinzeigt
	Remotes.Skill:FireServer(platz, kamera.CFrame.LookVector)
	Animationen.fuerSkill(w, zahl, tempo)

	-- Bewegungs-Skills bewegt das Gerät selbst (fühlt sich ohne Verzögerung an)
	if w.Typ == "Sprint" then
		local dauer = 0.28
		schieben(wurzel, flach(wurzel.CFrame.LookVector) * (w.Strecke / dauer), dauer)
	elseif w.Typ == "Hieb" and zahl == 3 then
		schieben(wurzel, flach(wurzel.CFrame.LookVector) * 18, 0.12) -- kleiner Schritt in den Finisher
	end
end

---------------------------------------------------------------------
-- AUSWEICHROLLE (Leertaste)
---------------------------------------------------------------------
local function rollen()
	if not kampfErlaubt() then
		return
	end
	local figur, humanoid, wurzel = lebendeFigur()
	if not figur then
		return
	end
	local jetzt = os.clock()
	if jetzt - letzteRolle < Einstellungen.RolleDauer + Einstellungen.RolleErholung then
		return
	end
	letzteRolle = jetzt
	beschaeftigtBis = jetzt + Einstellungen.RolleDauer -- die Rolle bricht laufende Skills ab
	Remotes.Rolle:FireServer()

	-- Richtung: dahin, wohin man gerade läuft, sonst nach vorne
	local richtung = humanoid.MoveDirection
	if richtung.Magnitude < 0.1 then
		richtung = wurzel.CFrame.LookVector
	end
	richtung = flach(richtung)
	schieben(wurzel, richtung * (Einstellungen.RolleStrecke / Einstellungen.RolleDauer), Einstellungen.RolleDauer)

	-- Auch auf dem Gerät durch Monster hindurch (der Server stellt das ebenfalls um)
	for _, teil in figur:GetDescendants() do
		if teil:IsA("BasePart") then
			teil.CollisionGroup = "Rollend"
		end
	end
	task.delay(Einstellungen.RolleDauer + 0.05, function()
		for _, teil in figur:GetDescendants() do
			if teil:IsA("BasePart") and teil.CollisionGroup == "Rollend" then
				teil.CollisionGroup = "Default"
			end
		end
	end)

	-- Die Rolle geht in Laufrichtung: Animation entsprechend drehen
	local lokal = wurzel.CFrame:VectorToObjectSpace(richtung)
	Animationen.rolle(Einstellungen.RolleDauer, Vector3.new(lokal.X, 0, lokal.Z))
	-- Leuchtspur kurz an
	Animationen.spur(Einstellungen.RolleDauer)
end

-- Leertaste über ContextActionService: so springt die Figur nicht (Sprung ist ohnehin aus)
-- und die Taste gehört im Gebiet ganz der Rolle.
ContextActionService:BindActionAtPriority("Ausweichrolle", function(_, zustand)
	if not spieler:GetAttribute("ImLevel") then
		return Enum.ContextActionResult.Pass
	end
	if zustand == Enum.UserInputState.Begin then
		rollen()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 10, Enum.KeyCode.Space)

---------------------------------------------------------------------
-- TASTEN
---------------------------------------------------------------------
local TASTEN = {
	[Enum.UserInputType.MouseButton1] = 1,
	[Enum.UserInputType.MouseButton2] = 2,
	[Enum.KeyCode.Q] = 3,
	[Enum.KeyCode.E] = 4,
	[Enum.KeyCode.R] = 5,
	[Enum.KeyCode.F] = 6,
}
local gehalten = {} -- gehalten[platz] = true, solange die Taste unten ist
local letzterTrunk = 0 -- wann zuletzt die Trink-Animation lief

local function platzVon(eingabe)
	return TASTEN[eingabe.KeyCode] or TASTEN[eingabe.UserInputType]
end

UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if schonBenutzt then
		return -- z. B. beim Tippen im Chat oder Klick auf einen Knopf
	end
	local platz = platzVon(eingabe)
	if platz then
		gehalten[platz] = true
		skillBenutzen(platz)
		return
	end
	if not spieler:GetAttribute("ImLevel") then
		return
	end
	if eingabe.KeyCode == Enum.KeyCode.One or eingabe.KeyCode == Enum.KeyCode.Two then
		local art = if eingabe.KeyCode == Enum.KeyCode.One then "Leben" else "Mana"
		-- Trink-Animation nur, wenn der Server den Trank auch erlaubt (Ladung da, Leben nicht voll)
		local figur, humanoid = lebendeFigur()
		local voll = art == "Leben" and humanoid and humanoid.Health >= humanoid.MaxHealth
		if figur and (spieler:GetAttribute("Trank" .. art) or 0) >= 1 and not voll and os.clock() - letzterTrunk > 0.5 then
			letzterTrunk = os.clock()
			Animationen.trinken(art)
		end
		Remotes.Trank:FireServer(art)
	elseif eingabe.KeyCode == Enum.KeyCode.T then
		Remotes.ZurStadt:FireServer()
	end
end)

UserInputService.InputEnded:Connect(function(eingabe)
	local platz = platzVon(eingabe)
	if platz then
		gehalten[platz] = nil
	end
end)

-- Wird die Leiste (oder das Gebiet) gewechselt, nichts mehr "festhalten"
spieler:GetAttributeChangedSignal("ImLevel"):Connect(function()
	table.clear(gehalten)
	brett.Visible = spieler:GetAttribute("ImLevel") == true
end)
brett.Visible = spieler:GetAttribute("ImLevel") == true

---------------------------------------------------------------------
-- JEDES BILD: gehaltene Tasten wiederholen, Schleier und Mana-Färbung
---------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local jetzt = os.clock()
	-- Gehaltene Tasten feuern, sobald der Skill wieder bereit ist
	if next(gehalten) and jetzt >= beschaeftigtBis then
		for platz in gehalten do
			skillBenutzen(platz)
			if os.clock() < beschaeftigtBis then
				break
			end
		end
	end

	local mana = spieler:GetAttribute("Mana") or 0
	local blutpreis = (spieler:GetAttribute("W_R_Blutpreis") or 0) > 0
	for _, f in felder do
		local rest = math.max(0, (abklingBis[f.skillId] or 0) - jetzt)
		local dauer = abklingDauer[f.skillId] or 1
		f.schleier.Size = UDim2.fromScale(1, if f.werte then math.clamp(rest / dauer, 0, 1) else 0)
		f.restText.Text = if rest > 0.05 then string.format(if rest < 1 then "%.1f" else "%d", rest) else ""
		local zuWenig = f.werte and f.werte.Mana > 0 and not blutpreis and mana < f.werte.Mana
		local ziel = if zuWenig then Color3.fromRGB(55, 14, 14) else LEER
		f.feld.BackgroundColor3 = f.feld.BackgroundColor3:Lerp(ziel, 0.25)
		-- Gedrückte Taste: Rahmen leuchtet heller
		local gedrueckt = gehalten[f.platz]
		f.rahmen.Color = if gedrueckt then F.GoldHell else F.Bronze
	end
end)
