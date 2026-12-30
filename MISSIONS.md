# Be a Dolphin: the missions 32 to 200

This is the plan of the 169 missions that come after the 31 of the prototype (DESIGN.md, sections 3, 5 and 7; CONTRIBUTING.md, "Playing every mission").
It is written as stories, not yet as data: each mission is mapped to the step types of `scenes/missions/steps/` where they fit, and to a few new ones (below) where they do not.
The models the new missions need are asked for in `~/Downloads/be-a-dolphin/MISSION_PROMPTS.md`, one prompt per model.

## The red thread

One question runs through all 200 missions: **whom does the sea follow, and why?** In the first stroke a calf swims out to Nona (1); at the end the whole pod follows that calf's whistle (186), and Nona swims behind her (187, 200). Each chapter widens the circle that trusts Mira: her own pod, then the two pods that quarrelled (chapter 1), a stranger pod in the south (chapter 2), the far islands and at last the elders at home (chapter 3). The two dangers are always the same ones that split the pods long ago: a lost net (the net that took Mali, the ghost net of 11, the net across Mala Proversa, 103–107) and too few fish badly shared (the winter of the quarrel, the shoal of 94, the winter sardines of 180–183). The answer is never told as a lesson, only lived: everybody eats when nobody quarrels, and the one the others follow is the one who brings them home. Nona frames it all: tired at 14, she sends Mira to her own old friend (50, 58, paid off in 179), calls her home (176), hands her the pod (186) and follows her (187, 200). Mira's first lessons come back at the end: the stroke and the glide of 1 (200), the mullets of Rovenska of 3 (177, 194), the whistle of 14 (193).

* **Chapter 1, 1–67: "Can a calf earn the trust of the pods?"** From the first stroke (1) to the whistle that gathers Nona's pod (14), then the trust of the cliff pod and the far pod and the great gathering (23–31), and the first choices the others leave to Mira (34, 63). Set-ups: Nona grows tired (14); Jadra's promise "next summer, I come south" (50, 58 → 179); Kora once beat Nona in a race (52 → 188); Mali's bubble rings (61 → 185); the cliff pod's lost hunting ground (60 → 184). Climax: the great gathering (31) and the hunt of the three pods (63–67).
* **Chapter 2, 68–121: "Why did the fish leave Telašćica?"** Mira swims south alone, bringing "help, not hunters" (69), and ends as "one of us" in a pod not hers (109). Set-ups: Kirnja's riddle "turned back at the door" (72 → 102), the rangers' "tell us first" (73 → 104), the sponge divers' "if ever you need divers" (95 → 107), the ghost net Mira already knows from home (11 → 103), Zora's stubbornness (78 → 97, 114, 121), Bodo's fear of the ferries (98 → 99), Lada (87 → 93, 106, 191). Climax: the net found, cut and the shoal led home (103–109); coda: "the far islands are calling" (110).
* **Chapter 3, 122–188: "Who leads when Nona cannot?"** Mira brings a lost stranger home (Val, 122–141), keeps or shares a shy one's secret (Medi, 131–135), leads another pod's hunt (149), and brings a young one out of danger as she was once brought (Pero, 159, 168 → he leads his own hunt in 175). Then the old quarrel comes back with the few sardines (176, 180), and the elders ask a young dolphin, who once chose only a hunting ground (63 → 181). Pay-offs: Jadra and Nona meet again (179), Val's family keeps its promise (141 → 152, 186), Vela's song and Mali's game (184, 185), Kora tells the calves the whole story (188). Climax: the heart of the pod (186) and the first choice of a leader (187).
* **The summers after, 189–200: "What does a leader do?"** At home: the old shark patrol with Brko, a newborn to bring to Nona, Lada finds Kora, the whistle of 14 and the mullets of 3, now taught to others (189–194). In the south: Nona follows Mira to the bay she saved, the calves see the far islands, and the long way home ends on the words of the first stroke (195–200).

## How the 200 are spread

The 31 missions of the prototype are counted as 1–31 here: the story missions 1–14 of chapter 1, the eight errands (15–22) and the nine missions of the pods (23–31: three of the cliff pod, three of the far pod, two pod errands and the great gathering).

