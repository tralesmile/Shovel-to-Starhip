class_name GameState
extends Node
## Global game state: money, inventory, clock, tools, save/load.
## Registered as the autoload "Game". Tests create their own instance.

signal money_changed(value: int)
signal inventory_changed
signal toast(text: String)
signal day_changed(day: int)
signal tool_changed(index: int)
signal shake(amount: float)
signal built_loaded
signal story_advanced(act: int)
signal hint_event(name: String)  ## context events for one-time tutorial hints

const DAY_LENGTH := 120.0          ## real seconds per in-game day
const START_TIME := 0.25           ## 0..1 of a day; 0.25 = 6:00
const SAVE_PATH := "user://save.json"

## SHOVEL has no hotbar slot of its own: it shares [1] with the Hoe. BOW shares [7] with the Slingshot.
enum Tool { HOE, SEEDS, WATER, AXE, PICKAXE, BUILD, SLINGSHOT, SHOVEL, BOW }
const TOOL_NAMES := ["Hoe", "Turnip Seeds", "Watering Can", "Axe", "Pickaxe", "Builder", "Slingshot"]

## Crop table: seed item, harvest item, watered nights to ripen, ripe model.
const CROPS := {
	"turnip": {"days": 2, "model": "food_ingredient_onion.gltf", "y": -0.12, "scale": 0.5},
	"carrot": {"days": 3, "model": "food_ingredient_carrot.gltf", "y": 0.0, "scale": 0.55},
	"tomato": {"days": 4, "model": "food_ingredient_tomato.gltf", "y": 0.0, "scale": 0.6, "regrow": 2, "picks": 3},
}
const CROP_ORDER := ["turnip", "carrot", "tomato"]

