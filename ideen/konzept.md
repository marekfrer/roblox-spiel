# Spielkonzept: Level-Roguelite (Arbeitstitel)

> Stand: 16.12.2026, zweiter Entwurf. Stellen mit **[Annahme]** sind noch nicht entschieden.
>
> **Entschieden von Marek:**
> - Einfache Spielschleife, aber Stärkerwerden soll sehr viel Spaß machen.
> - Gold und Upgrades **bleiben dauerhaft**, man geht immer wieder in die Level.
> - Es gibt **unterschiedliche Level**.
> - Erst mal **allein** spielen (Mehrspieler später).
> - Eine kleine **Lobby**, in der man alles managt (Shop, Portale zu den Leveln).

## Die Idee in drei Sätzen

1. Von einem sicheren Startplatz (der „Lobby“) aus gehst du in Level voller Monster.
2. Jedes besiegte Monster bringt Gold, das du behältst, auch wenn du stirbst, und in der Lobby in dauerhafte Upgrades steckst.
3. Mit jedem Upgrade schaffst du ein Level weiter, bis du das nächste, härtere Level freischaltest.

> Diese Mischung heißt oft **„Roguelite“**: Wie ein Roguelike geht man immer wieder neu hinein,
> aber man behält seinen Fortschritt.

## Kern-Spielschleife

```
Lobby: Upgrades kaufen  →  Level betreten  →  Monster besiegen, Gold sammeln
        ↑                                               ↓
        └──── zurück in die Lobby (gestorben ODER Level geschafft), Gold bleibt ────┘

Level geschafft?  →  nächstes Level wird freigeschaltet
```

- **Was macht der Spieler die meiste Zeit?** Kämpfen und Gold sammeln.
- **Wann hat man verloren?** Nie richtig: Stirbt man, landet man in der Lobby, das Gold bleibt. Man ist nur „noch nicht stark genug“.
- **Ziel:** Alle Level schaffen. Später: immer schwerere Level dazubauen.

## Das Wichtigste: Stärkerwerden muss sich toll anfühlen

- **Oft belohnen:** Das erste Upgrade ist schon nach 1–2 Monstern bezahlbar. Kleine Belohnungen, aber häufig.
- **Man muss es sehen:** Schadenszahlen fliegen über den Monstern hoch („-12“). Nach einem Schaden-Upgrade wird die Zahl sichtbar größer.
- **Man muss es spüren:** Wer in ein altes Level zurückgeht, zerlegt dort die Monster mit einem Schlag. Dieses „Früher war das schwer, jetzt bin ich mächtig“ ist das Ziel.
- **Die Figur verändert sich:** Mit jedem Schaden-Upgrade wird das Schwert ein Stück größer und leuchtet stärker.
- **Feiern:** Beim Kauf und beim Freischalten eines Levels ein kurzer Effekt und Sound.
- **Klare nächste Hürde:** Jedes neue Level ist etwas zu schwer, wenn man es zum ersten Mal betritt. Ein paar Upgrades später klappt es. So hat man immer ein Ziel.

## Annahmen (bitte prüfen)

- **[Annahme] Level = eigener Bereich im selben Spiel:** Die Lobby und die Level liegen nebeneinander in einer Welt, man wird per Portal hingebracht. Das ist viel einfacher als getrennte Roblox-Orte.
- **[Annahme] Ein Level = eine Arena mit 3 Wellen.** Alle Wellen besiegt → Level geschafft.
- **[Annahme] Perspektive:** Normale Roblox-Kamera (Third-Person). Kostet keine Arbeit.
- **[Annahme] Nahkampf:** Ein Schwert, mit Klick schlagen.
- **[Annahme] Speichern:** Gold, Upgrades und freigeschaltete Level werden gespeichert (Roblox *DataStore*). Dafür muss das Spiel einmal auf Roblox veröffentlicht werden (privat reicht), das erkläre ich, wenn es so weit ist.

## Stand der Umsetzung

Alle Aufgaben 1–11 und die Blöcke A–J (siehe unten) sind gebaut (16.12.). Wo was steckt:

