# Echte 3D-Modelle ins Spiel holen

Bisher bestehen Monster, Schwert und Deko aus einfachen Bausteinen. Ab jetzt kann jedes davon
durch ein echtes 3D-Modell (Mesh) ersetzt werden. **Fehlt ein Modell, baut das Spiel wie bisher
aus Bausteinen.** Du kannst also ein Modell nach dem anderen dazulegen, nichts geht kaputt.

## So funktioniert es (kurz)

1. Du holst ein Modell aus der **Toolbox** in Studio (oder baust es später selbst in Blender).
2. Du speicherst es als Datei (`.rbxm`) in den Ordner `assets/modelle/Monster`, `.../Waffen` oder `.../Deko`.
3. Der **Dateiname** sagt dem Spiel, wofür das Modell ist, z. B. `Moderling.rbxm` oder `Schwert.rbxm`.
4. Rojo legt die Datei automatisch in Studio unter **ServerStorage > Modelle**.
   Das Skript `Modelle.luau` holt sie dort ab, bringt sie auf die richtige Größe und baut sie ein.

## Schritt für Schritt: ein Modell aus der Toolbox holen

1. In Studio oben im Reiter **Home** (oder **Window**) auf **Toolbox** klicken.
2. Links oben **Models** wählen und suchen, z. B. `skeleton low poly`, `dark sword`, `ruin pillar`, `dead tree`.
   Achte auf einen eigenständigen, düsteren Stil. Keine Figuren oder Waffen aus bekannten Spielen nehmen.
3. Modell anklicken, es landet im **Workspace**. **Noch nicht auf Play drücken!**
4. **Auf Skripte prüfen** (siehe unten). Gefundene Skripte löschen.
5. Im **Explorer** Rechtsklick auf das Modell, **Rename**, den Namen aus der Liste unten eintragen
   (genau so geschrieben, mit Großbuchstaben und Umlauten).
6. Rechtsklick auf das Modell, **Save to File…**, als Ordner
   `Dokumente\GitHub\roblox-spiel\assets\modelle\Monster` (bzw. `Waffen` oder `Deko`) wählen, speichern.
7. Das Modell im Workspace wieder **löschen** (Entf). Rojo holt die Datei sofort nach ServerStorage.
8. Auf **Play** drücken und schauen. Fertig. Sag mir danach Bescheid, dann prüfe ich die Datei
   noch einmal auf versteckte Skripte und lade sie ins Repo hoch.

## Worauf du bei Toolbox-Modellen achten musst (Backdoors)

Manche Toolbox-Modelle enthalten versteckte **Skripte**, die fremden Leuten Zugriff auf dein Spiel geben
(eine „Backdoor“). Ein Haus oder ein Monster braucht **kein einziges Skript**.

- **Nach Skripten suchen:** Im Explorer auf den kleinen Pfeil vor dem Modell klicken und alles aufklappen.
  Alles mit einem Skript-Symbol (Script, LocalScript, ModuleScript) löschen. Skripte heißen oft
  harmlos, z. B. „Weld“, „Fix“, „Vaccine“ oder „Anti-Virus“: trotzdem löschen.
- **Lieber einfache Modelle:** Ein bis wenige MeshParts sind gut. Modelle mit hunderten Teilen,
  Sounds oder GUIs sind verdächtig und außerdem langsam.
- **Ersteller ansehen:** Modelle von bekannten Erstellern mit vielen positiven Bewertungen bevorzugen.
  Die Toolbox zeigt beim Modell, wer es gemacht hat und wie es bewertet ist.
- **Nie Plugins aus der Toolbox** installieren, nur weil ein Modell danach fragt.
- **Zusätzliche Sicherheit im Code:** `Modelle.luau` löscht beim Einbauen sowieso alle Skripte
  aus jedem Modell und schreibt eine Warnung in die Ausgabe. Und Modelle in ServerStorage laufen nie von selbst.
  Trotzdem: Skripte schon in Studio löschen, bevor du auf Play drückst.

## Liste der Namen

### Monster (Ordner `assets/modelle/Monster`)

Das Spiel sucht zuerst nach dem **Monsternamen**, dann nach der **Rolle**. Ein Modell `Stuermer.rbxm`
gilt also für alle Nahkämpfer, die kein eigenes Modell haben. Tipp: Fang mit den vier Rollen an.

| Rolle (für alle dieser Art) | Monster mit eigenem Namen |
|---|---|
| `Stuermer` (Nahkämpfer) | `Moderling`, `Moorleiche`, `Höhlengeist`, `Glutdämon` |
| `Schuetze` (Fernkämpfer) | `Knochenschleuderer`, `Irrlicht`, `Kristallspucker`, `Aschenschütze` |
| `Rufer` (ruft Verstärkung) | `Grabrufer`, `Totenglöckner`, `Glutpriester` |
| `Schildtraeger` (blockt vorne) | `Schildkriecher`, `Basaltwächter` |
| `Boss` (für alle Bosse) | `Der Erntebrecher`, `Der Moorfürst`, `Die Höhlenmutter`, `Der Glutkönig` |

Hinweise:
- Das Modell wird automatisch auf die Monstergröße gebracht und an den Körper geklebt. Es beugt sich
  beim Ausholen mit, Arme und Beine bewegen sich aber nicht einzeln (das geht erst mit eigenen Modellen
  aus Blender, das machen wir später).
