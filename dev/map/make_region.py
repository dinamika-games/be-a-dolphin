#!/usr/bin/env python3
"""
Make the coasts of a region of the sea (DESIGN.md, section 2) from OpenStreetMap.

Downloads the coastline of the region's box once from the Overpass API (cached in
.cache/map/, never committed), joins the ways into the rings of the islands, cuts
them to the box, scales them down (about eight times, so that crossing from one
island to the next takes about a minute) and simplifies them. Writes
data/regions/<region>/coast.json: the islands as rings of points in metres of
the game, x to the east and y to the north of the middle of the box, land on
the left of each ring (counter-clockwise).

The coastline is (c) OpenStreetMap contributors, under the Open Database
License (ODbL); see data/regions/LICENSE.

Run: python3 dev/map/make_region.py [--region losinj]
"""

import argparse
import json
import math
import pathlib
import sys
import urllib.parse
import urllib.request
from typing import Dict, List, Sequence, Tuple

REPO = pathlib.Path(__file__).resolve().parent.parent.parent

OVERPASS = [
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]

Point = Tuple[float, float]

#: The regions: the box (west, south, east, north in degrees), the scale, and
#: the names of the islands at a point on each (longitude, latitude).
REGIONS: Dict[str, dict] = {
    "losinj": {
        "box": (14.15, 44.43, 14.62, 44.95),
        "scale": 8.0,
        # Straits too narrow at 1:8 for the way by water (it keeps 14 m from the
        # coast), widened, though the map has them narrower: where (longitude,
        # latitude) and how far around (metres of the game). The canal of Osor,
        # from the bay of Osor in the north-west (the way west, to the Srakane)
        # out to the south-east, and the channel between Ilovik and Sveti Petar,
        # both ways out (CONTRIBUTING.md, the static checker: "a strait to widen").
        "open": [
            # A needle of the coast, 30 m long and a metre wide, in the harbour
            # of Veli Lošinj (land to the rules since Region._fill_thin_land,
            # it closed the harbour to the way by water).
            ((14.50883, 44.52320), 12.0),
            ((14.38823, 44.69561), 30.0),
            ((14.38945, 44.69474), 30.0),
            ((14.39066, 44.69388), 30.0),
            ((14.39187, 44.69302), 30.0),
            ((14.39309, 44.69201), 30.0),
            ((14.39359, 44.69086), 30.0),
            ((14.39501, 44.68957), 30.0),
            ((14.39662, 44.68784), 30.0),
            ((14.39824, 44.68612), 30.0),
            ((14.39986, 44.68497), 30.0),
            ((14.40148, 44.68382), 30.0),
            ((14.40269, 44.68281), 30.0),
            ((14.56493, 44.45802), 30.0),
            ((14.56645, 44.46039), 26.0),
            ((14.56746, 44.46219), 26.0),
            # (Round Ilovik's south-east cape, where the pod caught on it.)
            ((14.56210, 44.46061), 16.0),
            ((14.56443, 44.46075), 16.0),
            ((14.56190, 44.45845), 30.0),
            ((14.55887, 44.45895), 30.0),
            ((14.55584, 44.45967), 30.0),
            ((14.55280, 44.46075), 30.0),
            ((14.54977, 44.46233), 24.0),
            ((14.54866, 44.46305), 24.0),
            ((14.54704, 44.4642), 24.0),
            ((14.54542, 44.46535), 24.0),
            ((14.54381, 44.4665), 24.0),
            ((14.54219, 44.46722), 24.0),
            ((14.54057, 44.46765), 24.0),
            ((14.53916, 44.46866), 24.0),
        ],
        # Only the coasts near those circles change; the rest keeps its points.
        "open_near": True,
        "names": {
            # Lošinj is cut in two by the canal of Privlaka in Mali Lošinj.
            "Lošinj": [(14.39, 44.63), (14.487, 44.516)],
            "Cres": [(14.44, 44.76)],
            "Susak": [(14.304, 44.511)],
            "Ilovik": [(14.550, 44.452)],
            "Sveti Petar": [(14.552, 44.466)],
            "Unije": [(14.248, 44.636), (14.25, 44.65), (14.24, 44.62)],
            "Vele Srakane": [(14.310, 44.582)],
            "Male Srakane": [(14.331, 44.564)],
        },
        # The places of the missions (longitude, latitude); a place on land
        # is moved out to the sea in front of its coast.
        "places": {
            # The water sports (Models.WATERSPORTS): the stretch the ski boat tows
            # its skier or wakeboarder up and down, clear of the missions' places,
            # and where the windsurfers sail.
            "cikat_ski_south": (14.42143, 44.52491),
            "cikat_ski_north": (14.43457, 44.54109),
            "cikat_windsurf": (14.43992, 44.53600),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_64": (14.23822, 44.65982),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_63": (14.24004, 44.64070),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_62": (14.32334, 44.52838),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_53": (14.42331, 44.55547),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_44": (14.33456, 44.54634),
            "fish_45": (14.36236, 44.57789),
            "fish_46": (14.42281, 44.53908),
            "fish_47": (14.22124, 44.53901),
            "veli_losinj": (14.5040, 44.5225),
            "rovenska": (14.5085, 44.5195),
            "veli_losinj_out": (14.5200, 44.5260),
            "east_sea": (14.5450, 44.5350),
            "south_cape": (14.5080, 44.4900),
            "mali_losinj": (14.4685, 44.5330),
            "cikat": (14.4470, 44.5300),
            "outer_coast": (14.4480, 44.5050),
            # Jegi's cave and Oki's rocks, in the shallows of the outer coast.
            "jegi_cave": (14.45788, 44.51591),
            "octopus_rocks": (14.45548, 44.51881),
            "krivica": (14.4870, 44.5010),
            "nerezine": (14.4000, 44.6590),
            # In the middle of the widened canal, in open water (by the town it
            # was moved out into the narrow bay to the north-west).
            "osor": (14.39501, 44.68957),
            "cres_cliffs": (14.3330, 44.8850),
            "susak": (14.3105, 44.5135),
            "susak_shelf": (14.2990, 44.5020),
            # Open water between Susak and the Srakane, where the calves of
            # "Grom's gift" play (chapter 3; the bay of Susak is a trap).
            "susak_north": (14.31424, 44.52830),
            "srakane": (14.3200, 44.5750),
            "unije": (14.2430, 44.6370),
            "ilovik": (14.5560, 44.4610),
            "ilovik_meadow": (14.5400, 44.4700),
            "open_sea": (14.2000, 44.5500),
            # Where the old route to Istria starts (RegionData.exits): out in
            # the open water north-east of Veli Lošinj, near the pod (a mission
            # is a few minutes and some 25 supermans).
            "route_istria": (14.5520, 44.5520),
            # Where the old route to the Kornati starts: out south-east of
            # Ilovik, the last island on the way south.
            "route_kornati": (14.5750, 44.4450),
            # Fishing grounds where the hunger walk found Mira running empty
            # (dev/missions/hunger_walk.gd): a shoal on the way.
            "fish_1": (14.51358, 44.47692),
            "fish_2": (14.35983, 44.50337),
            "fish_3": (14.56008, 44.45903),
            "fish_5": (14.56382, 44.52133),
            "fish_65": (14.57454, 44.49891),
            # (Off Jegi's cave: out of it, she was empty before the hake.)
            "fish_66": (14.45819, 44.51206),
            "fish_6": (14.21861, 44.55842),
            "fish_7": (14.30494, 44.59104),
            "fish_8": (14.52652, 44.54828),
            "fish_9": (14.48922, 44.58968),
            "fish_10": (14.42756, 44.65019),
            "fish_12": (14.34204, 44.56381),
            "fish_13": (14.28462, 44.52198),
            "fish_14": (14.3294, 44.64444),
            "fish_15": (14.37661, 44.70337),
            "fish_17": (14.23064, 44.62489),
            "fish_18": (14.42816, 44.49093),
            "fish_19": (14.36458, 44.75015),
            "fish_20": (14.31859, 44.85126),
            "fish_21": (14.2827, 44.58759),
            "fish_22": (14.44424, 44.63387),
            "fish_23": (14.54371, 44.50912),
            "fish_24": (14.33142, 44.66449),
            "fish_25": (14.34032, 44.71494),
            "fish_27": (14.41421, 44.4734),
            "fish_28": (14.2359, 44.60534),
            "fish_29": (14.27178, 44.5398),
            "fish_30": (14.33264, 44.81749),
            "fish_32": (14.38611, 44.4734),
        },
    },
    # Istria and Brijuni (MISSIONS.md, 50-59): the south-west of Istria from
    # the Lim channel to Cape Kamenjak, with the Brijuni.
    "istria": {
        "box": (13.50, 44.73, 14.06, 45.16),
        # Twelve times smaller, not eight: the coast of Istria is long, and the
        # places of its missions (the Brijuni, Kamenjak, Porer, Rovinj, Lim)
        # lie farther apart than Lošinj's; at 1:8 the race to Porer was 3.4 km
        # by water and some 60 supermans, at 1:12 it is 2.2 km.
        "scale": 12.0,
        "despike": True,
        # The coast of the mainland leaves the box twice: closed round the
        # corners of the box (the land on its left), not straight across.
        "close": "box",
        "names": {
            "Istria": [(13.85, 45.00)],
            "Veli Brijun": [(13.765, 44.915)],
            "Mali Brijun": [(13.738, 44.934)],
            "Sveta Katarina": [(13.628, 45.077)],
            "Sveti Andrija": [(13.618, 45.062)],
        },
        # Rocks too small for the coastline of OpenStreetMap: the name, where
        # (longitude, latitude) and the radius in metres of the game (larger
        # than the real one, to stand a lighthouse on).
        "rocks": {"Porer": ((13.9919, 44.7578), 11.0)},
        # The bay of Paltana, the harbour of Banjole and Volme: some 25 m wide
        # at 1:12, a slit with a mouth of 16 m, widened to a harbour a swimmer
        # can turn in, its mouth a chain of the cells of the way by water
        # (Region.GRID, 16 m, from the corner of the box) each 14 m clear of
        # the coast, so that the way can go in and out (the rest of the coast
        # as it was).
        "open_near": True,
        "open": [
            ((13.86918, 44.81936), 26.0),
            ((13.86674, 44.81936), 22.0),
            ((13.86674, 44.81764), 18.0),
            ((13.86431, 44.81764), 18.0),
            ((13.86431, 44.81591), 18.0),
            ((13.86187, 44.81591), 18.0),
            ((13.86187, 44.81419), 18.0),
            ((13.85943, 44.81419), 18.0),
            # (A spike of the coast left in the mouth, thinner than the land
            # image: Region._fill_thin_land would make it land.)
            ((13.86300, 44.81252), 16.0),
        ],
        "places": {
            # The water sports (Models.WATERSPORTS): the stretch the ski boat tows
            # its skier or wakeboarder up and down, clear of the missions' places,
            # and where the windsurfers sail.
            "medulin_ski_west": (13.92672, 44.79883),
            "medulin_ski_east": (13.96632, 44.79883),
            "premantura_windsurf": (13.89739, 44.79961),
            "brijuni": (13.7730, 44.9100),
            # The footprints on the south shore of Veli Brijun, near the harbour.
            "brijuni_footprints": (13.7770, 44.9015),
            # Round the big island, along which Jadra shows the way to them.
            "brijuni_north": (13.7560, 44.9330),
            "brijuni_west": (13.7200, 44.9040),
            "fazana": (13.8000, 44.9280),
            "pula": (13.8330, 44.8740),
            "pula_mouth": (13.8060, 44.8720),
            "verudela": (13.8330, 44.8330),
            # The open sea west of Verudela, where Perla goes home.
            "istria_open_sea": (13.7600, 44.8350),
            "kamenjak": (13.9050, 44.7640),
            "porer": (13.9919, 44.7545),
            "rovinj": (13.6250, 45.0820),
            # The wreck of the Baron Gautsch (Dives.WRECKS) and its buoy: some
            # 100 m off the coast south of Rovinj, where the sea is 14 m deep, to
            # be seen from above (the real one lies far out, 40 m deep).
            "baron_gautsch": (13.62161, 45.03555),
            # The mussel farm, in the channel (some 30 m wide at 1:12, too
            # narrow to herd a shoal along: the_mussels_of_lim herds it from
            # the wide mouth out to the open sea).
            "lim_channel": (13.6456, 45.1459),
            "lim_mouth": (13.6050, 45.1280),
            "lim_open_sea": (13.5670, 45.1250),
            "medulin": (13.9300, 44.8100),
            # Banjole, off the mouth of its western cove (Centinera), and Volme,
            # in the middle of the bay of Paltana before its little harbour (the
            # bay is narrower than twice OFFSHORE: the third number is how far out
            # from the coast is enough there).
            "banjole": (13.8525, 44.8140),
            "volme": (13.86918, 44.81936, 20.0),
            # Where the old route to Lošinj and Cres starts (RegionData.exits):
            # in the channel south of the Brijuni, past which it runs by Pula and
            # Porer to the south-east (near the Brijuni rather than at the edge
            # of the box: a mission is a few minutes and some 25 supermans).
            "route_losinj": (13.7850, 44.8450),
            # Fishing grounds where the hunger walk found Mira running empty
            # (dev/missions/hunger_walk.gd): a shoal on the way.
            "fish_11": (13.80254, 44.85326),
            "fish_16": (13.58673, 44.96764),
            "fish_26": (13.76431, 44.89013),
            "fish_31": (13.73385, 44.89617),
            "fish_33": (13.71421, 44.92204),
        },
    },
    # The Kornati (MISSIONS.md, chapter 2, 68-121): from Sali and the bay of
    # Telašćica on Dugi otok over Žut and Kornat to Piškera and Ravni Žakan.
    "kornati": {
        "box": (15.08, 43.69, 15.47, 43.97),
        # As Istria (1:8 made the ways too long for a mission of minutes).
        "scale": 12.0,
        "despike": True,
        # Creeks and capes narrower than this (metres of the game) go.
        "pinch": 12.0,
        # Dugi otok and Pašman run out of the box to the north-west and north.
        "close": "box",
        # Straits too narrow at 1:12 for the way by water (it keeps 14 m from
        # the coast), widened: where (longitude, latitude) and how far around
        # (metres of the game). Mala Proversa, the door of Telašćica.
        "open": [
            ((15.2165, 43.8890), 34.0),
            ((15.2199, 43.8904), 32.0),
            ((15.21075, 43.88627), 28.0),
            # A thin tongue and its creek at the head of Telašćica, a trap.
            ((15.18821, 43.89964), 30.0),
        ],
        # Islets left out (a point on each): the two in the mouth of Telašćica,
        # which close it to the way by water at 1:12.
        "drop": [(15.2114, 43.8780), (15.2114, 43.8670)],
        "names": {
            "Dugi otok": [(15.12, 43.94)],
            "Kornat": [(15.33, 43.81)],
            "Žut": [(15.3129, 43.8559)],
            "Levrnaka": [(15.2475, 43.8241)],
            "Piškera": [(15.3383, 43.7678)],
            "Mana": [(15.2695, 43.8013)],
            "Ravni Žakan": [(15.4338, 43.7275)],
            "Katina": [(15.225, 43.882)],
        },
        "places": {
            # The Kornati pod's home, in the middle of the bay.
            "telascica": (15.1900, 43.8950),
            # Under the high cliffs on the open side of Dugi otok, west of Mir.
            "telascica_cliffs": (15.1470, 43.8860),
            # The sea in front of the salt lake Mir, in the bay.
            "mir_shore": (15.1620, 43.8935),
            "sali": (15.1660, 43.9360),
            # Out of the harbour of Sali, clear of its piers (for the boats).
            "sali_out": (15.1796, 43.9349),
            # The passage between Dugi otok and Katina, the door of the bay.
            "mala_proversa": (15.2165, 43.8890),
            # Lojena, the sandy beach of Levrnaka.
            "levrnaka": (15.2475, 43.8193),
            "piskera": (15.3434, 43.7617),
            "kornat_channel": (15.3589, 43.7764),
            "vrulje": (15.3060, 43.8101),
            # The "crowns": the cliffs of Mana that fall into the open sea.
            "mana_crowns": (15.2620, 43.7960),
            "kornati_open_sea": (15.2400, 43.7700),
            "ravni_zakan": (15.4200, 43.7200),
            "zut": (15.3000, 43.8700),
            # In the open water east of Mala Proversa, and in front of its door
            # (for herding: a shoal is not herded through the passage).
            "proversa_wait": (15.2542, 43.9066),
            "proversa_door": (15.2333, 43.8954),
            # Where the old routes start (RegionData.exits): to Lošinj in the
            # open sea off the mouth of Telašćica, to Šibenik south-east of
            # Piškera (near the places of the missions, not at the edges).
            # The bay of Lavsa between Piškera and Ravni Žakan (the jellyfish).
            "lavsa": (15.3694, 43.7560),
            "route_losinj": (15.1830, 43.8530),
            "route_sibenik": (15.4640, 43.6990),
            # To Vis (chapter 3): beside the route to Lošinj, on the open side,
            # so that a journey through the Kornati is a short swim.
            "route_vis": (15.2050, 43.8380),
            # From Dubrovnik straight, past Vis (beside the route to Vis).
            "route_dubrovnik": (15.2050, 43.8218),
            # Fishing grounds where the hunger walk found Mira running empty
            # (dev/missions/hunger_walk.gd): a shoal on the way.
            "fish_4": (15.20492, 43.86568),
            "fish_66": (15.15889, 43.87872),
        },
    },
    # Šibenik and the Krka (MISSIONS.md, chapter 2, 90-101): the channel of
    # St Anthony under the fortress of St Nicholas, Šibenik, the mouth of the
    # Krka, Zlarin, Prvić, Krapanj and the bay of Grebaštica.
    "sibenik": {
        # Widened to take in the bay of Grebaštica to the south-east (it was
        # 15.75, 43.65, 15.96, 43.785): round the same middle (15.855,
        # 43.7175), so that nothing placed in metres moves (the caves, the
        # lighthouse), and by whole cells of the way by water (Region.GRID,
        # 16 m from the corner of the box: the half size grew by 16 and 27
        # cells, to 1312.00 and 1371.26 m), so that its grid, and the ways
        # through the narrow channel, stay where they were.
        "box": (15.7245456, 43.6189545, 15.9854544, 43.8160455),
        "scale": 8.0,
        "despike": True,
        # Creeks and capes narrower than this (metres of the game) go.
        "pinch": 12.0,
        "close": "box",
        # The channel of St Anthony, some 40 m wide at 1:8, too narrow for
        # the way by water: widened along its middle to some 60 m.
        "open": [
            ((15.85271, 43.72174), 28.0),
            ((15.85649, 43.72325), 30.0),
            ((15.85798, 43.72454), 30.0),
            ((15.85560, 43.72562), 28.0),
            ((15.85947, 43.72612), 32.0),
            ((15.86335, 43.72663), 32.0),
            ((15.86693, 43.72756), 32.0),
            ((15.87051, 43.72821), 32.0),
            ((15.87389, 43.72842), 32.0),
            ((15.87489, 43.72864), 30.0),
            ((15.87856, 43.72818), 32.0),
        ],
        "names": {
            "Zlarin": [(15.8449, 43.6850)],
            "Prvić": [(15.7939, 43.7310)],
            "Krapanj": [(15.9139, 43.6734)],
        },
        "places": {
            # The water sports (Models.WATERSPORTS): the stretch the ski boat tows
            # its skier or wakeboarder up and down, clear of the missions' places,
            # and where the windsurfers sail.
            "solaris_ski_south": (15.90646, 43.67900),
            "solaris_ski_north": (15.89354, 43.69519),
            "jadrija_windsurf": (15.85000, 43.72351),
            # Before the fortress, at the sea end of the channel.
            "st_nicholas_fortress": (15.8500, 43.7190),
            "st_anthony_channel": (15.8660, 43.7262),
            "sibenik": (15.8880, 43.7340),
            # Where the green water of the river meets the sea, north of the town.
            "krka_mouth": (15.8780, 43.7400),
            "krka_mussel_farm": (15.8657, 43.7490),
            # The coastline of OpenStreetMap ends at the head of the bay, where
            # the river begins: the way up to the lake of Prukljan is drawn as
            # the head of the bay (the river is not sea).
            "prukljan": (15.8510, 43.7600),
            "zlarin": (15.8354, 43.6965),
            # The open strait between Zlarin and the mainland (for herding).
            "zlarin_strait": (15.8560, 43.6993),
            # Off the north cape of Zlarin.
            "zlarin_north": (15.8421, 43.7132),
            # Off the harbour of Prvić Luka (in it, the way by water cannot reach).
            "prvic": (15.7995, 43.7156),
            "krapanj": (15.9170, 43.6722),
            # The bay of Grebaštica, past Brodarica and Krapanj: in its inner
            # arm before the village (some 55 m wide at 1:8), and at its mouth.
            "grebastica": (15.9584, 43.6331),
            "grebastica_mouth": (15.9220, 43.6420),
            # Out before the bay, west of its northern cape (whose thin tip
            # would trap a boat coming round it from Krapanj): Nina fishes here.
            "grebastica_out": (15.8980, 43.6450),
            # The open sea south of Zlarin (the sharks come from here).
            "sibenik_open_sea": (15.8000, 43.6650),
            "route_kornati": (15.7750, 43.6950),
        },
    },
    # Vis and Biševo (MISSIONS.md, chapter 3, 124-158): Komiža and Vis town,
    # Issa, the cove of Stiniva, Biševo with the Blue Cave and the Bear Cave,
    # Ravnik with the Green Cave, the black islet of Brusnik and Svetac.
    "vis": {
        # Wide to either side of the middle (which stays where it was), so
        # that the east end of Vis and Ravnik are not at the edge of the sea.
        "box": (15.76, 42.92, 16.36, 43.10),
        # The coastline is downloaded for this box (wider than the box: Svetac
        # and Brusnik are moved into it, below).
        "fetch_box": (15.70, 42.92, 16.36, 43.10),
        "scale": 12.0,
        "despike": True,
        "pinch": 12.0,
        # Svetac and Brusnik lie 2 to 2.3 km of the game west of Komiža at
        # 1:12, a swim of minutes of open sea there and back: they are moved
        # 0.14 degrees (11 km) east, nearer Biševo and Komiža (a point on
        # each, and how far in longitude and latitude).
        "move": [((15.7472, 43.0255), (0.14, 0.0)), ((15.8010, 43.0062), (0.14, 0.0))],
        # Palagruža lies in the middle of the Adriatic, 60 km south of Vis:
        # its coastline (downloaded for its own box) is set down south-east of
        # Biševo, some 1.2 km of the game from Komiža.
        "extra": {"palagruza": ((16.22, 42.37, 16.30, 42.42), (-0.10, 0.565))},
        "names": {
            "Vis": [(16.15, 43.05)],
            "Biševo": [(16.0103, 42.9739)],
            "Svetac": [(15.8872, 43.0255)],
            "Brusnik": [(15.9410, 43.0062)],
            "Ravnik": [(16.2265, 43.0180)],
            "Budikovac": [(16.2443, 43.0259)],
            "Host": [(16.2033, 43.0758)],
            "Palagruža": [(16.159, 42.958)],
        },
        "places": {
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_54": (16.25931, 43.06983),
            "fish_55": (16.20418, 42.99232),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_48": (16.25931, 43.06983),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_34": (16.02595, 42.98995),
            "fish_35": (16.22599, 43.07737),
            # Before the harbour of Komiža and its Kaštel, and out of it.
            "komiza": (16.08408, 43.04342),
            "komiza_out": (16.0790, 43.0400),
            "vis_town": (16.1925, 43.0655),
            # Off Prirovo, where the Greek town of Issa stood.
            "issa": (16.1835, 43.0668),
            "stiniva": (16.1728, 43.0150),
            "brusnik": (15.9410, 43.0020),
            "bisevo_blue": (16.0245, 42.9802),
            "bear_cave": (16.0163, 42.9570),
            "svetac": (15.8900, 43.0190),
            "ravnik": (16.2250, 43.0130),
            "palagruza": (16.1590, 42.9520),
            # The deep sea south-west of Vis (Val's family, the whale).
            "vis_open_sea": (16.0600, 42.9750),
            # Where the sardines are found for herding, out of Komiža and of
            # Stiniva (a shoal is herded a few hundred metres, not a kilometre).
            "komiza_shoal": (16.0720, 43.0300),
            # Where the hunts of the pod start, in open water before Komiža and
            # Stiniva (the shoal is herded straight from there).
            "komiza_west": (16.01577, 43.02833),
            "stiniva_sea": (16.12192, 42.98197),
            "stiniva_shoal": (16.1500, 43.0000),
            # Where the old routes start (RegionData.exits), off the ways of
            # the missions: to the Kornati north-west of Komiža, to Dubrovnik
            # south-east of Ravnik.
            "route_kornati": (16.02757, 43.08438),
            "route_dubrovnik": (16.30324, 42.98305),
            # To Korčula, east of Ravnik, beside the route to Dubrovnik.
            "route_korcula": (16.32000, 43.00000),
        },
    },
    # Dubrovnik and Mljet (MISSIONS.md, chapter 3, 159-176): Pomena and the
    # lakes of Mljet, the cave of Odysseus, the channel of Ston, Lopud,
    # Lokrum, the walls of Dubrovnik, Gruž and Cavtat.
    "dubrovnik": {
        "box": (17.30, 42.56, 18.24, 42.86),
        "fetch_box": (17.30, 42.55, 18.26, 42.92),
        "scale": 12.0,
        "despike": True,
        "pinch": 12.0,
        "close": "box",
        # The bay of Mali Ston opens to the north-west, out of the box: its
        # coast, closed round the box, would cover the whole sea (a point of
        # the open sea is in it). It is left out; the bay is land.
        # The islet of St Mary, simplified, joins the shore of the lake: it is
        # left out, and stands as a rock in the middle of the lake (below).
        "drop": [(17.35, 42.60), (17.3602, 42.7687)],
        "rocks": {"Sveta Marija": ((17.36363, 42.77198), 9.0)},
        # Places in the lake, kept where they are (not moved out to sea).
        "exact": ["veliko_jezero", "st_mary_islet"],
        # The harbour of Gruž, some 40 m wide at 1:12: widened for the way by
        # water (the pilot boat and Pero swim out of it).
        "open": [
            ((18.07368, 42.66796), 30.0),
            ((18.07690, 42.66386), 30.0),
            ((18.07984, 42.65987), 28.0),
        ],
        # The channel of Soline, some 3 m wide at 1:12, into the great lake of
        # Mljet: cut from the sea to the lake (before the pinch), along its
        # axis (longitude, latitude), this half width (metres) to each side:
        # wide enough for the way by water, which keeps 14 m from the coast on
        # a grid of 16 m.
        "channels": [
            (
                [
                    (17.39047, 42.76599),
                    (17.38777, 42.76633),
                    (17.38507, 42.76670),
                    (17.38199, 42.76712),
                    (17.37853, 42.76755),
                    (17.37583, 42.76803),
                    (17.37237, 42.76860),
                ],
                34.0,
            )
        ],
        "names": {
            "Mljet": [(17.5357, 42.7460)],
            "Lopud": [(17.9494, 42.6859)],
            "Koločep": [(18.0051, 42.6722)],
            "Lokrum": [(18.1200, 42.6276)],
            "Šipan": [(17.88, 42.725)],
        },
        "places": {
            # The water sports (Models.WATERSPORTS): the stretch the ski boat tows
            # its skier or wakeboarder up and down, clear of the missions' places,
            # and where the windsurfers sail.
            "lapad_ski_south": (18.05673, 42.64631),
            "lapad_ski_north": (18.04686, 42.67338),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_61": (17.77264, 42.71420),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_59": (17.49654, 42.77748),
            "fish_60": (17.81166, 42.70526),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_56": (17.49977, 42.73415),
            "fish_57": (17.53557, 42.76853),
            "fish_58": (17.85069, 42.69631),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_49": (17.46163, 42.73921),
            "fish_50": (17.57474, 42.75959),
            "fish_51": (17.88971, 42.68747),
            "fish_52": (17.80858, 42.65578),
            "fish_67": (17.91817, 42.64564),
            # Fishing grounds where the hunger walk found Mira running empty.
            "fish_36": (17.67538, 42.69383),
            "fish_37": (17.42173, 42.74622),
            "fish_38": (18.06209, 42.64317),
            "fish_39": (17.61376, 42.75064),
            "fish_40": (17.92844, 42.67809),
            "fish_41": (18.00179, 42.66020),
            "fish_42": (17.77675, 42.67303),
            "fish_43": (17.72599, 42.68305),
            "pomena": (17.3400, 42.7900),
            # At the mouth of the channel of Soline, in the great lake, and by
            # the islet of St Mary.
            "soline": (17.39077, 42.76605),
            "veliko_jezero": (17.35850, 42.77382),
            "st_mary_islet": (17.36510, 42.77037),
            "odysseus_cave": (17.5439, 42.7270),
            "mali_ston_bay": (17.7200, 42.8150),
            "dubrovnik_open_sea": (17.7700, 42.7800),
            "lopud": (17.9550, 42.6760),
            "lopud_sand": (17.9650, 42.6700),
            "lokrum": (18.1250, 42.6200),
            "dubrovnik_old_harbour": (18.1140, 42.6390),
            "lovrijenac": (18.1030, 42.6390),
            "gruz": (18.0880, 42.6600),
            "cavtat": (18.2150, 42.5830),
            # The open sea south of Dubrovnik (the sharks, the ships' way).
            "dubrovnik_sea": (18.0700, 42.6150),
            # Where the old route to Vis starts: in the open sea between Mljet
            # and the Elafiti, halfway between Pomena and Dubrovnik (at the
            # west end of Mljet, a journey from Dubrovnik is a swim of 5 km).
            "route_vis": (17.72599, 42.68305),
            # Home to the north-west by the open sea, past Vis without swimming
            # across it (to the Kornati, as the gull calls Mira home).
            "route_kornati": (17.70400, 42.68305),
            # To Korčula, north-west of Pomena, in the channel of Mljet.
            "route_korcula": (17.31500, 42.81000),
        },
    },
    # Korčula (MISSIONS.md, "Korčula: beyond the plan", 204-): a stop between
    # Vis and Dubrovnik, with Korčula town on its peninsula, Badija and the
    # islets of the archipelago before it, Lumbarda, Vela Luka in its long
    # bay to the west, and the channel to Pelješac (the mainland, cut by the
    # box to the north).
    "korcula": {
        "box": (16.58, 42.88, 17.24, 43.00),
        "scale": 12.0,
        "despike": True,
        "pinch": 12.0,
        "close": "box",
        "names": {
            "Korčula": [(16.90, 42.95)],
            "Pelješac": [(17.15, 42.995)],
            "Badija": [(17.1601, 42.9545)],
            "Vrnik": [(17.1800, 42.9440)],
            "Proizd": [(16.6150, 42.9870)],
            "Ošjak": [(16.6880, 42.9690)],
        },
        "places": {
            # The water sports (Models.WATERSPORTS): the stretch the ski boat tows
            # its skier or wakeboarder up and down, clear of the missions' places,
            # and where the windsurfers sail.
            "przina_ski_west": (17.15586, 42.90500),
            "przina_ski_east": (17.19414, 42.90500),
            "viganj_windsurf": (17.09117, 42.97961),
            # Before the old town on its peninsula, and its harbours.
            "korcula_town": (17.1355, 42.9640),
            "korcula_east_harbour": (17.1420, 42.9600),
            # The monastery of Badija, on its north-west shore, and the
            # islets between Badija and Lumbarda (Vrnik of the stonemasons).
            "badija": (17.1585, 42.9597),
            "vrnik": (17.1830, 42.9450),
            "lumbarda": (17.1760, 42.9255),
            # The sandy beach of Pržina, south of Lumbarda (sand is rare here).
            "przina": (17.1850, 42.9140),
            # The channel between Korčula and Orebić on Pelješac, and Viganj
            # of the windsurfers, where the wind blows down it.
            "peljesac_channel": (17.1500, 42.9700),
            "orebic": (17.1780, 42.9725),
            "viganj": (17.1050, 42.9800),
            # Vela Luka at the head of its long bay, the islet of Ošjak in the
            # bay, and Proizd off the west cape.
            "vela_luka": (16.7020, 42.9622),
            "osjak": (16.6900, 42.9660),
            "proizd": (16.6180, 42.9830),
            "pupnatska_luka": (17.0240, 42.9290),
            # The open sea south of the island, towards Lastovo.
            "korcula_open_sea": (16.9800, 42.8950),
            # Where the old routes start (RegionData.exits): to Vis west of
            # Proizd, to Dubrovnik south-east of Lumbarda.
            "route_vis": (16.5950, 42.9650),
            "route_dubrovnik": (17.2250, 42.9050),
        },
    },
}

