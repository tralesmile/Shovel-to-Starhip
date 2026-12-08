class_name Station
extends Interactable
## Simple fixed-function stations: shop counter, sell bin, bed, rocket tease.

enum Kind { SHOP, SELL_BIN, BED, ROCKET, FENCE, CAR_DEALER, WORKBENCH }

@export var kind: int = Kind.SHOP

var bench: WorkbenchModel   ## workbench only: where the making happens
var last_made := -1         ## workbench only: what [Q] repeats

signal car_bought

const SEED_PACK := 5     ## seeds bought per press
const ROCKET_PRICE := 1000000


func _unhandled_input(event: InputEvent) -> void:
	if kind != Kind.WORKBENCH or not event.is_action_pressed("craft_next"):
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var game := get_node_or_null("/root/Game") as GameState
	if pl == null or game == null or pl.global_position.distance_to(global_position) > interact_radius + 0.8:
		return
	if game.map_open or game.talking or game.current_tool == GameState.Tool.BUILD:
		return   # in Builder mode [Q] turns the piece: never spend materials by accident
	if _book() != null:
		quick_make(game)
		return
	var i := game.cycle_recipe(1)
	Sfx.play_on(self, "blip", 1.2)
	game.say("Blueprint: %s." % GameState.RECIPES[i]["name"])


func _book() -> PatternBook:
	return get_tree().get_first_node_in_group("pattern_book") as PatternBook if is_inside_tree() else null


## [Q] at the bench: make the last thing again without opening the book.
func quick_make(game: GameState) -> bool:
	if last_made < 0:
		game.say("Nothing to repeat yet. [E] opens the Pattern Book.")
		return false
	if not make(game, last_made, 1):
		game.say("The workbench wobbles: %s." % game.recipe_missing(last_made))
		return false
	return true


## Make recipe `idx` up to `times` over, with the show at the bench. True if anything was made.
func make(game: GameState, idx: int, times: int) -> bool:
	var made := 0
	for k in times:
		if not game.craft(idx):
			break
		made += 1
	if made == 0:
		return false
	last_made = idx
	if game.pinned_recipe == GameState.RECIPES[idx]["id"]:
		game.pinned_recipe = ""
		game.inventory_changed.emit()
	game.say("Clunk! Made %s%s. It is mostly straight." % [BookRules.short_name(idx), " x%d" % made if made > 1 else ""])
	if bench != null and is_inside_tree():
		var show := CraftShow.new()
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		show.start(game, bench, idx, made, pl.global_position if pl != null else global_position + Vector3.BACK)
		add_child(show)
	return true


func get_prompt(game: GameState) -> String:
	match kind:
		Kind.SHOP:
			var price: int = game.shop_price(game.crop_seed_id(), SEED_PACK)
			return "[E] Buy %d %s seeds ($%d)  - [2] with seeds out switches type" % [SEED_PACK, game.selected_crop, price]
		Kind.SELL_BIN:
			var value := 0
			for id in game.inventory.keys():
				value += int(GameState.ITEMS.get(id, {}).get("sell", 0)) * game.count(id)
			return "[E] Sell everything ($%d)" % value if value > 0 else "Sell bin. Bring turnips or wood."
		Kind.BED:
			return "[E] Sleep until morning"
		Kind.FENCE:
			var offer := game.fence_offer()
			return "[E] Sell stolen goods ($%d)  [%s]" % [offer, game.reputation_title()] if offer > 0 else "Shady Sal: \"Got anything... acquired?\""
		Kind.CAR_DEALER:
			if game.car_owned:
				return "Honest Hank: \"She's parked by the road. Treat her kindly.\""
			return "[E] Buy a used sedan ($%d)  - you have $%d" % [Car.PRICE, game.money]
		Kind.WORKBENCH:
			if _book() != null:
				var again := "   [Q] another %s" % BookRules.short_name(last_made) if last_made >= 0 and game.can_craft(last_made) else ""
				var n := BookRules.listing(game, "All", true).size()
				return "[E] Open Gran's Pattern Book (%d ready)%s" % [n, again]
			var i: int = game.selected_recipe
			if game.owned_once_recipes().has(i):
				i = game.cycle_recipe(1)
			var miss := game.recipe_missing(i)
			var head := "%s: %s" % [GameState.RECIPES[i]["name"], GameState.recipe_text(i)]
			if miss == "":
				return "[E] Craft %s   [Q] next recipe" % head
			return "%s (%s)   [Q] next recipe" % [head, miss]
		Kind.ROCKET:
			return "Rocket: $%s to finish. You have $%d. Keep farming." % [_pretty(ROCKET_PRICE), game.money]
	return ""


