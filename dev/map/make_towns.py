#!/usr/bin/env python3
"""
Lay out the towns of a region from the buildings of OpenStreetMap.

Downloads the buildings of each town's box once from the Overpass API (cached in
.cache/map/, never committed) and writes data/regions/<region>/towns.json: per
town, where its landmarks (made models of the real churches and towers) stand
and which house of the kit stands where, in the metres of the game (x to the
east, y to the north of the middle of the region's box, as coast.json).

The coast of the game is eight times smaller than the real one, but the houses
are real size, so a town cannot stand where its footprints are: it is a
condensed waterfront. The houses that see the sea (the front row) keep their
real order along the shore, mapped onto the coast of the game by where they
are along it, about one house in eight (each where the row has room); the
landmarks stand near their real places (moved inland or aside until they fit);
the rows behind are sampled from the real buildings, each at its real place
along the shore and farther up the slope the farther it is from the sea. Each
house is the model of the kit whose width and storeys match its footprint, in
the colour of OpenStreetMap (building:colour) or of the town's palette.

    python3 -I dev/map/make_towns.py [--region losinj]

© OpenStreetMap contributors, ODbL 1.0 (see data/regions/LICENSE).
"""

import argparse
import json
import math
import pathlib
import random
import struct
import sys
import time
import urllib.parse
import urllib.request
from typing import Dict, List, Optional, Sequence, Tuple

REPO = pathlib.Path(__file__).resolve().parents[2]

Point = Tuple[float, float]

SERVERS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
]

#: The kits of houses (assets/models/towns/): for the front row of the
#: harbours and for the rows behind, by the style of the town.
KITS: Dict[str, Dict[str, List[str]]] = {
    "losinj": {
        "front": [
            "losinj_house_w6_s3",
            "losinj_house_w8_s3",
            "losinj_house_w8_s4",
            "losinj_house_w10_s3",
            "losinj_house_w12_s4",
            "losinj_house_w14_s2",
            "losinj_house_corner_w9_s3",
        ],
        "back": [
            "losinj_house_w6_s3",
            "losinj_house_w8_s3",
            "losinj_house_corner_w9_s3",
            "village_house_w7_s2",
            "village_house_w9_s2",
            "village_house_w12_s2",
            "village_house_w6_s2_attached",
            "village_house_w9_s2_stair",
        ],
    },
    "village": {
        "front": [
            "village_house_w7_s2",
            "village_house_w9_s2",
            "village_house_w12_s2",
            "village_house_w6_s2_attached",
            "village_house_w9_s2_stair",
            "losinj_house_w8_s3",
            "losinj_house_w14_s2",
        ],
        "back": [
            "village_house_w6_s1",
            "village_house_w7_s2",
            "village_house_w9_s2",
            "village_house_w9_s2_stair",
            "village_house_w12_s2",
            "village_house_w6_s2_attached",
            "village_house_w5_s1_shed",
        ],
    },
    # The kits made for Istria, Dalmatia and Korčula (2026-12-27): one atlas
    # for all three, the Istrian houses plastered, the others bare stone.
    "istrian": {
        "front": [
            "istrian_house_w5_s3",
            "istrian_house_w7_s4",
            "istrian_house_w9_s3",
            "istrian_house_w8_s2",
            "istrian_house_w12_s3",
            "istrian_house_corner_w8_s3",
        ],
        "back": [
            "istrian_house_w5_s3",
            "istrian_house_w7_s4",
            "istrian_house_w9_s3",
            "istrian_house_w8_s2",
            "istrian_house_corner_w8_s3",
            "village_house_w6_s1",
        ],
    },
    "istrian_village": {
        "front": [
            "istrian_house_w8_s2",
            "istrian_house_w9_s3",
            "istrian_house_w5_s3",
            "istrian_house_corner_w8_s3",
            "village_house_w7_s2",
            "village_house_w9_s2",
        ],
        "back": [
            "istrian_house_w8_s2",
            "village_house_w6_s1",
            "village_house_w7_s2",
            "village_house_w9_s2",
            "village_house_w12_s2",
            "village_house_w5_s1_shed",
        ],
    },
    "dalmatian": {
        "front": [
            "dalmatian_house_w6_s2",
            "dalmatian_house_w8_s2",
            "dalmatian_house_w8_s3",
            "dalmatian_house_w10_s3",
            "dalmatian_house_corner_w9_s3",
        ],
        "back": [
            "dalmatian_house_w5_s1",
            "dalmatian_house_w6_s2",
            "dalmatian_house_w8_s2",
            "dalmatian_house_w8_s3",
            "dalmatian_house_w10_s3",
            "dalmatian_house_corner_w9_s3",
        ],
    },
    "dalmatian_village": {
        "front": [
            "dalmatian_house_w6_s2",
            "dalmatian_house_w8_s2",
            "dalmatian_house_w8_s3",
            "dalmatian_house_corner_w9_s3",
            "dalmatian_house_w5_s1",
        ],
        "back": [
            "dalmatian_house_w5_s1",
            "dalmatian_house_w6_s2",
            "dalmatian_house_w8_s2",
            "dalmatian_house_w8_s3",
        ],
    },
    "korcula": {
        "front": [
            "korcula_house_w6_s3",
            "korcula_house_w7_s4",
            "korcula_house_w10_s3",
            "dalmatian_house_w8_s3",
            "dalmatian_house_corner_w9_s3",
        ],
        "back": [
            "korcula_house_w6_s3",
            "korcula_house_w7_s4",
            "korcula_house_w10_s3",
            "dalmatian_house_w6_s2",
            "dalmatian_house_w8_s3",
        ],
    },
    "susak": {
        "front": [
            "susak_house_w6_s2",
            "susak_house_w8_s2",
            "susak_house_pair_w12_s2",
            "susak_house_row3_w18_s2",
        ],
        "back": [
            "susak_house_w5_s1",
            "susak_house_w6_s2",
            "susak_house_w8_s2",
            "susak_house_pair_w12_s2",
            "susak_house_row3_w18_s2",
            "village_house_w5_s1_shed",
        ],
    },
}

