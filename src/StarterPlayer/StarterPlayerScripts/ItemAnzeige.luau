-- ItemAnzeige.luau (ModuleScript auf dem Gerät)
-- Gemeinsame Bausteine für alle Fenster, die Items zeigen: Inventar, Truhe, Amboss.
--   ItemAnzeige.text(item)          -> mehrzeiliger Text (RichText) für den Infokasten
--   ItemAnzeige.feld(...)           -> ein Kästchen mit einem Item (Farbe = Seltenheit)
--   ItemAnzeige.raster(...)         -> viele Kästchen in einem Gitter (z. B. 12 × 5)
--   ItemAnzeige.waehrungFeld(...)   -> ein Kästchen mit Währungs-Symbol und Stückzahl

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Einstellungen = require(ReplicatedStorage.Einstellungen)
local Items = require(ReplicatedStorage.Items)
local UiStil = require(ReplicatedStorage.UiStil)
local Waehrung = require(ReplicatedStorage.Waehrung)

local ItemAnzeige = {}

-- Kurze Beschriftung für jede Item-Art (passt in ein kleines Kästchen)
local KURZ = {
	Waffe = "Waffe", Helm = "Helm", Ruestung = "Panzer", Handschuhe = "Hand-\nschuhe", Stiefel = "Stiefel",
	Guertel = "Gürtel", Amulett = "Amulett", Ring = "Ring",
}

local BLAU = "#8caaff" -- Farbe für Eigenschaften
local GRAU = "#a0968c"
local ROT = "#e0463c" -- verderbt
local BANN = "#5ae6dc" -- gebannte Eigenschaft (Bannkristall)

-- Farbe einer Seltenheit (1 = gewöhnlich … 4 = legendär)
function ItemAnzeige.farbe(item)
	local s = item and Einstellungen.Seltenheiten[item.Seltenheit or 1]
	return if s then s.Farbe else UiStil.Farben.TextLeise
end

-- Kopfzeile für den Infokasten: der Item-Name (steht im farbigen Kopfband)
function ItemAnzeige.kopf(item)
	return "<b>" .. (item.Name or "?") .. "</b>"
end

-- Text für den Infokasten. ohneName = true lässt die erste Zeile (Name) weg,
-- weil der Name dann schon im Kopfband steht. erweitert = true zeigt zu jeder Eigenschaft
-- ihre Spanne und ob sie Vorsilbe/Nachsilbe ist (im Amboss, oder mit gedrückter ALT-Taste).
function ItemAnzeige.text(item, zusatz, ohneName, erweitert)
	local s = Einstellungen.Seltenheiten[item.Seltenheit or 1]
	local zeilen = {}
	if not ohneName then
		table.insert(zeilen, string.format('<font size="17" color="%s"><b>%s</b></font>', UiStil.hex(ItemAnzeige.farbe(item)), item.Name or "?"))
	end
	local basis = item.Basis or Items.PlatzNamen[item.Typ] or item.Typ
	local seltenName = if item.Einzigartig then "Einzigartig" else (s and s.Name) or ""
	table.insert(zeilen, string.format('<font color="%s">%s · %s · Item-Level %d</font>', GRAU, basis, seltenName, Items.il(item)))
	local grund = Items.grundText(item)
	if grund ~= "" then
		local q = item.Qualitaet or 0
		table.insert(zeilen, grund .. (if q > 0 then string.format('  <font color="%s">(Qualität +%d %%)</font>', GRAU, q) else ""))
	end
	if item.Mods and #item.Mods > 0 then
		table.insert(zeilen, string.format('<font color="%s">─────  ◆  ─────</font>', "#7a5c34"))
		-- Erst Vorsilben (P), dann Nachsilben, ganz unten verderbte Zusatz-Eigenschaften (K)
		for _, gruppe in { "P", "S", "K" } do
			for _, mod in item.Mods do
				local g = if mod.K then "K" elseif mod.P then "P" else "S"
				if g == gruppe then
					local farbe = if mod.K then ROT elseif mod.F then BANN else BLAU
					local zeile = string.format('<font color="%s">%s</font>  <font size="11" color="%s">%s</font>',
						farbe, Items.modText(mod), GRAU, Items.tierText(mod))
					if mod.F then
						zeile ..= string.format('  <font size="11" color="%s">◆ gebannt</font>', BANN)
					end
					if erweitert and not item.Einzigartig then
						local klein, gross = Items.tierSpanne(mod.A, mod.T or 1, item.Seltenheit == 4)
						zeile ..= string.format('  <font size="11" color="%s">[%d–%d] %s</font>', GRAU, klein, gross,
							if mod.K then "verderbt" elseif mod.P then "Vorsilbe" else "Nachsilbe")
					end
					table.insert(zeilen, zeile)
				end
			end
		end
	end
	if item.V then
		table.insert(zeilen, string.format('<font color="%s"><b>VERDERBT</b></font>', ROT))
	end
	if erweitert and (item.Seltenheit or 1) >= 2 and (item.Seltenheit or 1) <= 3 then
		local vor, nach = Items.zaehlen(item)
		local s2 = item.Seltenheit
		table.insert(zeilen, string.format('<font size="12" color="%s">Vorsilben %d/%d · Nachsilben %d/%d</font>',
			GRAU, vor, Items.MaxVorsilben[s2], nach, Items.MaxNachsilben[s2]))
	end
	-- Einzigartige Boss-Items haben einen kleinen Spruch (schräg, in Bronze)
	if item.Spruch then
		table.insert(zeilen, string.format('<font color="#b07a3c"><i>„%s“</i></font>', item.Spruch))
	end
	table.insert(zeilen, string.format('<font size="12" color="%s">Wert: %d Gold</font>', GRAU, Items.wert(item)))
	if zusatz then
		table.insert(zeilen, zusatz)
	end
	return table.concat(zeilen, "\n")
