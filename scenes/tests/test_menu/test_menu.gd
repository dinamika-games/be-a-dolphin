extends Control

## List all the test scenes, which show the parts of the game on their own,
## and start the chosen one in a window of its own (with the same command-line
## options, e.g., --no-camera), so that Esc there comes back here.
##
## Start with:
##
##   $GODOT --path . scenes/tests/test_menu/test_menu.tscn

## The test scenes: the title, what they show, and the scene (in scenes/).
const TESTS := [
    ["Start", "Sessions and dolphins (test saves)", "tests/start_test/start_test.tscn"],
    ["Voyage", "Go on with the last session", "sea/sea.tscn"],
    ["Two players", "The split screen (not saved)", "tests/sea_test/two_players_test.tscn"],
    ["New voyage", "From the first stroke (not saved)", "tests/sea_test/new_voyage_test.tscn"],
    ["Autopilot", "The bot plays", "tests/sea_test/autopilot_test.tscn"],
    ["Jellyfish", "A bloom of mauve stingers", "tests/sea_test/jellyfish_test.tscn"],
    ["Seahorse", "In the seagrass of Čikat", "tests/sea_test/seahorse_test.tscn"],
    ["Pen shell", "In the meadow", "tests/sea_test/pen_shell_test.tscn"],
    ["Weever", "In the sand of the shallows", "tests/sea_test/weever_test.tscn"],
    ["Lobster", "On the rocky floor", "tests/sea_test/lobster_test.tscn"],
    ["Sea fans", "On the cliffs", "tests/sea_test/sea_fans_test.tscn"],
    ["Crevice", "Where a conger could live", "tests/sea_test/crevice_test.tscn"],
    ["Octopus", "At its den, foraging", "tests/sea_test/octopus_test.tscn"],
    ["Litter", "A piece adrift", "tests/sea_test/litter_test.tscn"],
    ["Oki", "The shy octopus", "tests/sea_test/oki_test.tscn"],
    ["Jegi", "The conger in its cave", "tests/sea_test/jegi_test.tscn"],
    ["Veterinarian", "Mira hurt, held and treated", "tests/sea_test/vet_test.tscn"],
    ["Cave", "By sonar, by Jegi's home", "tests/sea_test/cave_test.tscn"],
    ["Cave mouth", "Diving into a cave", "tests/sea_test/cave_mouth_test.tscn"],
    ["Cave through", "Through the cape of Cres", "tests/sea_test/cave_through_test.tscn"],
    ["Rock arch", "In the shallows", "tests/sea_test/arch_test.tscn"],
    ["Fishing boat", "Off the south cape", "tests/sea_test/fishing_boat_test.tscn"],
    ["Sailing boat", "A summer cruiser", "tests/sea_test/sailing_boat_test.tscn"],
    ["Ferry", "Between the islands", "tests/sea_test/ferry_test.tscn"],
    ["Ski boat", "Towing a water skier off Čikat", "tests/sea_test/watersports_test.tscn"],
    ["Windsurfers", "At Viganj, in the maestral", "tests/sea_test/windsurf_test.tscn"],
    [
        "Bathers",
        "Snorkellers and swimmers by Veli Lošinj; they keep their distance",
        "tests/sea_test/snorkel_test.tscn"
    ],
    [
        "Scuba divers",
        "At the Roman wreck; they keep their distance",
        "tests/sea_test/divers_test.tscn"
    ],
    ["Castaway", "A child fallen overboard", "tests/sea_test/castaway_test.tscn"],
    ["Yellow duck", "The toy duck of mission 42", "tests/sea_test/toy_duck_test.tscn"],
    ["Ghost net", "Lost off the south cape", "tests/sea_test/ghost_net_test.tscn"],
    ["Cliffs", "The cliffs of Cres", "tests/sea_test/cliffs_test.tscn"],
    ["Rocky shore", "North of Veli Lošinj", "tests/sea_test/rocky_shore_test.tscn"],
    ["Harbour", "Veli Lošinj", "tests/sea_test/harbour_test.tscn"],
    ["Pier", "A stone pier of a harbour", "tests/sea_test/piers_test.tscn"],
    ["Lighthouse", "On the south cape", "tests/sea_test/lighthouse_test.tscn"],
    ["Swing bridge", "Over the canal of Osor", "tests/sea_test/swing_bridge_test.tscn"],
    ["Evening", "The golden hour in Veli Lošinj", "tests/sea_test/evening_test.tscn"],
    ["Night", "Veli Lošinj by night, the glowing plankton", "tests/sea_test/night_test.tscn"],
    [
        "Lighthouse at night",
        "The beams of the south cape",
        "tests/sea_test/lighthouse_night_test.tscn"
    ],
    ["Bura", "Gusts and whitecaps in the channel", "tests/sea_test/bura_test.tscn"],
    ["Jugo", "The long swell and the rain", "tests/sea_test/jugo_test.tscn"],
    ["Boulders", "The rocks close up", "tests/rocks_test/rocks_test.tscn"],
    ["Journey", "Along the old route to Istria", "tests/sea_test/journey_test.tscn"],
    ["Brijuni", "Istria: the harbour of Brijuni", "tests/sea_test/istria_brijuni_test.tscn"],
    ["Pula", "Istria: the Arena from the sea", "tests/sea_test/istria_pula_test.tscn"],
    ["Rovinj", "Istria: St Euphemia", "tests/sea_test/istria_rovinj_test.tscn"],
    ["Footprints", "Istria: the dinosaur shore", "tests/sea_test/istria_footprints_test.tscn"],
    ["Porer", "Istria: the lighthouse rock", "tests/sea_test/istria_porer_test.tscn"],
    ["Lim", "Istria: the mussel farm", "tests/sea_test/istria_lim_test.tscn"],
    ["Jadra", "Istria: Nona's old friend", "tests/sea_test/istria_jadra_test.tscn"],
    ["Perla", "Istria: the tagged turtle", "tests/sea_test/istria_perla_test.tscn"],
    ["Banjole", "Istria: the fishing village", "tests/sea_test/istria_banjole_test.tscn"],
    ["Volme", "Istria: the bay of Paltana", "tests/sea_test/istria_volme_test.tscn"],
    ["Istria autopilot", "The bot plays in Istria", "tests/sea_test/istria_autopilot_test.tscn"],
    ["Telašćica", "Kornati: the bay of Telašćica", "tests/sea_test/kornati_telascica_test.tscn"],
    ["Kirnja", "Kornati: the old grouper", "tests/sea_test/kornati_kirnja_test.tscn"],
    ["Sali", "Kornati: the harbour of Sali", "tests/sea_test/kornati_sali_test.tscn"],
    ["Crowns", "Kornati: the cliffs of Mana", "tests/sea_test/kornati_crowns_test.tscn"],
    ["Mala Proversa", "Kornati: the passage", "tests/sea_test/kornati_proversa_test.tscn"],
    [
        "Kornati autopilot",
        "The bot plays in the Kornati",
        "tests/sea_test/kornati_autopilot_test.tscn"
    ],
    ["Fortress", "Šibenik: St Nicholas", "tests/sea_test/sibenik_fortress_test.tscn"],
    ["Šibenik", "Šibenik: the town and its cathedral", "tests/sea_test/sibenik_town_test.tscn"],
    ["Mussel farm", "Šibenik: the mouth of the Krka", "tests/sea_test/sibenik_mussels_test.tscn"],
    ["Krapanj", "Šibenik: the sponge divers' island", "tests/sea_test/sibenik_krapanj_test.tscn"],
    ["Grebaštica", "Šibenik: the village pier", "tests/sea_test/sibenik_grebastica_test.tscn"],
    ["Šibenik autopilot", "The bot plays by Šibenik", "tests/sea_test/sibenik_autopilot_test.tscn"],
    ["Komiža", "Vis: the harbour and its tower", "tests/sea_test/vis_komiza_test.tscn"],
    ["Blue Cave", "Vis: the Blue Cave of Biševo", "tests/sea_test/vis_blue_cave_test.tscn"],
    ["Medi", "Vis: the seal of the Bear Cave", "tests/sea_test/vis_bear_cave_test.tscn"],
    ["Stiniva", "Vis: the cove in the cliffs", "tests/sea_test/vis_stiniva_test.tscn"],
    ["Palagruža", "Vis: the far rock", "tests/sea_test/vis_palagruza_test.tscn"],
    ["Vis autopilot", "The bot plays by Vis", "tests/sea_test/vis_autopilot_test.tscn"],
    ["Walls", "Dubrovnik: the walls and Lovrijenac", "tests/sea_test/dubrovnik_walls_test.tscn"],
    ["Mljet lakes", "Dubrovnik: the lake of Mljet", "tests/sea_test/dubrovnik_lakes_test.tscn"],
    ["Ston", "Dubrovnik: the oyster lines", "tests/sea_test/dubrovnik_ston_test.tscn"],
    ["Gruž", "Dubrovnik: the cruise ships", "tests/sea_test/dubrovnik_gruz_test.tscn"],
    [
        "Dubrovnik autopilot",
        "The bot plays by Dubrovnik",
        "tests/sea_test/dubrovnik_autopilot_test.tscn"
    ],
    ["Korčula", "Korčula: the old town on its peninsula", "tests/sea_test/korcula_town_test.tscn"],
    ["Badija", "Korčula: the monastery islet", "tests/sea_test/korcula_badija_test.tscn"],
    ["Lumbarda", "Korčula: the village of the Greeks", "tests/sea_test/korcula_lumbarda_test.tscn"],
    ["Vela Luka", "Korčula: the great harbour", "tests/sea_test/korcula_vela_luka_test.tscn"],
    ["To Korčula", "The old route from Mljet to Korčula", "tests/sea_test/korcula_route_test.tscn"],
    ["Korčula autopilot", "The bot plays by Korčula", "tests/sea_test/korcula_autopilot_test.tscn"],
]

