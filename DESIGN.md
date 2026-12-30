# Be a Dolphin: Design

**Be a Dolphin is an open-sea adventure for children of about seven to ten, played lying on the floor in front of a webcam, by doing supermans (back extensions).**
You are Mira, a young bottlenose dolphin of the pod of Lošinj, in the islands of Kvarner in Croatia. Your home waters are yours to explore from the start: the underwater cliffs and caves of Lošinj and Cres, the seagrass meadows, the clear turquoise bays, the sandy island of Susak, the fishing villages and their sailing boats. Later, missions take you along the whole Croatian Adriatic, from the Brijuni islands off Istria to the walls of Dubrovnik.
You catch fish, because you get hungry. You play tag with the other dolphins. You chase off the sharks that come too close to the calves, by ramming them from the side. You explore sea caves, bring up what was lost in shipwrecks, and save people who fall off their boats. You take on missions from the dolphins of the pod and from the other animals of the sea. Everything you do earns **experience**, which makes you faster and more agile, and **reputation**, fifteen steps from a calf nobody listens to up to the dolphin the whole pod follows.

As in *Baldur's Gate* or *Privateer*, a mission sets you a goal and opens a region, and then you roam that region freely: you may follow the mission at once, or hunt, play, explore and help whoever you meet on the way. As in our sailing game *Bird Dog*, the story comes from the characters you meet. There is no money: a dolphin has no use for it. What Mira earns is **experience points** and **reputation points**, nothing else. The player's head going up and down swims: Mira's tail follows it, she speeds up slowly, and she glides far when the player rests. A hand lifted to the head steers.

**Status:** the design was rewritten on 2026-12-17, from a journey along fixed streams (fifty levels from Pula to Greece) to open regions of the Croatian Adriatic around the home waters of Lošinj. The open sea around Lošinj with the missions of chapter 1 is built (section 18).

**The guidelines** are those of `../distilled-experience` (Godot 4.6 .NET, GL Compatibility, the Godot-free vision core, the 1€ filter, dwell buttons, PO translations, the end-to-end bot, MIDI music). Where this game departs from them, the reason is written here and collected in section 17.

# Game design

## 1. Pillars

1. **The exercise is the controller.** The head swims and the hands steer: Mira's tail goes up and down with the player's head, and a hand lifted to the height of the head banks her into a turn. The game never says "do supermans". It shows the movement, and the dolphin answers it.
2. **A sea to explore, not a track.** A mission gives the play a direction and opens a region; the player roams it freely and chooses when to follow the mission. There is always something to find: a cave, a wreck, a shoal, a turtle asleep in the seagrass, a swimmer in trouble, a friend who needs help.
3. **A real sea, gently told.** The islands, the towns, the wrecks and the animals of the Croatian Adriatic as they are (the resident pod of bottlenose dolphins, loggerhead turtles, the seagrass *Posidonia*, the griffon vultures of Cres, the blue shark of the open Adriatic). Simplified for children, but not made up. The facts in the game are checked.
4. **Few supermans, much steering.** A superman is hard work for a child's back, so it need be neither high nor fast: a head going slowly up and down is enough for full speed, and Mira glides on for a long while when the player rests. Meanwhile the player steers, with the light lift of one hand, and looks around.
5. **Brave, never cruel.** Sharks are chased off, never killed; a bite never hurts for good. Mira gets hungry, but never starves. Nothing in the sea is evil: the sharks are hungry too, and the boats are busy.
6. **Rest is part of the game.** When Mira is bitten, she escapes and rests in a quiet cove; the player rests with her. The rhythm of the exercise (slow supermans, long glides, much light steering, a real rest now and then) is built into the play, not added on top.

## 2. The world: the Croatian Adriatic

### Regions, like the systems of Privateer

The world is the Croatian Adriatic, in **regions**: each region is an open sea of its own, about the size of the Lošinj archipelago below, loaded whole. Mira starts in her home waters of Lošinj. A story mission (section 5) opens a new region, and the pod's migration routes join the regions, so that a swim from one to the next is a short journey along the coast (a minute or two, with something to see on the way). For now the journey is the loading screen, with a dolphin swimming across it (section 18). A region once opened stays open: Mira can always swim back.

| Region | Opens with | What is there |
|---|---|---|
| **Lošinj and Cres** (home) | The start | The pod; cliffs and caves, seagrass, Susak, Osor (below) |
| **Istria and Brijuni** | Chapter 1 | The Arena of Pula on the horizon, the islands of Brijuni with the dinosaur footprints on the shore, the lighthouse of Cape Kamenjak; the wreck of the *Baron Gautsch* off Rovinj |
| **The Kornati** | Chapter 2 | Dozens of bare stony islands, narrow channels, the cliffs of the "crowns" falling into the sea, the calm bay of Telašćica |
| **Šibenik and the Krka** | Chapter 2 | The fortress of St. Nicholas at the narrow channel, the mussel farms, the fresh green water of the river mouth, busy ferries |
| **Vis and Biševo** | Chapter 3 | The far islands of the open sea, the fishing boats of Komiža, the Blue Cave of Biševo and the Bear Cave of the monk seals; old wrecks and amphorae on the bottom |
| **Mljet and Dubrovnik** | Chapter 3 | The green forests and lakes of Mljet, the cave of Odysseus, the walls of Dubrovnik; the big cruise ships and the ferries |

The rest of this section describes the home region in detail; the others follow the same pattern (open question 11: how many regions the first release has).

### The real place

The islands of Cres and Lošinj and the small islands around them lie in the Kvarner, the northern bay of the Adriatic. The sea around them is home to a **resident community of bottlenose dolphins**, studied by researchers since 1987, and is protected for them. Loggerhead turtles come here to feed, and *Posidonia* seagrass covers the sandy bottoms of the bays.

### The map of the home region

The archipelago is **scaled down about eight times** so that crossing from one island to the next takes about a minute of swimming (first guess; the play tests decide). The coasts keep their real shapes, so that a child who visits Lošinj on holiday recognises it.

| Place | What is there | What Mira does there |
|---|---|---|
| **Veli and Mali Lošinj** | The two towns of the island, their harbours, the sailing boats and the fishing boats; the yellow boat of the researchers | Missions from the researchers; following the fishing boats for the fish they throw back |
| **The outer coast of Lošinj** | Steep underwater cliffs and sea caves, open to the west | Exploring the caves; red gorgonians and lobsters; the deep water where the big fish pass |
| **Osor** | The narrow canal between Cres and Lošinj, under the swing bridge | A shortcut between two seas, when the bridge opens |
| **Cres** | High white cliffs, griffon vultures circling above them | The cliff coast; the vultures' rock as a landmark |
| **Susak** | An island of sand, with reed fences and its own old dress | The shallow sandy shelf, where the flatfish hide and the young ones play |
| **Ilovik** | "The island of flowers", a quiet channel full of anchored boats | The calm channel, a good place to rest |
| **Unije and the Srakane** | Small, low islands to the west | The edge of the map: the open sea begins, and the sharks come from there |
| **The seagrass meadows** | *Posidonia* in the bays, sea bream and mullet, seahorses, the noble pen shell | Hunting in the grass; Kora the turtle's favourite places |
| **The open sea** | Deep blue water, sardine shoals, tuna, blue sharks | Big shoals and big dangers |

The edge of the map is the open sea: Mira can swim out, but the water grows dark and empty, and the pod calls her back. There is no wall.

### Day, weather and seasons

* **A day passes in about twenty minutes** of play: morning light, the glitter of noon, a golden evening, and at night the glowing plankton in Mira's wake. The pod sleeps at night in a quiet bay, and the game suggests a break there (section 13).
* **The weather of Kvarner:** the calm summer sea; the **bura** from the mountains, cold, in gusts, white with foam; the **jugo** from the south, with long, rolling swell. The weather changes slowly and is announced by the pod ("The bura is coming. Stay near the coast!").

## 3. Characters

### The pod

* **Mira** (the player). A young bottlenose dolphin. The player names her (default: Mira) and chooses the nick in her dorsal fin (section 8, "Looks").
* **Niko**, Mira's cousin, swims as the second player (section 10).
* **Nona**, the oldest dolphin of the pod, Mira's grandmother, who leads it. She gives the first missions and judges the reputation of the young (section 7).
* **Luna**, Mira's mother, who taught her to hunt and still keeps an eye on her.
* **Brko**, a big male, the best hunter and the leader of the hunts. Proud, a little vain, fair.
* **Iva and Toni**, two young dolphins of Mira's age, her rivals and friends at tag.
* **Pipo**, a calf who always swims off on his own.
* The other dolphins of the pod, each with their own fin and whistle (about twenty), who greet Mira by her reputation.

### The three pods

Long ago the dolphins of Kvarner were one pod. Then came a winter when the sardines failed, and they fought over the last shoal; while they fought, **Mali**, a calf, drowned in a fishing net, and the pod broke in three. Now the sardines are few again, and each pod says the others take its fish.

* **Nona's pod** (Mira's own), in the bays of Lošinj. What it thinks of Mira is her reputation (section 7).
* **The cliff pod** of the channel of Osor, light grey, proud and old-fashioned, led by **Vela**. **Ruža**, one of its young, keeps swimming off to see the others.
* **The far pod** of the open sea beyond Susak, darker, scarred, quick, led by **Grom**, whose calf was Mali. **Kiša**, one of its young, is learning to hunt flatfish on the shelf.

This is the arc after the first chapter. Mira is young and no part of the old quarrel, so she can do what nobody else can: earn the trust of all three. With each of the other pods she has a **standing** in five steps (Stranger, Known, Welcome, Trusted, Friend), earned by its missions (Nona's pod is proud of her too: they earn her half as much reputation), which come one after the other and open by her standing: once the first chapter is done (Nona's whistle), Nona tells her the story and sends her to Vela; Vela asks for fish for the old ones, then to bring Ruža home from the far pod's waters; Grom asks her to keep up with his hunters, to guard the far calves from the sharks, and to bring up the net that took Mali. Ruža and Kiša have errands of their own. When both pods trust her, Nona asks her to call all three pods together to hunt the great shoal of sardines off the Srakane, as they did long ago (**The great gathering**). After it the pods are at peace, and some of each swim in the others' waters.

Each dolphin of the pods looks like itself (about a hundred different ones, from thirty models): its body by its pod, age and size, and its skin varied by a shader (lighter or darker, a cape on the back, a mottling, rake marks of old fights, a pink belly).

The screen shows Mira's standing with each pod she has met, under her reputation.

### The other animals

* **Kora**, an old loggerhead turtle who grew up in these waters and knows every seagrass meadow. (Loggerheads hatched in Greece really grow up in the northern Adriatic.)
* **Jegi**, an old conger eel in a cave of the outer coast, who knows the caves.
* **The gulls of Susak**, who see the shoals from above and tell whoever asks (for a fish).
* **The blue sharks**: not characters, but the danger of the open sea.

