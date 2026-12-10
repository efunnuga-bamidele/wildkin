"""Generate game/data/{types,moves,traits,species,items}.json from the design.

Run: python3 game/data/build/build_data.py
Source of names/lines: game/data/kin_roster.csv. Numbers are first-pass (GDD §7, §8, §9, §12).
Deterministic: same input -> same output.
"""
import csv
import hashlib
import json
import pathlib

DATA = pathlib.Path(__file__).resolve().parents[1]
ELEMENTS = ["Ember", "Tide", "Grove", "Gale", "Stone", "Shade", "Frost", "Volt", "Metal", "Spirit"]

# GDD §6.1, rows = attacking element, only non-1.0 entries.
CHART_ROWS = {
    "Ember":  [0.5, 0.5, 2, 1, 0.5, 1, 2, 1, 2, 1],
    "Tide":   [2, 0.5, 0.5, 1, 2, 1, 0.5, 1, 1, 1],
    "Grove":  [0.5, 2, 0.5, 0.5, 2, 1, 1, 2, 0.5, 1],
    "Gale":   [1, 1, 2, 1, 0.5, 2, 1, 0.5, 0.5, 1],
    "Stone":  [2, 1, 0.5, 2, 1, 0.5, 1, 2, 0.5, 1],
    "Shade":  [1, 1, 1, 0.5, 2, 2, 1, 1, 0.5, 2],
    "Frost":  [0.5, 1, 2, 2, 1, 1, 0.5, 1, 0.5, 1],
    "Volt":   [1, 2, 0.5, 2, 0.5, 1, 1, 0.5, 2, 1],
    "Metal":  [0.5, 0.5, 1, 1, 2, 1, 2, 1, 0.5, 2],
    "Spirit": [1, 1, 1, 2, 1, 2, 1, 1, 0.5, 0.5],
}

WEATHER = {"sun": ["Ember", "Grove"], "rain": ["Tide"], "snow": ["Frost"], "wind": ["Gale"],
           "storm": ["Volt"], "fog": ["Shade", "Spirit"]}
WEATHER_WEAKEN = {"rain": ["Ember"]}

# ------------------------------------------------------------------ moves
# Damaging tiers: (power, category, accuracy, uses)
TIERS = [(40, "strike", 1.0, 30), (40, "focus", 1.0, 30), (55, "strike", 1.0, 25), (55, "focus", 1.0, 25),
         (65, "strike", 1.0, 20), (70, "focus", 1.0, 15), (80, "strike", 1.0, 15), (85, "focus", 1.0, 10),
         (100, "strike", 0.9, 10), (110, "focus", 0.85, 5)]

EL_MOVES = {
    "Ember": ["Spark Flick", "Ember Puff", "Cinder Claw", "Heat Shimmer", "Flare Lash", "Kindle Beam",
              "Blaze Rush", "Forge Breath", "Inferno Crash", "Sunburst"],
    "Tide": ["Splash Jab", "Droplet Shot", "Fin Slap", "Ripple Bolt", "Current Crash", "Brine Spray",
             "Tidal Ram", "Undertow", "Breaker Slam", "Maelstrom Call"],
    "Grove": ["Leaf Nick", "Seed Pop", "Vine Snap", "Petal Swirl", "Bark Bash", "Sap Beam",
              "Thorn Barrage", "Bloom Burst", "Timber Fall", "Verdant Storm"],
    "Gale": ["Gust Peck", "Breeze Puff", "Wing Clip", "Air Slice", "Dive Swoop", "Zephyr Ring",
             "Cyclone Dive", "Tempest Howl", "Sky Lance", "Gale Force"],
    "Stone": ["Pebble Toss", "Grit Spray", "Rock Knock", "Crystal Ray", "Boulder Roll", "Geode Beam",
              "Quake Slam", "Rune Pulse", "Landslide Crush", "Mountain Roar"],
    "Shade": ["Shadow Nip", "Gloom Puff", "Dusk Claw", "Night Whisper", "Umbral Strike", "Hex Bolt",
              "Night Rend", "Moonless Wave", "Eclipse Fang", "Void Hymn"],
    "Frost": ["Frost Bite", "Snow Puff", "Rime Shard", "Chill Ray", "Hail Hammer", "Aurora Ray",
              "Glacier Fall", "Whiteout Gale", "Permafrost Crush", "Polar Nova"],
    "Volt": ["Zap Tap", "Static Pop", "Volt Snap", "Charge Ray", "Arc Tackle", "Coil Pulse",
             "Storm Lance", "Dynamo Burst", "Thunder Ram", "Skybolt Fury"],
    "Metal": ["Iron Tap", "Rivet Shot", "Gear Grind", "Chime Ray", "Bolt Bash", "Magnet Pulse",
              "Anvil Drop", "Resonance Ring", "Piston Press", "Forge Hammer"],
    "Spirit": ["Glow Touch", "Mote Spark", "Halo Strike", "Halo Beam", "Vow Strike", "Lumen Ray",
               "Radiant Surge", "Memory Echo", "Dawn Lance", "Heartlight"],
}