const ITEMS := {
	"turnip_seed": {"name": "Turnip Seeds", "buy": 10, "sell": 0},
	"turnip": {"name": "Turnip", "buy": 0, "sell": 35},
	"carrot_seed": {"name": "Carrot Seeds", "buy": 18, "sell": 0},
	"carrot": {"name": "Carrot", "buy": 0, "sell": 70},
	"tomato_seed": {"name": "Tomato Seeds", "buy": 30, "sell": 0},
	"tomato": {"name": "Tomato", "buy": 0, "sell": 125},
	"wood": {"name": "Wood", "buy": 0, "sell": 5},
	"apple": {"name": "Windfall Apple", "buy": 0, "sell": 14},
	"pinecone": {"name": "Pinecone", "buy": 0, "sell": 3},
	"honeycomb": {"name": "Honeycomb", "buy": 0, "sell": 65},
	"sap_tap": {"name": "Sap Tap", "buy": 0, "sell": 0},
	"rope_swing": {"name": "Rope Swing", "buy": 0, "sell": 0},
	"tree_sap": {"name": "Bottle of Tree Sap", "buy": 0, "sell": 18},
	"tree_syrup": {"name": "Gran's Tree Syrup", "buy": 0, "sell": 95},
	"honey_flapjack": {"name": "Honey Flapjacks", "buy": 0, "sell": 210},
	"thunder_egg": {"name": "Thunder Egg", "buy": 0, "sell": 0},
	"plum_quartz": {"name": "Plum Quartz", "buy": 0, "sell": 45},
	"sky_agate": {"name": "Sky Agate", "buy": 0, "sell": 55},
	"honey_calcite": {"name": "Honey Calcite", "buy": 0, "sell": 60},
	"ember_heart": {"name": "Ember Heart", "buy": 0, "sell": 150},
	"fossil_sock": {"name": "Fossilised Sock", "buy": 0, "sell": 120},
	"moon_tear": {"name": "Moon Tear", "buy": 0, "sell": 400},
	"crystal_chime": {"name": "Singing Chime", "buy": 0, "sell": 0},
	"gem_bit": {"name": "Gem Drill Bit", "buy": 0, "sell": 0},
	"raft_sail": {"name": "Quilt Sail", "buy": 0, "sell": 0},
	"iron_ore": {"name": "Iron Ore", "buy": 0, "sell": 26},
	"iron_ingot": {"name": "Iron Ingot", "buy": 0, "sell": 75},
	"iron_pickaxe": {"name": "Iron Pickaxe", "buy": 0, "sell": 0},
	"cart_spring": {"name": "Sprung Axle", "buy": 0, "sell": 0},
	"cart_scoop": {"name": "Ore Scoop", "buy": 0, "sell": 0},
	"firewood": {"name": "Firewood", "buy": 0, "sell": 4},
	"dry_firewood": {"name": "Seasoned Firewood", "buy": 0, "sell": 7},
	"woodpile": {"name": "Gran's Woodpile", "buy": 0, "sell": 0},
	"compost": {"name": "Compost", "buy": 0, "sell": 2},
	"squeaky_chicken": {"name": "Squeaky Chicken", "buy": 0, "sell": 0},
	"velvet_picks": {"name": "Velvet Picks", "buy": 0, "sell": 0},
	"sprinkler": {"name": "Copper Sprinkler", "buy": 0, "sell": 0},
	"rain_barrel": {"name": "Rain Barrel", "buy": 0, "sell": 0},
	"hay": {"name": "Hay Bundle", "buy": 0, "sell": 3},
	"sunmint": {"name": "Sunmint", "buy": 0, "sell": 14},
	"scythe": {"name": "Scythe", "buy": 0, "sell": 0},
	# Meadow critters (caught by hand or with the Bug Net).
	"butterfly": {"name": "Butterfly", "buy": 0, "sell": 12},
	"grasshopper": {"name": "Grasshopper", "buy": 0, "sell": 8},
	"frog": {"name": "Frog", "buy": 0, "sell": 22},
	"firefly": {"name": "Firefly", "buy": 0, "sell": 10},
	"bug_net": {"name": "Bug Net", "buy": 0, "sell": 0},
	"umbrella": {"name": "Umbrella", "buy": 0, "sell": 0},
	"glint_lens": {"name": "Glint Lens", "buy": 0, "sell": 0},
	"prism_lens": {"name": "Prism Lens", "buy": 0, "sell": 0},
	"chime_charm": {"name": "Chime Charm", "buy": 0, "sell": 0},
	"firefly_jar": {"name": "Firefly Jar", "buy": 0, "sell": 0},
	"sunmint_bait": {"name": "Sunmint Bait", "buy": 0, "sell": 4},
	"groundbait": {"name": "Gran's Stink Ball", "buy": 0, "sell": 3},
	"wish_lantern": {"name": "Wish Lantern", "buy": 0, "sell": 40},
	"springy_rod": {"name": "Springy Rod", "buy": 0, "sell": 0},
	"hay_bale": {"name": "Bouncy Hay Bale", "buy": 0, "sell": 0},
	# Mining drops.
	"stone": {"name": "Stone", "buy": 0, "sell": 4},
	"copper_ore": {"name": "Copper Ore", "buy": 0, "sell": 18},
	"gem": {"name": "Shiny Gem", "buy": 0, "sell": 90},
	"glow_crystal": {"name": "Glow Crystal", "buy": 0, "sell": 45},
	"boom_turnip": {"name": "Boom Turnip", "buy": 0, "sell": 15},
	"miner_helmet": {"name": "Miner's Helmet", "buy": 0, "sell": 0},
	# From the Moon.
	"moon_cheese": {"name": "Moon Cheese", "buy": 0, "sell": 120},
	"moon_rock": {"name": "Moon Rock", "buy": 0, "sell": 40},
	# Hunting and cooking.
	"rabbit_meat": {"name": "Rabbit Meat", "buy": 0, "sell": 12},
	"rabbit_pelt": {"name": "Rabbit Pelt", "buy": 0, "sell": 20},
	"rabbit_stew": {"name": "Rabbit Stew", "buy": 0, "sell": 55},
	"cooked_meat": {"name": "Roast Rabbit", "buy": 0, "sell": 32},
	"egg": {"name": "Happy Egg", "buy": 0, "sell": 15},
	"campfire": {"name": "Campfire", "buy": 0, "sell": 0},
	"furnace": {"name": "Stone Furnace", "buy": 0, "sell": 0},
	"anvil": {"name": "Iron-ish Anvil", "buy": 0, "sell": 0},
	"invention_bench": {"name": "Invention Bench", "buy": 0, "sell": 0},
	"magnet_gloves": {"name": "Magnet Gloves", "buy": 0, "sell": 0},
	"spring_boots": {"name": "Spring Boots", "buy": 0, "sell": 0},
	"glider": {"name": "Pelt Glider", "buy": 0, "sell": 0},
	"loot_vacuum": {"name": "Loot Vacuum", "buy": 0, "sell": 0},
	"saddle": {"name": "Goat Saddle", "buy": 0, "sell": 0},
	"saddle_bags": {"name": "Saddle Bags", "buy": 0, "sell": 0},
	"goat_whistle": {"name": "Goat Whistle", "buy": 0, "sell": 0},
	"turbo_engine": {"name": "Turbo Engine", "buy": 0, "sell": 0},
	"offroad_wheels": {"name": "Big Wheels", "buy": 0, "sell": 0},
	"rocket_booster": {"name": "Rocket Booster", "buy": 0, "sell": 0},
	"bull_bar": {"name": "Bull Bar", "buy": 0, "sell": 0},
	"drift_tyres": {"name": "Drift Tyres", "buy": 0, "sell": 0},
	"repair_kit": {"name": "Repair Kit", "buy": 0, "sell": 20},
	# Crafted at the workbench.
	"plank": {"name": "Plank", "buy": 0, "sell": 4},
	"copper_ingot": {"name": "Copper Ingot", "buy": 0, "sell": 50},
	"star_shard": {"name": "Fallen Star Shard", "buy": 0, "sell": 60},
	"polished_gem": {"name": "Polished Gem", "buy": 0, "sell": 220},
	"fence_panel": {"name": "Fence Panel", "buy": 0, "sell": 28},
	"stone_wall": {"name": "Stone Wall", "buy": 0, "sell": 20},
	"wood_floor": {"name": "Wood Floor", "buy": 0, "sell": 12},
	"wood_wall": {"name": "Wood Wall", "buy": 0, "sell": 16},
	"wood_door": {"name": "Wood Doorway", "buy": 0, "sell": 20},
	"wood_roof": {"name": "Wood Roof", "buy": 0, "sell": 18},
	"wood_window": {"name": "Window Wall", "buy": 0, "sell": 22},
	"wood_stairs": {"name": "Wood Stairs", "buy": 0, "sell": 22},
	"rocket_plate": {"name": "Rocket Hull Plate", "buy": 0, "sell": 0},
	"copper_pickaxe": {"name": "Copper Pickaxe", "buy": 0, "sell": 0},
	"gem_pickaxe": {"name": "Gem Pickaxe", "buy": 0, "sell": 0},
	"slingshot": {"name": "Slingshot", "buy": 0, "sell": 0},
	"copper_axe": {"name": "Copper Axe", "buy": 0, "sell": 0},
	"wheelbarrow": {"name": "Wheelbarrow", "buy": 0, "sell": 0},
	"water_cart": {"name": "Gran's Watering Cart", "buy": 0, "sell": 0},
	"grub_lever": {"name": "Gran's Grubbing Lever", "buy": 0, "sell": 0},
	"barrow_boards": {"name": "Barrow Sideboards", "buy": 0, "sell": 0},
	"barrow_spring": {"name": "Sprung Barrow Wheel", "buy": 0, "sell": 0},
	"goat_cart": {"name": "Goat Cart", "buy": 0, "sell": 0},
	"bicycle": {"name": "Gran's Bone-Shaker", "buy": 0, "sell": 0},
	"bike_basket": {"name": "Wicker Basket", "buy": 0, "sell": 0},
	"bike_card": {"name": "Spoke Clacker Card", "buy": 0, "sell": 0},
	"bike_wings": {"name": "Cardboard Wings", "buy": 0, "sell": 0},
	"kicker_ramp": {"name": "Kicker Ramp", "buy": 0, "sell": 0},
	"cart_rails": {"name": "Cart Harvest Rails", "buy": 0, "sell": 0},
	"cart_net": {"name": "Cart Rope Net", "buy": 0, "sell": 0},
	"crusher_jaws": {"name": "Muncher Iron Jaws", "buy": 0, "sell": 0},
	"crusher_sieve": {"name": "Muncher Gem Sieve", "buy": 0, "sell": 0},
	"sawmill_blade": {"name": "Sawmill Big Blade", "buy": 0, "sell": 0},
	"flour": {"name": "Sack of Flour", "buy": 0, "sell": 9},
	"loaf": {"name": "Gran's Crusty Loaf", "buy": 0, "sell": 85},
	"golden_loaf": {"name": "Golden Fire Loaf", "buy": 0, "sell": 190},
	"charcoal_loaf": {"name": "Charcoal Brick (was a loaf)", "buy": 0, "sell": 4},
	"millstone_stone": {"name": "Fine-Grit Millstone", "buy": 0, "sell": 0},
	"tomato_juice": {"name": "Bottle of Tomato Fizz", "buy": 0, "sell": 340},
	"pickled_carrot": {"name": "Jar of Pickled Carrots", "buy": 0, "sell": 190},
	"pickled_turnip": {"name": "Jar of Pickled Turnips", "buy": 0, "sell": 100},
	"goat_milk": {"name": "Pail of Goat Milk", "buy": 0, "sell": 45},
	"cow_milk": {"name": "Pail of Cow Milk", "buy": 0, "sell": 35},
	"butter": {"name": "Pat of Meadow Butter", "buy": 0, "sell": 110},
	"cowbell": {"name": "Cowbell", "buy": 0, "sell": 0},
	"buttermilk": {"name": "Bottle of Buttermilk", "buy": 0, "sell": 30},
	"buttered_bread": {"name": "Hot Buttered Bread", "buy": 0, "sell": 230},
	"crumbly_cheese": {"name": "Crumbly Goat Cheese", "buy": 0, "sell": 130},
	"goat_cheese": {"name": "Wheel of Goat Cheese", "buy": 0, "sell": 240},
	"prize_wheel": {"name": "Prize Goat Wheel", "buy": 0, "sell": 480},
	"tomato_jam": {"name": "Jar of Tomato Jam", "buy": 0, "sell": 260},
	"tomato_jam_reserve": {"name": "Tomato Jam Reserve", "buy": 0, "sell": 420},
	"carrot_chutney": {"name": "Jar of Carrot Chutney", "buy": 0, "sell": 150},
	"carrot_chutney_reserve": {"name": "Carrot Chutney Reserve", "buy": 0, "sell": 250},
	"turnip_relish": {"name": "Jar of Turnip Relish", "buy": 0, "sell": 85},
	"turnip_relish_reserve": {"name": "Turnip Relish Reserve", "buy": 0, "sell": 140},
	"boot_meter": {"name": "Boot-o-Meter", "buy": 0, "sell": 0},
	"golden_shovel": {"name": "Golden Shovel", "buy": 0, "sell": 0},
	"wood_table": {"name": "Wood Table", "buy": 0, "sell": 0},
	"wood_chair": {"name": "Wood Chair", "buy": 0, "sell": 0},
	"wood_bed": {"name": "Wood Bed", "buy": 0, "sell": 0},
	"lantern": {"name": "Lantern Post", "buy": 0, "sell": 0},
	"crystal_lamp": {"name": "Crystal Lamp", "buy": 0, "sell": 0},
	"scarecrow": {"name": "Scarecrow", "buy": 0, "sell": 0},
	"nest_box": {"name": "Hen Nest Box", "buy": 0, "sell": 0},
	"pen_gate": {"name": "Pen Gate", "buy": 0, "sell": 0},
	"goose_feather": {"name": "Goose Feather", "buy": 0, "sell": 18},
	"bonk_bow": {"name": "Bonk Bow", "buy": 0, "sell": 0},
	"plunger_arrow": {"name": "Plunger Arrow", "buy": 0, "sell": 0},
	"longshot_string": {"name": "Longshot Bowstring", "buy": 0, "sell": 0},
	"truffle": {"name": "Wallow Truffle", "buy": 0, "sell": 40},
	"golden_truffle": {"name": "Golden Truffle", "buy": 0, "sell": 160},
	"truffle_omelette": {"name": "Truffle Omelette", "buy": 0, "sell": 130},
	"stew_speed_speed": {"name": "Sprinter's Broth", "buy": 0, "sell": 70},
	"stew_speed_stamina": {"name": "Marathon Stew", "buy": 0, "sell": 95},
	"stew_speed_spring": {"name": "Kangaroo Chowder", "buy": 0, "sell": 95},
	"stew_speed_nose": {"name": "Bloodhound Broth", "buy": 0, "sell": 95},
	"stew_stamina_stamina": {"name": "Ox Stew", "buy": 0, "sell": 70},
	"stew_stamina_spring": {"name": "Trampoline Hotpot", "buy": 0, "sell": 95},
	"stew_stamina_nose": {"name": "Truffle Hunter's Stew", "buy": 0, "sell": 95},
	"stew_spring_spring": {"name": "Boing Bisque", "buy": 0, "sell": 70},
	"stew_spring_nose": {"name": "Hopping Hound Soup", "buy": 0, "sell": 95},
	"stew_nose_nose": {"name": "Pig's Dream Bisque", "buy": 0, "sell": 70},
	"stew_sludge": {"name": "Scorched Sludge", "buy": 0, "sell": 1},
	"truffle_souffle": {"name": "Golden Truffle Souffle", "buy": 0, "sell": 420},
	"boar_bristle": {"name": "Boar Bristle", "buy": 0, "sell": 22},
	"venison": {"name": "Venison", "buy": 0, "sell": 30},
	"roast_turnip": {"name": "Roast Turnip", "buy": 0, "sell": 95},
	"roast_carrot": {"name": "Roast Carrot", "buy": 0, "sell": 195},
	"roast_tomato": {"name": "Blistered Tomato", "buy": 0, "sell": 330},
	"roast_venison": {"name": "Roast Venison", "buy": 0, "sell": 68},
	"raw_pie": {"name": "Raw Pie (unbaked)", "buy": 0, "sell": 25},
	"golden_pie": {"name": "Golden Fire Pie", "buy": 0, "sell": 420},
	"deer_hide": {"name": "Deer Hide", "buy": 0, "sell": 36},
	"antler": {"name": "Shed Antler", "buy": 0, "sell": 55},
	"bait_pile": {"name": "Turnip Bait Pile", "buy": 0, "sell": 0},
	"storage_chest": {"name": "Storage Chest", "buy": 0, "sell": 0},
	# Handmade presents (each is somebody's favourite).
	"meadow_bouquet": {"name": "Meadow Bouquet", "buy": 0, "sell": 20},
	"whittled_duck": {"name": "Whittled Duck", "buy": 0, "sell": 22},
	"veggie_pie": {"name": "Veggie Pie", "buy": 0, "sell": 80},
	# Fish: sell at the bin.
	"boot": {"name": "Old Boot", "buy": 0, "sell": 2},
	"minnow": {"name": "Minnow", "buy": 0, "sell": 8},
	"carp": {"name": "Carp", "buy": 0, "sell": 20},
	"trout": {"name": "Trout", "buy": 0, "sell": 40},
	"golden_carp": {"name": "Golden Carp", "buy": 0, "sell": 150},
	"river_perch": {"name": "River Perch", "buy": 0, "sell": 16},
	"pike": {"name": "Grumpy Pike", "buy": 0, "sell": 65},
	"old_whiskers": {"name": "Old Whiskers", "buy": 0, "sell": 0},
	"whisker_wobbler": {"name": "Whisker Wobbler", "buy": 0, "sell": 0},
	"bragging_board": {"name": "Gran's Bragging Board", "buy": 0, "sell": 0},
	"hearth_rug": {"name": "Woven Hearth Rug", "buy": 0, "sell": 0},
	"cat_treat": {"name": "Kipper Crunchies", "buy": 0, "sell": 6},
	"cat_bowl": {"name": "Cat Bowl", "buy": 0, "sell": 0},
	"compost_bin": {"name": "Compost Bin", "buy": 0, "sell": 0},
	"leaf_mould": {"name": "Leaf Mould", "buy": 0, "sell": 5},
	"worm": {"name": "Wriggly Worm", "buy": 0, "sell": 3},
	"bin_hoops": {"name": "Iron Bin Hoops", "buy": 0, "sell": 0},
	"worm_fiddle": {"name": "Gran's Worm Fiddle", "buy": 0, "sell": 0},
	"bird_table": {"name": "Robin's Bird Table", "buy": 0, "sell": 0},
	"show_jump": {"name": "Show Jump", "buy": 0, "sell": 0},
	"garden_torch": {"name": "Garden Torch", "buy": 0, "sell": 0},
	"weathervane": {"name": "Gran's Weathervane", "buy": 0, "sell": 0},
	"ball_of_yarn": {"name": "Gran's Lost Ball of Yarn", "buy": 0, "sell": 30},
	"old_wizard_hat": {"name": "Soggy Wizard Hat", "buy": 0, "sell": 60},
	# Stolen goods: sell 0 at the bin; the fence buys them.
	"gold_spoon": {"name": "Gold Spoon", "buy": 0, "sell": 0, "loot": true, "value": 60},
	"suspicious_vase": {"name": "Suspicious Vase", "buy": 0, "sell": 0, "loot": true, "value": 90},
	"sporecap": {"name": "Spore Cap Slice", "buy": 0, "sell": 5},
	"toasted_cap": {"name": "Toasted Cap", "buy": 0, "sell": 13},
	"glowspore": {"name": "Glowspore", "buy": 0, "sell": 9},
	"golden_spore": {"name": "Golden Spore", "buy": 0, "sell": 90},
	"spring_cap": {"name": "Spring Cap Pad", "buy": 0, "sell": 0},
	"glow_lamp": {"name": "Glowcap Lamp", "buy": 0, "sell": 0},
	"zip_tall": {"name": "Zip Post (tall)", "buy": 0, "sell": 0},
	"zip_short": {"name": "Zip Post (short)", "buy": 0, "sell": 0},
	"garden_gnome": {"name": "Garden Gnome", "buy": 0, "sell": 0, "loot": true, "value": 120},
	"rubber_duck_gold": {"name": "Golden Rubber Duck", "buy": 0, "sell": 0, "loot": true, "value": 200},
	"golden_dentures": {"name": "Mayor's Golden Dentures", "buy": 0, "sell": 0, "loot": true, "value": 260},
	"mayor_coins": {"name": "Bag of Mayor's Coins", "buy": 0, "sell": 45},
	"stethoscope": {"name": "Stethoscope", "buy": 0, "sell": 0},
	"tow_chain": {"name": "Tow Chain", "buy": 0, "sell": 0},
	"spring_hitch": {"name": "Spring Hitch", "buy": 0, "sell": 0},
	"star_lamps": {"name": "Starlight Lamps", "buy": 0, "sell": 0},
	"hearth": {"name": "Fieldstone Hearth", "buy": 0, "sell": 0},
	"chimney": {"name": "Stone Chimney", "buy": 0, "sell": 0},
	"charcoal": {"name": "Charcoal", "buy": 0, "sell": 3},
	"paint_red": {"name": "Barn Red Paint", "buy": 0, "sell": 0},
	"paint_gold": {"name": "Marigold Paint", "buy": 0, "sell": 0},
	"paint_green": {"name": "Sunmint Paint", "buy": 0, "sell": 0},
	"paint_blue": {"name": "Gemstone Blue Paint", "buy": 0, "sell": 0},
	"paint_plum": {"name": "Toadstool Plum Paint", "buy": 0, "sell": 0},
	"paint_white": {"name": "Chalk Whitewash", "buy": 0, "sell": 0},
	"paint_black": {"name": "Soot Black Paint", "buy": 0, "sell": 0},
}

