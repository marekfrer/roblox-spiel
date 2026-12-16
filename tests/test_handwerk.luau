-- test_handwerk.luau: wird von tests/handwerk_buendeln.py mit den Modulen zusammengebaut.
-- Attrappen für Roblox
local function farbe(r,g,b) local c = {R=r,G=g,B=b}; function c:Lerp(o,t) return farbe(r+(o.R-r)*t, g+(o.G-g)*t, b+(o.B-b)*t) end; return c end
Color3 = { fromRGB = function(r,g,b) return farbe(r/255,g/255,b/255) end, new = function(r,g,b) return farbe(r or 0,g or 0,b or 0) end }
local function enumProxy(pfad) return setmetatable({}, { __index = function(_, k) return enumProxy(pfad .. "." .. k) end, __tostring = function() return pfad end }) end
Enum = enumProxy("Enum")
Vector3 = { new = function(x,y,z) return {X=x,Y=y,Z=z} end }
NumberSequence = { new = function() return {} end }
ColorSequence = { new = function() return {} end }
UDim2 = { fromScale = function() return {} end, fromOffset = function() return {} end, new = function() return {} end }
Random = { new = function() return { NextInteger = function(_, a, b) return math.random(a, b) end, NextNumber = function(_, a, b) a = a or 0; b = b or 1; return a + (b - a) * math.random() end } end }
local geladen = {}
local function modulProxy(name) return { __modul = name } end
local wurzel = setmetatable({}, { __index = function(_, k) return modulProxy(k) end })
local HttpService = { GenerateGUID = function() return "{" .. tostring(math.random(10000000, 99999999)) .. "XXXX}" end }
game = { GetService = function(_, name) if name == "HttpService" then return HttpService end; return wurzel end }
function require(proxy)
	local name = proxy.__modul
	if geladen[name] then return geladen[name] end
	local f = assert(loadstring(QUELLEN[name], name))
	local env = setmetatable({ script = { Parent = wurzel }, require = require }, { __index = getfenv(1) })
	setfenv(f, env)
	geladen[name] = f()
	return geladen[name]
end

local Items = require(modulProxy("Items"))
local Waehrung = require(modulProxy("Waehrung"))
local ItemWuerfel = require(modulProxy("ItemWuerfel"))
local Handwerkskunst = require(modulProxy("Handwerkskunst"))
local Regeln = require(modulProxy("HandwerkRegeln"))

local fehler = 0
local function pruefe(bed, text) if not bed then fehler += 1; if fehler < 25 then print("FEHLER: " .. text) end end end

local function invarianten(item, ort)
	local vor, nach = Items.zaehlen(item)
	local s = item.Seltenheit
	pruefe(vor <= Items.MaxVorsilben[s], ort .. " zu viele Vorsilben " .. vor .. " s=" .. s)
	pruefe(nach <= Items.MaxNachsilben[s], ort .. " zu viele Nachsilben " .. nach .. " s=" .. s)
	local arten = {}
	for _, m in item.Mods do
		pruefe(not arten[m.A], ort .. " doppelte Eigenschaft " .. m.A)
		arten[m.A] = true
		pruefe(table.find(Items.Mods[m.A].Arten, item.Typ) ~= nil, ort .. " Eigenschaft passt nicht " .. m.A .. " auf " .. item.Typ)
		pruefe(m.T >= 1 and m.T <= Items.tierAnzahl(m.A), ort .. " Stufe falsch " .. m.A .. " T" .. m.T)
		if not item.V then
			pruefe(m.T <= Items.maxTier(m.A, Items.il(item)), ort .. " Stufe zu hoch für IL " .. m.A)
			local a, b = Items.tierSpanne(m.A, m.T, s == 4)
			pruefe(m.W >= a and m.W <= b, ort .. string.format(" Wert außerhalb %s %d [%d-%d]", m.A, m.W, a, b))
		end
		pruefe(m.W >= 1, ort .. " Wert < 1")
	end
end

local zaehler = {}
for durchgang = 1, 3000 do
	local stufe = math.random(1, 4)
	local item = ItemWuerfel.item(stufe, nil, nil, Items.itemLevel(stufe, math.random() < 0.2, Random.new()))
	invarianten(item, "Drop")
	for schritt = 1, 30 do
		local id = Waehrung.Reihenfolge[math.random(1, #Waehrung.Reihenfolge)]
		local grund = Regeln.pruefen(item, id)
		local ok, text, weg = Handwerkskunst.anwenden(item, id)
		pruefe(ok == (grund == nil), "pruefen und anwenden uneinig bei " .. id)
		if ok then
			zaehler[id] = (zaehler[id] or 0) + 1
			pruefe(type(text) == "string", "kein Text " .. id)
			if weg then break end
			invarianten(item, id)
		end
	end
	local z = Handwerkskunst.zerlegen(item)
	for k, v in z do pruefe(Waehrung.Liste[k] ~= nil and v > 0, "Zerlegen gibt Unbekanntes " .. k) end
end
for _, id in Waehrung.Reihenfolge do
	if not Waehrung.Liste[id].Splitter then
		pruefe((zaehler[id] or 0) > 0, "nie angewendet: " .. id)
	end
end
-- Einzigartige Boss-Items: nur Qualität
local einz = ItemWuerfel.item(2, 4, "Waffe", 20)
einz.Einzigartig = true
pruefe(Regeln.pruefen(einz, "Segensperle") ~= nil, "Einzigartig: Segensperle müsste gesperrt sein")
pruefe(Regeln.pruefen(einz, "Haerteoel") == nil, "Einzigartig: Härteöl müsste gehen")
-- Splitter
local b = { Funkensplitter = 23, Kronsplitter = 9 }
local neu = Waehrung.zusammensetzen(b)
pruefe(b.Funkensplitter == 3 and b.Funkenstaub == 2 and b.Kronsplitter == 9 and #neu == 1, "Splitter zusammensetzen")
-- Filter
local f = table.clone(Waehrung.FilterStandard)
f.Selt1 = false; f.GoldMin = 20; f.Waehrung1 = false
pruefe(not Waehrung.zeigt(f, "Item", { Seltenheit = 1 }), "Filter weiß")
pruefe(Waehrung.zeigt(f, "Item", { Seltenheit = 3, IL = 1 }), "Filter gelb")
pruefe(not Waehrung.zeigt(f, "Gold", { Gold = 5 }), "Filter Gold")
pruefe(not Waehrung.zeigt(f, "Waehrung", { Wert = 1 }), "Filter Währung 1")
pruefe(Waehrung.zeigt(f, "Waehrung", { Wert = 4 }), "Filter Währung 4")
pruefe(Waehrung.zeigt(f, "Rune", {}), "Filter Rune")
-- Drop-Würfel
local r = Random.new()
local h = {}
for i = 1, 20000 do local id = Waehrung.wuerfeln(math.random(1, 4), r); h[id] = (h[id] or 0) + 1 end
local zeile = {}
for _, id in Waehrung.Reihenfolge do table.insert(zeile, id .. "=" .. (h[id] or 0)) end
print(table.concat(zeile, " "))
-- Beispiel-Item
local it = ItemWuerfel.item(4, 3, "Waffe", 60)
for _, m in it.Mods do print(Items.modText(m), Items.tierText(m)) end
print("Fehler gesamt:", fehler)
if fehler > 0 then error("Test fehlgeschlagen") end
