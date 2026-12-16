# Spielkonzept: Arena-Roguelike (Arbeitstitel)

> Stand: 16.12.2026, erster Entwurf. Stellen mit **[Annahme]** sind noch nicht entschieden
> und können sich nach Mareks Antworten ändern.

## Die Idee in drei Sätzen

1. Du stehst in einer Arena, und Welle für Welle kommen Monster auf dich zu.
2. Für jedes besiegte Monster bekommst du Gold, das du zwischen den Wellen in Upgrades steckst (mehr Schaden, mehr Leben).
3. Jede Welle ist etwas härter als die letzte. Stirbst du, ist der Lauf vorbei, und du versuchst, beim nächsten Mal weiter zu kommen.

## Kern-Spielschleife

Das ist der Kreis, den der Spieler immer wieder durchläuft:

```
Monster kämpfen  →  Gold bekommen  →  Upgrade kaufen  →  nächste, härtere Welle  →  (wieder von vorn)
                                                                 ↓
                                                       gestorben? → Lauf vorbei, Neustart bei Welle 1
```

- **Was macht der Spieler die meiste Zeit?** Kämpfen und ausweichen.
- **Wann hat man verloren?** Wenn das eigene Leben auf 0 fällt.
- **Wann hat man gewonnen?** Es gibt kein Ende. Ziel ist, einen neuen Rekord (höchste Welle) zu schaffen.

## Das Wichtigste: Stärkerwerden muss sich toll anfühlen

Die Schleife bleibt einfach, aber das **Stärkerwerden** ist der Spaß-Kern. Dafür diese Regeln:

- **Oft belohnen:** Das erste Upgrade ist schon nach 1–2 Monstern bezahlbar. Kleine Belohnungen, aber häufig.
- **Man muss es sehen:** Schadenszahlen fliegen über den Monstern hoch („-12“). Nach einem Schaden-Upgrade wird die Zahl sichtbar größer.
- **Man muss es spüren:** Am Anfang braucht ein Monster 4 Schläge, nach ein paar Upgrades nur noch 1. Dieses „Früher war das schwer, jetzt zerlege ich alles“ ist das Ziel.
- **Die Figur verändert sich:** Mit jedem Schaden-Upgrade wird das Schwert ein Stück größer und leuchtet stärker.
- **Feiern:** Beim Kauf ein kurzer Effekt und Sound („Level up!“).
- **Gleichgewicht:** Die Monster werden pro Welle etwas stärker, aber anfangs langsamer, als der Spieler aufrüsten kann. So fühlt man sich mächtig, bevor es schwer wird.

## Annahmen (bitte prüfen)

- **[Annahme] Lauf-basiert:** Nach dem Tod sind Gold und Upgrades weg, nur der Rekord bleibt. Das ist das klassische Roguelike und am einfachsten zu bauen (kein Speichern nötig).
- **[Annahme] Solo:** Erst mal ein Spieler pro Arena. Mehrspieler kommt auf die Später-Liste.
- **[Annahme] Perspektive:** Die normale Roblox-Kamera (Third-Person, hinter der Spielfigur). Das kostet keine Arbeit.
- **[Annahme] Nahkampf:** Ein Schwert, mit Klick schlagen. Ist einfacher als Schießen.
- **[Annahme] Monster:** Einfache Figuren aus Blöcken, die auf dich zulaufen und dich bei Berührung verletzen.

## Kleinste spielbare Version (MVP)

Nur das hier, sonst nichts:

- Eine flache Arena (unsere grüne Wiese reicht).
- Ein Schwert für den Spieler.
- Eine Sorte Monster, die auf den Spieler zuläuft und Schaden macht.
- Gold für jedes besiegte Monster, oben rechts angezeigt.
- Wellen, die immer mehr Monster bringen.
- Zwei Upgrades zum Kaufen: **Schaden +** und **Leben +**, deren Wirkung man deutlich sieht.
- Tod = Neustart bei Welle 1, Anzeige „Rekord: Welle X“.

Wenn das läuft, ist es schon ein richtiges kleines Spiel. Alles andere kommt danach.

## Aufgabenliste (je eine Aufgabe = ein Pull Request, in Studio testbar)

| Nr. | Aufgabe | So testest du es in Studio |
|---|---|---|
| 1 | **Gold-Anzeige:** Jeder Spieler startet mit 0 Gold. | Play drücken: Oben rechts steht „Gold: 0“. |
| 2 | **Ein Übungs-Monster:** Eine Figur mit Lebensbalken steht still in der Arena. | Monster ist zu sehen, Lebensbalken voll. |
| 3 | **Schwert:** Spieler bekommt ein Schwert und kann zuschlagen. | Monster schlagen: Lebensbalken sinkt. |
| 4 | **Belohnung:** Monster stirbt → verschwindet, Spieler bekommt 5 Gold. | Monster besiegen: Gold steigt auf 5. |
| 5 | **Monster wird gefährlich:** Es läuft auf dich zu und macht bei Berührung Schaden. | Stehen bleiben: dein Leben sinkt. |
| 6 | **Wellen:** Monster erscheinen in Wellen (Welle 1 = 3 Monster, jede Welle mehr). Anzeige „Welle 1“. | Alle Monster besiegen: nächste Welle startet. |
| 7 | **Shop:** Zwischen den Wellen zwei Knöpfe: „Schaden +“ und „Leben +“, kosten Gold, werden teurer. | Knopf drücken: Gold sinkt, Monster sterben schneller. |
| 8 | **Lauf vorbei:** Tod → Gold, Upgrades und Welle zurück auf Anfang, Rekord wird angezeigt. | Absichtlich sterben: Neustart bei Welle 1, „Rekord: Welle X“. |
| 9 | **Stärke sichtbar machen:** Schadenszahlen über Monstern, Schwert wächst mit jedem Schaden-Upgrade, kurzer Effekt beim Kauf. | Upgrade kaufen: Schwert größer, Zahlen größer, es „blitzt“. |
| 10 | **Feintuning:** Preise und Monsterstärke in `Einstellungen.luau` sammeln und so einstellen, dass Aufrüsten sich gut anfühlt. | 5 Minuten spielen: Fühlt sich jedes Upgrade lohnend an? |

Nach Aufgabe 10 ist die MVP fertig. Dann zuerst **selbst spielen** und schauen, was Spaß macht, bevor Neues dazukommt.

## Später-Liste (bewusst noch nicht)

- Verschiedene Monster-Arten (schnell, stark, Fernkampf) und ein Boss alle 5 Wellen
- Mehr Waffen (Bogen, Zauberstab) und mehr Upgrades
- Zufällige Upgrade-Auswahl („wähle 1 von 3“), wie in vielen Roguelikes
- Dauerhafter Fortschritt zwischen Läufen (z. B. Punkte für permanente Boni), dazu Speichern mit DataStore
- Mehrspieler: zusammen mit Freunden kämpfen
- Schönere Arena, Sounds, Effekte, Animationen
- Rangliste (Bestenliste) für den höchsten Rekord
- Mehrere Räume oder Ebenen statt einer Arena

## Ideen-Sammlung
- 
