-- Modelle.luau (ModuleScript)
-- Holt ECHTE 3D-MODELLE (Meshes) für Monster, Waffen und Deko ins Spiel.
--
-- So funktioniert es:
--   * Fertige Modelle liegen in ServerStorage > Modelle > Monster / Waffen / Deko.
--     Rojo füllt diese Ordner aus dem Repo-Ordner assets/modelle (Dateien *.rbxm).
--   * Der NAME des Modells sagt, wofür es benutzt wird, z. B. "Moderling", "Stuermer", "Schwert", "Saeule".
--     Die Liste aller Namen steht in ideen/3d-modelle-anleitung.md.
--   * Fehlt ein Modell, gibt dieses Modul nil zurück und das Spiel baut wie bisher aus einfachen Teilen.
--     Es geht also nie etwas kaputt, wenn ein Ordner leer ist.
--
-- SICHERHEIT: Modelle aus der Toolbox können versteckte Skripte enthalten ("Backdoors").
-- Deshalb löscht dieses Modul beim Kopieren ALLE Skripte aus dem Modell und meldet das in der Ausgabe.
--
-- Optionale Attribute am Modell (in Studio: Modell anklicken > Properties > Attributes > "+"):
--   Groesse  (number)  = Faktor, z. B. 1.3 macht das Modell 30 % größer als normal
--   Drehung  (Vector3) = Drehung in Grad, z. B. 0, 180, 0 wenn ein Monster rückwärts läuft
--   Umdrehen (boolean) = für Waffen: Griff und Spitze tauschen, wenn das Schwert verkehrt herum sitzt

local ServerStorage = game:GetService("ServerStorage")
local AssetService = game:GetService("AssetService")

local Liste = require(script.Parent.ModellListe) -- Asset-IDs aus dem Creator Store

local Modelle = {}

-- Diese Dinge werden beim Kopieren immer entfernt:
--   Skripte (könnten Backdoors sein), Humanoids (würden mit unserem Monster-Humanoid streiten)
local function saeubern(model, name)
	local entfernt = 0
	for _, ding in model:GetDescendants() do
		if ding:IsA("LuaSourceContainer") then -- Script, LocalScript und ModuleScript
			entfernt += 1
			ding:Destroy()
		elseif ding:IsA("Humanoid") or ding:IsA("AnimationController") or ding:IsA("ProximityPrompt") or ding:IsA("ClickDetector") then
			ding:Destroy()
		end
	end
	if entfernt > 0 then
		warn(("[Modelle] Im Modell \"%s\" steckten %d Skript(e). Sie wurden entfernt. Lösch sie am besten auch in der Datei."):format(name, entfernt))
	end
end

-- ================================================================
-- MODELLE AUS DEM CREATOR STORE LADEN (ohne Toolbox, ohne Klicken)
-- ================================================================
-- Steht ein Name in ModellListe.luau und gibt es noch keine eigene .rbxm-Datei dafür,
-- lädt das Spiel das Modell einmal per Asset-ID und legt es in ServerStorage > Modelle ab.
-- Danach wird es wie jedes andere Modell benutzt. Klappt das Laden nicht (z. B. weil
-- "Laden von Assets Dritter zulassen" aus ist), bleibt es bei den Bausteinen.

local ladeStand = {} -- "Kategorie/Name" -> "laedt" | "fertig" | "fehler"

-- Ordner ServerStorage > Modelle > <kategorie> holen oder anlegen
local function ordnerFuer(kategorie)
	local wurzel = ServerStorage:FindFirstChild("Modelle")
	if not wurzel then
		wurzel = Instance.new("Folder")
		wurzel.Name = "Modelle"
		wurzel.Parent = ServerStorage
	end
	local ordner = wurzel:FindFirstChild(kategorie)
	if not ordner then
		ordner = Instance.new("Folder")
		ordner.Name = kategorie
		ordner.Parent = wurzel
	end
	return ordner
end

-- Das geladene Paket auspacken: Roblox liefert oft ein Model, in dem das eigentliche Modell steckt
local function auspacken(paket)
	local kinder = paket:GetChildren()
	if #kinder == 1 and (kinder[1]:IsA("Model") or kinder[1]:IsA("BasePart")) then
		local innen = kinder[1]
		innen.Parent = nil
		paket:Destroy()
		return innen
	end
	if paket:IsA("Model") or paket:IsA("BasePart") then
		return paket
	end
	-- Ein Ordner o. Ä.: alles in ein neues Model umziehen
	local model = Instance.new("Model")
	for _, kind in kinder do
		kind.Parent = model
	end
	paket:Destroy()
	return model
