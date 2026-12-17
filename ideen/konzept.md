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

Alle Aufgaben 1–11 und die Blöcke A–R (siehe unten) sind gebaut (Stand 16.12., noch nicht in Studio getestet).
Wo was steckt:

| Datei | Was sie macht |
|---|---|
| `src/ReplicatedStorage/Einstellungen.luau` | Alle Zahlen: Klassen, Zustände, Tränke, Rolle, Drop-Chancen, Monstergruppen und Nebenpfade, die 4 Gebiete (Form, Monster, Boss, Aussehen, Licht). Hier wird feingetunt. |
| `src/ReplicatedStorage/Skills.luau` | Alle Skills (Runensteine) und Verstärkungen, Skill-Werte je Stufe. |
| `src/ReplicatedStorage/Items.luau` | Ausrüstungsplätze, Grundtypen, Eigenschaften (Vorsilben/Nachsilben), Handwerks-Materialien. |
| `src/ReplicatedStorage/Werte.luau` | Rechnet alle Charakterwerte zusammen (Klasse, Attribute, Items, Passivbaum, Regelknoten). |
| `src/ReplicatedStorage/Passivbaum.luau` | Aufbau des Passivbaums als Netz (~730 Knoten: Herzkreis mit 4 Startpunkten, 12 Speichen, 2 Querwege, 36 runde Knotengruppen mit 72 bedeutenden Knoten, 6 Regelknoten). |
| `src/ReplicatedStorage/Weltkarte.luau` | Plätze der Gebiete auf der Weltkarte, Akte (Reiter). |
| `src/ReplicatedStorage/Inventar.luau`, `UiStil.luau`, `Upgrades.luau` | Spielerdaten lesen/schreiben, gemeinsamer Fensterstil, Preise der Ausbildung. |
| `src/ServerScriptService/Spielerdaten.server.luau` | Laden/Speichern (mit Sitzungssperre und Autosave), Regeneration von Mana, Schild und Leben. |
| `src/ServerScriptService/Gebiete.server.luau` + `GebietBau.luau` | Startpunkt der Stadt, baut die 4 Gebiete als offene Landschaft mit eigener Form (Pfad, Ring, Raute, U): Hauptweg mit Monstergruppen, Nebenpfade mit Truhe/Schrein/Elite-Lager, Kontrollpunkte (Runenkreise), Trichter zur Boss-Arena mit Nebeltor. Plan: `ideen/level-masterprompt-2.md`. |
| `src/ServerScriptService/GebietDeko.luau` | Zusätzliche Deko (Fass, Busch, Banner …), Wahrzeichen (Mühle, Gruft, Kristallherz, Stollen, Esse) und Monsterlager mit Lagerfeuer. |
| `src/ServerScriptService/SkillDienst.server.luau` | Führt Skills aus, Rolle, Tränke, Leiste belegen, Verstärkungen einsetzen. |
| `src/ServerScriptService/Kampf.luau` + `Zustaende.luau` | Schadensformel, Widerstände, Rüstung, Schild, Brand/Kälte/Schock/Wucht/Gebrochen. |
| `src/ServerScriptService/MonsterBauer.luau`, `Bosse.luau`, `Gefahren.luau` | Monster mit Rollen und Seltenheit, Boss-Phasen, Geschosse und rote Bodenwarnungen. |
| `src/ServerScriptService/Beute.luau` + `ItemWuerfel.luau` | Beute würfeln und fallen lassen (Items mit Item-Level, Runensteine, Verstärkungen, Währung, Gold). |
| `src/ReplicatedStorage/Waehrung.luau`, `HandwerkRegeln.luau`, `ServerScriptService/Handwerkskunst.luau` | Währung (22 Sorten, Symbole, Drops, Splitter), Regeln und Wirkung am Amboss, Beutefilter-Einstellungen. Anleitung: [`ideen/waehrung-handwerk.md`](waehrung-handwerk.md). |
| `.../Beutefilter.client.luau`, `ServerScriptService/Beutefilter.server.luau` | Beutefilter-Fenster (Taste O), wird mitgespeichert. |
| `src/ServerScriptService/Shop.server.luau`, `Handwerk.server.luau` | Anlegen, Verkaufen, Klasse, Passivbaum, Händler, Amboss, Truhe (alles vom Server geprüft). |
| `src/ServerScriptService/Charakter.luau`, `Schwert.server.luau`, `Effekte.luau` | Werte anwenden und Stufenaufstieg, Schwert in der Hand, Funken/Ringe/Warnungen. |
| `src/ServerScriptService/Stimmung.server.luau`, `LobbyDeko.server.luau`, `Bauhelfer.luau` | Licht der Stadt, „Goldene Halle“ aus Marmor, Teppichen und Gold. Figuren: Händlerin Mirela (Westen), Schmied Brann am Amboss und Truhe (Osten), Chronistin Ysolde (nächstes Ziel, Nordwesten), Wegpunkt im Norden. Keine Portale mehr (16.12.). |
| `.../StarterPlayerScripts/Leiste.client.luau` + `Animationen.luau` | Skill-Leiste mit 6 Plätzen, alle Kampftasten, Bewegungen der Figur. |
| `.../Kugeln.client.luau`, `Hud.client.luau` | Lebens-/Manakugel mit Schutzschild, Tränke, Erfahrung; Zielanzeige, Boss-Balken, Gebietsname, Wirkungen, Vignette. |
| `.../Inventar.client.luau`, `ItemAnzeige.luau`, `Truhe.client.luau`, `Handwerk.client.luau`, `Haendler.client.luau` | Inventar mit Figur und Gitter, Item-Infokästen, Truhe, Amboss, Händler. |
| `.../Fertigkeiten.client.luau`, `Passivbaum.client.luau`, `Klassenwahl.client.luau` | Skills und Verstärkungen verwalten (G), Passivbaum mit Zoom (P), Klassenwahl. |
| `.../Weltkarte.client.luau`, `ServerScriptService/Wegpunkt.server.luau` | Weltkarte (N oder Wegpunkt-Stein in der Stadt): Wegpunkte anklicken und reisen. |
| `ReplicatedStorage/Atlas.luau`, `Karten.luau`, `ServerScriptService/Endspiel.server.luau` | ENDSPIEL nach Akt I: Atlas mit 47 Knoten, Karten (Stufe 1–16, Eigenschaften), zufällige Kartengebiete, 3 Festungen, Endboss, Atlas-Boni. Plan: `ideen/endspiel-masterprompt.md`. |
| `.../AtlasAnsicht.luau`, `KartenHud.client.luau` | Atlas im Reiter „Endspiel“ der Weltkarte (N) mit Kartenbeutel; Tafel mit Ziel/Versuchen in einer Karte. |
| `.../Kamera.client.luau`, `Stimmung.client.luau` | Schulterkamera mit Treffer-Wackeln, Licht je Gebiet und Laterne an der Figur. |
| `.../MonsterAnimation.client.luau`, `Lobby.client.luau`, `Beute.client.luau`, `Oberflaeche.client.luau` | Monster-Animationen und Zustände, Köpfe der Stadt-Figuren und Gespräch mit der Chronistin, schwebende Beute (Alt = alle Namen), Nachrichten und Menü. |
| `.../Gebietskarte.client.luau` | Kartenansicht im Gebiet (Tab): durchsichtiger Grundriss, deckt sich beim Erkunden auf, zeigt Wegpunkt, Kontrollpunkte, Truhen, Schreine, Boss-Arena und dich. |
| `.../Raumleiste.client.luau` | Leiste oben rechts: erreichte Kontrollpunkte, gefundene Nebenpfade, Boss-Arena. |
| `.../Aktionshinweise.client.luau`, `Namensschilder.client.luau` | Eigene „[F] Handeln“-Plaketten statt der Roblox-Anzeige, umgestaltete Monster-Namensschilder. |