| Numbers | Chapter | Regions | Story (`number`) | Errands | Pod | Reputation |
|---|---|---|---|---|---|---|
| 1–31 | 1: The summer of the young (built) | Lošinj and Cres | 1–14 | 8 | 9 | 1–11 |
| 32–67 | 1, continued | Lošinj and Cres; **Istria and Brijuni** (Nona's old friend, DESIGN.md section 5) | — | 28 | 8 | 3–11 |
| 68–121 | 2: The fish of the Kornati | **The Kornati**; **Šibenik and the Krka** | 15–44 | 16 | 8 (the Kornati pod) | 9–12 |
| 122–200 | 3: The far islands | **Vis and Biševo**; **Mljet and Dubrovnik**; home to Lošinj for the end | 45–82 | 31 | 10 (the pod of Vis and others) | 12–15 |

So 68 new story missions (82 in all), 75 new errands and 26 new missions of the pods.

* **Chapter 1 has no new story missions**: its chain 1–14 is built and its ids and numbers stay. What it gains are errands (the new and the old characters of Lošinj), the journey to **Istria and Brijuni** that DESIGN.md promises at "Wave rider" (an errand chain, joined by `after`, from Nona's old friend Jadra), and the missions of the three pods after the great gathering.
* **Chapter 2** (reputation 9 "Hunter" to 12 "Friend of the islands", as in DESIGN.md; its story opens at 11, after Nona's whistle): the fish have left the bay of Telašćica; Mira follows them south through the Kornati to the mouth of the Krka, meets the young turtle Lada and the mussel farmers, and finds the ghost net that blocks the passage of Mala Proversa.
* **Chapter 3** (12 "Friend of the islands" to 15 "Heart of the pod"): Val, a young striped dolphin from far away; the Blue Cave of Biševo and Medi, the monk seal of the Bear Cave; a storm with people in the water; the old Greek wrecks of Vis; Mljet, its lakes and the cave of Odysseus; the walls of Dubrovnik; and home, where the elders ask Mira's advice and the whole pod follows her whistle.

### Reputation steps

| Step | Name | What opens there (new missions) |
|---|---|---|
| 3–4 | Fish finder, Wave rider | errands of the seagrass, the yellow boat and the bow waves (32, 33, 41, 42); the journey to Istria (50, DESIGN.md: "once she is a Wave rider") |
| 5 | Swift fin | the first choice (34); the young vulture of Cres (40) |
| 6–9 | Brave fin … Hunter | errands of the night, the jugo, the caves and Susak (43–49); Istria's errands (51–59) |
| 11 | Pathfinder | the pods before and after the gathering (60–67); chapter 2, the Kornati (68–88) |
| 12 | Friend of the islands | the tuna, Šibenik and the Krka, the net in the passage, the finale of chapter 2 (89–121) |
| 13 | Leader of the hunt | chapter 3: Val, Vis and Biševo, Medi (122–142) |
| 14 | Wise fin | the storm, Mljet and Dubrovnik, home: the calves follow Mira, the elders ask her advice (143–185) |
| 15 | Heart of the pod | the finale and the summers after it (186–200) |

### The difficulty curve

* **Early (32–67):** one to three steps, a few minutes, one mechanic at a time (find, guide, hunt, collect), about 10–15 supermans. The first two choices are small and come with both outcomes kind.
* **Middle (68–121):** two to four steps, two mechanics combined (find then guide, herd then guard), the first weather (the bura of the Kornati), journeys between regions, three choices, about 15–22 supermans.
* **Late (122–200):** three to six steps, three mechanics combined, caves by sonar, storms with two rescues at once, choices whose consequences come back missions later, about 18–25 supermans (DESIGN.md section 12: never more than 25; a long mission is long by its glides and rests, not by its strokes).

The rewards in experience follow the prototype: errands 10–40 xp (the few that are long journeys between regions or reunions, up to 80), story missions of chapter 2 90–180 xp, of chapter 3 110–300 xp, missions of the pods 40–200 xp. The reputation points of chapter 1 follow the prototype for the errands (3–10); its story missions from "Bura" on give more (33–60), so that about one errand between two story missions opens the next, and being fed by the pod costs 6; those of chapters 2 and 3 are a third of it: errands 1–3 (up to 5), story missions of chapter 2 8–13 and of chapter 3 10–17; missions of the pods keep 6–35, since the same points are their standing with the pod, and only half of them go to her reputation. Reputation rises no higher than the step the next story mission needs (`Reputation.ceiling_step`), so that steps 12 to 15 come with the story of chapters 2 and 3 and "Heart of the pod" with the finale, however much else Mira does; what she earns above it is kept, shown beside the full bar, and counts the moment the story goes on.

## Choices, for children

The choices are for children of about six to twelve. Their rules:

* **Every choice is between two good things.** Nobody is let down for good, nobody is hurt, nothing is lost: what Mira does not do first is done by a friend, or later, and the lines say so. A choice is never a test with a wrong answer.
* **A choice changes what comes next**, not whether Mira succeeds: another follow-up mission, who appears later, which pod is thanked first (only ever points *gained*, never taken), whose trust grows.
* **The choice is the conversation of the game**: two big answers, picked by banking left or right and confirmed by a superman (DESIGN.md section 5), so nothing new to learn.
* **Ten choices in all**, more of them later: two in chapter 1 (34 who first; 63 where the pods hunt), three in chapter 2 (the route through the bura, where to lead the shoal, when to bring Bodo home), five in chapter 3 (the seal's secret, Val's family, who first in the storm, how the elders share, where the pod spends the summer).

The flags, by choice:

| Mission | Choice | Flags (first / second answer) |
|---|---|---|
| 34 Two calls at once | Lina or Oki first | `first_lina` / `first_oki` |
| 63 The next hunt | the Srakane or the channel of Osor | `hunt_srakane` / `hunt_osor` |
| 81 The bura of the Kornati | inside along the islands or outside in the open | `route_inside` / `route_outside` |
| 94 The hungry ones | the shoal to the Kornati pod or to the shags | `shoal_to_pod` / `shoal_to_shags` |
| 98 Bodo up the river | home now or at evening | `bodo_now` / `bodo_evening` |
| 133 The secret of the Bear Cave | tell the yellow boat or keep Medi's secret | `seal_told` / `seal_secret` |
| 141 Val's family | go with them now, or stay for the summer | `val_goes` / `val_stays` |
| 143 Jugo | the fisherman or the kayakers first | `storm_fisher_first` / `storm_kayak_first` |
| 181 The elders' quarrel | share by days or by places | `elders_days` / `elders_places` |
| 187 The summer route | home or south | `summer_home` / `summer_south` |

**The bot plays both ways**: with `--choices=first` it takes the first answer every time, with `--choices=second` the second, and CI runs both. The missions are written so that every mission lies on one of these two paths (no mission needs the first answer of one choice and the second of another).

## New step types and fields

The minimum to add. Everything else is mapped to the steps that exist.

### `ChoiceStep` (new step) and `ChoiceOption` (new resource)

```
class_name ChoiceStep extends MissionStep
@export var speaker := ""                     # who asks (a character id)
@export var lines: Array[String] = []         # the question, in bubbles
@export var options: Array[ChoiceOption] = [] # exactly two: left and right

class_name ChoiceOption extends Resource
@export var answer := ""                      # the big answer to pick ("Lina first!")
@export var flag := ""                        # set in the session when picked
@export var lines: Array[String] = []         # the speaker's reply
@export var steps: Array[MissionStep] = []    # run next, in this same mission (may be empty)
@export var pod_points: Dictionary[String, int] = {}  # standing points given now (only >= 0)
@export var reputation_points := 0            # given now (only >= 0)
```

* `begin` opens a conversation with the speaker (the same `Conversation` as an offer: two answers, bank to pick, a superman to confirm); `update` is done when an answer is confirmed. The runner then sets the flag, gives the points, says the lines and **splices the option's `steps` in after the choice** (they run as ordinary steps of the mission; `run.state` keeps which option was picked, so a save in the middle resumes on the right branch).
* `target` is the speaker (the arrow points to them until the choice is made; the choice starts when Mira stops by them, as a conversation does).
* The pod's book shows the objective with the chosen answer ("You chose: Lina first").
* **The bot**: `Bot.choices` is `"first"`, `"second"` or `"seeded"` (by `--seed`); `dev/missions/play_missions.gd` takes `--choices=` and CI runs `first` and `second`. The bot answers after the usual 2 s of stillness.

### Flags

* `Session.flags: PackedStringArray`, saved with the voyage (`user://sessions/<id>.json`), set only by `ChoiceStep`; `World.has_flag(id)`.
* `Mission.requires_flags: Array[String]` (all must be set) and `Mission.excludes_flags: Array[String]` (none may be). A mission whose gate is false is not offered.
* **Order**: `MissionRunner.next_story` must also honour `after` on a story mission (today it only takes the first story mission not done): 68 waits for `the_great_gathering`, so that chapter 2 begins once the pods are at peace. It skips a story mission whose gate is false (it is passed over, not done, and earns nothing); `_is_open` does the same for the numbers of a pod (a pod mission gated out does not hold back the next number). Since every choice comes before the missions that depend on it, the gate is known when the mission would be next.
* `CharacterData.requires_flags`, `CharacterData.after` and `CharacterData.until` (mission ids): a character who is in a region only then (Val in Lošinj only with `val_stays`; Jadra visiting Lošinj only after `jadras_story`; the ghost net of Mala Proversa gone after `the_divers_come`). A character may stand in the data of several regions under the same id (one region is loaded at a time).

### Regions and journeys

* `Mission.opens_region := ""`: the region (an id of `data/regions/`) that is open from when the mission is accepted (DESIGN.md section 2: "a story mission opens a new region"); 50 opens `istria`, 69 `kornati`, 90 `sibenik`, 124 `vis`, 159 `dubrovnik`.
* **Place ids are unique in the whole game** (`kornat_channel`, never a second `channel`), so a step names a place without its region. When a step's place or character is in another region, the arrow points to the exit of the migration route (`RegionData.exits: Dictionary[String, String]`, a region id to the place of this region where the route to it starts), and swimming out there is the journey (DESIGN.md section 2: a minute or two along the coast, never a loading screen in the sea).
* A `GuideStep` whose companions follow Mira out of a region takes them along (Val to Vis; Bodo, Zora).
* `Mission.weather := ""` (`bura`, `jugo`, `night`, or empty): the weather the world turns to while the mission runs (`Weather`, DESIGN.md section 18): the bura and the jugo come within about forty seconds, the night within about twenty, and stay until the mission is done.

### Small new steps

* **`RescueStep`** (DESIGN.md section 16 names it): `who` (the model: `child`, the castaway; `adult`, a fisherman or a kayaker; `vulture`, a young griffon vulture: the model `griffon_vulture`, wings spread and still), `place`, `spread`, `to_character` (a boat) or `to_place` (a shore or stairs), `count` (people, one after the other). A person falls in at the place (floating in a life jacket; nobody drowns, DESIGN.md section 4), Mira swims to them, they hold on, and she tows them, slowly, to the boat. It reuses `Castaway` and `CastawayMotion`. Bot: swim to the person, then to the target at the towing speed.
* **`LeapStep`**: `place` or `character`, `count`, `within` (default 30 m). Leap `count` times near them (a show for the people on the walls, a salute, teaching the calves). Bot: two supermans in a row at speed (the leap rule of `Swimmer`).
* **`BowRideStep`**: `boat` (a character), `seconds`. Ride the bow wave of a boat under way, `seconds` in all (DESIGN.md section 9). The arrow points just ahead of the bow; the boat does not hurt Mira while she rides its wave (she is in front of it, not in its path). Bot: come alongside, ahead of the bow, and hold its heading.
* **`CollectStep.take := true`**: false for things that are only visited and counted, never picked up (seahorses, living pen shells, the buoys of a quiet zone): swimming over one counts it, it stays.
* **`CaveStep.find` for any character**: the cave's find kind `character` with `CaveStep.character` (as `jegi` is now), for Medi in the Bear Cave.
* **Two more pods**, for the Kornati (`kornati`, led by Stina) and for the far islands (`vis`, led by Bonaca): `Pods` has the cliff pod and the far pod written into it (`OTHERS`, `points`, `TITLES`), so it must read its pods from the regions' `pod_homes` instead; then `RegionData.pod_homes` places them, and their missions are `pod_kornati_*` and `pod_vis_*` with `pod`, `standing` and `after`. A `ChoiceOption.pod_points` or a `GatherStep.pods` may then name them.

### Things that need no new code

* New **caves** are data (`data/regions/<region>/caves/<id>.tres`): `telascica_cave`, `zlarin`, `bisevo_blue`, `bear_cave`, `ravnik_green`, `odysseus`.
* New **treasures** (`RegionData.treasures`) and **grounds** (where fish live) in the new regions.

## How a mission is written below

Each mission: its number and title, its id; then kind · chapter · region: places · giver · when it opens (reputation, `after`, flags) · xp / reputation points · once or again; the offer in the giver's voice; the steps (the step type, its fields, the objective; → who says the done lines); the choice, if any; and what it needs that is new (ids of the registry at the end). Texts name the player `{mira}` and say `{she}`, `{her}`; the giver's name of a dolphin is used freely.

# Chapter 1, continued: the summer of the young

## Lošinj and Cres: errands

### 32. Seahorse count · `seahorse_count`
errand · ch 1 · losinj: cikat · giver `yellow_boat` · rep 4, after `the_yellow_boat` · 20 xp / 6 · once
> "We count the seahorses of Čikat every summer. Will you help us?"
> "Swim slowly over the seagrass and find three. Gently: they hold on to the grass with their tails!"
1. `collect` thing=seahorse, take=false, place=cikat, count=3, spread=40: "Find seahorses in the meadow of Čikat: {picked} of {count}."
2. `swim_to` character=yellow_boat: "Tell the yellow boat." → yellow_boat: "Three! Did you know? A seahorse father carries the eggs in his pouch until they hatch."

New: CollectStep.take.

### 33. Pipo and the seahorse · `pipo_and_the_seahorse`
errand · ch 1 · losinj: ilovik_meadow · giver `pipo` · rep 4, after `where_is_pipo` · 20 xp / 6 · once
> "{mira}, Mama says I may visit the seahorse I found the day I got lost. But only with you!"
> "It lives in the meadow by Ilovik. Will you take me?"
1. `guide` companions=[pipo], place=ilovik_meadow, speed=7: "Take Pipo to the meadow by Ilovik." → pipo: "There it is! It's holding on with its tail, like I hold on to Mama."
2. `guide` companions=[pipo], to_character=mara, speed=7: "Bring Pipo back to Mara." → mara: "Home, and on time! You are good to him, {mira}."

### 34. Two calls at once · `two_calls`  ⟡ choice
errand · ch 1 · losinj: east_sea, octopus_rocks · giver `iva` · rep 5, after `bura` · 30 xp / 8 · once
> "{mira}, quick! Lina is scared of the jellyfish in the channel and won't swim home."
> "And Oki's den is blocked: a crate fell over the door in the bura. Who do you help first? I'll go to the other one."
1. NEW `choice` speaker=iva, lines=["Who do you help first?"]:
   * "Lina first!" → flag `first_lina`; iva: "Then I'll sit with Oki and tell her you're coming." steps: `swim_to` place=east_sea, objective "Swim to Lina in the channel."
   * "Oki first!" → flag `first_oki`; iva: "Then I'll stay with Lina until you come." steps: `swim_to` place=octopus_rocks, radius=10, objective "Swim to Oki's den. Slowly!"
→ iva (after the branch): "Go on, then! The other one is safe with me."

Consequence: the one Mira helps first becomes a friend who comes back (35 and 37, or 36 and 38). The other one is helped by Iva and is never hurt.

### 35. Through the jellyfish · `lina_through_the_jellies`
errand · ch 1 · losinj: east_sea → veli_losinj · giver `lina` · rep 5, after `two_calls`, requires `first_lina` · 30 xp / 8 · once
> "They're everywhere! Pink ones, with long threads. I'm not swimming through that."
> "Will you show me the way round them? I'll stay right behind you."
1. `guide` companions=[lina], place=veli_losinj, speed=6, radius=20: "Lead Lina home round the jellyfish." → lina: "We didn't touch a single one! You go round, not through. I'll remember."
2. `swim_to` character=iva: "Tell Iva Lina is home." → iva: "Oki is fine too: the crate was light. She waved an arm at me!"

### 36. Oki's door · `okis_door`
errand · ch 1 · losinj: octopus_rocks · giver `oki` · rep 5, after `two_calls`, requires `first_oki` · 30 xp / 8 · once
> "You came first. Nobody ever comes first to an octopus."
> "The crate is on my door. Push it off, and take it to the yellow boat, so it does not fall again."
1. `collect` thing=crate, place=octopus_rocks, count=1, spread=8: "Push the crate off Oki's den." → oki: "My door! Come back sometime. I will show you something."
2. `swim_to` character=yellow_boat: "Bring the crate to the yellow boat." → yellow_boat: "A fish crate! We'll take it ashore. Iva brought Lina home, by the way." (2026-12-30: Oki thanks at once, without the 2 km back from the boat: the estimate was 1339 s.)

New: crate (reuse `garbage_08_crate_fragment`).

### 37. Lina plays tag · `lina_plays_tag`
errand · ch 1 · losinj: veli_losinj_out · giver `lina` · rep 5, after `lina_through_the_jellies`, requires `first_lina` · 12 xp / 3 · again after 150 s
> "Iva says I'm big enough to play tag now. Will you play too? I want to be it!"
1. `tag` rivals=[iva, toni, lina], place=veli_losinj_out, seconds=60: "Play tag with Lina, Iva and Toni." → lina: "I tagged Toni! Did you see? I tagged Toni!"

### 38. Oki's treasure · `okis_pen_shell`
errand · ch 1 · losinj: cikat · giver `oki` · rep 6, after `okis_door`, requires `first_oki` · 25 xp / 7 · once
> "I promised to show you something. Not shiny. Better."
> "In the meadow of Čikat stands a shell as tall as a calf. It is very old. Find it, and look, but don't touch."
1. `collect` thing=pen_shell, take=false, place=cikat, count=1, spread=40: "Find the great pen shell in the meadow of Čikat."
2. `swim_to` character=oki, radius=10: "Tell Oki you found it." → oki: "The noble pen shell. It is the biggest shell of our sea, and it lives for many years. Now you know my secret."

### 39. Where the bronze athlete lay · `the_bronze_athlete`
errand · ch 1 · losinj: orjule · giver `divers` · rep 7, after `jegis_cave` · 30 xp / 8 · once
> "Do you know what was found in the sea near here? A man made of bronze, two thousand years old!"
> "He lay on the bottom by the little island of Vele Orjule. Show us the way there? We want to dive the place again."
1. `guide` companions=[divers], place=orjule, speed=6: "Lead the divers to Vele Orjule." → divers: "Here! A diver saw a bronze hand between the rocks on the bottom, and three years later, in 1999, the athlete was lifted out. Today he stands in our museum in Mali Lošinj."

New place: `orjule`.

### 40. The young vulture · `the_young_vulture`
errand · ch 1 · losinj: cres_cliffs · giver `fishing_boat` · rep 5, after `bura` · 35 xp / 10 · once
> "A young vulture fell into the sea under the cliffs of Cres! It flew too soon, and its wings are wet."
> "Find it and push it to us. We'll take it to the people who care for the vultures."
1. NEW `rescue` who=vulture, place=cres_cliffs, spread=80, to_character=fishing_boat: "Find the young vulture and bring it to the fishing boat." → fishing_boat: "We have it, wrapped in a towel. In a few weeks it will fly again. Thank you, {mira}!"

New: RescueStep; character `vulture_in_water` (reuse `griffon_vulture`, floating, wings spread and still).

### 41. The bow wave · `the_bow_wave`
errand · ch 1 · losinj: east_sea · giver `toni` · rep 4 · 15 xp / 4 · again after 200 s
> "Have you ever ridden a ferry's wave? You don't even have to swim. Just stay in front of the bow!"
1. NEW `bow_ride` boat=ferry_01, seconds=12: "Ride the bow wave of the ferry: {seconds} s more." → toni: "You surfed it! Real dolphins have done that since there were boats."

New: BowRideStep.

### 42. The yellow duck · `the_yellow_duck`
errand · ch 1 · losinj: cikat · giver `sailing_3` · rep 4 · 20 xp / 6 · once
> "Hello, dolphin! Our little one dropped her duck overboard, and now she won't stop crying."
> "It must be floating somewhere in the bay of Čikat. Could you find it?"
1. `collect` thing=toy_duck, place=cikat, count=1, spread=70: "Find the yellow duck in the bay of Čikat."
2. `swim_to` character=sailing_3: "Bring the duck to the sailing boat." → sailing_3: "Look who brought it back! She says thank you, and she will never drop it again. Well. Maybe again."

New: `toy_duck` (`assets/models/missions/toy_duck.glb`, made; see `assets/models/missions/README.md`). The giver is `sailing_3`, the sloop at home in Čikat (`sailing_5` sails far out, between the Susak shelf and Unije).

### 43. The glowing sea · `the_glowing_sea`
errand · ch 1 · losinj: veli_losinj_out, rovenska · giver `luna` · rep 6, weather night · 20 xp / 6 · once
> "Tonight the sea is glowing. When you swim, every stroke shines."
> "Come with me to Rovenska and back. I want to see it with you, like when you were tiny."
1. `follow` leader=luna, route=[veli_losinj_out, rovenska, veli_losinj], keep_within=30: "Swim with Luna through the glowing sea." → luna: "The light comes from tiny living things in the water. They shine when they are touched. Sleep well, {mira}."

### 44. The long swell · `the_jugo_swell`
errand · ch 1 · losinj: south_cape, ilovik · giver `brko` · rep 8, weather jugo · 25 xp / 7 · once
> "The jugo is blowing from the south. The waves are long and slow. Good for surfing!"
> "Follow me down past the south cape and ride them, all the way to Ilovik."
1. `follow` leader=brko, route=[south_cape, ilovik, ilovik_meadow], keep_within=35: "Ride the long waves of the jugo with Brko." → brko: "Not bad! The jugo brings rain and waves, the bura brings cold and foam. A dolphin knows both."

### 45. Jellyfish for Kora · `jellyfish_for_kora`
errand · ch 1 · losinj: east_sea · giver `kora` · rep 5, after `koras_meadow` · 25 xp / 7 · once
> "You dolphins swim round the jellyfish. I eat them! They are my sweets."
> "There is a bloom in the channel. Lead me there, slowly, please."
1. `guide` companions=[kora], place=east_sea, speed=3.5: "Lead Kora to the jellyfish in the channel." → kora: "Delicious. And the fewer there are, the fewer will sting you, young one."
2. `guide` companions=[kora], place=ilovik_meadow, speed=3.5, stay=true: "Lead Kora back to her meadow." → kora: "Home. Turtles are slow, but they remember who helps them."

### 46. Jegi's new neighbour · `jegis_new_neighbour`
errand · ch 1 · losinj: outer_coast · giver `jegi` · rep 8, after `jegis_cave` · 30 xp / 8 · once
> "Something scratches and clicks at the back of my cave, all night."
> "I am too old and too lazy to look. Would you go in and see who it is?"
1. `cave` cave=jegi, find=lobsters: "Find out who clicks at the back of Jegi's cave." → (narrator) "Lobsters! A whole family of them, walking on their ten legs."
2. `swim_to` character=jegi: "Tell Jegi." → jegi: "Lobsters. They click their feelers when they are cross. Well, I can sleep with that."

### 47. The weevers of Susak · `the_weevers_of_susak`
errand · ch 1 · losinj: susak · giver `gull` · rep 8, after `the_ghost_net` · 30 xp / 8 · once
> "The calves want to see the sandy shallows of Susak! But the weevers hide in the sand there, with their spines up."
> "Lead them over the sand, and go round every weever."
1. `guide` companions=[pipo, lina, dino], place=susak, gather_at=fish_32, speed=6, radius=25: "Lead the calves across the sand of Susak. Go round the weevers!" → gull: "Not one spine! The weever lies in the sand with only its eyes out. Go round it, or leap over it." (2026-12-30: the calves wait 900 m from Susak, not at home in Veli Lošinj: the estimate was 949 s.)

### 48. After the bura · `litter_after_the_bura`
errand · ch 1 · losinj: krivica · giver `yellow_boat` · rep 6, after `bura` · 20 xp / 6 · again after 300 s
> "The bura blew a lot of plastic into the bay of Krivica. Will you help us clean it?"
1. `collect` thing=litter, place=krivica, count=4, spread=60: "Pick up the litter in Krivica: {picked} of {count}."
2. `swim_to` character=yellow_boat: "Bring it to the yellow boat." → yellow_boat: "Four more pieces that no turtle will swallow. Thank you!"

### 49. Keep up with Brko · `keep_up_with_brko`
errand · ch 1 · losinj: veli_losinj_out, east_sea, south_cape · giver `brko` · rep 9, after `the_great_shoal` · 25 xp / 7 · again after 300 s
> "A hunt leader must be fast. Let's see if you can keep up with me. Out past the east and round the south cape!"
1. `follow` leader=brko, route=[veli_losinj_out, east_sea, south_cape], keep_within=25: "Keep up with Brko round the south cape." → brko: "Hm. You kept up. Don't tell the others I was out of breath."

## Istria and Brijuni: Nona's old friend

The region `istria` (opened by 50): the islands of Brijuni with the dinosaur footprints on the shore, Fažana opposite, the harbour of Pula with the Arena on the horizon, the old fort of Verudela with the turtle hospital, Cape Kamenjak and the lighthouse of Porer, Rovinj with the bell tower of St Euphemia, the wreck of the *Baron Gautsch*, the Lim channel. The errands are a chain (`after`), told by Jadra, an old dolphin of the Brijuni who was young with Nona.

### 50. Nona's old friend · `nonas_old_friend`
errand · ch 1 · losinj → istria: brijuni · giver `nona` · rep 4, after `the_yellow_boat` · opens `istria` · 40 xp / 10 · once
> "When I was young like you, I had a friend in the north, by the islands of Brijuni. Her name is Jadra."
> "I have not seen her for many summers. Swim the old route north, and find her. Tell her Nona sends her whistle."
1. `swim_to` place=brijuni, radius=30: "Swim the old route north to the Brijuni."
2. `find` character=jadra, place=brijuni, spread=120: "Find Jadra near the Brijuni: listen for her whistle." → jadra: "Nona's whistle! In the mouth of a calf! Then you must be her grandchild, {mira}. Welcome to Istria."

New: region `istria`; places `brijuni`; character `jadra`; NEW Mission.opens_region.

### 51. The dinosaur shore · `the_dinosaur_shore`
errand · ch 1 · istria: brijuni_footprints · giver `jadra` · rep 5, after `nonas_old_friend` · 30 xp / 8 · once
> "Come, I will show you something your grandmother never believed."
> "On the shore of the big island there are footprints in the stone. Huge ones. Swim along the shore and look!"
1. `swim_to` place=brijuni_footprints, radius=15: "Swim to the shore of the footprints." → (narrator) "Three toes, as big as a dolphin's head, pressed into the flat rock by the water."
2. `swim_to` character=jadra: "Tell Jadra what you saw." → jadra: "Dinosaurs walked here, on a muddy shore, more than a hundred million years ago. The mud turned to stone, and kept their steps."

New: place `brijuni_footprints`; object `dinosaur_footprints`.

### 52. Mullets of Fažana · `jadras_hunt`
errand · ch 1 · istria: fazana · giver `jadra` · rep 6, after `the_dinosaur_shore` · 25 xp / 7 · again after 240 s
> "My teeth are as old as Nona's. The mullets by Fažana are too quick for me now."
> "Bring me three, and I'll tell you how your grandmother once lost a race to a turtle."
1. `hunt` fish=mullet, count=3, place=fazana: "Catch mullets by Fažana: {caught} of {count}."
2. `swim_to` character=jadra: "Bring them to Jadra." → jadra: "Halfway, she stopped to show off a leap, and the turtle paddled past her. A young loggerhead called Kora. Ask her sometime!"

New: place `fazana`; ground mullet at fazana.

### 53. The turtle hospital · `the_turtle_hospital`
errand · ch 1 · istria: verudela, istria_open_sea · giver `turtle_hospital` · rep 6, after `nonas_old_friend` · 35 xp / 10 · once
> "Hello, dolphin! We care for sick sea turtles here, by the old fort. This is Perla. She swallowed a fishing hook, and now she is well again."
> "Today she goes home to the open sea. Will you swim with her, so she is not alone?"
1. `guide` companions=[perla], place=istria_open_sea, speed=3.5, stay=true: "Swim with Perla out to the open sea." → perla: "The open sea! It smells of jellyfish and freedom. Thank you, {mira}."
2. `swim_to` character=turtle_hospital: "Tell the turtle hospital." → turtle_hospital: "She went straight out. Every turtle we let go is a little party for us."

New: places `verudela`, `istria_open_sea`; characters `turtle_hospital`, `perla`.

### 54. The lighthouse of Porer · `the_lighthouse_of_porer`
errand · ch 1 · istria: kamenjak, porer · giver `jadra` · rep 6, after `jadras_hunt` · 30 xp / 8 · once
> "Do you see the light far to the south at night? That is Porer: a lighthouse on a rock so small there is room for nothing else."
> "Race me there, round the cape of Kamenjak!"
1. `follow` leader=jadra, route=[pula, kamenjak, porer], keep_within=35: "Race Jadra round Kamenjak to the lighthouse of Porer." → jadra: "The lighthouse of Porer has shone for nearly two hundred years. Ships far out at sea see it and know where Istria ends."

New: places `pula`, `kamenjak`, `porer`; landmark `pula_arena` (seen on the horizon), lighthouse: reuse `lighthouse_3`.

### 55. The Baron Gautsch · `the_baron_gautsch`
errand · ch 1 · istria: rovinj, baron_gautsch · giver `istria_divers` · rep 7, after `the_lighthouse_of_porer` · 35 xp / 10 · once
> "Off Rovinj lies a great steamship, the Baron Gautsch. It sank in 1914, and now it is a reef full of fish."
> "We are diving down to it. Will you swim by our boat and keep the curious boats away while we are below?"
1. `swim_to` place=baron_gautsch: "Swim to the yellow buoy over the wreck off Rovinj."
2. `stay_near` character=istria_divers, route=[baron_gautsch], seconds=25, within=20: "Stay by the divers' boat: {seconds} s more." → istria_divers: "We're up! Lobsters on the deck, a huge grouper in the boiler room, and the old ship's name still on the bow."

New: places `rovinj`, `baron_gautsch` (the wreck: reuse `steamship_wreck`); character `istria_divers` (reuse `research_boat`, white); landmark `rovinj_st_euphemia`.

### 56. The mussels of Lim · `the_mussels_of_lim`
errand · ch 1 · istria: lim_channel · giver `lim_farmer` · rep 7, after `nonas_old_friend` · 30 xp / 8 · once
> "In our long narrow bay we grow mussels and oysters on ropes. And the sea bream love them as much as people do!"
> "Could you herd the bream out of the bay? Gently, out to the open sea, where there is food for them too."
1. `herd` fish=sea_bream, count=10, from=lim_channel, to=istria_open_sea: "Herd the sea bream out of the Lim channel." → lim_farmer: "Out they go! The Lim channel is like a river of sea water, cutting deep into Istria. Our oysters thank you."

New: places `lim_channel`; character `lim_farmer` (boat `mussel_boat`); object `mussel_farm`; ground sea_bream at lim_channel.

### 57. Litter of Pula · `litter_of_pula`
errand · ch 1 · istria: pula · giver `turtle_hospital` · rep 6, after `the_turtle_hospital` · 20 xp / 6 · again after 300 s
> "A big harbour makes a lot of litter. A turtle thinks a floating bag is a jellyfish, and eats it."
> "Bring us what you find in front of Pula, please."
1. `collect` thing=litter, place=pula, count=4, spread=60: "Pick up the litter in front of Pula: {picked} of {count}."
2. `swim_to` character=turtle_hospital: "Bring it to the turtle hospital." → turtle_hospital: "Four bags fewer. Perla's cousins say thank you."

### 58. Jadra's story · `jadras_story`
errand · ch 1 · istria → losinj · giver `jadra` · rep 8, after `the_baron_gautsch` · 40 xp / 10 · once
> "When Nona and I were young, we swore to meet every summer. Then she had a pod to lead, and I had mine, and the summers went by."
> "Take her my whistle, {mira}. Tell her: next summer, I come south."
1. `swim_to` character=nona: "Bring Jadra's whistle home to Nona." → nona: "Jadra's whistle... I had almost forgotten how it goes. Next summer, then. I will be waiting."

Consequence: Jadra visits Lošinj in chapter 3 (`CharacterData.after = jadras_story`, mission 179).

### 59. Perla's tag · `perlas_tag`
errand · ch 1 · istria: kamenjak · giver `turtle_hospital` · rep 9, after `the_turtle_hospital` · 40 xp / 10 · once
> "Perla carries a little radio on her shell. It tells us where she swims. Today it says: near Kamenjak!"
> "Find her, and lead our boat to her? We want to see if she is fat and happy."
1. `find` character=perla, place=kamenjak, spread=140: "Find Perla near Kamenjak: listen for her." → perla: "{mira}! I ate so many jellyfish. Look at me!"
2. `guide` companions=[turtle_hospital], to_character=perla, speed=6: "Lead the turtle hospital to Perla." → turtle_hospital: "Fat and happy! Her tag says she swam all the way round Istria. Off you go, Perla."

New: model `young_loggerhead_tagged` (Perla, with her tag).

## The three pods, before and after the gathering

(2026-12-26: the legs of the longest missions were shortened so that each stays under 900 s by the checker's estimate, which check_missions.gd now enforces: the hunts herd from the fishing grounds near Osor and the Srakane, the great gathering is given by Vela at Osor with the pods waiting near the Srakane, out_past_susak is given by the gull on Susak and Grom's loop leaves out the Srakane, Ruža is found on her way to the Srakane, the calves of the weevers swim home by themselves, and Brko's race ends at the south cape.)

(2026-12-30: Mira swims slower and speeds up slowly now, and the checker counts it; so again: the great gathering calls the pods at `fish_14`, `fish_7` and the Srakane (1079 s before), the pieces of the net that took Mali need no swim back to Grom (1135 s), Ruža is found at `fish_24` (898 s), Brko's hake live off the south cape too, at `fish_1` (951 s), and Nona's whistle calls the groups at `fish_5`, Ilovik's meadow and the south cape (996 s).)

The pods' missions carry on from `ruza_among_the_far_ones` (cliff 3) and `the_net_that_took_mali` (far 3), which already earn the standing "Trusted" (4, at 60 points) that `the_great_gathering` needs: one more each, where the old wounds are (Vela's lost hunting ground, Mali's rock), then a choice of where the three pods hunt together next, and what the other pod gives in return.

### 60. Where the cliff pod hunted · `where_the_cliff_pod_hunted`
pod `cliff` #4 · ch 1 · losinj: osor, cres_cliffs · giver `vela` · rep 11, standing 3, after `ruza_among_the_far_ones` · 70 xp / 25 · once
> "Before the quarrel, the cliff pod hunted under the white cliffs of Cres. We have not been there since."
> "Ruža wants to see it. I... want to see it too. Lead us there, {mira}, and hunt beside us."
1. `guide` companions=[vela, ruza], place=cres_cliffs, speed=6.5: "Lead Vela and Ruža to the cliffs of Cres."
2. `hunt` fish=hake, count=3, place=cres_cliffs: "Hunt hake under the cliffs with the cliff pod: {caught} of {count}." → vela: "The vultures still circle above, as when I was a calf. Thank you for bringing an old dolphin home."

New: ground hake at cres_cliffs.

### 61. Mali's rock · `malis_rock`
pod `far` #4 · ch 1 · losinj: srakane · giver `grom` · rep 11, standing 3, after `the_net_that_took_mali` · 70 xp / 25 · once
> "There is a rock off the Srakane where Mali liked to play. I never go there."
> "Will you swim there with me? You don't have to say anything."
1. `follow` leader=grom, route=[susak_shelf, srakane], keep_within=30: "Swim with Grom to Mali's rock."
2. `stay_near` character=grom, route=[srakane], seconds=20, within=20: "Stay with Grom a while." → grom: "He blew bubble rings here, round and round. ...It is good to remember him with someone, {mira}."

### 62. Tag of the three pods · `tag_of_three_pods`
pod `all` errand · ch 1 · losinj: osor · giver `ruza` · rep 11, standing 4, after `the_great_gathering` · 15 xp / 6 · again after 200 s
> "Kiša and I made up a new game: tag of the three pods! One from each pod. You're it, {mira}!"
1. `tag` rivals=[ruza, kisa, iva], place=osor, seconds=75: "Play tag with Ruža, Kiša and Iva by Osor." → kisa: "Next time I'm it! Grom says I may come to the channel whenever I like now."

### 63. The next hunt · `the_next_hunt`  ⟡ choice
pod `all` #2 · ch 1 · losinj: veli_losinj · giver `nona` · rep 11, standing 4, after `the_great_gathering` · 60 xp / 15 · once
> "The three pods want to hunt together again next moon. But where? Grom says the Srakane. Vela says the channel of Osor."
> "They both said: let {mira} decide. You choose, little one. Whichever you choose, the other pod will be glad too."
1. NEW `choice` speaker=nona, lines=["Where do the three pods hunt next?"]:
   * "At the Srakane!" → flag `hunt_srakane`; pod_points {far: 10}; nona: "The far pod's sea. Grom will be proud, and Vela will want to show you her games."
   * "In the channel of Osor!" → flag `hunt_osor`; pod_points {cliff: 10}; nona: "The cliff pod's channel. Vela will be proud, and Grom will want to show you his games."
2. `swim_to` character=vela: "Tell Vela." → vela: "So be it. The channel and the open sea are one sea now."

Consequence: 64 and 66 (Srakane), or 65 and 67 (Osor).

### 64. The hunt at the Srakane · `hunt_at_the_srakane`
pod `far` #5 · ch 1 · losinj: fish_21 → srakane · giver `grom` · rep 11, standing 4, after `the_next_hunt`, requires `hunt_srakane` · 90 xp / 30 · once
> "You chose my sea. Then lead the hunt, little one. Bring the sardines to the Srakane, and the three pods will be waiting."
1. `herd` fish=sardine, count=16, from=fish_21, to=srakane, helper=grom: "Herd the sardines to the three pods at the Srakane." → grom: "Three pods, at my rock, and not a fin raised in anger. You did that, {mira}."

### 65. The hunt in the channel · `hunt_in_the_channel`
pod `cliff` #5 · ch 1 · losinj: fish_25 → osor · giver `vela` · rep 11, standing 4, after `the_next_hunt`, requires `hunt_osor` · 90 xp / 30 · once
> "You chose our channel. Then lead the hunt. Bring the sardines up to Osor, and the three pods will be waiting."
1. `herd` fish=sardine, count=16, from=fish_25, to=osor, helper=vela: "Herd the sardines to the three pods at Osor." → vela: "The far pod in our channel, hunting beside us. My old ones cried, {mira}. The good kind of crying."

### 66. Games at Osor · `games_at_osor`
pod `cliff` #6 · ch 1 · losinj: osor · giver `vela` · rep 11, standing 4, after `hunt_at_the_srakane`, requires `hunt_srakane` · 60 xp / 20 · once
> "You hunted in Grom's sea. Now come to ours: the cliff pod has a game older than any of us. Follow the leader, under the bridge and back!"
1. `follow` leader=ruza, route=[osor, nerezine, osor], keep_within=25: "Follow Ruža in the old game of the cliff pod."
2. `tag` rivals=[ruza, toni], place=osor, seconds=60: "Then tag, with Ruža and Toni." → vela: "The cliff pod plays with the bay pod again. That was the last thing I wanted to see."

### 67. Games on the shelf · `games_on_the_shelf`
pod `far` #6 · ch 1 · losinj: susak_shelf · giver `grom` · rep 11, standing 4, after `hunt_in_the_channel`, requires `hunt_osor` · 60 xp / 20 · once
> "You hunted in Vela's channel. Now come to the shelf: Kiša wants to show you the far pod's game. Who finds the flatfish first?"
1. `hunt` fish=flatfish, count=3, place=susak_shelf: "Find the flatfish on the shelf before Kiša: {caught} of {count}."
2. `swim_to` character=kisa: "Show Kiša your catch." → kisa: "Three! I only have two. Grom laughed out loud, {mira}. Grom never laughs."

# Chapter 2: The fish of the Kornati

The regions `kornati` (opened by 69): the bay of Telašćica with its high cliffs and the salt lake Mir behind a narrow ridge, Sali, the passage of Mala Proversa, the long channel of Kornat, the "crowns" (the cliffs that fall into the open sea), Levrnaka, Piškera, Vrulje, Žut, Ravni Žakan; and `sibenik` (opened by 90): the fortress of St Nicholas at the narrow channel of St Anthony, Šibenik, the mouth of the Krka and the bay of Prukljan, the mussel farms, Zlarin, Prvić and Krapanj of the sponge divers. New characters: Stina, the leader of the Kornati pod, and her young Zora and Bodo; Kirnja, an old grouper; the green boat of the park rangers; Vranka, a shag; Lada, a young loggerhead; the mussel farmer; the sponge divers of Krapanj; Šime, an old fisherman of Sali.

### 68. News from the south · `news_from_the_south`
story #15 · ch 2 · losinj: susak · giver `nona` · rep 11, after `the_great_gathering` · 90 xp / 8
> "The gulls bring strange news from the south, {mira}. They say the fish have left a bay called Telašćica, in the Kornati."
> "A pod lives there, and it is hungry. Go and ask the gull of Susak what she saw."
1. `swim_to` character=gull: "Ask the gull of Susak about the Kornati." → gull: "Empty! A whole bay, and not a sardine in it. The gulls of the Kornati fly all the way to Šibenik to eat. Something is wrong down there."
2. `swim_to` character=nona: "Tell Nona." → nona: "A hungry pod and an empty bay. That is how our quarrel began, long ago. Rest tonight; tomorrow you swim south."

### 69. The long swim south · `the_long_swim_south`
story #16 · ch 2 · losinj → kornati: telascica · giver `nona` · rep 11 · opens `kornati` · 120 xp / 10
> "Follow the coast south, past the islands of Zadar, to the bay of Telašćica. It is a long swim: rest in the bays on the way."
> "The Kornati pod is led by Stina. She is proud, like Vela. Tell her the pod of Lošinj sends help, not hunters."
1. `swim_to` place=telascica, radius=40: "Swim south to the bay of Telašćica."
2. `find` character=stina, place=telascica, spread=150: "Find Stina, the leader of the Kornati pod: listen for her whistle." → stina: "A dolphin from Lošinj, alone, so far south? Then the gulls were right, and the whole sea is talking about our empty bay."

New: region `kornati`; places `telascica`; character `stina` (pod `kornati`, leads).

### 70. The empty bay · `empty_telascica`
story #17 · ch 2 · kornati: telascica, telascica_cliffs, mir_shore · giver `stina` · rep 11 · 100 xp / 8
> "See for yourself. Swim the whole bay: under the cliffs, by the salt lake, round the islets."
> "Every summer it was full of fish. Now my calves go hungry to sleep."
1. `swim_to` place=telascica_cliffs: "Swim under the cliffs of Telašćica." → (narrator) "The cliffs fall a hundred and sixty metres into the sea. Below them: nothing. Not one fish."
2. `swim_to` place=mir_shore: "Swim to the shore of the salt lake." → (narrator) "Behind a narrow ridge of stone lies a lake saltier than the sea. No fish in front of it either."
3. `swim_to` character=stina: "Tell Stina." → stina: "Empty everywhere. The fish did not die, {mira}. They left. But why?"

New: places `telascica_cliffs`, `mir_shore`.

### 71. The Kornati whistle · `the_kornati_whistle`
pod `kornati` #1 · ch 2 · kornati: telascica, sali · giver `stina` · rep 11, standing 1, after `the_long_swim_south` · 50 xp / 12 · once
> "If you swim in our waters, you must know our whistle. Follow me along the shore to Sali and back, and listen."
1. `follow` leader=stina, route=[telascica, sali, telascica], keep_within=30: "Follow Stina to Sali and back." → stina: "You whistle it badly. But you whistle it. The Kornati pod will answer you now."

New: place `sali`.

### 72. Old Kirnja · `old_kirnja`
story #18 · ch 2 · kornati: telascica_cliffs · giver `stina` · rep 11 · 100 xp / 8
> "If anyone knows where the fish went, it is old Kirnja. He is a grouper, older than my grandmother, and he never leaves the cliffs."
> "He hides in the cracks. Find him."
1. `find` character=kirnja, place=telascica_cliffs, spread=100: "Find old Kirnja in the cracks of the cliffs." → kirnja: "Hrrm. A dolphin who asks before {she} eats. The fish? They went south, little one. Every shoal, through the Kornati. Something turned them back at the door."
2. `swim_to` character=stina: "Bring Kirnja's words to Stina." → stina: "'Turned back at the door.' He always talks in riddles. But south: then that is where we look."

New: character `kirnja` (model `dusky_grouper`).

### 73. The green boat · `the_green_boat`
story #19 · ch 2 · kornati: telascica, levrnaka · giver `ranger_boat` · rep 11 · 100 xp / 8
> "Hello! We are the rangers of the Kornati. We know the yellow boat of Lošinj. They told us about a dolphin who helps!"
> "Swim beside us for a while, so we can photograph your fin. Then our two boats will both know you."
1. `stay_near` character=ranger_boat, route=[telascica, levrnaka], seconds=20, within=14: "Swim beside the green boat: {seconds} s more." → ranger_boat: "There it is, your nick! The yellow boat has it in their book too. You are the first dolphin in both."
2. `swim_to` character=ranger_boat: "Tell them about the empty bay." → ranger_boat: "We see it too. Fewer fish every week. If you find out why, tell us first!"

New: character `ranger_boat` (model `ranger_boat`); place `levrnaka`.

### 74. Kirnja's cave · `kirnjas_cave`
errand · ch 2 · kornati: telascica_cliffs · giver `kirnja` · rep 11, after `old_kirnja` · 30 xp / 3 · once
> "Hrrm. In the cave under my cliff lies a lamp. The fishermen lost it long ago, fishing at night."
> "It bothers me. Take it to the green boat, will you?"
1. `cave` cave=telascica_cave, find=lost: "Find the old lamp in the cave under the cliffs. Click to hear the walls!"
2. `swim_to` character=ranger_boat: "Bring the lamp to the green boat." → ranger_boat: "A fishing lamp! The fishermen of the Kornati fished at night with these, and the fish swam up to the light."

New: cave `telascica_cave` (treasure `fishing_lamp`).

### 75. The shags of the Kornati · `the_shags_of_the_kornati`
story #20 · ch 2 · kornati: piskera · giver `vranka` · rep 11 · 100 xp / 8
> "You are looking for the fish? I see everything from the air. I dive for them too, deep, kicking with my big feet."
> "A few small shoals are left by Piškera. Catch three and show me: then I'll tell you which way the big ones went."
1. `hunt` fish=sardine, count=3, place=piskera: "Catch sardines by Piškera: {caught} of {count}."
2. `swim_to` character=vranka: "Show Vranka." → vranka: "Good. The big shoals went south-east, along the islands, towards the river where the fresh water comes in. I have seen them from above."

New: character `vranka` (model `mediterranean_shag`); place `piskera`; ground sardine at piskera.

### 76. Fish for Vranka's chicks · `fish_for_vrankas_chicks`
errand · ch 2 · kornati: piskera · giver `vranka` · rep 11, after `the_shags_of_the_kornati` · 20 xp / 2 · again after 240 s
> "My chicks eat all day, and the fish are so few. Could you catch two for them?"
1. `hunt` fish=sardine, count=2, place=piskera: "Catch sardines for Vranka's chicks: {caught} of {count}."
2. `swim_to` character=vranka: "Bring them to Vranka." → vranka: "Gulp, gulp! Shags spread their wings to dry them after a dive. Mine are drying with full bellies now."

### 77. Through the islands · `through_the_islands`
story #21 · ch 2 · kornati: levrnaka, piskera, kornat_channel, vrulje · giver `stina` · rep 11 · 110 xp / 8
> "Vranka says south-east. Then we follow the shoals' way, through the islands. Stay close: the channels between the Kornati are narrow, and there are so many islands I lose count."
1. `follow` leader=stina, route=[levrnaka, piskera, kornat_channel, vrulje], keep_within=30: "Follow Stina through the Kornati to Vrulje." → stina: "Eighty-nine islands, and nearly every one bare stone. People kept sheep here and built walls of stone to keep them, all by hand."

New: places `kornat_channel`, `vrulje`.

### 78. The crowns · `the_crowns`
story #22 · ch 2 · kornati: mana_crowns · giver `stina` · rep 11 · 110 xp / 10
> "My daughter Zora swam out to the crowns: the cliffs on the open side, where the islands fall into the deep sea. She wants to find the fish herself."
> "The waves are big there. Find her, and bring her back to me."
1. `find` character=zora, place=mana_crowns, spread=130: "Find Zora under the crowns: listen for her whistle." → zora: "I'm not lost! I'm looking for the fish! ...Okay, I'm a little lost."
2. `guide` companions=[zora], to_character=stina, speed=6: "Bring Zora back to Stina." → stina: "Zora. What did I say about the crowns? ...{mira}, I owe you. She is as stubborn as I was."

New: place `mana_crowns`; character `zora` (pod `kornati`).

### 79. Fish for the Kornati mothers · `fish_for_the_kornati_mothers`
pod `kornati` #2 · ch 2 · kornati: vrulje · giver `stina` · rep 11, standing 2, after `the_kornati_whistle` · 60 xp / 20 · once
> "The mothers of my pod feed their calves milk, and they need fish for it. Bring four, if you can find them."
1. `hunt` count=4, place=vrulje: "Catch fish for the mothers of the Kornati pod: {caught} of {count}."
2. `swim_to` character=stina: "Bring them to Stina." → stina: "Four fish, from a stranger. The mothers have asked me who you are. I told them: a friend."

New: ground mullet at vrulje.

### 80. The quiet bay · `the_quiet_bay`
story #23 · ch 2 · kornati: ravni_zakan · giver `ranger_boat` · rep 11 · 110 xp / 10
> "The pod needs a quiet bay to rest in, away from the fast boats. Their noise is loud under water, and the dolphins can't hear each other."
> "Show us where Stina's pod sleeps, and we'll put buoys there, so the boats go slowly."
1. `guide` companions=[ranger_boat], place=ravni_zakan, speed=6: "Lead the green boat to the bay where the pod rests." → ranger_boat: "We'll lay the buoys at once. Slow boats only, from now on. Dolphins talk with whistles: here they will hear each other again."
2. `swim_to` character=stina: "Tell Stina." → stina: "A quiet bay. You think of everything, {mira}."

New: place `ravni_zakan`; object `quiet_zone_buoy` (reuse `marker_buoy`).

### 81. The bura of the Kornati · `the_bura_of_the_kornati`  ⟡ choice
story #24 · ch 2 · kornati: vrulje → sali · giver `stina` · rep 11 · weather bura · 130 xp / 10
> "The bura is coming! It blows down from the mountains, and out here there is nowhere to hide."
> "Lead the calves to Sali. You can go inside, along the islands, where the wind is weaker but the way is long and rocky. Or outside, across the open water: short, but rough."
1. NEW `choice` speaker=stina, lines=["Which way do you lead the calves?"]:
   * "Inside, along the islands!" → flag `route_inside`; stina: "Slow and safe. Keep them close to the stone." steps: `guide` companions=[zora, bodo, kornati_calf], place=sali, speed=5, objective "Lead the calves inside, along the islands, to Sali." (the route passes `kornat_channel`)
   * "Outside, the short way!" → flag `route_outside`; stina: "Fast, then! Keep them together in the waves." steps: `guide` companions=[zora, bodo, kornati_calf], place=sali, speed=7, objective "Lead the calves across the open water to Sali." (the route passes `kornati_open_sea`)
2. `swim_to` character=stina: "Tell Stina the calves are safe." → stina: "All of them, in Sali, out of the wind. Not one calf lost. Hm. I could not have done it better, {mira}."

Consequence: inside, Mira passes old Šime sheltering in his boat (82); outside, she sees a sailor who fell into the waves (83). Both are met; only the story differs.
New: characters `bodo`, `kornati_calf` (pod `kornati`); place `kornati_open_sea`.

### 82. Šime's story · `simes_shelter`
errand · ch 2 · kornati: kornat_channel · giver `sime` · rep 11, after `the_bura_of_the_kornati`, requires `route_inside` · 30 xp / 3 · once
> "I saw you in the bura, leading the little ones along the stone. My grandfather did the same with his boat: always inside, along the islands."
> "My nets are full of the bura's litter now. Would you bring me what floats around here?"
1. `collect` thing=litter, place=kornat_channel, count=4, spread=60: "Pick up what the bura left in the channel: {picked} of {count}."
2. `swim_to` character=sime: "Bring it to Šime." → sime: "Thank you. When I was a boy, these islands were full of fish. I hope you find out where they went, dolphin."

New: character `sime` (boat: reuse `wooden_gajeta_1`).

### 83. The sailor from the storm · `the_sailor_from_the_storm`
errand · ch 2 · kornati: kornati_open_sea · giver `sailing_kornati` · rep 11, after `the_bura_of_the_kornati`, requires `route_outside` · 40 xp / 3 · once
> "Dolphin! A gust knocked our friend into the water when you passed with the calves! He has his life jacket on, but the waves carry him away from us."
1. NEW `rescue` who=adult, place=kornati_open_sea, spread=60, to_character=sailing_kornati: "Bring the sailor back to his boat." → sailing_kornati: "Got him! Cold and wet and laughing. We'll tell everyone in Sali about the dolphin of the bura."

New: character `sailing_kornati` (reuse `sailboat_03_blue_water_ketch`); model `castaway_adult`.

### 84. The race of Sali · `the_race_of_sali`
story #25 · ch 2 · kornati: sali · giver `sime` · rep 11 · 110 xp / 10
> "Today is the feast of Sali! The boats race across the harbour, and the whole village shouts."
> "Swim beside my boat in the race, dolphin. With a dolphin beside it, a boat can't lose!"
1. `follow` leader=sime, route=[sali, telascica, sali], keep_within=25: "Swim beside Šime's boat in the race of Sali." → sime: "Second! Second is very good for an old man and his old boat. Did you hear them cheer for you?"
2. NEW `leap` character=sime, count=2: "Leap for the people of Sali!" → sime: "Now they'll talk about it all winter."

New: LeapStep.

### 85. Zora's salt lake · `zoras_salt_lake`
story #26 · ch 2 · kornati: mir_shore · giver `zora` · rep 11 · 100 xp / 8
> "Mama says I may go anywhere with you. Come, I'll show you the lake behind the stones! We can't swim in, but we can listen to it."
1. `follow` leader=zora, route=[telascica, mir_shore], keep_within=25: "Follow Zora to the salt lake."
2. `swim_to` character=stina: "Swim back to Stina with Zora." → stina: "The lake fills through cracks in the rock, so it is saltier and warmer than the sea. People bathe in its mud. Zora loves it. Did she tell you about the fish yet?" → zora: "Oh! Yes! At the lake I heard the shoals. Far away, behind Kornat. Going south!"

### 86. Zora's tag · `zoras_tag`
pod `kornati` errand · ch 2 · kornati: vrulje · giver `zora` · rep 11, standing 2 · 15 xp / 6 · again after 150 s
> "Tag! The Kornati way: whoever is it may only swim between two islands! You're it, {mira}!"
1. `tag` rivals=[zora, bodo], place=vrulje, seconds=70: "Play tag with Zora and Bodo by Vrulje." → bodo: "Again! Again!"

### 87. Lada · `lada_the_young_turtle`
story #27 · ch 2 · kornati: zut, ravni_zakan · giver `stina` · rep 11 · 110 xp / 10
> "A gull came down from your islands, with a message from an old turtle. Kora, she calls herself."
> "She says: a young turtle called Lada is lost in the Kornati, far from the meadows. Help her as you once helped me."
1. `find` character=lada, place=zut, spread=140: "Find the young turtle Lada near Žut." → lada: "Are you the dolphin Kora sent? There's no seagrass here, only stone!"
2. `guide` companions=[lada], place=ravni_zakan, speed=4, stay=true: "Lead Lada to the seagrass of Ravni Žakan." → lada: "Seagrass! Kora said you were kind. She didn't say you were fast."

Kora's message comes by the gulls, so the mission is offered in the Kornati. New: character `lada` (reuse `kora_turtle`, 0.6 m, lighter); place `zut`.

### 88. Count the pen shells · `count_the_pen_shells`
errand · ch 2 · kornati: telascica · giver `ranger_boat` · rep 11, after `the_green_boat` · 35 xp / 3 · once
> "The great pen shells of the Adriatic fell sick a few years ago, and most of them died. Scientists look everywhere for the ones that lived."
> "Search the meadow in Telašćica. If you find a living one, we'll protect it."
1. `collect` thing=pen_shell, take=false, place=telascica, count=2, spread=70: "Find living pen shells in Telašćica: {picked} of {count}."
2. `swim_to` character=ranger_boat: "Tell the green boat where they are." → ranger_boat: "Two! Alive and open! These ones might be strong against the sickness. Their young could bring the meadows back, here and up in Lošinj too."

### 89. The tuna pass · `the_tuna_pass`
story #28 · ch 2 · kornati: kornati_open_sea · giver `stina` · rep 12 · 120 xp / 10
> "The great tuna are passing outside the crowns. They are as big as we are, and faster than anything in the sea."
> "Where they go, there are sardines. Follow them, but don't come too close: they don't share."
1. `follow` leader=tuna, route=[mana_crowns, kornati_open_sea, kornat_channel], keep_within=45: "Follow the tuna along the open side of the Kornati." → (narrator) "The tuna turn east, into the islands, and vanish towards the coast."
2. `swim_to` character=stina: "Tell Stina where the tuna went." → stina: "East, towards Šibenik and the river. Kirnja, Vranka, Zora, and now the tuna. Everything points to the river."

New: character `tuna` (a group of three; model `bluefin_tuna`).

### 90. Towards the river · `towards_the_river`
story #29 · ch 2 · kornati → sibenik: st_nicholas_fortress · giver `vranka` · rep 12 · opens `sibenik` · 130 xp / 10
> "I'll fly ahead and you swim below me. East, along the islands, to the fortress at the river's door."
> "Watch for my shadow on the water!"
1. `follow` leader=vranka, route=[vrulje, zut], keep_within=50: "Follow Vranka's shadow east past Žut."
2. `swim_to` place=st_nicholas_fortress, radius=30: "Swim on east to the fortress of St Nicholas." → vranka: "There: the fortress guards the narrow channel to Šibenik. The fish went in there. So many fish, and the whole river behind them!"

New: region `sibenik`; place `st_nicholas_fortress`; landmark `st_nicholas_fortress` (the fortress).

### 91. The fortress channel · `the_fortress_channel`
story #30 · ch 2 · sibenik: st_anthony_channel, sibenik, krka_mouth · giver `vranka` · rep 12 · 120 xp / 10
> "The channel is narrow, and the ferries come through it all day. Watch out for them!"
> "Swim through to the town, and then up to where the river meets the sea."
1. `swim_to` place=st_anthony_channel: "Swim into the narrow channel of St Anthony. Watch for the ferries!"
2. `swim_to` place=sibenik: "Swim past the town of Šibenik." → (narrator) "Above the water stands a church built all of stone, even its roof, with a row of stone faces looking down at the sea."
3. `hunt` count=3, place=krka_mouth: "Find the shoals at the river's mouth: {caught} of {count}." → (narrator) "Fish everywhere! Sardines, bream, mullets, all crowded where the river's green water meets the sea."

New: places `st_anthony_channel`, `sibenik`, `krka_mouth`; landmark `sibenik_st_james_cathedral`; character `sibenik_ferry` (reuse `ferry_07_coastal_passenger_ferry`); grounds at krka_mouth.

### 92. The mussel farmers · `the_mussel_farmers`
story #31 · ch 2 · sibenik: krka_mussel_farm, st_anthony_channel · giver `mussel_farmer` · rep 12 · 120 xp / 10
> "So many fish came into the river this summer! It's wonderful, and terrible: the sea bream are eating our mussels off the ropes."
> "Could you herd them out, away from the farm? Not far: just out to the channel."
1. `herd` fish=sea_bream, count=12, from=krka_mussel_farm, to=st_anthony_channel: "Herd the sea bream away from the mussel farm." → mussel_farmer: "Shoo, bream, shoo! Taste the water here: the fresh river floats on top of the salty sea, like oil on water. Mussels love it."
2. `swim_to` character=mussel_farmer: "Ask the farmer why so many fish came this year." → mussel_farmer: "Usually half of them stay out in the Kornati. Something there must be scaring them off. Ask the rangers?"

New: place `krka_mussel_farm`; character `mussel_farmer` (boat `mussel_boat`); object `mussel_farm`.

### 93. Lada at the river mouth · `lada_at_the_river_mouth`
story #32 · ch 2 · sibenik: krka_mussel_farm · giver `mussel_farmer` · rep 12 · 130 xp / 10
> "A young turtle is caught in a loose rope at the farm! She can still breathe, but she can't swim free."
> "Find her, and bring me to her. I'll cut the rope."
1. `find` character=lada, place=krka_mussel_farm, spread=80: "Find the turtle in the ropes of the farm." → lada: "{mira}! I followed the jellyfish all the way here, and then the rope... I'm sorry!"
2. `guide` companions=[mussel_farmer], to_character=lada, speed=5: "Lead the farmer to Lada." → mussel_farmer: "Snip! Free. Off you go, little one. And I'll tie that rope properly, I promise."

### 94. The hungry ones · `the_hungry_ones`  ⟡ choice
story #33 · ch 2 · sibenik: zlarin → prvic or krapanj · giver `vranka` · rep 12 · 140 xp / 12
> "A shoal of sardines came round Zlarin. Your Kornati friends followed the fish here, hungry, and wait by Prvić."
> "But my chicks are on the rocks of Krapanj, and they are hungry too. You can only lead the shoal one way. Where do you take it?"
1. NEW `choice` speaker=vranka, lines=["Where do you lead the shoal?"]:
   * "To the Kornati pod!" → flag `shoal_to_pod`; pod_points {kornati: 10}; vranka: "Then I'll find fish for my chicks elsewhere. Go on!" steps: `herd` fish=sardine, count=14, from=zlarin, to=prvic, helper=zora, objective "Herd the sardines to the Kornati pod by Prvić."
   * "To Vranka's chicks!" → flag `shoal_to_shags`; vranka: "Thank you! Stina's pod is quick: they'll catch the next one." steps: `herd` fish=sardine, count=14, from=zlarin, to=krapanj, objective "Herd the sardines to the rocks of Krapanj."
2. `swim_to` character=stina: "Tell Stina." → stina: "Good. Everybody eats in the end, {mira}. That is how the sea works when nobody quarrels."

Consequence: with the pod, Stina's hunters are strong and guard the passage later (105); with the shags, Vranka's shags watch from above and spot Lada in danger (106).
New: places `zlarin`, `prvic`, `krapanj`; ground sardine at zlarin.

### 95. The sponge divers · `the_sponge_divers`
story #34 · ch 2 · sibenik: krapanj · giver `krapanj_divers` · rep 12 · 120 xp / 10
> "On Krapanj we have dived for sponges for three hundred years. A monk from Crete taught our great-great-grandfathers."
> "Our grandfather's old brass helmet fell from the boat. It's heavy, and the sea is deep. Could you find it?"
1. `collect` thing=diving_helmet, place=krapanj, count=1, spread=60: "Find the old diving helmet off Krapanj."
2. `swim_to` character=krapanj_divers: "Bring it to the sponge divers." → krapanj_divers: "Grandfather's helmet! Thank you, dolphin. If ever you need divers, you call us. Divers help those who help."

Consequence: the sponge divers come to cut the ghost net free (107).
New: character `krapanj_divers` (model `sponge_boat`); object `diving_helmet`.

### 96. The coral of Zlarin · `the_coral_of_zlarin`
errand · ch 2 · sibenik: zlarin · giver `krapanj_divers` · rep 12, after `the_sponge_divers` · 35 xp / 3 · once
> "The people of Zlarin made jewellery from red coral for centuries. Now the coral is protected, and nobody takes it."
> "There is a cave by Zlarin with red coral on its ceiling. Swim through and tell us if it is still growing. Look, but don't touch!"
1. `cave` cave=zlarin, find=through: "Swim through the coral cave of Zlarin. Click to see!"
2. `swim_to` character=krapanj_divers: "Tell the divers." → krapanj_divers: "Still growing! Red coral grows only a few millimetres a year, in the dark. It's older than all of us."

New: cave `zlarin` (with `red_coral` on its walls).

### 97. The Kornati calves · `the_kornati_calves`
pod `kornati` #3 · ch 2 · kornati: piskera · giver `stina` · rep 12, standing 3, after `fish_for_the_kornati_mothers` · 80 xp / 25 · once
> "While my hunters are away, two blue sharks circle the calves by Piškera. You know how to chase them."
1. `guard` place=piskera, sharks=2, between=10: "Guard the Kornati calves: {chased} of {sharks} sharks chased off." → stina: "Zora watched every ram. Now she wants to be a shark chaser. Thank you, {mira}... I think."

### 98. Bodo up the river · `bodo_up_the_river`  ⟡ choice
story #35 · ch 2 · sibenik: prukljan → st_anthony_channel · giver `stina` · rep 12 · 140 xp / 12
> "Bodo! My son swam after the fish up the river, past the town, all the way to the lake of Prukljan. The water is half fresh there: it's no place for a dolphin."
> "Find him, and bring him back out to the sea."
1. `find` character=bodo, place=prukljan, spread=120: "Find Bodo in the bay of Prukljan." → bodo: "The water tastes funny here. And the ferries are so loud in the channel. I'm scared to swim past them."
2. NEW `choice` speaker=bodo, lines=["Do we go now, or wait for the evening, when the ferries stop?"]:
   * "Now! Stay right behind me." → flag `bodo_now`; bodo: "Right behind you!" steps: `guide` companions=[bodo], place=st_anthony_channel, speed=7, objective "Lead Bodo past the ferries, out through the channel."
   * "We'll wait for the evening." → flag `bodo_evening`; bodo: "Can we watch the sun go down?" steps: `stay_near` character=bodo, route=[prukljan], seconds=30, within=20, objective "Wait with Bodo until evening: {seconds} s more."; then `guide` companions=[bodo], place=st_anthony_channel, speed=6, objective "Lead Bodo out through the quiet channel."
3. `guide` companions=[bodo], to_character=stina, speed=7: "Bring Bodo to Stina." → stina: "Bodo! ...You brought him home, {mira}. Again you bring my children home."

Consequence: Bodo now likes racing the ferries' waves (99), or the glowing river at night (100).
New: place `prukljan`.

### 99. Bodo's ferry race · `bodos_ferry_race`
errand · ch 2 · sibenik: st_anthony_channel · giver `bodo` · rep 12, after `bodo_up_the_river`, requires `bodo_now` · 20 xp / 2 · again after 200 s
> "Since you led me past the ferries, I'm not scared of them anymore! I want to ride one's wave, like you. Race me!"
1. NEW `bow_ride` boat=sibenik_ferry, seconds=15: "Ride the ferry's bow wave with Bodo: {seconds} s more." → bodo: "Whee! Mama will never believe it."

### 100. The glowing river · `bodos_glowing_river`
errand · ch 2 · sibenik: prukljan · giver `bodo` · rep 12, after `bodo_up_the_river`, requires `bodo_evening` · weather night · 20 xp / 2 · again after 300 s
> "Remember the evening we waited? When it got dark, the water started to glow! Come and see it again."
1. `follow` leader=bodo, route=[st_anthony_channel, sibenik, krka_mouth], keep_within=25: "Follow Bodo through the glowing water." → bodo: "Every stroke sparkles! It's like swimming through stars."

### 101. Floats of the mussel farm · `floats_of_the_mussel_farm`
errand · ch 2 · sibenik: krka_mussel_farm · giver `mussel_farmer` · rep 12, after `the_mussel_farmers` · 20 xp / 2 · again after 300 s
> "The wind tore some floats off our lines, and they drift out to sea. Bring them back before a turtle bites one?"
1. `collect` thing=float, place=krka_mussel_farm, count=4, spread=70: "Find the loose floats: {picked} of {count}."
2. `swim_to` character=mussel_farmer: "Bring them to the mussel farmer." → mussel_farmer: "Back on the line they go, every one. A farmer could get used to a dolphin."

New: object `float` (model `farm_float`).

### 102. What the fish say · `what_the_fish_say`
story #36 · ch 2 · sibenik → kornati: mala_proversa · giver `kirnja` · rep 12 · 130 xp / 10
> "Hrrm. Vranka tells me you found where the fish went. Now find why. I told you: something turned them back at the door."
> "The door of Telašćica is the passage of Mala Proversa. Go and look. Look under the water."
1. `swim_to` place=mala_proversa, radius=25: "Swim to the passage of Mala Proversa." → (narrator) "A narrow passage between two islands. By the shore lie the stones of a Roman house, two thousand years old. And the water is strangely quiet."
2. `swim_to` character=kirnja: "Tell Kirnja." → kirnja: "Quiet, you say. The fish feel what you do not see. Go back with your clicks, little one."

New: place `mala_proversa`.

### 103. The net in the passage · `the_net_in_the_passage`
story #37 · ch 2 · kornati: mala_proversa · giver `kirnja` · rep 12 · 130 xp / 10
> "Swim slowly through the passage, and listen to what your clicks bring back."
1. `find` character=ghost_net_2, place=mala_proversa, spread=60, found_within=16: "Find what blocks the passage of Mala Proversa." → (narrator) "A huge lost net, stretched across the passage from wall to wall, under the water. {mira} knows that sound: a ghost net, like the one off the cape of Lošinj. Every shoal that comes home turns back from it."
2. `swim_to` character=stina: "Tell Stina." → stina: "A net. All summer, a net across our door. The fish were wiser than we were."

New: character `ghost_net_2` (model `ghost_net_wall`).

### 104. Call the rangers · `call_the_rangers`
story #38 · ch 2 · kornati: mala_proversa · giver `stina` · rep 12 · 130 xp / 10
> "The green boat said: if you find out why, tell us first. Go and fetch them!"
1. `guide` companions=[ranger_boat], to_character=ghost_net_2, speed=6, radius=22: "Lead the green boat to the net." → ranger_boat: "It's enormous. We can lift it, but somebody must dive down and cut it free from the rocks first. We need divers."

### 105. Stina's hunters · `stinas_hunters`
story #39 · ch 2 · kornati: mala_proversa · giver `stina` · rep 12, requires `shoal_to_pod` · 140 xp / 12
> "You fed my pod at Prvić, and now my hunters are strong. Fish are trapped in the net, and that calls the sharks."
> "Guard the passage with my hunters until the divers come."
1. `guard` place=mala_proversa, sharks=2, between=10: "Guard the passage with Stina's hunters: {chased} of {sharks} sharks chased off." → stina: "Not one shark got near the net. Your fish made us strong, {mira}, and we used it well."

### 106. The shags watch · `the_shags_watch`
story #40 · ch 2 · kornati: mala_proversa → telascica · giver `vranka` · rep 12, requires `shoal_to_shags` · 140 xp / 12
> "You fed my chicks at Krapanj, so now my whole colony watches the passage for you from above."
> "And we see Lada! She is swimming straight for the net, after a jellyfish. Quick!"
1. `find` character=lada, place=mala_proversa, spread=80: "Find Lada before she reaches the net!" → lada: "But the jellyfish was right there... oh. Oh! A net!"
2. `guide` companions=[lada], place=telascica, speed=4, stay=true: "Lead Lada away to Telašćica." → vranka: "Safe! The shags see everything, little dolphin. Now we watch the net until it's gone."

### 107. The divers come · `the_divers_come`
story #41 · ch 2 · kornati: sali → mala_proversa · giver `ranger_boat` · rep 12 · 140 xp / 12
> "The sponge divers of Krapanj have come! They say a dolphin once found their grandfather's helmet. They are waiting in Sali."
> "Lead them to the net!"
1. `swim_to` character=krapanj_divers: "Swim to the sponge divers in Sali." → krapanj_divers: "We said: if ever you need divers, call us. Show us the way!"
2. `guide` companions=[krapanj_divers, ranger_boat], to_character=ghost_net_2, speed=6, radius=22: "Lead the divers and the green boat to the net." → krapanj_divers: "Cut, cut, cut... it's free! Pull, rangers!" → ranger_boat: "It's out! The passage is open!"

The net leaves the sea: `ghost_net_2` has `CharacterData.until = the_divers_come` (gone once the mission is done).

### 108. The way is open · `the_way_is_open`
story #42 · ch 2 · kornati: kornat_channel → telascica · giver `stina` · rep 12 · 160 xp / 12
> "The fish are waiting in the channel of Kornat, afraid to try the passage again. Show them the way home!"
1. `herd` fish=sardine, count=18, from=kornat_channel, to=telascica, helper=zora: "Herd the shoal home through Mala Proversa into Telašćica." → stina: "They're home. Look at them, {mira}: the bay is silver again."

### 109. The feast of Telašćica · `telascica_feast`
story #43 · ch 2 · kornati: vrulje, piskera, sali → telascica · giver `stina` · rep 12 · 180 xp / 13
> "Tonight the whole Kornati pod eats in Telašćica, for the first time this summer. But they are scattered over the islands, searching."
> "Call them home with our whistle. Badly, as you whistle it. They will come."
1. `gather` places=[vrulje, piskera, sali], pods=[kornati, kornati, kornati], group=3, home=telascica: "Whistle the Kornati pod home: {called} of {groups} called." → stina: "The whole pod, behind a dolphin from Lošinj. From now on you are one of us too, {mira}."

### 110. Home for a while · `home_for_a_while`
story #44 · ch 2 · kornati → losinj · giver `stina` · rep 12 · 120 xp / 10
> "Go home to your grandmother, and tell her: the Kornati pod is fed, and it owes her grandchild a great debt."
> "And come back. Zora will not stop asking."
1. `swim_to` character=nona: "Swim home to Nona." → nona: "You followed the fish through eighty-nine islands, found a net nobody could see, and fed a pod that was not yours."
   "Rest now, {mira}. The far islands are calling, and soon you will hear them too."

### 111. Zora goes north · `zora_goes_north`
pod `kornati` #4 · ch 2 · kornati → losinj: osor · giver `stina` · rep 12, standing 3, after `the_kornati_calves` · 90 xp / 30 · once
> "Zora wants to see your home, and the dolphin Ruža you talk about. I let her go, if you lead her."
1. `guide` companions=[zora], place=osor, speed=6: "Lead Zora north to Osor." → ruza: "A dolphin from the Kornati? Here? Come on, I'll show you the bridge that opens!"
2. `tag` rivals=[zora, ruza], place=osor, seconds=60: "Play tag with Zora and Ruža." → zora: "Your friends are fun. Can I stay a week? Mama said maybe."

### 112. Litter of the Kornati · `litter_of_the_kornati`
errand · ch 2 · kornati: levrnaka · giver `ranger_boat` · rep 11, after `the_green_boat` · 20 xp / 2 · again after 300 s
> "The sandy beach of Levrnaka is beautiful, and the wind blows all the litter of the sea onto it. Help us?"
1. `collect` thing=litter, place=levrnaka, count=4, spread=60: "Pick up the litter by Levrnaka: {picked} of {count}."
2. `swim_to` character=ranger_boat: "Bring it to the green boat." → ranger_boat: "Clean again, until the next wind. And then we'll call you again!"

### 113. The sea microphone · `the_sea_microphone`
errand · ch 2 · kornati: kornat_channel · giver `ranger_boat` · rep 12, after `the_quiet_bay` · 35 xp / 3 · once
> "We put a microphone in the sea, on a buoy, to hear the dolphins. Every dolphin has its own whistle, like a name."
> "Swim near the buoy and whistle, so we can test it?"
1. `swim_to` character=listening_buoy: "Swim to the listening buoy in the channel of Kornat."
2. `stay_near` character=listening_buoy, seconds=15, within=20: "Whistle by the buoy: {seconds} s more." → ranger_boat: "We heard you! Your whistle is in our library now, next to Stina's and Zora's."

New: character `listening_buoy` (kind buoy; reuse `marker_buoy`).

### 114. A shark at Vrulje · `shark_at_vrulje`
errand · ch 2 · kornati: vrulje · giver `stina` · rep 12, after `the_kornati_calves` · 30 xp / 3 · again after 400 s
> "A blue shark came round the crowns. The calves are by Vrulje. Will you?"
1. `guard` place=vrulje, sharks=1: "Chase the shark from Vrulje: {chased} of {sharks}." → zora: "I helped! I swam next to you! ...From far away."

### 115. The lost mask · `the_lost_mask`
errand · ch 2 · kornati: levrnaka · giver `sailing_kornati` · rep 11 · 20 xp / 2 · once
> "My diving mask sank by the beach of Levrnaka! I can't see a thing under water without it."
1. `collect` thing=diving_mask, place=levrnaka, count=1, spread=50: "Find the diving mask by Levrnaka."
2. `swim_to` character=sailing_kornati: "Bring it back to the sailing boat." → sailing_kornati: "My mask! Now I can see the fish again. And a dolphin, up close!"

New: object `diving_mask`.

### 116. Šime's grandson · `a_grandson_overboard`
errand · ch 2 · kornati: vrulje · giver `sime` · rep 12, after `the_race_of_sali` · 40 xp / 3 · once
> "My grandson leaned out too far to wave at you, and splash! He has his life jacket on, but the current is taking him."
1. NEW `rescue` who=child, place=vrulje, spread=50, to_character=sime: "Bring Šime's grandson back to the boat." → sime: "Up you come! He says he wants to be a dolphin now. I told him: then learn to swim first!"

### 117. Jellyfish for Lada · `jellyfish_for_lada`
errand · ch 2 · kornati: zut · giver `lada` · rep 12, after `lada_the_young_turtle` · 25 xp / 2 · once
> "Kora told me: jellyfish are a turtle's sweets. But I always swim into the stinging end. Show me where they are?"
1. `guide` companions=[lada], place=zut, speed=4: "Lead Lada to the jellyfish by Žut." → lada: "Mmm. From above, not from below. Kora was right!"
2. `guide` companions=[lada], place=ravni_zakan, speed=4, stay=true: "Lead Lada back to her seagrass."

### 118. The Šibenik ferry wave · `the_sibenik_ferry_wave`
errand · ch 2 · sibenik: st_anthony_channel · giver `zora` · rep 12, after `the_fortress_channel` · 15 xp / 1 · again after 200 s
> "Bodo says the ferry of Šibenik makes the best waves. Show me how you ride them!"
1. NEW `bow_ride` boat=sibenik_ferry, seconds=15: "Ride the bow wave of the Šibenik ferry: {seconds} s more." → zora: "That's better than any wave of the crowns!"

### 119. Stina meets Nona · `stina_meets_nona`
pod `kornati` #5 · ch 2 · kornati → losinj: veli_losinj · giver `stina` · rep 12, standing 4, after `zora_goes_north` · 100 xp / 30 · once
> "I want to meet the dolphin who raised you. Lead me to Lošinj, {mira}."
1. `guide` companions=[stina], to_character=nona, speed=5: "Lead Stina north to Nona." → nona: "Stina of the Kornati. Welcome. My grandchild talks of nothing but your islands." → stina: "And mine of nothing but your grandchild."

### 120. Fish for Bodo · `fish_for_bodo`
pod `kornati` errand · ch 2 · kornati: sali · giver `bodo` · rep 12, standing 2, after `bodo_up_the_river` · 15 xp / 6 · again after 200 s
> "I'm hungry, and Zora gets all the mullets first. Help me catch two?"
1. `hunt` fish=mullet, count=2, place=sali: "Catch mullets by Sali for Bodo: {caught} of {count}."
2. `swim_to` character=bodo: "Bring them to Bodo." → bodo: "Thanks! Don't tell Zora."

New: ground mullet at sali.

### 121. Friend of the Kornati · `friend_of_the_kornati`
pod `kornati` #6 · ch 2 · kornati: mana_crowns · giver `stina` · rep 12, standing 4, after `stina_meets_nona` · 120 xp / 35 · once
> "Zora wants to chase her first shark. I am afraid, and she is ready. Swim beside her, {mira}, under the crowns."
1. `guard` place=mana_crowns, sharks=2, between=12: "Guard the crowns with Zora: {chased} of {sharks} sharks chased off." → zora: "I rammed one! From the side, like you showed me! It went away!"
   → stina: "My daughter is a shark chaser. And you are a friend of the Kornati, {mira}, for as long as there are islands."

# Chapter 3: The far islands

The regions `vis` (opened by 124): Komiža with its fishing boats and the Venetian tower on its harbour, Vis town and the ruins of the Greek town of Issa, the cove of Stiniva in its cliffs, Biševo with the Blue Cave and the Bear Cave, Ravnik with the Green Cave, the black volcanic islet of Brusnik, the far islet of Svetac, and Palagruža in the middle of the Adriatic; and `dubrovnik` (opened by 159): Mljet with Pomena, the sea lakes and the monastery on their islet, the cave of Odysseus; the oyster farms of Mali Ston; Lopud; Lokrum; the walls of Dubrovnik, Fort Lovrijenac, the port of Gruž and its cruise ships, Cavtat. Then home, where the chapter and the game end. New characters: Val, a young striped dolphin; Bonaca, the leader of the pod of the far islands, and her son Pero; Medi, the monk seal; the fishermen of Komiža in their falkuša; the boatmen of the Blue Cave; the divers of Vis; Sokolica, an Eleonora's falcon; the rangers of Mljet; the oyster farmer of Ston; the crew of the old carrack; the kayak guide; the harbour pilot; Murina, a moray eel.

A character may stand in the data of several regions under the same id (the yellow boat comes south for its summer count; Zora, Stina, Jadra visit), since one region is loaded at a time.

### 122. A stranger in the bay · `a_stranger_in_the_bay`
story #45 · ch 3 · losinj: south_cape · giver `nona` · rep 13 · 120 xp / 10
> "{mira}, the gulls saw a dolphin out past the south cape, alone. Not one of ours, not of the cliff pod, not of the far pod. A small one, with stripes."
> "Alone is no way for a young dolphin to be. Find him."
1. `find` character=val, place=south_cape, spread=80: "Find the striped dolphin out past the south cape." → val: "Hello? You're not my family. You're... bigger. And grey. Where am I?"
2. `swim_to` character=nona: "Bring Val's story to Nona." → nona: "A striped dolphin. They live far south, in the deep open sea. A storm must have carried him all the way here."

New: character `val` (model `striped_dolphin`, rigged as the dolphins).

### 123. Val is hungry · `val_is_hungry`
story #46 · ch 3 · losinj: east_sea · giver `val` · rep 13 · 110 xp / 10
> "I haven't eaten for two days. My family hunts the little fish of the deep, but here I can't find any."
> "Will you show me how you hunt here?"
1. `hunt` fish=sardine, count=3, place=east_sea: "Catch sardines in the east sea for Val: {caught} of {count}."
2. `swim_to` character=val: "Bring them to Val." → val: "Sardines! At home we eat the little squid that come up at night. These are good too. Thank you, big grey dolphin."

### 124. The way south · `the_way_south`
story #47 · ch 3 · losinj → vis: komiza · giver `nona` · rep 13 · opens `vis` · 150 xp / 12
> "Val's family lives in the deep sea around the far islands, past Vis. Take him there, {mira}. It is the longest swim you have ever made."
> "Rest in the Kornati on the way. Stina will be glad to see you."
1. `guide` companions=[val], place=komiza, speed=7, radius=35: "Lead Val south to the far islands, to Komiža." → val: "I know this water! It tastes like home!"

New: region `vis`; place `komiza`; landmark `komiza_kastel`.

### 125. The fishermen of Komiža · `the_fishermen_of_komiza`
story #48 · ch 3 · vis: komiza, vis_open_sea · giver `komiza_falkusa` · rep 13 · 120 xp / 10
> "A dolphin with a striped friend! We sail out on our falkuša, the old boat of Komiža. Swim with us, and we'll tell you what we saw at sea."
1. `stay_near` character=komiza_falkusa, route=[komiza_out, vis_open_sea, komiza_out], seconds=75, within=16: "Sail with the falkuša: {seconds} s more." → komiza_falkusa: "Our great-grandfathers sailed boats like this all the way to Palagruža, in the middle of the sea, to fish sardines. We saw striped dolphins by the black island, Brusnik, two days ago!"

New: character `komiza_falkusa` (model `falkusa`); place `vis_open_sea`.

### 126. The black island · `the_black_island`
story #49 · ch 3 · vis: brusnik · giver `val` · rep 13 · 120 xp / 10
> "Brusnik! Let's go, let's go! Maybe they're still there!"
1. `follow` leader=val, route=[komiza, brusnik], keep_within=30: "Follow Val to the black island of Brusnik." → (narrator) "An island of black, rounded stones, not white like all the others. It was made by a volcano, long ago."
2. `swim_to` place=brusnik, radius=40: "Listen for Val's family around Brusnik." → (narrator) "Nothing. Only the waves on the black stones." → val: "They've gone. Maybe further out... Who lives here? Maybe somebody saw them."

New: place `brusnik`.

### 127. Bonaca · `bonaca`
story #50 · ch 3 · vis: stiniva · giver `komiza_falkusa` · rep 13 · 120 xp / 10
> "Your kind lives here too, dolphin: a pod of grey ones like you. They rest in the cove of Stiniva, behind the cliffs. Their leader is old and wise."
1. `find` character=bonaca, place=stiniva, spread=100: "Find the leader of the pod of the far islands near Stiniva." → bonaca: "A grey one from the north, and a striped one from the deep. The sea is full of surprises this summer. I am Bonaca: it means a calm sea."
2. `swim_to` character=bonaca: "Ask Bonaca about Val's family." → bonaca: "The striped ones pass here at the end of every summer, out in the deep. They will come. Stay with us until then, both of you."

New: place `stiniva`; character `bonaca` (pod `vis`, leads).

### 128. Keep up with Bonaca · `keep_up_with_bonaca`
pod `vis` #1 · ch 3 · vis: stiniva, ravnik · giver `bonaca` · rep 13, standing 1, after `bonaca` · 60 xp / 12 · once
> "I am old, but I am not slow. Swim out round Ravnik with me, and the pod will know you."
1. `follow` leader=bonaca, route=[stiniva, ravnik, stiniva], keep_within=30: "Follow Bonaca out round the islets of Ravnik and back to Stiniva." (Departure: round the whole island is some 4.5 km at 1:12, a swim of a quarter of an hour, and its north-east coast holds the way by water too close.) → bonaca: "You keep up, and you don't show off. The pod of the far islands will answer your whistle."

New: places `vis_town`, `issa`.

### 129. The Blue Cave · `the_blue_cave`
story #51 · ch 3 · vis: bisevo_blue · giver `cave_boat` · rep 13 · 130 xp / 10
> "Have you seen the Blue Cave of Biševo, dolphin? At noon the sun shines into it through a hole under the water, and everything glows blue."
> "People come from all over the world to see it. You can swim in from below, where the boats can't!"
1. `cave` cave=bisevo_blue, find=through: "Swim into the Blue Cave by the opening under the water, and find the way through." → (narrator) "Blue light everywhere: the water glows as if lit from inside, and the rocks shine silver."
2. `swim_to` character=cave_boat: "Swim back to the boatmen." → cave_boat: "You saw it from below! We only ever see it from above. Was it bluer?"

New: cave `bisevo_blue`; place `bisevo_blue`; character `cave_boat` (reuse `wooden_pasara_1`, the small open boat).

### 130. Litter of Stiniva · `litter_of_stiniva`
errand · ch 3 · vis: stiniva · giver `bonaca` · rep 13, after `bonaca` · 25 xp / 2 · again after 300 s
> "The waves carry the litter of the whole sea into our cove, and the cliffs keep it in. Help me clear it, so the calves can rest."
1. `collect` thing=litter, place=stiniva, count=5, spread=22: "Pick up the litter in Stiniva: {picked} of {count}."
2. `swim_to` character=cave_boat: "Bring it to the boatmen." → cave_boat: "We'll take it to the port. The cove is clean again, dolphin."

### 131. The Bear Cave · `the_bear_cave`
story #52 · ch 3 · vis: bear_cave · giver `val` · rep 13 · 140 xp / 12
> "{mira}! I heard something in the cave on the other side of Biševo. A breathing, like a huge animal. Not a dolphin. Let's look!"
1. `cave` cave=bear_cave, find=character, character=medi: "Swim into the Bear Cave and find who breathes in the dark. Click to hear the walls!" → medi: "Who's there? Go away! ...Oh. A dolphin. Dolphins don't hurt seals. Come in, but quietly."
2. `swim_to` character=val: "Tell Val who it was." → val: "A seal! A real one! The fishermen say there used to be seals here, long ago, and they called the cave after them. 'Sea bears'!"

New: cave `bear_cave`; place `bear_cave`; character `medi` (model `monk_seal`); NEW CaveStep find=character.

### 132. Medi's fish · `medis_fish`
story #53 · ch 3 · vis: bear_cave · giver `medi` · rep 13 · 130 xp / 10
> "I am a monk seal. There are very few of us left in the whole sea. I hide in caves, because people's boats frighten me."
> "I'm hungry, and I don't like going out in the day. Would you bring me two hake from the deep water?"
1. `hunt` fish=hake, count=2, place=svetac: "Catch hake in the deep water by Svetac for Medi: {caught} of {count}."
2. `swim_to` character=medi, radius=10: "Bring them to Medi at the mouth of the cave. Slowly!" → medi: "Thank you. Inside my cave there is a little beach of pebbles, where I sleep. Nobody knows. Only you."

New: ground hake at svetac.

### 133. The secret of the Bear Cave · `the_secret_of_the_bear_cave`  ⟡ choice
story #54 · ch 3 · vis: bear_cave · giver `yellow_boat` · rep 13 · 150 xp / 12
> "{mira}! We came south for our summer count. And on our sea microphone we heard a strange sound, near Biševo. Almost like... a seal?"
> "Have you seen one? If there is a seal, we could protect her cave: no boats, no noise. But only if you think that is right."
1. `swim_to` character=medi, radius=10: "Swim to Medi and think." → medi: "The yellow boat? I don't know them. You know them. You decide, {mira}."
2. NEW `choice` speaker=yellow_boat, lines=["Do you tell the yellow boat about Medi?"]:
   * "Yes: protect her cave." → flag `seal_told`; yellow_boat: "Thank you for trusting us. We'll ask for her cave to be closed to boats, and we will never go in ourselves."
   * "It's her secret." → flag `seal_secret`; yellow_boat: "Then we never heard anything. A secret kept by a dolphin is a good secret."

Consequence: told, the people protect the cave with a line of buoys (134, 154); kept, Medi trusts Mira with what nobody has seen (135, 153). Both end well for Medi.
New: the yellow boat in region `vis` (same id).

### 134. The quiet line · `the_quiet_line`
story #55 · ch 3 · vis: bear_cave · giver `yellow_boat` · rep 13, requires `seal_told` · 140 xp / 12
> "We have permission! A line of buoys in front of the Bear Cave: no boat may come closer. Lead us there, so we lay it in the right place, and not over Medi's door."
1. `guide` companions=[yellow_boat], place=bear_cave, speed=6, radius=25: "Lead the yellow boat to the Bear Cave."
2. `stay_near` character=yellow_boat, route=[bear_cave], seconds=25, within=20: "Stay by the yellow boat while they lay the buoys: {seconds} s more." → yellow_boat: "Done. Twelve buoys, and a sign on the shore. Medi will have her quiet."
3. `swim_to` character=medi, radius=10: "Tell Medi." → medi: "No more engines in my cave? ...I'll sleep all day, then. Thank you, {mira}."

New: object `quiet_zone_buoy` (as in 80).

### 135. Medi's pup · `medis_pup`
story #56 · ch 3 · vis: bear_cave · giver `medi` · rep 13, requires `seal_secret` · 140 xp / 12
> "You kept my secret. So I will show you my biggest one. Come in, to the beach at the end of the cave. Quietly!"
1. `cave` cave=bear_cave, find=air: "Swim to the end of the Bear Cave, where the beach is." → (narrator) "On the pebbles in the dark lies a pup: black and woolly, with a white patch on its belly, fast asleep."
2. `swim_to` character=medi, radius=10: "Swim back out to Medi." → medi: "My daughter. Born here, in the dark, as seals were born here long ago. You are the only one who knows, {mira}."

New: object `monk_seal_pup`.

### 136. The old wrecks of Vis · `the_old_wrecks_of_vis`
story #57 · ch 3 · vis: issa, vis_town · giver `vis_divers` · rep 13 · 140 xp / 12
> "Two thousand four hundred years ago, Greek sailors founded a town here: Issa. Their ships sank in storms, with their jars of wine and oil."
> "The storm last week uncovered an old Greek jar in the sand off Issa. Can you find it and bring it up, before the sand covers it again?"
1. `swim_to` place=issa: "Swim to the old Greek town of Issa."
2. `collect` thing=greek_amphora, place=issa, count=1, spread=60: "Find the Greek jar on the sea bed off Issa."
3. `swim_to` character=vis_divers: "Bring it to the divers of Vis." → vis_divers: "Greek! Look at the shape: older than the Roman ones. It will stand in the museum of Vis, for everybody to see."

New: character `vis_divers` (reuse `research_boat`, white); object `greek_amphora`.

### 137. The clay lamp · `the_clay_lamp`
errand · ch 3 · vis: issa · giver `vis_divers` · rep 13, after `the_old_wrecks_of_vis` · 30 xp / 3 · once
> "Where there was one jar, there is more. Divers saw a little clay lamp near the jar's place. Bring it to us?"
1. `collect` thing=clay_lamp, place=issa, count=1, spread=50: "Find the little clay lamp off Issa."
2. `swim_to` character=vis_divers: "Bring it to the divers of Vis." → vis_divers: "An oil lamp! The Greeks lit their houses with these: a wick, and olive oil."

New: object `clay_lamp`.

### 138. Fish for the old ones of Vis · `fish_for_the_vis_old_ones`
pod `vis` #2 · ch 3 · vis: komiza · giver `bonaca` · rep 13, standing 2, after `keep_up_with_bonaca` · 70 xp / 20 · once
> "The old ones of my pod hunt slowly now. Bring them four fish, and they'll tell stories about you all winter."
1. `hunt` count=4, place=komiza: "Catch fish for the old ones of Vis: {caught} of {count}."
2. `swim_to` character=bonaca: "Bring them to Bonaca." → bonaca: "The old ones say you hunt like a dolphin of the far islands. That is the highest praise they know."

New: ground at komiza.

### 139. The falcons of Svetac · `the_falcons_of_svetac`
story #58 · ch 3 · vis: svetac · giver `bonaca` · rep 13 · 130 xp / 10
> "If you want to know where the striped ones are, ask the falcons of Svetac. They nest on its cliffs, and from up there they see the whole sea."
1. `swim_to` place=svetac: "Swim out to the far island of Svetac."
2. `swim_to` character=sokolica: "Ask the falcon Sokolica." → sokolica: "Striped ones? Out in the deep, south-west, a big family, leaping. They're coming closer every day."
   "We falcons have our chicks at the end of summer, when the little birds fly over the sea. Good timing, no?"

New: place `svetac`; character `sokolica` (model `eleonoras_falcon`).

### 140. The Green Cave · `the_green_cave`
errand · ch 3 · vis: ravnik · giver `cave_boat` · rep 13, after `the_blue_cave` · 35 xp / 3 · once
> "The Blue Cave has a little sister: the Green Cave of Ravnik. The light falls in through a hole in its roof, and the water turns green as an emerald."
1. `cave` cave=ravnik_green, find=lobsters: "Swim into the Green Cave of Ravnik, to its end under the hole in the roof." (Departure: a dead end, not a way through: Ravnik at 1:12 is too small for a way through the islet.) → cave_boat: "Green, wasn't it? Two caves, two colours, one sun."

New: cave `ravnik_green`; place `ravnik`.

### 141. Val's family · `vals_family`  ⟡ choice
story #59 · ch 3 · vis: vis_open_sea · giver `val` · rep 13 · 160 xp / 13
> "The falcon said south-west! Come with me, {mira}, please!"
1. `follow` leader=val, route=[brusnik, vis_open_sea], keep_within=35: "Follow Val out into the deep sea."
2. `find` character=val_pod, place=vis_open_sea, spread=200: "Listen for Val's family in the deep sea." → (narrator) "Dozens of striped dolphins, leaping high out of the water. One of them whistles Val's name."
3. NEW `choice` speaker=val, lines=["They want me to come with them now. But I want to stay with you for the summer. What do you think?"]:
   * "Go with your family." → flag `val_goes`; val: "You're right. But I'll come back, with all of them. You'll see!" steps: `guide` companions=[val], to_character=val_pod, speed=8, objective "Swim Val to his family."
   * "Stay for the summer!" → flag `val_stays`; val: "Mama says yes, for one summer! When the winter shoals come, they'll swim north and fetch me. Race you home!" steps: `swim_to` character=val_pod, objective "Swim to Val's family and promise to bring him back."
→ val_pod: "Thank you, grey one. Striped dolphins do not forget."

Consequence: Val stays and plays (151; and he is in Lošinj, by `CharacterData.requires_flags`) until his family fetches him at the great hunt (186), or the striped pod comes back to visit (152) and to help (186). On both paths the striped ones keep their word.
New: character `val_pod` (model `striped_dolphin`, many).

### 142. The devil ray · `the_devil_ray`
errand · ch 3 · vis: vis_open_sea · giver `vis_divers` · rep 13 · 40 xp / 3 · once
> "A devil ray was seen in the open sea: a giant ray with wings as wide as a boat! It's very rare, and protected."
> "Find it, and stay near it so we can photograph it. Gently: it's shy."
1. `find` character=devil_ray, place=vis_open_sea, spread=180: "Find the devil ray in the open sea."
2. `stay_near` character=devil_ray, seconds=15, within=25: "Swim beside the devil ray: {seconds} s more." → vis_divers: "Wonderful photos! It eats only tiny plankton, and flies through the water like a bird."

New: character `devil_ray` (model `devil_ray`).

### 143. Jugo · `jugo`  ⟡ choice
story #60 · ch 3 · vis: komiza, stiniva · giver `bonaca` · rep 14 · weather jugo · 180 xp / 13
> "A storm! The jugo came faster than anyone thought. Two calls at once: a fisherman of Komiža fell from his falkuša, and the kayaks by Stiniva turned over."
> "My pod will hold whoever you don't reach first. Nobody sinks, {mira}: they all have their jackets. But who do you swim to first?"
1. NEW `choice` speaker=bonaca, lines=["Who do you help first?"]:
   * "The fisherman!" → flag `storm_fisher_first`; bonaca: "Go! My pod holds the kayakers." steps: NEW `rescue` who=adult, place=komiza, spread=60, to_character=komiza_falkusa, objective "Bring the fisherman back to his falkuša."; then NEW `rescue` who=adult, place=stiniva, spread=50, to_place=stiniva, count=2, objective "Now the kayakers: bring them to the beach of Stiniva."
   * "The kayakers!" → flag `storm_kayak_first`; bonaca: "Go! My pod holds the fisherman." steps: NEW `rescue` who=adult, place=stiniva, spread=50, to_place=stiniva, count=2, objective "Bring the kayakers to the beach of Stiniva, one by one."; then NEW `rescue` who=adult, place=komiza, spread=60, to_character=komiza_falkusa, objective "Now the fisherman: bring him back to his falkuša."
2. `swim_to` character=bonaca: "Swim back to Bonaca." → bonaca: "Everybody is out of the water, wet and cold and safe. The whole island saw a dolphin in the storm, {mira}."

Consequence: whoever Mira reached first comes back with an invitation (144, or 145).
New: characters `kayak_group` (model `sea_kayak`); `castaway_adult`.

### 144. The falkuša regatta · `the_falkusa_regatta`
errand · ch 3 · vis: komiza, brusnik · giver `komiza_falkusa` · rep 14, after `jugo`, requires `storm_fisher_first` · 40 xp / 3 · once
> "You came to me first in the storm. Now come to our feast: the old boats race out to Brusnik and back, as our great-grandfathers did, to Palagruža."
1. `follow` leader=komiza_falkusa, route=[komiza, brusnik, komiza], keep_within=30: "Race beside the falkuša to Brusnik and back." → komiza_falkusa: "First! Our great-grandfathers would have sung all the way home. So we will too."
2. NEW `leap` character=komiza_falkusa, count=2: "Leap for the winners!" → komiza_falkusa: "The whole harbour saw that. Now the dolphin has won the regatta too."

### 145. The kayak children · `the_kayak_children`
errand · ch 3 · vis: stiniva → komiza · giver `kayak_group` · rep 14, after `jugo`, requires `storm_kayak_first` · 40 xp / 3 · once
> "You came to us first in the storm. Today we paddle with the kayak school, all children. Will you swim with us to Komiža? They'll never forget it."
1. `guide` companions=[kayak_group], place=komiza, speed=4: "Lead the kayak school from Stiniva to Komiža." → kayak_group: "Every one of them waved at you. Every single one."

### 146. After the storm · `after_the_storm`
story #61 · ch 3 · vis: komiza · giver `komiza_falkusa` · rep 14 · 130 xp / 10
> "The jugo blew everything into the sea: nets, floats, buckets, a whole crate of oranges! Help us bring it back."
1. `collect` thing=litter, place=komiza, count=5, spread=70: "Pick up what the storm blew into the sea: {picked} of {count}."
2. `swim_to` character=komiza_falkusa: "Bring it to the fishermen." → komiza_falkusa: "Clean water again. The jugo takes, and friends give back."

### 147. The tour boat · `the_tour_boat`
story #62 · ch 3 · vis: bear_cave → bisevo_blue · giver `cave_boat` · rep 14 · 140 xp / 12
> "A new tour boat came, with people who don't know these waters. They want to see the Bear Cave up close, engines and all."
> "Lead them to the Blue Cave instead. It's prettier anyway, and Medi stays in peace."
1. `swim_to` place=bear_cave: "Swim to the Bear Cave before the tour boat."
2. `guide` companions=[tour_boat], place=bisevo_blue, speed=6: "Lead the tour boat to the Blue Cave." → cave_boat: "They're in the Blue Cave, cheering. Nobody went near the Bear Cave. Medi owes you one."

New: character `tour_boat` (reuse `ferry_10_dayliner_catamaran`, small).

### 148. The calves of Vis · `the_vis_calves`
pod `vis` #3 · ch 3 · vis: stiniva · giver `bonaca` · rep 14, standing 3, after `fish_for_the_vis_old_ones` · 90 xp / 25 · once
> "Two sharks out by Stiniva, and my calves are playing at the mouth of the cove. Pero is with them."
1. `guard` place=stiniva, sharks=2, between=10: "Guard the calves of Vis: {chased} of {sharks} sharks chased off." → bonaca: "Pero swam to you as soon as the first shark came. He trusts you more than me, I think."

New: character `pero` (pod `vis`).

### 149. Bonaca's test · `bonacas_test`
story #63 · ch 3 · vis: vis_open_sea → komiza · giver `bonaca` · rep 14 · 160 xp / 12
> "In the far islands, the one who leads the hunt is the one the pod follows. Lead our hunt today, {mira}."
1. `herd` fish=sardine, count=18, from=komiza_west, to=komiza_shoal, helper=bonaca: "Lead the hunt: herd the sardines into the bay of Komiža." → bonaca: "The whole pod followed you. They didn't even look at me. I'm not hurt, {mira}: I'm proud."

New: ground sardine at vis_open_sea; place `komiza_west`.

### 150. The sunfish · `the_sunfish`
errand · ch 3 · vis: vis_open_sea · giver `pero` · rep 14, after `the_vis_calves` · 30 xp / 3 · once
> "There's a giant round fish lying on the surface out there! Flat, like a plate, with a fin on top. Is it sick? Come and see!"
1. `find` character=sunfish, place=vis_open_sea, spread=160: "Find the strange round fish." → sunfish: "Sick? I'm warming up in the sun. I dive deep to eat jellyfish, and the deep is cold."
2. `swim_to` character=pero: "Tell Pero." → pero: "A sunfish! The heaviest fish with bones in the whole sea, Mama says. And it eats jellyfish, like turtles!"

New: character `sunfish` (model `ocean_sunfish`).

### 151. Tag with Val · `tag_with_val`
errand · ch 3 · vis: komiza · giver `val` · rep 14, after `vals_family`, requires `val_stays` · 15 xp / 2 · again after 150 s
> "Tag! Striped dolphins are the fastest tag players in the sea. You're it!"
1. `tag` rivals=[val, pero], place=komiza, seconds=70: "Play tag with Val and Pero." → val: "You almost caught me! Almost."

### 152. The striped ones visit · `the_striped_ones_visit`
errand · ch 3 · vis: brusnik · giver `bonaca` · rep 14, after `vals_family`, requires `val_goes` · 40 xp / 3 · once
> "The striped ones are back, by Brusnik, and they ask for you. Val is with them, and very proud."
1. `swim_to` character=val_pod: "Swim to the striped dolphins by Brusnik." → val: "{mira}! Watch, I can leap higher than anyone now!"
2. NEW `leap` character=val, count=3: "Leap with Val's family!" → val_pod: "A grey one who leaps like a striped one. Come and leap with us whenever you like."

### 153. Medi's beach · `medis_beach`
errand · ch 3 · vis: bear_cave · giver `medi` · rep 14, after `medis_pup`, requires `seal_secret` · 25 xp / 2 · again after 300 s
> "My pup is growing, and I must stay with her. Would you bring me a fish? Just one. And don't tell!"
1. `hunt` count=1, place=bear_cave: "Catch a fish near Biševo for Medi."
2. `swim_to` character=medi, radius=10: "Bring it to Medi. Slowly!" → medi: "She swam today, for the first time! Badly. Like you, at first, I bet."

### 154. The buoy line holds · `the_buoy_line_holds`
errand · ch 3 · vis: bear_cave · giver `yellow_boat` · rep 14, after `the_quiet_line`, requires `seal_told` · 25 xp / 2 · again after 300 s
> "After every storm we check the buoys in front of the Bear Cave. Swim along the line and see that they are all there?"
1. `collect` thing=quiet_zone_buoy, take=false, place=bear_cave, count=4, spread=40: "Check the buoys in front of the Bear Cave: {picked} of {count}."
2. `swim_to` character=yellow_boat: "Tell the yellow boat." → yellow_boat: "All there. And our microphone hears Medi snoring. That's the best sound in the sea."

### 155. The far rock · `the_far_rock`
story #64 · ch 3 · vis: palagruza · giver `komiza_falkusa` · rep 14 · 160 xp / 12
> "Far out in the middle of the Adriatic is a rock with a lighthouse: Palagruža. From there you can see Italy on a clear day."
> "The lighthouse keepers need a part we're bringing them. Swim ahead of us and keep watch for the big ships?"
1. `guide` companions=[komiza_falkusa], place=palagruza, speed=6, radius=30: "Lead the falkuša to Palagruža." → komiza_falkusa: "The lighthouse! It's the farthest light of our sea. Ships from both shores steer by it."
2. NEW `leap` character=komiza_falkusa, count=1: "Leap for the lighthouse keepers!" → (narrator) "On the rock, two small people wave with both arms."

New: place `palagruza`; landmark `palagruza_lighthouse` (reuse `lighthouse_5`, larger).

### 156. The fin whale · `the_fin_whale`
errand · ch 3 · vis: vis_open_sea · giver `yellow_boat` · rep 14 · 40 xp / 3 · once
> "Our microphone heard a very deep sound. A whale! A fin whale, the second-biggest animal on Earth. They come into the Adriatic only now and then."
> "Find it and stay near it while we photograph its back. Not too close: it's as long as a ferry!"
1. `find` character=fin_whale, place=vis_open_sea, spread=220, found_within=30: "Find the fin whale in the open sea." → (narrator) "A back as long as a street rises out of the water, and a blow as tall as a tree."
2. `stay_near` character=fin_whale, seconds=20, within=40: "Swim with the whale: {seconds} s more." → yellow_boat: "We have it! Twenty metres long. You looked like a little fish beside it, {mira}."

New: character `fin_whale` (model `fin_whale`).

### 157. Tag with Pero · `tag_with_pero`
pod `vis` errand · ch 3 · vis: stiniva · giver `pero` · rep 14, standing 2, after `the_vis_calves` · 15 xp / 6 · again after 150 s
> "Tag in the cove! The cliffs bounce your clicks back, so you always know where everyone is. You're it!"
1. `tag` rivals=[pero, vis_calf], place=stiniva, seconds=70: "Play tag with Pero and his little cousin in Stiniva." → pero: "Ha! In our cove I always win. Well. Almost always."

### 158. Fish for Pero · `fish_for_pero`
pod `vis` errand · ch 3 · vis: komiza · giver `pero` · rep 14, standing 2, after `the_vis_calves` · 15 xp / 6 · again after 200 s
> "I'm always hungry since I started following you everywhere. Two fish?"
1. `hunt` count=2, place=komiza: "Catch fish for Pero: {caught} of {count}."
2. `swim_to` character=pero: "Bring them to Pero." → pero: "Mmm! One day I'll catch fish for you."

### 159. Pero follows the ships · `pero_follows_the_ships`
story #65 · ch 3 · vis → dubrovnik: pomena · giver `bonaca` · rep 14 · opens `dubrovnik` · 160 xp / 12
> "Pero swam after the great white ships, the ones as tall as towns. They sail south-east, to Dubrovnik. He wants to see where they go."
> "He'll be on Mljet by now, if he rests. Find him, {mira}. He listens to you."
1. `swim_to` place=pomena, radius=40: "Swim south-east to Mljet."
2. `find` character=pero, place=pomena, spread=150: "Find Pero near Pomena." → pero: "{mira}! The ships went on without me. They're so fast! But look at this island: it's all forest, right down to the sea!"

New: region `dubrovnik`; place `pomena`.

### 160. The lakes of Mljet · `the_lakes_of_mljet`
story #66 · ch 3 · dubrovnik: soline, veliko_jezero, st_mary_islet · giver `pero` · rep 14 · 140 xp / 12
> "The rangers say there are lakes inside the island, and they're full of sea water! And there's an island in the lake, and a church on the island! Let's go!"
1. `swim_to` place=soline: "Swim into the narrow channel of Soline."
2. `swim_to` place=st_mary_islet: "Swim across the great lake to the islet of St Mary." → (narrator) "An islet in a lake on an island in the sea. On it, an old monastery, eight hundred years old, mirrored in the still water."
3. `swim_to` character=mljet_rangers: "Swim back out to the rangers of Mljet." → mljet_rangers: "The lakes are the sea, come in through the channel. Two dolphins in the lake! We'll talk about it for years."

New: places `soline`, `veliko_jezero`, `st_mary_islet`; landmark `mljet_st_mary_monastery`; character `mljet_rangers` (reuse `ranger_boat`).

### 161. The cave of Odysseus · `odysseus_cave`
story #67 · ch 3 · dubrovnik: odysseus_cave · giver `mljet_rangers` · rep 14 · 150 xp / 12
> "There is an old story: the sailor Odysseus was shipwrecked on Mljet, and stayed here seven years. His cave is on the south side, with a hole in its roof."
> "You can only swim in from the sea. Go and see!"
1. `cave` cave=odysseus, find=air: "Swim into the cave of Odysseus." (Departure: a dead end with air under the hole in its roof, not a way through: on the coast of Mljet at 1:12 a way through the cape would open in a corner, where the bot swims past the mouth.) → (narrator) "Light falls in from the hole in the roof, onto a pool of blue. Pero whispers, as if someone might still live here."
2. `swim_to` character=mljet_rangers: "Tell the rangers." → mljet_rangers: "Whether Odysseus was ever here, nobody knows. But it's a good story, and a good cave."

New: cave `odysseus`; place `odysseus_cave`.

### 162. Litter of Pomena · `litter_of_pomena`
errand · ch 3 · dubrovnik: pomena · giver `mljet_rangers` · rep 14, after `the_lakes_of_mljet` · 25 xp / 2 · again after 300 s
> "Summer boats, summer litter. Will you help us keep the national park clean?"
1. `collect` thing=litter, place=pomena, count=5, spread=60: "Pick up the litter by Pomena: {picked} of {count}."
2. `swim_to` character=mljet_rangers: "Bring it to the rangers." → mljet_rangers: "Thank you, park ranger {mira}!"

### 163. The oysters of Ston · `the_oysters_of_ston`
story #68 · ch 3 · dubrovnik: mali_ston_bay · giver `ston_farmer` · rep 14 · 140 xp / 12
> "In the channel of Ston we have grown oysters for hundreds of years, where the fresh water and the sea mix."
> "A young loggerhead got in between our lines and can't find the way out. Find her, and lead her out to sea?"
1. `find` character=ston_turtle, place=mali_ston_bay, spread=100: "Find the young turtle among the oyster lines." → ston_turtle: "So many ropes, and they all look the same!"
2. `guide` companions=[ston_turtle], place=dubrovnik_open_sea, speed=4, stay=true: "Lead the turtle out to the open sea." → ston_farmer: "Out she goes. Above the bay there is a stone wall five kilometres long. It was built to guard the salt pans of Ston, long ago."

New: places `mali_ston_bay`, `dubrovnik_open_sea`; characters `ston_farmer` (boat `mussel_boat`), `ston_turtle` (reuse `kora_turtle`, 0.6 m); object `mussel_farm` (oyster lines).

### 164. Floats of Ston · `floats_of_ston`
errand · ch 3 · dubrovnik: mali_ston_bay · giver `ston_farmer` · rep 14, after `the_oysters_of_ston` · 20 xp / 2 · again after 300 s
> "The wind took some of our floats again. Bring them back?"
1. `collect` thing=float, place=mali_ston_bay, count=4, spread=200: "Find the loose floats: {picked} of {count}."
2. `swim_to` character=ston_farmer: "Bring them to the oyster farmer." → ston_farmer: "All four! You know the way of floats better than the wind does."

### 165. The carrack · `the_carrack`
story #69 · ch 3 · dubrovnik: dubrovnik_old_harbour, lokrum · giver `carrack` · rep 14 · 140 xp / 12
> "Ahoy! This is a copy of the old ships of Dubrovnik: carracks. Five hundred years ago they sailed the whole Mediterranean."
> "We sail round Lokrum today. Swim at our bow, and the passengers will think the old days are back!"
1. `stay_near` character=carrack, route=[dubrovnik_old_harbour, lokrum, dubrovnik_old_harbour], seconds=20, within=16: "Sail round Lokrum with the carrack: {seconds} s more."
2. NEW `bow_ride` boat=carrack, seconds=15: "Ride at the bow of the carrack on its way home: {seconds} s more." → carrack: "In the old days, sailors said a dolphin at the bow meant a safe voyage. Today it was true." (Departure: the carrack waits moored in the old harbour, so that Mira can stop beside it to talk; it casts off for the sail round Lokrum, and the bow ride is on its way home.)

New: places `dubrovnik_old_harbour`, `lokrum`; character `carrack` (model `carrack`); landmark `dubrovnik_walls`.

### 166. The swimmer of Lopud · `the_swimmer_of_lopud`
errand · ch 3 · dubrovnik: lopud · giver `kayak_group` · rep 14 · 40 xp / 3 · once
> "A boy swam out from the sandy beach of Lopud, much too far. He's tired, and his mum is calling him from the beach!"
1. NEW `rescue` who=child, place=lopud, spread=60, to_place=lopud: "Bring the boy back to the beach of Lopud." → kayak_group: "He's on the sand, wrapped in a towel, waving at you. His mum too!"

New: place `lopud`.

### 167. Kayaks under the walls · `the_kayaks_under_the_walls`
story #70 · ch 3 · dubrovnik: lovrijenac, dubrovnik_old_harbour · giver `kayak_group` · rep 14 · 140 xp / 12
> "We paddle round the walls of Dubrovnik today. A paddle slipped out of a girl's hands under the fortress of Lovrijenac, and the current takes it away."
> "Bring it back? Then swim with us under the walls!"
1. `collect` thing=kayak_paddle, place=lovrijenac, count=1, spread=60: "Find the lost paddle under Lovrijenac."
2. `guide` companions=[kayak_group], place=dubrovnik_old_harbour, speed=4: "Bring the paddle, and swim with the kayaks to the old harbour." → kayak_group: "The walls go all the way round the old town, two kilometres of them. And today, a dolphin swam all the way round with us!"

New: place `lovrijenac`; landmark `lovrijenac_fortress`; object `kayak_paddle`.

### 168. Pero in the harbour · `pero_in_the_harbour`
story #71 · ch 3 · dubrovnik: gruz → lokrum · giver `harbour_pilot` · rep 14 · 160 xp / 12
> "A young dolphin is swimming between the cruise ships in the port of Gruž! Their propellers are huge. He must get out of there."
> "We'll warn the ships. You bring him out!"
1. `find` character=pero, place=gruz, spread=100: "Find Pero among the big ships in Gruž." → pero: "They're like floating towns! But they're so loud I can't hear anything."
2. `guide` companions=[pero], place=lokrum, speed=6: "Lead Pero out of the port to Lokrum. Watch out for the ships!" → harbour_pilot: "Out, and not a scratch! Don't let him do that again, dolphin."

New: place `gruz`; characters `harbour_pilot` (model `pilot_boat`), `cruise_ship` (model `cruise_ship`, under way on a route).

### 169. Lokrum · `lokrum`
story #72 · ch 3 · dubrovnik: lokrum · giver `pero` · rep 14 · 120 xp / 10
> "I'm tired, {mira}. Can we rest a little? On that green island, I heard birds screaming. Strange birds."
1. `guide` companions=[pero], gather_at=dubrovnik_old_harbour, place=lokrum, speed=6, stay: "Swim with Pero from the old harbour to the quiet side of Lokrum." (Departure: a guide, not `swim_to`, so that Pero comes along; he waits by the old harbour, where the mission before leaves him.)
2. `stay_near` character=pero, route=[lokrum], seconds=25, within=15: "Rest with Pero: {seconds} s more." → (narrator) "On the shore, a peacock spreads its tail of a hundred eyes and screams." → pero: "Peacocks! On an island! Who brought them here?" → (narrator) "People brought them, more than a hundred and fifty years ago. They liked it, and stayed."

### 170. The moray of the walls · `the_moray_of_the_walls`
errand · ch 3 · dubrovnik: lovrijenac, dubrovnik_old_harbour · giver `murina` · rep 14 · 40 xp / 3 · once
> "A dolphin from the north? Do you know Jegi, the old conger of Lošinj? We were young together, in the same wreck, long ago."
> "The gull of the old harbour flies north. Ask her to tell Jegi: Murina of Dubrovnik still has all her teeth."
1. `swim_to` character=gull: "Ask the gull of the old harbour to carry Murina's message north." → gull: "To Lošinj? I'll be there before you, dolphin. Teeth, yes. Jegi will laugh."

(Short on purpose: Mira does not swim back to Lošinj for a message; the gull carries it.)

New: character `murina` (model `moray_eel`), in a crevice by Lovrijenac (reuse `eel_crevice_2`).

### 171. The big ship · `the_big_ship`
story #73 · ch 3 · dubrovnik: lopud · giver `harbour_pilot` · rep 14 · 150 xp / 12
> "A big ship wants to drop its anchor by Lopud. But the bottom there is seagrass, and an anchor tears it up. Seagrass grows only a finger's width in a year."
> "Show us where the sand is, and we'll tell the ship to anchor there."
1. `guide` companions=[harbour_pilot], place=lopud_sand, speed=6: "Lead the pilot boat to the sand off Lopud." → harbour_pilot: "Sand, and not a blade of grass. The ship will anchor here. The meadow stays whole."
2. `swim_to` place=lopud: "Swim over the meadow by Lopud." → (narrator) "The seagrass sways untouched; a shoal of salema grazes in it."

New: place `lopud_sand`.

### 172. The dentex of Brusnik · `the_dentex_of_brusnik`
pod `vis` #4 · ch 3 · vis: brusnik · giver `bonaca` · rep 14, standing 3, after `the_vis_calves` · 90 xp / 25 · once
> "The dentex is the hardest fish to catch in the far islands: fast, clever, with big teeth. Only a hunter catches one. Will you try, by Brusnik?"
1. `hunt` fish=dentex, count=2, place=brusnik: "Catch dentex by Brusnik: {caught} of {count}."
2. `swim_to` character=bonaca: "Bring them to Bonaca." → bonaca: "Two! The old ones will need a new story now."

New: fish `dentex` (model `dentex`); ground dentex at brusnik.

### 173. The carrack's compass · `the_carracks_compass`
errand · ch 3 · dubrovnik: dubrovnik_old_harbour · giver `carrack` · rep 14, after `the_carrack` · 30 xp / 3 · once
> "Our old brass compass fell overboard in the harbour! A ship without a compass is a ship that gets lost."
1. `collect` thing=brass_compass, place=dubrovnik_old_harbour, count=1, spread=50: "Find the brass compass in the old harbour."
2. `swim_to` character=carrack: "Bring it back to the carrack." → carrack: "Its needle points north again. Towards your home, dolphin."

New: object `brass_compass`.

### 174. The walls of Dubrovnik · `the_walls_of_dubrovnik`
story #74 · ch 3 · dubrovnik: lokrum, cavtat, lopud → dubrovnik_old_harbour · giver `bonaca` · rep 14 · 200 xp / 13
> "My pod came to fetch Pero. And the dolphins of Dubrovnik want to meet the one who brought him out of the port."
> "The people on the walls say they have never seen many dolphins together under them. Call everybody, {mira}, and let's show them!"
1. `gather` places=[lokrum, dubrovnik_sea, cavtat], pods=[vis, vis, vis], group=3, home=dubrovnik_old_harbour: "Whistle everybody together to the old harbour: {called} of {groups} called."
2. NEW `leap` place=dubrovnik_old_harbour, count=3: "Leap under the walls!" → bonaca: "Listen to them cheering, up on the walls. You lead dolphins you met a month ago, and they follow you, {mira}."

New: place `cavtat`.

### 175. Pero leads the hunt · `pero_leads_the_hunt`
pod `vis` #5 · ch 3 · vis: vis_open_sea → stiniva · giver `bonaca` · rep 14, standing 4, after `the_dentex_of_brusnik` · 120 xp / 35 · once
> "Pero wants to lead a hunt, like you. He is young, but you were young too. Hunt beside him."
1. `herd` fish=sardine, count=16, from=stiniva_sea, to=stiniva, helper=pero: "Help Pero herd the sardines to Stiniva." → pero: "I led it! Well, we led it. Well, you mostly led it. But I led it too! Like you did, when you were small?"
   → bonaca: "The pod of the far islands is yours whenever you come, {mira}."

### 176. Nona's call · `nonas_call`
story #75 · ch 3 · dubrovnik → losinj · giver `gull` · rep 14 · 150 xp / 12
> "Nona sent me all the way down here. She says: come home. The sardines are few again, like in the winter of the quarrel, and Vela and Grom have started to argue."
1. `find` character=nona, place=ilovik, spread=40 (2026-12-30: she comes to meet Mira by Ilovik, not at her place off Veli Lošinj: the estimate was 1050 s): "Swim home to Nona." → nona: "You have grown, {mira}. The gulls say the whole south knows your whistle now."
   "I am old. The sardines are few, and the old wound opens. The pods will listen to you sooner than to me."

The gull of Susak flies to Dubrovnik for this (same id in `dubrovnik`, `CharacterData.after = pero_in_the_harbour`).

### 177. The calves follow · `the_calves_follow`
story #76 · ch 3 · losinj: rovenska · giver `nona` · rep 14 · 130 xp / 10
> "The calves copy everything you do. Pipo leaps like you, Lina turns like you. Teach them properly, before you are busy with the old ones."
1. `guide` companions=[pipo, lina, dino], place=ilovik_meadow, speed=7: "Lead the calves to Kora's meadow by Ilovik."
2. NEW `leap` place=ilovik_meadow, count=3: "Show the calves how to leap!" → pipo: "Again! Like that! Mama, look, I'm a big dolphin!"
3. `hunt` count=2, place=ilovik_meadow: "Show them how to catch a fish: {caught} of {count}." → nona: "That is how it goes, {mira}: Luna taught you, you teach them, and one day they teach theirs."

### 178. Pipo grows up · `pipo_grows_up`
errand · ch 3 · losinj: veli_losinj_out · giver `pipo` · rep 14, after `the_calves_follow` · 15 xp / 2 · again after 150 s
> "I'm not a calf anymore! Well, a bit. Tag, and this time I'm the one who catches you!"
1. `tag` rivals=[pipo, lina, dino], place=veli_losinj_out, seconds=75: "Play tag with Pipo, Lina and Dino." → pipo: "I almost had you! Next summer I'll be faster than you, {mira}."

### 179. Jadra comes south · `jadra_visits`
errand · ch 3 · losinj: unije · giver `nona` · rep 14, after `jadras_story` · 60 xp / 5 · once
> "Jadra kept her word: she came south, after all these summers! But she's old, and tired from the swim. She is resting by Ilovik."
> "Bring her to me, slowly."
1. `find` character=jadra, place=ilovik_meadow, spread=120: "Find Jadra near Ilovik." → jadra: "{mira}! I told you I'd come. My old fins are slower than my promises."
2. `guide` companions=[jadra], to_character=nona, speed=4: "Lead Jadra to Nona." → nona: "Jadra." → jadra: "Nona." → (narrator) "The two old dolphins swim side by side, whistling softly, for a long time."

New: Jadra in region `losinj` (`CharacterData.after = jadras_story`).

### 180. The winter sardines · `the_winter_sardines`
story #77 · ch 3 · losinj: susak, srakane, open_sea · giver `kora` (2026-12-30: from her meadow, 1 km nearer to Susak than Nona, and the gull dives 270 m before the Srakane: the estimate was 1096 s) · rep 14 · 150 xp / 12
> "Before the pods can share the sardines, somebody must find them. Ask the gulls: they see the shoals from above."
1. `swim_to` character=gull: "Ask the gull of Susak."
2. `follow` leader=gull, route=[susak, fish_12], keep_within=45: "Follow the gull to where it dives." → gull: "There, by the Srakane, the gulls dive: a shoal, but small. Enough for one pod, not for three." "Nona says: then the sardines must be shared, or the old quarrel comes back. Vela and Grom are both asking for you."

### 181. The elders' quarrel · `the_elders_quarrel`  ⟡ choice
story #78 · ch 3 · losinj: cikat, krivica · giver `nona` · rep 14 · 170 xp / 13
> "Once, the pods let you choose where they hunt. Now Vela and Grom ask your advice on the old quarrel itself, {mira}. No dolphin so young was ever asked that."
> "Listen to both, then tell them what you think."
1. `find` character=vela, place=cikat, spread=60: "Vela has come south to talk: find her by Čikat." → vela: "The far pod hunts the sardines before they reach the channel. It is the winter of the net all over again."
2. `find` character=grom, place=krivica, spread=60: "Grom has come too: find him by Krivica." → grom: "The cliff pod wants the shoals to come to them. We hunt where the fish are. Is that wrong?"
3. NEW `choice` speaker=grom, lines=["What do you tell us, {mira}?"]:
   * "Share by days: one day each." → flag `elders_days`; pod_points {cliff: 5, far: 5}; nona: "Taking turns. Calves do that with toys. Maybe old dolphins can too."
   * "Share by places: each its own sea." → flag `elders_places`; pod_points {cliff: 5, far: 5}; nona: "The channel to the cliff pod, the open sea to the far pod, and the bays for everybody. Clear and fair."
4. `swim_to` character=grom: "Tell Grom, and let him take it to Vela." → vela: "From any other young one, I would not have taken it. From you, {mira}, I take it." → grom: "Agreed. Mali would have agreed too."

### 182. Shared by days · `shared_by_days`
story #79 · ch 3 · losinj: outer_coast → octopus_rocks → cikat · giver `grom` · rep 14, requires `elders_days` · 180 xp / 13
> "Today is the far pod's day. Help us herd the shoal along the outer coast. And tomorrow, you'll help Vela the same way. That's fair, no?"
1. `herd` fish=sardine, count=14, from=outer_coast, to=octopus_rocks, helper=grom: "The far pod's day: herd the sardines along the outer coast to the octopus rocks."
2. `herd` fish=sardine, count=14, from=octopus_rocks, to=cikat, helper=vela: "The cliff pod's day: herd the sardines on, into the bay of Čikat." (Departure: the two days' hunts are on the outer coast of Lošinj, near each other: from the open sea to the Srakane and from the east to Osor, a shoal herded at about a metre a second takes a quarter of an hour.) → vela: "One day each, and both pods fed. The young ones of both pods already ask whose day it is, to visit."

### 183. Shared by places · `shared_by_places`
story #80 · ch 3 · losinj: unije · giver `vela` · rep 14, requires `elders_places` · 180 xp / 13
> "Each pod in its own sea, and the bays for all. But the sharks don't know our borders. At Unije, where the seas meet, they come for the calves of both pods."
> "Guard them with Grom and me, side by side."
1. `swim_to` place=unije: "Swim out to Unije, where the two seas meet: Vela and Grom are on their way." (2026-12-26: at Unije, as Vela says, not off the outer coast, 4 km from her by water: the estimate was 1047 s.)
2. `guard` place=unije, sharks=2, between=10 (2026-12-30: two, not three: the estimate was 960 s): "Guard the calves of both pods with Vela and Grom: {chased} of {sharks} sharks chased off." → grom: "The cliff pod and the far pod, ramming sharks side by side. Each in our own sea, and together when it counts."

### 184. The cliff pod's gift · `the_cliff_pods_gift`
pod `cliff` #7 · ch 3 · losinj: cikat, outer_coast · giver `vela` · rep 14, standing 4, after `the_elders_quarrel` · 120 xp / 35 · once
> "The cliff pod has an old song that only its own know. The old ones decided: you should know it too, {mira}."
> "Follow me along the cliffs, and listen."
1. NEW `find` character=vela, place=cikat, spread=40: "Meet Vela by Čikat."
2. `follow` leader=vela, route=[cikat, outer_coast], keep_within=25 (2026-12-30: not back to Čikat: the estimate was 919 s): "Follow Vela along the cliffs of the outer coast, and learn the song of the cliff pod." → vela: "Now you are of the cliff pod too. You are the first dolphin of two pods since the quarrel."

### 185. Grom's gift · `groms_gift`
pod `far` #7 · ch 3 · losinj: srakane · giver `grom` · rep 14, standing 4, after `the_elders_quarrel` · 120 xp / 35 · once
> "Mali had a game: bubble rings round the rock. Nobody has played it since. I want the calves to play it again. Show them, with me."
1. `guide` companions=[kisa, pipo], gather_at=susak_north, place=srakane, speed=6: "Lead Kiša and Pipo from off Susak to Mali's rock." (New place `susak_north`, in the open water between Susak and the Srakane: in the bay of Susak the calves are trapped.)
2. NEW `leap` place=srakane, count=2: "Play Mali's game with Grom and the calves!" → grom: "Round and round. ...Thank you. Now Mali's game is played again, by the calves of two pods."

### 186. Heart of the pod · `heart_of_the_pod`
story #81 · ch 3 · losinj: cikat, octopus_rocks, krivica, south_cape → outer_coast → octopus_rocks · giver `nona` · rep 15 · 300 xp / 17
> "The great winter shoal has come at last, off the Srakane. Too big for any pod, too fast for any two."
> "Call them all: the cliff pod, the far pod, our own, and the friends you made in the south, who came north to see you. Then lead the hunt. This one is yours, {mira}."
1. `gather` places=[cikat, octopus_rocks, krivica, south_cape], pods=[cliff, far, island, kornati], group=3, home=outer_coast: "Whistle all the pods together off the outer coast: {called} of {groups} called." (2026-12-26: the octopus rocks instead of the harbour of Mali Lošinj, deep in its bay: 906 s estimated before.)
2. `herd` fish=sardine, count=24, from=outer_coast, to=octopus_rocks, helper=grom: "Lead the great hunt: herd the winter shoal to the octopus rocks." → nona: "Four pods, one hunt, behind one young dolphin."
   "The summer I grew tired, I said the young ones would follow your whistle. Today the whole pod did, and the old ones too. You are the heart of the pod now, {mira}."

The striped dolphins swim in the herd on both paths: with `val_goes` they come back to help, as Val promised; with `val_stays` they come to fetch Val, as his mother promised, and he swims beside Mira until they leave together. Neither changes the steps.

### 187. The summer route · `the_summer_route`  ⟡ choice
story #82 · ch 3 · losinj: veli_losinj · giver `nona` · rep 15 · 150 xp / 10
> "You lead now. The first thing a leader decides: where does the pod spend the summer?"
> "Here at home, in our bays, with the calves and the turtles? Or the summer route south, to your friends in the Kornati and the far islands? Both are good. Choose."
1. NEW `choice` speaker=nona, lines=["Where does the pod spend the summer?"]:
   * "Here, at home!" → flag `summer_home`; nona: "Home it is. There is always enough to do here, for one who looks."
   * "South, to our friends!" → flag `summer_south`; nona: "South! I haven't swum that far since I was young. Lead the way."
2. `swim_to` character=luna: "Tell your mother." → luna: "I taught you your first stroke, and now you lead the pod. Whatever you chose, {mira}, it is right."

Consequence: the summers after the game: 189–194 at home, or 195–200 in the south.

### 188. The peace of the pods · `the_peace_of_the_pods`
pod `all` #3 · ch 3 · losinj: krivica, south_cape, veli_losinj_out → ilovik_meadow · giver `kora` · rep 15, standing 4, after `heart_of_the_pod` · 150 xp / 35 · once
> "Young one, the calves of the three pods have never heard the whole story. Of the winter, of the net, of Mali, and of what you did."
> "Bring me a calf or two of each pod, to my meadow. An old turtle tells stories well. I may even tell them how I once beat your grandmother in a race."
1. `gather` places=[krivica, south_cape, veli_losinj_out], pods=[cliff, far, island], group=2, home=ilovik_meadow: "Bring the calves of the three pods to Kora's meadow: {called} of {groups}." → kora: "...and so the three pods became friends again, because one young dolphin swam to all of them. Now you know. Never forget it, little ones."

## The summers after: at home

Errands for after the game (reputation 15), open with `summer_home`.

### 189. The bay patrol · `the_bay_patrol`
errand · ch 3 · losinj: veli_losinj_out · giver `brko` · rep 15, after `the_summer_route`, requires `summer_home` · 35 xp / 3 · again after 400 s
> "A leader still chases sharks. Two of them out by the harbour mouth: you and me, like the old days."
1. `guard` place=veli_losinj_out, sharks=2, between=10: "Guard the harbour with Brko: {chased} of {sharks} sharks chased off." → brko: "You ram harder than I do now. Don't tell anyone I said that."

### 190. The newborn · `the_newborn`
errand · ch 3 · losinj: rovenska → veli_losinj · giver `mara` · rep 15, after `the_summer_route`, requires `summer_home` · 40 xp / 3 · once
> "Pipo has a little sister! Zvjezdica, born last night. She doesn't know how to swim properly yet."
> "Will you take her to meet Nona? She'll follow you: babies follow the leader."
1. `guide` companions=[newborn], to_character=nona, speed=3: "Lead the newborn calf to Nona. Slowly!" → nona: "Welcome to the sea, little star. One day {mira} will teach you your first stroke, as Luna taught {her}."
2. NEW `leap` character=newborn, count=1: "Leap, so she sees how!" → mara: "She tried to leap! She fell over. But she tried!"

New: character `newborn` (name "Zvjezdica", pod `island`, calf; the dolphin rig, very small).

### 191. Lada comes north · `lada_visits_kora`
errand · ch 3 · losinj: unije → ilovik_meadow · giver `kora` · rep 15, after `the_summer_route`, requires `summer_home` · 40 xp / 3 · once
> "The gulls say Lada swam all the way north, to see me! She is by Unije, and has no idea where my meadow is."
1. `find` character=lada, place=unije, spread=120: "Find Lada near Unije." → lada: "{mira}! I followed the jellyfish north. And the coast. And a ferry, a bit."
2. `guide` companions=[lada], place=ilovik_meadow, speed=4, stay=true: "Lead Lada to Kora's meadow." → kora: "So you are Lada. Come, child, eat. I'll tell you which jellyfish are the sweet ones."

### 192. The great count · `the_great_count`
errand · ch 3 · losinj: veli_losinj_out, east_sea · giver `yellow_boat` · rep 15, after `the_summer_route`, requires `summer_home` · 40 xp / 3 · once
> "Every few years we count the whole pod of Lošinj, fin by fin. With you leading, they all swim together! Swim beside us with the pod."
1. `stay_near` character=yellow_boat, route=[veli_losinj_out, east_sea, ilovik], seconds=30, within=20: "Lead the pod beside the yellow boat: {seconds} s more." → yellow_boat: "Every fin, in one afternoon! The pod of Lošinj is doing well, {mira}. Better than in years."

### 193. The whistle of the heart · `the_whistle_of_the_heart`
errand · ch 3 · losinj: ilovik, south_cape, krivica → veli_losinj · giver `nona` · rep 15, after `the_summer_route`, requires `summer_home` · 40 xp / 3 · again after 600 s
> "The pod is scattered over every bay again, as on the day I grew tired and you whistled them home for me. Do it again. It's your whistle now."
1. `gather` places=[ilovik, south_cape, krivica], group=3, home=veli_losinj: "Whistle the pod home: {called} of {groups} bays." → nona: "They come faster for you than they ever came for me."

### 194. The young hunters · `teaching_the_calves_to_hunt`
errand · ch 3 · losinj: rovenska · giver `luna` · rep 15, after `the_summer_route`, requires `summer_home` · 25 xp / 2 · again after 300 s
> "Lina and Dino want to learn to hunt as you do. Show them the mullets of Rovenska, as I once showed you."
1. `hunt` fish=mullet, count=3, place=rovenska: "Hunt mullets in Rovenska while the calves watch: {caught} of {count}."
2. `swim_to` character=luna: "Swim back to Luna." → luna: "Three mullets, in Rovenska. I told you then you would never go hungry. Now they won't either: Dino caught one by himself."

## The summers after: in the south

Errands for after the game (reputation 15), open with `summer_south`.

### 195. Summer in the Kornati · `summer_in_the_kornati`
errand · ch 3 · losinj → kornati: telascica · giver `nona` · rep 15, after `the_summer_route`, requires `summer_south` · 70 xp / 5 · once
> "Lead us south, {mira}. I want to see the bay you made silver again."
1. `guide` companions=[nona, luna, pipo], place=telascica, speed=5, radius=35: "Lead Nona, Luna and Pipo south to Telašćica." → stina: "Nona of Lošinj, in my bay! Welcome. Your grandchild saved it." → nona: "I know. I hear about it every day."

### 196. The Kornati feast · `the_kornati_feast_again`
errand · ch 3 · kornati: telascica · giver `stina` · rep 15, after `summer_in_the_kornati`, requires `summer_south` · 30 xp / 3 · again after 300 s
> "Two pods in one bay, and the fish are back. Let's hunt for both, {mira}!"
1. `hunt` count=4, place=telascica: "Hunt in Telašćica for both pods: {caught} of {count}."
2. `swim_to` character=stina: "Bring the fish to Stina." → stina: "Zora and Pipo are already best friends. That's how it starts."

New: ground at telascica (the fish are back after `the_way_is_open`).

### 197. The far islands with the calves · `the_far_islands_again`
errand · ch 3 · kornati → vis: komiza · giver `pipo` · rep 15, after `summer_in_the_kornati`, requires `summer_south` · 70 xp / 5 · once
> "You've been to the far islands, with the seal and the striped ones! Take us too! Please, please, please?"
1. `guide` companions=[pipo, lina, dino], place=komiza, speed=6, radius=35: "Lead the calves to Komiža." → bonaca: "The calves of the north! Pero, show them the cove."

### 198. The blue light · `the_blue_cave_with_the_calves`
errand · ch 3 · vis: bisevo_blue · giver `pipo` · rep 15, after `the_far_islands_again`, requires `summer_south` · 40 xp / 3 · again after 400 s
> "Is it true the cave glows blue? Go first and tell us, and then we'll all go!"
1. `cave` cave=bisevo_blue, find=through: "Swim through the Blue Cave first."
2. `swim_to` character=pipo: "Tell the calves." → pipo: "Blue! Bluer than the sky? Then I'm going in. Lina! Dino! Come on!"

### 199. Dubrovnik by night · `dubrovnik_at_night`
errand · ch 3 · dubrovnik: lokrum, dubrovnik_old_harbour · giver `pero` · rep 15, after `the_far_islands_again`, requires `summer_south` · weather night · 35 xp / 3 · again after 400 s
> "At night the walls are lit with lamps, and the sea glows when you swim. Race me round Lokrum, and then leap for the people on the walls!"
1. `follow` leader=pero, route=[dubrovnik_old_harbour, lokrum, dubrovnik_old_harbour], keep_within=30: "Race Pero round Lokrum in the glowing sea."
2. NEW `leap` place=dubrovnik_old_harbour, count=2: "Leap under the lit walls!" → pero: "They clapped! Did you hear them clap?"

### 200. The long way home · `the_long_way_home`
errand · ch 3 · vis → losinj: veli_losinj · giver `nona` · rep 15, after `the_far_islands_again`, requires `summer_south` · 80 xp / 5 · once
> "The summer is ending, {mira}. The days are shorter, and the bura will come soon. Lead us home, all of us, the long way, past every friend."
1. `guide` companions=[nona, luna, pipo, lina, dino], place=veli_losinj, speed=5, radius=35: "Lead the pod home to Lošinj, past the Kornati and Istria." → nona: "One strong beat, and a long glide, all the way home. That is how dolphins swim: I told you so on your very first morning."
   "Every pod from Istria to Dubrovnik knows our whistle now. Next summer, you choose again, {mira}. I'll follow."

## The villages: beyond the plan

Three errands added after the plan of 200 (2026-12-24), numbered after it so that its numbers stay: two in the fishing villages of Banjole and Volme on the bay of Paltana, south of Pula, and one in Grebaštica, south-east of Šibenik. Bepo, Nina and her grandfather are new.

### 201. Bepo's floats · `bepos_floats`
errand · ch 1 · istria: kamenjak · giver `bepo` · rep 5, after `nonas_old_friend` · 25 xp / 7 · again after 300 s
> "Ahoy, little dolphin! I am Bepo, the fisherman of Banjole."
> "A wave tore the floats off my net, and the wind carried them south, towards Cape Kamenjak. Will you bring them back to my boat?"
1. `collect` thing=float, place=kamenjak, count=3, spread=60: "Find the floats of Bepo's net, towards Cape Kamenjak: {picked} of {count}."
2. `swim_to` character=bepo: "Bring them to Bepo." → bepo: "All three! Now my net will float again. In Banjole we say: a dolphin by the boat brings a good day."

### 202. Perla in the bay of Volme · `perla_in_volme`
errand · ch 1 · istria: volme · giver `turtle_hospital` · rep 9, after `perlas_tag` · 35 xp / 8 · again after 300 s
> "A lady from Volme called us: a young turtle with a radio on her shell swims round and round in their little harbour. That's Perla!"
> "Volme is the next bay past Banjole. Find her, and lead her back to us?"
1. `find` character=perla, place=volme, spread=30: "Find Perla in the bay of Volme: listen for her." → perla: "So many boats here, and children swimming! But now I don't know the way out."
2. `guide` companions=[perla], to_character=turtle_hospital, speed=2.5: "Lead Perla back to the turtle hospital. She is tired: go slowly." → turtle_hospital: "The bay of Paltana is the harbour of two villages, Banjole and Volme. Perla wanted to see both!"

### 203. Dolphins in Grebaštica · `dolphins_in_grebastica`
errand · ch 2 · sibenik: grebastica · giver `nina` · rep 12, after `the_sponge_divers` · 30 xp / 3 · again after 300 s
> "Hello, dolphin! I'm Nina. Grandpa and I are fishing here, before our bay. Our village is Grebaštica, at the end of that long bay."
> "Grandpa says that when he was little, dolphins swam right into our bay. Nobody in the village believes him! Will you swim home beside my boat, so that they all see?"
1. `follow` leader=nina, route=[grebastica_mouth, grebastica], keep_within=25: "Swim beside Nina's boat into the bay of Grebaštica."
2. `leap` place=grebastica, count=3: "Leap for the people of Grebaštica: {leaps} of {count}." → nina: "Grandpa is laughing and crying at the same time. Now everybody has to believe him!"
3. `collect` thing=seahorse, take=false, place=grebastica, count=6, spread=120: "Find the seahorses in the seagrass of the bay: {picked} of {count}." → nina: "Six seahorses! Grandpa says they came back when the water of the bay got clean again."

## Korčula: beyond the plan

Eight errands added after the plan (2026-12-26), numbered after it, in a region of their own between Vis and Dubrovnik: `korcula` (Korčula town on its peninsula, Badija and the islets before it, Lumbarda and the beach of Pržina, Vela Luka in its long bay, Proizd, and the channel to Orebić and Viganj on Pelješac). The routes start west of Proizd to Vis and south-east of Lumbarda to Dubrovnik; Vis has its route to Korčula east of Ravnik, Dubrovnik north-west of Pomena. Maestral, Kate and her grandmother, the school boat of Viganj, the stone barge of Vrnik, the divers of Lumbarda, old Ante of Vela Luka and a young loggerhead are new. The towns are made houses (Korčula its own, Lumbarda, Vela Luka and Orebić the Dalmatian stone houses); St Mark's cathedral and Badija's monastery are made models.

### 204. The island between · `the_island_between`
errand · ch 3 · dubrovnik → korcula: korcula_town, peljesac_channel · giver `mljet_rangers` · rep 14, after `pero_follows_the_ships` · opens `korcula` · 60 xp / 4 · once
> "North-west of Mljet lies a long green island: Korčula. Its little town sits on the sea like a stone ship."
> "The fishermen there talk of a big dolphin who whistles alone in the channel behind it, every summer. Will you swim over and see who it is? It is not far."
1. `swim_to` place=korcula_town, radius=40: "Swim north-west to Korčula, the island between." → (narrator) "Korčula: a town of stone on a little peninsula, its streets cut like the bones of a fish..."
2. `find` character=maestral, place=peljesac_channel, spread=80: "Find the dolphin who whistles in the channel of Pelješac." → maestral: "A visitor from the north? I am Maestral. I am named after the wind that blows down this channel every summer afternoon."

New: region `korcula`; character `maestral` (pod `korcula`, which has no home of its own: Jadra's way).

### 205. The little ferry · `the_little_ferry`
errand · ch 3 · korcula: korcula_town, orebic · giver `maestral` · rep 14, after `the_island_between` · 20 xp / 2 · again after 240 s
> "The little ferry crosses from Orebić to Korčula and back, all day long. Its bow wave is the best ride in the channel."
1. `bow_ride` boat=korcula_ferry, seconds=12: "Ride the bow wave of the little ferry: {seconds} s more."
2. `swim_to` character=maestral: "Swim back to Maestral." → maestral: "You glided! The captains of Orebić sailed all the oceans of the world in their day..."

### 206. The windsurfers of Viganj · `the_windsurfers_of_viganj`
errand · ch 3 · korcula: viganj · giver `viganj_boat` · rep 14, after `the_island_between` · 35 xp / 3 · again after 300 s
> "The maestral is blowing hard today! Two of our windsurfers fell off their boards, and the wind carried the boards away."
1. `rescue` who=adult, place=viganj, spread=50, to_character=viganj_boat, count=2: "Bring the windsurfers to the boat of the school: {saved} of {count}." → viganj_boat: "Both of them! They say they will tell this story at every beach in Europe."

### 207. The deer of Badija · `the_deer_of_badija`
errand · ch 3 · korcula: korcula_east_harbour, badija · giver `kate` · rep 14, after `the_island_between` · 30 xp / 3 · again after 300 s
> "Hello, dolphin! I'm Kate. Grandma and I are rowing to Badija, the island with the old monastery."
> "On Badija live deer, real deer, and they are tame! Sometimes they come down to the sea. Swim with us, and leap, so they come and look?"
1. `follow` leader=kate, route=[korcula_east_harbour, badija], keep_within=25: "Swim beside Kate's boat across to Badija."
2. `leap` place=badija, count=3: "Leap off the shore of Badija: {leaps} of {count}." → kate: "Look, look! A deer! Two deer! They came down to the water to see you!"

(The deer are told, not drawn: nothing walks on the land yet.)

### 208. The stones of Vrnik · `the_stones_of_vrnik`
errand · ch 3 · korcula: vrnik · giver `vrnik_barge` · rep 14, after `the_little_ferry` · 30 xp / 3 · again after 300 s
> "On the islet of Vrnik we have cut stone for a thousand years. The town of Korčula is built of it, every wall and every step."
1. `collect` thing=crate, place=vrnik, count=3, spread=55: "Find the stonemasons' boxes around Vrnik: {picked} of {count}."
2. `swim_to` character=vrnik_barge: "Bring them to the stone barge." → vrnik_barge: "All our chisels! My grandfather's are in this one."

### 209. The amphorae of Pržina · `the_amphorae_of_przina`
errand · ch 3 · korcula: przina · giver `korcula_divers` · rep 14, after `the_deer_of_badija` · 35 xp / 3 · again after 400 s
> "Greeks from Vis came to Lumbarda more than two thousand years ago. They grew grapes in the sand, as Lumbarda still does."
1. `collect` thing=greek_amphora, place=przina, count=2, spread=45: "Find the Greek amphorae by the beach of Pržina: {picked} of {count}."
2. `swim_to` character=korcula_divers: "Bring them to the divers of Lumbarda." → korcula_divers: "Wine jars from Greek ships! They called this island Korkyra Melaina: Black Corfu, for its dark pine woods."

New: treasure `korkyra_coin` by Lumbarda (to the divers).

### 210. Round the islets with Maestral · `round_the_islets_with_maestral`
errand · ch 3 · korcula: peljesac_channel, badija, vrnik · giver `maestral` · rep 14, after `the_little_ferry` · 30 xp / 2 · again after 240 s
> "Before the town lie little islands, like a necklace: Badija, Planjak, Vrnik and the rest. I swim round them every morning."
1. `follow` leader=maestral, route=[peljesac_channel, badija, vrnik, korcula_east_harbour], keep_within=30: "Follow Maestral round the islets of Korčula."
2. `hunt` count=2, place=peljesac_channel: "Catch fish in the channel: {caught} of {count}."
3. `swim_to` character=maestral: "Bring one to Maestral." → maestral: "In the old days the people of Korčula danced with swords in the square, the Moreška. You swim like one of their dancers."

### 211. The turtle of Proizd · `the_turtle_of_proizd`
errand · ch 3 · korcula: proizd, osjak · giver `vela_luka_fisher` · rep 14, after `the_island_between` · 35 xp / 3 · again after 300 s
> "Dolphin! I am Ante, I have fished out of Vela Luka for sixty years."
> "A young turtle was swimming round the islet of Proizd this morning, all alone, and the waves out there are big. Find her and bring her into our quiet bay?"
1. `find` character=vela_turtle, place=proizd, spread=60: "Find the young turtle near the islet of Proizd."
2. `guide` companions=[vela_turtle], place=osjak, speed=2.5, radius=30: "Lead the turtle into the bay of Vela Luka, by the islet of Ošjak. Go slowly." → vela_luka_fisher: "Vela Luka means the great harbour, {mira}. Everyone is welcome in it, turtles too."

(Ante waits by Ošjak, not in the narrow head of the bay, some 40 m wide at 1:12.)

# Registry

What the missions 32–200 need that the game does not have yet. "Model" names the file asked for in `~/Downloads/be-a-dolphin/MISSION_PROMPTS.md`, or the model that is reused.

## New characters

| id | Who | Kind, region, home | Model | Missions |
|---|---|---|---|---|
| `vulture_in_water` | a young griffon vulture fallen into the sea | (RescueStep), losinj, cres_cliffs | reuse `griffon_vulture` (floating, wings still) | 40 |
| `jadra` | Jadra, an old bottlenose of the Brijuni, Nona's friend from youth | dolphin (pod of Istria, no standing), istria: brijuni; losinj after `jadras_story` | a pod body (old, light) | 50–52, 54, 58, 179 |
| `turtle_hospital` | the people of the turtle hospital at the old fort of Verudela | boat, istria: verudela | reuse `research_boat` (white) | 53, 57, 59 |
| `perla` | Perla, a young loggerhead let go after treatment, with a radio tag | turtle, istria: istria_open_sea | `young_loggerhead_tagged` | 53, 59 |
| `istria_divers` | the divers of Rovinj | boat, istria: rovinj | reuse `research_boat` (white) | 55 |
| `lim_farmer` | the mussel and oyster farmer of the Lim channel | boat, istria: lim_channel | `mussel_boat` | 56 |
| `stina` | Stina, leader of the Kornati pod; proud, quick to trust once won | dolphin, pod `kornati`, leads, kornati: telascica | a pod body | 69–121 often, 195, 196 |
| `zora` | Zora, Stina's daughter, stubborn and brave | dolphin, pod `kornati`, kornati: telascica | a pod body (young) | 78, 81, 85, 86, 94, 108, 111, 114, 118, 121 |
| `bodo` | Bodo, Zora's little brother, who swims up the river | dolphin, pod `kornati`, calf | a pod body (calf) | 81, 86, 98–100, 120 |
| `kornati_calf` | a calf of the Kornati pod | dolphin, pod `kornati`, calf | a pod body (calf) | 81 |
| `kirnja` | old Kirnja, a dusky grouper of the cliffs, speaks in riddles ("Hrrm") | fish, kornati: telascica_cliffs | `dusky_grouper` | 72, 74, 102, 103 |
| `ranger_boat` | the green boat of the park rangers of the Kornati | boat, kornati: telascica | `ranger_boat` | 73, 74, 80, 88, 104, 107, 112, 113 |
| `vranka` | Vranka, a Mediterranean shag with chicks | bird, kornati: piskera | `mediterranean_shag` | 75, 76, 90, 91, 94, 106 |
| `sime` | old Šime, a fisherman of Sali, and his grandson | boat, kornati: sali | reuse `wooden_gajeta_1` | 82, 84, 116 |
| `sailing_kornati` | a cruising sailing boat in the Kornati | boat, kornati | reuse `sailboat_03_blue_water_ketch` | 83, 115 |
| `tuna` | three bluefin tuna passing | fish (a group), kornati: kornati_open_sea | `bluefin_tuna` | 89 |
| `lada` | Lada, a young loggerhead, Kora's friend by message | turtle, kornati: ravni_zakan | reuse `kora_turtle` (0.6 m, lighter) | 87, 93, 106, 117, 191 |
| `sibenik_ferry` | the ferry of Šibenik to the islands | boat, sibenik | reuse `ferry_07_coastal_passenger_ferry` | 91, 99, 118 |
| `mussel_farmer` | the mussel farmer of the Krka | boat, sibenik: krka_mussel_farm | `mussel_boat` | 92, 93, 101 |
| `krapanj_divers` | the sponge divers of Krapanj | boat, sibenik: krapanj (and kornati: sali in 107) | `sponge_boat` | 95, 96, 107 |
| `ghost_net_2` | the lost net across the passage of Mala Proversa (`until` the_divers_come) | net, kornati: mala_proversa | `ghost_net_wall` | 103, 104, 107 |
| `listening_buoy` | the rangers' sea microphone | buoy, kornati: kornat_channel | reuse `marker_buoy` | 113 |
| `val` | Val, a young striped dolphin carried north by a storm | dolphin (no pod), losinj: open_sea; vis; losinj with `val_stays` | `striped_dolphin` | 122–126, 131, 141, 151, 152, 186 |
| `val_pod` | Val's family, a big group of striped dolphins | dolphins (a group), vis: vis_open_sea; losinj in 186 with `val_goes` | `striped_dolphin` | 141, 152, 186 |
| `komiza_falkusa` | the fishermen of Komiža in their falkuša | boat, vis: komiza | `falkusa` | 125, 127, 143, 144, 146, 155 |
| `bonaca` | Bonaca ("calm sea"), old leader of the pod of the far islands | dolphin, pod `vis`, leads, vis: stiniva | a pod body (old) | 127–175 often, 197 |
| `pero` | Pero, Bonaca's son, who follows everything that moves | dolphin, pod `vis`, young | a pod body (young) | 148, 150, 151, 157–160, 168, 169, 175, 199 |
| `vis_calf` | Pero's little cousin, a calf of the pod of Vis | dolphin, pod `vis`, calf, vis: stiniva | a pod body (calf) | 157 |
| `cave_boat` | the boatmen of the Blue Cave | boat, vis: bisevo_blue | reuse `wooden_pasara_1` | 129, 130, 140, 147 |
| `medi` | Medi, a Mediterranean monk seal, shy; later a mother | seal, vis: bear_cave | `monk_seal` (pup: `monk_seal_pup`) | 131–135, 153 |
| `vis_divers` | the divers of the museum of Vis | boat, vis: vis_town | reuse `research_boat` (white) | 136, 137, 142 |
| `sokolica` | Sokolica, an Eleonora's falcon of Svetac | bird, vis: svetac | `eleonoras_falcon` | 139 |
| `devil_ray` | a devil ray (*Mobula mobular*) | fish, vis: vis_open_sea | `devil_ray` | 142 |
| `kayak_group` | sea kayaks with a guide (and a kayak school) | boat (a group), vis: stiniva; dubrovnik: lovrijenac | `sea_kayak` | 143, 145, 166, 167 |
| `tour_boat` | a new tour boat that does not know the waters | boat, vis | reuse `ferry_10_dayliner_catamaran` (scaled to 14 m) | 147 |
| `sunfish` | an ocean sunfish basking | fish, vis: vis_open_sea | `ocean_sunfish` | 150 |
| `fin_whale` | a fin whale | whale, vis: vis_open_sea | `fin_whale` | 156 |
| `mljet_rangers` | the rangers of the national park of Mljet | boat, dubrovnik: pomena | reuse `ranger_boat` | 160–162 |
| `ston_farmer` | the oyster farmer of Mali Ston | boat, dubrovnik: mali_ston_bay | `mussel_boat` | 163, 164 |
| `ston_turtle` | a young loggerhead lost among the oyster lines | turtle, dubrovnik | reuse `kora_turtle` (0.6 m) | 163 |
| `carrack` | the copy of an old carrack of Dubrovnik and its crew | boat, dubrovnik: dubrovnik_old_harbour | `carrack` | 165, 173 |
| `harbour_pilot` | the harbour pilot of Dubrovnik | boat, dubrovnik: gruz | `pilot_boat` | 168, 171 |
| `cruise_ship` | a big cruise ship under way to Gruž | boat (route), dubrovnik | `cruise_ship` | 168 |
| `murina` | Murina, an old moray eel, Jegi's friend from youth | eel, dubrovnik: lovrijenac | `moray_eel` (in reuse `eel_crevice_2`) | 170 |
| `newborn` | Zvjezdica, Mara's newborn calf, Pipo's sister | dolphin, pod `island`, calf, losinj | the dolphin rig, very small | 190 |

Existing characters in other regions (same id): `yellow_boat` (vis, 133–156), `gull` (dubrovnik, 170, 176), `jadra` (losinj, 179), `stina` and `zora` (losinj, 111, 119), `nona`, `luna`, `pipo`, `lina`, `dino` (kornati and vis, 195–200), `kisa` (in 185), the Kornati pod (losinj, 186), `ruza` (in 111).
Existing characters with new missions: `lina` (34, 35, 37), `oki` (36, 38), `sailing_3` (42), `ferry_01` (41), `kora` (45, 188, 191; her message in 87), `jegi` (46), `divers` (39), `fishing_boat` (40), `mara` (33, 190).

## New pods

| Pod | Home | Leader | Young | Missions |
|---|---|---|---|---|
| `kornati` | kornati: telascica | `stina` | `zora`, `bodo` | 71, 79, 86, 97, 111, 119, 120, 121 (and 109, 186 as groups) |
| `vis` | vis: stiniva | `bonaca` | `pero` | 128, 138, 148, 157, 158, 172, 175 (and 174 as groups) |

## New regions and places

Place ids are unique in the whole game. Each region needs `RegionData.exits` (the route to every other region) and a veterinarian at its main harbours (`RegionData.vets`).

| Region (opened by) | Place | What it is | Missions |
|---|---|---|---|
| losinj | `orjule` | the islet of Vele Orjule, where the bronze athlete was found | 39 |
| istria (50) | `brijuni` | the harbour of Veli Brijun | 50 |
| | `brijuni_footprints` | the shore with the dinosaur footprints | 51 |
| | `fazana` | the fishing town opposite the Brijuni | 52 |
| | `pula` | the harbour of Pula, the Arena on the horizon | 54, 57 |
| | `verudela` | the old fort with the turtle hospital | 53 |
| | `kamenjak` | Cape Kamenjak | 54, 59 |
| | `porer` | the lighthouse islet of Porer | 54 |
| | `rovinj` | Rovinj, St Euphemia on its hill | 55 |
| | `baron_gautsch` | the wreck of the *Baron Gautsch* under its buoy | 55 |
| | `lim_channel` | the mouth of the Lim channel, the farms | 56 |
| | `istria_open_sea` | the open sea off Istria (the sharks come from here) | 53, 56 |
| kornati (69) | `telascica` | the bay of Telašćica (the Kornati pod's home) | 69–71, 73, 84, 85, 88, 106, 108, 109, 195, 196 |
| | `telascica_cliffs` | the high cliffs of Telašćica (Kirnja; a cave) | 70, 72, 74 |
| | `mir_shore` | the sea in front of the salt lake Mir | 70, 85 |
| | `sali` | the village of Sali | 71, 81, 84, 107, 109, 120 |
| | `levrnaka` | Levrnaka and its sandy beach | 73, 77, 112, 115 |
| | `piskera` | Piškera (the shags) | 75–77, 97, 109 |
| | `kornat_channel` | the long channel along Kornat | 77, 81, 82, 89, 108, 113 |
| | `vrulje` | Vrulje, the hamlet of the Kornati | 77, 79, 81, 86, 90, 109, 114, 116 |
| | `mana_crowns` | the "crowns": the cliffs of Mana on the open side | 78, 89, 121 |
| | `ravni_zakan` | Ravni Žakan, the quiet bay and its seagrass | 80, 87, 117 |
| | `kornati_open_sea` | the open sea outside the crowns | 81, 83, 89 |
| | `zut` | the island of Žut | 87, 90, 117 |
| | `mala_proversa` | the passage of Mala Proversa, the Roman stones by it | 102–107 |
| sibenik (90) | `st_nicholas_fortress` | the fortress at the mouth of the channel | 90 |
| | `st_anthony_channel` | the narrow channel of St Anthony | 91, 92, 98, 99, 118 |
| | `sibenik` | the waterfront of Šibenik, the cathedral | 91, 100 |
| | `krka_mouth` | where the Krka meets the sea | 91, 100 |
| | `krka_mussel_farm` | the mussel farm | 92, 93, 101 |
| | `zlarin` | Zlarin (a cave of red coral) | 94, 96 |
| | `prvic` | Prvić | 94 |
| | `krapanj` | Krapanj of the sponge divers | 94, 95 |
| | `prukljan` | the bay of Prukljan, up the river | 98, 100 |
| vis (124) | `komiza` | Komiža, the fishermen and the Kaštel | 124–146 often, 197 |
| | `vis_town` | the harbour of Vis | 128, 136 |
| | `issa` | the shore of the Greek town of Issa | 128, 136, 137 |
| | `stiniva` | the cove of Stiniva in its cliffs (the pod of Vis) | 127, 128, 130, 143, 145, 148, 157, 175 |
| | `brusnik` | the black volcanic islet | 126, 141, 144, 152, 172 |
| | `bisevo_blue` | the mouth of the Blue Cave of Biševo | 129, 147, 198 |
| | `bear_cave` | the mouth of the Bear Cave of Biševo | 131–135, 147, 153, 154 |
| | `svetac` | the far islet of Svetac (the falcons) | 139 |
| | `ravnik` | Ravnik and its Green Cave | 140 |
| | `palagruza` | the lighthouse rock of Palagruža | 155 |
| | `vis_open_sea` | the deep sea around the far islands | 125, 141, 142, 149, 150, 156, 175 |
| dubrovnik (159) | `pomena` | Pomena on Mljet | 159, 162 |
| | `soline` | the channel of Soline into the lakes | 160 |
| | `veliko_jezero` | the great sea lake of Mljet | 160 |
| | `st_mary_islet` | the islet of St Mary in the lake, the monastery | 160 |
| | `odysseus_cave` | the mouth of the cave of Odysseus | 161 |
| | `mali_ston_bay` | the oyster farms of Mali Ston | 163, 164 |
| | `lopud` | the sandy bay of Lopud | 166, 171, 174 |
| | `lopud_sand` | the sandy anchorage off Lopud | 171 |
| | `lokrum` | Lokrum (the peacocks) | 165, 168, 169, 174, 199 |
| | `dubrovnik_old_harbour` | the old harbour under the walls | 165, 167, 170, 173, 174, 199 |
| | `lovrijenac` | the rock of Fort Lovrijenac (Murina) | 167, 170 |
| | `gruz` | the port of Gruž and its cruise ships | 168 |
| | `cavtat` | Cavtat | 174 |
| | `dubrovnik_open_sea` | the open sea off Dubrovnik | 163 |

At 1:8 Mljet, Ston and Dubrovnik lie some 9 km of game apart: as in Lošinj (DESIGN.md section 18, "Departures"), the places may be drawn nearer the middle of the region.

## New caves

`telascica_cave` (lost: `fishing_lamp`; 74), `zlarin` (through; red coral on the walls; 96), `bisevo_blue` (through, lit blue from below; 129, 198), `bear_cave` (character `medi` at the mouth room, air: the pebble beach with the pup at the end; 131, 135), `ravnik_green` (through, lit green from a hole in the roof; 140), `odysseus` (through, light from the roof; 161).

## New objects and animals

| id | What | Model (new, or reused) | Missions |
|---|---|---|---|
| `crate` | a fish crate over Oki's door | reuse `garbage_08_crate_fragment` | 36 |
| `toy_duck` | a child's yellow rubber duck | `toy_duck` | 42 |
| `dinosaur_footprints` | three-toed footprints in a flat shore rock | `dinosaur_footprints` | 51 |
| `pula_arena` | the Roman amphitheatre of Pula, on the horizon | `pula_arena` (landmark) | 54 |
| `rovinj_st_euphemia` | the church of St Euphemia on its hill | `rovinj_st_euphemia` (landmark) | 55 |
| `baron_gautsch` | the steamship wreck | reuse `steamship_wreck` | 55 |
| `mussel_farm` | lines of floats with ropes hanging below | `mussel_farm` | 56, 92, 163 |
| `mussel_boat` | the flat work boat of the farmers | `mussel_boat` | 56, 92, 163 |
| `young_loggerhead_tagged` | Perla, with a satellite tag on her shell | `young_loggerhead_tagged` | 53, 59 |
| `dusky_grouper` | Kirnja | `dusky_grouper` | 72, 74, 102, 103 |
| `ranger_boat` | the green park boat | `ranger_boat` | 73 on, 160 on |
| `fishing_lamp` | an old fishermen's lamp (treasure) | `fishing_lamp` | 74 |
| `mediterranean_shag` | Vranka | `mediterranean_shag` | 75 on |
| `quiet_zone_buoy` | the buoys of a quiet zone | reuse `marker_buoy` | 80, 134, 154 |
| `castaway_adult` | an adult in a life jacket in the water | `castaway_adult` | 83, 143 |
| `bluefin_tuna` | an Atlantic bluefin tuna | `bluefin_tuna` | 89 |
| `st_nicholas_fortress` | the fortress of St Nicholas, Šibenik | `st_nicholas_fortress` (landmark) | 90 |
| `sibenik_st_james_cathedral` | the cathedral of St James | `sibenik_st_james_cathedral` (landmark) | 91 |
| `sponge_boat` | the sponge divers' boat | `sponge_boat` | 95, 107 |
| `diving_helmet` | an old brass diving helmet (treasure) | `diving_helmet` | 95 |
| `red_coral` | red coral on the cave walls | `red_coral` | 96 |
| `float` | a loose float of a farm | `farm_float` | 101, 164 |
| `ghost_net_wall` | a lost net stretched across a passage | `ghost_net_wall` | 103 |
| `diving_mask` | a lost diving mask | `diving_mask` | 115 |
| `striped_dolphin` | Val and his family | `striped_dolphin` (to rig) | 122 on |
| `komiza_kastel` | the Venetian tower on Komiža's harbour | `komiza_kastel` (landmark) | 124 |
| `falkusa` | the traditional boat of Komiža | `falkusa` | 125 on |
| `monk_seal` | Medi | `monk_seal` | 131 on |
| `monk_seal_pup` | Medi's pup | `monk_seal_pup` | 135 |
| `greek_amphora` | a Greek amphora of Issa (treasure) | `greek_amphora` | 136 |
| `clay_lamp` | a Greek clay oil lamp (treasure) | `clay_lamp` | 137 |
| `eleonoras_falcon` | Sokolica | `eleonoras_falcon` | 139 |
| `devil_ray` | a devil ray | `devil_ray` | 142 |
| `sea_kayak` | sea kayaks with paddlers | `sea_kayak` | 143 on |
| `ocean_sunfish` | an ocean sunfish | `ocean_sunfish` | 150 |
| `fin_whale` | a fin whale | `fin_whale` | 156 |
| `palagruza_lighthouse` | the lighthouse of Palagruža | reuse `lighthouse_5` | 155 |
| `mljet_st_mary_monastery` | the monastery on the islet of St Mary | `mljet_st_mary_monastery` (landmark) | 160 |
| `carrack` | the copy of a carrack | `carrack` | 165, 173 |
| `dubrovnik_walls` | the walls and the old harbour of Dubrovnik | `dubrovnik_walls` (landmark) | 165 on |
| `kayak_paddle` | a lost paddle | `kayak_paddle` | 167 |
| `lovrijenac_fortress` | Fort Lovrijenac on its rock | `lovrijenac_fortress` (landmark) | 167 |
| `pilot_boat` | the harbour pilot boat | `pilot_boat` | 168, 171 |
| `cruise_ship` | a big cruise ship | `cruise_ship` | 168 |
| `moray_eel` | Murina | `moray_eel` | 170 |
| `dentex` | a fish to hunt, fast and clever | `dentex` | 172 |
| `salema` | a fish to see grazing in the seagrass | `salema` | 171 |
| `brass_compass` | a brass ship's compass (treasure) | `brass_compass` | 173 |
| `seahorse`, `pen_shell` | counted, not taken | reuse | 32, 38, 88 |

The towns of the new regions (Rovinj, Fažana, Sali, Šibenik, Komiža, Vis, Dubrovnik...) need their house kits; until then the stone village kit of Lošinj stands in (CONTRIBUTING.md, "The towns of a region"). Those kits are not asked for here.