end

-- Lädt EIN Modell aus der Liste (nur beim ersten Mal, danach liegt es in ServerStorage).
local function ausListeLaden(kategorie, name)
	local eintrag = Liste[kategorie] and Liste[kategorie][name]
	if not eintrag or not eintrag.Id then
		return
	end
	local schluessel = kategorie .. "/" .. name
	-- Lädt gerade ein anderer Teil des Spiels dasselbe Modell? Dann kurz warten (max. 15 s).
	local start = os.clock()
	while ladeStand[schluessel] == "laedt" and os.clock() - start < 15 do
		task.wait(0.1)
	end
	if ladeStand[schluessel] then
		return
	end
	local ordner = ordnerFuer(kategorie)
	if ordner:FindFirstChild(name) then
		ladeStand[schluessel] = "fertig" -- eigene .rbxm-Datei gewinnt
		return
	end
	ladeStand[schluessel] = "laedt"
	local ok, ergebnis = pcall(function()
		return AssetService:LoadAssetAsync(eintrag.Id)
	end)
	if not ok or not ergebnis then
		ladeStand[schluessel] = "fehler"
		warn(("[Modelle] \"%s\" (ID %d) konnte nicht geladen werden. Ist \"Laden von Assets Dritter zulassen\" an? Es bleibt bei den Bausteinen. (%s)"):format(name, eintrag.Id, tostring(ergebnis)))
		return
	end
	local model = auspacken(ergebnis)
	saeubern(model, name) -- Skripte sicherheitshalber sofort löschen
	model.Name = name
	if eintrag.Groesse then
		model:SetAttribute("Groesse", eintrag.Groesse)
	end
	if eintrag.Drehung then
		model:SetAttribute("Drehung", eintrag.Drehung)
	end
	model:SetAttribute("AssetId", eintrag.Id)
	model.Parent = ordner
	ladeStand[schluessel] = "fertig"
	print(("[Modelle] \"%s\" aus dem Creator Store geladen (ID %d)."):format(name, eintrag.Id))
end

-- Lädt ALLE Modelle der Liste gleichzeitig (wird beim Serverstart von ModellLader aufgerufen).
-- Wartet, bis alle fertig sind oder höchstens "maxSekunden" vergangen sind.
function Modelle.allesVorladen(maxSekunden)
	local offen = 0
	for kategorie, eintraege in Liste do
		for name in eintraege do
			offen += 1
			task.spawn(function()
				ausListeLaden(kategorie, name)
				offen -= 1
			end)
		end
	end
	local start = os.clock()
	while offen > 0 and os.clock() - start < (maxSekunden or 10) do
		task.wait(0.1)
	end
end

-- Sucht ein Modell in ServerStorage > Modelle > <kategorie>. Es können mehrere Namen probiert werden,
-- der erste, der existiert, gewinnt. Gibt eine gesäuberte KOPIE zurück (oder nil).
-- Fehlt ein Name noch, wird er vorher aus der ModellListe geladen (nur einmal).
function Modelle.holen(kategorie, ...)
	for _, name in { ... } do
		if name then
			ausListeLaden(kategorie, name)
		end
	end
	local wurzel = ServerStorage:FindFirstChild("Modelle")
	local ordner = wurzel and wurzel:FindFirstChild(kategorie)
	if not ordner then
		return nil
	end
	for _, name in { ... } do
		local vorlage = name and ordner:FindFirstChild(name)
		if vorlage and (vorlage:IsA("Model") or vorlage:IsA("BasePart")) then
			local kopie = vorlage:Clone()
			if kopie:IsA("BasePart") then
				-- Ein einzelnes MeshPart in ein Model packen, damit alles gleich funktioniert
				local huelle = Instance.new("Model")
				huelle.Name = name
				for _, attribut in { "Groesse", "Drehung", "Umdrehen" } do
					huelle:SetAttribute(attribut, kopie:GetAttribute(attribut))
				end
				kopie.Parent = huelle
				huelle.PrimaryPart = kopie
				kopie = huelle
			end
			saeubern(kopie, name)
			if #kopie:GetDescendants() == 0 then
				return nil
			end
			return kopie
		end
	end
	return nil
end

-- Alle Teile eines Modells durchgehen
local function teileVon(model)
	local liste = {}
	for _, teil in model:GetDescendants() do
		if teil:IsA("BasePart") then
			table.insert(liste, teil)
		end
	end
	return liste