#: A place is this far out from the coast, at least (metres of the game).
OFFSHORE = 25.0

#: Points of a ring closer than this to the line of their neighbours are
#: dropped (Douglas-Peucker), in metres of the game.
SIMPLIFY = 2.5

#: Islands smaller than this (square metres of the game) are left out.
SMALLEST = 150.0


def download(region: str, box: Sequence[float]) -> dict:
    path = REPO / ".cache" / "map" / f"{region}_coastline.json"
    if not path.exists():
        west, south, east, north = box
        query = (
            f'[out:json][timeout:120];way["natural"="coastline"]'
            f"({south},{west},{north},{east});out geom;"
        )
        data = urllib.parse.urlencode({"data": query}).encode()
        for url in OVERPASS:
            print(f"Downloading the coastline from {url} ...", file=sys.stderr)
            try:
                request = urllib.request.Request(
                    url, data=data, headers={"User-Agent": "dinamika-games-dev"}
                )
                with urllib.request.urlopen(request, timeout=180) as response:
                    text = response.read()
                json.loads(text)
            except (OSError, ValueError) as error:
                print(f"  failed: {error}", file=sys.stderr)
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(text)
            break
        else:
            raise SystemExit("Every Overpass server failed; try again later.")
    return json.loads(path.read_text(encoding="utf-8"))


