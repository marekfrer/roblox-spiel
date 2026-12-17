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
 'Items': 'src/ReplicatedStorage/Items.luau',
 'Waehrung': 'src/ReplicatedStorage/Waehrung.luau',
 'BossDaten': 'src/ReplicatedStorage/BossDaten.luau',
 'Bosse': 'src/ServerScriptService/Bosse.luau',
 'BossBeute': 'src/ServerScriptService/BossBeute.luau',
 'Effekte': 'src/ServerScriptService/Effekte.luau',
 'Atlas': 'src/ReplicatedStorage/Atlas.luau',
 'Karten': 'src/ReplicatedStorage/Karten.luau',
 # Skripte, die nur die Stadt bauen (für tests/test_flackern.luau)
 'LobbyDeko': 'src/ServerScriptService/LobbyDeko.server.luau',
 'Wegpunkt': 'src/ServerScriptService/Wegpunkt.server.luau',
 'Skills': 'src/ReplicatedStorage/Skills.luau',
 'Edelsteine': 'src/ReplicatedStorage/Edelsteine.luau',
 'Aufstieg': 'src/ReplicatedStorage/Aufstieg.luau',
 'Werte': 'src/ReplicatedStorage/Werte.luau',
 'Upgrades': 'src/ReplicatedStorage/Upgrades.luau',
 'Inventar': 'src/ReplicatedStorage/Inventar.luau',
 'Passivbaum': 'src/ReplicatedStorage/Passivbaum.luau',
}
out = [open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "attrappe.luau")).read().replace('return true', '')]
out.append('local QUELLEN = {}\nlocal require, game')
for n, p in mods.items():
    src = open(os.path.join(root, p)).read()
    out.append(f'QUELLEN["{n}"] = function(script)\n{src}\nend')
out.append(r'''
local geladen = {}
-- ERSATZ[name] = Attrappe für ein Modul (Testdateien füllen das, z. B. für Effekte oder Kampf)
local ERSATZ = {}
local KEIN = function() end
local function marke(name)
	return setmetatable({ _modul = name }, { __index = function(t, k)
		if k == "WaitForChild" or k == "FindFirstChild" then return function(_, x) return marke(x) end end
		if rawget(t, "_modul") == "Remotes" then return marke(k) end -- Remotes.Nachricht, Remotes.BossIntro …
		-- RemoteEvents: Senden tut im Test nichts
		if k == "FireClient" or k == "FireAllClients" or k == "Connect" then return KEIN end
		if k == "OnServerEvent" or k == "OnClientEvent" then return { Connect = KEIN } end
		return nil
	end })
end
local ordner = setmetatable({}, { __index = function(_, n) return marke(n) end })
local scriptObj = { Parent = ordner }
local MODELLE = { dekoAufstellen = function() return nil end, holen = function() return nil end }
local UISTIL = { namensschild = function() return {} end }
require = function(m)
	local n = m._modul
	if ERSATZ[n] then return ERSATZ[n] end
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
local DIENSTE = {
	TweenService = { Create = function() return { Play = KEIN } end },
	Players = { GetPlayerByUserId = function() return nil end, PlayerRemoving = { Connect = KEIN }, GetPlayers = function() return {} end },
	Debris = { AddItem = KEIN },
	HttpService = { GenerateGUID = function() return "{12345678-ABCD}" end },
}
game = { GetService = function(_, n) return DIENSTE[n] or RS end }
''')
out.append(test)
print('\n'.join(out))