#: The colours of the plaster, by the style of the town (the models of Susak
#: keep their own: they have no mask of the plaster).
#: The colours of the plaster, by style. Lošinj's harbour houses are painted
#: in strong lime colours (ochre, coral, yellow, sage, sky blue), faded only a
#: little by the sun (house.gdshader fades them further).
PALETTES: Dict[str, List[str]] = {
    "losinj": [
        "#dba446",  # ochre
        "#db8a68",  # salmon
        "#e6a872",  # apricot
        "#eadbb2",  # cream
        "#98b1bd",  # blue-grey
        "#a3b47e",  # pale green
        "#da958a",  # pink
        "#efebe0",  # white
        "#e8c55e",  # yellow
    ],
    "village": [
        "#ece4d0",  # off-white
        "#e3cfa2",  # pale ochre
        "#e2c3b0",  # faded pink
        "#e6dcc8",  # cream
        "#f0ebe0",  # white
        "#d9c08c",  # ochre
    ],
    "susak": ["#ffffff"],
    # Istria: warm ochre, terracotta red, pale pink, cream and faded green.
    "istrian": [
        "#d9a650",  # ochre
        "#c9724f",  # terracotta red
        "#e3b8a8",  # pale pink
        "#ecdcb8",  # cream
        "#b4bd96",  # faded green
        "#e6c88a",  # straw
    ],
    "istrian_village": [
        "#ecdcb8",  # cream
        "#e3cfa2",  # pale ochre
        "#e3b8a8",  # pale pink
        "#f0ebe0",  # white
        "#d9a650",  # ochre
    ],
    # Bare stone, the few plastered houses cream or white.
    "dalmatian": ["#ece4d0", "#f0ebe0", "#e6dcc8"],
    "dalmatian_village": ["#ece4d0", "#f0ebe0", "#e6dcc8"],
    "korcula": ["#ece4d0", "#e6dcc8"],
}

#: The styles of the towns (tall houses, their storeys guessed as Lošinj's
#: harbour houses); the others are villages.
TOWN_STYLES = {"losinj", "istrian", "dalmatian", "korcula"}

