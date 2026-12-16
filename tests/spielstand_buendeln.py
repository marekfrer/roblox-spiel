# Aufruf: python3 tests/spielstand_buendeln.py <Repo-Ordner> > /tmp/spielstand.luau
# Baut ein Testskript: Attrappe (DataStore, Spieler, JSON) + Spielstand.luau + Testcode
import sys, os
root = sys.argv[1]
hier = os.path.dirname(os.path.abspath(__file__))
attrappe = open(os.path.join(hier, "spielstand_attrappe.luau")).read()
modul = open(os.path.join(root, "src/ServerScriptService/Spielstand.luau")).read()
test = open(os.path.join(hier, "test_spielstand.luau")).read()
print(attrappe)
print("local Spielstand = (function()\n" + modul + "\nend)()")
print(test)
