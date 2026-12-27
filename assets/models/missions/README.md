# Mission models (M1–M44 and after)

The made models of `MISSION_PROMPTS.md`, installed on 2026-12-27 (they replaced
the procedural drafts of 2026-12-23 under the same names), and those of
`NEXT_PROMPTS.md` (2026-12-27: the ghost net, the mussel farm, Medi's pup,
Murina and the farm float made again; the windsurf school's boat of Viganj,
the stone barge of Vrnik and the pier ladder new), and the last stand-ins of
`STAND_IN_PROMPTS.md` (2026-12-27: `fish_crate`, `chisel_box`, the coins
`issa_coin`, `korkyra_coin` and `ragusa_coin`, `lost_spoon`, `lost_ring` and the
faint card's `propeller`, `ThingModels` and `FaintCard`; see them with
`dev/pictures/stand_ins_preview.gd`). Each has one texture atlas
(`<name>_0.jpg`, `<name>_0.png` or `<name>_<part>_atlas.png`, extracted on
import). None is a draft any more, and nothing is drawn as a stand-in.

`monk_seal_pup` is made but drawn nowhere yet: the Bear Cave, where it sleeps,
is seen by sonar (`CaveView`), which draws no models.

To replace one:

1. Overwrite its `.glb` here under **the same file name** (the game refers to it by name).
2. Look at it in a test scene for size, waterline and facing (+Y up, front to +Z).
3. Recheck the scale and offsets where it is used (`Models`, `RegionModels`,
   `RegionSights` and the regions' data).

The sights (`RegionSights`) are drawn at the size their region's data gives
(the longest side); the Dubrovnik walls, made as the whole walled town,
are drawn 70 m long to fit the land by the old harbour.

`pier_ladder` is every steel ladder of the piers and the quays (`Ladders`).