> **UI-Überarbeitung „Eisen & Bronze“** (PR nach #11): Plan und Stilregeln stehen in
> [`ideen/ui-masterprompt.md`](ui-masterprompt.md). Aller Stil kommt aus `UiStil.luau`.

### Steuerung (ab dem dritten Ausbau)

| Taste | Was passiert |
|---|---|
| Linke / rechte Maustaste | Skill auf Platz 1 / 2 (gedrückt halten = wiederholen) |
| Q, E, R, F | Skills auf Platz 3 bis 6 |
| Leertaste | Ausweichrolle (durch Gegner hindurch) |
| 1 / 2 | Lebenstrank / Manatrank |
| X | Waffen-Set wechseln (Set I ↔ Set II, nur die Waffe des aktiven Sets zählt) |
| T | Stadtportal zurück in die Lobby |
| I / G / P | Inventar / Fertigkeiten / Passivbaum |
| N | Weltkarte (Klick auf grünen Wegpunkt = reisen) |
| F (in der Lobby) | Händler, Truhe, Amboss benutzen |
| Alt (gedrückt) | Namen aller Beute am Boden zeigen (auch ausgeblendete) |
| O | Beutefilter (welche Beute angezeigt wird) |
| Esc | Alle Fenster schließen |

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

### Dritter Ausbau (Blöcke K–R, gebaut 16.12.)

Grundlage ist Mareks Design-Vorlage `ideen/vorlage-arpg-prompt.md`. Wir nehmen daraus Spielgefühl, Look,
HUD-Aufbau, Gegner-Seltenheiten, Loot-Aufbau, Technikregeln und Reihenfolge, bauen aber **eigene Varianten**:
eigene Namen, Klassen, Bosse und Gebiete, kein Nachbau von Sockel-Verlinkung oder einer Orb-Liste.
**Abweichung von der Vorlage:** Die Kamera bleibt über der Schulter (Mareks Entscheidung), keine feste Schrägansicht.

| Block | Inhalt | Status |
|---|---|---|
| K | **Elemente & Zustände:** Schaden ist Körper, Glut, Frost oder Sturm. Glut setzt in Brand (Schaden über Zeit), Frost verlangsamt und friert bei vollem Balken ein, Sturm lässt Ziele mehr Schaden nehmen. Wucht-Balken: volle Leiste = Monster kurz betäubt, eingefrorene oder betäubte Ziele nehmen Bonusschaden. Widerstände pro Element (max. 75 %). | gebaut |
| L | **Schutzschild & Tränke:** Schutzschild als zweite Leiste über der Lebenskugel, lädt nach 3 s ohne Treffer wieder auf. Lebenstrank und Manatrank, beide laden durch Kills. Rolle auch auf Leertaste, kürzere Unverwundbarkeit, dafür ohne Abklingzeit, nur kurze Erholung. | gebaut |
| M | **Eigenes Skill-System „Runensteine“:** Skills droppen als Runensteine und werden frei auf 6 Plätze gelegt (Linksklick, Rechtsklick, Q, E, R, F). Jeder Skill steigt durch Benutzung bis Stufe 10 und schaltet dabei 2 Verstärkungsplätze frei. Verstärkungen sind eigene Drops (z. B. Mehrfachgeschoss, Größerer Radius, Glutfunke, Schnelle Hand), jede pro Charakter nur einmal. Neue Skills: Frostwelle, Sturmlanze, Erdstoß, Klingensprint, Glutwall, Kriegsruf (9 insgesamt, 13 Verstärkungen). | gebaut |
| N | **Attribute & größerer Baum:** Kraft, Gewandtheit, Geist (Leben, Tempo/Krit, Mana/Schutzschild). Baum wächst auf ~180 Knoten mit Attribut-Knoten, großen Kernknoten und 6 Regelknoten (z. B. „Blutpreis: Skills kosten Leben statt Mana“). Zoomen und Verschieben, goldene Linien. Vierte Klasse: Aschenrufer (Krieger + Glut). | gebaut |
| O | **Gegner & Bosse:** Packs mit Rollen (Stürmer, Fernkämpfer mit Geschossen, Rufer der Verstärkung holt), Seltenheit weiß/blau/gelb mit Namensgenerator, rote Bodenmarkierungen vor starken Angriffen. Bosse mit 2–3 Phasen, Arena schließt sich, Schadensfenster nach großen Angriffen. | gebaut |
| P | **Mehr Ausrüstung & Handwerk:** Plätze Handschuhe, Stiefel, Gürtel, Amulett, 2. Ring. Eigenschaften als Vorsilben/Nachsilben mit Stufen nach Gebietsstufe. Eigene Handwerks-Materialien: Funkenstaub (Seltenheit hoch), Wandelsand (neu würfeln), Runenkern (schwächste Eigenschaft ersetzen), Härteöl (Qualität), Zerlegen am Amboss, Truhe in der Lobby. Tooltips im neuen Stil. | gebaut |
| Q | **Welt & Look:** Lobby wird Lagerstadt, Gebiete als größere Wege statt runder Arenen (Felder, Moor-Friedhof, Höhle, Glutfeste), Kontrollpunkte, Spielerlicht, Nebel, Vignette, Licht auf Geschossen, Bodenzustände (brennender Boden, Eis). Klang bei wertvoller Beute; eigene Sounds je Schadensart kommen später. | gebaut |
| R | **Feinschliff Kampf & HUD:** Trefferstopp bei schweren Treffern, Monster zucken und zerfallen je nach Element, Skill-Leiste mit 6 Plätzen und Abklinguhr, Leiste des anvisierten Gegners oben mittig, Gebietsname oben rechts, Buff-Symbole oben links. | gebaut |

Reihenfolge: K → L → M → N → O → P → Q → R. Später (nicht in diesem Ausbau): Endgame-Weltkarte mit
Kartensteinen, Gruppenspiel, Handel, Handy-Steuerung.

### Vierter Ausbau: Animationen & Aussehen (Blöcke S–X, gebaut 16.12.)

Marek wollte, dass Bewegungen und Optik deutlich näher an die düsteren ARPGs herankommen
(Path of Exile 2 nur als **Stil-Inspiration**, nichts übernommen). Alles ist **prozedural per Code**
animiert (keine hochgeladenen Animationen nötig), Töne sind eingebaute Roblox-Töne.
Quellen und Lizenzen stehen in `recherche/notizen.md`.

| Block | Inhalt | Status |
|---|---|---|
| S | **Spieler-Animationen:** neues Posen-System mit Schlüsselposen (Ausholen → Schlag → Nachschwung) für den ganzen Körper, mischt sich mit Roblox' Laufanimation. Drei verschiedene Combo-Hiebe (Finale mit Ausfallschritt), Zauber mit leuchtender Hand (Stoß, Wurf, Doppelstoß, Hochreißen), Wirbel, Sprung-Erdstoß, Sprint-Stich, Kriegsruf, Purzelbaum-Rolle, Trink-Animation mit Fläschchen. Immer mit dabei: Neigung beim Laufen, Kopf folgt der Kamera, Kampfhaltung und Atmen, Zucken bei Treffern. | gebaut |
| T | **Treffer-Gefühl:** Hitstop (auch Monster frieren kurz ein), Kamerawackeln mit „Trauma“ und weichem Rauschen, Zoom-Ruck bei schweren Treffern, Trefferton je nach Wucht. Schadenszahlen nach Leitfaden aus, einschaltbar (`Einstellungen.Schadenszahlen`). | gebaut |
| U | **Monster:** Körper mit Beinen, Rumpf, Lendenschurz, Rippen, Rückenzacken. Laufzyklus, Lauerhaltung je Rolle, eigene Angriffsbewegung (Schlag, Stampfer, Wurf, Ruf, Sprung) mit zitterndem Ausholen und pulsierendem roten Umriss, Zucken vom Treffer weg, Auftauchen aus dem Boden. Tod als Ragdoll-Leiche, verkohlt zu Asche, zerspringt zu Eis oder zerplatzt. | gebaut |
| V | **Effekte (VFX):** Der Server schickt nur noch kurze Nachrichten (`Remotes/Vfx`), jedes Gerät baut den Effekt selbst: Funkenstreifen, Blut mit Flecken am Boden, Element-Treffer (Flammen, Eissplitter, Blitz), Schockwellen mit Staub, Einschläge mit Steinbrocken und glühenden Rissen, Feuerball-Explosionen, Felslinien, Stufenaufstieg mit Lichtsäule. Geschosse mit Lichtschweif, Teilchen und bewegtem Licht mit Schatten. Schwertspur feiner. | gebaut |
| W | **Welt & Licht:** Gebiete stehen auf Roblox-Terrain (verdorrtes Gras, Moorgras mit Wasserlöchern, Schiefer, Basalt mit Lavarissen), Hügel, ausgetretene Wege. Laternenpfähle mit flackerndem Licht und Schatten, Galgen, Schädelpfähle, Leichentücher. Bodennebel, Staub, Nieselregen mit Irrlichtern, Höhlensporen, Asche und Glut rund um die Kamera. Licht je Gebiet mit Sättigung, Kontrast, Dunst, Hall in der Höhle, Wolkendecke, Tiefenunschärfe. | gebaut |
| X | **Oberfläche:** Serifenschrift überall, Fenster mit Verlauf, Innenrahmen, Eckrauten, Trennlinie und Aufgeh-Animation, Knöpfe mit Metall-Verlauf und goldenem Rand unter der Maus. Kugeln mit Wellen, „Geister-Füllung“ für gerade verlorenes Leben, Herzschlag-Rand bei wenig Leben. Titelkarte beim Betreten eines Gebiets. | gebaut |

Neue Dateien: `Spielgefuehl.luau` (Hitstop-Uhr, Kamera-Trauma), `Trefferfeedback.client.luau`,
`VfxSpieler.client.luau`, `Umgebung.client.luau` (alle in StarterPlayerScripts) und `Remotes/Vfx`.
Schalter in `Einstellungen.luau` ganz oben: `Schadenszahlen`, `Hitstop`, `Kamerawackeln`, `Leichen`, `LeichenDauer`.

### Echte 3D-Modelle (16.12.)

Monster, Schwert und Deko können jetzt echte 3D-Modelle (Meshes) bekommen. Die Modelle liegen als
`.rbxm`-Dateien in `assets/modelle/Monster|Waffen|Deko`, Rojo legt sie in Studio unter **ServerStorage > Modelle**.
`src/ServerScriptService/Modelle.luau` sucht sie per Namen, entfernt alle Skripte (Schutz vor Backdoors),
skaliert und klebt sie an. Fehlt ein Modell, bleibt alles aus Bausteinen. Anleitung und Namensliste:
`ideen/3d-modelle-anleitung.md`.

### Schwert-Effekte mit Leuchtbögen (16.12.)

Nach Mareks Referenzvideo (rote Glühbögen, Bodenbruch in X-Form), komplett selbst gebaut in
`src/StarterPlayer/StarterPlayerScripts/SchwertVfx.luau`:

- **Hiebe:** glühende Sichel-Bögen (weißer Kern, roter Schein, dünne Enden) in Schlagrichtung, mit Funken.
  Finale: drei Bögen (Mitte, links, rechts) und ein kleiner Bodenbruch nach vorne.
- **Wirbelklinge:** kompletter Leuchtkreis plus schwächerer Außenring. **Klingensprint:** langer gerader
  Schnitt mit Speed-Linien und Querhieb am Ende. **Erdstoß:** senkrechter Bogen in den Boden, dann
  **Bodenbruch**: Boden bricht in X-Form auf, rote/schwarze/glühende Scherben stecken schräg im Boden
  oder fliegen hoch, prallen auf und versinken; Staub, Glut, Splitter, Lichtblitz, Kamerawackeln.
- **Treffer:** kleiner Sichel-Schnitt am Monster, Hitstop etwas länger, Bildblitz mit Bloom bei schweren Treffern.
- Leistung: Pooling (Beams, Punkte, Scherben), höchstens 280 Scherben, eigene Mini-Physik, BulkMoveTo.
- Schalter in `Einstellungen.luau`: `SchwertVfxFarbe` ("Rot" oder "Element"), `VfxMenge`, `Bildblitz`.

## Später-Liste (bewusst noch nicht)

- Mehr Level (Wüste, Eis …) mit eigenem Aussehen
- Monster mit Fernkampf
- Weitere Item-Arten (Handschuhe, Stiefel, Amulett) und Handwerk zum Verbessern von Items
- Mehr Waffenarten (Bogen, Stab) und mehr Fähigkeiten zur Auswahl je Klasse
- Zufällige Boni innerhalb eines Laufs („wähle 1 von 3“)
- Mehrspieler: zusammen mit Freunden in die Level
- Eigene Töne und Musik hochladen (die Tonliste steht oben in `VfxSpieler.client.luau`)
- Eigene Spielfigur statt bunter Avatare (dunkle Rüstung, Umhang)
- Rangliste (Bestenliste)

## Ideen-Sammlung
- 

### Modelle per Asset-ID (16.12.)
- `ModellListe.luau` nennt für Schütze, Rufer, Schildträger, Boss und 7 Deko-Stücke freie Creator-Store-Modelle.
- `Modelle.luau` lädt sie per `AssetService:LoadAssetAsync`, `ModellLader.server.luau` lädt beim Start vor.
- Voraussetzung: Spieleinstellung „Laden von Assets Dritter zulassen“. Ohne sie: Rückfall auf Bausteine.

## Weltkarte & Passivbaum-Netz (16.12.)
Nach Mareks Wunsch enger an der Genre-Vorlage (eigene Namen und Grafik, nichts übernommen):
- **Weltkarte (N, Wegpunkt-Stein in der Stadt):** gemalte Landschaft aus Frames, Reiter für Akte (Akt II/III/Endspiel noch verschlossen), grüne Wegpunkt-Medaillons, rote Boss-Zeichen, gestrichelte Goldwege, Nebel über gesperrten Gebieten, Raute „Du bist hier“. Klick reist (Remote `Reisen`). Seit 16.12. der einzige Weg in die Gebiete (Portale entfernt).
- **Passivbaum als Netz:** Herzkreis mit Startpunkten, 12 Speichen, 2 runde Querwege, 36 Knotengruppen (Kreis aus kleinen Knoten, innen 1–3 bedeutende Knoten), Regelknoten außen. Alte Spielstände bekommen ihre Punkte zurück.

## Bosskämpfe (16.12.)
Plan und Ablauf: `ideen/boss-masterprompt.md`. Daten je Boss: `ReplicatedStorage/BossDaten.luau`, Steuerung: `Bosse.luau`,
Anzeige (Intro, Boss-Leiste oben): `Bosskampf.client.luau`, einzigartige Beute: `BossBeute.luau`.