## Workbench recipes (ordered). "in" is consumed, "out" is produced.
const RECIPES := [
	{"id": "plank", "name": "Planks", "in": {"wood": 2}, "out": {"plank": 3}},
	{"id": "fence_panel", "name": "Fence Panel", "in": {"plank": 4}, "out": {"fence_panel": 1}},
	{"id": "copper_ingot", "name": "Copper Ingot", "in": {"copper_ore": 2, "wood": 1}, "out": {"copper_ingot": 1}},
	{"id": "polished_gem", "name": "Polished Gem", "in": {"gem": 1, "stone": 2}, "out": {"polished_gem": 1}},
	{"id": "copper_pickaxe", "name": "Copper Pickaxe", "in": {"copper_ingot": 2, "plank": 2}, "out": {"copper_pickaxe": 1}, "once": true},
	{"id": "copper_axe", "name": "Copper Axe", "in": {"copper_ingot": 2, "plank": 2}, "out": {"copper_axe": 1}, "once": true},
	{"id": "rocket_plate", "name": "Rocket Hull Plate", "in": {"copper_ingot": 3, "plank": 2}, "out": {"rocket_plate": 1}},
	{"id": "stone_wall", "name": "Stone Wall", "in": {"stone": 4}, "out": {"stone_wall": 1}},
	{"id": "wheelbarrow", "name": "Wheelbarrow", "in": {"plank": 4, "copper_ingot": 1}, "out": {"wheelbarrow": 1}, "once": true},
	{"id": "grub_lever", "name": "Gran's Grubbing Lever (heaves stumps)", "in": {"plank": 2, "copper_ingot": 1}, "out": {"grub_lever": 1}, "once": true},
	{"id": "water_cart", "name": "Gran's Watering Cart (waters as you push)", "in": {"plank": 4, "copper_ingot": 2, "stone": 2}, "out": {"water_cart": 1}, "once": true},
	{"id": "wood_floor", "name": "Wood Floor", "in": {"plank": 3}, "out": {"wood_floor": 1}},
	{"id": "wood_wall", "name": "Wood Wall", "in": {"plank": 4}, "out": {"wood_wall": 1}},
	{"id": "wood_door", "name": "Wood Doorway", "in": {"plank": 4, "copper_ingot": 1}, "out": {"wood_door": 1}},
	{"id": "wood_roof", "name": "Wood Roof", "in": {"plank": 5}, "out": {"wood_roof": 1}},
	{"id": "wood_window", "name": "Window Wall", "in": {"plank": 4, "stone": 1}, "out": {"wood_window": 1}},
	{"id": "wood_stairs", "name": "Wood Stairs", "in": {"plank": 6}, "out": {"wood_stairs": 1}},
	{"id": "wood_table", "name": "Wood Table", "in": {"plank": 4}, "out": {"wood_table": 1}},
	{"id": "wood_chair", "name": "Wood Chair", "in": {"plank": 2}, "out": {"wood_chair": 1}},
	{"id": "wood_bed", "name": "Wood Bed", "in": {"plank": 5, "rabbit_pelt": 1}, "out": {"wood_bed": 1}},
	{"id": "lantern", "name": "Lantern Post", "in": {"plank": 1, "copper_ingot": 1, "gem": 1}, "out": {"lantern": 1}},
	{"id": "campfire", "name": "Campfire", "in": {"stone": 3, "wood": 2}, "out": {"campfire": 1}},
	{"id": "furnace", "name": "Stone Furnace", "in": {"stone": 8, "wood": 2}, "out": {"furnace": 1}},
	{"id": "anvil", "name": "Anvil", "in": {"copper_ingot": 4, "stone": 4}, "out": {"anvil": 1}},
	{"id": "rabbit_stew", "name": "Rabbit Stew", "in": {"rabbit_meat": 2, "carrot": 1}, "out": {"rabbit_stew": 1}},
	{"id": "storage_chest", "name": "Storage Chest", "in": {"plank": 6, "copper_ingot": 1}, "out": {"storage_chest": 1}},
	{"id": "saddle", "name": "Goat Saddle", "in": {"plank": 2, "rabbit_pelt": 2}, "out": {"saddle": 1}, "once": true},
	{"id": "turbo_engine", "name": "Turbo Engine", "in": {"copper_ingot": 3, "plank": 2}, "out": {"turbo_engine": 1}, "once": true},
	{"id": "offroad_wheels", "name": "Big Wheels", "in": {"plank": 4, "rabbit_pelt": 1, "copper_ingot": 1}, "out": {"offroad_wheels": 1}, "once": true},
	{"id": "rocket_booster", "name": "Rocket Booster", "in": {"rocket_plate": 1, "copper_ingot": 2, "gem": 1}, "out": {"rocket_booster": 1}, "once": true},
	{"id": "gem_pickaxe", "name": "Gem Pickaxe", "in": {"gem": 2, "copper_ingot": 2, "plank": 1}, "out": {"gem_pickaxe": 1}, "once": true},
	{"id": "slingshot", "name": "Slingshot", "in": {"plank": 2, "rabbit_pelt": 1}, "out": {"slingshot": 1}, "once": true},
	{"id": "invention_bench", "name": "Invention Bench", "in": {"plank": 6, "copper_ingot": 3, "gem": 1}, "out": {"invention_bench": 1}},
	{"id": "boom_turnip", "name": "Boom Turnips", "in": {"turnip": 1, "stone": 2, "copper_ore": 1}, "out": {"boom_turnip": 2}},
	{"id": "miner_helmet", "name": "Miner's Helmet", "in": {"copper_ingot": 2, "glow_crystal": 2}, "out": {"miner_helmet": 1}, "once": true},
	{"id": "scythe", "name": "Scythe", "in": {"plank": 2, "stone": 2}, "out": {"scythe": 1}, "once": true},
	{"id": "hay_bale", "name": "Bouncy Hay Bale", "in": {"hay": 6, "plank": 1}, "out": {"hay_bale": 1}},
	{"id": "umbrella", "name": "Umbrella", "in": {"plank": 2, "hay": 5, "copper_ingot": 1}, "out": {"umbrella": 1}, "once": true},
	{"id": "glint_lens", "name": "Glint Lens", "in": {"gem": 1, "plank": 1, "copper_ingot": 1}, "out": {"glint_lens": 1}, "once": true},
	{"id": "prism_lens", "name": "Prism Lens", "in": {"polished_gem": 1, "plank": 1, "copper_ingot": 1}, "out": {"prism_lens": 1}, "once": true},
	{"id": "chime_charm", "name": "Chime Charm", "in": {"copper_ingot": 1, "plank": 1, "hay": 2}, "out": {"chime_charm": 1}, "once": true},
	{"id": "cowbell", "name": "Cowbell (R: cows follow)", "in": {"copper_ingot": 2, "hay": 2}, "out": {"cowbell": 1}, "once": true},
	{"id": "butter", "name": "Meadow Butter", "in": {"cow_milk": 2}, "out": {"butter": 1}},
	{"id": "buttered_bread", "name": "Hot Buttered Bread", "in": {"loaf": 1, "butter": 1}, "out": {"buttered_bread": 1}},
	{"id": "bug_net", "name": "Bug Net", "in": {"plank": 2, "hay": 4}, "out": {"bug_net": 1}, "once": true},
	{"id": "firefly_jar", "name": "Firefly Jar", "in": {"firefly": 4, "plank": 1, "copper_ingot": 1}, "out": {"firefly_jar": 1}},
	{"id": "sunmint_bait", "name": "Sunmint Bait", "in": {"sunmint": 1, "hay": 1}, "out": {"sunmint_bait": 3}},
	{"id": "groundbait", "name": "Gran's Stink Balls (throw to draw big fish)", "in": {"turnip": 1, "hay": 1}, "out": {"groundbait": 3}},
	{"id": "wish_lantern", "name": "Wish Lantern (Crouch + [E] sets it down)", "in": {"star_shard": 1, "hay": 3, "plank": 1}, "out": {"wish_lantern": 1}},
	{"id": "springy_rod", "name": "Springy Rod", "in": {"plank": 3, "copper_ingot": 1, "hay": 2}, "out": {"springy_rod": 1}, "once": true},
	{"id": "repair_kit", "name": "Repair Kit", "in": {"copper_ingot": 1, "plank": 2}, "out": {"repair_kit": 1}},
	{"id": "bull_bar", "name": "Bull Bar", "in": {"copper_ingot": 2, "stone": 4}, "out": {"bull_bar": 1}, "once": true},
	{"id": "drift_tyres", "name": "Drift Tyres", "in": {"hay": 4, "copper_ingot": 2, "plank": 1}, "out": {"drift_tyres": 1}, "once": true},
	{"id": "squeaky_chicken", "name": "Squeaky Chicken", "in": {"hay": 3, "plank": 1}, "out": {"squeaky_chicken": 1}},
	{"id": "velvet_picks", "name": "Velvet Picks", "in": {"copper_ingot": 1, "rabbit_pelt": 1}, "out": {"velvet_picks": 1}, "once": true},
	{"id": "compost", "name": "Compost", "in": {"hay": 3}, "out": {"compost": 2}},
	{"id": "zip_tall", "name": "Zip Post (tall)", "in": {"plank": 3, "copper_ingot": 1}, "out": {"zip_tall": 1}},
	{"id": "zip_short", "name": "Zip Post (short)", "in": {"plank": 2, "hay": 2}, "out": {"zip_short": 1}},
	{"id": "rain_barrel", "name": "Rain Barrel", "in": {"plank": 3, "copper_ingot": 1}, "out": {"rain_barrel": 1}},
	{"id": "sprinkler", "name": "Copper Sprinkler", "in": {"copper_ingot": 1, "plank": 1, "stone": 2}, "out": {"sprinkler": 1}},
	{"id": "crystal_lamp", "name": "Crystal Lamp", "in": {"glow_crystal": 1, "stone": 2, "copper_ingot": 1}, "out": {"crystal_lamp": 1}},
	{"id": "scarecrow", "name": "Scarecrow", "in": {"hay": 4, "wood": 3, "turnip": 1}, "out": {"scarecrow": 1}},
	{"id": "pen_gate", "name": "Pen Gate", "in": {"plank": 3}, "out": {"pen_gate": 1}},
	{"id": "nest_box", "name": "Hen Nest Box", "in": {"hay": 4, "plank": 3}, "out": {"nest_box": 1}},
	{"id": "saddle_bags", "name": "Saddle Bags", "in": {"hay": 4, "rabbit_pelt": 2, "plank": 1}, "out": {"saddle_bags": 1}, "once": true},
	{"id": "goat_whistle", "name": "Goat Whistle", "in": {"wood": 3, "sunmint": 1}, "out": {"goat_whistle": 1}, "once": true},
	{"id": "barrow_boards", "name": "Barrow Sideboards", "in": {"plank": 4, "hay": 2}, "out": {"barrow_boards": 1}, "once": true},
	{"id": "barrow_spring", "name": "Sprung Barrow Wheel", "in": {"copper_ingot": 2, "hay": 3}, "out": {"barrow_spring": 1}, "once": true},
	{"id": "bicycle", "name": "Gran's Bone-Shaker (a bicycle)", "in": {"plank": 3, "copper_ingot": 2, "hay": 2}, "out": {"bicycle": 1}, "once": true},
	{"id": "bike_basket", "name": "Wicker Basket (bike scoops up goods)", "in": {"hay": 5, "plank": 1}, "out": {"bike_basket": 1}, "once": true},
	{"id": "bike_card", "name": "Spoke Clacker Card (CLACK CLACK)", "in": {"plank": 1, "sunmint": 1}, "out": {"bike_card": 1}, "once": true},
	{"id": "bike_wings", "name": "Cardboard Wings (hold hop to glide)", "in": {"plank": 4, "rabbit_pelt": 2}, "out": {"bike_wings": 1}, "once": true},
	{"id": "kicker_ramp", "name": "Kicker Ramp", "in": {"plank": 3}, "out": {"kicker_ramp": 1}},
	{"id": "goat_cart", "name": "Goat Cart", "in": {"plank": 6, "copper_ingot": 2, "hay": 3}, "out": {"goat_cart": 1}, "once": true},
	{"id": "cart_rails", "name": "Cart Harvest Rails", "in": {"plank": 4, "copper_ingot": 1}, "out": {"cart_rails": 1}, "once": true},
	{"id": "cart_net", "name": "Cart Rope Net", "in": {"hay": 6, "wood": 2}, "out": {"cart_net": 1}, "once": true},
	{"id": "crusher_jaws", "name": "Muncher Iron Jaws", "in": {"copper_ingot": 3, "stone": 6}, "out": {"crusher_jaws": 1}, "once": true},
	{"id": "crusher_sieve", "name": "Muncher Gem Sieve", "in": {"copper_ingot": 2, "hay": 4, "plank": 2}, "out": {"crusher_sieve": 1}, "once": true},
	{"id": "sawmill_blade", "name": "Sawmill Big Blade", "in": {"copper_ingot": 3, "stone": 4}, "out": {"sawmill_blade": 1}, "once": true},
	{"id": "loaf", "name": "Gran's Crusty Loaf (3 flour + egg)", "in": {"flour": 3, "egg": 1}, "out": {"loaf": 1}},
	{"id": "millstone_stone", "name": "Fine-Grit Millstone", "in": {"copper_ingot": 2, "stone": 5, "gem": 1}, "out": {"millstone_stone": 1}, "once": true},
	{"id": "boot_meter", "name": "Boot-o-Meter", "in": {"copper_ingot": 1, "plank": 2, "stone": 2}, "out": {"boot_meter": 1}, "once": true},
	{"id": "meadow_bouquet", "name": "Meadow Bouquet (gift)", "in": {"sunmint": 1, "hay": 2}, "out": {"meadow_bouquet": 1}},
	{"id": "whittled_duck", "name": "Whittled Duck (gift)", "in": {"wood": 3, "plank": 1}, "out": {"whittled_duck": 1}},
	{"id": "truffle_omelette", "name": "Truffle Omelette (eat for Truffle Nose)", "in": {"truffle": 1, "egg": 2}, "out": {"truffle_omelette": 1}},
	{"id": "truffle_souffle", "name": "Golden Truffle Souffle (eat for Truffle Nose)", "in": {"golden_truffle": 1, "egg": 2, "flour": 1}, "out": {"truffle_souffle": 1}},
	{"id": "raw_pie", "name": "Raw Pie (bake it in Gran's oven)", "in": {"flour": 1, "carrot": 1, "turnip": 1, "egg": 1}, "out": {"raw_pie": 1}},
	{"id": "veggie_pie", "name": "Veggie Pie (gift)", "in": {"carrot": 1, "turnip": 1, "egg": 1}, "out": {"veggie_pie": 1}},
	{"id": "bonk_bow", "name": "Gran's Bonk Bow", "in": {"plank": 3, "hay": 2, "stone": 1}, "out": {"bonk_bow": 1}, "once": true},
	{"id": "plunger_arrow", "name": "Plunger Arrows x6", "in": {"wood": 1, "stone": 1}, "out": {"plunger_arrow": 6}},
	{"id": "bait_pile", "name": "Turnip Bait Pile", "in": {"turnip": 2, "hay": 2}, "out": {"bait_pile": 1}},
	{"id": "longshot_string", "name": "Longshot Bowstring", "in": {"boar_bristle": 2, "sunmint": 1}, "out": {"longshot_string": 1}, "once": true},
	{"id": "spring_cap", "name": "Spring Cap Pad", "in": {"sporecap": 3, "plank": 1}, "out": {"spring_cap": 1}},
	{"id": "glow_lamp", "name": "Glowcap Lamp", "in": {"glowspore": 2, "sporecap": 1, "wood": 1}, "out": {"glow_lamp": 1}},
	{"id": "sap_tap", "name": "Sap Tap (hang it on a tree)", "in": {"copper_ingot": 1, "plank": 1}, "out": {"sap_tap": 1}},
	{"id": "rope_swing", "name": "Rope Swing (hang it on a tree)", "in": {"plank": 2, "hay": 4}, "out": {"rope_swing": 1}},
	{"id": "tree_syrup", "name": "Gran's Tree Syrup", "in": {"tree_sap": 3}, "out": {"tree_syrup": 1}},
	{"id": "honey_flapjack", "name": "Honey Flapjacks", "in": {"honeycomb": 1, "flour": 1, "egg": 1}, "out": {"honey_flapjack": 1}},
	{"id": "crystal_chime", "name": "Singing Chime", "in": {"plum_quartz": 1, "sky_agate": 1, "honey_calcite": 1, "plank": 2}, "out": {"crystal_chime": 1}},
	{"id": "gem_bit", "name": "Gem Drill Bit (for the Goat Drill)", "in": {"gem": 2, "copper_ingot": 2}, "out": {"gem_bit": 1}, "once": true},
	{"id": "raft_sail", "name": "Quilt Sail (for Gran's Raft)", "in": {"plank": 2, "hay": 6}, "out": {"raft_sail": 1}, "once": true},
	{"id": "iron_ingot", "name": "Iron Ingot", "in": {"iron_ore": 2, "wood": 1}, "out": {"iron_ingot": 1}},
	{"id": "iron_pickaxe", "name": "Iron Pickaxe (more ore)", "in": {"iron_ingot": 3, "plank": 2}, "out": {"iron_pickaxe": 1}, "once": true},
	{"id": "cart_spring", "name": "Sprung Axle (for the mine cart)", "in": {"iron_ingot": 2, "copper_ingot": 1}, "out": {"cart_spring": 1}, "once": true},
	{"id": "cart_scoop", "name": "Ore Scoop (for the mine cart)", "in": {"iron_ingot": 2, "plank": 3}, "out": {"cart_scoop": 1}, "once": true},
	{"id": "whisker_wobbler", "name": "Whisker Wobbler (river lure)", "in": {"copper_ingot": 1, "wood": 1}, "out": {"whisker_wobbler": 1}, "once": true},
	{"id": "bragging_board", "name": "Gran's Bragging Board", "in": {"plank": 3, "wood": 1}, "out": {"bragging_board": 1}},
	{"id": "hearth_rug", "name": "Woven Hearth Rug", "in": {"hay": 8, "rabbit_pelt": 1}, "out": {"hearth_rug": 1}},
	{"id": "cat_treat", "name": "Kipper Crunchies (cat treat)", "in": {"minnow": 2, "sunmint": 1}, "out": {"cat_treat": 3}},
	{"id": "cat_bowl", "name": "Cat Bowl", "in": {"copper_ingot": 1, "stone": 2}, "out": {"cat_bowl": 1}},
	{"id": "compost_bin", "name": "Compost Bin", "in": {"plank": 4, "wood": 1}, "out": {"compost_bin": 1}},
	{"id": "bin_hoops", "name": "Iron Bin Hoops (deluxe worm bin)", "in": {"iron_ingot": 2, "plank": 1}, "out": {"bin_hoops": 1}},
	{"id": "woodpile", "name": "Gran's Woodpile (lean-to for seasoning)", "in": {"plank": 2, "wood": 1}, "out": {"woodpile": 1}},
	{"id": "worm_fiddle", "name": "Gran's Worm Fiddle (stob + rooping iron)", "in": {"wood": 2, "copper_ingot": 1}, "out": {"worm_fiddle": 1}},
	{"id": "bird_table", "name": "Robin's Bird Table (befriend a robin)", "in": {"plank": 2, "wood": 1}, "out": {"bird_table": 1}},
	{"id": "weathervane", "name": "Gran's Weathervane (face the wind, read the sky)", "in": {"plank": 1, "copper_ingot": 1, "wood": 1}, "out": {"weathervane": 1}},
	{"id": "garden_torch", "name": "Garden Torch (flint-struck)", "in": {"wood": 1, "hay": 1}, "out": {"garden_torch": 1}},
	{"id": "show_jump", "name": "Show Jump (gallop over it)", "in": {"plank": 3, "hay": 1}, "out": {"show_jump": 1}},
	{"id": "stethoscope", "name": "Stethoscope (crack the Mayor's box)", "in": {"copper_ingot": 1, "hay": 3}, "out": {"stethoscope": 1}, "once": true},
	{"id": "tow_chain", "name": "Tow Chain (tow trunks, boulders, the Mayor's box)", "in": {"copper_ingot": 3, "plank": 1}, "out": {"tow_chain": 1}, "once": true},
	{"id": "star_lamps", "name": "Starlight Lamps (car: night beams)", "in": {"star_shard": 2, "copper_ingot": 2, "gem": 1}, "out": {"star_lamps": 1}, "once": true},
	{"id": "spring_hitch", "name": "Spring Hitch (car: soft tows)", "in": {"iron_ingot": 2, "copper_ingot": 1}, "out": {"spring_hitch": 1}, "once": true},
	{"id": "hearth", "name": "Fieldstone Hearth", "in": {"stone": 8, "plank": 1}, "out": {"hearth": 1}},
	{"id": "chimney", "name": "Stone Chimney", "in": {"stone": 5, "copper_ingot": 1}, "out": {"chimney": 1}},
	{"id": "paint_red", "name": "Barn Red Paint", "in": {"tomato": 2, "stone": 1}, "out": {"paint_red": 8}},
	{"id": "paint_gold", "name": "Marigold Paint", "in": {"carrot": 2, "stone": 1}, "out": {"paint_gold": 8}},
	{"id": "paint_green", "name": "Sunmint Paint", "in": {"sunmint": 2, "stone": 1}, "out": {"paint_green": 8}},
	{"id": "paint_blue", "name": "Gemstone Blue Paint", "in": {"gem": 1, "stone": 2}, "out": {"paint_blue": 8}},
	{"id": "paint_plum", "name": "Toadstool Plum Paint", "in": {"sporecap": 2, "stone": 1}, "out": {"paint_plum": 8}},
	{"id": "paint_white", "name": "Chalk Whitewash", "in": {"stone": 4}, "out": {"paint_white": 8}},
	{"id": "paint_black", "name": "Soot Black Paint", "in": {"charcoal": 2, "stone": 1}, "out": {"paint_black": 8}},
]

