# ARPG im Stil von Path of Exile 2 – Prompt für Roblox

Dec 16, 2026 · @Marek

## So nutzt du dieses Dokument

Dieses Dokument beschreibt Path of Exile 2 (PoE2) in Version 1.0 so genau, dass eine KI daraus ein ähnliches Roblox-Spiel bauen kann. Abschnitt 2 ist der kompakte Master-Prompt, die Abschnitte 3 bis 14 sind Detail-Prompts für je ein System.

- **Stand des Vorbilds:** PoE2 hat am 11. Dezember 2026 die Early Access verlassen und ist seitdem kostenlos spielbar. Version 1.0 schließt die Kampagne mit Akt 5 und 6 ab und hat 10 Klassen ([Patch Notes 1.0](https://www.keengamer.com/articles/guides/path-of-exile-2-poe-2-1-0-patch-notes-all-major-changes/)).
- **Reihenfolge:** Schick zuerst den Master-Prompt. Danach pro Arbeitsschritt einen Abschnitt, zum Beispiel: „Baue jetzt das Kampfsystem aus Abschnitt 4.“ Abschnitt 14 gibt die sinnvolle Reihenfolge vor.
- **Werkzeug:** Funktioniert mit dem Roblox Studio Assistant oder jeder anderen Coding-KI. Verlange Code immer als einzelne Scripts mit Speicherort (ServerScriptService, ReplicatedStorage, StarterPlayerScripts).
- **Eigener Name, eigene Assets:** Übernimm die Mechaniken, aber nicht den Namen „Path of Exile“, Logos, Figuren- und Ortsnamen, Musik oder Grafiken. Roblox entfernt Spiele, die fremdes geistiges Eigentum nutzen. Im Prompt steht deshalb der Platzhalter **\[SPIELNAME\]**.
- **Gewalt-Level:** PoE2 ist sehr blutig. Für Roblox Blut und Splatter stark reduzieren oder das Spiel über den Fragebogen zur Inhaltsreife passend einstufen.

## Master-Prompt zum Kopieren

Diesen Block schickst du als erste Nachricht an die KI. Er legt Genre, Kernsysteme, Look und Technik fest, die Details folgen in den nächsten Abschnitten.

```
Du bist ein erfahrener Roblox-Entwickler (Luau). Wir bauen zusammen [SPIELNAME], ein isometrisches Dark-Fantasy-Action-RPG, inspiriert von Path of Exile 2. Übernimm nur Mechaniken und Stimmung, keine Namen, Figuren oder Assets aus dem Vorbild.

KERN
- Kamera: feste isometrische Schrägansicht von oben (ca. 55–60° Neigung, nicht drehbar), folgt dem Spieler weich.
- Steuerung: WASD-Bewegung relativ zur Kamera, Zielen mit der Maus. Linksklick = Standardangriff, Rechtsklick und Q/E/R/T/F = Skills. Leertaste = Ausweichrolle (keine Unverwundbarkeit, aber durch Gegner hindurch). 1 = Lebenstrank, 2 = Manatrank.
- Kampf: wuchtig und bewusst statt hektisch. Jeder Skill hat eine sichtbare Aushol- und Nachlaufzeit. Gegner kündigen starke Angriffe mit Bodenmarkierungen an. Positionierung und Ausweichen entscheiden.
- Statuseffekte: Brennen, Kälte und Einfrieren, Schock, Blutung, Gift, Rüstungsbruch, Betäubungsbalken. Skills sollen sich kombinieren (erst einfrieren, dann zerschmettern).
- Skills: Skill-Gems droppen „ungeschliffen“ und werden zu einem frei wählbaren Skill. Jeder Skill hat bis zu 5 Sockel für Support-Gems, die ihn verändern (mehr Projektile, Feuerschaden, größere Fläche).
- Charakter: 4 Klassen fürs MVP (Krieger, Zauberin, Waldläufer, Hexe). Attribute Stärke, Geschick, Intelligenz. Riesiger gemeinsamer Passivbaum mit eigenem Startpunkt je Klasse, 1 Punkt pro Level. Später Spezialisierungen (Ascendancy).
- Ressourcen: Leben, Mana, Energieschild (lädt nach, wenn man kurz keinen Schaden nimmt), Spirit für Dauer-Buffs und Diener. Tränke laden sich durch Kills auf.
- Gegner: Packs aus normalen (weiß), magischen (blau) und seltenen (gelb, mit Zusatzeigenschaften) Monstern. Bosse in Arenen mit Phasen und lesbaren Angriffsmustern.
- Loot: Items fallen auf den Boden, mit farbigem Namensschild (weiß, blau, gelb, Unique orange-braun). Zufällige Eigenschaften (Präfixe und Suffixe). Gold für Händler und Umskillen, die eigentliche Währung sind Orbs, die Items verändern.
- Loop: Gebiet säubern, Loot einsammeln, Ausrüstung verbessern, nächstes gefährlicheres Gebiet, Boss. Städte als sichere Hubs mit Händlern, Wegpunkten und Truhe. Nach der Kampagne eine Endgame-Weltkarte mit Map-Items und steigenden Stufen.
- Look: dunkle, entsättigte, realistische Gothic-Welt (Moore, Ruinen, Friedhöfe, Wüste, Dschungel), Nebel, warmes Fackellicht gegen kaltes Mondlicht, kräftig leuchtende Zaubereffekte als Kontrast. UI aus dunklem Metall mit Gold-Akzenten, rote Lebenskugel unten links, blaue Manakugel unten rechts.

TECHNIK
- Server-autoritativ: Schaden, Loot und Werte berechnet nur der Server. Der Client macht Eingabe, Kamera und Effekte.
- Alles datengetrieben in ModuleScripts (Skills, Items, Affixe, Gegner), damit ich Inhalte ohne neuen Code ergänzen kann.
- Speichern mit DataStoreService inklusive Session-Lock.
- Gib jedes Script einzeln aus, mit Namen, Typ (Script, LocalScript, ModuleScript) und Speicherort.

Antworte zuerst nur mit einem Architekturplan (Ordnerstruktur, Module, RemoteEvents). Warte dann auf meinen nächsten Schritt.
```

## Kamera, Steuerung & Spielgefühl

Das Gefühl von PoE2 entsteht aus drei Dingen: einer festen isometrischen Kamera, direkter WASD-Steuerung und schweren, bewusst getimten Aktionen. Die Roblox-Werte unten sind Startwerte zum Feintunen.

**Kamera**

- Fester Blickwinkel schräg von oben, nicht drehbar, Spieler immer in der Bildmitte. Etwas näher dran als bei älteren ARPGs, damit Animationen und Gegnerdetails lesbar sind.
- Roblox: `Camera.CameraType = Scriptable`, Offset etwa `(0, 38, 24)` Studs zum HumanoidRootPart (rund 58° Neigung), `FieldOfView` 40–45, weiche zeitbasierte Nachführung.
- Kein freier Zoom, höchstens zwei feste Stufen. Kurzes Kamerawackeln (0,15 s) nur bei schweren Treffern und Boss-Slams.
- Objekte zwischen Kamera und Spieler (Bäume, Wände, Dächer) werden per Raycast halbtransparent geschaltet.

**Steuerung (PC)**

| Eingabe | Aktion |
| --- | --- |
| WASD | Bewegen, relativ zur Kamera |
| Maus | Zielrichtung, der Charakter dreht sich beim Angriff zum Cursor |
| Linksklick, Rechtsklick, Q, E, R, T, F | Skill-Slots (zweite Leiste mit gedrückter Strg-Taste) |
| Leertaste | Ausweichrolle |
| 1 / 2 | Lebenstrank / Manatrank |
| X | Zwischen zwei Waffensets wechseln |
| Alt | Namensschilder aller Items am Boden zeigen |
| Tab | Karten-Overlay über dem Spielbild |
| I / P / G | Inventar / Passivbaum / Skill-Gems |

Gamepad und Handy mitdenken: linker Stick oder virtueller Joystick zum Laufen, Skill-Buttons rechts mit Ziel-Unterstützung auf den nächsten Gegner. Auf Roblox spielt ein großer Teil der Spieler mobil.

**Spielgefühl**

- Moderates Lauftempo (WalkSpeed etwa 14). Während eines Skills bleibt der Charakter stehen oder wird stark verlangsamt, dadurch zählt jede Aktion.
- Ausweichrolle: feste Strecke von etwa 12 Studs in 0,4 s, unabhängig vom Lauftempo. Keine Abklingzeit, aber eine kurze Erholung von 0,2 s. Keine Unverwundbarkeit: Man weicht aus, weil man die Trefferzone verlässt. Man rollt durch Gegner hindurch und bricht laufende Skill-Animationen ab.
- Treffer-Feedback ohne schwebende Schadenszahlen, wie im Vorbild. Stattdessen kurzer Hitstop (30–60 ms) bei schweren Treffern, Gegner zucken zurück, Funken, Blut, ein dumpfer Sound und Lebensbalken über verletzten Gegnern.
- Tote Gegner zerplatzen bei hohem Überschussschaden, frieren zu Eis oder zerfallen zu Asche, passend zum Schadenstyp.

## Kampfsystem

Kämpfe liegen zwischen Massen-Action und Soulslike: Normale Gegner fallen in Wellen, gefährliche Gegner und Bosse verlangen Lesen, Ausweichen und Kombinieren. Der Kern ist, dass Skills Zustände erzeugen, die andere Skills ausnutzen.

**Schadensarten und Zustände** (Dauern nach Patch 1.0)

| Schadensart | Zustand | Wirkung |
| --- | --- | --- |
| Physisch | Blutung, Rüstungsbruch | Schaden über Zeit (8 s bei Monstern). Gebrochene Rüstung lässt physische Treffer voll durch, 15 s lang |
| Feuer | Entzünden | Brandschaden über 5 s |
| Kälte | Unterkühlt, Eingefroren | Verlangsamt. Einfrieren baut sich als Balken auf, eingefrorene Gegner sind handlungsunfähig |
| Blitz | Schock | Gegner erleidet mehr Schaden von allem |
| Chaos | Gift | Stapelbarer Schaden über 4 s |

**Betäubung und Wucht**

- Jeder Gegner und der Spieler haben einen versteckten Betäubungsbalken. Treffer füllen ihn, Wuchtwaffen wie Streitkolben besonders stark.
- Kurz vor voll ist das Ziel „bereit“ (sichtbares Symbol). Ein schwerer Treffer löst dann eine schwere Betäubung von etwa 2–3 s aus, das große Schadensfenster.
- Starke Aufladeangriffe treffen Betäubte, Eingefrorene oder Gebrochene mit Bonus.

**Typische Kombos, die das System tragen soll**

- Einfrieren, dann mit einem Wuchtangriff zerschmettern.
- Feuerwand ziehen, dann Projektile hindurchschießen: Sie nehmen Feuerschaden mit.
- Rüstung brechen, dann mit physischen Schlägen nachsetzen.
- Mit schnellen Schlägen Kombo-Punkte sammeln, dann einen Finisher entladen (Kampfstab-Stil).
- Mit dem Schild blocken oder parieren, dann den kurz offenen Gegner hart treffen.
- Leichen getöteter Gegner als Ressource: sprengen oder als Diener erwecken (Hexen-Stil).
- Armbrust: verschiedene Munitionsarten laden, Nachladen läuft im Hintergrund.

**Schadensformel (Vorschlag für Roblox)**

1. Grundschaden aus Waffe oder Skill-Stufe.
2. Alle „erhöhten“ Boni werden addiert, alle „mehr“-Boni einzeln multipliziert. Dieser Unterschied ist zentral für den Build-Bau.
3. Kritischer Treffer: Chance aus Waffe oder Zauber, Bonus-Schaden standardmäßig +100 %.
4. Verteidigung des Ziels: Resistenzen pro Element (Maximum 75 %), Rüstung gegen physisch nach `Rüstung / (Rüstung + 10 × Schaden)`, Ausweichen als Chance gegen Angriffe, Energieschild fängt zuerst ab.

**Tod**

In der Kampagne startet man am letzten Checkpoint neu, der Boss setzt sich zurück. Im Endgame kostet ein Tod Erfahrung, und die Map kann scheitern.

## Skills & Gem-System

Skills gehören keiner Klasse: Jeder Charakter kann jeden Skill nutzen, wenn er die passende Waffe und genug Attribute hat. Die Tiefe entsteht durch Support-Gems, die direkt in den Skill gesteckt werden.

**So funktioniert es**

1. **Ungeschliffene Skill-Gems** droppen mit einer Stufe. Beim Benutzen öffnet sich eine Liste aller Skills bis zu dieser Stufe, der Spieler wählt einen davon aus.
2. **Skill-Stufe 1–20:** Gems sammeln keine Erfahrung. Man hebt einen Skill an, indem man eine ungeschliffene Gem höherer Stufe darauf verwendet.
3. **Sockel:** Jeder Skill startet mit 2 Sockeln für Support-Gems, über seltene Juwelier-Orbs bis zu 5.
4. **Support-Gems** droppen ebenfalls ungeschliffen. Jede Support-Gem darf pro Charakter nur einmal verbaut werden, das erzwingt echte Entscheidungen.
5. **Spirit-Gems** sind Dauer-Effekte: Auren, Buffs, beschworene Diener. Sie reservieren dauerhaft Spirit statt Mana zu kosten.
6. **Meta-Gems** lösen andere Skills automatisch aus, etwa bei kritischem Treffer, beim Ausweichen oder beim Einfrieren eines Gegners.

**Regeln für Skills**

- Tags bestimmen, welche Supports passen: Angriff, Zauber, Projektil, Fläche, Nahkampf, Diener, Kriegsschrei, Totem, Falle, Aura, plus Element.
- Angriffe brauchen eine Waffenart (Bogen-Skills nur mit Bogen). Zauber gehen mit jeder Waffe, werden aber durch Stäbe, Zauberstäbe und Fokus verstärkt.
- Gem-Farbe zeigt das Attribut: rot Stärke, grün Geschick, blau Intelligenz.
- Manche Skills haben Abklingzeit oder Ladungen, die meisten kosten nur Mana.

**Beispiel-Supports fürs MVP** (eigene Namen verwenden)

| Support | Wirkung | Preis |
| --- | --- | --- |
| Mehr Projektile | +2 Projektile im Fächer | 25 % weniger Schaden pro Projektil |
| Kettenreaktion | Projektil springt auf 2 weitere Ziele | Weniger Schaden pro Sprung |
| Größere Fläche | +30 % Wirkungsradius | Höhere Manakosten |
| Glut | Wandelt einen Teil in Feuerschaden, Chance auf Entzünden | Keine |
| Schnelles Wirken | +20 % Wirkgeschwindigkeit | Weniger Schaden |
| Brutalität | Viel mehr physischer Schaden | Kein Elementarschaden mehr |

**Datenmodell für Roblox (Prompt-Vorgabe)**

```
-- ReplicatedStorage/Data/Skills.lua
Skills.Feuerbolzen = {
  tags = {"Spell", "Projectile", "Fire"},
  weapon = nil,              -- nil = jede Waffe
  attribute = "Int",
  castTime = 0.8,            -- Sekunden
  manaCost = function(level) return 5 + level * 1.5 end,
  damage = function(level) return {min = 6 + level * 4, max = 10 + level * 6} end,
  ailment = {type = "Ignite", chance = 0.25},
  projectile = {speed = 80, count = 1, pierce = 0},
  vfx = "FireBolt", sfx = "FireCast",
}

-- ReplicatedStorage/Data/Supports.lua
Supports.MehrProjektile = {
  requiresTags = {"Projectile"},
  mods = {extraProjectiles = 2, damageMore = -0.25},
}
```

## Charakterentwicklung: Klassen, Attribute, Passivbaum, Ascendancy

Ein Charakter wächst auf drei Ebenen: Klasse als Startpunkt, ein riesiger gemeinsamer Passivbaum für den Build und eine Ascendancy als späte Spezialisierung. Die Klasse legt nur fest, wo man im Baum startet, nicht welche Skills man nutzen darf.

**Attribute**

- Stärke (mehr Leben, schwere Waffen und Rüstung), Geschick (Treffsicherheit, Ausweichen, Bögen), Intelligenz (Mana, Energieschild, Zauber).
- Gems und Ausrüstung haben Attribut-Anforderungen. So zieht jeder Build in eine Richtung.

**Die 10 Klassen von PoE2 1.0** (nur als Vorlage, im eigenen Spiel umbenennen; [Quelle](https://allthings.how/path-of-exile-2-classes-ascendancies/))

| Klasse | Attribute | Waffen und Spielstil | Ascendancies |
| --- | --- | --- | --- |
| Krieger | Stärke | Streitkolben, langsame Wuchtschläge, Bodenrisse, viel Rüstung | Titan, Warbringer, Smith of Kitava |
| Zauberin | Intelligenz | Elementarzauber auf Distanz | Stormweaver, Chronomancer, Disciple of Varashta |
| Waldläufer | Geschick | Bogen, schnell und beweglich | Deadeye, Pathfinder |
| Jägerin | Geschick | Speer, wechselt zwischen Nahkampf und Wurf, Parade mit Faustschild | Amazon, Ritualist, Spirit Walker |
| Mönch | Geschick/Intelligenz | Kampfstab und Faust, Tempo und Kombos | Invoker, Acolyte of Chayula, Martial Artist |
| Söldner | Stärke/Geschick | Armbrust mit Munitionsarten, Granaten | Witchhunter, Gemling Legionnaire, Tactician |
| Hexe | Intelligenz | Untote Diener, Chaos-Zauber, Leichen | Infernalist, Blood Mage, Lich |
| Druide | Stärke/Intelligenz | Gestaltwandler, Elementarmagie | Shaman, Oracle |
| Duellant (neu) | Stärke/Geschick | Ein- und Zweihandschwerter, Kampfhaltungen | Master-at-Arms, Knight |
| Schatten (neu) | Geschick/Intelligenz | Dolche, Fallen, Tarnung, Schattenwesen | Assassin, Infiltrator |

**Passivbaum**

- Ein einziges großes Netz aus rund 1.500 Knoten, das alle Klassen teilen. Jede Klasse startet an einem anderen Rand, passend zu ihren Attributen.
- 1 Punkt pro Level (Maximum Level 100) plus Bonuspunkte aus Quests.
- Knotentypen: kleine Werte-Knoten, kleine Attribut-Knoten (Spieler wählt Stärke, Geschick oder Intelligenz), große Notables mit starken Effekten, Keystones, die Regeln ändern, und Juwelensockel.
- Einige Punkte gelten nur für ein bestimmtes Waffenset.
- Umskillen kostet Gold pro Knoten.

**Ascendancy**

- Wird in speziellen Prüfungen (Trials) freigeschaltet, eine Art Roguelite-Lauf mit eigenen Regeln. Jede geschaffte Stufe gibt 2 Punkte für einen kleinen eigenen Baum, im Vorbild insgesamt 8.
- Jede Klasse hat 2–3 Ascendancies mit eigener Fantasy, zum Beispiel Diener-Kommandant, Zeitmagier oder Schmied, der seine Waffe selbst schmiedet.

**Fürs Roblox-MVP**

4 Klassen (Stärke, Geschick, Intelligenz, eine Mischklasse), ein Baum mit 150–250 Knoten und je eine Ascendancy. Den Baum als Daten speichern (Knoten-ID, Position, Verbindungen, Effekte) und als zoombares UI mit Linien zeichnen.

## Ressourcen & Defensive: Leben, Mana, Energieschild, Spirit, Tränke, Charms

Überleben hängt von vier Ressourcen und mehreren Verteidigungsschichten ab. Ein Build muss Schaden und Defensive ausbalancieren, sonst stirbt er im Endgame.

**Ressourcen**

| Ressource | Anzeige | Verhalten |
| --- | --- | --- |
| Leben | Rote Kugel unten links | Regeneriert langsam, bei 0 stirbt man |
| Energieschild | Bläulich-weiße Schicht über der Lebenskugel | Fängt Schaden zuerst ab, lädt nach einigen Sekunden ohne Treffer schnell wieder auf |
| Mana | Blaue Kugel unten rechts | Bezahlt Skills, regeneriert stetig |
| Spirit | Zahl an der Manakugel | Fester Pool aus Quests und Ausrüstung (Zepter). Spirit-Gems reservieren ihn dauerhaft |

**Verteidigungsschichten**

- **Rüstung** (Stärke-Items) senkt physischen Schaden, wirkt gegen kleine Treffer besser als gegen große.
- **Ausweichen** (Geschick-Items) gibt eine Chance, Angriffe komplett zu vermeiden.
- **Energieschild** (Intelligenz-Items) als zweite Lebensleiste. Ausrüstungsbasen haben je einen oder zwei dieser Werte.
- **Blocken** mit Schild oder Faustschild: passive Blockchance plus aktive Schildhaltung oder Parade.
- **Resistenzen** gegen Feuer, Kälte, Blitz und Chaos, Maximum 75 %. Mit dem Kampagnenfortschritt sinken sie durch Strafen, man muss sie über Ausrüstung ausgleichen.

**Tränke (Flasks)**

- Ein Lebens- und ein Manatrank auf Taste 1 und 2. Ein Schluck heilt über etwa 3 s, Item-Eigenschaften können ihn sofort wirken lassen.
- Ladungen füllen sich durch Kills. Brunnen in Gebieten und die Stadt füllen sie komplett auf.
- Tränke sind Items mit zufälligen Eigenschaften und können verbessert werden.

**Charms**

- Kleine Utility-Items in Slots am Gürtel, seit Patch 1.0 bis zu 6. Der Gürtel bestimmt, wie viele Slots man hat.
- Sie lösen automatisch bei einer Bedingung aus, zum Beispiel: beim Einfrieren sofort auftauen, beim Feuertreffer kurz Feuerresistenz gewinnen.
- Sie verbrauchen Ladungen wie Tränke, man muss sie nie aktiv drücken.

## Gegner & Bosse

Gegner kommen in dichten Gruppen mit klaren Rollen, und ihre Seltenheit zeigt sofort, wie gefährlich sie sind. Bosse sind eigene Arenenkämpfe mit lesbaren Mustern.

**Seltenheitsstufen**

| Stufe | Erkennungszeichen | Eigenschaften |
| --- | --- | --- |
| Normal | Weißer Name | Basiswerte, sterben in Massen |
| Magisch | Blauer Name, leicht leuchtend | 1–2 Modifikatoren, etwas größer, oft in kleinen Gruppen |
| Selten | Gelber, zufällig generierter Name, farbige Aura | 3 oder mehr Modifikatoren, oft mit Gefolge, viel mehr Leben |
| Champion-Rare | Gelber Name, eigenes Aussehen | Selten mit fester Spezialmechanik, im Vorbild über 20 neue in 1.0 |
| Unique-Boss | Orange-brauner Name, Lebensbalken oben in der Mitte | Feste Identität, eigene Arena, eigener Loot |

**Modifikator-Ideen für seltene Gegner**

- Beschleunigt, extra Feuer- oder Kälteschaden, hinterlässt brennenden Boden.
- Teleportiert sich hinter den Spieler, saugt Leben ab, ist auf Distanz immun.
- Belebt gefallene Verbündete wieder, verstärkt Gegner in der Nähe, explodiert beim Tod.
- Beim Hovern zeigt die Leiste oben Name, Lebensbalken und Modifikatoren.

**Verhalten**

- Rollen im Pack: Nahkämpfer stürmen, Fernkämpfer halten Abstand, Beschwörer und Heiler bleiben hinten, Schildträger blocken frontal.
- Hinterhalte: Gegner graben sich aus dem Boden, fallen von Decken, brechen aus Kokons oder Leichenhaufen.
- Jeder starke Angriff hat eine Ausholbewegung von 0,5–1 s mit Leuchten oder Bodenriss als Warnung.

**Bosse**

- Eigene Arena. Hinter dem Spieler schließt sich ein Tor oder eine Nebelwand, davor liegt ein Checkpoint.
- Großer Lebensbalken mit Name oben mittig, 2–3 Phasen. Bei Phasenwechseln verändert sich die Arena: Boden bricht, Feuer breitet sich aus, Adds erscheinen.
- Angriffsrepertoire: Schläge in Bodenrichtung, weite Schwinger, Sprungangriffe, Projektilsalven, Flächen am Boden, Griff-Angriffe mit Animation.
- Fair, aber strafend: nach jedem großen Angriff ein kurzes Schadensfenster. Ein Treffer der schwersten Attacken kann einen schwachen Build töten.
- Im Roblox-Spiel eigene Boss-Ideen entwickeln, keine Bosse aus dem Vorbild nachbauen.

**Mengen für Roblox**

Vorbild-Gebiete haben sehr hohe Monsterdichte. Für Roblox mit 30–60 gleichzeitig aktiven Gegnern pro Spieler planen und Gegner erst beim Näherkommen spawnen.

## Loot, Items, Währung & Crafting

Loot ist der Motor des Spiels: Jedes Item ist zufällig zusammengesetzt, und die Währung besteht aus Orbs, die Items gezielt verändern. Dadurch kann fast jeder Drop wertvoll sein, entweder zum Tragen oder als Handelsware.

**Ausrüstungsslots**

Helm, Körperrüstung, Handschuhe, Stiefel, Gürtel, Amulett, 2 Ringe, Waffe plus Zweithand (Schild, Köcher, Fokus) in zwei wechselbaren Waffensets, dazu Tränke und Charms.

**Aufbau eines Items**

- **Basistyp** (z. B. Eisenhelm) mit Grundwerten: Rüstung, Ausweichen oder Energieschild, Waffenschaden, Anforderungen.
- **Item-Level** bestimmt, welche Eigenschafts-Stufen möglich sind. Bessere Stufen nur auf höheren Levels.
- **Präfixe und Suffixe**, je bis zu 3. Präfixe eher Schaden und Leben, Suffixe eher Resistenzen, Tempo, Attribute.
- **Qualität** bis 50 % (Patch 1.0), verstärkt die Grundwerte.
- **Runensockel**, in die man Runen für Zusatzwerte steckt.
- Seltene und einzigartige Items droppen unidentifiziert und werden per Schriftrolle aufgedeckt.

| Seltenheit | Farbe | Eigenschaften |
| --- | --- | --- |
| Normal | Weiß | Keine |
| Magisch | Blau | 1 Präfix und 1 Suffix |
| Selten | Gelb | Bis zu 6, zufälliger Zwei-Wort-Name |
| Unique | Orange-braun | Feste, oft regelbrechende Eigenschaften, kursiver Flavourtext |

**Am Boden**

Items springen mit kleinem Bogen aus dem Gegner und bleiben liegen. Jedes hat ein Namensschild in seiner Farbe, wertvolle Drops bekommen zusätzlich einen Lichtstrahl und einen eigenen Sound. Ein einstellbarer Loot-Filter blendet Müll aus. Loot ist pro Spieler instanziert, niemand klaut Drops.

**Orbs als Währung** (Funktionen aus dem Vorbild, im Spiel eigene Namen)

| Funktion | Wirkung |
| --- | --- |
| Verwandlung | Normal zu Magisch mit 1 Eigenschaft |
| Ergänzung | Fügt einem magischen Item eine Eigenschaft hinzu |
| Erhebung | Magisch zu Selten, plus 1 Eigenschaft |
| Alchemie | Normal direkt zu Selten mit 4 Eigenschaften |
| Erhabenheit | Fügt einem seltenen Item eine zufällige Eigenschaft hinzu |
| Chaos | Entfernt eine zufällige Eigenschaft und würfelt eine neue |
| Annullierung | Entfernt eine zufällige Eigenschaft |
| Göttlich | Würfelt nur die Zahlenwerte neu |
| Verderbnis | Unvorhersehbares Ergebnis, danach ist das Item gesperrt |
| Juwelier | Gibt einer Skill-Gem einen weiteren Support-Sockel |
| Kunsthandwerk | Fügt einem Item einen Runensockel hinzu |
| Qualitäts-Schrott | Erhöht die Qualität von Rüstung, Waffen, Gems oder Tränken |

**Weitere Systeme**

- **Gold** droppt wie Loot und bezahlt Händler, Umskillen und das Umformen von Gems zurück in ungeschliffene (neu in 1.0).
- **Zerlegen** am Werktisch macht aus Items Qualitäts-Splitter.
- **Truhe (Stash)** mit Tabs, geteilt zwischen allen Charakteren eines Accounts.
- **Handel** zwischen Spielern, Orbs sind dabei die Preiswährung. Auf Roblox über ein Handelsfenster mit doppelter Bestätigung.

**Item-Datenmodell (Prompt-Vorgabe)**

```
{
  uid = "8f2c…", base = "IronHelmet", rarity = "Rare",
  name = "Grabes Krone", ilvl = 34, quality = 12, identified = true,
  prefixes = {{id = "MaxLife", tier = 4, value = 52}},
  suffixes = {{id = "FireRes", tier = 3, value = 24}},
  runeSockets = {"IronRune"}, corrupted = false,
}
```

## Der Gameplay-Loop

Der Loop besteht aus drei ineinandergreifenden Schleifen: Jeder Kampf bringt Beute, jedes Gebiet bringt Upgrades, und jedes Upgrade öffnet schwerere Inhalte mit besserer Beute. Darüber liegt der Saison-Neustart alle 3–4 Monate.

```
KAMPF (Sekunden):     Pack entdecken -> Positionieren -> Kämpfen (Kombo, Rolle) -> Loot aufheben -> nächstes Pack
        | Beute und Erfahrung
        v
GEBIET (Minuten):     Gebiet säubern -> Boss besiegen -> Stadt (verkaufen, craften) -> Weiterreisen -> nächstes Gebiet
        | Gold, Gems, Items
        v
CHARAKTER (Stunden):  Level-Aufstieg -> Neue Gems -> Bessere Items -> Härtere Inhalte -> mehr Erfahrung und bessere Beute
```

Die innere Schleife läuft alle paar Sekunden, die mittlere alle paar Minuten, die äußere über Stunden. Jede füttert die nächste.

**Warum der Loop fesselt (Design-Regeln für den Prompt)**

- Kleine Belohnungen im Sekundentakt: Drops nach fast jedem Pack, gelegentlich ein Lichtstrahl für etwas Wertvolles.
- Seltene große Momente: ein besonderes Unique oder ein teurer Orb, über den man noch Tage redet.
- Etwa jede Stunde ein spürbarer Machtsprung: neuer Skill, starker Knoten im Baum, Ascendancy-Punkte.
- Echte Entscheidungen bei Baum, Gems und Ausrüstung, sodass kein Charakter dem anderen gleicht.
- Risiko gegen Belohnung: Map-Eigenschaften und Zusatzmechaniken machen es gefährlicher, aber lohnender.
- Der Saison-Neustart holt Spieler mit frischer Wirtschaft und neuer Mechanik zurück.

**Eine typische Session (zum Testen)**

1. In der Stadt einloggen, Truhe sortieren, Orbs auf Items anwenden.
2. Per Wegpunkt ins Gebiet oder eine Map öffnen, 5–10 Minuten säubern.
3. Boss oder Map-Boss besiegen.
4. Portal in die Stadt, verkaufen, verbessern, Passivpunkte setzen.
5. Nächstes Gebiet oder nächste Map.

## Welt, Kampagne & Endgame

Das Spiel hat zwei Phasen: eine lineare Kampagne aus Akten mit festen Gebieten und danach ein offenes Endgame auf einer Weltkarte, das man monatelang spielt. Die Kampagne bringt den Charakter auf etwa Level 60–70, das Endgame ist der eigentliche Langzeitinhalt.

**Aufbau eines Akts**

- Eine Stadt als sicherer Hub: Händler, Questgeber, Werkbank, Truhe, Wegpunkt. Keine Kämpfe, andere Spieler sichtbar.
- 10–15 Gebiete, überwiegend nacheinander verbunden, mit Seitenzweigen. Jedes Gebiet ist eine Instanz für die Gruppe (bis 6 Spieler).
- Layouts sind halb-prozedural: feste Vorlagen mit zufälligen Abschnitten, Monsterpositionen und Nebenereignissen.
- **Wegpunkte** verbinden Gebiete als Schnellreise-Netz. **Checkpoints** sind Rückkehrpunkte nach dem Tod und Schnellreise innerhalb eines Gebiets. **Portale** führen jederzeit in die Stadt und zurück.
- Nebenquests geben dauerhafte Belohnungen: Passivpunkte, Resistenzen, Spirit, Waffenset-Punkte.
- Am Ende jedes Akts ein großer Boss, danach geht es mit Story-Zwischensequenz weiter.

**Die Akte im Vorbild**

| Akt | Umgebung |
| --- | --- |
| 1 | Verregnetes Moor- und Waldland: bräunliche Felder, verfallene Dörfer, Friedhöfe, Sumpf, ein verfluchtes Herrenhaus |
| 2 | Sonnenverbrannte Wüste mit Ruinenstädten und Grabanlagen, die Stadt ist eine wandernde Karawane |
| 3 | Feuchter Dschungel, Giftsumpf und Tempelanlagen einer untergegangenen Hochkultur |
| 4 | Hafenstadt als Hub, von dort per Schiff zu verschiedenen Inseln |
| 5–6 (neu in 1.0) | Rückkehr in eine Inselstadt, Kampf gegen einen fanatischen Orden und eine uralte Bestie ([Patch Notes](https://www.keengamer.com/articles/guides/path-of-exile-2-poe-2-1-0-patch-notes-all-major-changes/)) |

Fürs Roblox-MVP reichen 3 Akte mit je 5–8 Gebieten und eigenen Schauplätzen.

**Endgame: die Weltkarte**

- Eine riesige Karte aus Knoten, anfangs im Nebel. Jeder Knoten ist eine Map, also ein zufälliges Gebiet mit Boss.
- **Map-Items** (im Vorbild Waystones) droppen mit Stufe. Eingesetzt öffnen sie einen Knoten. Ihre Eigenschaften machen die Map schwerer und lohnender, Orbs verändern sie wie Ausrüstung.
- Wer eine Map schafft, deckt die Nachbarknoten auf. Die Stufen steigen bis zum Maximum, dort warten die härtesten Gegner.
- **Atlas-Passivbaum** für das Endgame selbst, seit 1.0 mit 75 Punkten. Er steuert, welche Inhalte und Belohnungen häufiger kommen.
- **Zusatzmechaniken** tauchen in Maps auf, zum Beispiel: Risse, aus denen Monsterwellen strömen. Nebel, der Gegner und Beute steigert. Ritualaltäre, an denen man Beute gegen Gefahr eintauscht. Ausgrabungen mit Sprengladungen.
- **Pinnacle-Bosse** als Spitze, nur mit gesammelten Schlüsselfragmenten erreichbar.

**Saisons (Leagues)**

- Etwa alle 3–4 Monate startet eine neue Liga: frische Charaktere, frische Wirtschaft, eine neue Mechanik.
- Die Liga zum Start von 1.0 dreht sich um Gebietseroberung und Burgbelagerungen mit über 100 Burgen, Armeeverwaltung, drei Fraktionen und Kommandanten, die eigenständig Missionen erledigen ([Patch Notes](https://www.keengamer.com/articles/guides/path-of-exile-2-poe-2-1-0-patch-notes-all-major-changes/)).
- Nach der Saison wandern Charaktere in den dauerhaften Standard-Modus. Dazu gibt es Hardcore (ein Tod ist endgültig) und Solo Self-Found (kein Handel).

## Aussehen: Art Direction, Licht, Umgebungen, Effekte

PoE2 sieht aus wie ein düsteres, realistisch gemaltes Dark-Fantasy-Bild: entsättigte, schmutzige Umgebungen unter schwerer Atmosphäre, und darin leuchtet die Magie als einziger kräftiger Farbtupfer. Dieser Kontrast ist auch Gameplay, denn Gefahr und eigene Skills bleiben immer lesbar.

**Grundstimmung**

- Grimdark und Gothic: verfallene Dörfer, Galgen, Friedhöfe, Kult-Symbole, Leichen am Wegesrand. Die Welt wirkt alt, kalt und feindlich.
- Realistische Proportionen und Materialien, keine Comic-Optik. Alles ist abgenutzt: Rost, Moos, Risse, Schlamm, zerrissener Stoff.
- Kulturelle Vorbilder je Akt: keltisch-schottisches Moorland, nahhöstlich geprägte Wüste, mittelamerikanisch inspirierte Dschungeltempel.

**Farbpalette (Startwerte)**

| Rolle | Farbe | Hex |
| --- | --- | --- |
| Dunkelster Boden, Schatten | Fast-Schwarz mit Braunstich | #1E1B17 |
| Schlamm, Erde | Dunkles Graubraun | #4A4436 |
| Vegetation | Gedämpftes Moosgrün | #5C6650 |
| Stein, Mauern | Kaltes Steingrau | #77736A |
| Knochen, Pergament | Verblichenes Beige | #C9B99A |
| Feuer, Fackeln | Warmes Orange | #FF8A2B |
| Kälte | Eisiges Türkis | #7FE3F0 |
| Blitz | Helles Blauweiß | #BFE3FF |
| Chaos, Gift | Giftgrün mit Violett | #7CFF4F / #6A2C91 |
| Blut | Dunkles Rot | #6E0F0F |
| UI-Akzent | Mattes Gold | #B8975A |

Faustregel: Umgebung entsättigt, Effekte voll gesättigt und leuchtend.

**Licht**

- Niedrige Grundhelligkeit, starke lokale Lichtquellen: Fackeln, Kohlebecken, Laternen, Kerzen, magische Kristalle. Warmes Fackellicht steht gegen kaltes Mond- oder Himmelslicht.
- Der Spieler trägt einen schwachen Lichtradius mit sich. Projektile und Zauber werfen bewegtes Licht auf Boden und Wände, das ist ein Schlüssel für den Look.
- Bodennaher Nebel, Lichtstrahlen durch Baumkronen, Regen und nasse glänzende Flächen im Moor, Sandstaub in der Wüste, Dunst und Glühwürmchen im Dschungel.
- Jedes Gebiet hat eine feste Tageszeit für seine Stimmung, kein Tag-Nacht-Zyklus.

**Roblox-Lichteinstellungen (Prompt-Vorgabe)**

```
Lighting.Technology = Future
Lighting.Brightness = 1.2
Lighting.ClockTime = 18.3          -- Dämmerung, pro Gebiet anpassen
Lighting.Ambient = Color3.fromRGB(40, 38, 36)
Lighting.OutdoorAmbient = Color3.fromRGB(70, 66, 60)
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 1
Atmosphere: Density 0.4, Haze 2, Color (190,180,160), Decay (90,80,70)
ColorCorrection: Saturation -0.25, Contrast 0.15, TintColor (255,240,225)
Bloom: Intensity 0.6, Size 24, Threshold 1.5   -- nur helle VFX blühen
SunRays: Intensity 0.05
Fackel: PointLight Range 16, Brightness 1.5, Color (255,170,90), leichtes Flackern per Script
Spieler: PointLight Range 20, Brightness 0.6, warmweiß
Vignette: dunkles ScreenGui-Overlay an den Rändern
```

**Umgebungen**

- Der Boden ist nie leer: Steine, Wurzeln, Knochen, Holzzäune, Karren, Kerzen, Grabsteine, Pfützen, verstreute Leichen.
- Klippen, Mauern, Ruinen und dichtes Unterholz begrenzen die Wege. Gebiete wirken offen, lenken aber zum Ziel.
- Angedeutete Höhe durch Hänge, Brücken und Treppen, gekämpft wird auf einer Ebene.
- Roblox: Terrain mit Mud, Ground, Rock, Slate und dunklen MaterialVariants. Meshes mit SurfaceAppearance (PBR), Decals für Moos, Schmutz und Risse, dichte Gras- und Farn-Meshes.

**Charaktere und Gegner**

- Spieler: realistische Proportionen, Leder, Kettenhemd, rostige Platten, Fell, Kapuzen. Angelegte Ausrüstung verändert das Aussehen sichtbar.
- Roblox: ein eigener StarterCharacter mit festen Proportionen statt bunter Standard-Avatare. Rüstungsteile als Accessories, die je nach Item wechseln.
- Gegnertypen: verrottete Untote, entstellte Dorfbewohner, Wolfs- und Bestienwesen, Riesenspinnen und Insektenschwärme, Sandkreaturen, Echsenkrieger, maskierte Kultisten, Steingolems, schwebende Geister.

**Effekte (VFX)**

- Feuer: Flammen, Funken und Rauch. Blitz: zackige, flackernde Strahlen. Kälte: Kristallsplitter, Frostspuren am Boden. Chaos: grün-violetter Rauch.
- Bodenzustände: glühend brennender Boden, bläuliche Eisfläche, grüne Giftpfütze, knisterndes Schockfeld.
- Waffenschwünge mit kurzen Trails, schwere Schläge mit Bodenrissen, Staubwolke und Steinbrocken.
- Gegner zerplatzen bei hohem Schaden, frieren ein und zerspringen oder zerfallen zu Asche. Leichen bleiben liegen, weil manche Skills sie nutzen.
- Roblox: ParticleEmitter mit `LightEmission = 1` für Glühen, Beams für Blitze, Trails für Schwünge, PointLights auf Projektilen, Decals mit Ausblenden nach einigen Sekunden.

## HUD, UI & Sound

Das Interface ist schwer, ornamental und dunkel, aber im Kampf minimal: Fast alles Wichtige sitzt am unteren Bildschirmrand. Menüs öffnen sich als Panels über dem Spielbild, das Spiel läuft dahinter weiter.

**HUD-Anordnung**

| Position | Element |
| --- | --- |
| Unten links | Rote Lebenskugel mit bläulicher Energieschild-Schicht, daneben Trank- und Charm-Slots mit Ladungsbalken |
| Unten rechts | Blaue Manakugel mit Spirit-Zahl, links daneben die Skill-Leiste mit 8 Slots, Tastenkürzel und Abklingzeit-Uhr |
| Unterer Rand | Dünne Erfahrungsleiste über die ganze Breite |
| Oben links | Buffs und Debuffs als kleine Symbole, darunter Gruppenmitglieder |
| Oben rechts | Minikarte mit Gebietsname und Gebietsstufe |
| Oben mittig | Leiste des anvisierten Gegners oder Bosses mit Name, Leben und Modifikatoren |
| Im Spiel | Lebensbalken über verletzten Gegnern, Item-Namensschilder am Boden, Tab blendet eine große halbtransparente Karte über das Spielbild |

**Stil**

- Rahmen aus dunklem Eisen und gealterter Bronze, verzierte Ecken, mattgoldene Akzente, dunkle halbtransparente Flächen.
- Serifenschrift im Fantasy-Stil, auf Roblox zum Beispiel `Enum.Font.Garamond` oder `Enum.Font.Fantasy`. Beigefarbener Grundtext, Werte in Blau, Warnungen in Rot.
- Kugeln mit flüssig wirkender, leicht wabernder Füllung statt flacher Balken.

**Wichtige Panels**

- **Inventar** (rechte Bildschirmhälfte): oben die Ausrüstungs-Puppe mit allen Slots, darunter ein Raster (12 × 5). Items belegen je nach Größe mehrere Felder, eine Rüstung zum Beispiel 2 × 3.
- **Truhe** (linke Hälfte) mit Tabs.
- **Passivbaum** als Vollbild: dunkler Sternenhimmel-Hintergrund, leuchtende Knoten, Linien werden beim Freischalten golden, frei zoom- und verschiebbar.
- **Skill-Panel**: jeder Skill als Gem mit seinen Support-Sockeln, Supports per Drag-and-drop.
- **Tooltips**: Kopfzeile in Seltenheitsfarbe mit verziertem Rahmen, darunter Grundwerte, Anforderungen, Trennlinie, Eigenschaften in Blau. Uniques mit orange-brauner Kopfzeile und kursivem Flavourtext.

**Sound**

- Ambiente: Wind, Regen, Krähen, knarrendes Holz, fernes Heulen, tropfendes Wasser in Höhlen, Wüstenwind.
- Musik: sparsam und düster, Streicher, Chor und dunkle Drones. Bei Bossen deutlich intensiver.
- Kampf: schwere, körperliche Treffer. Jede Schadensart klingt anders (Knistern, Zischen, Splittern).
- Loot: wertvolle Drops und Orbs haben eigene, sofort erkennbare Klang-Signale. Das ist ein wichtiger Teil des Belohnungsgefühls.
- Roblox: SoundGroups für Musik, Effekte und Ambiente, Hall pro Gebiet über `SoundService.AmbientReverb`, 3D-Sounds mit Abstands-Abfall.

## Roblox-Umsetzung: Technik & Reihenfolge der Prompts

Bau das Spiel in 14 kleinen Schritten, jeder ein eigener Prompt mit dem passenden Abschnitt aus diesem Dokument. So bleibt der Code überschaubar und jeder Schritt ist sofort testbar.

**Architektur (an die KI weitergeben)**

```
ReplicatedStorage/
  Shared/Data/      Skills, Supports, Items, Affixe, Monster, Klassen, Passivbaum
  Shared/Modules/   DamageCalc, StatSheet, ItemRoller, Util
  Remotes/          UseSkill, Dodge, PickupItem, EquipItem, AllocatePassive, VFX …
ServerScriptService/Services/
  PlayerDataService, CombatService, SkillService, EnemyService,
  LootService, CraftingService, ZoneService, PartyService
StarterPlayerScripts/Controllers/
  CameraController, InputController, SkillController, VFXController,
  UIController, LootLabelController
ServerStorage/      Gegner-Modelle, Gebiets-Bausteine
```

**Technische Regeln**

- **Server entscheidet:** Der Client schickt nur „Skill in Slot 3 auf Position X“. Der Server prüft Abklingzeit, Mana, Reichweite und Sichtlinie, berechnet Treffer mit `GetPartBoundsInRadius` oder Raycasts und verteilt Schaden.
- **Sofortiges Gefühl:** Der Client spielt Animation und Effekt sofort ab, der Server bestätigt. Treffer-Effekte gehen per RemoteEvent an alle Spieler.
- **Projektile** als reine Mathematik auf dem Server (Position plus Geschwindigkeit pro Heartbeat, Raycast pro Schritt). Die Clients zeichnen nur die Optik.
- **Gegner** mit einfacher Zustandsmaschine: Leerlauf, Verfolgen, Ausholen, Angriff, Erholung, Tod. `AnimationController` statt Humanoid, wo möglich, und Pathfinding nur bei Bedarf.
- **StatSheet** fasst Basiswerte, Items, Passivknoten und Buffs zu den Endwerten zusammen und rechnet nur bei Änderungen neu.
- **Speichern** über ProfileStore oder DataStoreService mit `UpdateAsync` und Session-Lock. Autosave alle 3 Minuten und beim Verlassen.
- **Gebiete:** Im MVP alle Gebiete in einem Place, weit voneinander entfernt. Später Stadt als Hub-Place und Maps über TeleportService in reservierte Server für Gruppen.
- **Prozedurale Maps** aus Raum- und Gang-Bausteinen mit Andockpunkten, zusammengesetzt nach einem Seed.
- **Loot** würfelt der Server, jeder Spieler sieht nur seine eigenen Drops. Aufheben wird serverseitig geprüft.
- **Performance:** StreamingEnabled, Objekt-Pooling für Effekte, begrenzte Zahl gleichzeitiger Schatten werfender Lichter, Remotes drosseln.

**Reihenfolge**

1. Architekturplan und Ordnerstruktur (Abschnitt 2 und diese Architektur).
2. Kamera, WASD, Maus-Zielen, Ausweichrolle (Abschnitt 3).
3. Werte-System, Leben, Mana, Energieschild, HUD-Kugeln (Abschnitte 7 und 13).
4. Skill-System mit 3 Skills: Nahkampf, Projektil, Fläche (Abschnitte 4 und 5).
5. Gegner-KI mit 2 Typen, Seltenheitsstufen, Angriffswarnungen (Abschnitt 8).
6. Loot-Drops, Inventar, Ausrüstung, Tooltips (Abschnitte 9 und 13).
7. Support-Gems und Gem-Panel (Abschnitt 5).
8. Level-System und kleiner Passivbaum (Abschnitt 6).
9. Stadt, 3 Gebiete, Wegpunkte, Checkpoints, erster Boss (Abschnitte 8 und 11).
10. Speichern und Laden.
11. Orbs, Crafting, Truhe (Abschnitt 9).
12. Licht, Atmosphäre, Effekte, Sound (Abschnitte 12 und 13).
13. Endgame-Karte mit Map-Items (Abschnitt 11).
14. Gruppenspiel, Handel, Handy- und Gamepad-Steuerung.

**Vorlage für jeden Folge-Prompt**

```
Setze jetzt Schritt [N] um: [Abschnitt aus dem Dokument einfügen].
Halte dich an die Architektur aus Schritt 1 und an alle bisherigen Scripts.
Gib nur neue oder geänderte Scripts aus, jeweils mit Typ und Speicherort.
Erkläre am Ende in 3–5 Punkten, wie ich das in Roblox Studio teste.
```