end

-- Dreht das Modell nach dem Attribut "Drehung" (in Grad)
local function drehungVon(model)
	local d = model:GetAttribute("Drehung")
	if typeof(d) == "Vector3" then
		return CFrame.Angles(math.rad(d.X), math.rad(d.Y), math.rad(d.Z))
	end
	return CFrame.new()
end

-- Bringt das Modell auf eine bestimmte Höhe (in Studs). Toolbox-Modelle sind oft riesig oder winzig,
-- deshalb messen wir die Höhe und skalieren passend. Das Attribut "Groesse" wirkt zusätzlich.
local function aufHoeheBringen(model, zielHoehe)
	local _, groesse = model:GetBoundingBox()
	if groesse.Y > 0.01 then
		local faktor = zielHoehe / groesse.Y * (model:GetAttribute("Groesse") or 1)
		model:ScaleTo(model:GetScale() * faktor)
	end
end

-- Macht aus allen Teilen "Aussehen": nicht anfassbar, ohne Gewicht, nicht verankert
local function nurAussehen(model, kollisionsGruppe)
	for _, teil in teileVon(model) do
		teil.Anchored = false
		teil.CanCollide = false
		teil.CanTouch = false
		teil.Massless = true
		if kollisionsGruppe then
			teil.CollisionGroup = kollisionsGruppe
		end
	end
end

-- Klebt alle Teile eines Modells an ein Teil.
-- Wir nehmen eine "Weld" mit fest eingetragenem Abstand (C0) statt einer WeldConstraint:
-- Eine WeldConstraint misst den Abstand auf jedem Gerät selbst neu. Bei der Spielfigur sieht das
-- Gerät die Hand aber an einer etwas anderen Stelle als der Server, dann hing das Schwert in der Luft.
-- Die Weld schickt den Abstand mit, so sitzt das Modell überall gleich.
local function ankleben(model, an)
	for _, teil in teileVon(model) do
		local kleber = Instance.new("Weld")
		kleber.Name = "ModellKleber"
		kleber.Part0 = an
		kleber.Part1 = teil
		kleber.C0 = an.CFrame:ToObjectSpace(teil.CFrame)
		kleber.C1 = CFrame.new()
		kleber.Parent = teil
	end
end

---------------------------------------------------------------------
-- MONSTER
---------------------------------------------------------------------
-- Setzt ein Monster-Modell auf einen Körper aus Teilen. Die alten Teile werden unsichtbar,
-- bleiben aber da: Sie tragen Gelenke, Treffer-Kasten und Namensschild.
-- rumpf = das Teil, an das das Modell geklebt wird (es beugt sich mit, wenn das Monster ausholt)
-- fussCFrame = Mitte zwischen den Füßen, Blickrichtung nach vorne
-- hoehe = so hoch soll das Modell werden
-- Gibt true zurück, wenn ein Modell eingebaut wurde.
-- Welcher Teil eines fertigen Figuren-Modells gehört zu welchem Glied unseres Monsters?
-- (Namen von Roblox-Figuren: R15 und das ältere R6)
local GLIED_VON = {
	Head = "Head",
	LeftUpperArm = "ArmL", LeftLowerArm = "ArmL", LeftHand = "ArmL", ["Left Arm"] = "ArmL",
	RightUpperArm = "ArmR", RightLowerArm = "ArmR", RightHand = "ArmR", ["Right Arm"] = "ArmR",
	LeftUpperLeg = "LegL", LeftLowerLeg = "LegL", LeftFoot = "LegL", ["Left Leg"] = "LegL",
	RightUpperLeg = "LegR", RightLowerLeg = "LegR", RightFoot = "LegR", ["Right Leg"] = "LegR",
}
-- Diese Teile sind der Körper selbst: über sie wird nichts weitergereicht
local KOERPER_TEILE = { UpperTorso = true, LowerTorso = true, Torso = true, HumanoidRootPart = true }