#: The towns: their middle (longitude, latitude), the style, the boxes of
#: their buildings (south, west, north, east), how far around the middle they
#: reach (real metres), how many houses at most, and the landmarks (the model in
#: assets/models/landmarks/, the way of OpenStreetMap it stands for and, if
#: not the nearest, the water it looks over: longitude, latitude); and the
#: region they are in (without one: Lošinj). A town's name is the place of the
#: region it stands by.
#:
#: The towns of Istria are built of the Istrian kit (Rovinj and Pula of the
#: town houses, the villages lower), those of Dalmatia of the Dalmatian, the
#: old town of Korčula of its own.
TOWNS: Dict[str, dict] = {
    "veli_losinj": {
        "middle": (14.5015, 44.5215),
        "style": "losinj",
        "boxes": {"veli_losinj": (44.514, 14.488, 44.530, 14.512)},
        "reach": 550.0,
        "houses": 75,
        "landmarks": [
            ("veli_losinj_st_anthony_church", 441129565),
            ("veli_losinj_kula", 1118057685),
        ],
    },
    "rovenska": {
        "middle": (14.5090, 44.5150),
        "style": "losinj",
        "boxes": {"rovenska": (44.511, 14.503, 44.5175, 14.514)},
        "reach": 350.0,
        "houses": 25,
        "landmarks": [("rovenska_st_nicholas", 1312052555)],
    },
    "mali_losinj": {
        "middle": (14.4685, 44.5320),
        "style": "losinj",
        "boxes": {"mali_losinj": (44.518, 14.448, 44.548, 14.482)},
        "reach": 1100.0,
        "houses": 130,
        # Mala Gospa looks over the head of the harbour, not the bay behind.
        "landmarks": [("mali_losinj_mala_gospa", 130441636, (14.4685, 44.5330))],
    },
    "nerezine": {
        "middle": (14.3990, 44.6600),
        "style": "village",
        "boxes": {"nerezine": (44.652, 14.386, 44.668, 14.410)},
        "reach": 800.0,
        "houses": 55,
        "landmarks": [("nerezine_franciscan_monastery", 229811964)],
    },
    "osor": {
        "middle": (14.3930, 44.6935),
        "style": "village",
        "boxes": {"osor": (44.687, 14.385, 44.698, 14.400)},
        "reach": 450.0,
        "houses": 35,
        "landmarks": [("osor_cathedral_and_bell_tower", 301972586)],
    },
    "susak": {
        "middle": (14.3060, 44.5110),
        "style": "susak",
        "boxes": {"susak": (44.505, 14.293, 44.522, 14.320)},
        "reach": 900.0,
        "houses": 70,
        "landmarks": [("susak_st_nicholas", 512637002)],
    },
    "ilovik": {
        "middle": (14.5500, 44.4610),
        "style": "village",
        "boxes": {"ilovik_village": (44.452, 14.535, 44.470, 14.568)},
        "reach": 900.0,
        "houses": 35,
        "landmarks": [("ilovik_sts_peter_and_paul", 237188205)],
    },
    "unije": {
        "middle": (14.2490, 44.6360),
        "style": "village",
        "boxes": {"unije": (44.628, 14.236, 44.645, 14.258)},
        "reach": 700.0,
        "houses": 45,
        "landmarks": [("unije_st_andrew", 712271205)],
    },
    # Vis and Dubrovnik (chapter 3), of the Dalmatian kit; Komiža's Kaštel, the walls of Dubrovnik, Lovrijenac and the monastery
    # of Mljet stand as sights of their regions (RegionSights).
    "komiza": {
        "region": "vis",
        "middle": (16.0920, 43.0440),
        "style": "dalmatian_village",
        "boxes": {"komiza": (43.038, 16.085, 43.050, 16.100)},
        "reach": 600.0,
        "houses": 70,
        "landmarks": [],
    },
    "vis_town": {
        "region": "vis",
        "middle": (16.1880, 43.0610),
        "style": "dalmatian",
        "boxes": {"vis_town": (43.055, 16.178, 43.067, 16.200)},
        "reach": 800.0,
        "houses": 80,
        "landmarks": [],
    },
    "pomena": {
        "region": "dubrovnik",
        "middle": (17.3445, 42.7870),
        "style": "dalmatian_village",
        "boxes": {"pomena": (42.784, 17.339, 42.790, 17.349)},
        "reach": 300.0,
        "houses": 15,
        "landmarks": [],
    },
    # Ston, at the head of its channel.
    "mali_ston_bay": {
        "region": "dubrovnik",
        "middle": (17.6963, 42.8383),
        "style": "dalmatian_village",
        "boxes": {"ston": (42.834, 17.690, 42.842, 17.702)},
        "reach": 450.0,
        "houses": 35,
        "landmarks": [],
    },
    "lopud": {
        "region": "dubrovnik",
        "middle": (17.9420, 42.6880),
        "style": "dalmatian_village",
        "boxes": {"lopud": (42.684, 17.936, 42.692, 17.948)},
        "reach": 450.0,
        "houses": 30,
        "landmarks": [],
    },
    "dubrovnik_old_harbour": {
        "region": "dubrovnik",
        "middle": (18.1100, 42.6405),
        "style": "dalmatian",
        "boxes": {"dubrovnik": (42.636, 18.104, 42.645, 18.118)},
        "reach": 500.0,
        "houses": 100,
        "landmarks": [],
    },
    "gruz": {
        "region": "dubrovnik",
        "middle": (18.0880, 42.6600),
        "style": "dalmatian",
        "boxes": {"gruz": (42.655, 18.080, 42.665, 18.095)},
        "reach": 600.0,
        "houses": 50,
        "landmarks": [],
    },
    "cavtat": {
        "region": "dubrovnik",
        "middle": (18.2185, 42.5820),
        "style": "dalmatian_village",
        "boxes": {"cavtat": (42.578, 18.212, 42.586, 18.225)},
        "reach": 450.0,
        "houses": 40,
        "landmarks": [],
    },
    # Istria and Brijuni, of the Istrian kit.
    "fazana": {
        "region": "istria",
        "middle": (13.8030, 44.9275),
        "style": "istrian_village",
        "boxes": {"fazana": (44.921, 13.797, 44.933, 13.812)},
        "reach": 550.0,
        "houses": 45,
        "landmarks": [],
    },
    "brijuni": {
        "region": "istria",
        "middle": (13.7640, 44.9145),
        "style": "istrian_village",
        "boxes": {"brijuni": (44.906, 13.760, 44.918, 13.778)},
        "reach": 900.0,
        "houses": 15,
        "landmarks": [],
    },
    "pula": {
        "region": "istria",
        "middle": (13.8430, 44.8725),
        "style": "istrian",
        "boxes": {"pula": (44.862, 13.834, 44.882, 13.853)},
        "reach": 900.0,
        "houses": 100,
        "landmarks": [],
    },
    "rovinj": {
        "region": "istria",
        "middle": (13.6330, 45.0820),
        "style": "istrian",
        "boxes": {"rovinj": (45.076, 13.627, 45.088, 13.645)},
        "reach": 650.0,
        "houses": 100,
        "landmarks": [],
    },
    "medulin": {
        "region": "istria",
        "middle": (13.9320, 44.8190),
        "style": "istrian_village",
        "boxes": {"medulin": (44.812, 13.924, 44.826, 13.942)},
        "reach": 550.0,
        "houses": 40,
        "landmarks": [],
    },
    # Banjole and Volme share the bay of Paltana: Banjole on its west and
    # round its western cove, Volme at its head, by its little harbour.
    "banjole": {
        "region": "istria",
        "middle": (13.8610, 44.8220),
        "style": "istrian_village",
        "boxes": {"banjole": (44.8185, 13.8500, 44.8320, 13.8715)},
        "reach": 650.0,
        "houses": 40,
        "landmarks": [],
    },
    "volme": {
        "region": "istria",
        "middle": (13.8740, 44.8200),
        "style": "istrian_village",
        "boxes": {"volme": (44.8150, 13.8715, 44.8250, 13.8860)},
        "reach": 450.0,
        "houses": 25,
        "landmarks": [],
    },
    # The Kornati, and Šibenik and the Krka, of the Dalmatian kit; the fortress of St Nicholas and the cathedral of St James stand as
    # sights of the region (RegionSights).
    "sali": {
        "region": "kornati",
        "middle": (15.1650, 43.9375),
        "style": "dalmatian_village",
        "boxes": {"sali": (43.932, 15.156, 43.943, 15.172)},
        "reach": 700.0,
        "houses": 45,
        "landmarks": [],
    },
    "sibenik": {
        "region": "sibenik",
        "middle": (15.8910, 43.7350),
        "style": "dalmatian",
        "boxes": {"sibenik": (43.728, 15.884, 43.742, 15.900)},
        "reach": 700.0,
        "houses": 100,
        "landmarks": [],
    },
    "zlarin": {
        "region": "sibenik",
        "middle": (15.8365, 43.6975),
        "style": "dalmatian_village",
        "boxes": {"zlarin": (43.692, 15.830, 43.702, 15.843)},
        "reach": 500.0,
        "houses": 35,
        "landmarks": [],
    },
    "prvic": {
        "region": "sibenik",
        "middle": (15.7995, 43.7250),
        "style": "dalmatian_village",
        "boxes": {"prvic": (43.720, 15.793, 43.729, 15.806)},
        "reach": 450.0,
        "houses": 30,
        "landmarks": [],
    },
    "krapanj": {
        "region": "sibenik",
        "middle": (15.9165, 43.6730),
        "style": "dalmatian_village",
        "boxes": {"krapanj": (43.669, 15.911, 43.677, 15.922)},
        "reach": 350.0,
        "houses": 30,
        "landmarks": [],
    },
    # Along the inner arm of its bay, on both shores.
    "grebastica": {
        "region": "sibenik",
        "middle": (15.9620, 43.6345),
        "style": "dalmatian_village",
        "boxes": {"grebastica": (43.6290, 15.9480, 43.6440, 15.9760)},
        "reach": 600.0,
        "houses": 40,
        "landmarks": [],
    },
    # Korčula: its old town on its peninsula of its own kit, the villages of
    # the Dalmatian.
    "korcula_town": {
        "region": "korcula",
        "middle": (17.1360, 42.9615),
        "style": "korcula",
        "boxes": {"korcula_town": (42.9560, 17.1270, 42.9660, 17.1450)},
        "reach": 600.0,
        "houses": 90,
        "landmarks": [
            # Round towers of the walls: Kula Bokar and the Large Governor's
            # Tower (not the tower of All Saints: St Mark's, a sight of the
            # region, stands there in the game).
            ("korcula_wall_tower", 189342375),
            ("korcula_wall_tower", 583979912),
        ],
    },
    "lumbarda": {
        "region": "korcula",
        "middle": (17.1700, 42.9250),
        "style": "dalmatian_village",
        "boxes": {"lumbarda": (42.9200, 17.1600, 42.9310, 17.1800)},
        "reach": 500.0,
        "houses": 35,
        "landmarks": [],
    },
    "vela_luka": {
        "region": "korcula",
        "middle": (16.7140, 42.9620),
        "style": "dalmatian_village",
        "boxes": {"vela_luka": (42.9570, 16.7000, 42.9680, 16.7260)},
        "reach": 600.0,
        "houses": 45,
        "landmarks": [],
    },
    "orebic": {
        "region": "korcula",
        "middle": (17.1780, 42.9745),
        "style": "dalmatian_village",
        "boxes": {"orebic": (42.9700, 17.1650, 42.9800, 17.1900)},
        "reach": 600.0,
        "houses": 40,
        "landmarks": [],
    },
}