| Datei | Was sie macht |
|---|---|
| `src/ReplicatedStorage/Einstellungen.luau` | Alle Zahlen (Schaden, Preise, Monster pro Level). Hier wird feingetunt. |
| `src/ReplicatedStorage/Upgrades.luau` | Rechnet Preise und Upgrade-Werte aus. |
| `src/ServerScriptService/Spielerdaten.server.luau` | Gold, Upgrade-Stufen, freigeschaltete Level, Speichern/Laden. |
| `src/ServerScriptService/Level.server.luau` | Baut Lobby, Portale und Arenen, steuert Wellen, Sieg und Tod. |
| `src/ServerScriptService/MonsterBauer.luau` | Bauplan für Monster: laufen, angreifen, Gold geben. |
| `src/ServerScriptService/Schwert.server.luau` | Schwert, Treffer, Schwert wächst mit Upgrades. |
| `src/ServerScriptService/Shop.server.luau` | Prüft Käufe auf dem Server. |
| `src/ServerScriptService/Effekte.luau` | Schadenszahlen und Funkeln. |
| `src/StarterPlayer/StarterPlayerScripts/Oberflaeche.client.luau` | Shop-Knöpfe, Nachrichten, Jubel beim Kauf, Inventar-Fenster, Boss-Lebensbalken. |
| `src/ServerScriptService/Kampf.luau` | Gemeinsame Kampfregeln: Schaden berechnen, Treffer, Rückstoß. |
| `src/ServerScriptService/Beute.luau` + `src/ReplicatedStorage/Inventar.luau` | Waffen mit Seltenheit erzeugen, fallen lassen, Inventar lesen/schreiben. |
| `src/ServerScriptService/Faehigkeiten.server.luau` | Wirbelschlag und Heiltrank (Server-Seite). |
| `src/ServerScriptService/Stimmung.server.luau` | Licht, Dunst und Farben (düstere Abendstimmung). |
| `src/ServerScriptService/LobbyDeko.server.luau` + `Bauhelfer.luau` | Lobby-Deko: Lagerfeuer, Ruinen, Händlerstand, Banner. |
| `src/StarterPlayer/StarterPlayerScripts/Kamera.client.luau` | Kamera über der Schulter, Figur schaut in Kamerarichtung. |
| `src/StarterPlayer/StarterPlayerScripts/Leiste.client.luau` | Fähigkeiten-Leiste (Q, E, R) und Sprung. |
| `src/ReplicatedStorage/Werte.luau`, `Items.luau`, `Passivbaum.luau`, `UiStil.luau` | Charakterwerte, Item-Eigenschaften, Passivbaum-Layout, gemeinsamer UI-Stil. |
| `src/ServerScriptService/Charakter.luau` | Werte anwenden, Erfahrung und Stufenaufstieg. |
| `.../Kugeln.client.luau`, `Inventar.client.luau`, `Passivbaum.client.luau`, `Klassenwahl.client.luau` | Lebens-/Manakugel, Inventar, Passivbaum-Fenster, Klassenwahl. |
| `.../SchwertAnimation.client.luau`, `MonsterAnimation.client.luau`, `Lobby.client.luau`, `Beute.client.luau` | Animationen: Schwung, Monster, Portale, flackernde Feuer, schwebende Beute. |

## Kleinste spielbare Version (MVP)

Nur das hier, sonst nichts:

- Eine kleine **Lobby** mit einem Shop und Portalen.
- **Zwei Level**, die sich unterscheiden (z. B. Wiese mit schwachen Monstern, Höhle mit stärkeren). Level 2 ist erst nach Level 1 offen.
- Ein Schwert, eine Sorte Monster (in Level 2 einfach stärker und andersfarbig).
- Gold pro Monster, oben rechts angezeigt.
- Zwei Upgrades: **Schaden +** und **Leben +**, deren Wirkung man deutlich sieht.
- Tod oder Level geschafft → zurück in die Lobby, Gold bleibt.
- Speichern, damit der Fortschritt auch nach dem Verlassen bleibt.

Mehr Level sind danach leicht: Ein neues Level ist im Grunde nur ein neuer Bereich mit anderen Zahlen.

