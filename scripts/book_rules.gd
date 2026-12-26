class_name BookRules
extends RefCounted
## Pure rules behind Gran's Pattern Book (the workbench crafting screen): which chapter a recipe
## sits in, what order the page lists them, how many you can make, what is missing and where to find it.

const CHAPTERS := ["All", "Basics", "Tools", "Build", "Kitchen", "Farm", "Wheels", "Gadgets"]

const BASICS := ["plank", "copper_ingot", "iron_ingot", "polished_gem", "rocket_plate", "compost"]
const TOOLS := ["copper_pickaxe", "copper_axe", "gem_pickaxe", "iron_pickaxe", "scythe", "bonk_bow", "plunger_arrow",
	"longshot_string", "slingshot", "springy_rod", "sunmint_bait", "groundbait", "whisker_wobbler", "bug_net", "velvet_picks",
	"stethoscope", "tow_chain", "repair_kit"]
const KITCHEN := ["rabbit_stew", "butter", "buttered_bread", "loaf", "truffle_omelette", "truffle_souffle", "raw_pie",
	"veggie_pie", "tree_syrup", "honey_flapjack", "cat_treat"]
const FARM := ["scarecrow", "sprinkler", "rain_barrel", "nest_box", "pen_gate", "saddle", "saddle_bags", "goat_whistle",
	"cowbell", "sap_tap", "bait_pile", "squeaky_chicken", "bin_hoops", "woodpile", "worm_fiddle", "bird_table", "show_jump", "garden_torch", "weathervane", "water_cart", "grub_lever"]
const WHEELS := ["bicycle", "bike_basket", "bike_card", "bike_wings", "kicker_ramp", "wheelbarrow", "barrow_boards", "barrow_spring", "goat_cart", "cart_rails", "cart_net", "turbo_engine",
	"offroad_wheels", "rocket_booster", "bull_bar", "drift_tyres", "spring_hitch", "star_lamps", "cart_spring", "cart_scoop", "raft_sail"]

## Where raw things come from, in plain words (the Terraria Guide's job, done by Gran's margin notes).
const SOURCES := {
	"dry_firewood": "leave Firewood on Gran's Woodpile overnight",
	"worm": "a Compost Bin overnight, stomp on wet grass in the rain, or play Gran's Worm Fiddle",
	"wood": "chop trees with the Axe",
	"star_shard": "a fallen star, on a clear night",
	"stone": "break rocks with the Pickaxe",
	"copper_ore": "copper rocks, or Gran's Old Mine",
	"iron_ore": "ride Gran's Deep Line below the mine",
	"gem": "sparkly rocks in the mine",
	"glow_crystal": "geodes in the mine (copper pickaxe)",
	"hay": "cut tall grass with the Hoe",
	"charcoal": "burn a fire in a Fieldstone Hearth",
	"tomato": "grow tomatoes",
	"sunmint": "cut tall grass and watch for green sprigs",
	"minnow": "fish the farm pond; the little ones bite first",
	"rabbit_meat": "bonk a meadow rabbit",
	"rabbit_pelt": "bonk a meadow rabbit",
	"turnip": "grow turnips",
	"carrot": "grow carrots",
	"egg": "tame a hen",
	"cow_milk": "milk Gran's cows (north meadow)",
	"flour": "grind turnips at Gran's Millstone",
	"loaf": "bake one in Gran's Bread Oven",
	"truffle": "befriend Pigsley the pig",
	"golden_truffle": "Pigsley, on a lucky day",
	"firefly": "catch them at night",
	"boar_bristle": "outwit Sir Snortsalot",
	"sporecap": "Glowcap Hollow",
	"glowspore": "Glowcap Hollow, after dark",
	"tree_sap": "hang a Sap Tap on a tree",
	"honeycomb": "shake a beehive out of a tree",
	"plum_quartz": "crack Thunder Eggs",
	"sky_agate": "crack Thunder Eggs",
	"honey_calcite": "crack Thunder Eggs",
}


static func out_id(idx: int) -> String:
	return str((GameState.RECIPES[idx]["out"] as Dictionary).keys()[0])