def ways_of(data: dict) -> List[List[Point]]:
    """The ways of a download, as lists of (longitude, latitude)."""
    return [
        [(node["lon"], node["lat"]) for node in element["geometry"]]
        for element in data["elements"]
        if element.get("type") == "way" and element.get("geometry")
    ]


def chains(ways: List[List[Point]]) -> Tuple[List[List[Point]], List[List[Point]]]:
    """Join the ways end to start: the closed rings, and the chains left open."""
    by_start: Dict[Point, List[Point]] = {}
    for way in ways:
        by_start.setdefault(way[0], []).append(way)
    used = set()
    rings, open_chains = [], []
    for way in ways:
        if id(way) in used:
            continue
        used.add(id(way))
        chain = list(way)
        while chain[-1] != chain[0]:
            candidates = [w for w in by_start.get(chain[-1], []) if id(w) not in used]
            if not candidates:
                break
            used.add(id(candidates[0]))
            chain.extend(candidates[0][1:])
        (rings if chain[-1] == chain[0] else open_chains).append(chain)
    # An open chain may start where another ends: join them too.
    joined = True
    while joined:
        joined = False
        for a in open_chains:
            for b in open_chains:
                if a is not b and a[-1] == b[0]:
                    a.extend(b[1:])
                    open_chains.remove(b)
                    joined = True
                    break
            if joined:
                break
    for chain in list(open_chains):
        if chain[-1] == chain[0]:
            open_chains.remove(chain)
            rings.append(chain)
    return rings, open_chains