-- Ordnet jedem Teil des Modells ein Glied zu ("Head", "ArmL", … oder nil = Rumpf).
-- Teile ohne bekannten Namen (Helm, Schwert in der Hand, Umhang …) bekommen das Glied,
-- an dem sie im Modell festgeklebt sind. So schwingt ein Schwert mit dem Arm mit.
local function gliederZuordnen(model)
	local zuordnung = {}
	local nachbarn = {}
	local function verbinden(a, b)
		if a and b and a:IsDescendantOf(model) and b:IsDescendantOf(model) then
			nachbarn[a] = nachbarn[a] or {}
			nachbarn[b] = nachbarn[b] or {}
			table.insert(nachbarn[a], b)
			table.insert(nachbarn[b], a)
		end
	end
	local warteschlange = {}
	for _, ding in model:GetDescendants() do
		if ding:IsA("JointInstance") or ding:IsA("WeldConstraint") then
			verbinden(ding.Part0, ding.Part1)
		elseif ding:IsA("BasePart") and GLIED_VON[ding.Name] then
			zuordnung[ding] = GLIED_VON[ding.Name]
			table.insert(warteschlange, ding)
		end
	end
	-- Von den bekannten Gliedern aus über die Klebestellen weitergehen
	local i = 1
	while i <= #warteschlange do
		local teil = warteschlange[i]
		i += 1
		for _, nachbar in nachbarn[teil] or {} do
			if not zuordnung[nachbar] and not KOERPER_TEILE[nachbar.Name] then
				zuordnung[nachbar] = zuordnung[teil]
				table.insert(warteschlange, nachbar)
			end
		end
	end
	return zuordnung
end

-- Baut ein echtes 3D-Modell in ein Monster ein.
-- daten = {
--   rumpf   = Rumpf-Teil des Monsters,
--   glieder = { Head = kopf, ArmL = …, ArmR = …, LegL = …, LegR = … } (optional),
--   fuesse  = CFrame der Füße, hoehe = Höhe in Studs,
--   namen   = { "Moderling", "Stuermer" } (der erste vorhandene gewinnt),
--   umriss  = Color3 oder nil (leuchtender Umriss, z. B. für Elite-Monster),
-- }
-- Hat das Modell Arme und Beine mit Roblox-Namen (R15/R6), werden sie an die Arme und Beine
-- des Monsters geklebt. Dann bewegt MonsterAnimation sie mit: Schritte, Schwünge, Zauber.
function Modelle.monsterEinbauen(monster, daten)
	local model = Modelle.holen("Monster", table.unpack(daten.namen))
	if not model then
		return false
	end
	aufHoeheBringen(model, daten.hoehe)
	-- Unterkante des Modells auf die Füße stellen, Vorderseite (-Z) nach vorne
	local box, groesse = model:GetBoundingBox()
	local pivotZuBox = model:GetPivot():ToObjectSpace(box)
	local zielBox = daten.fuesse * drehungVon(model) * CFrame.new(0, groesse.Y / 2, 0)
	model:PivotTo(zielBox * pivotZuBox:Inverse())
	nurAussehen(model, "Monster")

	-- Glieder zuordnen, dann alle alten Verbindungen im Modell lösen und neu ankleben
	local zuordnung = gliederZuordnen(model)
	for _, ding in model:GetDescendants() do
		if ding:IsA("JointInstance") or ding:IsA("WeldConstraint") then
			ding:Destroy()
		end
	end
	local glieder = daten.glieder or {}
	local bewegt = 0
	for _, teil in teileVon(model) do
		local glied = glieder[zuordnung[teil] or ""]
		if glied then
			bewegt += 1
		end
		local an = glied or daten.rumpf
		local kleber = Instance.new("Weld")
		kleber.Name = "ModellKleber"
		kleber.Part0 = an
		kleber.Part1 = teil
		kleber.C0 = an.CFrame:ToObjectSpace(teil.CFrame)
		kleber.Parent = teil
		if teil.Name == "HumanoidRootPart" then
			teil.Transparency = 1
		end
	end
	model:SetAttribute("BewegteTeile", bewegt) -- 0 = steifes Modell (z. B. Spinne), nur der Rumpf wippt

	-- Alte Teile verstecken (außer der Wurzel, die ist schon unsichtbar)
	for _, teil in monster:GetDescendants() do
		if teil:IsA("BasePart") and teil.Name ~= "HumanoidRootPart" and not teil:IsDescendantOf(model) then
			teil.Transparency = 1
			teil.CastShadow = false
		end
	end

	-- Leuchtender Umriss (Elite-Monster sind so von weitem erkennbar)
	if daten.umriss then
		local umriss = Instance.new("Highlight")
		umriss.Name = "EliteUmriss"
		umriss.FillTransparency = 0.85
		umriss.FillColor = daten.umriss
		umriss.OutlineColor = daten.umriss
		umriss.OutlineTransparency = 0.1
		umriss.DepthMode = Enum.HighlightDepthMode.Occluded
		umriss.Parent = model
	end

	model.Name = "Aussehen"
	model.Parent = monster
	monster:SetAttribute("HatModell", true)
	return true
