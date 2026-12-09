class_name FoodBuffs
extends RefCounted
## Eat-for-buff food (Core Keeper style): a cooked meal is worth money AND makes you better at something for a while.
## Pure logic, tested. Active buffs live in GameState.buffs as {kind: seconds_left}; real seconds, saved.

const FOODS := {
	"loaf": {"name": "Crusty Loaf", "kind": "stamina", "secs": 150.0, "line": "Carbs! Sprinting gets a lot less tiring."},
	"golden_loaf": {"name": "Golden Fire Loaf", "kind": "stamina", "secs": 300.0, "line": "Golden! You feel like a very fast, very warm loaf."},
	"veggie_pie": {"name": "Veggie Pie", "kind": "spring", "secs": 240.0, "line": "Your knees have turned into pastry. Bouncy pastry."},
	"golden_pie": {"name": "Golden Fire Pie", "kind": "spring", "secs": 420.0, "line": "Golden pastry! Your knees are now a bouncy castle."},
	"roast_turnip": {"name": "Roast Turnip", "kind": "speed", "secs": 150.0, "line": "Hot turnip! Legs go brrr."},
	"roast_carrot": {"name": "Roast Carrot", "kind": "speed", "secs": 180.0, "line": "You can see in the dark. Also, faster."},
	"roast_tomato": {"name": "Blistered Tomato", "kind": "speed", "secs": 180.0, "line": "Tomato juice runs down your chin. Speedy."},
	"cooked_meat": {"name": "Roast Rabbit", "kind": "stamina", "secs": 200.0, "line": "Protein. The rabbit would be honoured."},
	"roast_venison": {"name": "Roast Venison", "kind": "stamina", "secs": 260.0, "line": "Fancy meat. Your stomach salutes."},
	"truffle_omelette": {"name": "Truffle Omelette", "kind": "nose", "secs": 240.0, "line": "Your nose is now a very small, very keen pig. Things drift towards you."},
	"truffle_souffle": {"name": "Golden Truffle Souffle", "kind": "nose", "secs": 420.0, "line": "Gold on your tongue! Your nose could find a coin in a haystack in a hurricane."},
	"stew_speed_speed": {"name": "Sprinter's Broth", "kind": "speed", "kind2": "speed", "secs": 330.0, "line": "Two flavours, one bowl: speed and speed at once."},
	"stew_speed_stamina": {"name": "Marathon Stew", "kind": "speed", "kind2": "stamina", "secs": 190.0, "line": "Two flavours, one bowl: speed and stamina at once."},
	"stew_speed_spring": {"name": "Kangaroo Chowder", "kind": "speed", "kind2": "spring", "secs": 190.0, "line": "Two flavours, one bowl: speed and spring at once."},
	"stew_speed_nose": {"name": "Bloodhound Broth", "kind": "speed", "kind2": "nose", "secs": 190.0, "line": "Two flavours, one bowl: speed and nose at once."},
	"stew_stamina_stamina": {"name": "Ox Stew", "kind": "stamina", "kind2": "stamina", "secs": 330.0, "line": "Two flavours, one bowl: stamina and stamina at once."},
	"stew_stamina_spring": {"name": "Trampoline Hotpot", "kind": "stamina", "kind2": "spring", "secs": 190.0, "line": "Two flavours, one bowl: stamina and spring at once."},
	"stew_stamina_nose": {"name": "Truffle Hunter's Stew", "kind": "stamina", "kind2": "nose", "secs": 190.0, "line": "Two flavours, one bowl: stamina and nose at once."},
	"stew_spring_spring": {"name": "Boing Bisque", "kind": "spring", "kind2": "spring", "secs": 330.0, "line": "Two flavours, one bowl: spring and spring at once."},
	"stew_spring_nose": {"name": "Hopping Hound Soup", "kind": "spring", "kind2": "nose", "secs": 190.0, "line": "Two flavours, one bowl: spring and nose at once."},
	"stew_nose_nose": {"name": "Pig's Dream Bisque", "kind": "nose", "kind2": "nose", "secs": 330.0, "line": "Two flavours, one bowl: nose and nose at once."},
	"stew_sludge": {"name": "Scorched Sludge", "kind": "", "secs": 0.0, "line": "It tastes like regret and smoke. Gran would have eaten it anyway."},
	"buttermilk": {"name": "Buttermilk", "kind": "speed", "secs": 90.0, "line": "Tangy! You wear a white moustache and walk very quickly."},
	"buttered_bread": {"name": "Hot Buttered Bread", "kind": "stamina", "kind2": "speed", "secs": 260.0, "line": "Butter down to the elbows. Nothing can tire you now."},
	"apple": {"name": "Windfall Apple", "kind": "speed", "secs": 40.0, "line": "Crunch! Only one maggot. Zippy."},
	"honeycomb": {"name": "Honeycomb", "kind": "speed", "secs": 100.0, "line": "Sticky fingers, buzzing legs. Worth the stings."},
	"tree_syrup": {"name": "Gran's Tree Syrup", "kind": "stamina", "secs": 160.0, "line": "You drink syrup from the bottle. Nobody can stop you."},
	"honey_flapjack": {"name": "Honey Flapjacks", "kind": "speed", "kind2": "spring", "secs": 280.0, "line": "Golden and chewy. Your legs have opinions about gravity."},
	"charcoal_loaf": {"name": "Charcoal Brick", "kind": "", "secs": 0.0, "line": "Crunch. That was a mistake. Your teeth hurt."},
}
const MAX_SECS := 600.0
const KINDS := {"stamina": "Second Wind", "speed": "Hot Legs", "spring": "Pastry Knees", "nose": "Truffle Nose", "cosy": "Cosy"}