end

-- Ein Kästchen für ein Item (oder leer). info = UiStil.infoKasten(...)
-- beschriftung: Text, der im leeren Kästchen steht (z. B. "Helm")
function ItemAnzeige.feld(eltern, item, groesse, beiKlick, info, beschriftung, zusatz)
	-- Ein vertieftes Kästchen: dunkel, oben ein kleiner Schatten, Rand in Seltenheitsfarbe
	local knopf = Instance.new("TextButton")
	knopf.Size = groesse
	knopf.AutoButtonColor = true
	knopf.Text = ""
	knopf.BackgroundColor3 = Color3.fromRGB(11, 10, 9)
	knopf.Parent = eltern
	UiStil.ecken(knopf, 3)
	local farbe = if item then ItemAnzeige.farbe(item) else Color3.fromRGB(62, 50, 38)
	local strich = UiStil.rahmen(knopf, farbe, if item then 1.5 else 1)
	local schatten = Instance.new("Frame")
	schatten.Size = UDim2.new(1, 0, 0, 8)
	schatten.BackgroundColor3 = Color3.new(0, 0, 0)
	schatten.BorderSizePixel = 0
	schatten.Active = false
	schatten.Parent = knopf
	local schattenVerlauf = Instance.new("UIGradient")
	schattenVerlauf.Rotation = 90
	schattenVerlauf.Transparency = NumberSequence.new(0.4, 1)
	schattenVerlauf.Parent = schatten

	if item then
		-- Schwacher Schimmer in der Seltenheitsfarbe
		local schimmer = Instance.new("Frame")
		schimmer.Size = UDim2.fromScale(1, 1)
		schimmer.BackgroundColor3 = farbe
		schimmer.BackgroundTransparency = 0.78
		schimmer.BorderSizePixel = 0
		schimmer.Active = false
		schimmer.Parent = knopf
		UiStil.ecken(schimmer, 3)
		local verlauf = Instance.new("UIGradient")
		verlauf.Rotation = -90
		verlauf.Transparency = NumberSequence.new(0, 0.8)
		verlauf.Parent = schimmer
	end
	UiStil.text(knopf, {
		Size = UDim2.new(1, -4, 1, -4),
		Position = UDim2.fromOffset(2, 2),
		Font = if item then UiStil.Schrift.Schild else UiStil.Schrift.Text,
		TextSize = if item then 12 else 10,
		TextColor3 = if item then farbe:Lerp(Color3.new(1, 1, 1), 0.2) else Color3.fromRGB(90, 80, 70),
		Text = if item then (KURZ[item.Typ] or item.Typ) else (beschriftung or ""),
	})
	if item then
		-- kleine Zahl unten rechts: das Item-Level
		UiStil.text(knopf, {
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, 0), Size = UDim2.fromOffset(20, 12),
			TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UiStil.Farben.TextLeise,
			Text = tostring(Items.il(item)),
		})
		if item.V then
			-- verderbt: kleiner roter Streifen unten
			local streifen = Instance.new("Frame")
			streifen.AnchorPoint = Vector2.new(0, 1)
			streifen.Position = UDim2.fromScale(0, 1)
			streifen.Size = UDim2.new(1, 0, 0, 3)
			streifen.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
			streifen.BorderSizePixel = 0
			streifen.Parent = knopf
		end
	end

	if info then
		knopf.MouseEnter:Connect(function()
			if item then
				info.zeigen(ItemAnzeige.text(item, zusatz, true), farbe, ItemAnzeige.kopf(item))
			elseif beschriftung then
				info.zeigen('<font color="#a0968c">(leer)</font>', nil, beschriftung)
			end
		end)
		knopf.MouseLeave:Connect(info.verstecken)
	end
	if beiKlick then
		knopf.Activated:Connect(function()
			beiKlick(item, knopf)
		end)
	end
	return knopf, strich
end