static func chapter_of(idx: int) -> String:
	var id := str(GameState.RECIPES[idx]["id"])
	if id in BASICS:
		return "Basics"
	if id in TOOLS:
		return "Tools"
	if id in KITCHEN:
		return "Kitchen"
	if id in FARM:
		return "Farm"
	if id in WHEELS:
		return "Wheels"
	if BuildWorld.PIECES.has(out_id(idx)) or PaintRules.is_paint(out_id(idx)):
		return "Build"
	return "Gadgets"


## Index of the recipe that makes `item_id`, or -1.
static func recipe_for(item_id: String) -> int:
	for i in GameState.RECIPES.size():
		if (GameState.RECIPES[i]["out"] as Dictionary).has(item_id):
			return i
	return -1


static func source_hint(item_id: String) -> String:
	if SOURCES.has(item_id):
		return SOURCES[item_id]
	return "make it from this book" if recipe_for(item_id) >= 0 else "keep exploring"


## Pure (tested): the Good Strikes line for a hand-hammered piece ("" for quick, pop-out goods).
static func strike_note(game: GameState, idx: int) -> String:
	if not CraftShow.is_fine(GameState.RECIPES[idx]["out"], 1):
		return ""
	var id := out_id(idx)
	if not game.craft_stars.has(id):
		return "Hammered by hand: tap [E] as each blow lands"
	var n := int(game.craft_stars[id])
	return "Gran's Mark (3/3 good strikes)" if n >= 3 else "Best make: %d/3 good strikes" % n


static func owned(game: GameState, idx: int) -> bool:
	if not bool(GameState.RECIPES[idx].get("once", false)):
		return false
	for id in GameState.RECIPES[idx]["out"]:
		if game.count(id) > 0 or id in game.car_parts:
			return true
	return false


## How many times in a row this can be made with what you carry (and what the chest holds).
static func max_makes(game: GameState, idx: int) -> int:
	if not game.can_craft(idx):
		return 0
	if bool(GameState.RECIPES[idx].get("once", false)):
		return 1
	var n := 999
	for id in GameState.RECIPES[idx]["in"]:
		n = mini(n, game.count_with_stash(id) / int(GameState.RECIPES[idx]["in"][id]))
	return n


## One row per ingredient: {id, name, have, need, ok}.
static func needs(game: GameState, idx: int) -> Array:
	var out: Array = []
	for id in GameState.RECIPES[idx]["in"]:
		var need := int(GameState.RECIPES[idx]["in"][id])
		var have := game.count_with_stash(id)
		out.append({"id": id, "name": str(GameState.ITEMS[id]["name"]), "have": have, "need": need, "ok": have >= need})
	return out


## The page: makeable first, then the rest, then things you already own. Book order inside each band.
static func listing(game: GameState, chapter: String, only_ready: bool) -> Array:
	var ready: Array = []
	var rest: Array = []
	var done: Array = []
	for i in GameState.RECIPES.size():
		if chapter != "All" and chapter_of(i) != chapter:
			continue
		if game.can_craft(i):
			ready.append(i)
		elif only_ready:
			continue
		elif owned(game, i):
			done.append(i)
		else:
			rest.append(i)
	return ready + rest + done


## Short name without the "(...)" tail, for narrow list rows.
static func short_name(idx: int) -> String:
	var n := str(GameState.RECIPES[idx]["name"])
	var cut := n.find(" (")
	return n.substr(0, cut) if cut > 0 else n


## The pinned-recipe card: a title plus one line per ingredient.
static func pin_lines(game: GameState, idx: int) -> PackedStringArray:
	var out: PackedStringArray = [short_name(idx)]
	for row in needs(game, idx):
		out.append("%s %s %d/%d" % ["+" if row["ok"] else "-", row["name"], mini(row["have"], row["need"]), row["need"]])
	if game.can_craft(idx):
		out.append("READY - to the workbench!")
	else:
		for row in needs(game, idx):
			if not row["ok"]:
				out.append("(%s)" % source_hint(row["id"]))
				break
	return out