# Side effect added to damaging tiers 2..9 by element (index -> effect).
EL_SIDE = {
    "Ember": {"kind": "status", "status": "scorch", "chance": 0.1},
    "Tide": {"kind": "stat", "target": "foe", "stat": "spd", "stages": -1, "chance": 0.1},
    "Grove": {"kind": "status", "status": "blight", "chance": 0.1},
    "Gale": {"kind": "high_crit"},
    "Stone": {"kind": "daze", "chance": 0.1},
    "Shade": {"kind": "stat", "target": "foe", "stat": "res", "stages": -1, "chance": 0.1},
    "Frost": {"kind": "status", "status": "chill", "chance": 0.1},
    "Volt": {"kind": "status", "status": "jolt", "chance": 0.1},
    "Metal": {"kind": "stat", "target": "foe", "stat": "def", "stages": -1, "chance": 0.1},
    "Spirit": {"kind": "drain", "fraction": 0.25},
}

EL_STATUS = {
    "Ember": [("Smolder", {"kind": "status", "status": "scorch", "chance": 1.0}, 0.85),
              ("Stoke", {"kind": "stat", "target": "self", "stat": "atk", "stages": 2}, None),
              ("Glare", {"kind": "stat", "target": "foe", "stat": "def", "stages": -1}, 1.0),
              ("Kindle Sky", {"kind": "weather", "weather": "sun"}, None)],
    "Tide": [("Lull Wave", {"kind": "status", "status": "drowse", "chance": 1.0}, 0.7),
             ("Shell Up", {"kind": "stat", "target": "self", "stat": "def", "stages": 2}, None),
             ("Soak", {"kind": "stat", "target": "foe", "stat": "atk", "stages": -1}, 1.0),
             ("Rain Song", {"kind": "weather", "weather": "rain"}, None)],
    "Grove": [("Spore Puff", {"kind": "status", "status": "blight", "chance": 1.0}, 0.85),
              ("Root Down", {"kind": "root_heal", "fraction": 0.0625}, None),
              ("Pollen Haze", {"kind": "stat", "target": "foe", "stat": "acc", "stages": -1}, 1.0),
              ("Photosynth", {"kind": "heal", "fraction": 0.5}, None)],
    "Gale": [("Whirl", {"kind": "daze", "chance": 1.0}, 0.9),
             ("Feather Fluff", {"kind": "stat", "target": "self", "stat": "eva", "stages": 1}, None),
             ("Downdraft", {"kind": "stat", "target": "foe", "stat": "spd", "stages": -2}, 1.0),
             ("Wind Call", {"kind": "weather", "weather": "wind"}, None)],
    "Stone": [("Grit Cloud", {"kind": "stat", "target": "foe", "stat": "acc", "stages": -1}, 1.0),
              ("Stone Skin", {"kind": "stat", "target": "self", "stat": "def", "stages": 2}, None),
              ("Pin Down", {"kind": "root", "target": "foe"}, 1.0),
              ("Fortify", {"kind": "stats", "target": "self", "stats": {"def": 1, "res": 1}}, None)],
    "Shade": [("Hex Whisper", {"kind": "status", "status": "drowse", "chance": 1.0}, 0.7),
              ("Sneak Shroud", {"kind": "stat", "target": "self", "stat": "eva", "stages": 1}, None),
              ("Dread Stare", {"kind": "stat", "target": "foe", "stat": "atk", "stages": -1}, 1.0),
              ("Mist Call", {"kind": "weather", "weather": "fog"}, None)],
    "Frost": [("Chill Mist", {"kind": "status", "status": "chill", "chance": 1.0}, 0.8),
              ("Frost Coat", {"kind": "stats", "target": "self", "stats": {"def": 1, "res": 1}}, None),
              ("Numbing Cold", {"kind": "stat", "target": "foe", "stat": "spd", "stages": -1}, 1.0),
              ("Snow Call", {"kind": "weather", "weather": "snow"}, None)],
    "Volt": [("Static Field", {"kind": "status", "status": "jolt", "chance": 1.0}, 0.9),
             ("Charge Up", {"kind": "stat", "target": "self", "stat": "foc", "stages": 2}, None),
             ("Short Circuit", {"kind": "stat", "target": "foe", "stat": "spd", "stages": -1}, 1.0),
             ("Storm Call", {"kind": "weather", "weather": "storm"}, None)],
    "Metal": [("Polish", {"kind": "stat", "target": "self", "stat": "def", "stages": 2}, None),
              ("Tune Up", {"kind": "stats", "target": "self", "stats": {"atk": 1, "spd": 1}}, None),
              ("Rust Cloud", {"kind": "stat", "target": "foe", "stat": "def", "stages": -2}, 0.9),
              ("Ring Out", {"kind": "daze", "chance": 1.0}, 0.8)],
    "Spirit": [("Soothe", {"kind": "heal", "fraction": 0.4}, None),
               ("Blessing", {"kind": "stat", "target": "self", "stat": "res", "stages": 2}, None),
               ("Lull Light", {"kind": "status", "status": "drowse", "chance": 1.0}, 0.7),
               ("Ward Light", {"kind": "guard"}, None)],
}