## Carry weight per item (kg-ish, Valheim-style encumbrance). Missing = 0.2 (light stuff, seeds, fish).
const ITEM_WEIGHT := {"star_lamps": 3.0, "star_shard": 0.3, "woodpile": 3.0, "dry_firewood": 0.4, "show_jump": 3.0, "garden_torch": 1.0, "weathervane": 1.5, "bird_table": 2.5, "worm_fiddle": 2.0, "bin_hoops": 1.5, "hearth_rug": 2.0, "cat_bowl": 0.6, "compost_bin": 5.0, "leaf_mould": 0.4, "worm": 0.02, "hearth": 9.0, "chimney": 7.0, "charcoal": 0.3, "paint_red": 0.1, "paint_gold": 0.1, "paint_green": 0.1, "paint_blue": 0.1, "paint_plum": 0.1, "paint_white": 0.1, "paint_black": 0.1, "bicycle": 0.0, "bike_basket": 0.0, "bike_card": 0.0, "bike_wings": 0.0, "kicker_ramp": 3.0, "stethoscope": 0.0, "tow_chain": 0.0, "spring_hitch": 0.0, "mayor_coins": 0.5, "thunder_egg": 1.2, "plum_quartz": 0.4, "sky_agate": 0.4, "honey_calcite": 0.4, "ember_heart": 0.4, "fossil_sock": 0.4, "moon_tear": 0.2, "crystal_chime": 3.0, "gem_bit": 0.0, "raft_sail": 0.0, "iron_ore": 2.5, "iron_ingot": 1.5, "iron_pickaxe": 0.0, "cart_spring": 0.0, "cart_scoop": 0.0, "whisker_wobbler": 0.0, "bragging_board": 3.0, "apple": 0.2, "pinecone": 0.1, "honeycomb": 0.4, "sap_tap": 1.0, "rope_swing": 2.0, "tree_sap": 0.6, "tree_syrup": 0.6, "honey_flapjack": 0.4, "buttermilk": 0.6, "buttered_bread": 0.5, "cow_milk": 0.8, "butter": 0.3, "cowbell": 0.0, "goat_milk": 0.8, "crumbly_cheese": 0.5, "goat_cheese": 0.7, "prize_wheel": 0.9, "moon_cheese": 0.5, "moon_rock": 1.5, "wood": 2.0, "stone": 3.0, "copper_ore": 2.5, "gem": 0.5, "plank": 1.0, "copper_ingot": 1.5,
	"stone_wall": 6.0, "fence_panel": 3.0, "wood_floor": 4.0, "wood_wall": 5.0, "wood_door": 5.0, "wood_roof": 5.0, "wood_window": 5.0, "wood_stairs": 7.0, "wood_table": 4.0, "wood_chair": 2.0, "wood_bed": 6.0, "lantern": 2.0, "storage_chest": 6.0, "campfire": 4.0, "furnace": 8.0, "anvil": 10.0, "invention_bench": 9.0, "saddle": 1.0, "turbo_engine": 4.0, "offroad_wheels": 4.0, "rocket_booster": 5.0, "rocket_plate": 5.0, "turnip": 0.5, "carrot": 0.4, "tomato": 0.3,
	"copper_pickaxe": 0.0, "gem_pickaxe": 0.0, "copper_axe": 0.0, "wheelbarrow": 0.0, "water_cart": 0.0, "grub_lever": 0.0, "magnet_gloves": 0.0, "spring_boots": 0.0, "glider": 0.0, "slingshot": 0.0, "loot_vacuum": 0.0,
	"glow_crystal": 0.5, "boom_turnip": 0.5, "miner_helmet": 0.0,
	"hay": 0.4, "sunmint": 0.1, "scythe": 0.0, "hay_bale": 4.0,
	"butterfly": 0.05, "grasshopper": 0.05, "frog": 0.3, "firefly": 0.02, "bug_net": 0.0, "umbrella": 0.0, "glint_lens": 0.0, "prism_lens": 0.0, "chime_charm": 0.0, "firefly_jar": 2.0,
	"sunmint_bait": 0.05, "groundbait": 0.2, "wish_lantern": 0.2, "springy_rod": 0.0,
	"bull_bar": 4.0, "drift_tyres": 4.0, "repair_kit": 1.0, "compost": 0.3, "sprinkler": 2.0, "squeaky_chicken": 0.3, "velvet_picks": 0.0, "saddle_bags": 0.0, "goat_whistle": 0.0, "crystal_lamp": 3.0, "scarecrow": 3.0, "goose_feather": 0.05, "barrow_boards": 0.0, "barrow_spring": 0.0, "goat_cart": 0.0, "cart_rails": 0.0, "cart_net": 0.0, "crusher_jaws": 0.0, "crusher_sieve": 0.0, "sawmill_blade": 0.0, "boot_meter": 0.0, "golden_shovel": 0.0, "nest_box": 3.0, "pen_gate": 3.0,
	"bonk_bow": 0.0, "plunger_arrow": 0.05, "longshot_string": 0.0, "truffle": 0.3, "golden_truffle": 0.3, "truffle_omelette": 0.4, "truffle_souffle": 0.4, "boar_bristle": 0.05,
	"venison": 0.8, "roast_venison": 0.8, "raw_pie": 0.5, "golden_pie": 0.5, "roast_turnip": 0.4, "roast_carrot": 0.4, "roast_tomato": 0.4, "deer_hide": 0.6, "antler": 0.7, "bait_pile": 2.0,
	"sporecap": 0.5, "toasted_cap": 0.5, "glowspore": 0.1, "golden_spore": 0.2, "spring_cap": 3.0, "glow_lamp": 2.0, "rain_barrel": 5.0, "flour": 0.5, "loaf": 0.4, "golden_loaf": 0.4, "charcoal_loaf": 0.3, "millstone_stone": 0.0, "tomato_juice": 0.6, "pickled_carrot": 0.6, "pickled_turnip": 0.6, "tomato_jam": 0.6, "tomato_jam_reserve": 0.6, "carrot_chutney": 0.6, "carrot_chutney_reserve": 0.6, "turnip_relish": 0.6, "turnip_relish_reserve": 0.6, "zip_tall": 3.0, "zip_short": 2.0}