const _COLUMNS := 5
const _BUTTON := Vector2(360, 84)
const _GAP := 16


func _ready() -> void:
    var title := Label.new()
    title.text = "Be a Dolphin: test scenes   (Esc: quit)"
    title.add_theme_font_size_override("font_size", 48)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.position = Vector2(0, 60)
    title.size = Vector2(1920, 80)
    add_child(title)
    var grid := GridContainer.new()
    grid.columns = _COLUMNS
    grid.add_theme_constant_override("h_separation", _GAP)
    grid.add_theme_constant_override("v_separation", _GAP)
    var width := _COLUMNS * _BUTTON.x + (_COLUMNS - 1) * _GAP
    # More tests than fit on the screen scroll.
    var scroll := ScrollContainer.new()
    scroll.position = Vector2((1920 - width) * 0.5, 150)
    scroll.size = Vector2(width + 24, 1080 - 150 - 30)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    add_child(scroll)
    scroll.add_child(grid)
    for test: Array in TESTS:
        var button := Button.new()
        button.custom_minimum_size = _BUTTON
        button.text = "%s\n%s" % [test[0], test[1]]
        button.add_theme_font_size_override("font_size", 23)
        button.pressed.connect(_start.bind("res://scenes/" + test[2]))
        grid.add_child(button)
    (grid.get_child(0) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()


func _start(scene: String) -> void:
    var arguments := PackedStringArray(
        ["--path", ProjectSettings.globalize_path("res://"), scene, "--"]
    )
    arguments.append_array(OS.get_cmdline_user_args())
    var pid := OS.create_process(OS.get_executable_path(), arguments)
    print("Started %s (process %d)" % [scene, pid])
