# Aufruf: python3 tests/handwerk_buendeln.py . > /tmp/handwerk.luau   dann: luau /tmp/handwerk.luau
# Prüft Währung, Handwerk, Item-Level/Stufen und Beutefilter ohne Studio (tausende Zufalls-Items).
import sys, os
root = sys.argv[1] if len(sys.argv) > 1 else '.'
mods = {
 'Einstellungen': 'src/ReplicatedStorage/Einstellungen.luau',
 'Items': 'src/ReplicatedStorage/Items.luau',
 'Waehrung': 'src/ReplicatedStorage/Waehrung.luau',
 'HandwerkRegeln': 'src/ReplicatedStorage/HandwerkRegeln.luau',
 'ItemWuerfel': 'src/ServerScriptService/ItemWuerfel.luau',
 'Handwerkskunst': 'src/ServerScriptService/Handwerkskunst.luau',
}
out = ['local QUELLEN = {}']
for n, p in mods.items():
    out.append('QUELLEN["%s"] = [=====[%s]=====]' % (n, open(os.path.join(root, p)).read()))
out.append(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'test_handwerk.luau')).read())
print('\n'.join(out))