## Aufgabenliste (je eine Aufgabe = ein Pull Request, in Studio testbar)

| Nr. | Aufgabe | So testest du es in Studio |
|---|---|---|
| 1 | **Gold-Anzeige:** Jeder Spieler startet mit 0 Gold. | Play drücken: Oben rechts steht „Gold: 0“. |
| 2 | **Ein Übungs-Monster:** Eine Figur mit Lebensbalken steht still auf der Wiese. | Monster ist zu sehen, Lebensbalken voll. |
| 3 | **Schwert:** Spieler bekommt ein Schwert und kann zuschlagen. | Monster schlagen: Lebensbalken sinkt. |
| 4 | **Belohnung:** Monster stirbt → verschwindet, Spieler bekommt 5 Gold. | Monster besiegen: Gold steigt auf 5. |
| 5 | **Monster wird gefährlich:** Es läuft auf dich zu und macht bei Berührung Schaden. | Stehen bleiben: dein Leben sinkt. |
| 6 | **Lobby und Level 1:** Eine Lobby mit Portal; das Portal bringt dich ins Level, dort kommen 3 Wellen Monster. Tod → zurück in die Lobby, Gold bleibt. | Durchs Portal gehen, kämpfen, sterben: du bist in der Lobby, Gold ist noch da. |
| 7 | **Shop in der Lobby:** Zwei Knöpfe „Schaden +“ und „Leben +“, kosten Gold, werden teurer. | Upgrade kaufen, ins Level: Monster sterben schneller. |
| 8 | **Stärke sichtbar machen:** Schadenszahlen, Schwert wächst mit Upgrades, Effekt beim Kauf. | Upgrade kaufen: Schwert größer, Zahlen größer, es „blitzt“. |
| 9 | **Level 2 und Freischalten:** Level 1 geschafft → Portal zu Level 2 öffnet sich. Level 2 sieht anders aus, Monster sind stärker und bringen mehr Gold. | Level 1 schaffen: zweites Portal leuchtet auf. |
| 10 | **Speichern:** Gold, Upgrades und freigeschaltete Level bleiben nach dem Verlassen erhalten. | Spielen, Stop, wieder Play: alles ist noch da. |
| 11 | **Feintuning:** Preise, Monsterstärke und Gold pro Level in `Einstellungen.luau` sammeln und so einstellen, dass Aufrüsten sich gut anfühlt. | 10 Minuten spielen: Ist jedes Upgrade lohnend? Ist Level 2 erst zu schwer, dann machbar? |

Nach Aufgabe 11 ist die MVP fertig. Dann zuerst **selbst spielen** und schauen, was Spaß macht, bevor Neues dazukommt.

## Ausbau im Action-RPG-Stil (Blockplan, 16.12.)

Marek möchte sich am Genre der düsteren Action-RPGs orientieren (Vorbild: die Stimmung von Path of Exile).
Wir übernehmen **nur Genre-Ideen** (Loot mit Seltenheiten, Fähigkeiten, Heiltränke, düstere Optik),
aber **keine Namen, Figuren, Gegenstände, Grafiken oder Musik** aus einem anderen Spiel. Alles hier ist eigenes Design.

Entschieden: **Kamera über der Schulter**, die Figur schaut immer in Kamerarichtung.

| Block | Inhalt | Status |
|---|---|---|
| A | **Aussehen & Gefühl:** Kamera über der Schulter mit Fadenkreuz, Schwert-Schwung mit Leuchtspur und Ton, Monster mit Gelenken (Lauf-, Angriffs-, Treffer-, Sterbe-Animation), Steinportale mit kreisenden Runen, düstere Lobby (Lagerfeuer, Ruinen, Händlerstand, Nebel, Abendlicht). | gebaut |
| B | **Loot mit Seltenheiten:** Monster lassen manchmal Waffen fallen (Gewöhnlich, Magisch, Selten, Legendär), jede mit eigenem Schaden-Bonus. Leuchtende Beute am Boden, einsammeln durch Drüberlaufen, Ausrüsten im Inventar, wird gespeichert. | gebaut |
| C | **Fähigkeiten & Heiltrank:** Q = Wirbelschlag (trifft alle Monster ringsum), E = Sprung nach vorne, R = Heiltrank (lädt sich durch Kills wieder auf). Leiste unten mit Abklingzeiten. | gebaut |
| D | **Mehr Gegner & Boss:** schnelle und schwere Monsterarten, am Ende jedes Levels ein Boss mit großem Lebensbalken, dazu Level 3. | gebaut |

