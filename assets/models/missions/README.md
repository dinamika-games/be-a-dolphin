# Mission models (M1–M44): PLACEHOLDER(mission-assets)

These 44 models are **placeholders**: procedural low-poly drafts made from
`MISSION_PROMPTS.md` on 2026-12-23 (`manifest.json` lists their triangles and
named parts). The better models are expected around 2026-12-27.

To replace one:

1. Overwrite its `.glb` here under **the same file name** (the game refers to it by name).
2. Look at it in its test scene (the toy duck: `scenes/tests/sea_test/toy_duck_test.tscn`)
   for size, waterline and facing (+Y up, front to +Z).
3. Search the code for `PLACEHOLDER(mission-assets)` and recheck the scale and offsets there.
4. Take its name out of `Models.PLACEHOLDERS` (`scenes/sea/view/models.gd`).

In use so far: `toy_duck` (mission 42, "The yellow duck"). The others wait
for their regions (Istria, Kornati, Šibenik, Vis, Dubrovnik).
