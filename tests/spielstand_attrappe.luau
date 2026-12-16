-- Attrappe für den Spielstand-Test: nachgebauter DataStore, Spieler mit Attributen, JSON, task.
-- Alles läuft ohne echte Wartezeiten ab (task.wait tut nichts, task.delay merkt sich die Aufgabe).

-- JSON (klein, reicht für Tests)
local function jsonEncode(w)
	local t = type(w)
	if t == "string" then return '"' .. w:gsub('\\', '\\\\'):gsub('"', '\\"') .. '"' end
	if t == "number" or t == "boolean" then return tostring(w) end
	if t == "nil" then return "null" end
	if #w > 0 or next(w) == nil then
		local teile = {}
		for _, v in ipairs(w) do table.insert(teile, jsonEncode(v)) end
		if next(w) == nil then return "[]" end
		return "[" .. table.concat(teile, ",") .. "]"
	end
	local teile = {}
	for k, v in pairs(w) do table.insert(teile, jsonEncode(tostring(k)) .. ":" .. jsonEncode(v)) end
	table.sort(teile)
	return "{" .. table.concat(teile, ",") .. "}"
end
local function jsonDecode(s)
	local i = 1
	local function leer() while s:sub(i, i):match("%s") do i += 1 end end
	local wert
	function wert()
		leer()
		local c = s:sub(i, i)
		if c == "{" then
			i += 1; local o = {}; leer()
			if s:sub(i, i) == "}" then i += 1; return o end
			while true do
				local k = wert(); leer(); assert(s:sub(i, i) == ":", "JSON: : erwartet"); i += 1
				o[k] = wert(); leer()
				local z = s:sub(i, i); i += 1
				if z == "}" then return o end
				assert(z == ",", "JSON: , erwartet")
			end
		elseif c == "[" then
			i += 1; local a = {}; leer()
			if s:sub(i, i) == "]" then i += 1; return a end
			while true do
				table.insert(a, wert()); leer()
				local z = s:sub(i, i); i += 1
				if z == "]" then return a end
				assert(z == ",", "JSON: , erwartet")
			end
		elseif c == '"' then
			local j = i + 1; local teile = {}
			while s:sub(j, j) ~= '"' do
				if s:sub(j, j) == "\\" then j += 1 end
				table.insert(teile, s:sub(j, j)); j += 1
			end
			i = j + 1
			return table.concat(teile)
		elseif s:sub(i, i + 3) == "true" then i += 4; return true
		elseif s:sub(i, i + 4) == "false" then i += 5; return false
		elseif s:sub(i, i + 3) == "null" then i += 4; return nil
		else
			local zahl = s:match("^-?[%d%.eE+-]+", i); i += #zahl; return tonumber(zahl)
		end
	end
	return wert()
end

local function tiefKopie(t)
	if type(t) ~= "table" then return t end
	local k = {}
	for a, b in pairs(t) do k[a] = tiefKopie(b) end
	return k
end

-- Nachgebauter DataStore: speichert Kopien, kann absichtlich Fehler werfen
local function neuerSpeicher()
	local ds = { daten = {}, fehlerNoch = 0, fehlerText = "Fehler 500 (Testfehler)", aufrufe = 0, schreibvorgaenge = 0 }
	function ds:UpdateAsync(key, f)
		self.aufrufe += 1
		if self.fehlerNoch > 0 then
			self.fehlerNoch -= 1
			error(self.fehlerText)
		end
		local neu = f(tiefKopie(self.daten[key]))
		if neu == nil then
			return tiefKopie(self.daten[key])
		end
		self.daten[key] = tiefKopie(neu)
		self.schreibvorgaenge += 1
		return tiefKopie(neu)
	end
	function ds:SetAsync(key, w)
		self.daten[key] = tiefKopie(w)
	end
	return ds
end

-- Spieler mit Attributen, Signalen und leaderstats.Gold
local function neuerSpieler(id)
	local p = { UserId = id, Name = "Spieler" .. id, Parent = {}, attr = {}, signale = {} }
	local gold = { Value = 0 }
	local stats = { FindFirstChild = function(_, n) return if n == "Gold" then gold else nil end }
	p.gold = gold
	function p:FindFirstChild(n) return if n == "leaderstats" then stats else nil end
	function p:GetAttribute(n) return self.attr[n] end
	function p:SetAttribute(n, w)
		self.attr[n] = w
		for _, f in self.signale[n] or {} do f() end
	end
	function p:GetAttributeChangedSignal(n)
		return { Connect = function(_, f)
			self.signale[n] = self.signale[n] or {}
			table.insert(self.signale[n], f)
		end }
	end
	return p
end

-- task: wait tut nichts, spawn läuft sofort, delay merkt sich die Aufgabe
local verzoegert = {}
task = {
	wait = function() end,
	spawn = function(f, ...) f(...) end,
	delay = function(s, f, ...) table.insert(verzoegert, { s = s, f = f, a = { ... } }) end,
}
local function verzoegerteAusfuehren()
	local liste = verzoegert
	verzoegert = {}
	for _, v in liste do v.f(table.unpack(v.a)) end
	return #liste
end

local warnungen = {}
warn = function(...) table.insert(warnungen, table.concat({ ... }, " ")) end

local HttpService = {
	JSONEncode = function(_, w) return jsonEncode(w) end,
	JSONDecode = function(_, s) return jsonDecode(s) end,
}
local DataStoreService = {
	GetDataStore = function() return neuerSpeicher() end,
}
game = {
	JobId = "server-A",
	GetService = function(_, n)
		if n == "HttpService" then return HttpService end
		if n == "DataStoreService" then return DataStoreService end
		error("Dienst fehlt in Attrappe: " .. n)
	end,
}
typeof = type