NEUTRAL = [
    ("Bump", 35, "strike", 1.0, 35, 0, {}),
    ("Scratch Swipe", 40, "strike", 1.0, 35, 0, {}),
    ("Quick Dart", 40, "strike", 1.0, 30, 1, {}),
    ("Echo Cry", 40, "focus", 1.0, 30, 0, {}),
    ("Pounce", 55, "strike", 0.95, 25, 0, {}),
    ("Tumble Charge", 70, "strike", 1.0, 20, 0, {"kind": "recoil", "fraction": 0.25}),
    ("Star Shower", 60, "focus", 1.0, 20, 0, {}),
    ("Body Bash", 85, "strike", 1.0, 15, 0, {}),
    ("Fury Paws", 75, "strike", 0.9, 15, 0, {"kind": "high_crit"}),
    ("Wild Roar", 85, "focus", 1.0, 10, 0, {}),
    ("Last Stand", 120, "strike", 1.0, 5, 0, {"kind": "recoil", "fraction": 0.33}),
    ("Rally", 0, "status", None, 20, 0, {"kind": "stat", "target": "self", "stat": "atk", "stages": 1}),
    ("Guard Up", 0, "status", None, 10, 2, {"kind": "guard"}),
    ("Focus Breath", 0, "status", None, 20, 0, {"kind": "stat", "target": "self", "stat": "foc", "stages": 1}),
    ("Hum", 0, "status", 0.6, 15, 0, {"kind": "status", "status": "drowse", "chance": 1.0}),
    ("Stare Down", 0, "status", 1.0, 30, 0, {"kind": "stat", "target": "foe", "stat": "def", "stages": -1}),
    ("Rest Nap", 0, "status", None, 5, 0, {"kind": "rest"}),
    ("Feint Step", 0, "status", None, 15, 0, {"kind": "stat", "target": "self", "stat": "eva", "stages": 1}),
    ("Second Wind", 0, "status", None, 5, 0, {"kind": "heal", "fraction": 0.5}),
    ("Brave Song", 0, "status", None, 15, 0, {"kind": "stats", "target": "self", "stats": {"atk": 1, "res": 1}}),
]

