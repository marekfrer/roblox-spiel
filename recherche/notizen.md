# Recherche & Notizen

Links, Tutorials und Erkenntnisse sammeln. Datum dazuschreiben hilft.

## Nützliche Links
- Roblox Creator Docs: https://create.roblox.com/docs
- Rojo Doku: https://rojo.space/docs
- Offizielle Roblox-Anleitung zu Rojo: https://create.roblox.com/docs/projects/rojo

## Notizen
-

## Animationen & Optik (Recherche 16.12.)

Was ich gelesen habe und was davon im Spiel steckt. Fremdcode wurde **nicht** kopiert,
nur Ideen und Technik-Wissen; alles im Spiel ist eigener Code.

| Quelle | Lizenz | Was wir davon nutzen |
|---|---|---|
| [Roblox Docs: Motor6D](https://create.roblox.com/docs/reference/engine/classes/Motor6D) | Doku | `Transform` jedes Bild in `RunService.PreSimulation` setzen, nach dem Animator → Posen mischen sich mit den Roblox-Laufanimationen (`Animationen.luau`, `MonsterAnimation.client.luau`). |
| [DevForum: Procedural Animation – what it is and how to do it](https://devforum.roblox.com/t/procedural-animation-what-it-is-and-how-to-do-it/564782) | Forum | Grundpose × Versatz, Schlüsselposen mit Easing, Lehnen in Laufrichtung. |
| [DevForum: Motor6D.Transform mit Animator](https://devforum.roblox.com/t/2699297) | Forum | Bestätigt: Transform erst nach dem Animator setzen, sonst wird es überschrieben. |
| [Roblox Docs: Globale Beleuchtung](https://create.roblox.com/docs/environment/lighting) | Doku | `LightingStyle = Realistic`, `PrioritizeLightingQuality` (in `Stimmung.server.luau`, sonst von Hand). |
| [GDC: Juicing Your Cameras With Math (Squirrel Eiserloh)](https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing) | Vortrag | Kamerawackeln mit „Trauma²“ und Perlin-Rauschen (`math.noise`) statt Zufall (`Spielgefuehl.luau`). |
| „Juice it or lose it“ (Jonasson & Purho) und „The Art of Screenshake“ (Jan Willem Nijman), z. B. über [Kenney: Must-see videos](https://kenney.nl/knowledge-base/learning/must-see-videos-for-indie-developers) | Vorträge (YouTube) | Hitstop, Zucken, Partikel, Ton-Schichten: viele kleine Rückmeldungen machen Treffer wuchtig (`Trefferfeedback.client.luau`). |
| [Sleitnick/RbxCameraShaker](https://github.com/Sleitnick/RbxCameraShaker) | MIT | Nur angeschaut (Ein-/Ausblenden, Rauheit). Nicht eingebaut, unser eigenes Trauma-Wackeln ist kleiner und reicht. Dürfte mit Lizenzhinweis benutzt werden. |
| [nonlooped/roblox-suite (Skills für KI-Assistenten, u. a. roblox-vfx/-animation)](https://github.com/nonlooped/roblox-suite) | MIT | Themenliste als Checkliste genutzt: einmalige Ausbrüche mit `Emit`, Highlight-Grenze (nur wenige gleichzeitig → ein Umriss pro Monster), Budget für Teilchen. |
| [DevForum: Tips & Tricks für Beleuchtung](https://devforum.roblox.com/t/tips-tricks-for-improving-your-game-using-lighting/1062421), [Horror game lighting](https://devforum.roblox.com/t/horror-game-lighting/1086876) | Forum | Dunkle Grundhelligkeit + wenige warme Lichtinseln, Atmosphere-Dunst, ColorCorrection, kein Tag-Nacht-Wechsel. |

**Bewusst nicht benutzt:** VFX-Plugins mit Asset-Paketen (z. B. Lumina, VFX Forge, Sine VFX), weil
Lizenz und Assets unklar oder kostenpflichtig sind. Path of Exile 2 nur als Stilvorbild, keine Namen,
Grafiken, Töne oder Designs übernommen.

**Ideen für später:** eigene Töne/Musik hochladen (Creator Store, Lizenz prüfen), eigene Partikel-Texturen
(Flipbooks), eigener dunkler StarterCharacter, `IKControl` für Füße auf unebenem Terrain.