end

---------------------------------------------------------------------
-- WAFFEN
---------------------------------------------------------------------
-- Richtet ein Waffen-Modell an einer unsichtbaren Klinge aus.
-- Die längste Seite des Modells wird die Klinge. Die Waffe reicht von "unten" (Knauf) bis "oben" (Spitze),
-- gemessen im Raum der Klinge (klinge.CFrame), und wird so lang wie (oben - unten).
function Modelle.waffeAusrichten(model, klinge, unten, oben)
	-- Zuerst alte Kleber lösen: Sonst würde das Verschieben die ganze Figur mitziehen
	for _, teil in teileVon(model) do
		local alt = teil:FindFirstChild("ModellKleber")
		if alt then
			alt:Destroy()
		end
	end
	-- Größe auf "Normalmaß" zurücksetzen, damit das Ausrichten bei jedem Aufruf gleich rechnet
	model:ScaleTo(1)
	local _, groesse = model:GetBoundingBox()
	-- Achsen nach Länge sortieren: die längste wird die Klinge (nach oben, Y),
	-- die mittlere die Breite der Klinge (Z, wie beim Schwert aus Teilen), die kürzeste die Dicke (X).
	local achsen = {
		{ laenge = groesse.X, name = "X" },
		{ laenge = groesse.Y, name = "Y" },
		{ laenge = groesse.Z, name = "Z" },
	}
	table.sort(achsen, function(a, b)
		return a.laenge < b.laenge
	end)
	-- ziel.X = wohin die X-Achse des Modells zeigen soll (usw.)
	local ziel = {}
	ziel[achsen[1].name] = Vector3.xAxis
	ziel[achsen[2].name] = Vector3.zAxis
	ziel[achsen[3].name] = Vector3.yAxis
	local spalteX, spalteY, spalteZ = ziel.X, ziel.Y, ziel.Z
	if spalteX:Cross(spalteY):Dot(spalteZ) < 0 then
		spalteX = -spalteX -- sonst wäre das Modell gespiegelt
	end
	local ausrichten = CFrame.fromMatrix(Vector3.zero, spalteX, spalteY, spalteZ)

	local laenge = achsen[3].laenge
	model:ScaleTo((oben - unten) / laenge * (model:GetAttribute("Groesse") or 1))
	local box = model:GetBoundingBox()
	local pivotZuBox = model:GetPivot():ToObjectSpace(box)

	local umdrehen = if model:GetAttribute("Umdrehen") then CFrame.Angles(math.pi, 0, 0) else CFrame.new()
	local mitte = klinge.CFrame * CFrame.new(0, (oben + unten) / 2, 0)
	local zielBox = mitte * umdrehen * drehungVon(model) * ausrichten
	model:PivotTo(zielBox * pivotZuBox:Inverse())
	nurAussehen(model)
	for _, teil in teileVon(model) do
		teil.CanQuery = false
	end
	ankleben(model, klinge)
end

---------------------------------------------------------------------
-- DEKO (Ruinen, Bäume, Grabsteine …)
---------------------------------------------------------------------
-- Stellt ein Deko-Modell fest verankert auf den Boden.
-- name = Name im Ordner Deko, ordner = wohin, position = Bodenpunkt, hoehe = Zielhöhe,
-- drehung = Drehung um die Hochachse (Bogenmaß), kollision = ob man dagegen läuft
-- Gibt das Modell zurück (oder nil, wenn es keins gibt).
function Modelle.dekoAufstellen(name, ordner, position, hoehe, drehung, kollision)
	local model = Modelle.holen("Deko", name)
	if not model then
		return nil
	end
	aufHoeheBringen(model, hoehe)
	local box, groesse = model:GetBoundingBox()
	local pivotZuBox = model:GetPivot():ToObjectSpace(box)
	local zielBox = CFrame.new(position) * CFrame.Angles(0, drehung or 0, 0) * drehungVon(model)
		* CFrame.new(0, groesse.Y / 2 - 0.2, 0) -- ein kleines Stück in den Boden, damit nichts schwebt
	model:PivotTo(zielBox * pivotZuBox:Inverse())
	for _, teil in teileVon(model) do
		teil.Anchored = true
		teil.CanCollide = kollision ~= false
		teil.CanTouch = false
	end
	model.Parent = ordner
	return model
end

return Modelle