const CARRY_FREE := 30.0       ## below this you move at full speed
const CARRY_WHEELBARROW := 40.0  ## extra free capacity with a wheelbarrow
const CARRY_SADDLE_BAGS := 20.0  ## your friend the goat hauls this much in the bags

## Raw -> cooked at a campfire (pure data, tested).
const COOKABLE := {"rabbit_meat": "cooked_meat", "venison": "roast_venison", "sporecap": "toasted_cap"}
const COOK_TIME := 3.0
## Furnace smelting (Terraria-style station tier): 1 ore + 1 wood fuel -> 1 ingot in 4s (workbench hand-smelting needs 2 ore).
## Anvil (Terraria-style tier): hammer ingots into hull plates, 3 strikes. Cheaper than the workbench plate (no planks, 2 ingots).
const ANVIL_RECIPES := [{"id": "rocket_plate", "in": {"copper_ingot": 2}, "out": "rocket_plate", "strikes": 3}]
## Invention Bench gadgets (Terraria Tinkerer-style combos): one-off wearables that change how you move and gather.
const INVENTIONS := [
	{"id": "magnet_gloves", "in": {"copper_ingot": 2, "gem": 1, "plank": 1}, "taps": 2, "line": "Magnet Gloves! Loot now flies to you from twice as far."},
	{"id": "spring_boots", "in": {"rabbit_pelt": 2, "copper_ingot": 1, "plank": 2}, "taps": 3, "line": "Spring Boots! Boing. Gravity filed a complaint."},
	{"id": "glider", "in": {"rabbit_pelt": 3, "plank": 2, "copper_ingot": 1}, "taps": 3, "line": "Pelt Glider! Hold jump in the air to float. Rabbits are not consulted."},
	## Gadget combine (Terraria Tinkerer-style): Magnet Gloves + junk -> a funnier, stronger gadget that replaces them.
	{"id": "loot_vacuum", "in": {"magnet_gloves": 1, "copper_ingot": 2, "gem": 1, "plank": 1}, "taps": 4, "line": "LOOT VACUUM! Everything not nailed down comes to you. Check your pockets for neighbours."},
]
const MAGNET_BASE := 2.6
const MAGNET_GLOVES := 5.4
const MAGNET_VACUUM := 11.0
const JUMP_BASE := 5.0
const JUMP_BOOTS := 6.6
const SMELTABLE := {"copper_ore": {"out": "copper_ingot", "ore": 1, "fuel": 1}, "iron_ore": {"out": "iron_ingot", "ore": 1, "fuel": 1}}
const SMELT_TIME := 4.0

const CARRY_LIMIT := 4   ## max stolen items in your pockets

const NEW_DAY_JOKES := [
	"The rooster has opinions about this.",
	"The goat ate your alarm clock. Again.",
	"Somewhere, a rocket waits. Patiently. Very patiently.",
	"You feel 3% more like a farmer today.",
	"The turnips whisper. Probably fine.",
]

var money: int = 50
var inventory: Dictionary = {"turnip_seed": 5}
var built: Array = []   ## placed building pieces: {id, x, z, r, l (storey, optional)}
var drench := 0.0   ## Drench: 0 dry .. 1 soaked (not saved; sleeping dries you)
var buffs: Dictionary = {}   ## FoodBuffs: kind -> seconds left (saved)
var rested := 0   ## comfort of the bed you woke in (0..4): easier sprinting
var day: int = 1
var star_night := 0   ## last night a star came down (saved)
var time_of_day: float = START_TIME
var current_tool: int = Tool.HOE
var best_swing_leap := 0.0   ## furthest jump off a rope swing (m)
var selected_recipe: int = 0         ## workbench picker choice (not saved)
var pinned_recipe := ""              ## recipe id pinned to the HUD from the Pattern Book (saved)
var craft_stars := {}                ## run 97: best Good Strikes (0-3) per one-off item made at the bench (saved)
var selected_crop: String = "turnip"   ## which seed the Seeds tool plants
var clock_running: bool = true
var total_earned: int = 0
var fish_log: Dictionary = {}   ## species -> {n, best (cm)}
var cat_fed_day := -1            ## the day Gran's tabby was last fed (saved)
var cat_food := ""               ## what she ate; a thank-you gift is owed while set (saved)
var robin_hearts := 0            ## run 95: how much the garden robin trusts you, 0..5 (saved)
var robin_fed_day := -1          ## the day she last ate from your Bird Table (saved)
var crime_suspicion: float = 0.0   ## highest witness meter right now (HUD only)
var fence_sold_today: int = 0   ## items fenced today (resets each morning)
var ground_wet := 0.0    ## 0 dry .. 1 soaked; puddles follow it (saved)
var best_slide := 0.0    ## longest belly slide in metres (saved)
var pours: Array = []    ## puddles you poured: {x, z, r, left} (not saved)
const POUR_TIME := 45.0  ## seconds a poured puddle lasts
const POUR_FADE := 18.0  ## it drains away over the last stretch
const MAX_POURS := 4     ## the ground shader draws this many
var heat: float = 0.0           ## 0..MAX_HEAT, rises when witnesses sound the alarm
var strongbox_empty_day := 0    ## day the Mayor's Strongbox was emptied (0 = full)
var strongbox_jobs := 0         ## times you have emptied it (also reshuffles the combination)

var best_round := 0.0      ## fastest clear round of Gran's Paddock Jumps (0 = none yet)
var goat_friend := false   ## the goat is tamed (restored from the goat's own save entry)
var car_owned: bool = false
## Soapbox Garage (see SoapDesign): the build, the spare-parts bin, bits lying in the world.
var soap_design: Array = []
var soap_blueprint: Array = []   ## the last build you drove, for quick repairs
var soap_stock: Dictionary = {}
var soap_loose: Dictionary = {}  ## knocked off in a crash and not yet gathered
var soap_gift := false           ## Gran's starter crate has been handed over
var soap_best_jump := 0.0        ## metres
## Backfield Derby: unlocked cup, wins, and per-cup best time, splits and ghost.
var race_record: Dictionary = RaceRules.sanitize_record({})
var building := false            ## the garage editor is open (not saved)
var map_open := false            ## Gran's map is on screen (not saved)
var map_seen: PackedByteArray = MapRules.fresh()   ## fog-of-war grid (see MapRules)
var map_found: Array = []        ## landmark ids pinned by discovery
var map_pins: Array = []         ## your own pins: [x, z]
var best_fling := 0.0            ## metres flung off a windmill sail
var best_zip := 0.0              ## fastest zipline ride, m/s
var stash: Dictionary = {}  ## shared contents of every Storage Chest (Gran's magic stash)
var friends: Dictionary = {}  ## townsfolk name -> friendship record (see Friendship)
var parcels: Array = []       ## unopened doorstep parcels: {"from", "items"}
var talking := false          ## a conversation is open: the farmer stands still (not saved)
var story_act: int = 0   ## index into Story.ACTS (saved)
var ship_design: Dictionary = StarshipDesign.default_design()   ## starship workshop (saved)
var ship_unlocked: Array = []    ## "slot:id" parts already paid for (saved)
var moon_landings: int = 0       ## saved
var boar_beaten_day := -1   ## Sir Snortsalot sulks for the rest of the day he loses
var boar_wins := 0
var pig_fed := 0              ## veg offered to the Truffle Pig (tamed at 3)
var pig_mud := 0.0            ## how caked in mud Pigsley is, 0..1 (saved)
var pig_dug_day := -1         ## last day she dug up her truffle (saved)
var deer_day := -1            ## the day `deer_taken` belongs to
var deer_taken: Array = []     ## herd members already bonked today
var moon_flag := false           ## flag planted (saved)
var ending := ""                 ## "hero" / "outlaw" once the Moon is reached (saved)
var meadow_cut: Dictionary = {}  ## cut grass tuft index (as text) -> day it was cut (saved)
var flock: Array = []      ## names of hens that hatched here (the first four come with the farm)
var chicks: Array = []     ## [{x, z, age}] still growing up
var saved_world := {}      ## last loaded per-node state, for hens re-created after a load
var _story_timer := 0.0
var car_parts: Array = []   ## installed Car.PARTS ids
var car_damage: float = 0.0   ## 0 mint .. 1 wreck
var car_pos: Array = [8.0, 0.0, 14.0, 1.5708]   ## x, y, z, heading of the parked car

var reputation: float = 0.0     ## -MAX_REP (Outlaw) .. +MAX_REP (Lawful)

const MAX_REP := 10.0
const FENCE_DAILY_ITEMS := 3    ## Shady Sal only has room for this many items per day
const FENCE_CUT := 0.5          ## fence pays this share of an item's value
const FENCE_HEAT_PENALTY := 0.2  ## price cut per heat level above 1
const MAX_HEAT := 3.0
const HEAT_DECAY_PER_DAY := 1.0
const OUT_COOL_PER_SEC := 0.008  ## slower cooling in the open while no cop has line of sight (125s per level)
const CROUCH_COOL_PER_SEC := 0.014  ## out-of-sight cooling while crouched in the open (~70s per level)
const HIDE_COOL_PER_SEC := 0.025  ## heat shed per second while out of sight (40s per level)
const HEAT_NAMES := ["Clean as a turnip", "Raised eyebrows", "Angry whispers", "Pitchforks (pending)"]