- Die Farbe des Monsters gilt nicht für Modelle, Elite-Umrisse und Effekte schon.
- Läuft ein Monster rückwärts: Modell in Studio anklicken, unten in **Properties** bei **Attributes**
  auf **+** klicken, Name `Drehung`, Typ **Vector3**, Wert `0, 180, 0`. Dann erneut speichern (Schritt 6).

### Waffen (Ordner `assets/modelle/Waffen`)

| Name | Wofür |
|---|---|
| `Schwert` | Das Schwert in der Hand. Wird mit jeder Schaden-Stufe länger, wie bisher. Leuchten und Schwertspur bleiben. |

Sitzt das Schwert verkehrt herum (Spitze in der Hand): Attribut `Umdrehen`, Typ **boolean**, Haken setzen.

### Deko (Ordner `assets/modelle/Deko`)

| Name | Wo | Höhe ungefähr |
|---|---|---|
| `Saeule` | Ruinensäulen rund um die Lobby | 5–16 |
| `ToterBaum` | Lobby und Gebiete | 10–16 |
| `Zelt` | zwei Zelte im Lager der Lobby | 7 |
| `Fels`, `Grabstein`, `Zaun`, `Karren`, `Galgen`, `Schaedelpfahl`, `Leiche` | am Wegesrand der Gebiete | 1,5–12 |
| `Tropfstein`, `Kristall` | Höhle | 5–8 |
| `Basalt` | Glutfeste | 8 |

Laternen, Kerzen, Feuerschalen und Lavarisse bleiben aus Bausteinen, weil Licht und Feuer daran hängen.

### Für alle Modelle: optionale Attribute

| Attribut | Typ | Wirkung |
|---|---|---|
| `Groesse` | number | Faktor, z. B. `1.3` = 30 % größer |
| `Drehung` | Vector3 | Drehung in Grad, z. B. `0, 90, 0` |
| `Umdrehen` | boolean | nur Waffen: Griff und Spitze tauschen |

## Später: eigene Modelle aus Blender

Blender ist kostenlos (blender.org). Dort modellierst du, exportierst als `.fbx` und holst die Datei in Studio
über **Home > Import 3D**. Danach geht es ab Schritt 4 oben genauso weiter. Das zeige ich dir,
wenn die Toolbox-Modelle laufen.

## Neu: Modelle per Asset-ID laden (ohne Toolbox, 16.12.)

Statt Modelle in Studio aus der Toolbox zu ziehen, kann das Spiel sie beim Start selbst laden.
Die Liste steht in `src/ServerScriptService/ModellListe.luau` (Name → Asset-ID).

**Einmal einschalten (sonst lädt nichts):** Studio → *Datei → Spieleinstellungen → Sicherheit →
„Laden von Assets Dritter zulassen“* anschalten und speichern.

| Name | Modell im Creator Store | ID |
|---|---|---|
| `Schuetze` | Skeleton Archer (cube3D) | 122791226924662 |
| `Rufer` | Zombie necromancer 2.0 | 117869469646294 |
| `Schildtraeger` | Nomad Knight | 1661172793 |
| `Boss` | Iron Slayer Giant Edition | 3128959806 |
| `Saeule` | Broken Column (cube3D) | 97347773660840 |
| `ToterBaum` | Dead Forest Tree Model | 139664456469994 |
| `Grabstein` | Gravestones | 13809675550 |
| `Fels` | Rock realistic (bemoost) | 9217425479 |
| `Zelt` | Medieval Pelt Tent | 834305317 |
| `Galgen` | Gallows | 98518613582138 |
| `Kristall` | Ice Crystal (cube3D) | 132757970707421 |
| `Statue` | Knight statue | 4894007428 |
| `Brunnen` | Medieval Fountain | 5173083107 |

Regeln:
- Eine eigene `.rbxm`-Datei mit demselben Namen in `assets/modelle` gewinnt immer.
- Alle Skripte im geladenen Modell werden gelöscht (Roblox schaltet sie beim Laden zusätzlich ab).
- Schlägt das Laden fehl, steht in der Ausgabe eine `[Modelle]`-Warnung und das Spiel baut aus Bausteinen.
- Gefällt ein Modell nicht: Zeile in `ModellListe.luau` löschen oder andere ID eintragen.
  Steht es schief oder rückwärts: `Drehung = Vector3.new(0, 180, 0)` in die Zeile schreiben,
  zu klein/groß: `Groesse = 1.3`.

## Echte Gegner je Gebiet (16.12. abends)

Jedes Monster und jeder Boss hat jetzt einen eigenen Eintrag in `ModellListe.luau` (Abschnitt `Monster`,
Schlüssel = Monstername aus `Einstellungen.luau`). Fehlt einer, gilt die Rolle (`Schuetze`, `Rufer`, …).

- **Bewegung:** Hat ein Modell Roblox-Glieder (R15: `LeftUpperArm` …, R6: `Left Arm` …), werden Arme,
  Beine und Kopf an die Glieder des Monsters geklebt. Waffen und Helme folgen dem Glied, an dem sie hängen.
  So laufen, schlagen und zaubern die Modelle mit (MonsterAnimation). Modelle ohne Glieder (Spinne, Golem)
  wippen und beugen sich nur mit dem Rumpf.
- **Elite:** Elite-Monster bekommen einen leuchtenden Umriss in ihrer Namensfarbe (blau = magisch, gold = selten).
- In der Ausgabe zeigt jedes geladene Modell `[Modelle] "…" aus dem Creator Store geladen`.
