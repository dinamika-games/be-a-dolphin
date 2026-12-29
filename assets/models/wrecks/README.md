# Wrecks (W01–W14) and their finds

The fourteen wrecks of `SHIPWRECK_PROMPTS.md`, made by the user and installed on
2026-12-29 from `be-a-dolphin-22-shipwrecks-and-finds.zip` (with their eight
finds, F01–F08, in `../finds/`, without the `find_` of their file names).
Low-poly, hand-authored game props: metres, +Y up, the bow to +Z, the sand at
Y = 0; one opaque material with one 512 × 512 colour atlas each (extracted on
import). All within their triangle budgets (manifest of the delivery):

| Model | Triangles | Where (`Dives.WRECKS`) |
|---|---|---|
| `wreck_greek_merchant` | 4960 | Vis, off Issa |
| `wreck_venetian_galley` | 4378 | Kornati, off Žut |
| `wreck_ragusan_carrack` | 4614 | Dubrovnik, off Lokrum |
| `wreck_brig` | 2896 | Lošinj, the outer coast |
| `wreck_steam_tug` | 3420 | Šibenik, off Zlarin |
| `wreck_cargo_steamer` | 3662 | Istria, off Porer |
| `wreck_trawler` | 2834 | Kornati, off Piškera |
| `wreck_gajeta` | 1388 | Korčula, off Lumbarda (shallow) |
| `wreck_yacht` | 2212 | Korčula, off Proizd |
| `wreck_lighthouse_boat` | 2480 | Vis, off Palagruža |
| `wreck_roman_millstones` | 1728 | Lošinj (Kvarner), off Srakane (drawn 1.5× its size) |
| `wreck_seaplane` | 1946 | Vis, off Ravnik |
| `wreck_barge` | 2496 | Šibenik, off Prvić |
| `wreck_field` | 2132 | Dubrovnik, off Cavtat |

Each wreck marks where its finds lie with flat clay sherds, `find_1`, `find_2`
(and `find_3`); `Dives.FINDS` copies their middles (`dev/rules/test_finds.gd`
checks them). The Greek ship's three sherds lie in one heap, so only its first
find lies on them and the other two on the sand off its hull, by hand.
`Dives.SHAPES` gives each its footprint, height and how deep it sinks into the
sand (the galley, the brig, the tug and the gajeta end 0.25–0.45 m above 0).
The millstones, only 0.6 m high, are drawn 1.5 times larger than made
(`Dives.SCALES`), to be seen from above at 9.5 m: their `Dives.SHAPES` and
`Dives.FINDS` are in the metres of the sea (the model's times 1.5; the finds
themselves keep their size).

To replace one: overwrite its `.glb` under the same name, reimport, run
`dev/rules/test_finds.gd` (it says which numbers of `Dives.SHAPES` and
`Dives.FINDS` to change, `Dives.SCALES` applied) and look at it with `dev/pictures/wrecks_preview.gd`.
