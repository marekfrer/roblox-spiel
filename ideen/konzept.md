# Spielkonzept: Level-Roguelite (Arbeitstitel)

> Stand: 16.12.2026, zweiter Entwurf. Stellen mit **[Annahme]** sind noch nicht entschieden.
>
> **Entschieden von Marek:**
> - Einfache Spielschleife, aber Stärkerwerden soll sehr viel Spaß machen.
> - Gold und Upgrades **bleiben dauerhaft**, man geht immer wieder in die Level.
> - Es gibt **unterschiedliche Level**.
> - Erst mal **allein** spielen (Mehrspieler später).

## Die Idee in drei Sätzen

1. Von einem sicheren Startplatz (der „Basis“) aus gehst du in Level voller Monster.
2. Jedes besiegte Monster bringt Gold, das du behältst, auch wenn du stirbst, und in der Basis in dauerhafte Upgrades steckst.
3. Mit jedem Upgrade schaffst du ein Level weiter, bis du das nächste, härtere Level freischaltest.

> Diese Mischung heißt oft **„Roguelite“**: Wie ein Roguelike geht man immer wieder neu hinein,
> aber man behält seinen Fortschritt.

## Kern-Spielschleife

```
Basis: Upgrades kaufen  →  Level betreten  →  Monster besiegen, Gold sammeln
        ↑                                               ↓
        └──── zurück in die Basis (gestorben ODER Level geschafft), Gold bleibt ────┘

Level geschafft?  →  nächstes Level wird freigeschaltet
```

- **Was macht der Spieler die meiste Zeit?** Kämpfen und Gold sammeln.
- **Wann hat man verloren?** Nie richtig: Stirbt man, landet man in der Basis, das Gold bleibt. Man ist nur „noch nicht stark genug“.
- **Ziel:** Alle Level schaffen. Später: immer schwerere Level dazubauen.

## Das Wichtigste: Stärkerwerden muss sich toll anfühlen

- **Oft belohnen:** Das erste Upgrade ist schon nach 1–2 Monstern bezahlbar. Kleine Belohnungen, aber häufig.
- **Man muss es sehen:** Schadenszahlen fliegen über den Monstern hoch („-12“). Nach einem Schaden-Upgrade wird die Zahl sichtbar größer.
- **Man muss es spüren:** Wer in ein altes Level zurückgeht, zerlegt dort die Monster mit einem Schlag. Dieses „Früher war das schwer, jetzt bin ich mächtig“ ist das Ziel.
- **Die Figur verändert sich:** Mit jedem Schaden-Upgrade wird das Schwert ein Stück größer und leuchtet stärker.
- **Feiern:** Beim Kauf und beim Freischalten eines Levels ein kurzer Effekt und Sound.
- **Klare nächste Hürde:** Jedes neue Level ist etwas zu schwer, wenn man es zum ersten Mal betritt. Ein paar Upgrades später klappt es. So hat man immer ein Ziel.

## Annahmen (bitte prüfen)

- **[Annahme] Level = eigener Bereich im selben Spiel:** Die Basis und die Level liegen nebeneinander in einer Welt, man wird per Portal hingebracht. Das ist viel einfacher als getrennte Roblox-Orte.
- **[Annahme] Ein Level = eine Arena mit 3 Wellen.** Alle Wellen besiegt → Level geschafft.
- **[Annahme] Perspektive:** Normale Roblox-Kamera (Third-Person). Kostet keine Arbeit.
- **[Annahme] Nahkampf:** Ein Schwert, mit Klick schlagen.
- **[Annahme] Speichern:** Gold, Upgrades und freigeschaltete Level werden gespeichert (Roblox *DataStore*). Dafür muss das Spiel einmal auf Roblox veröffentlicht werden (privat reicht), das erkläre ich, wenn es so weit ist.

## Kleinste spielbare Version (MVP)

Nur das hier, sonst nichts:

- Eine **Basis** mit einem Shop und Portalen.
- **Zwei Level**, die sich unterscheiden (z. B. Wiese mit schwachen Monstern, Höhle mit stärkeren). Level 2 ist erst nach Level 1 offen.
- Ein Schwert, eine Sorte Monster (in Level 2 einfach stärker und andersfarbig).
- Gold pro Monster, oben rechts angezeigt.
- Zwei Upgrades: **Schaden +** und **Leben +**, deren Wirkung man deutlich sieht.
- Tod oder Level geschafft → zurück in die Basis, Gold bleibt.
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
| 6 | **Basis und Level 1:** Eine Basis mit Portal; das Portal bringt dich ins Level, dort kommen 3 Wellen Monster. Tod → zurück in die Basis, Gold bleibt. | Durchs Portal gehen, kämpfen, sterben: du bist in der Basis, Gold ist noch da. |
| 7 | **Shop in der Basis:** Zwei Knöpfe „Schaden +“ und „Leben +“, kosten Gold, werden teurer. | Upgrade kaufen, ins Level: Monster sterben schneller. |
| 8 | **Stärke sichtbar machen:** Schadenszahlen, Schwert wächst mit Upgrades, Effekt beim Kauf. | Upgrade kaufen: Schwert größer, Zahlen größer, es „blitzt“. |
| 9 | **Level 2 und Freischalten:** Level 1 geschafft → Portal zu Level 2 öffnet sich. Level 2 sieht anders aus, Monster sind stärker und bringen mehr Gold. | Level 1 schaffen: zweites Portal leuchtet auf. |
| 10 | **Speichern:** Gold, Upgrades und freigeschaltete Level bleiben nach dem Verlassen erhalten. | Spielen, Stop, wieder Play: alles ist noch da. |
| 11 | **Feintuning:** Preise, Monsterstärke und Gold pro Level in `Einstellungen.luau` sammeln und so einstellen, dass Aufrüsten sich gut anfühlt. | 10 Minuten spielen: Ist jedes Upgrade lohnend? Ist Level 2 erst zu schwer, dann machbar? |

Nach Aufgabe 11 ist die MVP fertig. Dann zuerst **selbst spielen** und schauen, was Spaß macht, bevor Neues dazukommt.

## Später-Liste (bewusst noch nicht)

- Mehr Level (Wüste, Eis, Lava …) mit eigenem Aussehen
- Verschiedene Monster-Arten (schnell, stark, Fernkampf) und ein Boss am Ende jedes Levels
- Loot, den Monster fallen lassen: neue Waffen und Rüstungen mit Seltenheit (gewöhnlich, selten, episch)
- Mehr Waffen (Bogen, Zauberstab) und mehr Upgrades
- Zufällige Boni innerhalb eines Laufs („wähle 1 von 3“)
- Mehrspieler: zusammen mit Freunden in die Level
- Schönere Basis, Sounds, Effekte, Animationen
- Rangliste (Bestenliste)

## Ideen-Sammlung
- 