### Zweiter Ausbau (Blöcke E–J, 16.12.)

Marek wollte, dass sich das Spiel deutlich mehr wie ein vollwertiges Action-RPG anfühlt: Klassen, Charakterstufen
mit großem Skilltree, Grundmechaniken des Genres, bessere Animationen, Hitboxen, Aussehen und UI.
Wieder gilt: **eigene Ausgestaltung**, nichts aus einem anderen Spiel übernommen.

| Block | Inhalt | Status |
|---|---|---|
| E | **Charakter:** 3 Klassen (Klingentänzer, Wächter, Runenwirker) mit eigenen Stärken, Charakterstufen durch Erfahrung (bis Stufe 40), Mana, Rüstung, kritische Treffer, Lebensraub, Angriffs- und Laufgeschwindigkeit. Alle Werte werden zentral in `Werte.luau` berechnet. | gebaut |
| F | **Ausrüstung:** 4 Plätze (Waffe, Helm, Brustpanzer, Ring). Items mit Grundwert und 0–5 zufälligen Eigenschaften je nach Seltenheit. Alte Waffen werden übernommen. | gebaut |
| G | **Großer Passivbaum:** 94 Knoten auf 5 Ringen mit 6 Bereichen und 12 Kernknoten, jede Klasse startet außen an einer anderen Stelle. 1 Punkt pro Stufe, kostenlos zurücksetzbar. | gebaut |
| H | **Elite-Monster:** magisch (blau, 1 Eigenschaft) und selten (gelb, 2 Eigenschaften): Schnell, Zäh, Wuchtig, Vampirisch, Glühend. Mehr Gold, Erfahrung und Beute. | gebaut |
| I | **Kampfgefühl:** Treffer per Hitbox-Kasten vor dem Spieler, 3er-Combo mit starkem Finale, Monster holen sichtbar aus (man kann ausweichen), Ausweichrolle mit kurzer Unverwundbarkeit, Glutgeschoss (Rechtsklick/F). | gebaut |
| J | **Aussehen & UI:** Lebens- und Manakugel, Erfahrungsleiste, einheitlicher Fensterstil, Klassenwahl, neues Inventar mit Werten, Passivbaum-Fenster, Namensschilder mit Lebensbalken über Monstern, Elite-Umrisse, kritische Treffer in Orange, Kamerawackeln, roter Rand bei Treffern, Deko und Teilchen in den Arenen. | gebaut |

**Steuerung:** Linksklick = Schwert (Combo) · Rechtsklick oder F = Glutgeschoss · Q = Wirbelschlag · E = Ausweichrolle ·
R = Heiltrank · I = Inventar · P = Passivbaum (beides in der Lobby) · Esc schließt Fenster.

### Dritter Ausbau (Blöcke K–R, geplant 16.12.)

Grundlage ist Mareks Design-Vorlage `ideen/vorlage-arpg-prompt.md`. Wir nehmen daraus Spielgefühl, Look,
HUD-Aufbau, Gegner-Seltenheiten, Loot-Aufbau, Technikregeln und Reihenfolge, bauen aber **eigene Varianten**:
eigene Namen, Klassen, Bosse und Gebiete, kein Nachbau von Sockel-Verlinkung oder einer Orb-Liste.
**Abweichung von der Vorlage:** Die Kamera bleibt über der Schulter (Mareks Entscheidung), keine feste Schrägansicht.

