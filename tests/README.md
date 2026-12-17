# Tests ohne Studio

Baut alle Gebiete mit einer Attrappe der Roblox-API (Vector3, CFrame, Terrain, Instance …) und meldet
Fehler, Teile-, Licht- und Terrain-Zahlen. Studio ersetzt das nicht, findet aber Tippfehler und
nil-Fehler beim Bauen der Level.

```
python3 tests/buendeln.py . tests/test_gebiete.luau > /tmp/lauf.luau
luau /tmp/lauf.luau
```
`luau` gibt es unter github.com/luau-lang/luau (Releases, luau-ubuntu.zip bzw. luau-windows.zip).

## Bosse
Ruft jeden Angriff jedes Bosses in jeder Phase auf (Effekte, Kampf, Monster als Attrappen), prüft Phasenwechsel,
einen Boss ohne eigenen Eintrag, die einzigartigen Items und baut die neuen Bodenwarnungen (Fächer, Ring).
```
python3 tests/buendeln.py . tests/test_bosse.luau > /tmp/bosse.luau
luau /tmp/bosse.luau
```

## Währung und Handwerk

Würfelt tausende Items, wendet alle Währungen zufällig an und prüft die Regeln
(Vorsilben/Nachsilben, Stufen passend zum Item-Level, Werte in ihrer Spanne, Splitter, Beutefilter).

```
python3 tests/handwerk_buendeln.py . > /tmp/handwerk.luau
luau /tmp/handwerk.luau
```

## Flackern (Z-Fighting)

Baut die Stadt und alle Gebiete und sucht Flächen, die in dieselbe Richtung zeigen, fast in derselben Ebene liegen
und sich überlappen (dann „buggen“ sie in Studio ineinander), außerdem flache Teile direkt auf dem Terrain-Boden.
Ein paar wenige Treffer, wo zufällig zwei Deko-Stücke nebeneinander landen, sind normal.
```
python3 tests/buendeln.py . tests/test_flackern.luau > /tmp/flackern.luau
luau /tmp/flackern.luau
```

## Spielstand (Speichern)

Spielt Laden, Speichern, Verlassen, Herunterfahren, alte Spielstände (Version 1), Fehler mit Wiederholungen,
Studio ohne API-Zugriff und die Sitzungs-Sperre mit einem nachgebauten DataStore durch.
```
python3 tests/spielstand_buendeln.py . > /tmp/spielstand.luau
luau /tmp/spielstand.luau
```

## Runensteine, Verstärkungen und Fassungen

Rechnet jeden Skill mit jeder passenden Verstärkung auf Stufe 1, 10 und 20 durch und prüft die Regeln
(Schleifen, Stufe erhöhen, Fassungsmeißel, Qualität, Familien, alte Spielstände, Drop-Würfel).

```
python3 tests/buendeln.py . tests/test_edelsteine.luau > /tmp/edel.luau
luau /tmp/edel.luau
```

## Aufstiegsklassen

Prüft alle 8 Aufstiegsklassen (Bäume, Nachbarn, Texte, Zeichnung), die Regeln zum Verteilen und dass
`Werte.berechnen` die Knoten und Mechaniken richtig einrechnet.

```
python3 tests/buendeln.py . tests/test_aufstieg.luau > /tmp/aufstieg.luau
luau /tmp/aufstieg.luau
```