TRAITS = {
    "warm_heart": ("Warm Heart", "Ember", "Heals 1/16 max HP each turn in sun."),
    "kindling": ("Kindling", "Ember", "Ember moves deal 1.3x when below 1/3 HP."),
    "heatproof": ("Heatproof", "Ember", "Cannot be Scorched."),
    "riptide": ("Riptide", "Tide", "+1 SPD at the start of each turn in rain."),
    "torrent_soul": ("Torrent Soul", "Tide", "Tide moves deal 1.3x when below 1/3 HP."),
    "slick_skin": ("Slick Skin", "Tide", "Cannot be Rooted."),
    "deep_roots": ("Deep Roots", "Grove", "Heals 1/16 max HP each turn."),
    "overgrow": ("Overgrow", "Grove", "Grove moves deal 1.3x when below 1/3 HP."),
    "sap_guard": ("Sap Guard", "Grove", "Cannot be Blighted."),
    "updraft_start": ("Updraft Start", "Gale", "Moves first on its first turn in battle."),
    "keen_eye": ("Keen Eye", "Gale", "Its accuracy cannot be lowered."),
    "gale_heart": ("Gale Heart", "Gale", "Gale moves deal 1.3x when below 1/3 HP."),
    "bedrock": ("Bedrock", "Stone", "Survives a knockout hit from full HP with 1 HP, once per battle."),
    "rough_hide": ("Rough Hide", "Stone", "Strike attackers lose 1/16 of their max HP."),
    "steady": ("Steady", "Stone", "Cannot be Dazed."),
    "night_owl": ("Night Owl", "Shade", "+20% accuracy at night."),
    "unseen": ("Unseen", "Shade", "+1 evasion in fog."),
    "dream_eater_guard": ("Lucid", "Shade", "Cannot be made Drowsy."),
    "thick_fur": ("Thick Fur", "Frost", "Takes half damage from Ember and Frost moves."),
    "snow_cloak": ("Snow Cloak", "Frost", "+1 evasion in snow."),
    "cold_blood": ("Cold Blood", "Frost", "Cannot be Chilled."),
    "conductor": ("Conductor", "Volt", "Volt moves aimed at it raise its FOC by 1 instead of dealing damage."),
    "static_coat": ("Static Coat", "Volt", "30% chance to Jolt a Strike attacker."),
    "grounded": ("Grounded", "Volt", "Cannot be Jolted."),
    "plated": ("Plated", "Metal", "Critical hits deal normal damage."),
    "clear_body": ("Clear Body", "Metal", "Its stats cannot be lowered by foes."),
    "magnetic": ("Magnetic", "Metal", "Metal kin cannot switch out against it."),
    "kindred": ("Kindred", "Spirit", "Heals 10% max HP when it switches out."),
    "radiance": ("Radiance", "Spirit", "Shade moves deal 0.75x to it."),
    "pure_heart": ("Pure Heart", "Spirit", "Cures its major status when it switches out."),
    "quick_feet": ("Quick Feet", None, "SPD x1.5 while it has a major status."),
    "brave": ("Brave", None, "ATK +1 when hit by a super-effective move."),
    "sturdy_will": ("Sturdy Will", None, "Cannot be knocked out by a single hit from full HP."),
    "forager": ("Forager", None, "Sometimes picks up an item after battle."),
    "lucky": ("Lucky", None, "Higher chance of critical hits."),
    "gentle": ("Gentle", None, "Friendship rises twice as fast."),
    "runner": ("Runner", None, "Always escapes from wild battles."),
    "adaptable": ("Adaptable", None, "Kinship bonus is 1.5x instead of 1.25x."),
    "calm": ("Calm", None, "Cannot be Dazed or have its accuracy lowered."),
    "stalwart": ("Stalwart", None, "DEF +1 when its HP drops below half."),
}

# Stat profiles: weights for [hp, atk, def, foc, res, spd].
PROFILES = {
    "balanced": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0],
    "striker": [0.95, 1.35, 0.9, 0.75, 0.85, 1.2],
    "caster": [0.9, 0.7, 0.85, 1.4, 1.1, 1.05],
    "speedster": [0.85, 1.1, 0.75, 0.95, 0.8, 1.55],
    "tank": [1.2, 0.95, 1.45, 0.7, 1.1, 0.6],
    "bulky": [1.45, 1.1, 1.05, 0.8, 1.0, 0.6],
    "warder": [1.05, 0.7, 1.0, 1.05, 1.4, 0.8],
}

