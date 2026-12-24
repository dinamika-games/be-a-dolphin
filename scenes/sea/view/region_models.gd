class_name RegionModels
extends RefCounted

## The models of the characters of the regions of chapter 2, the Kornati and
## Šibenik and the Krka, by their ids: `Models.make` looks here for an id
## that is not in `Models.FILES` (DESIGN.md, section 18).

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
}