-- Ein Gitter mit Items. plaetze = wie viele Kästchen insgesamt (leere werden aufgefüllt)
-- markiert(item) -> true, wenn das Kästchen hervorgehoben werden soll (z. B. "angelegt")
function ItemAnzeige.raster(rahmen, items, plaetze, zelle, beiKlick, info, markiert)
	for _, kind in rahmen:GetChildren() do
		if not kind:IsA("UIGridLayout") then
			kind:Destroy()
		end
	end
	local gitter = rahmen:FindFirstChildOfClass("UIGridLayout")
	if not gitter then
		gitter = Instance.new("UIGridLayout")
		gitter.CellPadding = UDim2.fromOffset(3, 3)
		gitter.SortOrder = Enum.SortOrder.LayoutOrder
		gitter.Parent = rahmen
	end
	gitter.CellSize = UDim2.fromOffset(zelle, zelle)
	for i = 1, math.max(plaetze, #items) do
		local item = items[i]
		local knopf, strich = ItemAnzeige.feld(rahmen, item, UDim2.fromOffset(zelle, zelle), if item then beiKlick else nil, info)
		knopf.LayoutOrder = i
		if item and markiert and markiert(item) then
			strich.Thickness = 2.5
			UiStil.text(knopf, {
				Position = UDim2.fromOffset(2, 0), Size = UDim2.fromOffset(12, 12), TextSize = 10,
				TextColor3 = Color3.fromRGB(120, 230, 120), Font = Enum.Font.Merriweather, Text = "✓",
			})
		end
	end
end

-- Items sortieren: nach Art, dann Seltenheit (seltene zuerst), dann Stufe
local REIHENFOLGE = {}
for i, art in Items.Arten do
	REIHENFOLGE[art] = i
end
function ItemAnzeige.sortieren(liste)
	table.sort(liste, function(a, b)
		if a.Typ ~= b.Typ then
			return (REIHENFOLGE[a.Typ] or 99) < (REIHENFOLGE[b.Typ] or 99)
		end
		if (a.Seltenheit or 1) ~= (b.Seltenheit or 1) then
			return (a.Seltenheit or 1) > (b.Seltenheit or 1)
		end
		return Items.il(a) > Items.il(b)
	end)
	return liste
end

---------------------------------------------------------------------
-- WÄHRUNG
---------------------------------------------------------------------

-- Infotext einer Währung (für den Infokasten)
function ItemAnzeige.waehrungText(id, anzahl, zusatz)
	local def = Waehrung.Liste[id]
	local zeilen = { def.Text }
	if anzahl then
		table.insert(zeilen, string.format('<font color="%s">Du hast: %d</font>', GRAU, anzahl))
	end
	if zusatz then
		table.insert(zeilen, zusatz)
	end
	return table.concat(zeilen, "\n")
end

-- Ein Kästchen mit Währungs-Symbol und Stückzahl. Gibt (knopf, rand) zurück.
-- infoZusatz(id) -> Text, der im Infokasten unten dazukommt (z. B. warum es gerade nicht geht)
function ItemAnzeige.waehrungFeld(eltern, id, anzahl, groesse, info, beiKlick, infoZusatz)
	local def = Waehrung.Liste[id]
	local knopf = Instance.new("TextButton")
	knopf.Name = id
	knopf.Size = groesse
	knopf.Text = ""
	knopf.AutoButtonColor = true
	knopf.BackgroundColor3 = Color3.fromRGB(11, 10, 9)
	knopf.Parent = eltern
	UiStil.ecken(knopf, 4)
	local randFarbe = Waehrung.WertFarben[def.Wert] or def.Farbe
	local strich = UiStil.rahmen(knopf, if anzahl > 0 then randFarbe:Lerp(Color3.new(0, 0, 0), 0.35) else UiStil.Farben.BronzeDunkel, 1)
	local symbol = Waehrung.symbol(knopf, id, UDim2.fromScale(0.62, 0.62))
	symbol.Position = UDim2.fromScale(0.5, 0.44)
	if anzahl <= 0 then
		-- leer: Symbol abdunkeln (ohne CanvasGroup: dunkle Scheibe darüber)
		local schatten = Instance.new("Frame")
		schatten.Size = UDim2.fromScale(1, 1)
		schatten.BackgroundColor3 = Color3.new(0, 0, 0)
		schatten.BackgroundTransparency = 0.35
		schatten.BorderSizePixel = 0
		schatten.ZIndex = 3
		schatten.Parent = knopf
		UiStil.ecken(schatten, 4)
	end
	UiStil.text(knopf, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.new(1, -4, 0, 11),
		TextScaled = true, Font = UiStil.Schrift.Schild, TextColor3 = UiStil.Farben.TextLeise, Text = def.Kurz, ZIndex = 4,
	})
	if anzahl > 0 then
		UiStil.text(knopf, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 1), Size = UDim2.fromOffset(30, 14),
			TextSize = 13, Font = UiStil.Schrift.Fett, TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.2, Text = tostring(anzahl), ZIndex = 4,
		})
	end
	if info then
		knopf.MouseEnter:Connect(function()
			info.zeigen(ItemAnzeige.waehrungText(id, anzahl, infoZusatz and infoZusatz(id)), def.Farbe, def.Name)
		end)
		knopf.MouseLeave:Connect(info.verstecken)
	end
	if beiKlick then
		knopf.Activated:Connect(function()
			beiKlick(id, knopf)
		end)
	end
	return knopf, strich
end

return ItemAnzeige
