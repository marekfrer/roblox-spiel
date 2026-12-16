local Einstellungen = require({ _modul = "Einstellungen" })
local GebietBau = require({ _modul = "GebietBau" })
local fehler = 0
for nummer, L in Einstellungen.Level do
	local vorher = { teile = zaehler.teile, lichter = zaehler.lichter, terrain = zaehler.terrain }
	local ok, g = pcall(GebietBau.bauen, nummer, L)
	if not ok then
		print("FEHLER Gebiet " .. nummer .. ": " .. tostring(g))
		fehler += 1
	else
		local elite = 0
		for _, l in g.lager do if l.elite then elite += 1 end end
		print(string.format("Gebiet %d %-18s Form=%-5s Teile=%d Lichter=%d Terrain=%d Lager=%d (Elite %d) Kontrollpunkte=%d Schaetze=%d",
			nummer, L.Name, L.Form, zaehler.teile - vorher.teile, zaehler.lichter - vorher.lichter,
			zaehler.terrain - vorher.terrain, #g.lager, elite, g.kontrollpunkteGesamt, #g.schaetze))
		-- Plausibilität
		assert(g.start and g.arena and g.arena.mitte, "Start/Arena fehlt")
		local d = (g.start - g.arena.mitte).Magnitude
		print(string.format("   Abstand Start → Arena: %.0f Studs", d))
		for _, k in g.kontrollpunkte do assert(k.rune and k.zone and k.position, "Kontrollpunkt unvollständig") end
		for _, s in g.schaetze do assert(s.prompt, "Schatz ohne Prompt") end
		GebietBau.zuruecksetzen(g)
	end
end
print(fehler == 0 and "ALLE GEBIETE OK" or ("FEHLER: " .. fehler))