### The people

* **The yellow boat**: researchers with a sea microphone who count the dolphins and photograph their fins (a fictional team, inspired by the real research around Lošinj). They give missions (find a dolphin they have not seen this year, lead them to a ghost net) and collect the litter Mira brings them.
* **The fishermen of Veli Lošinj and Nerezine**, busy, who throw back the small fish, and whose nets are a danger (section 5).
* **The sailing boats** of the summer, whose bow waves Mira rides, and the **ferries** between the islands: a sloop, a cutter, a ketch, a schooner, a gaff cutter, a racing yacht, a catamaran, a trimaran, a barka with a lateen sail and a dinghy; the car ferries, the coastal steamer, the mail boat, the fast catamaran and the excursion boat, each on a route of its own.
* **The sea remembers** (built): the fishermen and the sailors remember what Mira does, as the city of an open-world game answers its player, but gently. Rescues, bow rides and shows by the boats make them fond; fish snatched right by the fishermen's boat make the fishermen cross (up to three red fish on the screen, which fade by themselves within a few minutes). Fond fishermen toss her a fish when she swims by their boat, cross ones only grumble and keep it; fond sailors cheer her. **The show**: leaps by a boat under way and bow rides one after the other make a combo (10, 20, 30 ... points), always rewarded with experience, the best show kept: a game to play again and again.

## 4. Life in the sea

### Hunger and fish

* **Mira gets hungry.** The hunger is a ring of twelve fish around her portrait in the HUD, the eaten ones faint; full, it lasts about **five minutes** of swimming, less when she swims fast, more when she glides.
* **Hungry, she is slower.** Below a quarter, her speed and her turns drop a little, and the ring blinks. She never stops.
* **Catching fish.** The fish live where real fish live: sea bream and mullet in the seagrass, sardines in shoals in the open sea, garfish near the surface, flatfish on the sand of Susak, the hake in the deep water off the cliffs (the bottlenose dolphins of Lošinj really eat mostly fish of the bottom, like hake and conger). A fish flees when Mira comes near; **a superman close behind it is a lunge**, and the lunge catches it. A shoal parts and swirls around her, and a lunge through its middle catches several. Following a fishing boat, she gets the small fish that are thrown back.
* **Close is enough** (since 2026-12-30): a fish within the reach of a lunge (6 m, more with the lunge steps) is caught by itself, on whichever side, one every 0.6 s (three sardines at once). Before, it needed a superman at the right moment, and the players came close often and caught nothing. A superman still lunges, which helps to come close. A shoal to be herded is not eaten so, and the fishermen are cross only about a fish taken with a superman.
* **The way to the fish.** A small fish on the map marks every ground with fish left to catch, golden where the wanted fish live. When a mission asks for fish or Mira is hungry, a golden arrow with a fish on it points to them, unless the arrow of the mission points there already, and over each wanted fish near her its picture, seen from the side, glows golden: in the deep water the fish itself is hardly to be seen, and the player must know which one it is.
* **The pod helps.** When the ring runs empty, the pod does what dolphins really do: they herd a shoal towards Mira, and she eats her fill. **But her reputation sinks** (section 7): a young dolphin who cannot feed herself is not yet one the others follow. So a hungry player has a choice: hunt now, or be fed and pay for it.
* **Sharing fish.** A caught fish can be brought to Nona or to a calf instead of eaten: reputation for Mira, at the cost of her own hunger.

### Tag

* **Dolphins play.** Young dolphins really chase each other for fun, and Mira's friends invite her ("Tag! You're it!").
* **The rules:** one dolphin is "it", marked by a stream of bubbles. Whoever is it chases the others; **a lunge (a superman) close to another dolphin tags it**, and then that dolphin is it. Whoever is not it flees, banking and turning.
* **A game lasts a minute or two** and ends with everyone leaping together. Tagging and getting away earn experience and a little reputation; how well Mira played decides how much, never whether.
* **The others adapt**, as in every friendly race: they stay just out of reach of a slow player and catch a fast one only now and then. The bots check that a slow player still tags someone (section 16).
* **Tag is the steering game**: fleeing and chasing means banking left and right all the time, the light, steady part of the exercise.

### Sharks

* **Blue sharks** come in from the open sea, towards the calves. (The blue shark is the most common large shark of the Adriatic. Bottlenose dolphins really defend their young against sharks, together, and are known to ram them.) From the shark mission of chapter 1 on, one comes every so often towards the calves at home; never during a story mission, and never while Mira leads calves or anybody else somewhere: the little ones in her care are never in a shark's way, nor is their empty home.
* **Ram them from the side.** A shark is chased off by hitting its flank: a lunge (a superman) when Mira is beside it. The flank shows a soft light when she is in the right place. **Three hits** (fewer with more experience) and the shark turns and swims back to the open sea.
* **Its jaws are in front.** When Mira comes at the shark from the front, or stays in front of it, **it bites**. Never blood, never a wound that shows: a flash, a cry, and Mira flees.
* **Then she must rest.** After a bite, Mira swims by herself to the nearest quiet cove (the player steers, but she will not go back to the shark), and there she **rests for about 30 seconds**: she floats at the surface, breathes slowly, and the pod comes to check on her. The player rests too: the game shows it, calmly ("Mira rests. You rest too."), with the breathing of the dolphin to follow. Then she is well again.
* **The pod helps.** At higher reputation, other dolphins join the fight when Mira whistles, and the sharks leave sooner.
* **A bite costs no reputation** (bravery is respected); only the time of the rest.

### Caves

* **Sea caves** open in the cliffs (the outer coast of Lošinj, the Blue Cave of Biševo, the cave of Odysseus on Mljet). Their mouths are dive spots; inside, the view goes dark, light falls through the mouth and through cracks in the roof, and Mira finds the way by her **sonar**: her clicks light up the walls around her for a moment, as echoes.
* A cave holds something: a sleeping conger, lobsters, a lost thing from a wreck, a pocket of air under the roof where Mira can breathe, a way through to the other side of the cape.
* **Breath** counts in the caves: it lasts 125 s, longer with the Breath step, and the deeper ones open with more experience (section 6). Mira never drowns: when her breath runs low, she turns back by herself, and the way out glows.
* **The sonar view** is strictly black and white: dark everywhere, the walls soft white where the echoes come back from them, nothing behind them. Every superman is a click (and Mira clicks by herself when the player has not for a few seconds): a ring runs out along the passages, a bright front lights the walls it reaches, and they fade; the walls once heard stay faintly, so the player remembers the way. Mira swims up the screen, her breath an arc around her.
* **Diving in is a choice**: Mira dives in when she swims into the mouth with a superman, never when she only glides past along the cliff.
* **A cave is a small maze, never a trap**: a few branches, short dead ends, one thing to find at the end (or the way through), and the light of the mouth always near. In a cave Mira swims slower and cannot leap; she slides along the walls as along a coast.
* **Rock arches** stand in the shallows by the cliffs: Mira swims under them (and round their legs).
* **The passages are wide** (most of them 15 to 20 m from wall to wall, the rooms wider still), so that a child who steers anyhow glides along the middle and touches a wall only now and then.
* **Jegi lives in her cave**: in "Jegi's cave", Mira dives in and finds her curled in the dark at the end of it. **The lost lantern** of the cave of the outer coast is a treasure: Mira takes it in her beak and brings it to the divers of the museum.

### Shipwrecks: saving what was lost