# Family root -> profile (others default by element).
FAMILY_PROFILE = {
    "Cindrel": "speedster", "Emberpup": "striker", "Cinderwasp": "speedster", "Flickit": "caster", "Magmoth": "caster",
    "Drizzlet": "balanced", "Glimmerfin": "speedster", "Shellby": "tank", "Puddlop": "warder",
    "Sproutle": "bulky", "Mossback": "tank", "Petalpip": "caster", "Acornling": "tank",
    "Ventail": "speedster", "Fluffeather": "striker", "Breezel": "speedster", "Pipwind": "speedster", "Stormkite": "caster",
    "Pebbun": "tank", "Gravelgrub": "warder", "Dustmole": "striker", "Geodon": "tank", "Cragling": "striker",
    "Murkling": "speedster", "Duskfang": "striker", "Gloomrat": "speedster", "Wispurr": "caster", "Veilmoth": "caster",
    "Nyxhal": "caster",
    "Snowlet": "balanced", "Frostpaw": "bulky", "Chillfin": "striker", "Flurrina": "caster", "Crystoad": "warder",
    "Rimewisp": "caster",
    "Zaplet": "speedster", "Buzzbit": "speedster", "Staticat": "caster", "Coilworm": "bulky", "Lumibug": "caster",
    "Boltpup": "striker", "Tinkit": "tank", "Ironshell": "tank", "Bellwick": "warder", "Scrapling": "striker",
    "Halolet": "warder", "Wishwisp": "caster", "Dreamoth": "caster", "Runecub": "bulky",
    "Lumora": "warder", "Aeonhart": "balanced",
}

# Coverage element taught mid-game, by element.
COVERAGE = {"Ember": "Stone", "Tide": "Frost", "Grove": "Spirit", "Gale": "Volt", "Stone": "Metal",
            "Shade": "Gale", "Frost": "Tide", "Volt": "Metal", "Metal": "Volt", "Spirit": "Gale"}

ITEMS = [
    ("bond_charm", "Bond Charm", 200, "charm", {"charm": 1.0}, "Offer it to a wild kin to try to bond."),
    ("great_charm", "Great Charm", 600, "charm", {"charm": 1.5}, "A better charm. 1.5x bond chance."),
    ("master_charm", "Master Charm", 1500, "charm", {"charm": 2.5}, "A master's charm. 2.5x bond chance."),
    ("dusk_charm", "Dusk Charm", 800, "charm", {"charm": 2.0, "when": "night_or_cave"}, "2x at night or in caves."),
    ("tide_charm", "Tide Charm", 800, "charm", {"charm": 2.0, "elements": ["Tide", "Frost"]}, "2x on Tide or Frost kin."),
    ("swift_charm", "Swift Charm", 1000, "charm", {"charm": 3.0, "turn": 1}, "3x on the first turn only."),
    ("heart_charm", "Heart Charm", 0, "charm", {"charm": 999.0}, "Always succeeds."),
    ("salve", "Salve", 150, "care", {"heal": 30}, "Restores 30 HP."),
    ("rich_salve", "Rich Salve", 500, "care", {"heal": 90}, "Restores 90 HP."),
    ("full_salve", "Full Salve", 1200, "care", {"heal": 9999}, "Fully restores HP."),
    ("cleanse", "Cleanse", 100, "care", {"cure": "all"}, "Cures any major status."),
    ("rouse_bell", "Rouse Bell", 300, "care", {"cure": "drowse"}, "Wakes a drowsy kin."),
    ("revive_leaf", "Revive Leaf", 1500, "care", {"revive": 0.5}, "Revives a worn-out kin at half HP."),
    ("ether_drop", "Ether Drop", 600, "care", {"restore_uses": 10}, "Restores 10 uses to one move."),
    ("focus_tonic", "Focus Tonic", 700, "battle", {"stat": "foc", "stages": 2}, "FOC +2 for one battle."),
    ("power_tonic", "Power Tonic", 700, "battle", {"stat": "atk", "stages": 2}, "ATK +2 for one battle."),
    ("learning_charm", "Learning Charm", 3000, "held", {"xp_mult": 1.2}, "Held: +20% XP."),
    ("repel_incense", "Repel Incense", 400, "field", {"repel_steps": 200}, "Weaker wild kin keep away for 200 steps."),
    ("escape_rope", "Escape Rope", 500, "field", {"escape": True}, "Leave a stage instantly."),
    ("glowseed", "Glowseed", 0, "key", {}, "A seed that glows warmly. Hushed kin like it."),
    ("old_accord_shard", "Old Accord Shard", 0, "evolve", {"evolves_species": "runecub"}, "Use from Runecub's party summary to evolve it into Glyphion early."),
    ("starshard", "Starshard", 0, "treasure", {"sell": 2500}, "A glittering shard. Sells well."),
    ("pearl", "Pearl", 0, "treasure", {"sell": 700}, "A shiny pearl. Sells well."),
    ("old_coin", "Old Coin", 0, "treasure", {"sell": 1500}, "An old coin with a kin emblem."),
    ("old_rod", "Old Rod", 0, "key", {"rod": 1}, "Cast from marked banks for shallow-water kin."),
    ("good_rod", "Good Rod", 0, "key", {"rod": 2}, "A longer rod for the open water at Saltreach."),
    ("fine_rod", "Fine Rod", 0, "key", {"rod": 3}, "A reinforced rod that can fish in Rimefall's icy pools."),
    ("gleaming_lens", "Gleaming Lens", 0, "key", {"gleam_rolls": 3}, "Triples the chance of meeting a gleaming kin."),
]