#: Not houses.
SKIPPED = {"roof", "ruins", "toilets", "garage", "garages", "container", "shed", "carport"}

#: The coast of the game is eight times shorter than the real one; a town's
#: houses spread along this many times as much of it, from its middle (the
#: place of the game) out.
SPREAD = 2.6
#: A real building is in the front row if it is this near the sea (real
#: metres) and no other building stands between it and the sea.
FRONT = 45.0
#: The front of a house of the front row stands this far in from the coast of
#: the game (the rocky shore is drawn up to 2.5 m in), its neighbours this far
#: apart.
QUAY_FRONT = 5.0
GAP = 0.25
#: The rows behind start this far in from the coast of the game and climb
#: this many game metres per real metre from the sea, up to this far.
BACK_FROM = 18.0
BACK_RISE = 0.22
BACK_TO = 110.0
#: Every corner of a house is at least this far in from the coast of the game,
#: and the houses keep this far apart (metres).
LAND_MARGIN = 3.5
APART = 0.4
#: The rows of the coast's edges for the test of what is land (metres).
ROW = 5.0
#: A house behind faces the sea unless its real front is this near it (cosine).
FACING = 0.9
#: The houses of the second row (this near the sea, real metres) fill the gaps
#: of the front row; the front row has at most this share of a town's houses.
SECOND = 90.0
FRONT_SHARE = 0.6
#: A footprint wider than this along its front is a row of houses.
ROW_SPLIT = 15.0


def download(name: str, box: Sequence[float]) -> dict:
    """The buildings of the box (cached)."""
    path = REPO / ".cache" / "map" / f"towns_{name}.json"
    if not path.exists():
        south, west, north, east = box
        bbox = f"{south},{west},{north},{east}"
        query = (
            f'[out:json][timeout:120];(way["building"]({bbox});'
            f'relation["building"]({bbox}););out geom;'
        )
        data = urllib.parse.urlencode({"data": query}).encode()
        for server in SERVERS * 2:
            try:
                request = urllib.request.Request(
                    server, data=data, headers={"User-Agent": "be-a-dolphin-map/1.0"}
                )
                with urllib.request.urlopen(request, timeout=180) as response:
                    body = response.read()
                json.loads(body)
                break
            except Exception as error:  # pylint: disable=broad-except
                print(f"{server}: {error}", file=sys.stderr)
                time.sleep(10)
        else:
            raise SystemExit("Every Overpass server failed; try again later.")
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(body)
    return json.loads(path.read_text(encoding="utf-8"))