* **The Adriatic is full of wrecks**, from Roman ships with their amphorae to steamships (the *Baron Gautsch*, sunk off Rovinj in 1914, is a real wreck that divers visit). In the game, wrecks lie in every region, some old and grown over, some new after a storm. Each region has two or three, after its history: a Lošinj brig of the captains' island, Roman ships of Kvarner (one with millstones and roof tiles), the *Baron Gautsch* and a broken cargo steamer in Istria, a Venetian galley and a fishing trawler in the Kornati, a steam tug and a work barge off Šibenik, a sailing yacht and a little *gajeta* off Korčula, the Greek ship of Issa, the lighthouse keepers' supply boat and an old seaplane off Vis, a Ragusan carrack off Lokrum and a scattered wreck field off Cavtat. All of them lie near the coast, 6 to 15 m deep, so that the children see them from above (the real *Baron Gautsch* lies 40 m deep far out at sea; in the game it lies off Rovinj at 14 m). Their finds (a porthole, a ship's lantern, a spyglass, a sextant, a Venetian jug, a clay dolphin...) are named when found, with one true sentence about each.
* **Things to save**: an amphora, a ship's bell, an anchor, a sailor's lost box, a child's toy from a sailing boat, the lost camera of the yellow boat. Mira finds them with her sonar and carries one at a time in her beak to whoever lost them, or to the divers of the museum in the nearest town, who keep them for everybody.
* Saving them earns experience and reputation, a page of the pod's book with one true sentence, and sometimes a thank-you from the people ("They're waving at you!").

### Rescues: people in the water

* **Now and then, somebody falls off a boat**: a child from a sailing boat, a fisherman in the bura, a swimmer who swam too far from the beach. A cry and a splash, and an icon at the edge of the screen shows where.
* **Mira helps**: she swims to them, stays beside them so that they can hold on, and pushes them gently to their boat, a buoy or the shore (stories of dolphins helping swimmers are told all over the Mediterranean; the game tells them as stories, not as facts). Their boat comes back, and they wave.
* **Nobody drowns**: the person floats in a life jacket or holds on to something, and if Mira does not come, another boat picks them up after a while. A rescue is a chance to help, never a threat.
* Rescues earn the most reputation of all the things one can do in passing.

### Other dangers, all gentle

* **Jellyfish** (the mauve stinger, *Pelagia noctiluca*): bumping one makes Mira wobble and slow down.
* **Nets** of the fishermen: Mira backs off and must go around, or leap over a floating line. A ghost net (a lost net drifting) is a mission for the yellow boat (section 5).
* **Boats** and their propellers: a boat under way that runs into Mira hurts her so badly that she goes to the veterinarian (as a weever's spines do). She is warned when one comes at her ("Watch out, a boat!"), and can swim out of its way or leap over it; a boat at rest does not hurt her, nor does one while she is talking with somebody. Bow waves, just in front of the bow, are a booster.
* **Weevers** (*riba pauk*, *Trachinus draco*) lie in the sand of the shallows with their black, venomous spines up, as they really do off the beaches of Kvarner. Swimming over one hurts so badly that Mira faints and wakes at the veterinarian's; a warning comes when she nears one, and she can swim round it or leap over it. (The one real danger of the shallows, told gently: the veterinarian is always there.)
* **Why she is at the veterinarian's.** When Mira faints of something (a propeller, a weever, a shark's bite, too many jellyfish), the screen goes dark slowly (4.5 s, not 1.6) and what hurt her turns in a pool of light in the middle (`FaintCard`: the bronze propeller spinning down, the weever with its black spines, the shark, the jellyfish), with what happened in big letters under it and what to do next time in gold ("A boat's propeller cut Mira! Keep away from boats, or leap over them."). The veterinarian says it again while treating her (`Care.CAUSES`).
* **Litter** (plastic bags, bottles) is not a danger but something to pick up (section 9).

### Breathing and diving

* Mira swims at the surface, where the view is best. Over a **dive spot** (a cave mouth, a seagrass meadow with fish, a shoal near the bottom, marked by a ring of bubbles), she dives by herself: the view sinks below the waves, the light falls in shafts, the sea bed comes near, and she comes up again after a while. The player steers as always.
* She surfaces to breathe in the rolling arc of real dolphins, and her blow puffs up as mist. The Breath step of her experience lets her stay down longer (section 6).

## 5. Missions

### A mission opens a region, then the player roams

As in *Baldur's Gate* or *Privateer*: a story mission says what to do and where ("Go to the Kornati and find out why the fish have left Telašćica"). In the region, the player may follow it straight away, or roam: hunt, explore the caves, dive to the wrecks, rescue a swimmer, take errands from whoever has one. The mission waits. Only a few steps of a mission have a clock (a shark at the calves, a person in the water), and those are short and gentle.

### Where missions come from

* **Characters with a mission** have a **shell above them** (a gold shell for a story mission, and for a mission the story waits for: after "Nona's whistle", those of the other pods, until each trusts Mira enough for "The great gathering"; a white one for an errand). Swimming up to them and stopping (no superman for 2 s) starts the conversation.
* **The conversation** is a few short lines in bubbles, with two big answers to pick by lifting the hand on the side of one (the left hand the left one) and keeping it up for five seconds, while the card fills up: "I'll do it!" or "Not now". As in *Bird Dog*, the target is always said plainly ("Find Pipo out in the channel!"), and an arrow at the edge of the screen points to it.
* **Story missions** come in chapters and unlock by **reputation** (section 7): Nona does not send a calf to chase sharks. **Errands** come from anybody, at any time, and are short ("Bring me a mullet from the seagrass"; "Show the yellow boat where the shoal is").
* Mira can carry **one story mission and two errands** at a time (while the story waits for a mission of another pod, that one takes the story's place). They are listed in the pod's book, one button away.

### Kinds of missions

* **Find:** someone lost or something hidden, by listening (an icon at the edge of the screen, bigger and faster as Mira comes nearer, and the sound from the same side). Whoever was found goes home again when the mission is done; only being led to a place to stay (a guide's `stay`) gives somebody a new home.
* **Guide:** someone slower follows Mira; keep close and wait for them.
* **Fetch and deliver:** a fish, a shell, a piece of litter, a message.
* **Save:** bring up a thing from a wreck or a cave, to whoever lost it.
* **Rescue:** a person in the water, back to their boat.
* **Explore:** find the way through a cave, or to a place nobody of the pod has seen.
* **Hunt:** catch a number of fish of a kind, or herd a shoal to the pod. The shoal flees from Mira; the arrow sends her behind it, as seen from the next bend of its way by water (not straight at the place, through a cape), and a shoal pressed against a coast flees along it.
* **Guard:** keep the sharks away from the calves for a while.
* **Show:** lead the yellow boat to a dolphin, a turtle or a ghost net.
* **Tag and races:** win a game against a named rival.

### Chapter 1: The summer of the young

The first chapter takes Mira from a calf to a young dolphin the pod trusts. Each story mission unlocks at a reputation step, and the errands fill the time between.

| # | Mission | From | Reputation | Where | What happens |
|---|---|---|---|---|---|
| 1 | The first stroke | Luna | 1 | The bay of Veli Lošinj | Swim to Nona. Learn the strokes and the glide. *Tutorial.* |
| 2 | Left fin, right fin | Nona | 1 | Around the harbour | Follow Nona around the boats. Learn to bank. |
| 3 | Your first fish | Luna | 2 | The seagrass of Čikat | Catch three mullets with lunges. Learn hunger. |
| 4 | You're it! | Iva and Toni | 2 | The bay | The first game of tag. |
| 5 | Kora's meadow | Kora | 3 | The seagrass near Ilovik | Guide the old turtle to the meadow she can no longer find. |
| 6 | Where is Pipo? | Pipo's mother | 4 | The channel off Veli Lošinj | Find the calf by his whistle. |
| 7 | The yellow boat | The researchers | 4 | Mali Lošinj | Swim beside the boat so that they can photograph Mira's fin. |
| 8 | Bura | Nona | 5 | The channel off Veli Lošinj, to Rovenska | Fetch the calves from the channel and lead them behind the breakwater before the wind. |
| 9 | The first shark | Brko | 6 | Off Unije | A shark circles the calves: ram it from the side. |
| 10 | Jegi's cave | Jegi | 7 | The outer coast | Find the old eel in the caves and bring her message to Kora. |
| 11 | The ghost net | The researchers | 8 | Off Susak | Find the lost net and lead the yellow boat to it before a turtle swims in. |
| 12 | The great shoal | Brko | 9 | The open sea | Lead the hunt: herd a shoal of sardines to the pod with Brko. |
| 13 | Two sharks | Nona | 10 | Off the Srakane | Guard the calves with the young ones of the pod. |
| 14 | Nona's whistle | Nona | 11 | All the islands | Nona is tired. Whistle the pod together from every bay, and lead them home. *Finale.* |

Each mission takes about **three to eight minutes**. The slower dolphin has made 28 story missions, over all the chapters, longer than eight minutes by the estimate of the static checker (the longest about fourteen); whether to shorten them is still to be decided. They follow one another as one story: the friends Mira makes in one help in the next.

Chapter 1 also sends Mira to **Istria and Brijuni** once she is a Wave rider (step 4): Nona's old friend lives there, and the footprints of the dinosaurs on the shore of Brijuni, the lighthouse of Kamenjak and the wreck of the *Baron Gautsch* are there to find.

### Later chapters (to write)

* **Chapter 2: The fish of the Kornati** (reputation 9 to 12): the fish have left Telašćica; Mira follows them through the Kornati to the mouth of the Krka, meets the turtles and the mussel farmers, and finds a ghost net that blocks a channel. The regions of the Kornati and of Šibenik and the Krka.
* **Chapter 3: The far islands** (reputation 12 to 15): a young dolphin from far away, the caves of Biševo and the monk seals of the Bear Cave, a storm with people in the water, the old wrecks of Vis, and in the end the walls of Dubrovnik. Mira becomes the one the pod follows. The regions of Vis and Biševo and of Mljet and Dubrovnik.

### Never stuck

* Without strokes, Mira still drifts on the currents, and a friend comes to show her the way.
* A mission is never failed for good: if the shark wins, the calves have fled to Nona, and Mira can try again after her rest. A lost companion calls and catches up.
* Getting lost on the map is impossible: the arrow always points to the target, and the pod's whistle leads home.

## 6. Experience: faster and more agile

* **Everything Mira does earns experience points:** fish caught, distance swum, games of tag, sharks chased, caves explored, things saved from wrecks, people rescued, missions done, places found for the first time.
* **There is no money.** Experience points and reputation points (section 7) are all that Mira earns: nothing is bought or sold.
* Experience fills a bar; each full bar is a new **experience level** (twenty levels), and each level makes Mira's body stronger, a little at a time:

| Step | What it does |
|---|---|
| **Speed** | A higher top speed. |
| **Agility** | Turns faster and tighter; the bank answers sooner. |
| **Glide** | The speed fades more slowly when the player rests: Mira glides farther. |
| **Leap** | Higher, longer leaps (with the keyboard, they start at a lower speed, too). |
| **Breath** | Longer dives. |
| **Lunge** | Lunges reach farther: fish, tags and rams are easier. |

* Each level raises **speed and agility** a little, and lets the player pick **one of the other four** (on big cards, with who teaches it: "Brko teaches you to lunge").
* **A new player starts slow**, so as not to be lost or overwhelmed. The full speed is 14.56 m/s (`Swimmer.TOP_SPEED`; 11.2 until 2026-12-30, which made the ways too long to swim with real supermans; she turns as fast as before; up to half of the full effort she swims as fast as then, and the rest comes above it: `Swimmer.pace_at`): Mira's top speed is 60 % of it at level 1 (8.7 m/s), 10 % more with each level up to 110 % at level 6 (16.0 m/s), then 2 % a level up to 138 % (20.1 m/s) at level 20 (`Experience.speed_at`). Two players race at 100 % (as at level 5), the same for both. The static checker estimates each mission and checks who Mira must keep up with (stay near, bow ride) at the level the story before gives.
* **The exercise stays the same.** A stronger Mira swims farther on each superman, but the later missions reach farther across the map and the sharks and the rivals grow with her, so the supermans per mission stay in the range of section 12. The balance bots (section 16) check it for every mix of steps. *Why:* a fully grown Mira must not mean a child who no longer moves.
* **Mira grows.** She is drawn bigger and with a stronger tail as her experience grows (calf, young, grown).

## 7. Reputation: fifteen steps

Experience is Mira's body; **reputation is what the pod thinks of her.** It opens the story missions, decides who talks to her, and who comes when she whistles.

| Step | Name | Opens |
|---|---|---|
| 1 | Calf | The bay of Veli Lošinj; Luna and Nona |
| 2 | Little splasher | Tag with Iva and Toni; the seagrass |
| 3 | Fish finder | Kora; errands from the turtles and the gulls |
| 4 | Wave rider | The whole of Lošinj; the yellow boat |
| 5 | Swift fin | Cres and Osor; rescues of people in the water |
| 6 | Brave fin | The first shark; Brko's errands |
| 7 | Cave diver | The caves of the outer coast; Jegi; the wrecks |
| 8 | Helper of the bay | Susak and the open sea to the west |
| 9 | Hunter | The hunts of the pod: herding shoals |
| 10 | Shark chaser | The young ones follow Mira's whistle into a fight |
| 11 | Pathfinder | Every region opened so far; chapter 2 |
| 12 | Friend of the islands | Every animal's errands |
| 13 | Leader of the hunt | Leading the hunts; chapter 3 |
| 14 | Wise fin | The calves follow Mira; the elders ask her advice |
| 15 | Heart of the pod | Nona's place: the whole pod follows Mira's whistle |

* **Reputation points** come from missions (the most), rescues, errands, things saved from wrecks, fish brought to others, sharks chased off, tags won, and calves and turtles helped. Enough points make the next step.
* **Reputation goes down** when **the pod must feed Mira** (section 4), and a little when she leaves a mission half-done to do something else. It can fall back by a step, never below the step of the last story mission done, and what is lost can be earned back.
* **Reputation waits for the story.** It rises no higher than the step the next story mission needs: the pod waits to see how Mira does with Nona's next task. So the steps come with the chapters (the first to 11, the second to 12, the third to 15), and "Heart of the pod" with the finale, however many errands, rescues and games Mira plays meanwhile. **Nothing she earns is lost:** above the step, the points are kept ("+12 kept" beside the full bar, and every toast still says what she earned), and the moment the story goes on they count, so a step or more comes at once. Children must always see a reward.
* **The pod shows it.** At low reputation the others pass by; at high reputation they swim beside Mira, greet her with a whistle, and the calves copy her leaps.

## 8. Looks

* **The dolphin of each player.** A new session begins with making the dolphins (screen 3, section 13), shown live, turning round: its **name** (default Mira, and Niko for the second player), **♀ or ♂** (the texts say she or he, her or him, by it), its **body** (one of six young of the three pods), and its **skin**: light or dark, warm or cool, a darker cape, speckles, the pale rake marks of other dolphins' teeth (scars), a pink belly. "Surprise me!" picks all of it by chance. In the sea the dolphin wears exactly this.
* **The dorsal fin.** At the start, the player chooses the shape of the nick in Mira's dorsal fin (five shapes: smooth, a notch high, a notch low, two notches, the tip bitten off). Researchers really tell dolphins apart by their fins, and in mission 7 the yellow boat photographs it for their catalogue (the photograph appears in the pod's book).
* **Trails.** Some missions give a new trail behind Mira (bubbles, a rainbow spray of the leaps, the glow of the plankton).

## 9. Boosters and things to find

| Thing | Where | What it does |
|---|---|---|
| **Fish** | Everywhere fish live (section 4) | Fill the hunger; experience. |
| **Bow waves** | In front of the sailing boats and the ferries | While Mira stays in the wave, it carries her at full speed without strokes. Real dolphins do this. The rest of choice. |
| **Warm currents** | Glowing streaks along the coasts | A burst of speed for a few seconds, without strokes. |
| **Bubble rings** | Blown by the young dolphins (dolphins really blow them to play) | Through a row of rings: more speed with each. |
| **Gulls diving** | Over the open sea | Show where a hidden shoal is. |
| **Litter** | Bags, bottles, ropes | Carried to the yellow boat; counted in the book ("the sea is cleaner by 37 bags"). |
| **Treasures** | The noble pen shell, a Roman amphora, an old anchor, a seahorse | A page of the pod's book, with one true sentence. |

The boosters lie where they would be in the real sea, and come back after a while; they are not dropped at random (the guidelines: rewards are earned by play).

### The pod's book

The book is the reward that stays: the map of the archipelago, filling in where Mira has swum; a page for every animal and treasure found, painted, with one true sentence ("Bottlenose dolphins call each other by name with their whistle."); the counters (fish, sharks chased, litter, leaps, kilometres of the real sea); Mira's fin photograph; and her reputation and experience.

## 10. Two players

Two children play **a game of their own on the same sea**, not a voyage: the start screen first asks how many play. **One player** goes on to the voyages (new, or go on with one), with experience, reputation and everything saved. **Two players** choose one of two games, then where:

* **A race:** both dolphins start side by side at one of the region's race courses, a countdown, and each swims through the rings in order (each one's next ring glows in the player's colour, and each has an arrow to it). The first through the last ring wins; the other is cheered in too ("Well swum!"), nothing punishes; the wins are counted, and the next race starts on the next course.
* **A mission together:** they choose a mission of the region (the missions played there from start to end) and both work towards its goal; done, they did it together.
* **No experience, no reputation, nothing saved** but their two dolphins (kept for next time, changed with the pencil); nobody offers other missions, no activity starts, no journey leaves the region.
* **They stay in the region of their game:** a dolphin at its edge (or at the start of a migration route) is turned back gently, and a text says that she should not swim too far away from the region.

What follows holds for the two players' game as it held for the voyages of two before it (one pod, never against each other, except in the race).

* **The camera** is split down the middle (the guidelines, 6.6): two mats side by side. The play tests check whether two lying children fit the picture of one webcam (open question 4).
* **The split screen** is **one above the other**, each half the full width (the view to the horizon needs width).
* **How many play is chosen first**, on the start screen: "One player" (1) or "Two players" (2), two big cards with the players' colours, chosen by a click, a finger or the keys 1 and 2. (Before the two players' own game, who swims was chosen before each dive of a voyage, which a friend could join; a voyage is one player's now, and an old voyage of two is swum by its first player, the second dolphin kept.)
* **The camera panel** is split down the middle as well, and made to be looked at: rounded, with a soft shadow; the picture graded a little towards the sea's teal, light rippling over it as under water, a vignette; the halves parted by a line of light that ripples like a water surface, with bubbles rising along it; each half glowing at its rim in its player's colour (brighter in a superman) and tagged with its dolphin's name. Each player's head and hands glow in their colour (soft strokes added onto the picture, crisp cores: the head as a ring, the hands as pearls, arms of light between them); a gold ring round the head fills as the player swims harder; a shaded dolphin fin stands on each hand, and the one on the hand that steers grows and turns gold; two lines stand still over the picture (section 11), each with a dolphin at both ends and its word: the swim line, a thick band, has chevrons that march the way the head is to go, fills behind the head and turns green during a superman, which sets off a burst of rings and sparkles, and the jump line above it turns gold during a jump. A half nobody lies in turns grey, its rim breathes, and a child on a mat lifts chest and arms there: "Niko: lie down here." Without a camera, keycaps show each player's keys.
* **The camera panel never covers a dolphin** (as in Steppe Rescue and Baugenossen): its home is the top right; when a dolphin on the screen comes near it, it glides to the nearest clear spot (the bottom right, else the bottom left; the top left holds the map), and back home once the way has been clear for 1.5 s (`PanelPlace`).
* **Shared:** the mission, the fish counted for it. Each has their own hunger; there is no experience and no reputation in the two players' game.
* **Together is better:** two dolphins herd a shoal much better than one, and two rams from both sides chase a shark off at once. When both stroke within 0.3 s of each other, they leap together (real dolphins do it), and both get a little burst.
* **Cooperation is never slower** than swimming alone; the bots check it (the guidelines, 20).
* **Built so far:** the camera split in halves (the left player swims the upper half of the screen), the second dolphin in the sea with its own look, hunger and experience (it levels up by itself, in turn), the fish it catches counted for the shared missions, the split screen with a chase camera each, and the keys W/A/D and the arrows. So that both stay in one picture of the sea, the second dolphin is carried back when it strays farther than 140 m from Mira. Since built: the choice of who swims, the split camera panel and its moving out of the dolphins' way, the cards of a new level for the second player (in the second player's colour, answered only by them), rams on sharks and tags by the second player, the missions' "near"-steps counting either dolphin, the leap together, two rams from both sides chasing a shark off at once, and two dolphins herding a shoal faster. Then (2026-12-28, TODO.md item 10.1) two players became a game of their own: the race and the mission together, no experience, nothing saved, kept in their region (`TwoPlayerGame`). **Left out:** the bot as a second player (the rule tests check the cooperation instead).

## 11. Controls

### The set-up: lying on the floor

* The player lies **on the belly on a mat, head towards the screen**, the hands resting on the floor and the elbows out to the sides, like the fins of a dolphin.
* **The camera is low**, on the floor or a low stool (20–40 cm high), **about 2 m in front of the head**, looking along the floor. It sees the head and the hands from the front. The screen stands behind the camera, low, so that the player looks at it with her eyes without lifting her chin high.
* *Why not the camera at hip height, as the guidelines say:* the player lies down. From hip height 2.5 m away, a lying child is a small, foreshortened shape; from the floor, the head and the hands are large and their lift is easy to see.

### What the camera sees

* **The head and the two hands** of each player. The YOLOX-Body-Head-Hand detector finds them on a background thread, and `HandMeter` reads the controls from them (`VisionService`, scenes/vision/core/). With two players, each one's head is the biggest in their half of the picture, and their hands are the nearest on each side of it (within 4 heads); a hand on the right of the (not mirrored) picture is the player's left.
* **The unit is the height of the player's head** in the picture (the median of the last 30), so that the size of the child and the distance to the camera do not matter.
* **Robust to a missed head or hand:** one the detector missed counts where it was for a moment (the head 0.5 s, a hand 0.7 s). A hand seen only weakly counts where a hand just was, or once it was found three times (`HandTracker`).
* **A small grey picture for the detector:** 240 pixels wide. The player lies close, so a raised hand is almost as large as the head, and the light of the screen tints it; on a recording (2026-12-30, one adult, in the evening) the detector found 46 of 51 raised hands so, and 24 of 51 in colour at 320 pixels.
* **Only hands of the player's size:** the longer side of a hand is 0.38 to 1.2 head heights. The hands of people in the background are smaller, and do not steer.
* **Each game logs what the vision saw**, to tune the thresholds (`HandSettings`) by it: numbers only, never a picture, and the file stays on the computer (CONTRIBUTING.md, "The camera controls").

### Speed: the head swims

* **A superman** is lifting the chest and the head off the floor (and the legs, if the player wants), and lowering again.
* **How often the head goes all the way up and down is how hard Mira swims** (`HandMeter.Effort`): each time it passes through the swim band (below), upwards or downwards, counts. Up and down again in 2.5 s, about one slow superman, is the full effort; less than one pass in 4 s is none. *Why:* until 2026-12-30 it was the way the head went in all, so that short, jerky movements of the neck swam as well as long ones: 93 % of them were shorter than a fifth of the picture, and they strain the neck. Now a short one does nothing, and only the long, slow one swims.
* **She speeds up slowly**, as far as the effort goes: from drifting to full speed in about 8 s (`Swimmer.boost`, 12 % of the full speed a second). *Why:* a dolphin at full speed at once overwhelmed the players.
* **Then she glides.** When the player rests, the speed fades slowly, to half in about 8 s, down to a slow drift.
* **Rushing gains nothing.** Faster than the full effort is no faster in the sea. *Why:* back extensions done fast and jerky strain the lower back.
* **Mira's tail follows the player's head** (`HandMeter.HeadLift`, `DolphinBody.follow`): up as the head goes up, down as it goes down, measured from where the head was in the last seconds: far enough to be plain to see (2026-12-30: nearly twice as far as before, and twice as quick to follow). When the camera sees nobody, the tail beats by itself.

### The two lines: catching and leaping

* **Two lines over the camera picture** stand still, their middles at the same height for every player: the swim line, a thick **band** around 49 % of the picture from the top, and the jump line at 28 %. The band is half a head's height thick, so that it asks the same of a player near the camera and far from it, but at least 9 % and at most 19 % of the picture. The player moves, or tilts the screen, until the resting head is below the band; so the lines show before the player is seen, too. *Why:* lines which follow the player wander, and nobody knows how high to lift. They are the very thresholds of the controls: the drawn lines and the decisions come from the same numbers (`HandSettings`). Each has a dolphin at both ends (swimming, leaping) and its word ("Swim", "Jump").
* **The swim band**: the head that has come up through all of it is a stroke, the superman that does something. The band fills behind the head, and its far edge, the one to reach, shines. **Near a fish, a dolphin or a shark it is a lunge**: a short dash (15 % of the full speed more for about half a second), which catches, tags or rams. It says yes in a conversation, clicks in a cave, and pushes Mira on a little (4 % of the full speed). The next one counts once the head was back below the whole band. A head that goes up and down without passing through it does not swim.
* **What next?** With no mission running, the screen says what to do next where the missions stand otherwise, with a golden arrow to it (`NextUp`): to whoever has something for Mira (the story first, then the nearest), else on the route to the region where the story or a mission goes on, else to the nearest fish. Near the giver, it says to rest a little, which starts the talk. *Why:* a child did not know what to do once a mission was done.
* **The jump line**, higher: the head above it is a leap out of the water, however fast Mira swims (but not in a cave, while talking or while resting). The next one counts once the head was back below 33 %. With the camera, she leaps only by this line.
* **Holding at the top glides.** While the head stays above the swim band, the speed does not fade (for up to 3 s), and a leap lasts longer.

### Steering: a hand to the head

* **A hand at the height of the head steers to the other side**, as a wing that tips the dolphin over: the right hand up turns left, the left hand up turns right. (The other mapping is the open question 2.)
* **It steers more the higher it is**: from a quarter of a head below the middle of the head on, at 40 % of the full bank, to the full bank a quarter of a head above it. It stops once the hand is 0.45 of a head below.
* **With both hands up, their tilt steers**, away from the higher one: from a roll of 0.15 on (the height difference of the hands over their distance), fully at 0.5. Both level go straight.
* **A hand resting on the floor does nothing**, nor does one the camera does not see.
* **In a conversation**, a hand picks the answer on its own side (the left hand the left one; not as in steering, since it points at a card): the card fills up while the hand is up, and is the answer after five seconds (`Conversation.HOLD`). The head does not confirm, so that no answer is given by accident; on the keyboard, Space does. The card of the break after a night waits for either hand in the same way, with a button that fills up (until 2026-12-30 it waited for the head to come up over the swim line, which never happens while the player sits or stands).
* **Steering is the steady part of the exercise**: hunting, tag and the sharks all ask for turns to both sides, all the time.

### Menus and fallbacks

* In the menus, a hand moves a cursor (a small fish), and holding it still for 3 s presses a button, as in the guidelines. The player can kneel up for the menus, which is a natural rest.
* **Keyboard:** Space (or ↑) is one superman (holding it holds at the top), ← and → bank. How often the supermans come is how hard Mira swims: one every 2.5 s is the full effort. Only here, when the camera sees nobody, a superman leaps by itself once she swims fast enough (55 % of the full speed). Two players: W/A/D and the arrows. **Mouse** in the menus.
* **Esc** saves and goes back to the start screen; twice within three seconds, in the sea or on the loading screen, it ends the game.

## 12. The rhythm of play

* **A session is about fifteen minutes**: two or three missions, the errands and the exploring between them. Then the pod sleeps (or the day ends), and the game suggests a break; it never forbids going on.
* **A mission needs about 10–25 supermans**, in bursts of one to three, with long glides of steering between. These are first guesses for children of seven to ten; the play tests set them (open question 1).
* **Rests are real:** the 30 s rest after a shark bite, the bow rides, the conversations, and the quiet coves where Mira can float and look at the sea bed.

## 13. Screens

1. **The intro**: Mira leaping in front of the cliffs of Lošinj, the title written by the game, Play, the Pod's Book, Settings, How to Play.
2. **The language** (the first time).
3. **The save** (section 14) and, for a new one, how many players and the naming of the dolphins and their fins.
4. **The free space and the set-up**: a picture of the mat, the camera on the floor, and the player lying with elbows out; the game checks that it sees the head and both hands.
5. **The warm-up** (1 min): "the dolphin wakes up": on hands and knees, round and hollow the back slowly (cat and cow), then lie down.
6. **How to Play**: an animation without words: the child lies down, moves the head up and down, and the dolphin swims; lifts the left hand to the head, and the dolphin banks right; lifts the head over the swim line near a fish, and the dolphin catches it.
7. **The sea**, with the pod's book and the map one button away. While it is made, **the loading screen** shows a dolphin that swims across the waves and leaps, a row of bubbles that fill, and what is being made. In its upper half, the story of the three pods (section 3) goes by in six pictures with a line each, a few at each loading, going on at the next where it stopped.
8. **The cool-down** at the end of a session: "the sleeping dolphin" (the child's pose, kneeling with the arms forward, for 30 s), with calm music.

### The view at sea

* **From high above and behind Mira**, looking down at the sea as a gull would see her, turning with her: the waves from above with their foam and the glitter of the sun, the sea bed through the clear water, and the islands, the villages and the boats around and on the horizon.
* **Mira in the lower middle**, the 3D model, its gait from the studies of real dolphins (section 15).
* **The HUD:** Mira's portrait with the ring of fish of her hunger around it, the experience bar and the reputation step in one upper corner; the camera panel (512 × 384, mirrored, the guidelines 10) with a fin drawn on each hand in the other, gliding to a lower corner when a dolphin comes near it; the minimap with the missions, the fishing grounds and the names of the towns, the islands and the bays (the nearest towns off the map, and the place of the mission in gold, at its edge with an arrow: "go to Ilovik" must tell a child where); the arrow to the target, and the golden one to the fish (section 4). **The HUD never covers Mira** (the guidelines 10.1). The lower corners stay free, so that the camera panel can make way there.

## 14. Saving

As in the guidelines (section 13): **voyages** (sessions, one file each, listed on the start screen, the last played first; deleting one asks first), each with its name, one player (an older voyage may keep a second dolphin), each dolphin's name, fin, experience and reputation, the missions done and in progress, the pod's book and its counters, and the place in the sea. Written in quiet moments (after a mission, in a cove, at night), atomically. The two players' own game (section 10) saves nothing but their two dolphins.

## 15. Art and sound

### Art

* **The dolphins are 3D models** (two of the same rig: a detailed one for Mira and anyone near, a light one for the dolphins in the distance), rigged with a chain of bones along the body and one in each flipper (`dev/rig/rig_dolphin.py`). Each dolphin of the pod differs in size, its greys and the nick in its fin.
* **Their movement follows the studies of swimming dolphins** (`scenes/sea/dolphin/dolphin_body.gd`, with its sources): they swim in bouts of strokes and glide straight between them; the flukes beat about a fifth of the body length from peak to peak at every speed, faster means more beats, not bigger ones; the downstroke is the power stroke; the body is stiff in front of the dorsal fin and bends behind it, most at the tail stock, as a short wave; the flukes pitch a quarter of a beat ahead of their heave; in a turn they bank and lower the inside flipper; they hold the flukes still in the air; at the surface they breathe in a rolling arc, with a blow. The tail of a player's dolphin follows the player's head instead while the camera sees it (section 11), with a larger beat, to be seen.
* **The sea from above**: the waves on the surface with their foam and the glitter of the sun, the wakes of the dolphins and the boats, the light patterns (caustics) on the sea bed, the water darkening with depth; underwater in the dives; night with the glowing plankton.
* **The regions in 3D**: the coasts and the sea bed from real map data, scaled down (open question 9), with the cliffs, caves, wrecks and meadows built on it; the towns and their landmarks (the Arena of Pula, the fortress of St. Nicholas, the walls of Dubrovnik) and the harbours as simple, readable shapes.
* **The animals and the boats**, all seen from above and behind and readable from 2 m: bright outlines, clear silhouettes.
* **No faces of real people.** The people on the boats are small and seen from afar.

### Sound

* The sea (waves, the wind of each weather), the splash of each stroke and each leap, the blows of the dolphins, the clicks and the whistles of the pod; CC0 or CC BY 4.0 only, checked by script (the guidelines 15).
* **Nona's whistle**: four notes, the motif of the game; every dolphin of the pod has its own.
* Music in the manner of the klapa songs of the islands (without words), from public-domain tunes, as MIDI rendered with FluidSynth.
* No voices; read-aloud through text to speech, as in the guidelines.

### Languages

English, Croatian and German from the first release (the families who spend their holidays in Kvarner). Every text through `tr()` as whole sentences with named placeholders from the start; the PO files come after the prototype (the guidelines 1). The names of the places are written as the locals write them (Lošinj, Čikat, Osor).

# Exercise and safety

* **The form shown**: lying on the belly on a mat, hands resting on the floor, elbows out; lift the chest a little (a hand's width is plenty), eyes on the floor a little ahead or on the screen, chin not thrown back; hold; lower slowly. The legs may stay on the floor.
* **Slow, small supermans** (section 11): moving the head slowly up and down is enough for full speed, rushing gains nothing, and holding at the top keeps the speed. The aim is about 10–25 per mission (section 12).
* **Rest between them** is built into the play (section 12): long glides of steering, conversations, bow rides, and the real rest after a bite.
* **Warm-up and cool-down** each session (section 13).
* **A session of about fifteen minutes**, then the game suggests a break; it never forbids going on.
* **For the parents** (README and the set-up screen): children with back pain or a back condition should ask a doctor first. The game is not physiotherapy.
* **Auto-pause** when the player leaves the picture or sits up for longer than 3 s outside the menus.

# Software architecture

## 16. Technical outline

As in the guidelines (sections 2–4): Godot 4.6.2 .NET, GL Compatibility, 1920 × 1080; the vision in C# with a Godot-free core and one bridge (`Vision`); the game in GDScript; the rules as classes with `step(dt)` so that bots play them headless.

* **The vision** (built): YOLOX Body-Head-Hand finds the heads and the hands on a background thread (`VisionService`); `HandMeter` (`scenes/vision/core/HandMeter.cs`) turns them into the effort, the strokes, the jumps, the hold, the bank and the lift of the head for the tail (section 11). The body pose (RTMO-t, RTMPose-t, `SwimMeter`) is not run in the game; its code stays for the movement test (section 18).
* **The loading** (built): `SeaMaker` makes the sea on another thread, while the main thread draws the loading screen (`LoadingCover`), so that its dolphin swims on smoothly. With the window hidden or the screen locked, the frames come only about once a second, and the loading nearly stands still.
* **The sea** (to build): a real 3D scene instead of the pseudo-3D track of the first version, since an open sea needs a camera that turns with Mira:
  * `Sea`: the archipelago as a height field of the sea bed and a mesh of the coasts, in tiles, only the near ones loaded; the water surface as a moving shader; the sky and the far islands.
  * `Swimmer` (built): Mira's speed, heading, bank and leap from the effort, the strokes and the bank, with the experience steps.
  * `DolphinBody` (built): the gait, from the studies (section 15); `Dolphin`: a model of the rig with its `DolphinBody`, for Mira and every dolphin of the pod.
  * `Pod`: the other dolphins, each with a simple brain (follow, hunt, play tag, herd, flee, defend), steering like Mira does, so that their movement looks the same.
  * `Shoal`, `Shark`, `Companion` (who follows), `Rival` (who races and plays tag, adapting to the player).
  * `Region`: one open sea, loaded whole, with its places, caves, wrecks and characters; the migration routes between regions.
  * `Cave` (dark, found by sonar, with the breath), `Wreck` (things to save), `Castaway` (a person in the water, and their boat).
  * `Hunger`, `Experience`, `Reputation`: plain rules with `step(dt)` and events, so the bots can play them.
* **The missions are data**, as in *Bird Dog* (its sections 14 and 15): typed Godot resources in `data/` (the regions, the places, the characters, the missions and their steps: `FindStep`, `GuideStep`, `FetchStep`, `HuntStep`, `GuardStep`, `ShowStep`, `TagStep`, `SaveStep`, `RescueStep`, `ExploreStep`); a runner that knows no mission; a validator that plays every mission with bots before anybody else does.
* **The tests**: the meters on recordings of children lying down (with consent); every mission finishable without strokes beyond the drift and with a clumsy steerer; the balance bots count the supermans per mission for players who do few, typical and many, and every mix of experience steps (section 12: 10–25); a hungry, slow player is never stuck; tag and the sharks are winnable for the slowest player.

## 17. What we dropped, and why (departures from the guidelines and the old design)

* **The journey from Pula to Greece in fifty levels** along fixed streams → **open regions of the Croatian Adriatic**, each opened by a mission and then roamed freely, as in *Baldur's Gate* and *Privateer*, with missions from the characters, as in *Bird Dog*: a sea to explore is a better reason to come back than a list of levels, and one country's coast can be done well.
* **Ducats and boosters to buy** (as in *Bird Dog*) → **no currency**: dolphins earn only experience points and reputation points.
* **The pseudo-3D stream track** → **a 3D sea**, since an open sea needs a camera that turns; the rigged dolphin and its gait were made for this.
* **"No violence"** → **sharks chased off by ramming**, never killed, no blood, a bite only means a rest (pillar 5). Dolphins really defend their calves this way, and children love a brave hero.
* **Growths picked after every level** → **experience** (speed and agility with every level, plus a chosen step) and **reputation** (fifteen steps, the pod's trust), because in an open world there are no levels to end.
* **The camera at hip height** → on the floor, because the player lies down (section 11).
* **Checkpoint timers** → none; and no game over.
* **A race between the two players** → swimming together (section 10); since 2026-12-28 the two players' own game has a race again, as one of its two games, kind to whoever comes second.
* **The split screen side by side** → **one above the other**, since the view to the horizon needs width.
* **"Moving and steering are exclusive"** (the guidelines 20) → here they combine, because the head swims and the hands steer.

## 18. Where we are

### The movement test

**Built (as a development tool):** `dev/movement/movement_test.py` (see CONTRIBUTING.md) shows the pose, the lift, the strokes, the speed and the bank live, logs the poses as JSONL (numbers only; with `--frames` also the video, only with consent) into the git-ignored `recordings/`, and replays a log with other thresholds.

**First findings** (two short recordings of one adult, 2026-12-05, camera on the floor close to the head, on a busy laptop):

* **The pose works lying down.** RTMO and RTMPose-t followed the player in every frame once they lay down; the shoulders were confident (0.6), the elbows less (0.3–0.5), and the elbow on the floor was often out of the picture.
* **The shoulders lift 0.18–0.25 shoulder widths** in a superman: the stroke threshold is now 0.15 (from 0.3).
* **Steering lifts the middle of the shoulders as much as a superman**, so the lift is taken from the **lower** shoulder: then no bank was counted as a stroke, and every superman was.
* **The roll of the shoulders and the elbows** reached ±0.5 in a bank and stayed within ±0.1 in a superman: a clear signal.
* **YOLOX finds the head in every frame, but the hands at the temples rarely** (none in 62% of the frames, both in 12%). The head lifts more than the shoulders and agreed with them on most supermans; it is the fallback for the lift.
* **Re-baseline**: walking to the mat looked like a huge lift; a "lift" held for over 5 s, or a change of the unit by 30%, now resets the resting height.
* All three models together took 40–110 ms a frame (6–13 fps) on a laptop under load; the game must run the pose and YOLOX on background threads.

### The open sea (built, 2026-12-20)

The stream track of the first version and its three levels are gone; `scenes/sea/` is the home region in 3D, played freely, with the missions of chapter 1 (run it as in CONTRIBUTING.md).

* **The region** of Lošinj and Cres from the coastline of OpenStreetMap, scaled down eight times (`dev/map/make_region.py`, `data/regions/losinj/`): the islands rise from their coasts with pines, maquis and the towns, whose waterfronts and churches are rebuilt from the buildings of OpenStreetMap (`dev/map/make_towns.py`); the sea is turquoise over the sand of the bays and deep blue in the open, with foam along the coasts, the sea bed with its seagrass and caustics below, and a map in the HUD.
* **The rules** (`scenes/rules/`, all headless): `Swimmer` with a free heading (the slow build-up by the effort, the lunge, the glide, the hold, the bank and the leap; she slides along the coast and is never stuck), `Hunger` (about five minutes; the pod feeds her and her reputation sinks), `Experience` (twenty levels, each faster and more agile, and a card to pick glide, leap, breath or lunge, two at a time, by lifting a hand and a superman), `Reputation` (the fifteen steps, the floor of the last story mission), the fish and their shoals (a superman near a fish is a lunge), `TagGame` (the others adapt to Mira's speed), the sharks (rammed from the side, three hits; the jaws in front bite, and Mira flees to a cove and rests 30 s with the player), rescues of a child fallen off a sailing boat, bow waves, litter and treasures for the pod's book, conversations with an offer and two answers.
* **The missions are data** (`data/missions/`, typed resources, as in *Bird Dog*): the fourteen missions of chapter 1 and seven errands, made of the steps `SwimToStep`, `FollowStep`, `HuntStep`, `TagStep`, `GuideStep`, `FindStep`, `StayNearStep`, `GuardStep`, `CollectStep`, `GatherStep` and `HerdStep`; a gold shell over whoever has a story mission, a white one for an errand; one story mission and two errands at a time.
* **The bot** plays the whole story headless, in parts side by side (`dev/missions/play_missions.gd`, a CI step), and counts the supermans of each mission.
* **Saving**: each voyage in its own file in `user://sessions/`, after each mission, rest and level. The voyage is saved after a mission, a rest and a level, every 15 seconds, and whenever the player leaves the sea or closes the game (`Sea.save_voyage`).
* **The coasts never hurt** (as in *Bird Dog*): Mira slides along the coast, keeping the speed which goes along it; only head-on she bumps back a little and turns. She never touches the land (checked at 4 m, `dev/rules/test_coast.gd`). The animals and boats steer clear of each other and of Mira, looking three seconds ahead, and never pass through anybody; a shark going for Mira and the "it" of tag do not avoid her.
* **The look at 30 frames a second** on a weak integrated card: a haze of a summer morning from 220 m, nothing drawn past 800 m, a haze in the water too, out of which the fish, the plants and the animals come as they get nearer instead of being there all at once (`sea_fog.gdshaderinc`), the land in tiles, cheap shaders for the sea; the griffon vultures circle over the cliffs of Cres; Kora, Jegi, the blue shark, the gulls, the yellow research boat, the fishing boat and six kinds of fish (mullet, sea bream, sardine, garfish, flatfish, hake) have their models; every fish has its own shade and mottling, and its body waves as it swims.
* **Oki the shy octopus** lives in the rocks north of the harbour (Jegi tells Mira about Oki). Oki turns pale and hides from a dolphin who rushes in and talks only to one who comes slowly; Oki's errand "Something shiny for Oki" asks for two shiny things from the bay of Čikat.
* **The small life of the sea**: blooms of mauve stingers whose tentacles flow in the water (a small simulation of the water around the beating bell and in Mira's wake; they sting her if she swims into them); seahorses and noble pen shells in the meadows; lobsters walking on their ten legs on the rocky floor and fleeing backward with a flip of the tail; colonies of sea fans, red, purple and yellow, on the cliffs, no two alike.
* **The coast is rugged** rather than a line: a rocky shore with a ragged edge (coves and points) and a cliff with ledges and overhangs dropping into the sea, some 14,000 boulders of six broken shapes along it, the cliffs and the rocks in a scanned limestone with lichen, the dark band of the spray, the wet shine, algae and foam; the land in scanned stony ground, grass and maquis and bare karst, blended by slope, height and the distance to the coast. The edges are smoothed (2x MSAA) while the frame rate allows.
* **The test scenes** (`scenes/tests/`, with a menu, as in *Bird Dog*) start the sea in front of each thing worth looking at, instead of options on the command line.
* **The day and the weather** (built 2026-12-23; `Weather` in `scenes/rules/weather.gd`, the look in `WeatherView` and `NightLights`): a day passes in twenty minutes, fifteen of them in daylight and five of night (the night is shorter, so that most of the play is in the light); a new voyage starts at 09:22. The sun rises in the east, stands in the south at noon (62° high) and sets in the west through a golden evening; at night the moon lights the sea from the south-south-west, the stars come out, the towns light their windows and the lamps of their waterfronts (each with its wavering streak on the water), the lighthouses sweep their beams over the sea, the boats show their red, green and white lights and the motor boats a pool of light ahead, and the plankton glows where Mira swims and flares at each superman, and in the surf. The free weather changes every quarter of a day: calm mostly, a bura or a jugo in about one quarter in eight each, never on the first day; it comes and goes in about forty seconds, and the pod announces it ("The bura is coming. Stay near the coast!"), as it announces the evening. The **bura** blows clear and cold from the north-east, the sea dark with gusts and white with small crests and streaks of spray, and it **pushes Mira downwind** (0.3 m/s at full strength in the open, in gusts; a tenth to a half of it in the lee of land 15 to 60 m upwind; never onto the land); the **jugo** is grey, with a long swell rolling in from the south, rain over the screen and a closer haze, and pushes nobody. A mission brings its weather while it runs (`Mission.weather`): "Bura" the bura, "The long swell" the jugo, and "The glowing sea" brings the night on in about twenty seconds and holds it until the mission is done. In the murk of the jugo and at night, the water clears a little round Mira, so that the player always sees her. The HUD shows the sun or the moon in the corner of the map, and the wind with an arrow. The time and the weather are saved. In the spirit of the old top-down games (*GTA 2*), the night is lit by its lights rather than made black.
* **The shoals school** as boids, and fright spreads through a shoal like a wave when Mira comes: it bursts apart to the sides of her path and closes behind her, which makes the hunt a chase rather than a pick.

**Departures, for now:** the places of the missions were moved nearer to Veli Lošinj than in the table of chapter 1 (the bura shelter behind the breakwater of Rovenska, by Veli Lošinj, with the calves fetched from the channel 400 m out, instead of Osor (Krivica, tried first, is 1.7 km by water), the first shark and Pipo in the channel off Veli Lošinj instead of off Unije and near Ilovik (what counts is the way by water: Čikat, round the island, is 2.2 km from Veli Lošinj, the channel 400 m), the great shoal herded to the mouth of the harbour of Veli Lošinj, the ghost net off the south cape instead of off Susak), since at a scale of 1:8 the far islands are 3 to 5 km of swimming away and a mission should take three to eight minutes; the story missions of chapter 1 give more reputation from "Bura" on (33 to 60 points), so that one errand or so between them, not an hour of them, opens the next; Kora gives "Jegi's cave", since Mira must find Jegi first; Pipo's mother is Mara, and the calves are Pipo, Lina and Dino.

### Istria and Brijuni, and the journeys (built, 2026-12-23)

* **The region** `istria` from the coastline of OpenStreetMap, scaled down twelve times (not eight: its places lie farther apart than Lošinj's), from Rovinj and the Lim channel to Cape Kamenjak and Porer: the Brijuni with their harbour, Fažana opposite, the harbour of Pula with the Arena on its hill, the fort of Verudela, the fishing villages of Banjole and Volme on the bay of Paltana, Medulin, Rovinj with the bell tower of St Euphemia, the mussel farm of Lim, the buoy over the wreck of the *Baron Gautsch*, the dinosaur footprints on the shore of Veli Brijun, the lighthouses of Porer, Kamenjak, Rovinj and the Brijuni. The towns are rebuilt from the buildings of OpenStreetMap with the made Istrian houses (Rovinj and Pula of the tall town houses, the villages lower, with some of Lošinj's village houses behind); the Arena, St Euphemia, the footprints and the farm are made models (the *sights* of a region). Its people: Jadra (an old dolphin of the Brijuni, Nona's friend) and her pod, Perla the young loggerhead, the turtle hospital of Verudela, Bepo the fisherman of Banjole in his wooden pasara, the divers of Rovinj, the mussel farmer of Lim, the boat of the Brijuni, a fishing boat, two sailing boats and a ferry.
* **The ten errands of Istria** (50–59), a chain from Nona's old friend (50), which opens Istria, to Jadra's story (58), which takes Jadra's whistle home to Nona. The bot plays each in one to five and a half minutes from the offer (`play_mission.gd`, typical pace).
* **Banjole and Volme** (2026-12-24): Bepo's floats (Bepo's net lost its floats in front of Banjole: Mira brings them back to his boat) and Perla in the bay of Volme (the turtle hospital hears that Perla swims round and round in the little harbour of Volme: Mira finds her and leads her back), two errands after the chain of Nona's old friend and Perla's tag.
* **The journeys**: a step in a region not loaded is "away", and the arrow points to the start of the old route there (in Lošinj north-east of Veli Lošinj, in Istria south of the Brijuni); swimming into it, Mira swims the route: the screen fades to deep blue with its name ("The old route to Istria and Brijuni") for about a second, the loading screen shows its dolphin while the next region is made, and she comes out at the start of the route back, in the other region, with everything kept (the missions and their steps, the reputation, the time of day, the homes that missions moved). A region once opened stays open. The routes start near the action, not at the edges of the regions.
* **The tables of a region are data** (`region.tres`): its towns with their piers, its lighthouses, its sights and its exits, instead of Lošinj's tables in the code.

**Departures, for now:** the routes between the regions start near the places of the missions, not at the edges of the regions, and the way between them is a fade rather than a swim (a long swim would be minutes of nothing for a child); the race to Porer starts at Verudela, not in the harbour of Pula (from Pula it is 1 km more); the bream of Lim are herded out of the mouth of the channel to the open sea (the channel is some 30 m wide at 1:12, too narrow for a shoal to pass Mira); Jadra shows Mira round the big island to the footprints (a mission of half a minute otherwise); the turtle hospital is by Verudela; the bay of Paltana, the harbour that Banjole and Volme share, is some 25 m wide at 1:12 with a mouth of 16 m, and is widened to a harbour of some 50 m with a mouth of some 35 m (along the cells of the way by water), so that Mira can swim into Volme and the way by water can bring her out again.

### The Kornati (built, 2026-12-23)

* **The region** `kornati` from the coastline of OpenStreetMap at 1:12, from Sali and the bay of Telašćica on Dugi otok to Ravni Žakan: the cliffs of Telašćica, the salt lake Mir behind its ridge, the passage of Mala Proversa, Žut, Levrnaka, the crowns of Mana, Vrulje and the long channel of Kornat, Piškera, Lavsa. Sali is rebuilt from the buildings of OpenStreetMap with the made Dalmatian stone houses. Its people: the Kornati pod (Stina, who leads it, her daughter Zora, her son Bodo and the calf Iskra), old Kirnja the grouper in the cracks of the cliffs, Vranka the shag, the green boat of the rangers, Šime and his old fishing boat, Lada the young turtle, a tuna, the listening buoy, the ghost net across Mala Proversa (until the divers cut it), the sponge divers of Krapanj (who come when they are called), two sailing boats and a fishing boat. A cave under the cliffs of Telašćica holds the fishermen's old lamp.
* **The missions of the Kornati**, the story missions 15 to 28 and 36 to 44 of chapter 2 (MISSIONS.md 68 to 89 and 102 to 121): from "News from the south", which sends Mira south, through the empty bay, Kirnja's riddle, the crowns, the bura (inside or outside, a choice), the race of Sali and Lada, to the net in the passage, the divers, the shoal led home, the feast of Telašćica and home to Nona; the Kornati pod's own missions (its whistle, fish for its mothers, its calves, Zora and Stina going north to Lošinj, a friend of the Kornati) and the errands.
* **Visitors**: a character of a region may be there only from a mission on (`CharacterData.after`, while it runs and after) and until another is done (`until`): the divers come to Sali for the net, the net goes once it is cut, and Zora and Stina are in Lošinj only while Mira leads them there (`Visitors`).

### Šibenik and the Krka (built, 2026-12-23)

* **The region** `sibenik` from the coastline of OpenStreetMap at 1:8 (it is small), from the fortress of St Nicholas at the mouth of the narrow channel of St Anthony to the town of Šibenik, the mouth of the Krka with its mussel farm and the head of the bay, the islands of Zlarin, Prvić and Krapanj, and past Brodarica and Krapanj the long bay of Grebaštica with its village along the narrow inner arm. The towns (Šibenik, Zlarin, Prvić Luka, Krapanj, Grebaštica) are the made Dalmatian stone houses; the fortress, the cathedral of St James and the mussel farm are made models. Its people: the Kornati pod, who followed the fish (Stina, Zora, Bodo, by Prvić and the fortress), Vranka, Lada (by the river mouth), the mussel farmer, the sponge divers of Krapanj, the ferry of Šibenik through the channel, a sailing boat, and Nina of Grebaštica, who fishes with her grandfather out before the bay. A coral cave runs through a cape of Zlarin.
* **The missions of Šibenik**, the story missions 29 to 35 (MISSIONS.md 90 to 98) and the errands 96, 99 to 101 and 118: following Vranka's shadow to the fortress, the channel with its ferries, the mussel farmers and their bream, Lada in the ropes, the hungry ones (the shoal to the Kornati pod or to Vranka's chicks, a choice), the sponge divers' helmet, the coral of Zlarin, Bodo up the river (now, or at dusk, a choice) and what comes of it; and Dolphins in Grebaštica (2026-12-24): Nina's grandfather says that dolphins once swam into the bay, and nobody believes him, so Mira swims in beside Nina's boat, leaps before the village, and shows the children on the shore the seahorses of the bay.

**Departures, for now (the Kornati and Šibenik):** at 1:12 the narrow passages are a few metres wide, too narrow for the way by water, so they are widened (Mala Proversa, the channel of St Anthony; `"open"` in `make_region.py`), a thin tongue of land and its creek at the head of Telašćica are rounded off (a trap for whoever swims in), two islets in the mouth of Telašćica are left out, and creeks and capes narrower than 12 m go (`"pinch"`): a swimmer could not turn in them, and a thin cape lay between the samples of the way's grid; the places were chosen by the way by water, so some missions are elsewhere than in MISSIONS.md: the green boat is at Levrnaka and Stina sends Mira to it, the whistle goes across the bay, through Mala Proversa to Sali, the shags hunt by Levrnaka and Vranka's chicks eat at Vrulje, the way through the islands is Levrnaka and Vrulje, the mothers' fish are caught by Levrnaka, the calves of the bura are gathered by Mala Proversa, near Sali (from Žut the lead took twelve minutes), and Šime's litter is by Žut, the race goes from Sali to Mala Proversa, Zora's salt lake goes on round to the cliffs, Lada is found by Piškera, and Mira finds the jellyfish by Lavsa for her and swims back to tell her how to eat them (a turtle is too slow to lead or follow so far), the mask sank by Piškera, Šime's grandson falls in at Mala Proversa, the tuna's way ends at Levrnaka, Zora's tag is by the salt lake, and "News from the south" ends at the gull (the next story mission is Nona's anyway); the long swim south starts with Ilovik; Zora goes north to Veli Lošinj, not to Osor; Šime's boat and the divers wait out of the harbour of Sali (in it, the piers are in the way); the head of the bay of the Krka stands for Prukljan (the coastline of OpenStreetMap ends there); the missions bring their weather (the bura of the Kornati, the night of the glowing river). At Šibenik: Mira swims to Ravni Žakan on her own under Vranka (a shag flies too fast to follow), and on through the fortress channel up to the head of the bay and back to Vranka; the bream are herded from the mussel farm to the river mouth (not to the town: herding in the narrow bay is slow); Lada is taken down the channel to the fortress; the sponge divers' helmet sank off Zlarin and the farm's floats drift in the channel; the shoal of "The hungry ones" is herded from the open strait by Zlarin to the cape of Zlarin, where the Kornati pod waits, not to Prvić (out of the bay of Zlarin, or round its cape to Prvić, it would not go); the coral cave of Zlarin ends in the cave (Krapanj is far); "The net in the passage" begins at Levrnaka, the shoals' way home; in "The shags watch" Lada swims home by herself once found, and Mira tells Vranka; in "The way is open" the shoal waits east of Mala Proversa, not by Žut, and is herded to its door, and goes through by itself (a shoal is not herded through a strait that narrow, nor out of the bay of Žut). A giver who lives in two regions offers each region's errands only there (`Mission.region`). The box of Šibenik was widened round its middle to take in the bay of Grebaštica (by whole cells of the way by water, so that the old ways stay as they were); the region is 2.6 by 2.7 km now.

### Vis and Biševo, Dubrovnik and Mljet: chapter 3 (built, 2026-12-24)

* **The region** `vis` from the coastline of OpenStreetMap at 1:12: Komiža with the tower of its harbour, Vis town and the ruins of Issa, the cove of Stiniva in its cliffs, Biševo with the Blue Cave (in at its mouth under the water, out at the other) and the Bear Cave (Medi in the middle, a beach with air at its end), Ravnik with the Green Cave (a dead end, the lobsters at its end under the hole in its roof), the black islet of Brusnik, Svetac with its falcons and Palagruža with its lighthouse. Komiža and Vis are the made Dalmatian stone houses, the tower of Komiža a made model. Its people: Val the striped dolphin (from "The way south") and his family (from "Val's family"), the pod of the far islands (Bonaca, who leads it, her son Pero and the calf Galeb), Medi the monk seal, Sokolica the falcon, the falkuša of Komiža, the boatmen of the Blue Cave, the divers of Vis, the kayaks, the tour boat, the yellow boat (from "Medi's fish", for its summer count), a devil ray, a sunfish, a fin whale, a sailing boat, a fishing boat and the ferry.
* **The region** `dubrovnik` at 1:12, from Mljet to Cavtat: Pomena, the channel of Soline into the great lake with the monastery of St Mary on its islet, the cave of Odysseus (a dead end, with air under the hole in its roof), the oyster lines in the channel of Ston, Lopud with its sandy bay, Lokrum, the walls of Dubrovnik and Lovrijenac over the old harbour, Gruž with its cruise ship, Cavtat. Its towns are the made Dalmatian stone houses; the walls (made as the whole walled town, drawn 70 m long to fit the land by the old harbour), Lovrijenac, the monastery and the oyster lines are made models. Its people: Pero, Bonaca (from "The big ship", to fetch Pero), the rangers of Mljet, the oyster farmer and a young loggerhead in his lines, the carrack, the kayaks, the harbour pilot, the cruise ship, Murina the moray under the walls, the gull of Susak (from "Pero in the harbour"), the ferry of the islands, a sailing boat and a fishing boat.
* **The missions of chapter 3**, the story missions 45 to 82 (MISSIONS.md 122 to 187), the pod of the far islands' own five missions and the errands, to "The peace of the pods" (188): Val in the open sea of Lošinj, the way south (through the Kornati: the route to Vis starts beside the one to Lošinj), the falkuša, Brusnik, Bonaca, the Blue Cave, Medi and her secret (told to the yellow boat, or kept: a choice), the wrecks of Issa, the falcons, Val's family (Val goes, or stays the summer: a choice), the jugo (the fisherman or the kayaks first: a choice), Palagruža, Pero after the ships to Mljet, the lakes, the cave of Odysseus, Ston, the carrack, the kayaks under the walls, Pero in the harbour, Lokrum, the big ship, the walls of Dubrovnik, then home: Nona's call, the calves, Jadra comes south, the winter sardines, the elders' quarrel (by days or by places: a choice), the great hunt that makes Mira the heart of the pod, and the summer route (home or south: a choice). The story waits in the region of the giver of the next mission: in Dubrovnik the gull brings Nona's call, and the way home runs through Vis and the Kornati.
* **A character found in a cave** (`CaveStep.character`, the find `character` of a cave): Medi breathes in the dark of the Bear Cave, as Jegi lies in hers.

**Departures, for now (Vis and Dubrovnik):** Svetac and Brusnik are set down some 11 km nearer Komiža, and Palagruža (in the middle of the Adriatic, 60 km away) south-east of Biševo, so that a mission there takes minutes; the sea of Vis is cut wider than its islands to the east and west (the middle stays where it was), so that the east end of Vis and Ravnik are not at its edge; the head of the bay of Mali Ston opens out of the region, so the oyster lines and their farmer are in the channel of Ston (the place keeps its id `mali_ston_bay`); the channel of Soline, a few metres wide at 1:12, is cut some 70 m wide, and the harbour of Gruž some 60 m (the way by water keeps 14 m from the coast on a grid of 16 m); the islet of St Mary is a rock in the middle of the great lake and the small lake is left out; the caves are placed where the coast is straight and the sea open in front of the mouth (a mouth in a corner of the coast, the bot swims past it): the Green Cave and the cave of Odysseus are dead ends, not ways through; the falkuša sails from the mouth of the harbour of Komiža (in it, the piers are in the way); the routes to the other regions start off the ways of the missions: north-west of Komiža to the Kornati, south-east of Ravnik to Dubrovnik, in the open sea between Mljet and the Elafiti to Vis (halfway between Pomena and Dubrovnik); the striped stranger is found by the south cape of Lošinj and hunts in the sea east of it; Val's guide ends at Komiža, where Val is waiting (Mira leads him by the journey itself); the falkuša's fishermen are met at sea off Komiža; the hake of "The quiet line" are by Svetac; the divers wait by Ravnik, the kayaks by Lokrum and the rangers at Soline; Bonaca's test herds the sardines from west of Komiža into its bay, and "Keep up with Bonaca" goes out round Ravnik and back (round the whole island is 4.5 km); "Pero leads the hunt" starts off Stiniva (from the open sea round the cliffs of Vis a shoal does not go); the carrack waits moored in the old harbour and sails round Lokrum when Mira comes, the bow ride on its way home; the cruise ship and the ferry keep out of the narrow harbour of Gruž; Pero waits by the old harbour for "Lokrum"; the dolphins of "The walls of Dubrovnik" are called from Lokrum, the sea off the old town and Cavtat; back in Lošinj, which is large at 1:8, the missions are moved nearer each other: the calves learn by Kora's meadow at Ilovik, Jadra waits there, Nona comes to meet Mira by Ilovik for "Nona's call", Kora sends her from the meadow to the winter sardines, which are by the Srakane (without the swim back to Nona), Vela and Grom come south to Čikat and Krivica for the quarrel (and live there from then on), the pods' days herd along the outer coast, to the octopus rocks and on into the bay of Čikat, the sharks are guarded off the outer coast, Vela's song is along it, Grom's calves play in the open water north of Susak (`susak_north`), the pods are whistled from Čikat, the octopus rocks, Krivica and the south cape to the outer coast for the great hunt (to the octopus rocks), and the calves of the peace come from Krivica, the south cape and Veli Lošinj; the dentex of Brusnik is a tinted shape until it has a model; Val is drawn as a grey dolphin (the striped dolphin is not rigged yet), and his family is one dolphin; Val does not come north with "Val stays" (a character in a region by a flag is not built: `CharacterData.requires_flags`), and the striped dolphins do not swim in the great hunt yet. The route out of Dubrovnik to the north-west leads straight to the Kornati as well as to Vis (two routes side by side), so that going home past Vis is a fade, not a swim across it.

### Korčula (built, 2026-12-26)

* **The region** `korcula` from the coastline of OpenStreetMap at 1:12, its own small region between Vis and Dubrovnik (some 4.5 km by 1.1 km of the game; widening the Dubrovnik map westward instead would have made it some 9 km wide): Korčula town on its peninsula, Badija with its Franciscan monastery and the islets before it (Vrnik of the stonemasons), Lumbarda and the sandy beach of Pržina, Vela Luka at the head of its long bay with the islet of Ošjak, Proizd off the west cape, and the channel to Orebić and Viganj on Pelješac (the mainland, closed round the box). Its towns (Korčula, Lumbarda, Vela Luka, Orebić) are laid out from OpenStreetMap with Lošinj's houses.
* **The journeys:** the route to Vis starts west of Proizd, the route to Dubrovnik south-east of Lumbarda; Vis's route to Korčula starts east of Ravnik, beside its route to Dubrovnik, and Dubrovnik's north-west of Pomena. The direct route between Vis and Dubrovnik stays: a journey goes through Korčula only to Korčula.
* **The errands** 204 to 211 (MISSIONS.md, "Korčula: beyond the plan"), opened by the rangers of Mljet after "Pero follows the ships": Maestral, an old dolphin alone in the channel, and his ride on the little ferry of Orebić and his round of the islets; the windsurfers of Viganj; Kate's deer of Badija; the chisels of Vrnik; the Greek amphorae of Pržina; the young turtle of Proizd led into the bay of Vela Luka.

**Departures, for now (Korčula):** the old town of Korčula is built of its own made houses (tall golden stone houses, two round towers of its walls where OpenStreetMap has them) with some Dalmatian ones among them, St Mark's cathedral and Badija's monastery are made models, as sights; the deer of Badija are told, not drawn; Ante of Vela Luka waits by Ošjak, since the head of the bay is some 40 m wide at 1:12; Maestral is a pod of one (`pod = "korcula"` without a home of its own, as Jadra's).

**Not built yet:** the dives (Mira dives into the caves at their mouths, but nowhere else yet), the houses and landmarks of the towns of Istria, the Kornati, Šibenik, Vis and Dubrovnik, the route shown on the map, the auto-pause, the screens around the sea (intro, set-up, warm-up, cool-down, the pod's book), Nona's four-note whistle and a whistle of its own for each dolphin of the pod (one recorded whistle stands for all), the blows of the dolphins, the translations; Oki is a simple shape until its model exists (CONTRIBUTING.md, "The models").

**Next:** play-test the open sea on the floor with the camera (the speed, the glide and the turn at this scale; the supermans per mission); the models of Kora, the shark and the boats; the caves and the dives; the screens of the start and the end of a session.

## 19. Open questions

1. **The number of supermans** per mission and per session (section 12): 10–25 per mission is a guess. Ask a physiotherapist, and measure on the play tests how many children do before their form breaks down.
2. **The bank**: does lifting the left hand turn right (tipping over to the other side, as now) or left (pointing with the hand)?
3. **Does the detector find the hands** of a child lying face down well enough to steer, and do the thresholds of section 11 fit children? The vision logs of the play tests tell.
4. **Two players** on two mats side by side: do both fit in the picture of one webcam on the floor?
5. **The screen**: a laptop on the floor, or a TV? How low must it be for the neck to stay neutral?
6. **The facts**: reviewed by a marine biologist (the dolphins of Lošinj, what they eat, how they treat sharks, the turtles, the seagrass) and by locals for the places.
7. **The sharks**: does ramming feel brave and fun to children of seven, or too rough? Play-test with parents watching. The fallback is chasing the sharks off by surrounding them as a pod, without contact.
8. **A seated or kneeling variant** for children who cannot lie on the belly: the same lift and bank from a kneeling "bird dog" position?
9. **The map data**: the coastline and the depths of the archipelago from open data (e.g., OpenStreetMap for the coasts, EMODnet for the depths); check their licences and attributions, and the scale (about 1:8) that makes the crossings about a minute.
10. **Performance**: a 3D archipelago with a pod of twenty animated dolphins on a school laptop with GL Compatibility. Prototype early, with the far model and fewer dolphins as the fallbacks.
11. **How many regions** in the first release: the home region and Istria (chapter 1) first, the others with their chapters?