| Block | Inhalt | Status |
|---|---|---|
| K | **Elemente & Zustände:** Schaden ist Körper, Glut, Frost oder Sturm. Glut setzt in Brand (Schaden über Zeit), Frost verlangsamt und friert bei vollem Balken ein, Sturm lässt Ziele mehr Schaden nehmen. Wucht-Balken: volle Leiste = Monster kurz betäubt, eingefrorene oder betäubte Ziele nehmen Bonusschaden. Widerstände pro Element (max. 75 %). | geplant |
| L | **Schutzschild & Tränke:** Schutzschild als zweite Leiste über der Lebenskugel, lädt nach 3 s ohne Treffer wieder auf. Lebenstrank und Manatrank, beide laden durch Kills. Rolle auch auf Leertaste, kürzere Unverwundbarkeit, dafür ohne Abklingzeit, nur kurze Erholung. | geplant |
| M | **Eigenes Skill-System „Runensteine“:** Skills droppen als Runensteine und werden frei auf 6 Plätze gelegt (Linksklick, Rechtsklick, Q, E, R, F). Jeder Skill steigt durch Benutzung bis Stufe 10 und schaltet dabei 2 Verstärkungsplätze frei. Verstärkungen sind eigene Drops (z. B. Mehrfachgeschoss, Größerer Radius, Glutfunke, Schnelle Hand), jede pro Charakter nur einmal. Neue Skills: Frostwelle, Sturmlanze, Erdstoß, Klingenwand. | geplant |
| N | **Attribute & größerer Baum:** Kraft, Gewandtheit, Geist (Leben, Tempo/Krit, Mana/Schutzschild). Baum wächst auf ~200 Knoten mit Attribut-Knoten, großen Kernknoten und 4 Regelknoten (z. B. „Blutpreis: Skills kosten Leben statt Mana“). Zoomen und Verschieben, goldene Linien. Vierte Klasse als Mischklasse. | geplant |
| O | **Gegner & Bosse:** Packs mit Rollen (Stürmer, Fernkämpfer mit Geschossen, Rufer der Verstärkung holt), Seltenheit weiß/blau/gelb mit Namensgenerator, rote Bodenmarkierungen vor starken Angriffen. Bosse mit 2–3 Phasen, Arena schließt sich, Schadensfenster nach großen Angriffen. | geplant |
| P | **Mehr Ausrüstung & Handwerk:** Plätze Handschuhe, Stiefel, Gürtel, Amulett, 2. Ring. Eigenschaften als Vorsilben/Nachsilben mit Stufen nach Gebietsstufe. Eigene Handwerks-Materialien (z. B. Glutsplitter = Eigenschaft neu würfeln, Sternstaub = Eigenschaft hinzufügen), Zerlegen am Amboss, Truhe in der Lobby. Tooltips im neuen Stil. | geplant |
| Q | **Welt & Look:** Lobby wird Lagerstadt, Gebiete als größere Wege statt runder Arenen (Felder, Moor-Friedhof, Höhle, Glutfeste), Kontrollpunkte, Spielerlicht, Nebel, Vignette, Licht auf Geschossen, Bodenzustände (brennender Boden, Eis). Sounds je Schadensart, Loot-Klang. | geplant |
| R | **Feinschliff Kampf & HUD:** Trefferstopp bei schweren Treffern, Monster zucken und zerfallen je nach Element, Skill-Leiste mit 6 Plätzen und Abklinguhr, Leiste des anvisierten Gegners oben mittig, Gebietsname oben rechts, Buff-Symbole oben links. | geplant |

Reihenfolge: K → L → M → N → O → P → Q → R. Später (nicht in diesem Ausbau): Endgame-Weltkarte mit
Kartensteinen, Gruppenspiel, Handel, Handy-Steuerung.

## Später-Liste (bewusst noch nicht)

- Mehr Level (Wüste, Eis …) mit eigenem Aussehen
- Monster mit Fernkampf
- Weitere Item-Arten (Handschuhe, Stiefel, Amulett) und Handwerk zum Verbessern von Items
- Mehr Waffenarten (Bogen, Stab) und mehr Fähigkeiten zur Auswahl je Klasse
- Zufällige Boni innerhalb eines Laufs („wähle 1 von 3“)
- Mehrspieler: zusammen mit Freunden in die Level
- Schönere Lobby, Sounds, Effekte, Animationen
- Rangliste (Bestenliste)

## Ideen-Sammlung
- 
