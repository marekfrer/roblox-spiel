# Aufruf: python3 tests/buendeln.py <Repo-Ordner> <Testdatei> > lauf.luau
# Baut ein Testskript: Attrappe + alle Module als Funktionen + Testcode
import sys, os
root = sys.argv[1]
test = open(sys.argv[2]).read()
mods = {
 'Bauhelfer': 'src/ServerScriptService/Bauhelfer.luau',
 'GebietBau': 'src/ServerScriptService/GebietBau.luau',
 'GebietDeko': 'src/ServerScriptService/GebietDeko.luau',
 'Einstellungen': 'src/ReplicatedStorage/Einstellungen.luau',
 'Atlas': 'src/ReplicatedStorage/Atlas.luau',
 'Karten': 'src/ReplicatedStorage/Karten.luau',
}
out = [open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "attrappe.luau")).read().replace('return true', '')]
out.append('local QUELLEN = {}\nlocal require, game')
for n, p in mods.items():
    src = open(os.path.join(root, p)).read()
    out.append(f'QUELLEN["{n}"] = function(script)\n{src}\nend')
out.append(r'''
local geladen = {}
local function marke(name) return { _modul = name } end
local ordner = setmetatable({}, { __index = function(_, n) return marke(n) end })
local scriptObj = { Parent = ordner }
local MODELLE = { dekoAufstellen = function() return nil end, holen = function() return nil end }
local UISTIL = { namensschild = function() return {} end }
require = function(m)
	local n = m._modul
	if n == "Modelle" then return MODELLE end
	if n == "UiStil" then return UISTIL end
	if geladen[n] == nil then
		assert(QUELLEN[n], "Modul fehlt in Attrappe: " .. tostring(n))
		geladen[n] = QUELLEN[n](scriptObj)
	end
	return geladen[n]
end
local RS = setmetatable({}, { __index = function(_, n)
	if n == "WaitForChild" or n == "FindFirstChild" then return function(_, x) return marke(x) end end
	return marke(n)
end })
game = { GetService = function(_, n) return RS end }
''')
out.append(test)
print('\n'.join(out))