def glb_extent(path: pathlib.Path) -> Tuple[float, float, float, float]:
    """The footprint of a made model: (min x, max x, min z, max z), metres."""
    blob = path.read_bytes()
    length = struct.unpack("<I", blob[12:16])[0]
    gltf = json.loads(blob[20 : 20 + length])
    low = [math.inf, math.inf]
    high = [-math.inf, -math.inf]
    for node in gltf["nodes"]:
        if "mesh" not in node:
            continue
        move = node.get("translation", [0.0, 0.0, 0.0])
        for primitive in gltf["meshes"][node["mesh"]]["primitives"]:
            accessor = gltf["accessors"][primitive["attributes"]["POSITION"]]
            for axis, k in ((0, 0), (1, 2)):
                low[axis] = min(low[axis], accessor["min"][k] + move[k])
                high[axis] = max(high[axis], accessor["max"][k] + move[k])
    return (low[0], high[0], low[1], high[1])


class Projection:
    """Longitude and latitude to the metres of the game, as make_region.py."""

    def __init__(self, box: Sequence[float], scale: float) -> None:
        west, south, east, north = box
        self.middle = ((west + east) / 2.0, (south + north) / 2.0)
        self.k = math.cos(math.radians(self.middle[1])) * 111_320.0
        self.scale = scale

    def real(self, lon: float, lat: float) -> Point:
        """Real metres east and north of the middle."""
        return ((lon - self.middle[0]) * self.k, (lat - self.middle[1]) * 111_320.0)

    def game(self, real: Point) -> Point:
        return (real[0] / self.scale, real[1] / self.scale)


def sub(a: Point, b: Point) -> Point:
    return (a[0] - b[0], a[1] - b[1])


def dot(a: Point, b: Point) -> float:
    return a[0] * b[0] + a[1] * b[1]


def norm(a: Point) -> Point:
    n = math.hypot(a[0], a[1]) or 1.0
    return (a[0] / n, a[1] / n)


def nearest_on(point: Point, segments: Sequence[Tuple[Point, Point]]) -> Tuple[float, Point, int]:
    """The distance to the nearest of the segments, the point on it, its index."""
    best = (math.inf, point, -1)
    for index, (a, b) in enumerate(segments):
        ab = sub(b, a)
        t = max(0.0, min(1.0, dot(sub(point, a), ab) / max(dot(ab, ab), 1e-9)))
        c = (a[0] + ab[0] * t, a[1] + ab[1] * t)
        d = math.hypot(point[0] - c[0], point[1] - c[1])
        if d < best[0]:
            best = (d, c, index)
    return best


class Coast:
    """The coast of the game near a town: rings, their segments, arc lengths."""

    def __init__(self, rings: Sequence[Sequence[Point]], around: Point, reach: float) -> None:
        self.rings = [
            ring
            for ring in rings
            if any(math.hypot(p[0] - around[0], p[1] - around[1]) < reach + 400 for p in ring)
        ]
        self.segments: List[Tuple[Point, Point]] = []
        self.owner: List[Tuple[int, float]] = []  # ring, arc length at its start
        for r, ring in enumerate(self.rings):
            arc = 0.0
            for i in range(len(ring)):
                a, b = ring[i], ring[(i + 1) % len(ring)]
                if min(math.hypot(a[0] - around[0], a[1] - around[1]), 1e9) < reach + 300:
                    self.segments.append((a, b))
                    self.owner.append((r, arc))
                arc += math.hypot(b[0] - a[0], b[1] - a[1])
        # The edges of the rings by rows of ROW metres, for inside().
        self.rows: Dict[int, List[Tuple[float, float, float, float]]] = {}
        for ring in self.rings:
            for i in range(len(ring)):
                (ax, ay), (bx, by) = ring[i], ring[(i + 1) % len(ring)]
                for row in range(math.floor(min(ay, by) / ROW), math.floor(max(ay, by) / ROW) + 1):
                    self.rows.setdefault(row, []).append((ax, ay, bx, by))
        self.lengths = [
            sum(
                math.hypot(r[(i + 1) % len(r)][0] - p[0], r[(i + 1) % len(r)][1] - p[1])
                for i, p in enumerate(r)
            )
            for r in self.rings
        ]
        # The middle of the town on each ring: its point nearest the place.
        self.middles: Dict[int, float] = {}
        best: Dict[int, float] = {}
        for index, (a, b) in enumerate(self.segments):
            d, c, _ = nearest_on(around, [(a, b)])
            ring, start = self.owner[index]
            if d < best.get(ring, math.inf):
                best[ring] = d
                self.middles[ring] = start + math.hypot(c[0] - a[0], c[1] - a[1])

    def spread(self, ring: int, arc: float) -> float:
        """The arc length SPREAD times as far from the middle of the town."""
        middle = self.middles.get(ring, arc)
        length = self.lengths[ring]
        delta = (arc - middle + length / 2.0) % length - length / 2.0
        return middle + delta * SPREAD

    def inside(self, point: Point) -> bool:
        """Whether the point is on land (crossings of a ray to the east)."""
        count = 0
        x, y = point
        for ax, ay, bx, by in self.rows.get(math.floor(y / ROW), []):
            if (ay > y) != (by > y) and x < ax + (y - ay) * (bx - ax) / (by - ay):
                count += 1
        return count % 2 == 1

    def signed(self, point: Point) -> float:
        """Positive at sea, negative on land."""
        d = nearest_on(point, self.segments)[0]
        return -d if self.inside(point) else d

    def snap(self, point: Point) -> Tuple[int, float]:
        """The ring and the arc length of the nearest point of the coast."""
        _, c, index = nearest_on(point, self.segments)
        ring, start = self.owner[index]
        a = self.segments[index][0]
        return ring, start + math.hypot(c[0] - a[0], c[1] - a[1])

    def at(self, ring: int, arc: float) -> Point:
        """The point of the ring at an arc length."""
        points = self.rings[ring]
        arc %= self.lengths[ring]
        for i in range(len(points)):
            a, b = points[i], points[(i + 1) % len(points)]
            step = math.hypot(b[0] - a[0], b[1] - a[1])
            if arc <= step or i == len(points) - 1:
                t = arc / max(step, 1e-9)
                return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            arc -= step
        return points[0]

    def out(self, ring: int, arc: float, wide: float) -> Point:
        """Out to sea, square to the chord of the coast `wide` long at the arc."""
        a = self.at(ring, arc - wide / 2.0)
        b = self.at(ring, arc + wide / 2.0)
        along = norm(sub(b, a))
        out = (along[1], -along[0])
        middle = self.at(ring, arc)
        probe = (middle[0] + out[0] * 1.0, middle[1] + out[1] * 1.0)
        return out if not self.inside(probe) else (-out[0], -out[1])


