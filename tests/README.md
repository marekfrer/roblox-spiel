# Tests ohne Studio

Baut alle Gebiete mit einer Attrappe der Roblox-API (Vector3, CFrame, Terrain, Instance …) und meldet
Fehler, Teile-, Licht- und Terrain-Zahlen. Studio ersetzt das nicht, findet aber Tippfehler und
nil-Fehler beim Bauen der Level.

```
python3 tests/buendeln.py . tests/test_gebiete.luau > /tmp/lauf.luau
luau /tmp/lauf.luau
```
`luau` gibt es unter github.com/luau-lang/luau (Releases, luau-ubuntu.zip bzw. luau-windows.zip).