def clip(ring: Sequence[Point], box: Sequence[float]) -> List[Point]:
    """Cut a ring to the box (Sutherland-Hodgman)."""
    west, south, east, north = box

    def at_x(a: Point, b: Point, x: float) -> Point:
        t = (x - a[0]) / (b[0] - a[0])
        return (x, a[1] + t * (b[1] - a[1]))

    def at_y(a: Point, b: Point, y: float) -> Point:
        t = (y - a[1]) / (b[1] - a[1])
        return (a[0] + t * (b[0] - a[0]), y)

    edges = [
        (lambda p: p[0] >= west, lambda a, b: at_x(a, b, west)),
        (lambda p: p[0] <= east, lambda a, b: at_x(a, b, east)),
        (lambda p: p[1] >= south, lambda a, b: at_y(a, b, south)),
        (lambda p: p[1] <= north, lambda a, b: at_y(a, b, north)),
    ]
    result = list(ring)
    for inside, cross in edges:
        if not result:
            break
        points, result = result, []
        previous = points[-1]
        for point in points:
            if inside(point):
                if not inside(previous):
                    result.append(cross(previous, point))
                result.append(point)
            elif inside(previous):
                result.append(cross(previous, point))
            previous = point
    return result


#: An edge of a coast longer than this, with both ends this near the same edge
#: of the box, is the cut along the box (onto_border).
BORDER_EDGE = 100.0
BORDER_NEAR = 8.0