class Box:
    """A footprint in the game: middle, half sizes, the direction of its front."""

    def __init__(self, middle: Point, half_wide: float, half_deep: float, front: Point) -> None:
        self.middle = middle
        self.half = (half_wide, half_deep)
        self.front = norm(front)
        # The model's +X (the 3D world's z is the rules' -y).
        self.side = (-self.front[1], self.front[0])

    def corners(self) -> List[Point]:
        out = []
        for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            out.append(
                (
                    self.middle[0]
                    + self.side[0] * sx * self.half[0]
                    + self.front[0] * sz * self.half[1],
                    self.middle[1]
                    + self.side[1] * sx * self.half[0]
                    + self.front[1] * sz * self.half[1],
                )
            )
        return out

    def overlaps(self, other: "Box", apart: float) -> bool:
        """Separating axes of two oriented rectangles."""
        if math.hypot(*sub(self.middle, other.middle)) > (
            math.hypot(*self.half) + math.hypot(*other.half) + apart
        ):
            return False
        for axis in (self.side, self.front, other.side, other.front):
            a = [dot(c, axis) for c in self.corners()]
            b = [dot(c, axis) for c in other.corners()]
            if max(a) + apart <= min(b) or max(b) + apart <= min(a):
                return False
        return True


def obb(points: Sequence[Point]) -> Tuple[float, float, Point]:
    """The smallest oriented box: its length, its width, the direction of its length."""
    best = (math.inf, 0.0, 0.0, (1.0, 0.0))
    for i in range(len(points) - 1):
        u = sub(points[i + 1], points[i])
        if math.hypot(*u) < 0.3:
            continue
        u = norm(u)
        v = (-u[1], u[0])
        a = [dot(p, u) for p in points]
        b = [dot(p, v) for p in points]
        long, short = max(a) - min(a), max(b) - min(b)
        if long * short < best[0]:
            best = (long * short, long, short, u)
    long, short, u = best[1], best[2], best[3]
    if short > long:
        long, short, u = short, long, (-u[1], u[0])
    return long, short, u


def colour_of(tags: Dict[str, str], style: str, key: int) -> str:
    named = {
        "white": "#f0ece2",
        "yellow": "#e9cf8c",
        "beige": "#eedfc0",
        "pink": "#e8b8b0",
        "orange": "#eec095",
        "red": "#d08a78",
        "grey": "#d8d2c6",
        "gray": "#d8d2c6",
        "blue": "#b4c0c6",
        "green": "#bccaa8",
    }
    colour = tags.get("building:colour", "").strip().lower()
    if colour.startswith("#") and len(colour) == 7:
        return colour
    if colour in named:
        return named[colour]
    palette = PALETTES[style]
    return palette[key % len(palette)]


def storeys_of(tags: Dict[str, str], style: str, area: float, front: bool) -> int:
    levels = tags.get("building:levels", "")
    if levels.isdigit() and int(levels) > 0:
        return min(int(levels), 5)
    if style in TOWN_STYLES:
        return 4 if area > 220 else 3 if (front or area > 110) else 2
    if style == "susak":
        return 1 if area < 35 else 2
    return 1 if area < 45 else 2


def kit_sizes(model: str) -> Tuple[float, int]:
    """The width and the storeys a kit model's name gives."""
    parts = model.split("_")
    wide = next(float(p[1:]) for p in parts if p.startswith("w") and p[1:].isdigit())
    storeys = next(int(p[1:]) for p in parts if p.startswith("s") and p[1:].isdigit())
    return wide, storeys