func interact(game: GameState) -> void:
	match kind:
		Kind.SHOP:
			if game.buy(game.crop_seed_id(), SEED_PACK):
				FX.burst(self, global_position + Vector3(0, 1.0, 0), Color(0.9, 0.8, 0.45), 8, 0.1, 2.5)
				game.say("Bought %d %s seeds. The shopkeeper winks. Weird." % [SEED_PACK, game.selected_crop])
			else:
				game.say("Not enough money. Try selling turnips first.")
		Kind.SELL_BIN:
			var earned := game.sell_all()
			if earned > 0:
				game.say("Ka-ching! +$%d" % earned)
				FX.burst(self, global_position + Vector3(0, 1.2, 0), Color(1.0, 0.82, 0.2), 20, 0.16, 5.0, -9.0, "sphere", 35.0)
			else:
				game.say("The sell bin echoes. It's empty, like your pockets.")
		Kind.BED:
			game.sleep()
		Kind.FENCE:
			var paid := game.fence_sell_all()
			if paid > 0:
				game.say("Shady Sal: \"%s\" +$%d  (%s)" % [sal_sale_line(game.reputation, paid), paid, game.reputation_title()])
				FX.burst(self, global_position + Vector3(0, 1.2, 0), Color(0.6, 0.9, 0.5), 14, 0.14, 4.0)
			elif game.loot_count() > 0:
				game.say("Shady Sal: \"My coat is full. Come back tomorrow, champ.\"")
			else:
				game.say("Shady Sal: \"Come back when your pockets are interesting.\"")
		Kind.CAR_DEALER:
			if game.car_owned:
				game.say("Honest Hank: \"One car per customer. Company policy. I just made it up.\"")
			elif game.buy_car():
				game.say("Honest Hank: \"Only one previous owner! (A goat.)\"  Your car is parked by the road.")
				FX.burst(self, global_position + Vector3(0, 1.2, 0), Color(1.0, 0.82, 0.2), 20, 0.16, 5.0, -9.0, "sphere", 35.0)
				car_bought.emit()
			else:
				game.say("Honest Hank: \"That's $%d. You have... lint.\"" % Car.PRICE)
		Kind.WORKBENCH:
			if _book() != null:
				_book().open(game, self)
				return
			var i: int = game.selected_recipe
			if game.craft(i):
				game.say("Clunk! Made %s. It is mostly straight." % GameState.RECIPES[i]["name"])
				game.shake.emit(0.2)
				FX.burst(self, global_position + Vector3(0, 1.1, 0), Color(1.0, 0.7, 0.25), 16, 0.07, 4.5, -9.0, "sphere", 45.0)
			else:
				game.say("The workbench wobbles: %s." % game.recipe_missing(i))
		Kind.ROCKET:
			game.say("One day, little rocket. One day.")


## Shady Sal's reaction line to a sale, flavoured by your Outlaw standing (rep <= -3 respect, <= -7 awe).
static func sal_sale_line(reputation: float, idx: int = 0) -> String:
	var pool := ["Never seen it before in my life."]
	if reputation <= -7.0:
		pool = ["Boss! Take the good chair. Also the bonus is real.", "Whole town is whispering your name. Bad for them, great for margins."]
	elif reputation <= -3.0:
		pool = ["A professional! I'm rounding up. Don't tell my accountant.", "You're getting good at this. Slightly alarming."]
	return pool[posmod(idx, pool.size())]


static func _pretty(n: int) -> String:
	var s := str(n)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out