func _ready() -> void:
	setup_input()


func _process(delta: float) -> void:
	_story_timer += delta
	if _story_timer >= 0.5:
		_story_timer = 0.0
		check_story()
	if not clock_running:
		return
	tick_wet(delta)
	if not buffs.is_empty():
		buffs = FoodBuffs.tick(buffs, delta)
	time_of_day += delta / DAY_LENGTH
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		advance_day()


## Advance the story when the current act's checklist is complete. Returns true if it advanced.
func check_story() -> bool:
	if not Story.act_complete(story_act, self):
		return false
	var done: Dictionary = Story.ACTS[story_act]
	story_act += 1
	earn(int(done["reward"]))
	say("Act complete: %s! +$%d" % [done["title"], int(done["reward"])])
	if not Story.is_finished(story_act):
		say(str(Story.ACTS[story_act]["intro"]))
	shake.emit(0.6)
	story_advanced.emit(story_act)
	return true


# ---------------------------------------------------------------- money & items

func earn(amount: int) -> void:
	money += amount
	total_earned += amount
	money_changed.emit(money)


func spend(amount: int) -> bool:
	if amount > money:
		return false
	money -= amount
	money_changed.emit(money)
	return true


## Index of the first recipe whose ingredients you hold, or -1 (pure, tested).
func first_craftable() -> int:
	for i in RECIPES.size():
		if can_craft(i):
			return i
	return -1


## Recipe picker (workbench): index of the next recipe not yet owned (one-off upgrades), wrapping. Pure.
static func next_recipe(current: int, dir: int, owned_once: Array) -> int:
	var n := RECIPES.size()
	for step in range(1, n + 1):
		var i := posmod(current + dir * step, n)
		if not (i in owned_once):
			return i
	return current


func owned_once_recipes() -> Array:
	var out: Array = []
	for i in RECIPES.size():
		if RECIPES[i].get("once", false):
			for id in RECIPES[i]["out"]:
				if count(id) > 0 or id in car_parts:
					out.append(i)
	return out


func cycle_recipe(dir: int = 1) -> int:
	selected_recipe = next_recipe(selected_recipe, dir, owned_once_recipes())
	return selected_recipe


## "need 2 more Wood, 1 more Stone" for the recipe (empty when craftable).
func recipe_missing(idx: int) -> String:
	var parts: PackedStringArray = []
	for id in RECIPES[idx]["in"]:
		var lack: int = int(RECIPES[idx]["in"][id]) - count_with_stash(id)
		if lack > 0:
			parts.append("%d more %s" % [lack, ITEMS[id]["name"]])
	return "need " + ", ".join(parts) if parts.size() > 0 else ""


func can_craft(idx: int) -> bool:
	if idx < 0 or idx >= RECIPES.size():
		return false
	if RECIPES[idx].get("once", false):
		for id in RECIPES[idx]["out"]:
			if count(id) > 0 or id in car_parts:
				return false   # one-off upgrade already owned (or bolted to the car)
	for id in RECIPES[idx]["in"]:
		if count_with_stash(id) < int(RECIPES[idx]["in"][id]):
			return false
	return true


func craft(idx: int) -> bool:
	if not can_craft(idx):
		return false
	for id in RECIPES[idx]["in"]:
		var need := int(RECIPES[idx]["in"][id])
		var from_pockets := mini(need, count(id))
		if from_pockets > 0:
			remove_item(id, from_pockets)
		if need > from_pockets:
			stash[id] = int(stash.get(id, 0)) - (need - from_pockets)
			if int(stash[id]) <= 0:
				stash.erase(id)
	for id in RECIPES[idx]["out"]:
		add_item(id, int(RECIPES[idx]["out"][id]))
	return true


static func recipe_text(idx: int) -> String:
	var r: Dictionary = RECIPES[idx]
	var ins: PackedStringArray = []
	for id in r["in"]:
		ins.append("%d %s" % [r["in"][id], ITEMS[id]["name"]])
	var outs: PackedStringArray = []
	for id in r["out"]:
		outs.append("%d %s" % [r["out"][id], ITEMS[id]["name"]])
	return "%s -> %s" % [", ".join(ins), ", ".join(outs)]


func count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


## Total weight of everything in the pockets (tested).
func carry_weight() -> float:
	var w := 0.0
	for id in inventory.keys():
		w += float(inventory[id]) * float(ITEM_WEIGHT.get(id, 0.2))
	return w


func carry_free() -> float:
	return CARRY_FREE + (CARRY_WHEELBARROW if count("wheelbarrow") > 0 else 0.0) \
		+ (CARRY_SADDLE_BAGS if goat_friend and count("saddle_bags") > 0 else 0.0)


## Pure (tested): pickup magnet radius, doubled by Magnet Gloves.
static func magnet_range(gloves: bool, vacuum: bool = false) -> float:
	if vacuum:
		return MAGNET_VACUUM
	return MAGNET_GLOVES if gloves else MAGNET_BASE


## Pure (tested): jump speed; Spring Boots boost on foot, a mount keeps its own jump.
static func jump_speed(boots: bool, mounted: bool, mount_jump: float) -> float:
	if mounted:
		return mount_jump
	return JUMP_BOOTS if boots else JUMP_BASE


## Pure (tested): first not-yet-owned gadget the pockets can pay for, or {}.
static func invention_ready(inv: Dictionary) -> Dictionary:
	for r in INVENTIONS:
		if int(inv.get(r["id"], 0)) > 0:
			continue
		var ok := true
		for id in r["in"]:
			if int(inv.get(id, 0)) < int(r["in"][id]):
				ok = false
		if ok:
			return r
	return {}


## Items that exist as physical things you can drop on the ground (seeds, tools and pieces cannot).
const DROPPABLE := ["star_shard", "wood", "plank", "stone", "iron_ore", "iron_ingot", "copper_ore", "copper_ingot", "gem", "carrot", "rabbit_meat", "rabbit_pelt", "turnip", "tomato", "rabbit_stew", "cooked_meat", "egg", "glow_crystal", "hay", "sunmint", "goose_feather", "truffle", "golden_truffle", "truffle_omelette", "truffle_souffle", "boar_bristle", "plunger_arrow", "venison", "roast_venison", "deer_hide", "antler", "sporecap", "toasted_cap", "glowspore", "golden_spore", "stew_speed_speed", "stew_speed_stamina", "stew_speed_spring", "stew_speed_nose", "stew_stamina_stamina", "stew_stamina_spring", "stew_stamina_nose", "stew_spring_spring", "stew_spring_nose", "stew_nose_nose", "stew_sludge", "cow_milk", "butter", "buttermilk", "buttered_bread"]


## Pure (tested): which item G drops: the one adding the most weight to your pockets (ties: alphabetical).
func drop_candidate() -> String:
	var best := ""
	var best_w := -1.0
	var ids := inventory.keys()
	ids.sort()
	for id in ids:
		if not (id in DROPPABLE) or count(id) <= 0:
			continue
		var w := float(count(id)) * float(ITEM_WEIGHT.get(id, 0.2))
		if w > best_w:
			best_w = w
			best = id
	return best


## Items that stay in your pockets: tools, mounts, car parts and stolen loot (the law can find a chest).
const NO_STASH := ["star_lamps", "iron_pickaxe", "cart_spring", "cart_scoop", "copper_pickaxe", "gem_pickaxe", "copper_axe", "wheelbarrow", "water_cart", "grub_lever", "saddle", "turbo_engine", "offroad_wheels", "rocket_booster", "magnet_gloves", "spring_boots", "glider", "slingshot", "loot_vacuum", "miner_helmet", "scythe", "bug_net", "umbrella", "glint_lens", "prism_lens", "chime_charm", "bull_bar", "drift_tyres", "velvet_picks", "saddle_bags", "goat_whistle", "barrow_boards", "barrow_spring", "bonk_bow", "longshot_string", "goat_cart", "cart_rails", "cart_net", "cowbell", "stethoscope", "tow_chain", "spring_hitch", "bicycle", "bike_basket", "bike_card", "bike_wings"]


## Pure (tested): can this item go in a chest?
static func stashable(id: String) -> bool:
	return ITEMS.has(id) and not (id in NO_STASH) and not bool(ITEMS[id].get("loot", false))


## Pocket count plus what the chest holds (crafting draws on both, Terraria-style).
func count_with_stash(id: String) -> int:
	return count(id) + int(stash.get(id, 0))


## Pure (tested): Terraria "Quick Stack": move every stashable item from `inv` into `stash`
## (all of it). Returns the number of items moved.
static func quick_stack(inv: Dictionary, st: Dictionary) -> int:
	var moved := 0
	for id in inv.keys().duplicate():
		if stashable(id):
			var n := int(inv[id])
			st[id] = int(st.get(id, 0)) + n
			inv.erase(id)
			moved += n
	return moved


## Pure (tested): take everything back out of the chest. Returns the number of items moved.
static func take_all(inv: Dictionary, st: Dictionary) -> int:
	var moved := 0
	for id in st.keys().duplicate():
		var n := int(st[id])
		inv[id] = int(inv.get(id, 0)) + n
		st.erase(id)
		moved += n
	return moved


func chest_deposit() -> int:
	var n := GameState.quick_stack(inventory, stash)
	if n > 0:
		inventory_changed.emit()
	return n


func chest_withdraw() -> int:
	var n := GameState.take_all(inventory, stash)
	if n > 0:
		inventory_changed.emit()
	return n


func add_item(item_id: String, amount: int = 1) -> void:
	inventory[item_id] = count(item_id) + amount
	inventory_changed.emit()


func remove_item(item_id: String, amount: int = 1) -> bool:
	if count(item_id) < amount:
		return false
	inventory[item_id] = count(item_id) - amount
	if inventory[item_id] == 0:
		inventory.erase(item_id)
	inventory_changed.emit()
	return true


func loot_count() -> int:
	var n := 0
	for id in inventory.keys():
		if ITEMS.get(id, {}).get("loot", false):
			n += count(id)
	return n


func can_carry(amount: int = 1) -> bool:
	return loot_count() + amount <= CARRY_LIMIT


## Adds a stolen item if the carry limit allows. Returns false when too heavy.
func add_loot(item_id: String) -> bool:
	if not can_carry():
		return false
	add_item(item_id, 1)
	return true


func item_name(item_id: String) -> String:
	return ITEMS.get(item_id, {}).get("name", item_id)


## Shop price multiplier: Lawful folks get 2% off per point (max 20%), shopkeepers
## add 10% per heat level above 1 ("hot goods surcharge").
func shop_multiplier() -> float:
	return 1.0 - 0.02 * maxf(0.0, reputation) + 0.1 * maxf(0.0, heat - 1.0)


func shop_price(item_id: String, amount: int = 1) -> int:
	return int(round(float(ITEMS[item_id]["buy"] * amount) * shop_multiplier()))


func buy(item_id: String, amount: int = 1) -> bool:
	var price: int = shop_price(item_id, amount)
	if not spend(price):
		return false
	add_item(item_id, amount)
	return true


## Sells every sellable item. Returns the money earned.
func sell_all() -> int:
	var total := 0
	for item_id in inventory.keys():
		var price: int = ITEMS.get(item_id, {}).get("sell", 0)
		if price > 0:
			total += price * count(item_id)
			inventory.erase(item_id)
	if total > 0:
		inventory_changed.emit()
		earn(total)
		add_reputation(0.5)   # honest work looks good on you
	return total


## What the fence would pay right now for everything stolen in your pockets.
func fence_offer() -> int:
	var prices: Array = []
	for id in inventory.keys():
		if ITEMS.get(id, {}).get("loot", false):
			for n in count(id):
				prices.append(fence_price(id))
	prices.sort()
	prices.reverse()
	var total := 0
	for k in mini(prices.size(), fence_room()):
		total += prices[k]
	return total