def slug(s):
    return s.lower().replace(" ", "_").replace("'", "")


def h(s, n):
    return int(hashlib.sha256(s.encode()).hexdigest(), 16) % n


def build_moves():
    moves = {}
    for el in ELEMENTS:
        for i, (name, (power, cat, acc, uses)) in enumerate(zip(EL_MOVES[el], TIERS)):
            eff = dict(EL_SIDE[el]) if 2 <= i <= 9 else {}
            moves[slug(name)] = {"name": name, "element": el, "category": cat, "power": power,
                                 "accuracy": acc, "uses": uses, "priority": 0, "effect": eff, "tier": i // 2 + 1}
        for name, eff, acc in EL_STATUS[el]:
            moves[slug(name)] = {"name": name, "element": el, "category": "status", "power": 0,
                                 "accuracy": acc, "uses": 15, "priority": 0, "effect": eff, "tier": 0}
    for name, power, cat, acc, uses, prio, eff in NEUTRAL:
        moves[slug(name)] = {"name": name, "element": "Neutral", "category": cat, "power": power,
                             "accuracy": acc, "uses": uses, "priority": prio, "effect": eff, "tier": 0}
    return moves


def family_root(row, by_name):
    while row["evolves_from"]:
        row = by_name[row["evolves_from"]]
    return row


def stage_info(row, by_name):
    depth, cur = 0, row
    while cur["evolves_from"]:
        depth += 1
        cur = by_name[cur["evolves_from"]]
    has_next = any(r["evolves_from"] == row["name"] for r in by_name.values())
    return depth, has_next


def stat_total(row, depth, has_next):
    r = row["rarity"]
    j = h(row["name"] + "t", 21)
    if r in ("legendary", "mythical"):
        return 600
    if depth == 0 and has_next:
        return 300 + j % 21
    if depth == 0:
        return {"common": 320, "uncommon": 380, "rare": 460}.get(r, 340) + j * 2 % 31
    if has_next:
        return 410 + j % 31
    return 505 + j % 31


def build_species(moves):
    with open(DATA / "kin_roster.csv", newline="") as f:
        rows = list(csv.DictReader(f))
    by_name = {r["name"]: r for r in rows}
    species = {}
    for row in rows:
        name, el = row["name"], row["element"]
        root = family_root(row, by_name)
        depth, has_next = stage_info(row, by_name)
        prof = PROFILES[FAMILY_PROFILE.get(root["name"], "balanced")]
        if row["rarity"] == "mythical":
            prof = PROFILES["balanced"]
        total = stat_total(row, depth, has_next)
        jitter = [1 + (h(name + str(i), 11) - 5) / 100 for i in range(6)]
        w = [p * j for p, j in zip(prof, jitter)]
        s = sum(w)
        base = [max(20, round(total * x / s)) for x in w]
        base[0] += total - sum(base)  # exact total on HP
        keys = ["hp", "atk", "def", "foc", "res", "spd"]
        rarity = row["rarity"]
        bond = {"starter": 0.15, "common": 0.6, "uncommon": 0.4, "rare": 0.2,
                "legendary": 0.03, "mythical": 0.03}[rarity if depth == 0 else family_root(row, by_name)["rarity"]]
        bond = round(bond * (1, 0.6, 0.35)[depth], 3)
        growth = {"common": "fast", "uncommon": "medium", "starter": "medium", "rare": "slow",
                  "legendary": "slow", "mythical": "slow"}[root["rarity"]]
        nxt = [r for r in rows if r["evolves_from"] == name]
        # learnset: shared by the family so evolving never loses progress
        striker = base[1] >= base[3]
        own = [m for m in moves.values() if m["element"] == el]
        dmg = sorted([m for m in own if m["power"] > 0], key=lambda m: m["power"])
        pref = [m for m in dmg if (m["category"] == "strike") == striker]
        other = [m for m in dmg if (m["category"] == "strike") != striker]
        status = [m for m in own if m["category"] == "status"]
        st_pick = [status[h(root["name"] + "s", 4)], status[(h(root["name"] + "s", 4) + 1) % 4]]
        cov = COVERAGE[el]
        cov_moves = sorted([m for m in moves.values() if m["element"] == cov and m["power"] in (55, 65, 70)
                            and (m["category"] == "strike") == striker], key=lambda m: m["power"])
        nm = ["bump" if striker else "echo_cry", ["rally", "focus_breath", "guard_up", "stare_down"][h(root["name"], 4)]]
        ls = [(1, nm[0]), (1, slug(pref[0]["name"])), (4, nm[1]), (7, slug(st_pick[0]["name"])),
              (10, slug(pref[1]["name"])), (14, slug(other[1]["name"])), (18, slug(pref[2]["name"])),
              (22, slug(st_pick[1]["name"])), (25, slug(cov_moves[0]["name"])), (28, slug(pref[3]["name"])),
              (33, "body_bash" if striker else "wild_roar"), (38, slug(other[3]["name"])),
              (44, slug(pref[4]["name"])), (52, "last_stand" if striker else "second_wind")]
        if rarity in ("legendary", "mythical"):
            ls = [(lv, m) for lv, m in ls if lv >= 18] + [(1, slug(pref[2]["name"])), (1, slug(st_pick[0]["name"]))]
        seen, dedup = set(), []
        for lv, m in sorted(set(ls), key=lambda x: (x[0], x[1])):
            if m not in seen:
                seen.add(m)
                dedup.append((lv, m))
        ls = dedup
        tp = [t for t, v in TRAITS.items() if v[1] == el]
        neutral = [t for t, v in TRAITS.items() if v[1] is None]
        traits = [tp[h(root["name"] + "a", len(tp))], neutral[h(root["name"] + "b", len(neutral))]]
        xp_yield = round(total / 5 * (1.0, 1.25, 1.5)[depth] * (1.5 if rarity in ("legendary", "mythical") else 1))
        species[slug(name)] = {
            "no": int(row["no"]), "name": name, "element": el, "rarity": rarity,
            "base": dict(zip(keys, base)), "bond_rate": bond, "xp_yield": xp_yield, "growth": growth,
            "evolves_from": slug(row["evolves_from"]) if row["evolves_from"] else None,
            "evolves_to": slug(nxt[0]["name"]) if nxt else None,
            "evolve_level": int(nxt[0]["evolve_at"]) if nxt and nxt[0]["evolve_at"].isdigit() else None,
            "traits": traits, "learnset": [[lv, m] for lv, m in ls],
            "habitat": row["habitat"], "description": row["description"],
        }
    return species


def main():
    moves = build_moves()
    for m in moves.values():
        assert m["power"] == 0 or m["category"] in ("strike", "focus")
    species = build_species(moves)
    for s in species.values():
        for _, mid in s["learnset"]:
            assert mid in moves, (s["name"], mid)
        if s["evolves_to"]:
            assert s["evolves_to"] in species
    chart = {a: {d: v for d, v in zip(ELEMENTS, CHART_ROWS[a]) if v != 1} for a in ELEMENTS}
    types = {"elements": ELEMENTS, "chart": chart, "kinship": 1.25, "weather_boost": 1.2, "weather_weaken": 0.8,
             "weather": WEATHER, "weather_weakens": WEATHER_WEAKEN}
    traits = {k: {"name": v[0], "element": v[1], "desc": v[2]} for k, v in TRAITS.items()}
    items = {i: {"name": n, "price": p, "pocket": k, "data": d, "desc": desc} for i, n, p, k, d, desc in ITEMS}
    for fname, obj in [("types", types), ("moves", moves), ("traits", traits), ("species", species), ("items", items)]:
        (DATA / f"{fname}.json").write_text(json.dumps(obj, indent=1) + "\n")
    print(f"moves={len(moves)} species={len(species)} traits={len(traits)} items={len(items)}")


if __name__ == "__main__":
    main()