static func is_food(id: String) -> bool:
	return FOODS.has(id)


static func secs_for(id: String) -> float:
	return float(FOODS[id]["secs"]) if FOODS.has(id) else 0.0


## Sprint drain multiplier while the Second Wind buff is active.
static func stamina_drain_mult(buffs: Dictionary) -> float:
	return 0.45 if buffs.get("stamina", 0.0) > 0.0 else 1.0


static func speed_mult(buffs: Dictionary) -> float:
	return 1.18 if buffs.get("speed", 0.0) > 0.0 else 1.0


static func jump_mult(buffs: Dictionary) -> float:
	return 1.3 if buffs.get("spring", 0.0) > 0.0 else 1.0


## Pick-up magnet reach while Truffle Nose is active: loose goods drift to you from 1.7x as far.
static func magnet_mult(buffs: Dictionary) -> float:
	return 1.7 if buffs.get("nose", 0.0) > 0.0 else 1.0


## Add (or extend) a buff, capped. Returns the new buffs dictionary.
static func add_buff(buffs: Dictionary, kind: String, secs: float) -> Dictionary:
	var out := buffs.duplicate()
	if kind != "":
		out[kind] = minf(MAX_SECS, float(out.get(kind, 0.0)) + secs)
	return out


## Count every buff down; expired ones are removed.
static func tick(buffs: Dictionary, delta: float) -> Dictionary:
	var out := {}
	for k in buffs:
		var left: float = float(buffs[k]) - delta
		if left > 0.0:
			out[k] = left
	return out


## The best food to eat: one that is not already buffed above half, preferring the longest meal.
static func pick_food(inventory: Dictionary, buffs: Dictionary) -> String:
	var best := ""
	var best_score := 0.0
	for id in FOODS:
		if int(inventory.get(id, 0)) <= 0 or FOODS[id]["kind"] == "":
			continue
		var kind: String = FOODS[id]["kind"]
		var score: float = float(FOODS[id]["secs"])
		if float(buffs.get(kind, 0.0)) > MAX_SECS * 0.5:
			continue
		if float(buffs.get(kind, 0.0)) > 0.0:
			score *= 0.5
		if score > best_score:
			best_score = score
			best = id
	return best


static func label(buffs: Dictionary) -> String:
	var parts: Array = []
	for k in KINDS:
		if buffs.get(k, 0.0) > 0.0:
			parts.append("%s %ds" % [KINDS[k], int(ceil(buffs[k]))])
	return "  ".join(parts)