## Per-item fence price: half value, +4% per Outlaw point (they like a pro).
func fence_price(item_id: String) -> int:
	var v: int = ITEMS.get(item_id, {}).get("value", 0)
	var bonus := 1.0 + 0.04 * maxf(0.0, -reputation)
	return int(round(v * FENCE_CUT * bonus * fence_nerves()))


## The fence gets jumpy when the law is sniffing about: -20% per heat level above 1.
func fence_nerves() -> float:
	return 1.0 - FENCE_HEAT_PENALTY * maxf(0.0, float(heat_level() - 1))


## How many more items the fence will take today.
func fence_room() -> int:
	return maxi(0, FENCE_DAILY_ITEMS - fence_sold_today)


## Sells stolen goods to the fence (up to the daily cap, priciest first). Returns money earned;
## turns you more Outlaw.
func fence_sell_all() -> int:
	var total := 0
	var items := 0
	var ids: Array = []
	for id in inventory.keys():
		if ITEMS.get(id, {}).get("loot", false):
			ids.append(id)
	ids.sort_custom(func(a, b): return fence_price(a) > fence_price(b))
	for id in ids:
		while count(id) > 0 and items < fence_room():
			total += fence_price(id)
			items += 1
			inventory[id] -= 1
			if inventory[id] <= 0:
				inventory.erase(id)
	if items > 0:
		fence_sold_today += items
		inventory_changed.emit()
		earn(total)
		add_reputation(-1.0 * items)
		hint_event.emit("fence")
	return total


func add_reputation(amount: float) -> void:
	reputation = clampf(reputation + amount, -MAX_REP, MAX_REP)


func reputation_title() -> String:
	if reputation >= 3.0:
		return "Lawful"
	if reputation <= -3.0:
		return "Outlaw"
	return "Honest-ish"


func say(text: String) -> void:
	toast.emit(text)


func set_tool(index: int) -> void:
	if index == Tool.SEEDS and current_tool == Tool.SEEDS:
		cycle_crop()
		return
	if index == Tool.BOW and count("bonk_bow") <= 0:
		return
	if index != Tool.SHOVEL and index != Tool.BOW:
		index = clampi(index, 0, TOOL_NAMES.size() - 1)
	if index == Tool.SLINGSHOT and count("slingshot") <= 0:
		say("Craft a Slingshot at the workbench first (2 planks + 1 rabbit pelt).")
		return
	current_tool = index
	tool_changed.emit(current_tool)


## A number key or d-pad press. [1] with the Hoe already out swaps to the Shovel and back.
func press_tool(index: int) -> void:
	if index == Tool.HOE and current_tool == Tool.HOE:
		set_tool(Tool.SHOVEL)
	elif index == Tool.SLINGSHOT and count("bonk_bow") > 0 and (current_tool == Tool.SLINGSHOT or count("slingshot") <= 0):
		set_tool(Tool.BOW)
	else:
		set_tool(index)


## Pressing [2] again with seeds in hand switches to the next seed type.
func cycle_crop() -> void:
	var i := CROP_ORDER.find(selected_crop)
	selected_crop = CROP_ORDER[(i + 1) % CROP_ORDER.size()]
	tool_changed.emit(current_tool)


func crop_seed_id(crop: String = "") -> String:
	return (selected_crop if crop == "" else crop) + "_seed"


func tool_label(i: int) -> String:
	if i == Tool.SEEDS:
		return "%s Seeds" % selected_crop.capitalize()
	if i == Tool.SHOVEL or (i == Tool.HOE and current_tool == Tool.SHOVEL):
		return "Gold Shovel" if count("golden_shovel") > 0 else "Shovel"
	if i == Tool.BOW or (i == Tool.SLINGSHOT and (current_tool == Tool.BOW or (count("slingshot") <= 0 and count("bonk_bow") > 0))):
		return "Bonk Bow"
	if i == Tool.HOE and count("scythe") > 0:
		return "Hoe Scythe"
	return TOOL_NAMES[i]


# ---------------------------------------------------------------- heat

func heat_level() -> int:
	return int(ceil(heat - 0.001))


func heat_name() -> String:
	return HEAT_NAMES[clampi(heat_level(), 0, HEAT_NAMES.size() - 1)]


func add_heat(amount: float) -> void:
	heat = clampf(heat + amount, 0.0, MAX_HEAT)
	if amount > 0.0:
		hint_event.emit("heat")
		add_reputation(-amount)   # getting caught costs your good name


## Lie low: heat cools while you are hidden indoors and nobody is chasing you.
## `unseen` = in the open but out of every cop's line of sight: cools, slowly.
## `lying_low` is true while heat is actually cooling (HUD shows a hint).
var lying_low := false
var in_closet := false   ## hiding in a wardrobe (not saved)
const CLOSET_COOL_MULT := 3.0

func cool_heat(delta: float, hidden: bool, chased: bool, unseen: bool = false, crouched: bool = false, closet: bool = false) -> void:
	lying_low = false
	if chased or heat <= 0.0:
		return
	lying_low = hidden or unseen
	if hidden:
		heat = maxf(0.0, heat - HIDE_COOL_PER_SEC * (CLOSET_COOL_MULT if closet else 1.0) * delta)
	elif unseen:
		heat = maxf(0.0, heat - (CROUCH_COOL_PER_SEC if crouched else OUT_COOL_PER_SEC) * delta)
	if heat <= 0.0:
		lying_low = false


## Constable Bumble caught you. Loot is confiscated, a quarter of your cash
## (min $10, never more than you have) is fined, and the heat drops to level 1.
## Returns {"fine": int, "loot": int}.
func arrest() -> Dictionary:
	var lost := 0
	for id in inventory.keys():
		if ITEMS.get(id, {}).get("loot", false):
			lost += count(id)
			inventory.erase(id)
	var fine := mini(money, maxi(10, int(money * 0.25)))
	money -= fine
	heat = minf(heat, 1.0)
	inventory_changed.emit()
	hint_event.emit("arrest")
	return {"fine": fine, "loot": lost}


# ---------------------------------------------------------------- wet ground

## How much sun there is to dry things (0 night .. 1 day).
func sun_amount() -> float:
	return clampf(sin((time_of_day - 0.25) * TAU) * 3.0, 0.0, 1.0)


func tick_wet(delta: float) -> void:
	var raining := Weather.is_wet(weather())
	ground_wet = Wet.step(ground_wet, raining, sun_amount(), delta, DAY_LENGTH)
	for i in range(pours.size() - 1, -1, -1):
		pours[i]["left"] -= delta
		if pours[i]["left"] <= 0.0:
			pours.remove_at(i)
	if raining and is_inside_tree():
		get_tree().call_group("rainbarrel", "rain_tick", delta)


func pour_puddle(at: Vector3, radius: float) -> void:
	pours.append({"x": at.x, "z": at.z, "r": radius, "left": POUR_TIME})
	while pours.size() > MAX_POURS:
		pours.pop_front()


## Poured puddles as the wet rules and shaders see them: {x, z, r, fill}.
func pour_discs() -> Array:
	var out: Array = []
	for p in pours:
		# They spread in the first second, then drain at the end.
		var spread := clampf((POUR_TIME - float(p["left"])) / 1.2, 0.15, 1.0)
		out.append({"x": p["x"], "z": p["z"], "r": p["r"], "fill": spread * clampf(float(p["left"]) / POUR_FADE, 0.0, 1.0)})
	return out


## Standing water under a world position (0 indoors, up high or off the map).
func water_depth(at: Vector3) -> float:
	if absf(at.x) > Wet.MAP_EXTENT * 0.5 or absf(at.z) > Wet.MAP_EXTENT * 0.5:
		return 0.0
	if at.y > Terrain.height_at(at.x, at.z) + CarPhysics.road_height(at.x, at.z) + 0.3:
		return 0.0
	if ground_wet <= 0.0 and pours.is_empty():
		return 0.0
	return Wet.depth(at.x, at.z, ground_wet, pour_discs())


# ---------------------------------------------------------------- time

func advance_day() -> void:
	var yesterday_wet := Weather.is_wet(weather())
	day += 1
	pours.clear()
	ground_wet = Wet.morning(ground_wet, yesterday_wet, Weather.is_wet(weather()))
	if is_inside_tree() and (yesterday_wet or Weather.is_wet(weather())):
		get_tree().call_group("rainbarrel", "fill_up")
	heat = maxf(0.0, heat - HEAT_DECAY_PER_DAY)
	fence_sold_today = 0
	for node in get_tree().get_nodes_in_group("daily"):
		node.on_new_day(self)
	var w := weather()
	if Weather.is_wet(w):
		for node in get_tree().get_nodes_in_group("daily"):
			if node.has_method("rain_water"):
				node.rain_water()
	# Sprinklers run last, once every plot has had its night.
	for node in get_tree().get_nodes_in_group("sprinkler"):
		node.morning_spray()
	# Rain barrels only spend water on plots nobody else has reached.
	for node in get_tree().get_nodes_in_group("rainbarrel"):
		node.morning_pour(self)
	day_changed.emit(day)
	if Weather.is_wet(w):
		say(Weather.morning_line(w))
	else:
		say("Day %d. %s" % [day, NEW_DAY_JOKES[day % NEW_DAY_JOKES.size()]])
	save_game()


## Today's weather (deterministic from the day number).
func weather() -> String:
	return Weather.for_day(day)


## Hand in today's favour for a townsperson if the goods are in your pockets. Returns it, or {}.
func hand_in_favour(who: String) -> Dictionary:
	var f := Friendship.complete_favour(friends, inventory, who, day)
	if f.is_empty():
		return {}
	remove_item(f["item"], int(f["n"]))
	earn(int(f["pay"]))
	add_reputation(0.5)
	return f


## Give one item from your pockets to a townsperson (one gift a day each).
func give_gift(who: String, item_id: String) -> Dictionary:
	if count(item_id) <= 0:
		return {"ok": false, "taste": "", "points": 0, "line": ""}
	var r := Friendship.give(friends, who, item_id, day)
	if r["ok"]:
		remove_item(item_id, 1)
	return r


## Skip to the next morning (used by the bed).
func sleep() -> void:
	buffs = {}
	drench = 0.0
	rested = 0   # only a cosy bed of your own sets this again
	time_of_day = START_TIME
	advance_day()


func clock_text() -> String:
	var minutes := int(time_of_day * 24.0 * 60.0)
	var h := (minutes / 60) % 24
	var m := (minutes % 60) / 10 * 10
	var suffix := "AM" if h < 12 else "PM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m, suffix]


func buy_car() -> bool:
	if car_owned or not spend(Car.PRICE):
		return false
	car_owned = true
	car_parts = []
	car_damage = 0.0
	car_pos = [8.0, 0.0, 14.0, 1.5708]
	return true


# ---------------------------------------------------------------- save / load

func to_dict() -> Dictionary:
	var world := {}
	for node in get_tree().get_nodes_in_group("saveable"):
		world[str(node.name)] = node.to_dict()
	return {
		"version": 1,
		"pinned_recipe": pinned_recipe,
		"craft_stars": craft_stars.duplicate(),
		"money": money,
		"inventory": inventory,
		"built": built.duplicate(true),
		"rested": rested,
		"buffs": buffs.duplicate(),
		"day": day,
		"star_night": star_night,
		"time_of_day": time_of_day,
		"current_tool": current_tool,
		"selected_crop": selected_crop,
		"total_earned": total_earned,
		"swing_best": best_swing_leap,
		"fish_log": fish_log.duplicate(true),
		"cat_fed_day": cat_fed_day,
		"cat_food": cat_food,
		"robin_hearts": robin_hearts,
		"robin_fed_day": robin_fed_day,
		"heat": heat,
		"strongbox_empty_day": strongbox_empty_day,
		"strongbox_jobs": strongbox_jobs,
		"fence_sold_today": fence_sold_today,
		"ground_wet": ground_wet,
		"best_slide": best_slide,
		"best_round": best_round,
		"map_seen": MapRules.encode(map_seen),
		"map_found": map_found.duplicate(),
		"map_pins": map_pins.duplicate(true),
		"best_fling": best_fling,
		"best_zip": best_zip,
		"reputation": reputation,
		"car_owned": car_owned,
		"soap_design": soap_design.duplicate(true),
		"soap_blueprint": soap_blueprint.duplicate(true),
		"soap_stock": soap_stock.duplicate(),
		"soap_loose": soap_loose.duplicate(),
		"soap_gift": soap_gift,
		"soap_best_jump": soap_best_jump,
		"race_record": race_record.duplicate(true),
		"car_parts": car_parts,
		"car_damage": car_damage,
		"story_act": story_act,
		"ship_design": ship_design.duplicate(),
		"ship_unlocked": ship_unlocked.duplicate(),
		"moon_landings": moon_landings,
		"moon_flag": moon_flag,
		"boar_beaten_day": boar_beaten_day,
		"boar_wins": boar_wins,
		"deer_day": deer_day,
		"pig_fed": pig_fed,
		"pig_dug_day": pig_dug_day,
		"pig_mud": pig_mud,
		"deer_taken": deer_taken.duplicate(),
		"ending": ending,
		"stash": stash,
		"friends": friends.duplicate(true),
		"parcels": parcels.duplicate(true),
		"meadow_cut": meadow_cut.duplicate(),
		"flock": flock.duplicate(),
		"chicks": chicks.duplicate(true),
		"car_pos": car_pos,
		"world": world,
	}