def choose(models: Sequence[str], wide: float, storeys: int, rng: random.Random) -> str:
    """The model whose width and storeys fit best (ties at random)."""
    scored = []
    for model in models:
        w, s = kit_sizes(model)
        scored.append(
            (abs(w - wide) / max(wide, 1.0) + 0.3 * abs(s - storeys) + rng.random() * 0.15, model)
        )
    return min(scored)[1]


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--region", default="losinj")
    args = parser.parse_args()
    region_dir = REPO / "data" / "regions" / args.region
    coast_data = json.loads((region_dir / "coast.json").read_text(encoding="utf-8"))
    projection = Projection(coast_data["box_degrees"], coast_data["scale"])
    game_rings = [[tuple(p) for p in island["points"]] for island in coast_data["islands"]]

    # The real coastline (make_region.py's download), in real metres.
    coastline = json.loads(
        (REPO / ".cache" / "map" / f"{args.region}_coastline.json").read_text(encoding="utf-8")
    )
    real_coast: List[Tuple[Point, Point]] = []
    for element in coastline["elements"]:
        points = [projection.real(n["lon"], n["lat"]) for n in element.get("geometry", [])]
        real_coast.extend(zip(points, points[1:]))

    sizes: Dict[str, Tuple[float, float, float, float]] = {}
    for folder in ("towns", "landmarks"):
        for path in sorted((REPO / "assets" / "models" / folder).glob("*.glb")):
            sizes[path.stem] = glb_extent(path)

    towns_out: Dict[str, dict] = {}
    # What stands already, in every town (their spread may meet).
    placed: List[Box] = []
    for town, spec in TOWNS.items():
        if spec.get("region", "losinj") != args.region:
            continue
        rng = random.Random(town)
        style = spec["style"]
        elements: Dict[int, dict] = {}
        for name, box in spec["boxes"].items():
            for element in download(name, box)["elements"]:
                if element["type"] == "way" and "geometry" in element:
                    elements[element["id"]] = element
        place = projection.game(projection.real(*spec["middle"]))
        coast = Coast(game_rings, place, spec["reach"] / projection.scale)
        reals = [
            pair
            for pair in real_coast
            if math.hypot(*sub(projection.game(pair[0]), place)) * projection.scale
            < spec["reach"] + 600
        ]
        landmarks_out = []
        landmark_ids = {landmark[1] for landmark in spec["landmarks"]}

        # The landmarks: near their real places, on land, clear of each other.
        for model, way, *over in spec["landmarks"]:
            element = elements.get(way)
            if element is None or model not in sizes:
                print(f"{town}: no way {way} or no model {model}", file=sys.stderr)
                continue
            points = [projection.real(n["lon"], n["lat"]) for n in element["geometry"]]
            middle = (
                sum(p[0] for p in points) / len(points),
                sum(p[1] for p in points) / len(points),
            )
            _, _, axis = obb(points)
            x0, x1, z0, z1 = sizes[model]
            # Where along the coast of the game (spread out), as far up as it is.
            away, shore, _ = nearest_on(middle, reals)
            if over:
                shore = projection.real(*over[0])
                away = math.hypot(*sub(shore, middle))
            ring, arc = coast.snap(projection.game(shore))
            arc = coast.spread(ring, arc)
            out = coast.out(ring, arc, 20.0)
            on_coast = coast.at(ring, arc)
            inland = QUAY_FRONT + (z1 - z0) / 2.0 + away * BACK_RISE
            start = (on_coast[0] - out[0] * inland, on_coast[1] - out[1] * inland)
            spot = landmark_spot(coast, start, axis, out, (x0, x1, z0, z1), placed)
            if spot is None:
                print(f"{town}: no room for {model}", file=sys.stderr)
                continue
            box, origin, front = spot
            placed.append(box)
            landmarks_out.append(
                {
                    "model": model,
                    "x": round(origin[0], 2),
                    "y": round(origin[1], 2),
                    "yaw": round(math.atan2(front[0], -front[1]), 4),
                    "osm": f"way/{way}",
                }
            )

        # The buildings: footprints, how far from the sea, whether in front.
        buildings = []
        for way, element in elements.items():
            tags = element.get("tags", {})
            if way in landmark_ids or tags.get("building") in SKIPPED:
                continue
            if tags.get("amenity") == "place_of_worship":
                continue
            points = [projection.real(n["lon"], n["lat"]) for n in element["geometry"]]
            middle = (
                sum(p[0] for p in points[:-1]) / max(len(points) - 1, 1),
                sum(p[1] for p in points[:-1]) / max(len(points) - 1, 1),
            )
            if math.hypot(*sub(projection.game(middle), place)) * projection.scale > spec["reach"]:
                continue
            long, short, axis = obb(points)
            if long * short < 20.0:
                continue
            away, shore, _ = nearest_on(middle, reals)
            buildings.append(
                {
                    "id": way,
                    "tags": tags,
                    "middle": middle,
                    "long": long,
                    "short": short,
                    "axis": axis,
                    "area": long * short,
                    "away": away,
                    "shore": shore,
                }
            )
        for b in buildings:
            b["front"] = b["away"] < FRONT and not any(
                blocks(o, b) for o in buildings if o is not b and o["away"] < b["away"]
            )

        houses_out = []
        kit = KITS[style]

        def add(model: str, box: Box, scale: float, building: dict, row: str) -> None:
            placed.append(box)
            houses_out.append(
                {
                    "model": model,
                    "x": round(box.middle[0], 2),
                    "y": round(box.middle[1], 2),
                    "yaw": round(math.atan2(box.front[0], -box.front[1]), 4),
                    "scale": round(scale, 3),
                    "colour": colour_of(building["tags"], style, building["id"]),
                    "row": row,
                    "osm": f"way/{building['id']}",
                }
            )

        # The front row: along the coast of the game, in the real order; then
        # the houses of the second row fill its gaps.
        limit = spec["houses"]
        for row in (
            [b for b in buildings if b["front"]],
            [b for b in buildings if not b["front"] and b["away"] < SECOND],
        ):
            for ring, arc, wide, b in quay(row, coast, projection):
                if len(houses_out) >= limit * FRONT_SHARE:
                    break
                storeys = storeys_of(b["tags"], style, wide * min(b["short"], 12.0), True)
                model = choose(kit["front"], wide, storeys, rng)
                x0, x1, z0, z1 = sizes[model]
                made = x1 - x0
                scale = max(0.88, min(1.12, wide / made))
                depth = (z1 - z0) / 2.0
                # Where it fits nearest its place along the coast.
                for shift in (0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0):
                    out = coast.out(ring, arc + shift, max(made, 6.0))
                    on_coast = coast.at(ring, arc + shift)
                    middle = (
                        on_coast[0] - out[0] * (QUAY_FRONT + depth),
                        on_coast[1] - out[1] * (QUAY_FRONT + depth),
                    )
                    box = Box(middle, made * scale / 2.0, depth, out)
                    if fits(box, coast, placed):
                        add(model, box, scale, b, "front")
                        break

        # The rows behind: each at its place along the shore, up the slope.
        used = {h["osm"] for h in houses_out}
        back = [b for b in buildings if not b["front"] and f"way/{b['id']}" not in used]
        rng.shuffle(back)
        back.sort(key=lambda b: int(b["away"] // 40.0))
        for b in back:
            if len(houses_out) >= limit:
                break
            ring, arc = coast.snap(projection.game(b["shore"]))
            arc = coast.spread(ring, arc)
            out = coast.out(ring, arc, 10.0)
            inland = min(BACK_TO, BACK_FROM + b["away"] * BACK_RISE)
            on_coast = coast.at(ring, arc)
            side = (out[1], -out[0])
            # A little to either side, so that the rows do not line up.
            shift = rng.uniform(-3.0, 3.0)
            middle = (
                on_coast[0] - out[0] * inland + side[0] * shift,
                on_coast[1] - out[1] * inland + side[1] * shift,
            )
            # Its front is the side of its real box most toward the sea, or
            # straight to the sea if that side is much askew (the sides of the
            # houses of the kit are bare: they stand wall to wall).
            axis = b["axis"]
            normal = (-axis[1], axis[0])
            if abs(dot(axis, out)) > abs(dot(normal, out)):
                front_dir = axis if dot(axis, out) > 0 else (-axis[0], -axis[1])
                wide = b["short"]
            else:
                front_dir = normal if dot(normal, out) > 0 else (-normal[0], -normal[1])
                wide = b["long"]
            if dot(front_dir, out) < FACING:
                front_dir = out
            if wide > ROW_SPLIT:
                wide = 8.0 + rng.random() * 4.0
            storeys = storeys_of(b["tags"], style, b["area"], False)
            model = choose(kit["back"], wide, storeys, rng)
            x0, x1, z0, z1 = sizes[model]
            scale = max(0.88, min(1.12, wide / (x1 - x0)))
            box = Box(middle, (x1 - x0) * scale / 2.0, (z1 - z0) / 2.0, front_dir)
            if not fits(box, coast, placed):
                continue
            add(model, box, scale, b, "back")
        fronts = sum(1 for h in houses_out if h["row"] == "front")
        print(
            f"{town}: {len(buildings)} buildings ({sum(b['front'] for b in buildings)} in front),"
            f" {len(landmarks_out)} landmarks, {fronts} houses in front,"
            f" {len(houses_out) - fronts} behind",
            file=sys.stderr,
        )
        towns_out[town] = {"landmarks": landmarks_out, "houses": houses_out}

    out = {
        "comment": "Generated by dev/map/make_towns.py from OpenStreetMap (ODbL). Do not edit.",
        "attribution": "© OpenStreetMap contributors",
        "towns": towns_out,
    }
    target = region_dir / "towns.json"
    target.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"Wrote {target.relative_to(REPO)}", file=sys.stderr)


def quay(
    row: Sequence[dict], coast: Coast, projection: Projection
) -> List[Tuple[int, float, float, dict]]:
    """The houses of a row along the coast of the game: ring, arc, width, building."""
    out = []
    for b in row:
        along = (-b["axis"][1], b["axis"][0])
        to_sea = norm(sub(b["shore"], b["middle"]))
        # Its front is the side of its box that faces the sea.
        wide = b["long"] if abs(dot(along, to_sea)) > abs(dot(b["axis"], to_sea)) else b["short"]
        pieces = max(1, round(wide / 8.0)) if wide > ROW_SPLIT else 1
        ring, arc = coast.snap(projection.game(b["shore"]))
        arc = coast.spread(ring, arc)
        # The pieces of a long row side by side.
        for k in range(pieces):
            out.append((ring, arc + (k - (pieces - 1) / 2) * 2.0, wide / pieces, b))
    out.sort(key=lambda f: (f[0], f[1]))
    return out


def blocks(other: dict, b: dict) -> bool:
    """Whether `other` stands between `b` and the sea."""
    to_sea = sub(b["shore"], b["middle"])
    length = math.hypot(*to_sea)
    if length < 1e-6:
        return False
    u = (to_sea[0] / length, to_sea[1] / length)
    rel = sub(other["middle"], b["middle"])
    t = dot(rel, u)
    lateral = abs(rel[0] * u[1] - rel[1] * u[0])
    return 0.15 * length < t < length and lateral < max(4.0, other["short"] * 0.5)


def fits(box: Box, coast: Coast, placed: Sequence[Box]) -> bool:
    """On land, clear of the coast and of what stands already."""
    for corner in box.corners() + [box.middle]:
        if coast.signed(corner) > -LAND_MARGIN:
            return False
    return not any(box.overlaps(other, APART) for other in placed)


def landmark_spot(
    coast: Coast,
    near: Point,
    axis: Point,
    out: Point,
    extent: Tuple[float, float, float, float],
    placed: Sequence[Box],
) -> Optional[Tuple[Box, Point, Point]]:
    """Where a landmark fits nearest its real place, facing the sea (out)."""
    x0, x1, z0, z1 = extent
    # Facing the sea: its real long axis, the end toward the sea, unless that
    # axis runs along the coast.
    front = axis if dot(axis, out) > 0 else (-axis[0], -axis[1])
    if abs(dot(front, out)) < 0.5:
        front = out
    side = (-front[1], front[0])
    for radius in [0.0] + [2.0 * k for k in range(1, 60)]:
        steps = 1 if radius == 0.0 else max(8, int(radius))
        for k in range(steps):
            angle = 2 * math.pi * k / steps
            at = (near[0] + math.cos(angle) * radius, near[1] + math.sin(angle) * radius)
            # The model's footprint is not centred on its origin.
            cx, cz = (x0 + x1) / 2.0, (z0 + z1) / 2.0
            middle = (at[0] + side[0] * cx + front[0] * cz, at[1] + side[1] * cx + front[1] * cz)
            box = Box(middle, (x1 - x0) / 2.0, (z1 - z0) / 2.0, front)
            if fits(box, coast, placed):
                return box, at, front
    return None


if __name__ == "__main__":
    main()
