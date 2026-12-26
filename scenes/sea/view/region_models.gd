class_name RegionModels
extends RefCounted

## The models of the characters of the regions of chapters 2 and 3 (the
## Kornati, Šibenik and the Krka; Vis, Dubrovnik and Mljet; Korčula), by their ids:
## `Models.make` looks here for an id that is not in `Models.FILES` (DESIGN.md,
## section 18).

# PLACEHOLDER(mission-assets): Kirnja, Vranka, the tuna, the net, the green
# boat, the mussel boat and the sponge divers' boat are draft models.
const FILES := {
    "kirnja": "missions/dusky_grouper",
    "vranka": "missions/mediterranean_shag",
    "tuna": "missions/bluefin_tuna",
    "ghost_net_2": "missions/ghost_net_wall",
    "ranger_boat": "missions/ranger_boat",
    "listening_buoy": "marker_buoy",
    "sime": "wooden_gajeta_1",
    "sailing_kornati": "boats/sailboat_03_blue_water_ketch",
    "sailing_kornati_2": "boats/sailboat_05_racing_sloop",
    "kornati_fishing": "fishing_boat",
    "mussel_farmer": "missions/mussel_boat",
    "krapanj_divers": "missions/sponge_boat",
    "sibenik_ferry": "boats/ferry_07_coastal_passenger_ferry",
    "sailing_sibenik": "boats/sailboat_01_cruising_sloop",
    "nina": "wooden_pasara_1",
    # Chapter 3: Vis and Biševo, Dubrovnik and Mljet.
    # PLACEHOLDER(mission-assets): Medi, Sokolica, the devil ray, the sunfish,
    # the fin whale, Murina, the falkuša, the kayaks, the carrack, the pilot
    # boat and the cruise ship are draft models.
    "medi": "missions/monk_seal",
    "sokolica": "missions/eleonoras_falcon",
    "devil_ray": "missions/devil_ray",
    "sunfish": "missions/ocean_sunfish",
    "fin_whale": "missions/fin_whale",
    "murina": "missions/moray_eel",
    "ston_turtle": "kora_turtle",
    "komiza_falkusa": "missions/falkusa",
    "cave_boat": "wooden_pasara_1",
    "vis_divers": "research_boat",
    "kayak_group": "missions/sea_kayak",
    "tour_boat": "boats/ferry_10_dayliner_catamaran",
    "sailing_vis": "boats/sailboat_03_blue_water_ketch",
    "vis_ferry": "boats/ferry_07_coastal_passenger_ferry",
    "vis_fishing": "fishing_boat",
    "mljet_rangers": "missions/ranger_boat",
    "ston_farmer": "missions/mussel_boat",
    "carrack": "missions/carrack",
    "harbour_pilot": "missions/pilot_boat",
    "cruise_ship": "missions/cruise_ship",
    "lopud_ferry": "boats/ferry_07_coastal_passenger_ferry",
    "sailing_dubrovnik": "boats/sailboat_05_racing_sloop",
    "dubrovnik_fishing": "fishing_boat",
    # Korčula. PLACEHOLDER(mission-assets): the boat of the windsurf school
    # (the pilot boat) and the stone barge of Vrnik (the mussel boat) are
    # draft models.
    "kate": "wooden_pasara_1",
    "korcula_ferry": "boats/ferry_07_coastal_passenger_ferry",
    "viganj_boat": "missions/pilot_boat",
    "vrnik_barge": "missions/mussel_boat",
    "korcula_divers": "research_boat",
    "vela_luka_fisher": "wooden_gajeta_1",
    "vela_turtle": "kora_turtle",
    "sailing_korcula": "boats/sailboat_01_cruising_sloop",
    "korcula_fishing": "fishing_boat",
}