func from_dict(data: Dictionary) -> void:
	goat_friend = false
	boar_beaten_day = int(data.get("boar_beaten_day", -1))
	boar_wins = int(data.get("boar_wins", 0))
	deer_day = int(data.get("deer_day", -1))
	pig_fed = int(data.get("pig_fed", 0))
	pig_dug_day = int(data.get("pig_dug_day", -1))
	pig_mud = clampf(float(data.get("pig_mud", 0.0)), 0.0, 1.0)
	deer_taken = []
	for k in data.get("deer_taken", []):
		deer_taken.append(int(k))
	money = int(data.get("money", 50))
	inventory = {}
	var inv: Dictionary = data.get("inventory", {})
	for k in inv.keys():
		inventory[k] = int(inv[k])
	rested = clampi(int(data.get("rested", 0)), 0, BuildGrid.COZY_MAX)
	buffs = {}
	for bk in data.get("buffs", {}):
		buffs[str(bk)] = float(data["buffs"][bk])
	built = []
	for d in data.get("built", []):
		if typeof(d) == TYPE_DICTIONARY:
			built.append(d)
	day = int(data.get("day", 1))
	star_night = int(data.get("star_night", 0))
	time_of_day = float(data.get("time_of_day", START_TIME))
	current_tool = int(data.get("current_tool", 0))
	selected_crop = str(data.get("selected_crop", "turnip"))
	if not CROPS.has(selected_crop):
		selected_crop = "turnip"
	total_earned = int(data.get("total_earned", 0))
	fish_log = {}
	var fl: Dictionary = data.get("fish_log", {})
	for k in fl.keys():
		fish_log[str(k)] = {"n": int(fl[k].get("n", 1)), "best": int(fl[k].get("best", 0))}
	cat_fed_day = int(data.get("cat_fed_day", -1))
	cat_food = str(data.get("cat_food", ""))
	robin_hearts = int(data.get("robin_hearts", 0))
	robin_fed_day = int(data.get("robin_fed_day", -1))
	heat = float(data.get("heat", 0.0))
	strongbox_empty_day = int(data.get("strongbox_empty_day", 0))
	strongbox_jobs = int(data.get("strongbox_jobs", 0))
	reputation = float(data.get("reputation", 0.0))
	fence_sold_today = int(data.get("fence_sold_today", 0))
	pours.clear()
	ground_wet = clampf(float(data.get("ground_wet", Wet.RAIN_MORNING if Weather.is_wet(Weather.for_day(day)) else 0.0)), 0.0, 1.0)
	best_slide = clampf(float(data.get("best_slide", 0.0)), 0.0, 999.0)
	best_round = clampf(float(data.get("best_round", 0.0)), 0.0, 999.0)
	car_owned = bool(data.get("car_owned", false))
	soap_design = SoapDesign.sanitize(data.get("soap_design", []))
	soap_blueprint = SoapDesign.sanitize(data.get("soap_blueprint", []))
	# Bits that were still on the ground when you quit are waiting in the bin.
	soap_stock = {}
	for key in ["soap_stock", "soap_loose"]:
		var bin: Dictionary = data.get(key, {})
		for k in bin.keys():
			if SoapDesign.PARTS.has(k) and int(bin[k]) > 0:
				soap_stock[str(k)] = int(soap_stock.get(k, 0)) + int(bin[k])
	soap_loose = {}
	soap_gift = bool(data.get("soap_gift", false))
	soap_best_jump = clampf(float(data.get("soap_best_jump", 0.0)), 0.0, 500.0)
	race_record = RaceRules.sanitize_record(data.get("race_record", {}))
	building = false
	car_parts = data.get("car_parts", [])
	car_damage = clampf(float(data.get("car_damage", 0.0)), 0.0, 1.0)
	story_act = clampi(int(data.get("story_act", 0)), 0, Story.act_count())
	ship_design = StarshipDesign.sanitize(data.get("ship_design", {}))
	ship_unlocked = []
	for k in data.get("ship_unlocked", []):
		ship_unlocked.append(str(k))
	moon_landings = int(data.get("moon_landings", 0))
	moon_flag = bool(data.get("moon_flag", false))
	ending = str(data.get("ending", ""))
	stash = {}
	var st: Dictionary = data.get("stash", {})
	for k in st.keys():
		stash[k] = int(st[k])
	friends = Friendship.sanitize(data.get("friends", {}))
	parcels = []
	for pc in data.get("parcels", []):
		if typeof(pc) == TYPE_DICTIONARY and Friendship.FOLK.has(pc.get("from", "")) and typeof(pc.get("items")) == TYPE_DICTIONARY:
			var got := {}
			for k in pc["items"].keys():
				if ITEMS.has(k):
					got[k] = int(pc["items"][k])
			parcels.append({"from": str(pc["from"]), "items": got})
	talking = false
	map_open = false
	pinned_recipe = str(data.get("pinned_recipe", ""))
	craft_stars.clear()
	var cs = data.get("craft_stars", {})
	if cs is Dictionary:
		for k in cs:
			craft_stars[str(k)] = clampi(int(cs[k]), 0, 3)
	map_seen = MapRules.decode(str(data.get("map_seen", "")))
	map_found = []
	for id in data.get("map_found", []):
		if not MapRules.landmark(str(id)).is_empty() and not map_found.has(str(id)):
			map_found.append(str(id))
	map_pins = []
	for pin in data.get("map_pins", []):
		if typeof(pin) == TYPE_ARRAY and pin.size() == 2 and map_pins.size() < MapRules.MAX_PINS and MapRules.on_map(Vector2(pin[0], pin[1])):
			map_pins.append([float(pin[0]), float(pin[1])])
	best_fling = float(data.get("best_fling", 0.0))
	best_zip = float(data.get("best_zip", 0.0))
	meadow_cut = {}
	var mc: Dictionary = data.get("meadow_cut", {})
	for k in mc.keys():
		meadow_cut[str(k)] = int(mc[k])
	best_swing_leap = float(data.get("swing_best", 0.0))
	car_pos = data.get("car_pos", [8.0, 0.0, 14.0, 1.5708])
	flock = []
	for nm in data.get("flock", []):
		flock.append(str(nm))
	chicks = []
	for c in data.get("chicks", []):
		if typeof(c) == TYPE_DICTIONARY:
			chicks.append(c)
	var world: Dictionary = data.get("world", {})
	saved_world = world
	for node in get_tree().get_nodes_in_group("saveable"):
		if world.has(str(node.name)):
			node.from_dict(world[str(node.name)])
	money_changed.emit(money)
	inventory_changed.emit()
	tool_changed.emit(current_tool)
	day_changed.emit(day)
	built_loaded.emit()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return false
	from_dict(data)
	return true


## "New Game" on the title screen: the autoload outlives the scene reload, so wipe it too.
func new_game(wipe_file: bool = true) -> void:
	if wipe_file:
		delete_save()
	from_dict({})
	inventory = {"turnip_seed": 5}
	selected_recipe = 0
	crime_suspicion = 0.0
	in_closet = false


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		save_game()


# ---------------------------------------------------------------- input map

func setup_input() -> void:
	_key_action("move_forward", [KEY_W, KEY_UP])
	_key_action("move_back", [KEY_S, KEY_DOWN])
	_key_action("move_left", [KEY_A, KEY_LEFT])
	_key_action("move_right", [KEY_D, KEY_RIGHT])
	_key_action("jump", [KEY_SPACE])
	_key_action("sprint", [KEY_SHIFT])
	_key_action("crouch", [KEY_C, KEY_CTRL])
	_key_action("interact", [KEY_E])
	_key_action("tool_1", [KEY_1])
	_key_action("tool_2", [KEY_2])
	_key_action("tool_3", [KEY_3])
	_key_action("tool_4", [KEY_4])
	_key_action("tool_5", [KEY_5])
	_key_action("tool_6", [KEY_6])
	_key_action("tool_7", [KEY_7])
	_key_action("build_cycle", [KEY_F])
	_key_action("build_level", [KEY_T])
	_key_action("craft_next", [KEY_Q])
	_key_action("help", [KEY_H, KEY_F1])
	_key_action("drop_item", [KEY_G])
	_key_action("eat_food", [KEY_Y])
	_key_action("throw_bomb", [KEY_B])
	_key_action("throw_decoy", [KEY_V])
	_key_action("whistle", [KEY_R])
	_key_action("treasure_map", [KEY_M])
	_key_action("world_map", [KEY_N, KEY_TAB])
	_key_action("save", [KEY_F5])
	_key_action("pause", [KEY_ESCAPE])
	setup_gamepad()
	if not InputMap.has_action("interact_click"):
		InputMap.add_action("interact_click")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("interact_click", mb)


## Gamepad bindings (Xbox layout; Godot maps other pads to it). Adds to existing actions.
const PAD_BUTTONS := {
	"jump": [JOY_BUTTON_A], "interact": [JOY_BUTTON_X], "interact_click": [JOY_BUTTON_RIGHT_SHOULDER],
	"sprint": [JOY_BUTTON_LEFT_STICK], "crouch": [JOY_BUTTON_B], "help": [JOY_BUTTON_Y], "pause": [JOY_BUTTON_START],
	"tool_1": [JOY_BUTTON_DPAD_UP], "tool_2": [JOY_BUTTON_DPAD_RIGHT],
	"craft_next": [JOY_BUTTON_BACK], "tool_3": [JOY_BUTTON_DPAD_DOWN], "tool_4": [JOY_BUTTON_DPAD_LEFT], "tool_5": [JOY_BUTTON_LEFT_SHOULDER], "tool_6": [JOY_BUTTON_RIGHT_STICK], "tool_7": [JOY_BUTTON_LEFT_STICK], "build_cycle": [JOY_BUTTON_LEFT_STICK], "drop_item": [JOY_BUTTON_PADDLE1], "whistle": [JOY_BUTTON_PADDLE2], "build_level": [JOY_BUTTON_PADDLE3], "treasure_map": [JOY_BUTTON_PADDLE4], "world_map": [JOY_BUTTON_TOUCHPAD, JOY_BUTTON_MISC1],
}
const PAD_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"throw_bomb": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"throw_decoy": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}


func setup_gamepad() -> void:
	for action in PAD_BUTTONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for b in PAD_BUTTONS[action]:
			if not _has_pad_event(action, InputEventJoypadButton, b):
				var ev := InputEventJoypadButton.new()
				ev.button_index = b
				InputMap.action_add_event(action, ev)
	for action in PAD_AXES:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		var a: Array = PAD_AXES[action]
		if not _has_pad_event(action, InputEventJoypadMotion, a[0]):
			var ev := InputEventJoypadMotion.new()
			ev.axis = a[0]
			ev.axis_value = a[1]
			InputMap.action_add_event(action, ev)


func _has_pad_event(action: String, type, code: int) -> bool:
	for e in InputMap.action_get_events(action):
		if is_instance_of(e, type):
			if type == InputEventJoypadButton and e.button_index == code:
				return true
			if type == InputEventJoypadMotion and e.axis == code:
				return true
	return false


func _key_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