def onto_border(points: List[Point], width: float, height: float) -> List[Point]:
    """Put the cut along the edge of the box exactly on it.

    Clipping cuts a ring along the box, but simplifying and pinching afterwards
    can drop the corner on the box and keep a point a few metres inside, so the
    cut runs 5 km slightly askew (Dubrovnik's mainland: 2.3 m over 5179 m). The
    land's mesh cuts each edge into 2 m pieces: so many points almost but not
    exactly on a line make Godot's Delaunay degenerate (60 triangles per point
    instead of 2; the scene took over 15 minutes to build). On the box exactly,
    the points are exactly in line, as in every other region."""
    result = list(points)
    for i in range(len(result)):
        j = (i + 1) % len(result)
        a, b = result[i], result[j]
        if math.dist(a, b) < BORDER_EDGE:
            continue
        for axis, half in ((0, width), (1, height)):
            for side in (-half, half):
                if abs(a[axis] - side) < BORDER_NEAR and abs(b[axis] - side) < BORDER_NEAR:
                    a = (side, a[1]) if axis == 0 else (a[0], side)
                    b = (side, b[1]) if axis == 0 else (b[0], side)
        result[i], result[j] = (round(a[0], 2), round(a[1], 2)), (round(b[0], 2), round(b[1], 2))
    return result


