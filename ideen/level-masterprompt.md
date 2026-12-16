# Level-Masterprompt: Räume, Wellen, Bossraum und die neue Stadt

> Stand: 16.12.2026. Diesen Plan hat Claude für sich selbst geschrieben und danach Punkt für Punkt umgesetzt.
> Grundlage: Mareks Leitfaden `ideen/vorlage-arpg-prompt.md` (Abschnitte „Gegner & Bosse“, „Welt & Gebiete“,
> „Aussehen“) und Mareks Wunsch vom 16.12.: Level und Lobby übersichtlicher, Level heller,
> klares Leveldesign mit Räumen für einzelne Wellen und einem eigenen Bossraum.
> Vorbilder (Action-RPGs) nur als **Inspiration**: eigene Namen, eigene Formen, nichts nachgebaut.

## Auftrag (so habe ich ihn mir gestellt)

Du bist Level-Designer und Luau-Entwickler für „Aschenwacht“. Baue jedes Gebiet so um, dass man
**auf einen Blick versteht, wohin es geht und was zu tun ist**:

1. **Klare Abfolge statt offener Weg:** Vorhof → Raum 1 → Raum 2 → Raum 3 (→ Raum 4) → Vorraum mit Brunnen → Bossraum.
   Räume sind durch kurze Gänge verbunden. Jeder Raum ist von Mauern umschlossen.
2. **Ein Raum = ein Kampf in Wellen.** Wer einen Raum betritt, dem schließt sich das Tor (Fallgitter) hinter ihm.
   Die Gegner kommen in 2–3 Wellen aus roten Rissen am Rand. Ist die letzte Welle besiegt, heben sich beide Gitter,
   die Raum-Rune in der Mitte wird golden, eine kleine Belohnung fällt und der Raum wird zum Kontrollpunkt.
3. **Bossraum:** großer runder Saal mit Säulenring, Feuerschalen und erhöhtem Mittelkreis. Vorher ein ruhiger
   Vorraum mit **Brunnen** (füllt die Tränke einmal auf). Beim Betreten schließt sich das Gitter, der Boss erscheint.
4. **Lesbarkeit:** Tore leuchten **rot**, solange sie verschlossen sind, **golden**, wenn sie offen sind.
   Oben rechts zeigt eine Raumleiste den Fortschritt (◆ geschafft, ◈ aktuell, ◇ offen, Totenkopf = Boss) und die Welle.
5. **Heller, aber stimmungsvoll:** mehr Umgebungslicht, etwas Belichtung (ExposureCompensation), weniger dichter Dunst,
   in jedem Raum vier Feuerschalen in den Ecken und Fackeln an den Toren. Die Laterne an der Figur ist stärker.
   Die Gebiete behalten ihre Farbe (Dämmerung, Moor-Nacht, Höhle, Glut), nur sieht man jetzt alles.
6. **Abwechslung:** drei Raumformen (Säulenhalle, Achteck-Saal, Ruinenhof), Türen an wechselnden Stellen,
   Deko des Gebiets außen und an den Wänden, nie in den Wegen.
7. **Fair bleiben:** Wer stirbt, beginnt am letzten geschafften Raum. Der Raum, in dem man starb, setzt sich zurück.
   Gegner, die aus dem Raum fallen, werden zurückgeholt. Eine Welle endet spätestens nach 150 s.

## Die neue Stadt (Lobby)

Übersichtlich wie ein Kreuz aus Teppichen, prächtig wie eine Festhalle:

```
                 PORTALHALLE (4 Portale unter Marmorbögen)          Norden
                          ║ roter Teppich
        Händler ═══ goldenes Podest mit Feuerschale ═══ Truhe / Amboss
                          ║
                     Marmorbogen
                          ║
                      Startpunkt                                     Süden
```

- Boden aus hellem Marmor mit goldenen Einlegestreifen, rote Teppiche mit goldenem Rand als „Wege“.
- In der Mitte ein achteckiges goldenes Podest mit großer Feuerschale (das Herz der Stadt).
- Marmorbögen über dem Hauptteppich, Feuerschalen aus Gold entlang der Teppiche, Banner, Balustrade ringsum.
- Jede Station steht in ihrer eigenen Nische mit Schild: links Händler, rechts Truhe und Amboss, oben die Portale.
- Licht: warme, helle Abendsonne, leichter Dunst. Stimmungsvoll, aber klar.

## Arbeitspakete

| Block | Inhalt | Dateien |
|---|---|---|
| A | Raum-Baukasten: Mauern mit Türöffnungen, Fallgitter, Feuerschalen, Raum-Rune, Spawn-Risse | `GebietBau.luau` |
| B | Gebietsplan: Vorhof, 3–4 Wellenräume in 3 Formen, Gänge, Vorraum mit Brunnen, Bossraum | `GebietBau.luau` |
| C | Ablauf: Raum betreten → Tor zu → Wellen → Tor auf → Belohnung/Kontrollpunkt; Boss; Tod setzt Raum zurück | `Gebiete.server.luau` |
| D | Einstellungen: Räume, Wellen, Wandmaterial je Gebiet, hellere Lichtwerte | `Einstellungen.luau` |
| E | Licht: Belichtung und Helligkeit je Gebiet, stärkere Laterne, sanftere Vignette | `Stimmung.client.luau`, `Stimmung.server.luau`, `Hud.client.luau` |
| F | Raumleiste oben rechts (Räume, Welle, verbleibende Gegner) | `Raumleiste.client.luau` (neu) |
| G | Neue Stadt aus Marmor, Teppichen, Bögen, Gold | `LobbyDeko.server.luau`, Portale in `Gebiete.server.luau` |

## Regeln

- Dateien des 3D-Modell-Threads und des Sound-Threads nicht anfassen (`Modelle.luau`, `MonsterBauer.luau`, Sounds).
  Deko läuft weiter über `Modelle.dekoAufstellen`, damit echte Modelle später einfach erscheinen.
- Neue Deko-Namen für Modelle: `Saeule` (Lobby-Säule), `Statue` (Raummitte), `Brunnen`.
- Alle Zahlen zum Feintunen stehen in `Einstellungen.luau` (Abschnitt `Raeume` und je Gebiet).
- Kommentare auf Deutsch, einsteigerfreundlich.
