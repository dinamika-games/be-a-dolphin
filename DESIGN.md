# Be a Dolphin: Design

**Be a Dolphin is a swimming and story game for children of about seven to ten, played lying on the floor in front of a webcam, by doing supermans (back extensions).**
You are Mira, a young bottlenose dolphin from the islands of Brijuni near Pula. Your grandmother Nona was born far away, in the Pagasetic Gulf at Kala Nera in Greece, and a storm carried her north when she was a calf. She never found the way back. Now she is too old for the journey, so she teaches you her whistle (a dolphin's name) and asks you to carry it home to her family.
You follow the streams of the sea from Pula past Šibenik, down the Adriatic, around Greece and up into the Aegean, as in a racing game seen from above and behind: the stream curves and rolls ahead of you to the horizon, over a sea bed full of life. But it is a journey, not a race. Along the way you help friends, guide a turtle home, find a lost calf, and grow from a calf into a strong young dolphin.

Fifty levels in ten worlds, each level about three to four minutes. Every superman of the player is a strong beat of Mira's tail, and she glides far on it; steering, with one elbow, is what the player does most of the time.

**Status:** a first playable prototype: the first three levels of world 1 (Pula and Brijuni), swum with the camera or the keyboard, drawn in code as placeholders (section 17, "The first version"). The world map is drawn from Natural Earth (`dev/map/`, see section 11).

**The guidelines** are those of `../distilled-experience` (Godot 4.6 .NET, GL Compatibility, the Godot-free vision core, the 1€ filter, dwell buttons, PO translations, the end-to-end bot, painted pictures from SVG sketches, MIDI music). Where this game departs from them, the reason is written here and collected in section 16.

# Game design

## 1. Pillars

1. **The exercise is the controller.** Each superman is one stroke of the tail, and lifting one elbow higher than the other banks Mira into a turn. The game never says "do supermans". It shows the movement, and the dolphin answers it.
2. **A journey with a story, not a race.** Every level has a goal from the story (find, guide, carry, clean, deliver) and ends with a story moment. There are no checkpoint timers, no game over and no rivals to beat.
3. **A real sea, gently told.** The Adriatic and the Aegean as they are: the islands, the towns on the horizon (the Arena of Pula, the fortress of St. Nicholas at Šibenik, the mountain of Pelion above Kala Nera), and the animals that really live there (bottlenose dolphins, loggerhead turtles, monk seals, striped dolphins, sperm whales, griffon vultures, noble pen shells). Simplified for children, but not made up. The facts in the game are checked.
4. **Few supermans, much steering.** A superman is hard work for a child's back, so each one counts: it pushes Mira forward strongly and quickly, and she glides on it for a long while. Most of the time the player steers, with the light lift of one elbow, and looks around; a few supermans now and then keep Mira going.
5. **Mira grows up.** She starts the journey as a calf and arrives as a young dolphin. Each level makes her stronger in a way the player chooses (section 7), and she looks bigger, world by world.

## 2. Story

### The frame

* **The beginning (world 1).** Mira's pod lives around the islands of Brijuni, off Pula. Old Nona teaches her to follow the streams. Nona tells her story: she was born in the Pagasetic Gulf, by the beach of Kala Nera under the green mountain of Pelion, and as a calf a storm carried her north. Every dolphin has its own whistle, its name, and a dolphin remembers the whistles of its family for its whole life. (This is true: bottlenose dolphins name themselves with signature whistles and recognize those of relatives after more than twenty years.) Nona teaches Mira her whistle, a short melody of four notes that the player hears all through the game.
* **The journey (worlds 2–9).** Mira swims south along the Croatian islands, crosses to Corfu, rounds the capes of the Peloponnese and swims up into the Aegean. In each world she meets someone who needs her help and someone who shows her the next stream. The friends she makes join her later when she whistles for them (section 7).
* **The arrival (world 10).** In the Pagasetic Gulf, Mira whistles Nona's whistle at every bay. At last an old dolphin answers: Thalassa, Nona's sister, who has never forgotten it. The epilogue shows the next spring: Thalassa and the young dolphins of Kala Nera swim north with Mira along the same streams, and Nona hears her sister's whistle at Brijuni.

### The characters

* **Mira** (the player). A young bottlenose dolphin. The player names her (default: Mira) and chooses the nick in her dorsal fin (section 7, "Looks").
* **Niko**, Mira's cousin, swims as the second player (section 9).
* **Nona**, the oldest dolphin of the Brijuni pod, Mira's grandmother. She gives the briefing of the first world and sends a whistle, carried by other dolphins, at the start of every later world.
* **Kora**, a loggerhead turtle who grew up in the Kvarner and Kornati waters. She is old enough now to lay her eggs on the beach where she hatched, in the Laconian Gulf in Greece, and travels with Mira from world 3 to world 8. (Loggerheads hatched in Greece really grow up in the northern Adriatic and return to their beach to nest.)
* **Pipo**, a calf of the dolphin pod of Lošinj, who gets lost in the bura.
* **The people of the yellow boat**, researchers with a sea microphone who count the dolphins and photograph their fins (a fictional team, inspired by the real research around Lošinj). They appear in several worlds, and collect the litter Mira brings them.
* **Jegi**, an old eel at the mouth of the Krka, about to leave on her own great journey to the Sargasso Sea.
* **Medo**, a Mediterranean monk seal who lives alone in the Bear Cave of Biševo and remembers the seals of the Sporades.
* **Skoki** and the striped dolphins, fast travellers of the open sea, who love to race (a race that always ends with everyone laughing; section 5, "Friendly races").
* **Fotis**, a common dolphin from the Ionian Sea, who knows the way past the ships.
* **Pappous**, an old sperm whale of the deep trench south of the Peloponnese, who tells Mira about the streams of the Aegean.
* **Lilo**, a monk seal pup of the Sporades, and her mother.
* **Thalassa**, Nona's sister, at Kala Nera.

Nobody is bad. The dangers are the sea itself (wind, waves, jellyfish) and the things people left behind (nets, plastic). The boats are busy, not evil. The fishermen who own a net lift it when Mira gets stuck twice in front of it (section 5).

## 3. The worlds and the levels

Ten worlds, five levels each. A world is a place with its own story arc, its own landmarks on the horizon, its own friend and its own weather. **The levels are data** (section 15), so they can be tuned and added without code.

Each level states its **goal** in the briefing, and the goal is never "be fast". The kinds of goals:

* **Journey:** follow the stream to a place.
* **Find:** follow the sound of someone lost to the right branch of the stream (section 5, "Listening").
* **Guide:** someone slower follows Mira; keep close and wait for them.
* **Carry:** pick up litter or a message on the way and bring it to someone.
* **Feed:** catch sardines for someone who cannot hunt.
* **Follow:** swim behind a guide (a boat, a whale, a friend) who shows the way.
* **Friendly race:** keep up with the striped dolphins (they wait).

New mechanics come one per level at most, and old ones return in new combinations. The numbers in brackets are the worlds where a mechanic first appears.

### World 1 · Pula and Brijuni (Istria)

*Learning the streams.* The Arena of Pula on the horizon, the green islands of Brijuni, the lighthouse of Cape Kamenjak. Calm summer sea.

| # | Level | Goal | What's new |
|---|---|---|---|
| 1 | The first stroke | Swim to Nona at the lighthouse. | Supermans make Mira swim. The stream steers itself. |
| 2 | Around Brijuni | Follow Nona around the island. | Steering with the elbows. |
| 3 | The dinosaur shore | Find the giant footprints on the rocks of Brijuni and leap to see them. | Leaps (section 5). |
| 4 | Sardines for supper | Catch a shoal of sardines for the pod. | Sardines and the first boosters (section 6). |
| 5 | Nona's whistle | Swim with Nona to Cape Kamenjak, learn her whistle, and set out alone. | Everything together; the farewell. |

### World 2 · Cres and Lošinj (Kvarner)

*The cousins of Lošinj.* High white cliffs of Cres with griffon vultures circling above, the bura (the cold north-east wind) whipping up white waves. The dolphins of Lošinj and the yellow boat.

| # | Level | Goal | What's new |
|---|---|---|---|
| 6 | The vultures' cliffs | Swim along Cres to the Lošinj pod. | Swell: the stream rises and falls over waves (the hills of the track). |
| 7 | The yellow boat | Swim beside the researchers so they can photograph Mira's fin. | Follow a guide; the first conversation with people. |
| 8 | The bura | Cross the channel in the wind. | Crosswind pushes Mira sideways. |
| 9 | Where is Pipo? | Find the lost calf by his whistle. | Listening and forks of the stream (section 5). |
| 10 | Pipo goes home | Guide Pipo back to his mother. | Guiding someone slower. |

### World 3 · Kornati

*Kora the turtle.* Dozens of bare, stony islands with drystone walls, the narrow channels between them, the calm bay of Telašćica.

| # | Level | Goal | What's new |
|---|---|---|---|
| 11 | The stone islands | Find the way through the channels. | Narrow streams with rocks along the edges. |
| 12 | A turtle in trouble | A plastic bag looks like a jellyfish: reach Kora before she eats it. | Carry litter to the yellow boat. |
| 13 | Telašćica | Swim with Kora into the quiet bay. | A rest level: almost no pushing, sardines and looking around. |
| 14 | Kora's secret | Follow Kora to the place where she sleeps; she tells Mira she must go to Greece. | Diving under (section 5, "Dives"). |
| 15 | Two travellers | Guide Kora south out of the Kornati. | Guiding over a long way. |

### World 4 · Šibenik and the Krka

*Where the river meets the sea.* The fortress of St. Nicholas at the entrance of the narrow channel, the cathedral of Šibenik, mussel farms, the fresh green water of the Krka.

| # | Level | Goal | What's new |
|---|---|---|---|
| 16 | The fortress gate | Enter the channel of St. Anthony past the fortress. | Boats crossing the stream. |
| 17 | The mussel farms | Swim between the rows of floats without touching them. | Slalom: buoys in pairs. |
| 18 | Jegi the eel | Find the old eel at the river mouth. | The river current flows against Mira: a stretch of hard pushing. |
| 19 | The longest journey | Jegi tells of her journey to the far Sargasso Sea; feed her sardines for the way. | Feeding someone. |
| 20 | Night in the channel | Guide Kora out of the busy channel at night, when the boats sleep. | Night: the lights of the town, and the bubble trail as the light. |

### World 5 · Vis and Biševo

*Caves and storms.* The far islands of the open Adriatic, the fishing boats of Komiža, the Blue Cave of Biševo, and the Bear Cave (Medvidina špilja), named after the monk seals that once lived there.

| # | Level | Goal | What's new |
|---|---|---|---|
| 21 | The far islands | Swim to Vis across open water. | The first long open stretch, with bow riding (section 6). |
| 22 | Jugo is coming | Reach shelter before the storm, the jugo (the warm south wind). | Big swell; rain. |
| 23 | The Blue Cave | Swim through the glowing Blue Cave. | Caves: light shafts, a narrow stream. |
| 24 | Medo of the Bear Cave | Find the lonely monk seal. | Listening in the dark. |
| 25 | A message for the Sporades | Medo gives Mira a message for the seals of Greece; leave Vis behind. | Carrying a message to the end of the game. |

### World 6 · Mljet and Dubrovnik

*The end of the islands.* The green forests and lakes of Mljet, the legendary cave of Odysseus, the walls of Dubrovnik on the horizon. Then the open sea.

| # | Level | Goal | What's new |
|---|---|---|---|
| 26 | Odysseus' cave | Find the cave where, the story says, Odysseus was shipwrecked. | Hidden side streams (secrets). |
| 27 | The striped racers | Keep up with Skoki and the striped dolphins. | A friendly race (section 5). |
| 28 | Under the city walls | Swim along the walls of Dubrovnik. | The landmark panorama as a story. |
| 29 | Litter from the storm | Collect what the storm blew into the sea, for the yellow boat. | Carry many pieces. |
| 30 | Goodbye, Croatia | Skoki shows the stream south. | The last level of the Adriatic coast. |

### World 7 · Otranto and Corfu (Ionian Sea)

*The crossing.* The narrow strait between Italy and Albania, the big ferries, then Corfu with its old fortress and the sea caves of Paxos.

| # | Level | Goal | What's new |
|---|---|---|---|
| 31 | The strait | Cross the strait among the big ships. | Big wakes: leap over them. |
| 32 | Fotis | Meet the common dolphin who knows the ships. | Drafting behind a friend (section 6). |
| 33 | The ferry wave | Ride the bow wave of a ferry. | Long bow rides. |
| 34 | The fortress of Corfu | Guide Kora past the busy harbour. | Guiding among boats. |
| 35 | The caves of Paxos | Rest with Kora in the blue caves. | A rest level with caves. |

### World 8 · Kythira and the Laconian Gulf

*Kora's beach.* The bare capes of the Peloponnese, the stormy Cape Maleas that the sailors feared, the island of Kythira, and the deep trench where the sperm whales live.

| # | Level | Goal | What's new |
|---|---|---|---|
| 36 | The deep | Meet Pappous, the old sperm whale. | Follow a diving whale. |
| 37 | Kora's beach | Guide Kora to the beach where she hatched, at night. | Night with glowing plankton (the sea sparkles where Mira swims). |
| 38 | Goodbye, Kora | Kora lays her eggs; keep watch in the bay. | A quiet level: patrol the bay, shoo the curious boats away by leaping. |
| 39 | Cape Maleas | Round the windy cape. | Strong crosswind and big swell together. |
| 40 | Into the Aegean | Pappous shows the stream north. | The Aegean opens: many small islands on the horizon. |

### World 9 · The Northern Sporades

*The seals.* The pine-green islands of Skiathos, Skopelos and Alonissos, the marine park where the monk seals live, and the meltemi (the strong summer north wind).

| # | Level | Goal | What's new |
|---|---|---|---|
| 41 | The meltemi | Swim north against the wind. | Wind against Mira: a stretch of hard pushing. |
| 42 | Medo's message | Find the seals and deliver Medo's message. | Listening among many islands. |
| 43 | Lilo | Find the seal pup who swam too far. | Finding and guiding together. |
| 44 | The ghost net | A lost net drifts towards the seal caves; lead the yellow boat to it. | Leap over nets; guiding a boat. |
| 45 | The last strait | Swim to the narrow entrance of the Pagasetic Gulf. | All the weathers of the game in one level. |

### World 10 · Kala Nera in the Pagasetic Gulf

*Home.* A calm gulf like a lake, the green mountain of Pelion with its villages, the tamarisk trees on the beach of Kala Nera, an old ship with many oars sailing out of Volos (where, the myth says, the Argo set sail).

| # | Level | Goal | What's new |
|---|---|---|---|
| 46 | The calm gulf | Whistle Nona's whistle in the first bays. | Whistling at forks (section 5). |
| 47 | The ship with many oars | Follow the old ship along Pelion. | A long follow. |
| 48 | An answer | Somebody answers, very far: find where from. | The longest find. |
| 49 | The young ones of Kala Nera | The young dolphins of Kala Nera race Mira to Thalassa. | A friendly race with friends of all the worlds. |
| 50 | Thalassa | Swim to Thalassa and whistle Nona's whistle. | The finale and the epilogue. |

## 4. A level

### The structure (three to four minutes)

1. **The briefing** (20–40 s). A story card: a painted picture with a few short lines (read aloud if voice is on), the friend's portrait, and the goal as pictures ("Kora → the yellow boat", "3 × plastic bag"). A superman turns the page.
2. **The swim.** The stream from above and behind (section 5), with its stretches of pushing and of gliding, its boosters, its friends and its story moments: a friend's line appears in a bubble at the top of the screen, never over Mira.
3. **The arrival.** Mira reaches the goal; a short scene plays (Kora dives to her beach, Pipo nuzzles his mother).
4. **The reward.** The stars, a new page of the journal (section 8), and one growth for Mira (section 7).

### The rhythm of a level: sets and rest

A level is built from **stretches**:

* **Push stretches** (15–30 s): the stream is weak, against Mira, or uphill on the swell, and she slows down sooner. Two to four supermans carry her through.
* **Glide stretches** (30–60 s): a strong stream or a bow ride carries her. No supermans needed: the player steers, around obstacles and through the sardines.
* **Story moments**: a friend speaks, the camera turns to a landmark. Nothing to do but look.

A level needs **about 10–20 supermans**, in bursts of one to three: at the start, after a bump, against the current, before a leap. Steering goes on all the time. A trip of two or three levels (about ten minutes) has 30–50 supermans. These are first guesses for children of seven to ten; the play tests set them (open question 1).

### Stars

One to three stars for each level, from the goal (always done, or the level does not end), and from two extras shown in the briefing: e.g., "most of the sardines" and "Kora never fell behind". There is no time star. Stars only change which growths are offered (section 7). Any level can be replayed.

### Never stuck

* The stream always carries Mira forward a little, even without strokes: she drifts at a quarter of her cruising speed. A child who stops never stops the game.
* Bumping into a jellyfish, a buoy or a rock wobbles Mira and slows her; it never stops her. Nothing hurts her.
* After two failed leaps at a net, the fisherman lifts it ("Oh, sorry, little one!").
* A lost companion (Kora, Pipo) never gets lost for good: she calls, and catches up when Mira slows down.
* If the player is slower than expected, the push stretches give way: the stream grows stronger after a while (the bots check that the slowest player still finishes, section 15).

## 5. Controls and the stream

### The setup: lying on the floor

* The player lies **on the belly on a mat, head towards the screen**, the hands at the temples and the elbows out to the sides, like the fins of a dolphin.
* **The camera is low**, on the floor or a low stool (20–40 cm high), **about 2 m in front of the head**, looking along the floor. It sees the head, the shoulders and the elbows from the front. The screen stands behind the camera, low, so that the player looks at it with her eyes without lifting her chin high.
* *Why not the camera at hip height, as the guidelines say:* the player lies down. From hip height 2.5 m away, a lying child is a small, foreshortened shape; from the floor, the head and the elbows are large and their lift is easy to see. The reasons in the guidelines against the floor (leaning looks like ducking) concern standing players.

### Speed: a few strong supermans

* **A superman** is lifting the chest, the head and the elbows off the floor (and the legs, if the player wants), holding briefly, and lowering again.
* **The lift** is how far the **lower** of the two shoulders rises above its resting height, in the unit of the player (the width of her shoulders, which the frontal view sees well). The lower one, because in a superman both sides rise, while in a bank (steering) one stays down: so steering is never taken for a superman (found on the first recording). The resting height is the lowest over the last few seconds, so it follows her when she shifts on the mat. The head (YOLOX) is the fallback: it is found in every frame, and rises with the shoulders (section 17).
* **A stroke counts** when the lift goes above 0.15 units and then back below 0.07 (hysteresis). A small nod does nothing. (On the first recording, an adult's supermans lifted the shoulders by 0.18–0.25 units; to tune on recordings of children.)
* **Each superman is a strong kick.** It raises Mira's speed by half of her full speed, quickly (within about half a second): one superman from a standstill makes her cruise, **two in a row make her swim at full speed**. How high the player lifts does not matter: children should lift a little, with control.
* **Then she glides.** The speed fades slowly, to half in about 8 s, down to the drift of the stream (a quarter of cruising). So **one superman every 6–10 s keeps her swift**, and the player spends the time in between steering.

  | Supermans | Mira |
  |---|---|
  | none | glides on, slowing down to the drift of the stream over about 20 s |
  | one | cruises within half a second |
  | two in a row | full speed: she porpoises, a leap with the second |
  | one every 6–10 s | stays swift to full |

* **Rushing gains nothing.** A superman sooner than 1.5 s after the last gives only half a kick. *Why:* back extensions done fast and jerky strain the lower back; the game rewards a few calm, controlled ones.
* **Holding at the top glides.** While the lift stays above the line, the speed does not fade (for up to 3 s), and during a leap Mira stays in the air longer. So a slow, held superman, which is the good form, is rewarded.
* **Each stroke is one beat of Mira's tail**, in time with the player: the tail goes down as the chest goes up.
* **The speed bar** has three dolphin icons (cruising, swift, porpoising), and lights up the one reached.

### Steering: lifting one elbow

* **The bank** is the roll of the body: the height difference of the two elbows over their distance, with the left and right of the player's body (from the pose, not from the picture). With an elbow lost, the line of the shoulders gives it (on the first recording, the shoulders rolled as clearly as the elbows, while the elbow on the floor was often out of the picture). The hands at the temples are too rarely seen by YOLOX to give it (section 17).
* **Lifting the left elbow higher banks Mira to the right and turns her right**, like a bird or a plane leaning into a turn. On the screen this looks the same: the player's left elbow is on the left in the mirrored picture, and Mira's left fin, seen from behind, rises on the left. (The other mapping, "lift the elbow on the side you want to go", is the open question 2; the play tests decide.)
* A bank starts at a roll of 0.15 and turns fully at 0.5 (first guesses). **A symmetric superman does not turn**: both elbows rise together.
* **Steering and strokes work together**: a superman with one elbow higher is a stroke and a turn at once.
* **Steering is the steady part of the exercise.** The stream curves, the sardines lie off its middle, the obstacles come one after the other, and the forks ask for a choice, so the player steers most of the time: lifting one elbow, then the other, is light work that keeps the back moving between the supermans. Only in world 1 is Mira drawn gently towards the middle of the stream while the player learns; the Fins growth (section 7) makes her turn faster.

### The stream: the view from above and behind

* **The view is pseudo-3D from high above and behind Mira**, looking steeply down at the sea, as a gull would see her: the waves are seen **from above**, rolling across the surface with their foam and the glitter of the sun, and the sea runs ahead to a horizon high on the screen (the top fifth), where the sky, the islands and the coast with its landmarks slide in parallax.
* **The stream** is a ribbon of brighter, sparkling water with lines of bubbles at its edges, curving ahead to the left and the right and **rising and falling gently** over the swell: the view dips and lifts with it, and Mira glides down a slope faster and works a little harder up one. The slopes are small, never a wall.
* **The sea is clear, and the sea bed shows through it**: under the waves, tinted by the depth and blurred a little with it, lies the bottom of the sea with its life (below, "The sea bed"). In the shallows near the islands it is near and bright; over the open sea it sinks into a deep blue with shafts of light, and only big creatures pass below.
* **Inside the stream** the water carries Mira; **outside**, it is calm and slower, and she drifts back towards the stream. The stream has no walls, but its edges are shallow near the islands, where rocks wobble her back.
* **Forks:** the stream splits, and the branches meet again later or lead to different places. A fork never leads to a dead end; the wrong branch is longer, never a punishment.

### The sea bed

The sea bed is what the player looks at between the supermans: there is always something to discover while gliding and steering.

* **Plants and ground:** meadows of Neptune grass (*Posidonia*), sand with ripples, rocks with sponges and red gorgonians, mussel beds, and dark gullies.
* **Creatures, which live and react:** shoals of damselfish and sea bream that part around Mira's shadow, an octopus that changes colour and hides in its rock, a cuttlefish, a moray eel looking out of a hole, a dusky grouper, red starfish, sea urchins, anemones, crabs that run sideways, a scorpionfish lying still, a stingray that lifts off the sand, seahorses in the grass, and the rare noble pen shell standing upright (section 6).
* **Things people left:** Roman amphorae and an old anchor (around Pula and Vis, where the sea bed really has many), a sunken wooden boat; and the litter that Mira can carry to the yellow boat.
* **Each world has its own sea bed:** the sand and the seagrass of Brijuni, the bare rocks of the Kornati, the mussel beds and the green fresh water at the mouth of the Krka, the gorgonians and the amphorae of Vis, the deep blue of the crossings with a passing tuna or a sperm whale far below, the caves of the seals in the Sporades, and the calm, sandy gulf of Kala Nera.
* **Spotting:** swimming close over a creature for the first time puts it in the journal (section 8) with its picture and one true sentence. Finding them all in a world is the extra of some levels, and a reason to steer off the middle of the stream.

### Leaps

* A superman at swift or full speed is a leap (porpoising), and holding at the top makes it longer. A leap jumps over a net, a wake, a rope or a log.
* At a place where the story wants a leap (the footprints of Brijuni, a net), a dashed arc shows on the stream. A stroke at the arc leaps even below full speed.

### Dives

* Under a ship, a net or a cave arch, the stream dives by itself: the view sinks below the waves, the sea bed comes near, the light falls in shafts from the surface, and Mira comes up on the other side. The player does nothing new. (The Breath growth, section 7, opens deep side streams, which are shortcuts, never needed.)

### Listening

* Someone lost who is off the screen is **heard**: an icon at the edge of the screen in their direction, bigger and pulsing faster as Mira comes nearer, and the sound from the same side.
* **At forks**, the lost one's call comes from one branch. In world 10, Mira's whistle plays at every fork by itself, and the answer comes from the right branch.

### Friendly races

* The striped dolphins (world 6) and the young dolphins of Kala Nera (world 10) race Mira. They **adapt**: they stay just ahead of a slow player and just behind a fast one, and they wait at the end. The race ends with a celebration whoever arrives first; the star asks only that she kept up.

### Obstacles, all gentle

* **Jellyfish** (the mauve stinger, *Pelagia noctiluca*): bumping one makes Mira wobble and slow down. It goes "boing", not "ouch".
* **Boats** crossing the stream, and their **wakes** (leap over them, or wobble).
* **Buoys** of the swimming areas and the mussel farms: bump and wobble.
* **Nets**: leap over them; bumping makes Mira back off and try again; after two tries the net is lifted.
* **Litter** (plastic bags, bottles) is not an obstacle but something to pick up (section 6).

### Menus: the hand cursor

* In the menus, a hand moves a cursor (a small fish), and holding it still for 3 s presses a button, as in the guidelines. The player can kneel up for the menus, which is a natural rest, or point with one hand while lying (the cursor maps from the hand relative to the shoulders, either way).
* **A superman goes on** in the story pages and after the reward, so the player need not get up between levels.

### Fallbacks

* **Keyboard:** Space is one stroke (holding it holds at the top), ← and → bank. Two players: W/A/D and the arrows.
* **Mouse** in the menus. Without a camera, the game offers the keyboard.

## 6. Boosters and things to pick up

What Mira finds on the way. None of it is needed to finish a level; most of it helps.

| Booster | Where | What it does |
|---|---|---|
| **Sardines** | shoals in the stream, in lines and swirls | Counted (some goals ask for them). A whole shoal eaten in a row gives a short burst of speed ("feast"). |
| **Warm streamlet** | glowing arrows in the stream | A burst of speed for a few seconds, without strokes. |
| **Bubble rings** | rings floating on the stream (dolphins really blow them to play) | Swimming through a row of rings: more speed with each ring. |
| **Bow riding** | the bow wave of a boat or a ship (world 5 on) | While Mira stays in the wave in front of the boat, it carries her at full speed without strokes. Real dolphins do this. The rest of choice. |
| **Drafting** | behind a friend (Fotis, Skoki, the whale) | Close behind a friend, strokes count double. |
| **Diving gannet** | a sea bird circling and diving | Shows where a hidden shoal of sardines is. |
| **Seahorse** | rare, in the seagrass of quiet stretches (the long-snouted seahorse lives in the Adriatic) | The next bump does not slow Mira. |
| **Glow plankton** | night levels | Mira's trail shines and lights the stream ahead for a while. |
| **Litter** | plastic bags, bottles, ropes | Picked up and carried to the yellow boat; counted in the journal ("the sea is cleaner by 37 bags"). |
| **Pen shell** | rare, a big standing shell in the seagrass (the noble pen shell, nearly gone from the Mediterranean) | A sticker of the journal; the researchers note where Mira saw it. Not a booster: a treasure. |

The boosters are placed in the data of each level, not at random (guidelines: rewards are earned by play).

## 7. Mira grows up

### Growths

At the end of every level, **Mira grows**: the player picks **one of three growths**, offered on big cards. Each card shows who teaches it, so the growth is part of the story ("Kora teaches you to glide"). More stars offer the higher steps first. Each ability has five steps:

| Ability | What a step does | Who teaches it first |
|---|---|---|
| **Tail** | More top speed. | Nona |
| **Fins** | Turns faster and tighter, and the bank answers sooner. | the Lošinj pod |
| **Glide** | The speed fades more slowly after a superman: Mira goes farther on each one. | Kora |
| **Leap** | Higher and longer leaps, and the leaps start at a lower speed. | Skoki |
| **Sonar** | Hears the lost and the hidden from farther; shows the right branch of a fork sooner; reveals hidden shoals. | Jegi |
| **Breath** | Longer dives; opens the deep side streams (shortcuts, never needed). | Medo |

Six abilities of five steps are thirty growths. The other twenty levels give a **friend** or a **look** instead (below), at fixed points of the story.

**The exercise stays the same.** Growths make Mira faster and let her glide farther, but the later levels are longer and have more push stretches, so the supermans per level stay in the range of section 4, and the steering grows with the levels. The balance bots (section 15) check it for every mix of growths. *Why:* a fully grown Mira must not mean a child who no longer moves.

### Friends who come when called

From world 2 on, some levels end with a new friend: the Lošinj cousins, Kora, Medo, Skoki, Fotis, Pappous, Lilo. In later levels, **at a whistle spot** (a shell-shaped marker on the stream), Mira whistles and one of her friends swims beside her for a while: dolphins to draft behind, Kora to show a hidden shoal, Pappous to dive with. Only friends already met can come. It shows the journey on the stream itself.

### Looks

* **The dorsal fin.** At the start, the player chooses the shape of the nick in Mira's dorsal fin (five shapes). Researchers really tell dolphins apart by their fins, and in level 7 the yellow boat photographs it for their catalogue (the photograph appears in the journal).
* **Growing up.** Mira is drawn bigger and with a stronger tail from world to world (calf, young, almost grown), independent of the growths.
* **Trails.** Some story levels give a new trail behind Mira (bubbles, a rainbow spray of the leaps, the glow of the plankton), chosen in the journal.

## 8. The journal

Mira's journal is the reward that stays: a book with a page for every world.

* **A sticker per level**: an animal, a place or a thing she met, painted, with one true sentence ("Bottlenose dolphins call each other by name with their whistle."; "The fortress of St. Nicholas has guarded Šibenik for almost five hundred years."). The sentences are short, true, and checked by a marine biologist before release (open question 6).
* **The route**: the map of the Adriatic and the Aegean (section 11), with the route drawn as far as Mira has swum.
* **The counters**: sardines caught, litter brought to the yellow boat, leaps, the distance swum in kilometres of the real sea.
* The journal opens from the world select and after each reward.

## 9. Two players

Two children swim together as Mira and her cousin Niko, **friends on one journey, not a race**.

* **The camera** is split down the middle (the guidelines, 6.6): two mats side by side. The play tests check whether two lying children fit the picture of one webcam (open question 4).
* **The split screen** is **one above the other**, each half the full width (960 × 1080 is too narrow for the view to the horizon; 1920 × 540 keeps it), as the two-player racing games did.
* **Shared goals**: the sardines, the litter and the stars count for both; a companion follows whichever dolphin is nearer.
* **Swimming in step**: when both stroke within 0.3 s of each other, the two dolphins leap together in a synchronized leap (real dolphins do it) and both get a little burst. It invites counting together ("one, two, up!").
* **Cooperation is never slower** than swimming alone; the bots check it (guidelines, 20).
* Each player chooses their own growths and looks.

## 10. Screens

1. **The intro**: the painting of Mira leaping in front of the Arena of Pula, the title written by the game, Play, Journal, Settings, How to Play.
2. **The language** (the first time).
3. **The voyage** (the save, section 12) and, for a new one, how many players and the naming of the dolphins and their fins.
4. **The free space and the setup**: a picture of the mat, the camera on the floor, and the player lying with elbows out; the game checks that it sees the head and both elbows.
5. **The warm-up** (1 min): "the dolphin wakes up": on hands and knees, round and hollow the back slowly (cat and cow), then lie down. The figure shows it; a superman starts the level.
6. **How to Play**: an animation without words: the child lies down, lifts, and the dolphin swims; lifts the left elbow, and the dolphin banks right; strokes briskly, and the dolphin leaps.
7. **The world select** (section 11).
8. **The level**, the reward, the journal.
9. **The cool-down** after the last level of a trip: "the sleeping dolphin" (the child's pose, kneeling with the arms forward, for 30 s), with calm music.

### The view while swimming

* Mira from above and behind in the lower middle; the stream to the horizon, the sea bed under the waves.
* At the top in the middle: the goal as pictures (empty slots that fill: ○○○ bags, ○ Kora).
* **The camera panel** in an upper corner (512 × 384, mirrored, the guidelines 10): the player, with a dolphin's head over her head and a fin drawn on each elbow, so she sees at once which elbow is up; the lift line (how high to come up) and the bank as a tilted line.
* The speed bar in an upper corner, the other one. The lower corners stay free (the guidelines).
* The friends' lines in a bubble at the top, short, with pictures.
* **The HUD never covers Mira** (the guidelines 10.1); with two players, nothing covers either dolphin.

## 11. The world select: the map of the two seas

* **The map** of the Adriatic and the Aegean with the ten worlds as numbered spots and the route between them, dashed where Mira has not swum yet. Pointing at a world shows its name, its painting and its five levels with their stars. Finishing a level opens the next; finishing a world opens the next world.
* **The source:** Natural Earth 1:10m land and minor islands, **public domain** (as good as CC0 for us: no conditions; credited in THIRD_PARTY_NOTICES anyway), pinned to the tag v5.1.2 by URL and SHA-256 in `dev/map/sources.json`.
* `dev/map/make_map.py` downloads them into `.cache/map/` (never committed), clips them to the region (12°–26.5° E, 35.8°–46° N, equirectangular, true to scale at 41° N), and writes `dev/map/adriatic_aegean.svg`: the land, the route and the spots of the worlds of `data/worlds.json`. The SVG is the sketch for the painted map (the guidelines 14): the painting keeps the coastline, the game draws the spots, the route and the names on top, so that they are translatable and exact.
* The worlds and the route are in `data/worlds.json` (the position of each world, and the points of the route from the one before, which keep it at sea around the Peloponnese).

## 12. Saving

As the guidelines (section 13): **voyages**, each with its name, one or two players, each dolphin's name, fin and growths, the stars of each level, the friends met, the journal and its counters. Written after each level, atomically. A level in progress is not saved. During prototyping, no saves (the guidelines 1).

## 13. Art and sound

### Art

* **Painted**, not pixel art (the guidelines 14: one pipeline, chosen early): SVG sketches, generative painting on a magenta background, cut by script; every figure also drawn simply in code as a fallback.
* **Mira from above and behind** in frames: the tail beat (synchronized to the strokes), the bank (five frames each way), the leap (rise, top, fall, splash), the dive, bumping (a wobble). Bigger per world (section 7).
* **The sea from above**: the waves on the surface (a seamless, moving texture of waves, foam and sun glitter, rendered once and slid, the guidelines 21), the stream with its sparkle and bubble lines, the light patterns (caustics) on the sea bed, and the water darkening with depth; underwater for dives; night with lights and glowing plankton.
* **The sea bed** in layers under the water: the ground of each world as seamless painted tiles projected along the track, and the plants, rocks, creatures and amphorae as painted sprites seen from above, tinted by their depth. Only those near enough are drawn, to keep it fast on school laptops.
* **The panoramas** of each world on the horizon: the Arena of Pula; the cliffs of Cres; the Kornati; the fortress of St. Nicholas and the cathedral of Šibenik; Vis and Biševo; the walls of Dubrovnik; the old fortress of Corfu; the capes of the Peloponnese; Skopelos; Pelion over Kala Nera.
* **The sprites on the stream**: islands and rocks, boats (fishing boats, the yellow boat, ferries, the ship with many oars), buoys, jellyfish, nets, litter, sardine shoals, gannets, the friends, all seen from above and behind and painted with bright outlines (readable from 2 m).
* **No faces of real people.** The people on the boats are small and seen from afar.

### Sound

* The sea (waves, wind of each world: calm, bura, jugo, meltemi), the splash of each stroke and each leap, the clicks of the sonar, the calls of the friends; CC0 or CC BY 4.0 only, checked by script (the guidelines 15).
* **Nona's whistle**: four notes, the motif of the game. The music of each world varies it, in Croatian (klapa-like, without words) and Greek (in the modes of the islands) public-domain tunes, as MIDI rendered with FluidSynth.
* No voices; read-aloud through text to speech, as in the guidelines.

## 14. Languages

English, Croatian and Greek from the first release (the places of the game). Every text through `tr()` as whole sentences with named placeholders from the start; the PO files come after the prototype (the guidelines 1). The names of the places are written as the locals write them (Šibenik, Lošinj, Καλά Νερά in Greek).

# Exercise and safety

* **The form shown**: lying on the belly on a mat, hands at the temples, elbows out; lift the chest a little (a hand's width is plenty), eyes on the floor a little ahead or on the screen, chin not thrown back; hold; lower slowly. The legs may stay on the floor.
* **Few supermans** (section 5): each one gives a lot of speed, so about 10–20 per level are enough; rushing them gains nothing, and holding at the top is rewarded.
* **Rest between them** is built into the levels (section 4): a burst of one to three, then a long glide with steering only.
* **Warm-up and cool-down** each trip (section 10).
* **A trip of about ten minutes** (two or three levels), then the game suggests a break; it never forbids going on.
* **For the parents** (README and the setup screen): children with back pain or a back condition should ask a doctor first. The game is not physiotherapy.
* **Auto-pause** when the player leaves the picture or sits up for longer than 3 s outside the menus.

# Software architecture

## 15. Technical outline

As in the guidelines (sections 2–4): Godot 4.6.2 .NET, GL Compatibility, 1920 × 1080; the vision in C# with a Godot-free core and one bridge (`Vision`); the game in GDScript; the rules as classes with `step(dt)` so that bots play them headless.

* **The vision** (to be confirmed by the movement test, section 17):
  * RTMO-t finds the player in the whole picture when they are lost and every few frames (to check that we follow the right person and to stop drift), RTMPose-t tracks the shoulders and the elbows in the box of the last pose on every frame; YOLOX Body-Head-Hand finds the head and the hands (the menus, and the lift when the pose is lost).
  * **New, Godot-free:**
    * `SwimMeter` (`scenes/vision/core/SwimMeter.cs`, built): from the height of the lower shoulder over time, the resting height (re-baselined after a long hold or a jump of the unit), the strokes (with hysteresis), the hold at the top; and from the roll of the elbows (or the shoulders) the bank in [-1, 1], with a dead zone and hysteresis. Prototyped in `dev/movement/meters.py`.
    * The speed is not measured: the game's `Swimmer` turns each stroke into a kick and a glide (section 5).
    * The head from YOLOX as the fallback of the lift is not ported yet.
  * The unit is the shoulder width seen from the front (the guidelines 6.7), the fallback the head height.
* **The stream** (GDScript, Godot-free rules where they matter):
  * `Track`: the level as segments (length, curve, swell, the strength and direction of the stream, the forks), projected segment by segment from the horizon to Mira, as the pseudo-3D racing games do; sprites scaled by depth. Drawn with `draw_polygon` on a `Node2D`; the backgrounds rendered once (the guidelines 21).
  * `Swimmer` (built, without the dives and the growths): Mira's speed, lateral position, bank, leap and dive from the meters, the stream, the boosters and her growths.
  * `Companion`, `Guide`, `Racer`: the friends who follow, lead or race (the racers adapt).
* **The data:**
  * `data/worlds.json`: the ten worlds on the map (written; section 11),
  * `data/levels/<nn>_<id>.json`: each level as stretches and segments, with the placed boosters, obstacles, friends, story moments and the goal,
  * `data/growths.json`, `data/journal.json` (the stickers and their true sentences).
* **The tests** (after the prototype): `LiftMeter` and `Bank` on recordings of children lying down (with consent); each level is finishable without strokes beyond the drift and with a clumsy steerer (slowly); the balance bots count the supermans per level for players who do few, typical and many, and every mix of growths (section 4: 10–20).

## 16. What we dropped, and why (departures from the guidelines)

* **The camera at hip height** → on the floor, because the player lies down (section 5).
* **Speed from a steady rhythm of the exercise** (how far or how often the body moves per second) → **a strong kick per superman and a long glide**, so that a few supermans are enough and steering fills the time between them, because many, fast back extensions are too much for children (section 5).
* **Checkpoint timers** of the racing games → no timers and no game over (pillar 2).
* **A race between the two players** → swimming together, with a bonus for swimming in step (section 9).
* **The split screen side by side** → **one above the other**, since the view to the horizon needs width.
* **"Moving and steering are exclusive"** (the guidelines 20) → here they combine (a superman with one elbow higher), because both come from the same lift; steering is the steady, light part of the exercise and the supermans the rare, strong one.

## 17. The first thing we build: the movement test

**Built (as a development tool):** `dev/movement/movement_test.py` (see CONTRIBUTING.md) shows the pose, the lift, the strokes, the speed and the bank live, logs the poses as JSONL (numbers only; with `--frames` also the video, only with consent) into the git-ignored `recordings/`, and replays a log with other thresholds.

Before any level, a test scene: the camera on the floor, the pose, the lift over the last 10 s with the counted strokes and the holds, the effort and Mira's speed, and the bank from the elbows, with a fin drawn on each elbow. We record children of seven to ten lying down (with their parents' consent; never committed), and learn:

* whether RTMO and RTMPose find the shoulders and the elbows of a child lying face down, seen from the floor (the models were trained mostly on standing people);
* how high children lift, how fast they stroke, and how long they hold;
* whether lifting one elbow is clear enough to steer, and whether a symmetric superman is free of false turns;
* which mapping of the bank feels right (open question 2).

**First findings** (two short recordings of one adult, 2026-12-05, camera on the floor close to the head, on a busy laptop):

* **The pose works lying down.** RTMO and RTMPose-t followed the player in every frame once they lay down; the shoulders were confident (0.6), the elbows less (0.3–0.5), and the elbow on the floor was often out of the picture.
* **The shoulders lift 0.18–0.25 shoulder widths** in a superman: the stroke threshold is now 0.15 (from 0.3).
* **Steering lifts the middle of the shoulders as much as a superman**, so the lift is taken from the **lower** shoulder: then no bank was counted as a stroke, and every superman was.
* **The roll of the shoulders and the elbows** reached ±0.5 in a bank and stayed within ±0.1 in a superman: a clear signal.
* **YOLOX finds the head in every frame, but the hands at the temples rarely** (none in 62% of the frames, both in 12%): the hands are no signal in this position. The head lifts more than the shoulders (0.4–0.7 head heights, the neck bends back too) and agreed with the shoulders on most supermans; it is the fallback for the lift.
* **Re-baseline**: walking to the mat looked like a huge lift; a "lift" held for over 5 s, or a change of the unit by 30%, now resets the resting height.
* All three models together took 40–110 ms a frame (6–13 fps) on a laptop under load; the game must run the pose and YOLOX on background threads.

Then the second thing: level 1 with the stream, Mira from above and behind, a placeholder sea and sea bed, and the keyboard.

### The first version

**Built:** `scenes/level/` plays the first three levels of world 1 from `data/levels/` (run it as in CONTRIBUTING.md), everything drawn in code until the paintings exist:

* **The briefing, the swim and the arrival**, each card going on with a superman after a settle of 1.5 s; Nona's lines at fixed places of the level; one to three stars for the sardines (no time, pillar 2); after the arrival, the next level.
* **The view** (`SeaView`): the stream seen from high above and behind, curving and rolling over the swell to a horizon high on the screen, with the far coast in parallax; the bright ribbon of the stream with bubbles along its edges; foam crests drifting with the wind; the sea bed through the clear water (sand, seagrass and rock, with starfish, urchins, shells, seagrass, seahorses, pen shells, stingrays, amphorae, crabs, rocks, gorgonians, sponges, an octopus, morays, groupers, cuttlefish and shoals that part around Mira); the islands and the lighthouse; Nona at the goal.
* **Mira** (`Swimmer`, `Mira`): a kick of half the full speed per superman (half of that within 1.5 s), a glide with a half-life of 8 s, no fading while held up (up to 3 s), the drift of the stream as the floor; the bank turns her and rolls her body; a superman when fast (or at the white arc before a net) is a leap, longer when held; a bump slows her and she wobbles.
* **On the way:** shoals of sardines (a whole shoal is a small feast of speed), warm streamlets (speed), jellyfish and buoys (a bump), fishing nets (leap over them; after the second try the fisherman lifts the net: never stuck).
* **Level 1** pulls Mira towards the middle of the stream (learning to stroke before steering); level 2 teaches the bank; level 3 the leap.
* **The controls** (`SwimControls`): the strokes, the hold and the bank from `Vision`, and the keyboard always: Space or Up a superman (held: the hold), Left and Right the bank.
* **The HUD:** the speed bar with its three dolphins and the gold line of the speed Mira heads to, the way to Nona, the sardines, and the camera panel with the skeleton, the resting line and the line to lift above, and a fin on each elbow.
* `-- --autopilot` plays a level by itself (a superman every few seconds, steering along the stream): the smoke test of `precommit.py` and the screenshots of `dev/pictures/screenshot.gd`.

**Not yet:** the map and the other worlds, the growths, the journal, the friends who follow, the dives, the two players, sound, translations, saving, the tests, and the paintings.

## 18. Open questions

1. **The number of supermans** per level and per trip (section 4): 10–20 per level is a guess. Ask a physiotherapist, and measure on the play tests how many children do before their form breaks down.
2. **The bank**: does lifting the left elbow turn right (leaning into the turn, as now) or left (pointing with the elbow)?
3. **Does the pose model find the elbows** of a child lying face down? If not: the shoulders alone, or the head's tilt, for steering.
4. **Two players** on two mats side by side: do both fit in the picture of one webcam on the floor?
5. **The screen**: a laptop on the floor, or a TV? How low must it be for the neck to stay neutral?
6. **The facts** in the journal and the story: reviewed by a marine biologist (the dolphins, turtles, seals, eels, the pen shell) and by locals for the places.
7. **More languages** (German, Italian) for the families who spend their holidays on these coasts?
8. **A seated or kneeling variant** for children who cannot lie on the belly: the same lift and bank from a kneeling "bird dog" position?