def douglas_peucker(points: List[Point], tolerance: float) -> List[Point]:
    if len(points) < 3:
        return points
    a, b = points[0], points[-1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    worst, index = -1.0, 0
    for i in range(1, len(points) - 1):
        p = points[i]
        if length == 0.0:
            d = math.dist(p, a)
        else:
            d = abs(dy * (p[0] - a[0]) - dx * (p[1] - a[1])) / length
        if d > worst:
            worst, index = d, i
    if worst <= tolerance:
        return [a, b]
    left = douglas_peucker(points[: index + 1], tolerance)
    return left[:-1] + douglas_peucker(points[index:], tolerance)


def area(ring: Sequence[Point]) -> float:
    """The signed area, positive counter-clockwise (x east, y north)."""
    return 0.5 * sum(
        ring[i][0] * ring[(i + 1) % len(ring)][1] - ring[(i + 1) % len(ring)][0] * ring[i][1]
        for i in range(len(ring))
    )


def contains(ring: Sequence[Point], point: Point) -> bool:
    inside = False
    x, y = point
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, yi = ring[i]
        xj, yj = ring[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def nearest_on_coast(point: Point, rings: Sequence[Sequence[Point]]) -> Tuple[Point, Point]:
    """The nearest point on any coast, and the outward normal there (land on the left)."""
    best, best_d, normal = point, math.inf, (0.0, 0.0)
    for ring in rings:
        for i in range(len(ring)):
            a, b = ring[i], ring[(i + 1) % len(ring)]
            dx, dy = b[0] - a[0], b[1] - a[1]
            length2 = dx * dx + dy * dy
            if length2 == 0.0:
                continue
            t = max(0.0, min(1.0, ((point[0] - a[0]) * dx + (point[1] - a[1]) * dy) / length2))
            q = (a[0] + t * dx, a[1] + t * dy)
            d = math.dist(q, point)
            if d < best_d:
                length = math.sqrt(length2)
                best, best_d, normal = q, d, (dy / length, -dx / length)
    return best, normal


def to_sea(point: Point, rings: Sequence[Sequence[Point]], offshore: float = OFFSHORE) -> Point:
    """The point itself when it is at sea, away from the coast; else just off the nearest coast."""
    on_land = any(contains(ring, point) for ring in rings)
    coast, normal = nearest_on_coast(point, rings)
    if not on_land and math.dist(coast, point) >= offshore:
        return point
    return (
        round(coast[0] + normal[0] * offshore * 1.5, 2),
        round(coast[1] + normal[1] * offshore * 1.5, 2),
    )


# The sharpest corner a coast keeps (degrees): a sharper one is a spike, a pier
# or a dock a few metres wide pressed by the scale into a slit, which the land
# draws as a shard of water.
SHARPEST = 25.0


def despike(points: List[Point]) -> List[Point]:
    """Drop the corners sharper than SHARPEST, until none is left."""
    points = list(points)
    removed = True
    while removed and len(points) > 3:
        removed = False
        for k in range(len(points)):
            a, b, c = points[k - 1], points[k], points[(k + 1) % len(points)]
            u = (a[0] - b[0], a[1] - b[1])
            v = (c[0] - b[0], c[1] - b[1])
            lengths = math.hypot(*u) * math.hypot(*v)
            if lengths < 1e-9:
                points.pop(k)
                removed = True
                break
            cosine = max(-1.0, min(1.0, (u[0] * v[0] + u[1] * v[1]) / lengths))
            if math.degrees(math.acos(cosine)) < SHARPEST:
                points.pop(k)
                removed = True
                break
    return points


def pinch(points: List[Point], width: float, longest: float = 600.0) -> List[Point]:
    """Close the inlets and cut off the capes narrower than `width` (metres of
    the game): where two points of the coast, a few points apart along it,
    come nearer than that, the coast between them goes. At a small scale a
    creek is a trap a swimmer cannot turn in, and a thin cape lies between
    the samples of the grid the way by water is found on."""
    points = list(points)
    changed = True
    while changed and len(points) > 8:
        changed = False
        n = len(points)
        for i in range(n):
            walk = 0.0
            for step in range(1, n // 2):
                j = (i + step) % n
                walk += math.dist(points[(i + step - 1) % n], points[j])
                if walk > longest:
                    break
                if step >= 3 and walk > 3.0 * width and math.dist(points[i], points[j]) < width:
                    keep = [points[(j + k) % n] for k in range(n - step + 1)]
                    points = keep
                    changed = True
                    break
            if changed:
                break
    return points


def untangle(points: List[Point], by_area: bool = False) -> List[Point]:
    """Cut off the small loops where the simplified coast crosses itself (the
    land of the game would have holes there)."""

    def side(a: Point, b: Point, c: Point) -> float:
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    points = list(points)
    crossed = True
    while crossed:
        crossed = False
        n = len(points)
        for a in range(n):
            p1, p2 = points[a], points[(a + 1) % n]
            for b in range(a + 2, n):
                if a == 0 and b == n - 1:
                    continue
                p3, p4 = points[b], points[(b + 1) % n]
                d1, d2 = side(p3, p4, p1), side(p3, p4, p2)
                d3, d4 = side(p1, p2, p3), side(p1, p2, p4)
                if d1 * d2 < 0.0 and d3 * d4 < 0.0:
                    t = d1 / (d1 - d2)
                    cross = (
                        round(p1[0] + (p2[0] - p1[0]) * t, 2),
                        round(p1[1] + (p2[1] - p1[1]) * t, 2),
                    )
                    outer = points[: a + 1] + [cross] + points[b + 1 :]
                    inner = [cross] + points[a + 1 : b + 1]
                    if by_area:
                        # Keep the larger part by its area (a widened strait
                        # may cross itself far from its ends in the ring).
                        keep_outer = abs(area(outer)) >= abs(area(inner))
                    else:
                        keep_outer = b - a <= n // 2
                    points = outer if keep_outer else inner
                    crossed = True
                    break
            if crossed:
                break
    return points


def open_up(points: List[Point], centre: Point, radius: float, alone: bool = False) -> List[Point]:
    """Widen a passage: the coast within `radius` of `centre` (metres of the
    game) is pushed out to a ragged circle around it, so that a strait too
    narrow at the scale (the way by water keeps 14 m from the coast) is open.
    With `alone`, the rest of the coast keeps its points (else the whole ring
    is simplified again)."""
    fine: List[Point] = []
    kept: List[bool] = []
    n = len(points)
    for k in range(n):
        a, b = points[k], points[(k + 1) % n]
        fine.append(a)
        kept.append(math.dist(a, centre) >= radius)
        # Edges passing near the circle are cut into short pieces first, so
        # that the circle's edge is followed rather than cut straight across.
        nearest, _ = nearest_on_coast(centre, [[a, b]])
        if math.dist(nearest, centre) < radius * 1.3:
            pieces = int(math.dist(a, b) / 1.5)
            for i in range(1, pieces):
                t = i / pieces
                fine.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
                kept.append(False)
    result: List[Point] = []
    for x, y in fine:
        d = math.dist((x, y), centre)
        if d < radius:
            angle = math.atan2(y - centre[1], x - centre[0])
            # Ragged, as a coast is, not a drawn circle.
            r = radius * (1.0 + 0.12 * math.sin(angle * 3.0) + 0.07 * math.cos(angle * 7.0 + 1.0))
            r = max(r, d)
            x, y = centre[0] + math.cos(angle) * r, centre[1] + math.sin(angle) * r
        result.append((round(x, 2), round(y, 2)))
    if not alone or not any(kept):
        return douglas_peucker(result + [result[0]], 0.8)[:-1]
    # Simplify only the new stretches, between the points kept.
    start = kept.index(True)
    result, kept = result[start:] + result[:start], kept[start:] + kept[:start]
    simple: List[Point] = []
    run: List[Point] = []
    for point, keep in zip(result + [result[0]], kept + [True]):
        run.append(point)
        if keep:
            simple.extend(douglas_peucker(run, 0.8)[:-1] if len(run) > 1 else [])
            run = [point]
    return simple


def channel(points: List[Point], axis: List[Point], half: float) -> List[Point]:
    """Cut a channel along its axis (a line of points, metres of the game, from
    the sea to the water behind it): the two banks of the coast between the
    sea and the water behind are replaced by ragged lines `half` to either
    side of the axis (Soline, a few metres wide at the scale, into the lakes of
    Mljet; its banks cross each other once simplified). The coast runs in
    along the bank on its left and out along the other."""
    line: List[Point] = []
    for a, b in zip(axis, axis[1:]):
        pieces = max(1, int(math.dist(a, b) / 3.0))
        line.extend(
            (a[0] + (b[0] - a[0]) * i / pieces, a[1] + (b[1] - a[1]) * i / pieces)
            for i in range(pieces)
        )
    line.append(axis[-1])
    banks: Dict[int, List[Point]] = {1: [], -1: []}
    for k, p in enumerate(line):
        a, b = line[max(k - 1, 0)], line[min(k + 1, len(line) - 1)]
        length = math.dist(a, b)
        left = (-(b[1] - a[1]) / length, (b[0] - a[0]) / length)
        for side in (1, -1):
            # Ragged, as a bank is.
            r = half * (1.0 + 0.12 * math.sin(k * 0.9 + side) + 0.07 * math.cos(k * 2.3))
            banks[side].append(
                (round(p[0] + left[0] * r * side, 2), round(p[1] + left[1] * r * side, 2))
            )

    def nearest(target: Point) -> int:
        return min(range(len(points)), key=lambda i: math.dist(points[i], target))

    start = nearest(banks[1][0])
    ring = points[start:] + points[:start]
    ends = [nearest(banks[1][-1]), nearest(banks[-1][-1]), nearest(banks[-1][0])]
    inner, back, out = [(i - start) % len(points) for i in ends]
    if not 0 < inner <= back < out:
        raise SystemExit(
            f"The channel along {axis[0]} does not cut the coast in order: "
            f"{inner} {back} {out} of {len(points)}."
        )
    return banks[1] + ring[inner : back + 1] + list(reversed(banks[-1])) + ring[out + 1 :]


def close_round_box(chain: List[Point], box: Sequence[float]) -> List[Point]:
    """Close a chain cut by the box along a rectangle around it, counter-clockwise
    from its end to its start, so that the land (on the left of the coastline)
    is inside the ring."""
    west, south, east, north = box
    margin = 0.5
    w, s, e, n = west - margin, south - margin, east + margin, north + margin
    # The rectangle's corners counter-clockwise, from the south-east one.
    corners = [(e, s), (e, n), (w, n), (w, s)]
    perimeter = 2.0 * ((e - w) + (n - s))

    def along(p: Point) -> float:
        """Where on the rectangle (counter-clockwise from the south-east corner)
        the point nearest to p is."""
        x, y = min(max(p[0], w), e), min(max(p[1], s), n)
        sides = [abs(x - e), abs(y - n), abs(x - w), abs(y - s)]
        side = sides.index(min(sides))
        if side == 0:
            return y - s
        if side == 1:
            return (n - s) + (e - x)
        if side == 2:
            return (n - s) + (e - w) + (n - y)
        return 2.0 * (n - s) + (e - w) + (x - w)

    def point_at(t: float) -> Point:
        t %= perimeter
        if t < n - s:
            return (e, s + t)
        t -= n - s
        if t < e - w:
            return (e - t, n)
        t -= e - w
        if t < n - s:
            return (w, n - t)
        t -= n - s
        return (w + t, s)

    start, end = along(chain[0]), along(chain[-1])
    span = (start - end) % perimeter
    walk = [point_at(end)]
    corner_at = [0.0, n - s, (n - s) + (e - w), 2.0 * (n - s) + (e - w)]
    for k, at in sorted(enumerate(corner_at), key=lambda c: (c[1] - end) % perimeter):
        if 0.0 < (at - end) % perimeter < span:
            walk.append(corners[k])
    walk.append(point_at(start))
    return chain + walk + [chain[0]]


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--region", default="losinj", choices=list(REGIONS))
    args = parser.parse_args()
    region = REGIONS[args.region]
    box = region["box"]
    west, south, east, north = box
    middle = ((west + east) / 2.0, (south + north) / 2.0)
    metres_per_degree = 111_320.0
    cos_mid = math.cos(math.radians(middle[1]))

    def project(p: Point) -> Point:
        return (
            round((p[0] - middle[0]) * cos_mid * metres_per_degree / region["scale"], 2),
            round((p[1] - middle[1]) * metres_per_degree / region["scale"], 2),
        )

    data = download(args.region, region.get("fetch_box", box))
    rings, open_chains = chains(ways_of(data))
    # Far islets set down nearer (Svetac, Brusnik: "move"), and islands from
    # boxes of their own ("extra": Palagruža), shifted by (longitude, latitude).
    for at, (east_by, north_by) in region.get("move", []):
        for k, ring in enumerate(rings):
            if contains(ring, at):
                rings[k] = [(p[0] + east_by, p[1] + north_by) for p in ring]
    for name, (extra_box, (east_by, north_by)) in region.get("extra", {}).items():
        extra_rings, _ = chains(ways_of(download(f"{args.region}_{name}", extra_box)))
        for ring in extra_rings:
            rings.append([(p[0] + east_by, p[1] + north_by) for p in ring])
    # A chain cut by the box (Cres, to the north) is closed straight across,
    # outside the box; clipping then runs the cut along the edge of the box.
    if region.get("close") == "box":
        # (Round the box downloaded, where the chains end.)
        fetched = region.get("fetch_box", box)
        rings.extend(close_round_box(chain, fetched) for chain in open_chains)
    else:
        rings.extend(chain + [chain[0]] for chain in open_chains)

    width, height = project((east, north))
    islands = []
    for ring in rings:
        cut = clip(ring[:-1], box)
        if len(cut) < 3:
            continue
        points = [project(p) for p in cut]
        points = douglas_peucker(points + [points[0]], SIMPLIFY)[:-1]
        # A channel narrower than the pinch is widened first, or the pinch
        # would close it and the lakes behind it (the lakes of Mljet).
        for axis, half in region.get("channels", []):
            # (On the coast whose banks the channel runs between.)
            mouth = project(axis[len(axis) // 2])
            if min(math.dist(mouth, p) for p in points) < 3.0 * half:
                points = untangle(channel(points, [project(at) for at in axis], half), by_area=True)
        if region.get("despike"):
            points = despike(untangle(points))
        if region.get("pinch"):
            points = untangle(pinch(points, region["pinch"]))
        for at, radius in region.get("open", []):
            centre = project(at)
            # "open_near": only the rings near the circle are touched (else
            # open_up simplifies every ring again, as the Kornati were made).
            if region.get("open_near") and (
                math.dist(nearest_on_coast(centre, [points])[0], centre) > radius * 1.3
            ):
                continue
            points = untangle(
                open_up(points, centre, radius, bool(region.get("open_near"))), by_area=True
            )
            if region.get("open_near") and region.get("despike"):
                points = despike(points)
        # Islets left out, to open a strait too narrow at the scale.
        if any(contains(cut, at) for at in region.get("drop", [])):
            continue
        name = ""
        for candidate, labels in region["names"].items():
            if any(contains(cut, at) for at in labels):
                name = candidate
        points = onto_border(points, width, height)
        # A named rock is kept however small (the lighthouse of Porer).
        if len(points) < 3 or (abs(area(points)) < SMALLEST and not name):
            continue
        if area(points) < 0.0:
            points.reverse()
        islands.append({"name": name, "points": [list(p) for p in points]})
    for name, (at, radius) in region.get("rocks", {}).items():
        middle_of_rock = project(at)
        ring = []
        for k in range(12):
            # A little irregular, as a rock is.
            r = radius * (1.0 + 0.18 * math.sin(k * 2.3) + 0.1 * math.cos(k * 3.7))
            angle = 2.0 * math.pi * k / 12
            ring.append(
                [
                    round(middle_of_rock[0] + math.cos(angle) * r, 2),
                    round(middle_of_rock[1] + math.sin(angle) * r, 2),
                ]
            )
        islands.append({"name": name, "points": ring})
    islands.sort(key=lambda island: -abs(area(island["points"])))

    places = {}
    for place, (lon, lat, *offshore) in region["places"].items():
        if place in region.get("exact", []):
            places[place] = list(project((lon, lat)))
            continue
        places[place] = list(
            to_sea(project((lon, lat)), [island["points"] for island in islands], *offshore)
        )

    out = {
        "comment": "Generated by dev/map/make_region.py from OpenStreetMap (ODbL). Do not edit.",
        "attribution": "© OpenStreetMap contributors",
        "box_degrees": list(box),
        "scale": region["scale"],
        "half_size": [width, height],
        "places": places,
        "islands": islands,
    }
    path = REPO / "data" / "regions" / args.region / "coast.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n", "utf-8")
    named = [island["name"] for island in islands if island["name"]]
    print(
        f"Wrote {path} ({path.stat().st_size // 1024} KiB): {len(islands)} islands, "
        f"{sum(len(i['points']) for i in islands)} points; named: {', '.join(named)}",
        file=sys.stderr,
    )
    if open_chains:
        print(f"Closed {len(open_chains)} chains cut by the box.", file=sys.stderr)


if __name__ == "__main__":
    main()
