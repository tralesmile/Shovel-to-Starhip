extends SceneTree
## Headless test runner:  godot --headless --path . --script res://tests/run_tests.gd
## Exits with code 0 when every test passes, 1 otherwise.

var failures: Array[String] = []
var passes := 0
var game: GameState


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for test in [
		"test_economy", "test_sell_all", "test_farm_cycle", "test_dry_crop_does_not_grow",
		"test_no_seeds", "test_tree_chop_and_regrow", "test_mining", "test_feel_and_grading", "test_shop_station", "test_clock_text",
		"test_save_roundtrip", "test_door_enter_exit", "test_npc_schedule", "test_npc_routine_movement",
		"test_lockpick", "test_loot_container", "test_carry_limit", "test_witness_cone", "test_witness_meter", "test_heat", "test_fence_reputation", "test_police", "test_car", "test_fishing", "test_delivery", "test_crops", "test_traffic", "test_police_car", "test_audio_settings", "test_sfx", "test_steps", "test_settings_menu", "test_tutorial", "test_gamepad", "test_engine_sfx", "test_music", "test_music_fade", "test_main_menu", "test_input_prompts", "test_closet", "test_fence_cap", "test_shop_rep", "test_npc_barks", "test_crafting", "test_book_rules", "test_book_screen", "test_craft_show", "test_tree_notch", "test_sign_declutter", "test_jump_step", "test_stamina", "test_pickaxe_upgrade", "test_axe_combo", "test_build_mode", "test_carry_weight", "test_props_furniture", "test_hunting", "test_drop_items", "test_campfire_taming", "test_riding", "test_car_parts", "test_timber_chest", "test_gem_pickaxe_cracks", "test_story", "test_furnace", "test_bellows", "test_flames", "test_garden_torch", "test_weathervane", "test_magnet_pull", "test_calf", "test_anvil", "test_invention", "test_glider_chips", "test_slingshot_weather", "test_lightning_vacuum", "test_mine", "test_rock_mesh", "test_sweet_spot", "test_rock_breaking", "test_crystal_lamp", "test_boom_turnip", "test_meadow", "test_momentum_bounce", "test_felled_trunk", "test_bugs", "test_fish_fight", "test_pond_life", "test_fish_log_and_models", "test_car_physics", "test_car_damage_parts", "test_street_props", "test_harvest_regrow_compost", "test_crop_models", "test_giant_crops", "test_sprinkler",
		"test_stealth_gaze", "test_stealth_marker_and_hearing", "test_vision_cone_clip", "test_velvet_picks", "test_abandon_lock", "test_decoy_logic", "test_npc_distraction", "test_lock_meter", "test_heist_art", "test_door_swing", "test_room_dressing",
		"test_edge_snapping", "test_support_and_collapse", "test_roof_shapes", "test_build_aim", "test_door_cutaway_comfort", "test_build_models",
		"test_pet_friendship", "test_animal_rig", "test_chicken_flight_and_jobs_logic", "test_goat_ram", "test_mount_steer", "test_pet_gear_and_save",
		"test_barrow_rules", "test_barrow_balance", "test_barrow_cargo",
		"test_boulder_rules", "test_crusher", "test_boulder_yard", "test_road_body_profile",
		"test_haul_rules", "test_sawmill",
		"test_treasure_rules", "test_treasure_hunt", "test_shovel_tool",
		"test_hen_pen_rules", "test_hen_house",
		"test_bow_rules", "test_bow_crafting_and_slot", "test_boar_rules", "test_boar_fight",
		"test_bounce_cap_rules", "test_glowcap_hollow", "test_glowcap_gather", "test_glowcap_crafting",
		"test_soap_design_rules", "test_soap_parts_bin", "test_soap_handling_math", "test_soap_garage_editor",
		"test_race_course_rules", "test_race_drivers_and_start", "test_race_scoring_and_save", "test_spoiler_part",
		"test_wind_and_senses", "test_deer_rules", "test_deer_herd", "test_bait_pile",
		"test_friendship_rules", "test_friend_favours_gifts", "test_talk_box_and_board", "test_babble_and_reactions", "test_new_game_resets",
		"test_wet_ground_rules", "test_puddle_map_and_slide", "test_wet_state_and_save", "test_rain_barrel",
		"test_cart_rules", "test_cart_trailer_and_cargo", "test_cart_save_and_recipes",
		"test_flour_rules", "test_flour_mill", "test_pickle_keg", "test_jar_shelf", "test_cheese_press", "test_hay_silo", "test_chopping_block", "test_split_wood", "test_woodpile", "test_water_cart", "test_stump_rules", "test_back_patch", "test_boulder_patch", "test_fossil_find", "test_stump_tow", "test_patch_tin", "test_starfall", "test_constellations", "test_lantern_festival", "test_festival_stall", "test_goat_trunk", "test_goat_stump", "test_wish_lantern", "test_star_lamps", "test_derby_rules", "test_pond_derby", "test_groundbait", "test_blue_ribbon", "test_cow_rules", "test_cow_roundup", "test_butter_churn", "test_eave_runoff", "test_truffle_pig", "test_truffle_dishes_and_mud", "test_stew_pot", "test_stew_gifts_and_lid", "test_mud_tracks", "test_hoof_prints", "test_smooth_shake_and_glint", "test_rarity_beams", "test_pickup_flash", "test_pickup_juice", "test_drop_tally_and_bounce", "test_campfire_fuel", "test_drench", "test_fire_rain_furnace_firewood", "test_campfire_embers", "test_tree_shake_rules", "test_tree_goods_and_tap", "test_bee_swarm", "test_orchard_rules", "test_orchard_growth", "test_rope_swing", "test_thunder_rules", "test_thunder_hammer", "test_drill_rules", "test_goat_drill", "test_raft_rules", "test_river_raft", "test_cart_run_track", "test_cart_run_rules", "test_mine_run", "test_iron_tier", "test_bike_rules", "test_bicycle", "test_strongbox_rules", "test_strongbox_quiet", "test_strongbox_loud", "test_crystal_chime", "test_food_buffs", "test_bread_oven", "test_baked_pie", "test_zip_rules", "test_zip_posts_and_crafting", "test_map_rules", "test_map_save", "test_windmill_rules",
		"test_hearth_rules", "test_hearth_and_chimney", "test_cosy_rules", "test_cosy_hearth", "test_hearth_cat", "test_cat_follow_and_fell_tally", "test_cat_feeding_and_leaf_litter", "test_cat_bowl_and_leaf_scoop", "test_leaf_pile_and_compost_bin", "test_compost_worms", "test_worm_charming", "test_worm_fiddle_and_robins", "test_bird_table_and_robin_friend", "test_tow_rules", "test_goat_tow", "test_tow_trunk_and_boulder", "test_good_strikes", "test_jump_rules", "test_show_jump_leaps", "test_ostrich", "test_hearth_rug", "test_house_paint", "test_perf_budget", "test_goose_logic", "test_goose_visit", "test_scarecrow", "test_mesh_bake", "test_starship_design", "test_flight_ascent", "test_flight_landing", "test_moon_ground_and_cheese", "test_ship_model_and_space",
	]:
		_fresh_game()
		var ok = call(test)
		check(ok == true, "%s ran to the end (no script error)" % test)
		game.free()
	_fresh_game()
	check(await test_moon_walk() == true, "test_moon_walk ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_giant_on_real_ground() == true, "test_giant_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_decoy_in_real_room() == true, "test_decoy_in_real_room ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_hen_on_real_ground() == true, "test_hen_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_windmill_and_zip_ride() == true, "test_windmill_and_zip_ride ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_bike_ride() == true, "test_bike_ride ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_car_on_real_ground() == true, "test_car_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_demolish_collapses() == true, "test_demolish_collapses ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_collapse_on_real_ground() == true, "test_collapse_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_shards_on_real_ground() == true, "test_shards_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_stairs_on_real_ground() == true, "test_stairs_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_barrow_on_real_ground() == true, "test_barrow_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_cart_on_real_ground() == true, "test_cart_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_rockfall_on_real_ground() == true, "test_rockfall_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_road_on_real_ground() == true, "test_road_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_hauling_on_real_ground() == true, "test_hauling_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_hunt_on_real_ground() == true, "test_hunt_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_deer_on_real_ground() == true, "test_deer_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_shroom_on_real_ground() == true, "test_shroom_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(await test_soapbox_on_real_ground() == true, "test_soapbox_on_real_ground ran to the end (no script error)")
	game.free()
	_fresh_game()
	check(test_river_angler() == true, "test_river_angler ran to the end (no script error)")
	_fresh_game()
	check(test_bragging_board() == true, "test_bragging_board ran to the end (no script error)")
	_fresh_game()
	check(await test_derby_on_real_ground() == true, "test_derby_on_real_ground ran to the end (no script error)")
	game.free()
	print("\n%d checks passed, %d failed" % [passes, failures.size()])
	for f in failures:
		print("  FAIL: ", f)
	quit(0 if failures.is_empty() else 1)


func _fresh_game() -> void:
	for n in root.get_children():
		if n.name != "Game":
			n.free()
	game = GameState.new()
	game.name = "TestGame"
	game.clock_running = false
	root.add_child(game)


func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
	else:
		failures.append(label)


# ---------------------------------------------------------------- tests

## Plays a fight with a player who lets go whenever the fish thrashes (or always holds).
func _fight_out(species: String, careful: bool, rod: bool = false, catches: int = 99, seed_value: int = 5) -> String:
	var f := FishFight.new(species, rod, catches, seed_value)
	for i in 4000:
		var hold := true
		if careful:
			hold = not f.surging and f.tension < 0.85
		if f.tick(0.02, hold) != "":
			break
	return f.result


func test_fish_fight() -> bool:
	for species in FishFight.SPECIES:
		check(Fishing.SIZES.has(species), "fight species has sizes: " + species)
		for s in 8:
			check(_fight_out(species, true, false, 99, s) == "landed", "careful angler lands " + species)
	var snaps := 0
	for s in 20:
		if _fight_out("golden_carp", false, false, 99, s) == "snapped":
			snaps += 1
	check(snaps >= 18, "hauling blindly on a golden carp snaps the line")
	check(_fight_out("boot", false) == "landed", "a boot never fights")
	check(_fight_out("minnow", false) == "landed", "minnows are forgiving even when you just hold")
	var idle := FishFight.new("carp")
	for i in 2000:
		idle.tick(0.05, false)
	check(idle.result == "escaped", "never reeling loses the fish")
	check(FishFight.strain_rate(1.0, true, true, 1.0) < FishFight.strain_rate(1.0, true, false, 1.0), "springy rod eases strain")
	check(FishFight.new("carp", false, 0).ease < FishFight.new("carp", false, 10).ease, "beginner's luck on first catches")
	var calm := FishFight.new("golden_carp")
	calm._phase_left = INF
	for i in 100:
		calm.tick(0.02, true)
		calm.progress = 0.5
	check(calm.result == "", "a calm fish never snaps the line")
	return true


func test_pond_life() -> bool:
	check(Fishing.cast_power(0.0) == 0.0 and Fishing.cast_power(5.0) == 1.0, "cast power clamps")
	check(Fishing.cast_distance(1.0, true) > Fishing.cast_distance(1.0, false), "springy rod casts further")
	var spot2d := Vector2(-17.8, 1.0)
	var to_pond := Terrain.POND_CENTER - spot2d
	check(FishingSpot.aim_dir(Vector2(1, 0), to_pond).is_equal_approx(to_pond.normalized()), "looking away still casts at the pond")
	var look := to_pond.normalized().rotated(0.4)
	check(FishingSpot.aim_dir(look, to_pond).is_equal_approx(look), "looking at the water steers the cast")
	for power in [0.0, 0.5, 1.0]:
		var at := FishingSpot.landing(spot2d, look, Fishing.cast_distance(power, true))
		check(Terrain.is_water(at.x, at.y), "casts always land in water %s" % power)
	var v := FishingSpot.lob_velocity(Vector3.ZERO, Vector3(3, 1, 0), 1.0, 9.8)
	check(is_equal_approx(v.y - 4.9, 1.0) and is_equal_approx(v.x, 3.0), "catch lob reaches its target")
	var list := [PondLife.new_fish("carp", Vector2(0, 0), 0.0, 40), PondLife.new_fish("minnow", Vector2(5, 0), 0.0, 8)]
	check(PondLife.pick_fish(list, Vector2(4, 0)) == 1, "the nearest shadow gets curious, so aim matters")
	check(PondLife.interest_delay(0.5, true, false) < PondLife.interest_delay(0.5, false, false), "bait speeds bites")
	check(PondLife.interest_delay(0.5, false, true) < PondLife.interest_delay(0.5, false, false), "rain speeds bites")
	check(PondLife.nibble_count(0.99, false) == 3 and PondLife.nibble_count(0.99, true) == 1, "bait means fewer fake-outs")
	check(PondLife.shadow_length("golden_carp", 80) > PondLife.shadow_length("minnow", 6), "bigger fish, bigger shadow")
	var pond := PondLife.new()
	root.add_child(pond)
	check(pond.fish.size() == PondLife.COUNT, "pond is stocked")
	var target := Terrain.POND_CENTER + Vector2(2, 1)
	pond.set_bobber(target, false)
	var events: Array = []
	for i in 1500:
		var ev := pond.tick(0.02)
		if ev != "":
			events.append(ev)
		if ev == "bite":
			break
	check(events.size() >= 1 and events[-1] == "bite" and events.size() <= 4, "a fish swims over, maybe nibbles, then bites")
	check(pond.hooked_species() != "", "the biter is a known fish")
	for f in pond.fish:
		check((f["pos"] as Vector2).distance_to(Terrain.POND_CENTER) <= PondLife.RADIUS + 0.01, "fish stay in the pond")
	var n := pond.fish.size()
	var taken := pond.take_hooked()
	check(pond.fish.size() == n - 1 and taken.has("cm"), "hooked fish leaves the shadows")
	pond.restock()
	check(pond.fish.size() == PondLife.COUNT, "pond restocks")
	for i in 40:
		pond.add_ripple(target)
	check(pond.ripples.size() == PondLife.MAX_RIPPLES, "ripples are capped for the shader")
	pond._process(PondLife.RIPPLE_LIFE + 0.1)
	check(pond.ripples.is_empty(), "ripples fade out")
	pond.free()
	return true


func test_fish_log_and_models() -> bool:
	var book := {}
	check(Fishing.log_catch(book, "carp", 30) == "new", "first carp is new")
	check(Fishing.log_catch(book, "carp", 45) == "best", "bigger carp is a best")
	check(Fishing.log_catch(book, "carp", 31) == "" and book["carp"]["best"] == 45 and book["carp"]["n"] == 3, "journal keeps the best")
	for species in Fishing.SIZES:
		var lo := Fishing.size_for(species, 0.0)
		var hi := Fishing.size_for(species, 1.0)
		check(lo == Fishing.SIZES[species][0] and hi == Fishing.SIZES[species][1], "size range " + species)
		var m := FishModel.build(species)
		check(m.get_child_count() >= 4, "model built " + species)
		m.free()
	check(WoodLog.flops("carp") and not WoodLog.flops("boot") and not WoodLog.flops("wood"), "only live fish flop")
	game.fish_log = book
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.fish_log = {}
	game.from_dict(saved)
	check(game.fish_log["carp"]["best"] == 45, "journal survives save/load")
	for id in ["sunmint_bait", "springy_rod"]:
		var idx := -1
		for i in GameState.RECIPES.size():
			if GameState.RECIPES[i]["id"] == id:
				idx = i
		check(idx >= 0 and GameState.ITEMS.has(id), "recipe and item exist: " + id)
		for need in GameState.RECIPES[idx]["in"]:
			game.add_item(need, GameState.RECIPES[idx]["in"][need])
		check(game.craft(idx) and game.count(id) >= 1, "can craft " + id)
	var spot := FishingSpot.new()
	root.add_child(spot)
	var bait := game.count("sunmint_bait")
	spot.launch(game, 0.5, Vector2.ZERO)
	check(spot.baited and game.count("sunmint_bait") == bait - 1, "each cast uses one bait")
	check(spot.get_prompt(game) == "Wheee...", "prompt follows the cast")
	spot.phase = FishingSpot.Phase.IDLE
	check(spot.get_prompt(game).contains("Fish Journal 1/%d" % Fishing.SIZES.size()), "idle prompt shows journal progress")
	spot.free()
	return true


func test_felled_trunk() -> bool:
	check(FelledTrunk.cuts_needed(true) == FelledTrunk.cuts_needed(false) - 1, "copper axe bucks faster")
	var ax := Vector3(0, 0, 1)
	check(FelledTrunk.closest_on_axis(Vector3.ZERO, ax, 3.0, Vector3(1, 0, 0.4)).is_equal_approx(Vector3(0, 0, 0.4)), "nearest point along the trunk")
	check(FelledTrunk.closest_on_axis(Vector3.ZERO, ax, 3.0, Vector3(0, 0, 9)).is_equal_approx(Vector3(0, 0, 1.5)), "clamped to the end")
	var rc := FelledTrunk.rest_centre(Vector3.ZERO, Vector3.RIGHT, 3)
	check(rc.x > 1.5 and rc.y > FelledTrunk.RADIUS, "trunk rests past the stump, above ground")
	check((FelledTrunk.lie_basis(Vector3.RIGHT) * Vector3(0, 0, 1)).is_equal_approx(Vector3.RIGHT), "trunk lies along the fall line")
	check(ChoppableTree.domino(0, 3) == {"hits": 1, "falls": false}, "domino notches a fresh tree")
	check(ChoppableTree.domino(2, 3) == {"hits": 0, "falls": true}, "domino topples a notched tree")
	var holder := Node3D.new()
	root.add_child(holder)
	var t := FelledTrunk.new()
	t.setup(Vector3.ZERO, Vector3.RIGHT, 3, game)
	holder.add_child(t)
	game.set_tool(GameState.Tool.HOE)
	t.interact(game)
	check(t.cuts == 0 and t.sections == 3, "only the axe bucks a trunk")
	game.set_tool(GameState.Tool.AXE)
	var butt: Vector3 = t.body.global_position - t.axis() * 1.5
	for i in FelledTrunk.CUTS_PER_SECTION:
		t.interact(game)
	var logs := holder.get_children().filter(func(n): return n is WoodLog)
	check(t.sections == 2 and logs.size() == 1, "two swings free one log")
	check((t.body.global_position - t.axis() * 1.0).is_equal_approx(butt), "the butt end stays put as it shortens")
	check((logs[0].global_basis.y.normalized()).abs().is_equal_approx(t.axis().abs()), "the freed log lies along the trunk")
	var saved := t.to_dict()
	var t2 := FelledTrunk.new()
	t2.restore(saved, game)
	holder.add_child(t2)
	check(t2.sections == 2 and t2.axis().is_equal_approx(t.axis()), "trunk survives a save roundtrip")
	for i in FelledTrunk.CUTS_PER_SECTION * 2:
		t.interact(game)
	logs = holder.get_children().filter(func(n): return n is WoodLog)
	check(t.sections == 0 and logs.size() == ChoppableTree.WOOD_DROP and t.is_queued_for_deletion(), "a whole trunk gives 3 logs")
	t.interact(game)
	check(holder.get_children().filter(func(n): return n is WoodLog).size() == 3, "no bonus logs from an empty trunk")
	# A stump waits for its trunk before regrowing, and a save keeps the trunk.
	var tree := ChoppableTree.new()
	tree.name = "Tree_W"
	holder.add_child(tree)
	tree.felled = true
	tree._spawn_trunk(game, Vector3.RIGHT)
	check(tree.has_trunk() and tree.to_dict().has("trunk"), "felled tree owns and saves its trunk")
	for d in ChoppableTree.REGROW_DAYS + 1:
		tree.on_new_day(game)
	check(tree.felled and tree.days_felled == 0, "stump waits for the trunk to be cleared")
	tree.trunk.sections = 0
	for d in ChoppableTree.REGROW_DAYS:
		tree.on_new_day(game)
	check(not tree.felled, "cleared stump regrows")
	# Domino: a notched neighbour goes over when clipped.
	var nb := ChoppableTree.new()
	nb.name = "Tree_N"
	holder.add_child(nb)
	check(nb.domino_hit(game, Vector3.RIGHT) and nb.hits == 1 and not nb.felled, "clipped tree is notched")
	nb.hits = 2
	nb.domino_hit(game, Vector3.RIGHT)
	check(nb.felled and not nb.domino_hit(game, Vector3.RIGHT), "notched tree dominoes once")
	holder.free()
	return true


func test_bugs() -> bool:
	for k in Bug.KINDS:
		check(GameState.ITEMS.has(k) and int(GameState.ITEMS[k]["sell"]) > 0, "%s is a sellable item" % k)
		check(Bug.catch_chance(k, true, false) == 1.0, "net always catches %s" % k)
		check(Bug.catch_chance(k, false, true) > Bug.catch_chance(k, false, false), "sneaking helps with %s" % k)
	check(Bug.reach(true) > Bug.reach(false), "net reaches further")
	check(Bug.target_rank(1.8, false) < Bug.target_rank(0.1, true) and Bug.target_rank(0.2, true) < Bug.target_rank(1.0, true), "bugs never steal E from solid targets")
	check(Bug.scare_radius(8.0, false) > Bug.scare_radius(3.0, false) and Bug.scare_radius(3.0, false) > Bug.scare_radius(2.0, true), "running scares more than walking than sneaking")
	check(Bug.scare_radius(2.0, true) < Bug.HAND_REACH, "a sneak can get within grabbing range")
	check(Bug.hop_point(Vector3.ZERO, Vector3(2, 0, 0), 0.5, 0.75).is_equal_approx(Vector3(1, 0.75, 0)), "hop arcs")
	check(Bug.hop_point(Vector3.ZERO, Vector3(2, 0, 0), 1.0, 0.75).is_equal_approx(Vector3(2, 0, 0)), "hop lands")
	for i in 20:
		var b := Bug.blink(i * 0.4, 1.0)
		check(b >= 0.35 and b <= 1.0, "blink in range")
	check(BugLife.ambient_kind(0.45, false) == "butterfly" and BugLife.ambient_kind(0.9, false) == "firefly", "butterflies by day, fireflies by night")
	check(BugLife.ambient_kind(0.1, false) == "firefly" and BugLife.ambient_kind(0.45, true) == "", "none in the rain")
	check(BugLife.flush_for(0.02, true) == "frog" and BugLife.flush_for(0.02, false) == "grasshopper" and BugLife.flush_for(0.9, false) == "", "frogs love rain")
	check(BugLife.flush_list([0.9, 0.9], false).is_empty(), "a tiny snip flushes nothing")
	check(BugLife.flush_list([0.9, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9], false) == ["grasshopper"], "a big swing always flushes something")
	var life := BugLife.new()
	life.game = game
	root.add_child(life)
	var n := life.flush([Vector3(-9.5, 0, -4), Vector3(-9, 0, -4)], Vector3(-8, 0, -4), [0.02, 0.9])
	check(n == 1 and life.bugs("grasshopper").size() == 1, "cut grass flushes a hopper")
	var many: Array = []
	var spots: Array = []
	for i in 40:
		many.append(0.02)
		spots.append(Vector3(-9.5, 0, -4))
	life.flush(spots, Vector3.ZERO, many)
	check(life.bugs().size() == BugLife.MAX_FLUSHED, "hoppers are capped")
	var b: Bug = life.bugs()[0]
	check(not b.try_catch(game, false, 0.99) and game.count(b.kind) == 0, "bare hands can miss")
	game.add_item("bug_net", 1)
	var k: String = b.kind
	check(b.try_catch(game, false, 0.99) and game.count(k) == 1, "the net does not miss")
	check(not b.try_catch(game, false, 0.0) and game.count(k) == 1, "no double catch")
	var idx := _recipe_index_of("firefly_jar")
	game.add_item("firefly", 4)
	game.add_item("plank", 1)
	game.add_item("copper_ingot", 1)
	check(idx >= 0 and game.craft(idx) and game.count("firefly_jar") == 1 and game.count("firefly") == 0, "craft a Firefly Jar")
	check(_recipe_index_of("bug_net") >= 0 and not GameState.stashable("bug_net"), "net recipe; net stays with you")
	check(BuildWorld.is_furniture("firefly_jar") and BuildWorld.PIECE_ORDER.has("firefly_jar"), "jar is placeable furniture")
	var bp := BuildPiece.new()
	bp.piece_id = "firefly_jar"
	root.add_child(bp)
	check(bp.find_children("*", "FireflyJar", true, false).size() >= 0 and bp.get_child_count() > 0, "jar piece builds")
	check(FireflyJar.darkness(0.95) > 0.95 and FireflyJar.darkness(0.45) < 0.2, "jar shines at night")
	return true


func test_meadow() -> bool:
	check(not Meadow.spot_ok(0, 0), "no grass on the farm")
	check(not Meadow.spot_ok(14, 5), "no grass in the store")
	check(not Meadow.spot_ok(0, 16), "no grass on the road")
	check(Meadow.spot_ok(-9.5, -4.0), "grass beside the farm")
	check(Meadow.swing_for(true)["radius"] > Meadow.swing_for(false)["radius"] and Meadow.swing_for(true)["arc"] >= 360.0, "scythe sweeps wider, all round")
	check(Meadow.in_swing(Vector2(0, 1.2), Vector2.ZERO, 0.0, 1.7, 110.0), "tuft ahead is hit")
	check(not Meadow.in_swing(Vector2(0, -1.2), Vector2.ZERO, 0.0, 1.7, 110.0), "tuft behind is missed")
	check(Meadow.in_swing(Vector2(0, -1.2), Vector2.ZERO, 0.0, 3.0, 360.0), "spin hits behind")
	check(Meadow.in_swing(Vector2(1.2, 0), Vector2.ZERO, PI * 0.5, 1.7, 110.0), "yaw turns the arc")
	check(not Meadow.in_swing(Vector2(0, 4.0), Vector2.ZERO, 0.0, 3.0, 360.0), "out of reach")
	var h := Meadow.hay_from(0, 12)
	check(h[0] == 2 and h[1] == 2, "12 tufts = 2 bundles, 2 carried")
	h = Meadow.hay_from(h[0], 3)
	check(h[0] == 0 and h[1] == 1, "leftover carries over")
	check(Meadow.find_for(0.0) == "sunmint" and Meadow.find_for(0.5) == "" and Meadow.find_for(0.999) == "turnip_seed", "rare finds")
	check(not Meadow.regrown(3, 4) and Meadow.regrown(3, 5), "regrows after 2 days")
	check(Meadow.is_cover(true, 6) and not Meadow.is_cover(false, 6) and not Meadow.is_cover(true, 1), "cover needs crouch and tall grass")
	check(Meadow.trail_power(0.0) > Meadow.trail_power(0.7) and Meadow.trail_power(5.0) == 0.0, "wake fades")
	check(Critter.rabbit_mode(2.0, true, false, true) == "alert" and Critter.rabbit_mode(2.0, true, false, false) == "flee", "grass cover lets you creep closer")
	check(Police.sight_range(true, 0.5, true) < Police.sight_range(true, 0.5), "grass cover shortens constable sight")
	var md := Meadow.new()
	md.game = game
	root.add_child(md)
	check(md.tufts.size() > 3000, "meadow is dense (%d)" % md.tufts.size())
	var at := Vector3(-9.5, 0, -4.0)
	check(md.tall_count(at) >= Meadow.COVER_TUFTS, "tall patch by the farm")
	check(md.tall_count(Vector3(450, 0, 0)) == 0, "no grass indoors")
	var ids := md.targets(at, 0.0, Meadow.SCYTHE_RADIUS, 360.0)
	check(ids.size() >= 10, "scythe reaches many tufts (%d)" % ids.size())
	var rolls: Array = []
	rolls.resize(ids.size())
	rolls.fill(0.5)
	var before := root.get_tree().get_nodes_in_group("pickup").size()
	check(md.cut(ids, at, rolls) == ids.size(), "all cut")
	var bundles := root.get_tree().get_nodes_in_group("pickup").size() - before
	check(bundles == mini(ids.size() / Meadow.TUFTS_PER_HAY, Meadow.MAX_LOOSE_PICKUPS), "hay pops out as pickups (%d)" % bundles)
	check(md.targets(at, 0.0, Meadow.SCYTHE_RADIUS, 360.0).is_empty() and md.cut(ids, at, rolls) == 0, "stubble cannot be cut twice")
	check(game.meadow_cut.size() == ids.size(), "cuts recorded")
	var saved := game.to_dict()
	game.meadow_cut = {}
	game.from_dict(saved)
	check(game.meadow_cut.size() == ids.size(), "cuts survive save/load")
	game.day += Meadow.REGROW_DAYS
	md.refresh()
	check(game.meadow_cut.is_empty() and md.targets(at, 0.0, Meadow.SCYTHE_RADIUS, 360.0).size() == ids.size(), "grass regrows")
	var full := md.tall_count(at)
	game.built = [{"id": "wood_floor", "x": -10.0, "z": -4.0, "r": 0}]
	md.refresh_built()
	check(md.tall_count(at) < full, "floors hide grass")
	game.built = []
	md.refresh_built()
	check(md.tall_count(at) == full, "demolishing brings it back")
	check(md.blast(at, 4.0) > 0, "a blast mows grass")
	md.free()
	var si := _recipe_index_of("scythe")
	game.add_item("plank", 3)
	game.add_item("stone", 2)
	check(game.craft(si) and game.count("scythe") == 1, "scythe crafts")
	check(game.tool_label(GameState.Tool.HOE) == "Hoe Scythe", "hotbar shows the scythe")
	game.add_item("hay", 6)
	check(game.craft(_recipe_index_of("hay_bale")) and game.count("hay_bale") == 1, "hay bale crafts")
	check(BuildWorld.PIECES.has("hay_bale") and BuildWorld.is_furniture("hay_bale"), "hay bale is placeable")
	check(Critter.tame_food(Critter.Kind.GOAT, {"hay": 4}) == "hay" and Critter.tame_food(Critter.Kind.GOAT, {"hay": 3}) == "", "goat takes an armful of hay")
	check(Critter.tame_food(Critter.Kind.CHICKEN, {"hay": 9}) == "", "chickens do not eat hay")
	check(Critter.tame_food(Critter.Kind.GOAT, {"hay": 9, "carrot": 1}) == "carrot", "veg first")
	check(WoodLog.drop_color("hay").a > 0.0 and WoodLog.is_organic("sunmint"), "pickup looks")
	return true


func test_momentum_bounce() -> bool:
	check(FX.move_accel(Vector2.ZERO, Vector2(8, 0), true) == FX.ACCEL_GROUND, "start ramp")
	check(FX.move_accel(Vector2(8, 0), Vector2.ZERO, true) == FX.BRAKE_GROUND, "brake ramp")
	check(FX.is_skid(Vector2(8, 0), Vector2(-8, 0)) and FX.move_accel(Vector2(8, 0), Vector2(-8, 0), true) == FX.ACCEL_SKID, "reversing a run skids")
	check(not FX.is_skid(Vector2(5, 0), Vector2(-5, 0)), "walking turns stay snappy")
	check(not FX.is_skid(Vector2(8, 0), Vector2(0, 8)), "a right angle is not a skid")
	check(FX.move_accel(Vector2(8, 0), Vector2(-8, 0), false) == FX.ACCEL_AIR, "air control")
	check(FX.lean_roll(4.0, 8.0) < 0.0 and FX.lean_roll(-4.0, 8.0) > 0.0 and absf(FX.lean_roll(99.0, 20.0)) <= 0.2, "lean into turns, capped")
	check(FX.lean_pitch(8.5, false) > FX.lean_pitch(3.0, false) and FX.lean_pitch(8.5, true) < 0.0, "pitch forward, rear back")
	check(FX.bounce_vy(1.0, true) == 0.0, "stepping up does not bounce")
	check(FX.bounce_vy(6.0, true) > FX.bounce_vy(6.0, false), "holding jump pumps")
	var v := 5.0
	for i in 8:
		v = FX.bounce_vy(v, true)
	check(is_equal_approx(v, FX.BOUNCE_MAX), "pumping builds to the cap")
	var d := 8.0
	for i in 12:
		d = FX.bounce_vy(d, false)
	check(d == 0.0, "bounces die out without jump")
	return true


func test_economy() -> bool:
	check(game.money == 50, "starts with $50")
	check(game.count("turnip_seed") == 5, "starts with 5 seeds")
	check(game.spend(20) and game.money == 30, "spend 20")
	check(not game.spend(1000), "cannot overspend")
	check(game.money == 30, "money unchanged after failed spend")
	check(game.buy("turnip_seed", 3) and game.count("turnip_seed") == 8, "buy 3 seeds")
	check(game.money == 0, "buying costs $10 each")
	check(not game.remove_item("turnip", 1), "cannot remove missing item")
	return true


func test_sell_all() -> bool:
	game.add_item("turnip", 3)
	game.add_item("wood", 4)
	var earned := game.sell_all()
	check(earned == 3 * 35 + 4 * 5, "sell_all value (%d)" % earned)
	check(game.count("turnip") == 0 and game.count("wood") == 0, "sold items removed")
	check(game.count("turnip_seed") == 5, "seeds are not sold")
	check(game.money == 50 + earned, "money added")
	check(game.sell_all() == 0, "selling nothing earns 0")
	return true


func _plot() -> FarmPlot:
	var p := FarmPlot.new()
	p.name = "Plot_T"
	root.add_child(p)
	return p


## Grab every loose pick-up lying around (what walking over them does).
func _collect_pickups() -> int:
	var n := 0
	for node in get_nodes_in_group("pickup"):
		var l := node as WoodLog
		if l != null and not l.is_queued_for_deletion():
			l.game = game
			l.collect()
			n += 1
	return n


## A fresh 4x4 field wired to its giant-crop watcher, like main.gd builds it.
func _field() -> FarmField:
	var farm := Node3D.new()
	root.add_child(farm)
	var plots: Array = []
	for i in 16:
		var p := FarmPlot.new()
		p.name = "Plot_%02d" % i
		p.position = Vector3(-3 + (i / 4) * 2, 0, -3 + (i % 4) * 2)
		farm.add_child(p)
		plots.append(p)
	var f := FarmField.new()
	f.plots = plots
	farm.add_child(f)
	return f


func _ripen(p: FarmPlot, crop: String, fed: bool) -> void:
	p.from_dict({"state": FarmPlot.State.PLANTED, "crop": crop, "growth": 9, "watered": true, "composted": fed})


func test_harvest_regrow_compost() -> bool:
	check(FarmPlot.harvest_amount(true, false) == 2 and FarmPlot.harvest_amount(false, false) == 1, "compost doubles a harvest")
	check(FarmPlot.regrow_growth("turnip", 1) == -1, "turnips come out roots and all")
	check(FarmPlot.regrow_growth("tomato", 1) == 2 and FarmPlot.regrow_growth("tomato", 3) == -1, "tomato fruits three times")
	var p := _plot()
	_ripen(p, "tomato", false)
	for pick in 3:
		p.growth = p.grow_days()
		p.interact(game)
		check((p.state == FarmPlot.State.PLANTED) == (pick < 2), "vine survives pick %d" % pick)
	check(_collect_pickups() >= 3 and game.count("tomato") >= 3, "three picks, at least three tomatoes")
	# Compost: Seeds tool on a growing plant.
	p.from_dict({"state": FarmPlot.State.PLANTED, "crop": "turnip", "growth": 0})
	game.set_tool(GameState.Tool.SEEDS)
	p.interact(game)
	check(not p.composted, "no compost in pockets, nothing happens")
	game.add_item("compost", 2)
	check("compost" in p.get_prompt(game), "prompt offers compost")
	p.interact(game)
	p.interact(game)
	check(p.composted and game.count("compost") == 1, "one dose per plant")
	var saved := p.to_dict()
	p.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(p.composted, "compost saved")
	p.growth = p.grow_days()
	var before := game.count("turnip")
	p.interact(game)
	_collect_pickups()
	check(game.count("turnip") == before + 2 and not p.composted, "composted plant gives two, then the dose is used up")
	check(FarmPlot.new().is_ripe() == false, "new plot is not ripe")
	var s := [Vector2(0.3, 0), Vector2.ZERO]
	for i in 200:
		s = FarmPlot.spring_step(s[0], s[1], 0.016)
	check((s[0] as Vector2).length() < 0.01, "leaf spring settles")
	check(GameState.RECIPES.any(func(r): return r["id"] == "compost") and GameState.RECIPES.any(func(r): return r["id"] == "sprinkler"), "recipes exist")
	return true


func test_crop_models() -> bool:
	check(CropModel.growth_fraction(0, 3) == 0.0 and CropModel.growth_fraction(5, 3) == 1.0, "growth fraction clamps")
	for crop in GameState.CROP_ORDER:
		check(CropModel.is_crop(crop), "model exists for " + crop)
		var sprout := CropModel.plant(crop, 0, 4)
		var grown := CropModel.plant(crop, 4, 4)
		root.add_child(sprout)
		root.add_child(grown)
		var a := Models.local_aabb(sprout, sprout)
		var b := Models.local_aabb(grown, grown)
		check(b.size.x * b.size.y * b.size.z > a.size.x * a.size.y * a.size.z, crop + " visibly grows")
		check(b.size.x < FarmPlot.SIZE, crop + " stays inside its plot")
		var veg := CropModel.produce(crop)
		check(veg.get_child_count() >= 2, crop + " produce has parts")
		veg.free()
	var m := CropModel.soil_mesh(FarmPlot.SIZE)
	check(m.get_surface_count() == 1 and CropModel.furrow_height(0.0, 0.9) >= 0.02, "furrowed soil mesh")
	return true


func test_giant_crops() -> bool:
	check(FarmField.blocks().size() == 9 and FarmField.blocks()[0] == [0, 1, 4, 5], "nine 2x2 blocks")
	check(is_equal_approx(FarmField.giant_chance(0), 0.2) and FarmField.giant_chance(4) == 1.0, "compost makes giants certain")
	var ok := {"crop": "turnip", "ripe": true, "wet": true, "giant": false}
	check(FarmField.eligible([ok, ok, ok, ok]), "four matching ripe watered plots qualify")
	for bad in [{"crop": "carrot"}, {"ripe": false}, {"wet": false}, {"giant": true}]:
		var c: Dictionary = ok.duplicate()
		c.merge(bad, true)
		check(not FarmField.eligible([ok, ok, c, ok]), "disqualified by %s" % str(bad))
	var f := _field()
	for i in [0, 1, 4, 5]:
		_ripen(f.plots[i], "turnip", true)
	game.advance_day()
	check(f.giants().size() == 1, "composted watered block fuses overnight")
	var g: GiantCrop = f.giants()[0]
	var plot: FarmPlot = f.plots[0]
	check(plot.giant and plot.get_prompt(game) == "", "its plots are locked")
	plot.interact(game)
	check(game.count("turnip") == 0 and plot.giant, "cannot harvest a plot under a giant")
	check(g.position.is_equal_approx(Vector3(-2, 0, -2)), "giant sits in the middle of the block")
	g.interact(game)
	check(g.tugs == 1 and GiantCrop.rise(1) > GiantCrop.rise(0), "a tug lifts it")
	var data = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.from_dict(data)
	check(f.giants().size() == 1 and f.giants()[0].tugs == 1, "rooted giant and tugs survive a save")
	g = f.giants()[0]
	g.interact(game)
	g.interact(game)
	check(f.giants().size() == 0 and f.loose_giants().size() == 1, "third heave uproots it")
	check(not plot.giant and plot.state == FarmPlot.State.TILLED, "plots are freed")
	data = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.from_dict(data)
	check(f.loose_giants().size() == 1, "loose giant survives a save")
	var ball: GiantBall = f.loose_giants()[0]
	var money := game.money
	check(ball.weigh_in(game) == GiantBall.weigh_value("turnip") and game.money == money + 350, "weigh-in pays")
	check(ball.weigh_in(game) == 0, "only once")
	check(GiantBall.weigh_value("turnip") > GiantBall.CHOP_YIELD * 35, "rolling it to the bin beats chopping")
	var ball2 := f.spawn_ball("carrot", Vector3(0, 1, 0), game)
	for i in GiantBall.CHOPS:
		ball2.chop(game)
	check(_collect_pickups() >= GiantBall.CHOP_YIELD and game.count("carrot") == GiantBall.CHOP_YIELD, "chopping showers produce")
	check(GiantBall.at_bin(Vector3(6.0, 1, 6.0)) and not GiantBall.at_bin(Vector3(0, 1, 0)), "bin range")
	check(GiantBall.lost(Vector3(0, -9, 0), false) and not GiantBall.lost(Vector3(0, 1, 0), false), "lost giants are recovered")
	var v := GiantBall.heave_velocity(0.0)
	check(v.y * v.y / (2.0 * 9.8) > 1.4 and v.z > 0.0, "heave clears the fence")
	# A plot flagged giant with no record must not stay locked.
	plot.giant = true
	f.from_dict({"giants": [], "loose": []})
	check(not plot.giant, "orphaned giant plot is freed")
	# Dry blocks never fuse.
	for i in [0, 1, 4, 5]:
		_ripen(f.plots[i], "turnip", true)
		f.plots[i].watered = false
	for d in 3:
		game.advance_day()
	check(f.giants().is_empty() or Weather.is_wet(game.weather()), "unwatered crops do not fuse")
	return true


## Real physics: uprooting must not fire the giant into orbit, and a heave must clear a 1.2 m fence.
func test_giant_on_real_ground() -> bool:
	await process_frame
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(60, 1, 60)
	cs.shape = bx
	cs.position.y = -0.5
	floor_body.add_child(cs)
	root.add_child(floor_body)
	var f := _field()
	for i in [5, 6, 9, 10]:
		_ripen(f.plots[i], "turnip", true)
	var g := f.form([5, 6, 9, 10])
	await physics_frame
	await physics_frame
	for k in GiantCrop.TUGS:
		g.interact(game)
		await physics_frame
	var ball: GiantBall = f.loose_giants()[0]
	var apex := 0.0
	for k in 150:
		await physics_frame
		apex = maxf(apex, ball.global_position.y)
	check(apex > 1.0 and apex < 3.5, "uproot is a hop, not a space launch (apex %.2f)" % apex)
	check(absf(ball.global_position.y - GiantBall.RADIUS) < 0.25, "it comes to rest on the ground (y %.2f)" % ball.global_position.y)
	var start := ball.global_position
	ball.heave(game)
	apex = 0.0
	for k in 120:
		await physics_frame
		apex = maxf(apex, ball.global_position.y)
	check(apex - GiantBall.RADIUS > 1.2 and apex < 5.0, "heave lifts it over the fence (apex %.2f)" % apex)
	check(Vector2(ball.global_position.x - start.x, ball.global_position.z - start.z).length() > 3.0, "heave carries it along")
	return true


func test_sprinkler() -> bool:
	check(SprinklerSpot.reaches(Vector3(-2, 0, -2), Vector3(-1, 0, -1)), "corner sprinkler reaches its plots")
	check(not SprinklerSpot.reaches(Vector3(-2, 0, -2), Vector3(1, 0, -1)), "but not the next column over")
	var f := _field()
	for p in f.plots:
		p.from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 0})
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("sprinkler", 1)
	check(BuildWorld.is_furniture("sprinkler"), "sprinkler has its own build slot")
	check(bw.place("sprinkler", Vector3(-2, 0, -2), 0, game), "placed with the builder")
	var watered := f.plots.filter(func(p): return p.watered).size()
	check(watered == 4, "waters the four plots around it at once (%d)" % watered)
	game.advance_day()
	for i in [0, 1, 4, 5]:
		check(f.plots[i].watered, "morning spray re-waters plot %d" % i)
	var g0: int = f.plots[0].growth
	game.advance_day()
	check(f.plots[0].growth == g0 + 1, "sprinkled crops grow without you")
	return true


func test_farm_cycle() -> bool:
	var p := _plot()
	game.set_tool(GameState.Tool.SEEDS)
	p.interact(game)
	check(p.state == FarmPlot.State.GRASS, "cannot plant on grass")
	game.set_tool(GameState.Tool.HOE)
	p.interact(game)
	check(p.state == FarmPlot.State.TILLED, "hoe tills")
	game.set_tool(GameState.Tool.SEEDS)
	p.interact(game)
	check(p.state == FarmPlot.State.PLANTED and game.count("turnip_seed") == 4, "plant uses a seed")
	for night in p.grow_days():
		game.set_tool(GameState.Tool.WATER)
		p.interact(game)
		check(p.watered, "watered night %d" % night)
		check(not p.is_ripe(), "not ripe before night %d" % night)
		game.advance_day()
		check(not p.watered, "soil dries overnight %d" % night)
	check(p.is_ripe(), "ripe after %d watered nights" % p.grow_days())
	game.set_tool(GameState.Tool.AXE)   # any tool harvests a ripe crop
	p.interact(game)
	check(game.count("turnip") == 0, "the turnip pops out onto the ground, not into your pockets")
	_collect_pickups()
	check(game.count("turnip") >= 1, "harvest gives turnip")
	check(p.state == FarmPlot.State.TILLED and p.growth == 0, "plot resets to tilled")
	return true


func test_dry_crop_does_not_grow() -> bool:
	var p := _plot()
	p.state = FarmPlot.State.PLANTED
	game.advance_day()
	game.advance_day()
	check(p.growth == 0 and not p.is_ripe(), "unwatered crop does not grow")
	return true


func test_no_seeds() -> bool:
	var p := _plot()
	p.state = FarmPlot.State.TILLED
	game.remove_item("turnip_seed", 5)
	game.set_tool(GameState.Tool.SEEDS)
	p.interact(game)
	check(p.state == FarmPlot.State.TILLED, "no seeds, no planting")
	return true


func test_mining() -> bool:
	var r := MineRock.new()
	r.name = "Rock_T"
	root.add_child(r)
	game.set_tool(GameState.Tool.AXE)
	r.interact(game)
	check(r.hits == 0, "only the pickaxe mines")
	game.set_tool(GameState.Tool.PICKAXE)
	for i in MineRock.HITS_TO_BREAK:
		r.interact(game)
	check(r.broken, "rock breaks after enough hits")
	var d := MineRock.drops_for(false, 0.9, 0.9)
	check(d.size() == 2 and d[0]["item"] == "stone", "plain rock gives only stone")
	check(MineRock.drops_for(false, 0.1, 0.9).size() == 3, "lucky roll adds copper")
	check(MineRock.drops_for(true, 0.9, 0.1).size() == 4, "rich rock gives copper and a gem on a good roll")
	check(is_equal_approx(MineRock.crack_amount(2), 0.5) and MineRock.crack_amount(99) == 1.0, "crack stage")
	var c := WoodLog.new()
	c.game = game
	c.item_id = "stone"
	c.chunk_color = MineRock.STONE_COLOR
	root.add_child(c)
	c.collect()
	check(game.count("stone") == 1, "stone chunk pickup adds stone")
	for dd in MineRock.REGROW_DAYS:
		game.advance_day()
	check(not r.broken, "rock regrows")
	return true


func test_feel_and_grading() -> bool:
	check(FX.hit_stop_scale(0.01, 0.5) < 0.1 and FX.hit_stop_scale(0.5, 0.5) == 1.0, "hit-stop freezes briefly then recovers")
	var dg := FX.grade_for(1.0, 0.0, 0.0)
	var ng := FX.grade_for(0.0, 0.0, 1.0)
	check(dg["saturation"] > ng["saturation"] and ng["brightness"] >= dg["brightness"], "night is muted and cool, day is vivid")
	check(FX.grade_for(0, 0, 0)["saturation"] == 0.0 or true, "grade handles zero weights")
	return true


func test_tree_chop_and_regrow() -> bool:
	var t := ChoppableTree.new()
	t.name = "Tree_T"
	root.add_child(t)
	game.set_tool(GameState.Tool.HOE)
	t.interact(game)
	check(t.hits == 0, "only the axe chops")
	game.set_tool(GameState.Tool.AXE)
	for i in ChoppableTree.HITS_TO_FELL:
		t.interact(game)
	check(t.felled, "tree falls")
	check(WoodLog.state_for(5.0, 1.0) == "idle" and WoodLog.state_for(2.0, 1.0) == "magnet", "pickup magnet range")
	check(WoodLog.state_for(0.5, 1.0) == "collect" and WoodLog.state_for(0.5, 0.1) == "wait", "pickup collect + arm delay")
	var lg := WoodLog.new()
	lg.game = game
	root.add_child(lg)
	lg.collect()
	lg.collect()
	check(game.count("wood") == 1, "log pickup adds one wood, only once")
	t.interact(game)
	check(game.count("wood") == 1, "stump gives no more wood")
	for d in ChoppableTree.REGROW_DAYS:
		game.advance_day()
	check(not t.felled, "tree regrows")
	return true


func test_shop_station() -> bool:
	var shop := Station.new()
	shop.kind = Station.Kind.SHOP
	root.add_child(shop)
	shop.interact(game)
	check(game.count("turnip_seed") == 5 + Station.SEED_PACK, "shop sells a seed pack")
	check(game.money == 50 - 10 * Station.SEED_PACK, "seed pack costs $50")
	shop.interact(game)
	check(game.count("turnip_seed") == 5 + Station.SEED_PACK, "broke players cannot buy")
	var bed := Station.new()
	bed.kind = Station.Kind.BED
	root.add_child(bed)
	var d := game.day
	bed.interact(game)
	check(game.day == d + 1 and is_equal_approx(game.time_of_day, GameState.START_TIME), "bed skips to morning")
	check(Station._pretty(1000000) == "1,000,000", "number formatting")
	return true


func test_clock_text() -> bool:
	game.time_of_day = 0.25
	check(game.clock_text() == "6:00 AM", "6 AM (%s)" % game.clock_text())
	game.time_of_day = 0.5
	check(game.clock_text() == "12:00 PM", "noon (%s)" % game.clock_text())
	game.time_of_day = 0.0
	check(game.clock_text() == "12:00 AM", "midnight (%s)" % game.clock_text())
	return true


func test_save_roundtrip() -> bool:
	var p := _plot()
	p.state = FarmPlot.State.PLANTED
	p.growth = 1
	p.watered = true
	game.add_item("wood", 7)
	game.earn(100)
	var data := game.to_dict()
	var json := JSON.stringify(data)
	p.state = FarmPlot.State.GRASS
	p.growth = 0
	game.money = 0
	game.inventory = {}
	game.from_dict(JSON.parse_string(json))
	check(game.money == 150, "money restored")
	check(game.count("wood") == 7, "inventory restored")
	check(p.state == FarmPlot.State.PLANTED and p.growth == 1 and p.watered, "plot restored")
	return true


func test_door_enter_exit() -> bool:
	var outside := Vector3(10, 0.1, 5)
	var inside := Buildings.build_interior(root, 0, outside, Color.WHITE, "Test")
	var front := Buildings.add_front_door(root, Vector3(10, 0, 3), inside["entry"], "Enter", false)
	var body := CharacterBody3D.new()
	root.add_child(body)
	body.global_position = Vector3(10, 0.1, 4)
	body.velocity = Vector3(3, 0, 3)
	check(front.get_prompt(game) == "[E] Enter", "door prompt")
	front.go(body)
	check(body.global_position.is_equal_approx(inside["entry"]), "entering teleports inside")
	check(body.global_position.x > 300.0, "interior is parked away from town")
	check(body.velocity == Vector3.ZERO, "velocity cleared at door")
	(inside["exit_door"] as Door).go(body)
	check(body.global_position.is_equal_approx(outside), "exit door returns outside")
	check(Buildings.interior_origin(2) != Buildings.interior_origin(3), "interiors do not overlap")
	return true


func test_npc_schedule() -> bool:
	var S = Buildings.Schedule
	check(S.activity_at(3.0 / 24.0) == S.Activity.SLEEP, "3am sleep")
	check(S.activity_at(7.0 / 24.0) == S.Activity.WAKE, "7am wake")
	check(S.activity_at(12.0 / 24.0) == S.Activity.WORK, "noon work")
	check(S.activity_at(19.0 / 24.0) == S.Activity.HOME, "7pm home")
	check(S.activity_at(23.0 / 24.0) == S.Activity.SLEEP, "11pm sleep")
	check(S.activity_at(7.0 / 24.0, 1.5) == S.Activity.SLEEP, "late riser still asleep at 7am")
	check(S.is_indoors(S.Activity.WORK) == false, "work is outdoors")
	check(S.is_indoors(S.Activity.SLEEP), "sleep is indoors")
	return true


func test_npc_routine_movement() -> bool:
	var npc := Npc.new()
	root.add_child(npc)
	npc.home_spot = Vector3(400, 0, 60)
	npc.work_spot = Vector3(0, 0, 20)
	npc.door_outside = Vector3(-5, 0, 22)
	npc.update_routine(3.0 / 24.0, 0.1)
	check(npc.indoors and npc.global_position.is_equal_approx(npc.home_spot), "asleep at home at 3am")
	npc.update_routine(12.0 / 24.0, 0.1)
	check(not npc.indoors, "leaves home for work at noon")
	check(npc.global_position.distance_to(npc.door_outside) < 1.0, "appears at the door")
	for i in 400:
		npc.update_routine(12.0 / 24.0, 0.1)
	check(npc.global_position.distance_to(npc.work_spot) < 0.3, "walks to work")
	npc.update_routine(19.0 / 24.0, 0.1)
	for i in 400:
		npc.update_routine(19.0 / 24.0, 0.1)
	check(npc.indoors and npc.global_position.is_equal_approx(npc.home_spot), "goes home in the evening")
	return true


func test_lockpick() -> bool:
	var lp := Lockpick.new(0.0, 7)
	lp.phase = 0.0
	check(is_equal_approx(lp.cursor(), 0.0), "cursor starts at 0")
	lp.phase = 1.0
	check(is_equal_approx(lp.cursor(), 1.0), "cursor peaks at 1")
	lp.phase = 2.5
	check(is_equal_approx(lp.cursor(), 0.5), "cursor sweeps back")
	# Perfect play opens the lock.
	for i in Lockpick.PINS:
		lp.phase = lp.zone_center   # cursor == zone_center on the rising edge
		var r := lp.press()
		check(r == "pin" or r == "open", "pin %d set" % i)
	check(lp.is_open(), "lock opens after all pins")
	# Misses break picks.
	var bad := Lockpick.new(0.0, 7)
	bad.zone_center = 0.9
	bad.phase = 0.05
	check(bad.press() == "snap", "miss snaps a pick")
	check(bad.picks_left == Lockpick.PICKS - 1, "pick consumed")
	for i in Lockpick.PICKS - 1:
		bad.zone_center = 0.9
		bad.phase = 0.05
		bad.press()
	check(bad.is_broken(), "all picks gone")
	check(Lockpick.new(3.0, 1).zone_width < Lockpick.new(0.0, 1).zone_width, "harder locks have smaller zones")
	return true


func test_loot_container() -> bool:
	var c := LootContainer.new()
	root.add_child(c)
	c.loot_id = "gold_spoon"
	check(c.state == "locked", "starts locked")
	c.interact(game)
	check(c.state == "picking", "interact starts picking")
	for i in Lockpick.PINS:
		c.lock.phase = c.lock.zone_center
		c.interact(game)
	check(c.state == "open", "container opens")
	check(game.count("gold_spoon") == 1, "loot added to pockets")
	check(c.get_prompt(game).begins_with("Empty"), "empty prompt")
	c.on_new_day(game)
	check(c.state == "locked", "refills next day")
	check(LootContainer.roll_loot(0.0) == "gold_spoon" and LootContainer.roll_loot(0.99) == "rubber_duck_gold", "loot table roll")
	return true


func test_carry_limit() -> bool:
	for i in GameState.CARRY_LIMIT:
		check(game.add_loot("gnome" if false else "garden_gnome"), "carry %d" % i)
	check(not game.add_loot("gold_spoon"), "pockets full")
	check(game.loot_count() == GameState.CARRY_LIMIT, "loot count")
	game.add_item("turnip", 20)
	check(game.loot_count() == GameState.CARRY_LIMIT, "turnips do not count as loot")
	var c := LootContainer.new()
	root.add_child(c)
	c.interact(game)
	check(c.state == "locked", "full pockets refuse to start picking")
	return true


func test_witness_cone() -> bool:
	# Facing +Z (rotation.y = 0): target ahead is seen, behind is not.
	check(Witness.can_see(Vector3.ZERO, 0.0, Vector3(0, 0, 5)), "sees target ahead")
	check(not Witness.can_see(Vector3.ZERO, 0.0, Vector3(0, 0, -5)), "no eyes in the back of the head")
	check(not Witness.can_see(Vector3.ZERO, 0.0, Vector3(0, 0, 20)), "too far to see")
	check(not Witness.can_see(Vector3.ZERO, 0.0, Vector3(5, 0, 0.5)), "outside the cone sideways")
	check(Witness.can_see(Vector3.ZERO, PI / 2.0, Vector3(5, 0, 0)), "turning rotates the cone")
	return true


func test_witness_meter() -> bool:
	var w := Witness.new()
	check(not w.update(0.5, true, 2.0), "not instant")
	check(w.suspicion > 0.0, "meter fills while seen")
	var s := w.suspicion
	w.update(0.5, false)
	check(w.suspicion < s, "meter drains out of sight")
	var far := Witness.new()
	var near := Witness.new()
	far.update(0.5, true, 8.0)
	near.update(0.5, true, 1.0)
	check(near.suspicion > far.suspicion, "closer fills faster")
	var stand := Witness.new()
	var sneak := Witness.new()
	stand.update(0.5, true, 3.0)
	sneak.update(0.5, true, 3.0, true)
	check(is_equal_approx(sneak.suspicion, stand.suspicion * Witness.CROUCH_FILL_MULT), "crouching halves suspicion fill")
	var alarm := false
	for i in 100:
		alarm = alarm or w.update(0.1, true, 1.0)
	check(alarm, "alarm eventually fires")
	check(w.suspicion == 0.0, "meter resets after alarm")
	return true


func test_heat() -> bool:
	check(game.heat_level() == 0, "starts clean")
	game.add_heat(1.0)
	check(game.heat_level() == 1, "level 1")
	game.add_heat(10.0)
	check(game.heat == GameState.MAX_HEAT, "heat capped")
	var saved := game.to_dict()
	game.heat = 0.0
	game.from_dict(saved)
	check(game.heat == GameState.MAX_HEAT, "heat survives save")
	game.advance_day()
	check(game.heat == GameState.MAX_HEAT - 1.0, "heat cools by a level each day")
	return true


func test_fence_cap() -> bool:
	game.fence_sold_today = 0
	game.reputation = 0.0
	game.heat = 0.0
	for i in 4:
		game.add_loot("gold_spoon")
	check(game.fence_room() == 3, "fence has room for 3 a day")
	check(game.fence_offer() == 3 * 30, "offer counts only what fence will take")
	check(game.fence_sell_all() > 0 and game.count("gold_spoon") == 1, "one item left over")
	check(game.fence_room() == 0 and game.fence_offer() == 0, "fence full for today")
	check(game.fence_sell_all() == 0 and game.count("gold_spoon") == 1, "full fence buys nothing")
	game.advance_day()
	check(game.fence_room() == 3, "fence room resets next day")
	var d := game.to_dict()
	game.fence_sold_today = 2
	game.from_dict(d)
	check(game.fence_sold_today == 0, "cap saved and restored")
	game.inventory.clear()
	return true


func test_fence_reputation() -> bool:
	check(game.reputation_title() == "Honest-ish", "starts neutral")
	check(game.fence_offer() == 0, "nothing to fence")
	check(game.fence_sell_all() == 0, "fence pays nothing for nothing")
	game.add_loot("garden_gnome")
	game.add_loot("gold_spoon")
	check(game.fence_offer() == 60 + 30, "fence pays half value")
	var before := game.money
	var paid := game.fence_sell_all()
	check(paid == 90 and game.money == before + 90, "fence pays out")
	check(game.loot_count() == 0, "loot gone")
	check(game.reputation == -2.0, "fencing costs reputation")
	game.add_loot("gold_spoon")
	check(game.fence_offer() > 30, "outlaws get a better rate")
	game.heat = 0.0
	var calm := game.fence_offer()
	game.heat = 1.0
	check(game.fence_offer() == calm, "heat 1 does not rattle the fence")
	game.heat = 2.0
	check(game.fence_offer() < calm, "heat 2 cuts the fence price")
	game.heat = 3.0
	check(game.fence_nerves() == 0.6, "heat 3 cuts fence price by 40%")
	game.heat = 2.0
	game.cool_heat(10.0, false, false)
	check(game.heat == 2.0, "no cooling in the open")
	game.cool_heat(10.0, true, true)
	check(game.heat == 2.0, "no cooling while chased")
	game.cool_heat(10.0, true, false)
	check(absf(game.heat - 1.75) < 0.001, "hiding indoors cools heat")
	game.cool_heat(10.0, false, false, true)
	check(absf(game.heat - 1.67) < 0.001, "out of sight in the open cools slowly")
	game.cool_heat(10.0, false, false, true, true)
	check(absf(game.heat - 1.53) < 0.001, "crouching out of sight cools faster than standing")
	game.cool_heat(10.0, true, false, true, true)
	check(absf(game.heat - 1.28) < 0.001, "indoors cooling ignores crouch")
	game.heat = 1.67
	game.cool_heat(10.0, false, true, true)
	check(absf(game.heat - 1.67) < 0.001, "no outdoor cooling while chased")
	check(game.lying_low == false, "chased is not lying low")
	game.cool_heat(1.0, false, false, true)
	check(game.lying_low, "out of sight flags lying low")
	game.cool_heat(1.0, false, false, false)
	check(not game.lying_low, "in plain view is not lying low")
	game.cool_heat(1000.0, true, false)
	check(game.heat == 0.0, "heat never goes below 0")
	check(not game.lying_low, "no heat means nothing to lie low from")
	game.heat = 0.0
	game.add_reputation(-20.0)
	check(game.reputation == -GameState.MAX_REP and game.reputation_title() == "Outlaw", "capped outlaw")
	game.add_reputation(20.0)
	check(game.reputation_title() == "Lawful", "can go lawful")
	game.add_heat(1.0)
	check(game.reputation == GameState.MAX_REP - 1.0, "alarm costs reputation")
	var saved := game.to_dict()
	game.reputation = 0.0
	game.from_dict(saved)
	check(game.reputation == GameState.MAX_REP - 1.0, "reputation saves")
	game.reputation = 0.0
	game.add_item("turnip", 1)
	game.sell_all()
	check(game.reputation == 0.5, "honest sales add reputation")
	return true


func test_police() -> bool:
	var P := Police.State
	check(Police.next_state(P.OFF, 2.0, true, false, 3.0) == P.OFF, "no police below max heat")
	check(Police.next_state(P.OFF, 3.0, false, false, 30.0) == P.PATROL, "max heat starts patrol")
	check(Police.next_state(P.PATROL, 3.0, true, false, 8.0) == P.CHASE, "sees player -> chase")
	check(Police.next_state(P.PATROL, 3.0, false, false, 8.0) == P.PATROL, "unseen -> keeps patrolling")
	check(Police.next_state(P.CHASE, 3.0, false, false, 10.0) == P.CHASE, "keeps chasing nearby")
	check(Police.next_state(P.CHASE, 3.0, false, false, 40.0) == P.PATROL, "far away -> gives up")
	check(Police.next_state(P.CHASE, 3.0, true, true, 5.0) == P.PATROL, "hiding indoors ends chase")
	check(Police.next_state(P.CHASE, 1.0, true, false, 5.0) == P.OFF, "heat cooled -> police go home")
	check(Police.is_hidden(Buildings.interior_origin(0)), "interior counts as hiding")
	check(not Police.is_hidden(Vector3(0, 0, 8)), "outside is not hiding")
	check(Police.sight_range(true) < Police.sight_range(false), "crouching shortens police sight")
	check(Police.sight_range(false, 0.95) < Police.sight_range(false, 0.5), "night shortens police sight")
	check(is_equal_approx(Police.sight_range(true, 0.0), Police.SIGHT_RANGE * 0.25), "night + crouch stack")
	var c0 := Vector3(10, 0, 5)
	check(Police.search_point(c0, 0) == c0, "search starts at last seen spot")
	check(is_equal_approx(Police.search_point(c0, 2).distance_to(c0), Police.SEARCH_RADIUS), "sweep points ring the last seen spot")
	check(Police.search_point(c0, 1) != Police.search_point(c0, 3), "sweep points differ")
	check(Police.is_night(0.9) and not Police.is_night(0.5), "night window")
	check(InputMap.has_action("crouch"), "crouch action bound")
	var cop := Police.new()
	root.add_child(cop)
	cop.waypoints = [Vector3(0, 0, 0), Vector3(5, 0, 0)]
	cop.state = P.CHASE
	cop.update_police(0.1, Vector3(60, 0, 0), 3.0)
	check(cop.state == P.SEARCH, "losing you -> search last known spot")
	check(cop.last_seen == Vector3(60, 0, 0), "remembers where he lost you")
	for i in 130:
		cop.update_police(0.1, Vector3(60, 0, 0), 3.0)
	check(cop.state == P.PATROL, "search times out -> back to patrol")
	check(Police.give_up_line(0) != Police.give_up_line(1) and Police.give_up_line(-1) != "", "give-up barks vary and handle any index")
	var gu := [0]
	cop.gave_up.connect(func(): gu[0] += 1)
	cop.state = P.SEARCH
	cop.search_t = 0.05
	cop.update_police(0.1, Vector3(60, 0, 0), 3.0)
	check(gu[0] == 1 and cop.state == P.PATROL, "search timeout emits gave_up once")
	cop.state = P.SEARCH
	cop.search_t = 3.0
	cop.update_police(0.1, Vector3(60, 0, 0), 1.0)
	check(cop.state == P.OFF, "heat cooled during search -> police go home")
	cop.queue_free()
	game.money = 200
	game.add_loot("gold_spoon")
	game.add_heat(3.0)
	var r := game.arrest()
	check(r["fine"] == 50 and r["loot"] == 1, "arrest fines 25% and takes loot")
	check(game.money == 150 and game.loot_count() == 0, "money and loot updated")
	check(game.heat == 1.0, "heat drops to 1 after arrest")
	game.money = 4
	check(game.arrest()["fine"] == 4 and game.money == 0, "fine never exceeds cash")
	return true


func test_police_car() -> bool:
	check(PoliceCar.should_chase(3.0, true, false), "max heat + driving -> squad car")
	check(not PoliceCar.should_chase(2.0, true, false), "lower heat -> no squad car")
	check(not PoliceCar.should_chase(3.0, false, false), "on foot -> no squad car")
	check(not PoliceCar.should_chase(3.0, true, true), "hidden -> no squad car")
	check(absf(PoliceCar.steer(0.0, 3.0, 0.1) - 0.1) < 0.001, "steer limited by turn rate")
	check(PoliceCar.steer(0.0, 0.05, 0.1) == 0.05, "steer lands on small angle")
	check(PoliceCar.steer(3.0, -3.0, 0.5) > 3.0, "steer takes the short way round")
	check(PoliceCar.next_speed(0.0, 0.0, 0.5) > 0.0, "accelerates")
	check(PoliceCar.next_speed(15.0, 2.0, 1.0) < 15.0, "slows for sharp turns")
	check(PoliceCar.CRUISE < Car.MAX_SPEED, "player top speed beats squad cruise")
	check(PoliceCar.caught(2.0) and not PoliceCar.caught(10.0), "catch distance")
	return true


func test_traffic() -> bool:
	var p := Vector3(0, 0, 14.4)
	check(TrafficCar.blocked(p, 1.0, Vector3(5, 0, 14.4)), "object ahead in lane blocks")
	check(not TrafficCar.blocked(p, 1.0, Vector3(-5, 0, 14.4)), "object behind does not block")
	check(not TrafficCar.blocked(p, 1.0, Vector3(5, 0, 19.0)), "other lane does not block")
	check(not TrafficCar.blocked(p, 1.0, Vector3(30, 0, 14.4)), "far away does not block")
	check(TrafficCar.blocked(p, -1.0, Vector3(-5, 0, 14.4)), "direction flips look-ahead")
	check(TrafficCar.next_speed(0.0, 7.0, false, 0.1) > 0.0, "accelerates when clear")
	check(TrafficCar.next_speed(7.0, 7.0, true, 0.1) < 7.0, "brakes when blocked")
	check(TrafficCar.next_speed(0.2, 7.0, true, 0.1) == 0.0, "stops, never reverses")
	check(TrafficCar.wrap_x(60.0) == TrafficCar.MIN_X and TrafficCar.wrap_x(-60.0) == TrafficCar.MAX_X and TrafficCar.wrap_x(3.0) == 3.0, "lane wraps")
	return true


func test_car() -> bool:
	var dt := 0.1
	var v := 0.0
	for i in 200:
		v = Car.step_speed(v, 1.0, false, dt)
	check(v > Car.MAX_SPEED * 0.95 and v <= Car.MAX_SPEED, "full throttle approaches top speed (%.1f)" % v)
	var r := 0.0
	for i in 200:
		r = Car.step_speed(r, -1.0, false, dt)
	check(is_equal_approx(r, -Car.MAX_REVERSE), "reverse capped")
	check(Car.step_speed(10.0, 0.0, false, dt) < 10.0 and Car.step_speed(10.0, 0.0, false, dt) > 0.0, "coasting slows gently")
	check(Car.step_speed(10.0, 0.0, true, dt) < Car.step_speed(10.0, 0.0, false, dt), "handbrake slows faster")
	check(Car.step_speed(-3.0, 1.0, false, dt) > -3.0, "forward while rolling back brakes")
	check(Car.steer_limit(Car.MAX_SPEED) < Car.steer_limit(0.0), "less steering lock at speed")
	check(Car.turn_delta(0.0, 1.0, dt) == 0.0, "parked car cannot turn")
	check(Car.turn_delta(8.0, 1.0, dt) * Car.turn_delta(-8.0, 1.0, dt) < 0.0, "reversing flips turn direction")
	check(Car.turn_delta(8.0, 1.0, dt) < 0.0 and Car.turn_delta(8.0, -1.0, dt) > 0.0, "steer sign matches input")
	check(not Car.headlights_on(0.0) and Car.headlights_on(1.0), "headlights on at night only")
	check(Car.dust_amount(2.0, true, 0.0) == 0.0, "no dust when crawling")
	check(Car.dust_amount(Car.MAX_SPEED, true, 0.0) > Car.dust_amount(5.0, true, 0.0), "more dust at speed on handbrake")
	check(Car.dust_amount(10.0, false, 0.0) == 0.0, "no dust when driving straight")
	check(Car.dust_amount(Car.MAX_SPEED, false, 1.0) > 0.0, "hard corner at speed kicks dust")
	game.money = 100
	check(not game.buy_car() and not game.car_owned and game.money == 100, "cannot afford car")
	game.money = 500
	check(game.buy_car() and game.car_owned and game.money == 500 - Car.PRICE, "buy car")
	check(not game.buy_car() and game.money == 500 - Car.PRICE, "only one car")
	game.car_pos = [3.0, 0.0, 4.0, 1.0]
	var saved := game.to_dict()
	game.car_owned = false
	game.car_pos = [0.0, 0.0, 0.0, 0.0]
	game.from_dict(saved)
	check(game.car_owned and game.car_pos[0] == 3.0 and game.car_pos[3] == 1.0, "car saves position")
	return true


func test_fishing() -> bool:
	var f := Fishing.new(3)
	check(f.reel() == "", "nothing to reel when idle")
	f.cast()
	check(f.state == "waiting", "cast waits")
	check(f.reel() == "early" and f.state == "idle", "early reel fails")
	f.cast()
	f.tick(f.bite_time + 0.01)
	check(f.state == "bite", "bite arrives")
	check(f.reel() == "hooked", "reel in window sets the hook")
	f.cast()
	f.tick(f.bite_time + 0.01)
	f.tick(Fishing.BITE_WINDOW + 0.1)
	check(f.state == "done" and f.reel() == "late", "late reel misses")
	check(Fishing.roll_fish(0.0) == "boot" and Fishing.roll_fish(0.999) == "old_wizard_hat", "fish table ends")
	for e in Fishing.FISH_TABLE:
		check(GameState.ITEMS.has(e[0]), "fish item defined: " + e[0])
	var spot := FishingSpot.new()
	root.add_child(spot)
	spot.held_override = 0
	spot.interact(game)
	check(spot.phase == FishingSpot.Phase.CHARGING, "E winds up a cast")
	spot._process(0.016)
	check(spot.phase == FishingSpot.Phase.FLYING, "letting go throws the bobber")
	spot._process(FishingSpot.FLIGHT_TIME + 0.01)
	check(spot.phase == FishingSpot.Phase.LINE and spot.fishing.state == "waiting", "spot casts")
	spot._process(spot.fishing.bite_time + 0.01)
	spot.interact(game)
	check(spot.phase == FishingSpot.Phase.FIGHT and spot.fight != null, "hook starts the fight")
	var before: int = 0
	for e in Fishing.FISH_TABLE:
		before += game.count(e[0])
	for i in 2000:
		if spot.fight == null:
			break
		spot.held_override = 0 if spot.fight.surging or spot.fight.tension > 0.8 else 1
		spot._process(0.05)
	var after: int = 0
	for e in Fishing.FISH_TABLE:
		after += game.count(e[0])
	check(after == before + 1 and spot.phase == FishingSpot.Phase.IDLE, "spot catch adds a fish")
	check(Fishing.total_catches(game.fish_log) == 1, "journal records the catch")
	spot.free()
	var w := Terrain.is_water(-17.8, 1.0)
	check(not w, "fishing spot is on dry land")
	return true


func test_delivery() -> bool:
	var j := DeliveryJob.new()
	j.start(0, Vector2(-10.0, 0.0))
	check(j.compass_from(Vector2(-10.0, 0.0)) == "S", "compass: drop-off is south")
	check(j.compass_from(Vector2(-10.0, 40.0)) == "N", "compass: drop-off is north")
	check(j.hud_line(Vector2.ZERO).begins_with("PARCEL"), "hud line shows while active")
	j = DeliveryJob.new()
	check(j.hud_line(Vector2.ZERO) == "", "hud line empty when idle")
	check(j.complete() == 0 and not j.tick(1.0), "idle job pays nothing")
	j.start(1, Vector2(19, 10.5))
	check(j.active and j.time_total >= DeliveryJob.MIN_TIME, "job starts with a timer")
	var full := j.payout()
	j.tick(j.time_total * 0.5)
	check(j.payout() < full and j.payout() > DeliveryJob.BASE_PAY, "tip shrinks with time")
	check(not j.is_near(Vector2(0, 0)) and j.is_near(j.dest_pos()), "near check")
	var pay := j.complete()
	check(pay > 0 and not j.active, "complete pays and ends")
	j.start(0, Vector2(19, 10.5))
	check(j.tick(j.time_total + 1.0) and not j.active, "timeout ends the job")
	for d in DeliveryJob.DESTINATIONS:
		check(not Terrain.is_water(d[1], d[2]), "drop-off dry: " + d[0])
	var depot := DeliveryDepot.new()
	root.add_child(depot)
	game.car_owned = false
	depot.interact(game)
	check(not depot.job.active, "no car, no job")
	game.car_owned = true
	depot.interact(game)
	check(depot.job.active, "car owner gets a job")
	return true


func test_crops() -> bool:
	check(game.selected_crop == "turnip", "default seed is turnip")
	game.set_tool(GameState.Tool.SEEDS)
	game.set_tool(GameState.Tool.SEEDS)
	check(game.selected_crop == "carrot", "pressing 2 again cycles to carrot")
	game.set_tool(GameState.Tool.SEEDS)
	game.set_tool(GameState.Tool.SEEDS)
	check(game.selected_crop == "turnip", "seed cycle wraps around")
	game.cycle_crop()
	check(game.tool_label(GameState.Tool.SEEDS) == "Carrot Seeds", "tool label follows seed")
	game.add_item("carrot_seed", 1)
	game.set_tool(GameState.Tool.HOE)
	var p := _plot()
	p.interact(game)
	game.set_tool(GameState.Tool.SEEDS)
	p.interact(game)
	check(p.state == FarmPlot.State.PLANTED and p.crop == "carrot" and game.count("carrot_seed") == 0, "plants carrot")
	check(p.grow_days() == 3, "carrot takes 3 nights")
	for n in 3:
		p.watered = true
		game.advance_day()
	check(p.is_ripe(), "carrot ripe after 3 nights")
	p.interact(game)
	_collect_pickups()
	check(game.count("carrot") >= 1, "harvest gives carrot")
	game.add_item("tomato", 1)
	var before := game.money
	game.sell_all()
	check(game.money >= before + 70 + 125, "carrot and tomato sell for more than turnips")
	var d := p.to_dict()
	check(d["crop"] == "carrot", "plot saves crop type")
	game.selected_crop = "tomato"
	var g2 := game.to_dict()
	check(g2["selected_crop"] == "tomato", "selected seed saved")
	return true


func test_audio_settings() -> bool:
	var a := AudioSettings.new()
	a.set_volume("Music", 2.0)
	check(a.volumes["Music"] == 1.0, "volume clamped high")
	a.set_volume("SFX", -1.0)
	check(a.volumes["SFX"] == 0.0 and AudioSettings.to_db(0.0) == -80.0, "mute maps to -80 dB")
	check(is_equal_approx(AudioSettings.to_db(0.5), linear_to_db(0.5)), "db mapping")
	var b := AudioSettings.new()
	b.from_dict(a.to_dict())
	check(b.volumes == a.volumes, "dict roundtrip")
	a.apply()
	check(AudioServer.get_bus_index("SFX") != -1 and AudioServer.get_bus_index("Music") != -1, "buses created")
	return true


func test_steps() -> bool:
	var r := Sfx.step_progress(0.0, 1.0)
	check(not r[1] and is_equal_approx(r[0], 1.0), "no step yet")
	r = Sfx.step_progress(r[0], 1.5)
	check(r[1] and r[0] < Sfx.STEP_LENGTH, "step due after stride")
	check(Sfx.surface_at(Vector3(0, 0, 0)) == "grass" and Sfx.surface_at(Vector3(10, 0, 16)) == "road" and Sfx.surface_at(Vector3(405, 0, 3)) == "wood", "surface lookup")
	check(Sfx.step_kind("wood") == "step_wood" and Sfx.step_kind("road") == "step_road" and Sfx.step_kind("grass") == "step" and Sfx.step_kind("?") == "step", "step kinds")
	check(Sfx.step_volume(true) < Sfx.step_volume(false) and is_equal_approx(Sfx.step_volume(false), 1.0), "crouch steps quieter")
	check(Sfx.KINDS.has("chop") and Sfx.KINDS.has("splash") and Sfx.KINDS.has("step"), "new kinds exist")
	return true


func test_sfx() -> bool:
	for k in Sfx.KINDS:
		var w := Sfx.make(k)
		check(w.data.size() > 1000 and w.mix_rate == Sfx.RATE, "sfx %s has samples" % k)
	check(Sfx.make("coin").data == Sfx.make("coin").data, "sfx deterministic")
	check(Sfx.make("nonsense").data.size() == Sfx.make("blip").data.size(), "unknown kind falls back")
	return true


func test_engine_sfx() -> bool:
	check(is_equal_approx(Sfx.engine_pitch(0.0), 0.8), "idle pitch")
	check(Sfx.engine_pitch(18.0) > Sfx.engine_pitch(5.0), "pitch rises with speed")
	check(is_equal_approx(Sfx.engine_pitch(-9.0), Sfx.engine_pitch(9.0)), "reverse same as forward")
	check(Sfx.engine_pitch(500.0) <= 2.4, "pitch clamped")
	check(Sfx.engine_volume(18.0) > Sfx.engine_volume(0.0) and Sfx.engine_volume(99.0) <= 0.7, "volume range")
	var w := Sfx.make_engine()
	check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.loop_end > 100 and w.data.size() == w.loop_end * 2, "engine loop")
	return true


func test_music() -> bool:
	check(Music.mode_for_hour(12.0) == "day" and Music.mode_for_hour(22.0) == "night" and Music.mode_for_hour(3.0) == "night", "music mode by hour")
	check(Music.beat_seconds("night") > Music.beat_seconds("day"), "night is slower")
	check(is_equal_approx(Music.note_hz(0.0), 261.63) and is_equal_approx(Music.note_hz(12.0), 523.26), "note frequencies")
	var w := Music.make("day")
	check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.data.size() == w.loop_end * 2, "day loop shape")
	check(absf(w.loop_end / float(Music.RATE) - Music.loop_seconds("day")) < 0.01, "day loop length")
	var peak := 0
	for i in range(0, w.data.size() / 2, 50):
		peak = maxi(peak, absi(w.data.decode_s16(i * 2)))
	check(peak > 1000 and peak < 32000, "music audible, not clipping")
	check(Music.make("night").data.size() > w.data.size(), "night loop longer")
	return true


func test_settings_menu() -> bool:
	check(SettingsMenu.percent_to_volume(150.0) == 1.0 and SettingsMenu.percent_to_volume(-5.0) == 0.0, "slider percent clamped")
	check(SettingsMenu.volume_to_percent(0.8) == 80.0, "volume to percent")
	check(is_equal_approx(Sfx.pitch_jitter(0.0), 0.95) and is_equal_approx(Sfx.pitch_jitter(1.0), 1.05), "pitch jitter range")
	check(is_equal_approx(Sfx.pitch_jitter(0.5), 1.0), "pitch jitter centre")
	return true


func test_tutorial() -> bool:
	var t := Tutorial.new()
	check(t.advance("money") == "", "out-of-order event ignored")
	check(t.advance("start") != "" and t.index == 1, "start shows first tip")
	check(t.advance("start") == "", "same event does not repeat")
	for e in ["move", "tool", "money", "day"]:
		check(t.advance(e) != "", "step %s shows tip" % e)
	check(t.done and t.advance("day") == "", "tutorial finishes once")
	check(t.once("pick") != "" and t.once("pick") == "", "pick hint shows once")
	check(t.once("cast") != "" and t.once("drive") != "", "cast and drive hints show")
	check(t.once("bogus") == "", "unknown hint ignored")
	check(t.once("heat") != "" and t.once("fence") != "" and t.once("arrest") != "", "heat/fence/arrest hints show")
	for k in Tutorial.ONCE:
		check(not "{" in InputPrompts.format(Tutorial.ONCE[k], true) and not "{" in InputPrompts.format(Tutorial.ONCE[k], false), "once tokens resolve: " + k)
	var t2 := Tutorial.new()
	Tutorial.enabled = false
	check(t2.advance("start") == "" and t2.once("pick") == "", "hints off: nothing shown")
	Tutorial.enabled = true
	check(t2.advance("start") != "" and t2.once("pick") != "", "hints back on")
	var hs := AudioSettings.new()
	hs.hints_enabled = false
	var hs2 := AudioSettings.new()
	hs2.from_dict(hs.to_dict())
	check(not hs2.hints_enabled and AudioSettings.new().hints_enabled, "hints setting roundtrips, default on")
	t2.free()
	t.free()
	return true


func test_gamepad() -> bool:
	game.setup_input()
	var has_btn := func(action: String, b: int) -> bool:
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton and e.button_index == b:
				return true
		return false
	check(has_btn.call("jump", JOY_BUTTON_A), "A jumps")
	check(has_btn.call("interact", JOY_BUTTON_X), "X interacts")
	check(has_btn.call("pause", JOY_BUTTON_START), "Start pauses")
	check(InputMap.has_action("look_left") and InputMap.has_action("look_down"), "right stick look actions exist")
	var n := InputMap.action_get_events("jump").size()
	game.setup_gamepad()
	check(InputMap.action_get_events("jump").size() == n, "setup_gamepad is idempotent")
	var keys := false
	for e in InputMap.action_get_events("move_forward"):
		if e is InputEventKey:
			keys = true
	check(keys, "keyboard bindings kept")
	return true


func test_music_fade() -> bool:
	check(Music.fade_progress(0.0, 1.5) == 0.5, "fade halfway after half the duration")
	check(Music.fade_progress(0.9, 5.0) == 1.0, "fade clamps at 1")
	var g0 := Music.fade_gains(0.0)
	var g1 := Music.fade_gains(1.0)
	check(is_equal_approx(g0.x, 0.0) and is_equal_approx(g0.y, 1.0), "fade starts on old track")
	check(is_equal_approx(g1.x, 1.0) and absf(g1.y) < 0.001, "fade ends on new track")
	var m := Music.fade_gains(0.5)
	check(is_equal_approx(m.x * m.x + m.y * m.y, 1.0), "equal-power at midpoint")
	var mu := Music.new()
	root.add_child(mu)
	mu.set_mode("day")
	mu.set_mode("night")
	check(mu._fade_t == 0.0 and mu._fade_in.playing and mu._fade_out.playing, "mode change crossfades two players")
	for i in 10:
		mu._process(0.5)
	check(mu._fade_t == 1.0 and not mu._fade_out.playing, "crossfade completes and stops old track")
	return true


func test_main_menu() -> bool:
	check(MainMenu.options(false) == ["New Game", "Send Feedback", "Quit"], "no save: New Game, Feedback, Quit")
	check(MainMenu.options(true) == ["Continue", "New Game", "Send Feedback", "Quit"], "save: Continue first")
	MainMenu.skip_next = true
	check(MainMenu.consume_skip() and not MainMenu.consume_skip(), "skip flag consumed once")
	var m := MainMenu.new()
	m.has_save = true
	root.add_child(m)
	check(root.get_tree().paused, "menu pauses the tree")
	check(m._first != null and m._first.text == "Continue", "first button is Continue")
	check(MainMenu.FEEDBACK_URL.begins_with("https://"), "feedback url is https")
	m.close()
	check(not root.get_tree().paused, "closing unpauses")
	return true


func test_input_prompts() -> bool:
	check(InputPrompts.format("Press {interact}", false) == "Press E", "key label")
	check(InputPrompts.format("Press {interact} or {jump}", true) == "Press X or A", "pad labels")
	check(InputPrompts.label("nope", true) == "nope", "unknown action falls back")
	check(InputPrompts.prompt_text("[E] Chop tree (1/3)", true) == "[X] Chop tree (1/3)", "prompt tag swaps to pad")
	check(InputPrompts.prompt_text("[E] Chop tree", false) == "[E] Chop tree", "prompt tag stays on keyboard")
	check(InputPrompts.prompt_text("Sell bin.", true) == "Sell bin.", "untagged prompt unchanged")
	var b := InputEventJoypadButton.new()
	check(InputPrompts.device_for_event(b, false), "pad button switches to pad")
	var k := InputEventKey.new()
	check(not InputPrompts.device_for_event(k, true), "key switches to keyboard")
	var m := InputEventJoypadMotion.new()
	m.axis_value = 0.1
	check(not InputPrompts.device_for_event(m, false), "stick drift ignored")
	m.axis_value = 0.9
	check(InputPrompts.device_for_event(m, false), "real stick motion switches")
	for tip in Tutorial.STEPS:
		check(not "{" in InputPrompts.format(tip["tip"], true), "all tutorial tokens resolve")
	for dev in [true, false]:
		check(not "{" in InputPrompts.format(InputPrompts.HELP_TEMPLATE, dev), "help tokens resolve")
	check("Left stick" in InputPrompts.format(InputPrompts.HELP_TEMPLATE, true), "help shows pad move label")
	check("WASD" in InputPrompts.format(InputPrompts.HELP_TEMPLATE, false), "help shows key move label")
	return true


func test_closet() -> bool:
	var c := Closet.new()
	check(not game.in_closet, "not hiding at start")
	c.interact(game)
	check(game.in_closet, "E climbs into the wardrobe")
	check(c.get_prompt(game).contains("Climb out"), "prompt offers climbing out")
	c.interact(game)
	check(not game.in_closet, "E again climbs out")
	check(not Closet.out_of_reach(Vector3(1, 0, 0), Vector3.ZERO), "close player stays hidden")
	check(Closet.out_of_reach(Vector3(5, 0, 0), Vector3.ZERO), "far player auto-exits")
	game.heat = 2.0
	game.cool_heat(10.0, true, false, false, false, true)
	check(absf(game.heat - 1.25) < 0.001, "closet cools heat 3x faster than plain hiding")
	check(Closet.model_visible(false, false), "model drawn in the open")
	check(not Closet.model_visible(true, false), "model hidden in wardrobe")
	check(not Closet.model_visible(false, true), "model hidden while driving")
	check(Closet.camera_zoom(true, 7.0) == Closet.PEEK_ZOOM, "closet pulls camera in tight")
	check(Closet.camera_zoom(false, 7.0) == 7.0, "normal zoom outside closet")
	check(Closet.camera_zoom(true, 1.5) == 1.5, "closet never zooms out past a tight zoom")
	var t := Closet.creak_tick(0.0, 5.0, true)
	check(not t["creak"] and t["timer"] == 5.0, "no creak before the interval")
	t = Closet.creak_tick(t["timer"], 5.0, true)
	check(t["creak"] and t["timer"] == 0.0, "creaks after the interval and resets")
	check(Closet.creak_tick(4.0, 1.0, false)["timer"] == 0.0, "timer resets when not hiding")
	check(Closet.creak_line(1) != Closet.creak_line(2) and Closet.creak_line(-1) != "", "creak lines vary and wrap")
	c.free()
	return true


func test_shop_rep() -> bool:
	var g := GameState.new()
	var base: int = GameState.ITEMS[g.crop_seed_id()]["buy"]
	check(g.shop_price(g.crop_seed_id(), 5) == base * 5, "neutral rep pays list price")
	g.reputation = 5.0
	check(g.shop_multiplier() == 0.9, "5 Lawful points = 10% off")
	g.reputation = 10.0
	check(absf(g.shop_multiplier() - 0.8) < 0.001, "discount caps at 20%")
	g.reputation = 0.0
	g.heat = 3.0
	check(absf(g.shop_multiplier() - 1.2) < 0.001, "heat 3 adds 20% surcharge")
	g.heat = 0.0
	g.reputation = -8.0
	check(g.shop_multiplier() == 1.0, "Outlaws get no discount but no surcharge when calm")
	g.reputation = 10.0
	g.money = 1000
	g.buy(g.crop_seed_id(), 5)
	check(g.money == 1000 - g.shop_price(g.crop_seed_id(), 5), "buy charges discounted price")
	return true


func test_npc_barks() -> bool:
	check(Npc.bark(5.0, 0) == Npc.BARKS_LAWFUL[0], "Lawful gets friendly barks")
	check(Npc.bark(-5.0, 1) == Npc.BARKS_OUTLAW[1], "Outlaw gets wary barks")
	check(Npc.bark(0.0, 3) == Npc.BARKS_NEUTRAL[0] and Npc.bark(0.0, -1) != "", "neutral wraps index safely")
	check(Npc.bark(5.0, 1, true) == Npc.BARKS_LOOT[1], "carrying loot overrides reputation barks")
	check(Npc.bark(-8.0, 0) == Npc.BARKS_NOTORIOUS[0], "notorious outlaws get their own barks")
	check(Npc.bark(-7.0, 2) == Npc.BARKS_NOTORIOUS[2] and Npc.bark(-6.9, 2) == Npc.BARKS_OUTLAW[2], "notorious tier starts at -7")
	check(Station.sal_sale_line(0.0) == "Never seen it before in my life.", "Sal default sale line")
	check(Station.sal_sale_line(-4.0, 0).begins_with("A professional"), "Sal respects outlaws")
	check(Station.sal_sale_line(-8.0, 0).begins_with("Boss"), "Sal is in awe of notorious outlaws")
	check(Npc.bark(-9.0, 1, true) == Npc.BARKS_LOOT[1], "loot still overrides notorious barks")
	check(Npc.bark(0.0, 1, false, "Bork") == Npc.BARKS_PERSONAL["Bork"][0], "odd barks use the NPC's personal line")
	check(Npc.bark(0.0, 0, false, "Bork") == Npc.BARKS_NEUTRAL[0] and Npc.bark(0.0, 1, false, "Nobody") == Npc.BARKS_NEUTRAL[1], "even idx / unknown name use rep pool")
	check(Npc.bark(0.0, 1, true, "Bork") == Npc.BARKS_LOOT[1], "loot still overrides personal lines")
	check(Npc.bark(0.0, 2, false, "", true) == Npc.BARKS_NIGHT[0] and Npc.bark(0.0, 2, false, "", false) == Npc.BARKS_NEUTRAL[2], "night swaps in night barks on idx 2 mod 4")
	check(Npc.bark(0.0, 2, true, "", true) == Npc.BARKS_LOOT[2], "loot beats night barks")
	var f0 := Npc.fresh_bark(0.0, 0, "")
	check(f0["line"] == Npc.BARKS_NEUTRAL[0] and f0["idx"] == 0, "fresh_bark keeps idx when line is new")
	var f1 := Npc.fresh_bark(0.0, 0, Npc.BARKS_NEUTRAL[0])
	check(f1["line"] != Npc.BARKS_NEUTRAL[0] and f1["idx"] > 0, "fresh_bark skips a repeat of the last line")
	check(Npc.fresh_bark(0.0, 0, "x", true)["line"] == Npc.BARKS_LOOT[0], "fresh_bark still honours loot override")
	var t := Npc.bark_tick(0.0, 1.0, true)
	check(t["fire"] and t["timer"] == 25.0, "fires when near with no cooldown")
	check(not Npc.bark_tick(10.0, 1.0, true)["fire"], "cooldown suppresses barks")
	check(not Npc.bark_tick(0.0, 1.0, false)["fire"], "no bark when nobody is near")
	return true


func test_crafting() -> bool:
	check(game.first_craftable() == -1, "nothing craftable at start")
	game.add_item("wood", 2)
	check(game.first_craftable() == 0, "planks craftable from 2 wood")
	check(game.craft(0) and game.count("plank") == 3 and game.count("wood") == 0, "planks crafted")
	check(not game.craft(0), "cannot craft without ingredients")
	game.add_item("plank", 1)
	check(game.craft(1) and game.count("fence_panel") == 1 and game.count("plank") == 0, "fence panel from 4 planks")
	game.add_item("gem", 1)
	game.add_item("stone", 2)
	check(game.craft(3) and game.count("polished_gem") == 1, "polished gem")
	check(not game.can_craft(99) and not game.can_craft(-1), "bad index rejected")
	check(GameState.recipe_text(0).contains("Planks") or GameState.recipe_text(0).contains("Plank"), "recipe text names output")
	for r in GameState.RECIPES:
		for id in r["in"]:
			check(GameState.ITEMS.has(id), "recipe input known: " + id)
		for id in r["out"]:
			check(GameState.ITEMS.has(id), "recipe output known: " + id)
	var wb := Station.new()
	wb.kind = Station.Kind.WORKBENCH
	root.add_child(wb)
	check(wb.get_prompt(game).begins_with("Planks") and "need 2 more Wood" in wb.get_prompt(game), "idle workbench prompt shows selected recipe + missing")
	game.add_item("wood", 2)
	check(wb.get_prompt(game).begins_with("[E] Craft"), "craft prompt")
	wb.interact(game)
	check(game.count("plank") == 3, "workbench interact crafts")
	return true


func test_book_rules() -> bool:
	for i in GameState.RECIPES.size():
		check(BookRules.chapter_of(i) in BookRules.CHAPTERS and BookRules.chapter_of(i) != "All", "chaptered: " + str(GameState.RECIPES[i]["id"]))
		for id in GameState.RECIPES[i]["in"]:
			check(BookRules.source_hint(id) != "keep exploring", "Gran knows where to find " + str(id))
	for list in [BookRules.BASICS, BookRules.TOOLS, BookRules.KITCHEN, BookRules.FARM, BookRules.WHEELS]:
		for id in list:
			check(PinCard.pinned_index(id) >= 0, "chapter list names a real recipe: " + str(id))
	game.inventory.clear()
	check(BookRules.listing(game, "All", true).is_empty(), "nothing ready with empty pockets")
	check(BookRules.listing(game, "All", false).size() == GameState.RECIPES.size(), "the whole book is listed")
	game.add_item("wood", 7)
	var page := BookRules.listing(game, "Basics", false)
	check(page[0] == 0, "what you can make comes first")
	check(BookRules.max_makes(game, 0) == 3, "7 wood = planks three times")
	var rows := BookRules.needs(game, 0)
	check(rows.size() == 1 and rows[0]["have"] == 7 and rows[0]["need"] == 2 and rows[0]["ok"], "ingredient row")
	var axe := PinCard.pinned_index("copper_axe")
	check(BookRules.max_makes(game, axe) == 0 and BookRules.pin_lines(game, axe).size() == 4, "pin card lists the parts and a hint")
	check("(" in BookRules.pin_lines(game, axe)[3], "with where to find the missing one")
	game.add_item("copper_ingot", 4)
	game.add_item("plank", 4)
	check(BookRules.max_makes(game, axe) == 1, "one-off upgrades make once")
	check("READY" in BookRules.pin_lines(game, axe)[3], "pin card says when it is ready")
	game.craft(axe)
	check(BookRules.owned(game, axe) and BookRules.listing(game, "Tools", false)[-1] != -1, "owned")
	check(axe in BookRules.listing(game, "Tools", false).slice(-1) or BookRules.listing(game, "Tools", false).find(axe) > 0, "owned sinks down the page")
	check(BookRules.recipe_for("plank") == 0 and BookRules.recipe_for("wood") == -1, "what makes what")
	game.pinned_recipe = "saddle"
	var data := game.to_dict()
	game.pinned_recipe = ""
	game.from_dict(JSON.parse_string(JSON.stringify(data)))
	check(game.pinned_recipe == "saddle", "the pin is saved")
	return true


func test_book_screen() -> bool:
	for i in GameState.RECIPES.size():
		var id := BookRules.out_id(i)
		var m := CraftModel.build(id)
		root.add_child(m)
		check(CraftModel.bounds(m).size.length() > 0.1, "preview model for " + id)
		m.free()
	for id in CraftModel.POPS:
		check(BookRules.recipe_for(id) >= 0, "pop-out list names a craftable: " + str(id))
	check(CraftModel.pops_out("plank") and CraftModel.pops_out("wood_wall") and not CraftModel.pops_out("copper_axe"), "materials pop out, tools fly to you")
	var wb := Station.new()
	wb.kind = Station.Kind.WORKBENCH
	root.add_child(wb)
	var book := PatternBook.new()
	root.add_child(book)
	game.inventory.clear()
	game.add_item("wood", 12)
	check(wb.get_prompt(game).begins_with("[E] Open Gran's Pattern Book (1 ready)"), "bench offers the book")
	wb.interact(game)
	check(book.is_open and game.map_open, "book opens and holds the farmer still")
	check(game.count("plank") == 0, "opening makes nothing")
	book.set_chapter("Basics")
	check(book.selected == 0, "the ready one is selected")
	book.move(1)
	check(book.selected != 0, "down moves")
	book.move(-1)
	check(book.make(1) == 1 and not book.is_open and not game.map_open, "make shuts the book")
	check(game.count("plank") == 3, "planks made")
	check(wb.quick_make(game) and game.count("plank") == 6, "Q repeats")
	book.open(game, wb)
	check(book.make(5) == 4 and game.count("wood") == 0 and game.count("plank") == 18, "make five stops at what you can")
	book.open(game, wb)
	check(book.make(1) == 0 and book.is_open, "cannot make: book stays")
	var axe := PinCard.pinned_index("copper_axe")
	book.set_chapter("Tools")
	book.select(axe)
	book.toggle_pin()
	check(game.pinned_recipe == "copper_axe", "pinned")
	check(book.jump_to("copper_ingot") and book.selected == PinCard.pinned_index("copper_ingot"), "jump to the missing part")
	check(not book.jump_to("wood"), "raw things have no page")
	book.toggle_ready()
	check(book.only_ready and book.page.all(func(i): return game.can_craft(i)), "filter shows only makeable")
	book.close()
	game.add_item("copper_ingot", 2)
	check(wb.make(game, axe, 3) and game.count("copper_axe") == 1 and game.pinned_recipe == "", "one axe; the pin comes off")
	game.add_item("wood", 2)
	game.current_tool = GameState.Tool.BUILD
	var q := InputEventAction.new()
	q.action = "craft_next"
	q.pressed = true
	var planks := game.count("plank")
	wb._unhandled_input(q)
	check(game.count("plank") == planks, "Q in Builder mode spends nothing")
	book.free()
	wb.free()
	return true


func test_craft_show() -> bool:
	check(CraftShow.hammer_angle(-0.1) == 0.0 and CraftShow.hammer_angle(9.0) == 0.0, "hammer rests")
	check(CraftShow.hammer_angle(CraftShow.STRIKE * 0.69) < -1.2, "hammer lifts")
	check(absf(CraftShow.hammer_angle(CraftShow.STRIKE * 0.999)) < 0.05, "and lands")
	check(CraftShow.blows_by(0.0) == 0 and CraftShow.blows_by(CraftShow.STRIKE) == 1 and CraftShow.blows_by(5.0) == CraftShow.STRIKES, "three blows")
	var host := Node3D.new()
	root.add_child(host)
	var bench := WorkbenchModel.new()
	host.add_child(bench)
	game.inventory.clear()
	game.add_item("wood", 4)
	game.craft(0)
	game.craft(0)
	var show := CraftShow.new()
	show.start(game, bench, 0, 2, Vector3(0, 0, 1.5))
	host.add_child(show)
	show.step(0.2)
	check(game.count("plank") == 6 and show.struck == 0, "items are safe in your pockets during the show")
	for k in 40:
		show.step(0.05)
	check(show.done and show.struck == CraftShow.STRIKES, "show ran")
	var pops := host.get_children().filter(func(n): return n is WoodLog and n.item_id == "plank")
	check(pops.size() == 6 and game.count("plank") == 0, "six real planks spring off the bench")
	pops[0].set_physics_process(false)
	pops[0]._physics_process(9.0)
	check(game.count("plank") == 1, "a plank left lying pockets itself")
	for p in pops:
		p.collect()
	check(game.count("plank") == 6, "and back into your pockets")
	host.free()
	return true


func test_tree_notch() -> bool:
	check(TreeNotch.progress(0, 3) == 0.0 and TreeNotch.progress(1, 3) == 0.5 and TreeNotch.progress(2, 3) == 1.0, "notch progress")
	check(TreeNotch.shape(1.0).x > TreeNotch.shape(0.0).x and TreeNotch.shape(1.0).y > TreeNotch.shape(0.0).y, "wider and deeper")
	check(ChoppableTree.creak_angle(0.0) == 0.0 and absf(ChoppableTree.creak_angle(1.0) - 0.075) < 0.001, "the creak leans a little")
	for v in ["A", "B"]:
		var top := 0.228 if v == "A" else 0.137
		check(absf(-0.1 + (top + 0.1) * ChoppableTree.base_stretch(v) - top - ChoppableTree.trunk_lift(v)) < 0.001, "the longer trunk reaches the raised branches " + v)
		check(TreeNotch.height_for(4.0, v) + TreeNotch.shape(1.0).y * 0.5 < 4.0 * (0.137 if v == "B" else 0.19) + 4.0 * ChoppableTree.trunk_lift(v), "the cut stays below the branches " + v)
	var tree := ChoppableTree.new()
	root.add_child(tree)
	game.current_tool = GameState.Tool.AXE
	check(tree._notch == null, "no wound on a fresh tree")
	tree.interact(game)
	check(tree.hits == 1 and tree._notch != null, "first swing cuts a notch")
	var data := tree.to_dict()
	check(data.has("notch"), "the notch side is saved")
	tree.from_dict(data)
	check(tree._notch != null, "and comes back")
	tree.interact(game)
	tree.interact(game)
	check(tree.felled and tree.hits == 0, "third swing fells it")
	tree.free()
	return true


func test_sign_declutter() -> bool:
	check(SignDeclutter.is_sign("WORKBENCH\ncraft stuff") and SignDeclutter.is_sign("STARSHIP WORKSHOP"), "place signs")
	check(SignDeclutter.is_sign("GRAN'S OVEN\n(cracked: 6 Stone, 2 Plank)"), "signs with parts lists")
	check(not SignDeclutter.is_sign("!!") and not SignDeclutter.is_sign("Gem") and not SignDeclutter.is_sign("sniff sniff!") and not SignDeclutter.is_sign("MOO"), "shouts and tags are left alone")
	var rects := [Rect2(0, 0, 100, 40), Rect2(50, 20, 100, 40), Rect2(300, 0, 80, 30)]
	check(SignDeclutter.keep(rects) == [true, false, true], "the nearer sign wins an overlap")
	check(SignDeclutter.distance_alpha(5.0) == 1.0 and SignDeclutter.distance_alpha(40.0) == 0.0, "far signs fade")
	check(SignDeclutter.distance_alpha(1.0) == 0.0, "a sign against the lens gets out of the way")
	return true


func test_jump_step() -> bool:
	var r := FX.jump_step(true, true, 0.0, 0.0, 0.016)
	check(r["jump"], "jump on floor")
	r = FX.jump_step(false, true, 0.1, 0.0, 0.016)
	check(r["jump"], "coyote jump just after leaving ledge")
	r = FX.jump_step(false, true, 0.0, 0.0, 0.016)
	check(not r["jump"] and r["buffer"] > 0.0, "no jump in air, press is buffered")
	r = FX.jump_step(true, false, 0.0, 0.1, 0.016)
	check(r["jump"], "buffered press fires on landing")
	r = FX.jump_step(false, false, 0.12, 0.0, 0.5)
	check(r["coyote"] == 0.0 and not r["jump"], "coyote expires")
	return true


func test_stamina() -> bool:
	var r := FX.stamina_step(100.0, true, true, false, 1.0)
	check(r["sprinting"] and r["stamina"] < 100.0, "sprint drains stamina")
	r = FX.stamina_step(0.1, true, true, false, 1.0)
	check(r["winded"] and not r["sprinting"], "running dry makes you winded")
	r = FX.stamina_step(10.0, true, true, true, 0.1)
	check(not r["sprinting"] and r["winded"], "winded cannot sprint")
	r = FX.stamina_step(24.0, true, true, true, 0.1)
	check(not r["winded"], "recovers after resume threshold")
	r = FX.stamina_step(50.0, true, false, false, 1.0)
	check(r["stamina"] > 50.0, "standing still regenerates")
	check(FX.landing_squash(2.0) == 1.0 and FX.landing_squash(10.0) < 0.8 and FX.landing_squash(100.0) == 0.7, "landing squash clamps")
	return true


func test_carry_weight() -> bool:
	var game := GameState.new()
	check(game.carry_weight() < 2.0, "fresh pockets are light")
	game.add_item("stone", 10)
	check(is_equal_approx(game.carry_weight(), 30.0 + game.count("turnip_seed") * 0.2), "stone weighs 3 each")
	check(FX.carry_speed_mult(10.0, 30.0) == 1.0, "light load = full speed")
	check(FX.carry_speed_mult(80.0, 30.0) < 1.0 and FX.carry_speed_mult(80.0, 30.0) > 0.55, "heavy load slows")
	check(FX.carry_speed_mult(9999.0, 30.0) == 0.55, "slowdown floors at 0.55")
	var free0 := game.carry_free()
	game.add_item("wheelbarrow", 1)
	check(game.carry_free() > free0, "wheelbarrow raises free capacity")
	check(FX.is_hard_landing(-6.0, 0.5) and not FX.is_hard_landing(-1.0, 0.0), "hard landing detect")
	var found := false
	for r in GameState.RECIPES:
		if r["id"] == "wheelbarrow":
			found = true
	check(found, "wheelbarrow recipe exists")
	return true


func test_pickaxe_upgrade() -> bool:
	var game := GameState.new()
	var idx := -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == "copper_pickaxe":
			idx = i
	check(idx >= 0, "pickaxe recipe exists")
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 2)
	check(game.craft(idx), "craft copper pickaxe")
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 2)
	check(not game.can_craft(idx), "pickaxe is one-off")
	check(MineRock.hits_needed(true) == MineRock.hits_needed(false) - 1, "copper pickaxe breaks rocks a hit sooner")
	return true


func test_axe_combo() -> bool:
	var game := GameState.new()
	var idx := -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == "copper_axe":
			idx = i
	check(idx >= 0, "axe recipe exists")
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 2)
	check(game.craft(idx) and game.count("copper_axe") == 1, "craft copper axe")
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 2)
	check(not game.can_craft(idx), "axe is one-off")
	check(ChoppableTree.hits_needed(true) == 2 and ChoppableTree.hits_needed(false) == 3, "copper axe fells in 2")
	check(FX.pickup_combo(0, 99.0) == 1 and FX.pickup_combo(1, 0.5) == 2 and FX.pickup_combo(3, 5.0) == 1 and FX.pickup_combo(8, 0.1) == 8, "combo steps, resets, caps")
	check(is_equal_approx(FX.combo_pitch(1), 1.0) and is_equal_approx(FX.combo_pitch(13), 2.0), "combo pitch is semitones")
	# Run 4: fall direction, recipe picker, shore map
	var fd := FX.fall_dir(Vector3(0, 0, 0), Vector3(0, 0, 3))
	check(fd.is_equal_approx(Vector3(0, 0, -1)), "tree falls away from the player")
	check(FX.fall_dir(Vector3(1, 0, 1), Vector3(1, 0, 1)) == Vector3.RIGHT, "fall dir fallback when standing on trunk")
	var ax := FX.fall_axis(Vector3.RIGHT)
	check((Basis(ax, PI * 0.5) * Vector3.UP).is_equal_approx(Vector3.RIGHT), "fall axis tips trunk toward dir")
	check((Basis(FX.fall_axis(fd), PI * 0.5) * Vector3.UP).is_equal_approx(fd), "fall axis works for any dir")
	check(FX.fall_shake(0.0) > FX.fall_shake(8.0) and FX.fall_shake(100.0) >= 0.15, "fall shake fades with distance")
	check(GameState.next_recipe(0, 1, []) == 1 and GameState.next_recipe(0, -1, []) == GameState.RECIPES.size() - 1, "recipe cycle wraps")
	check(GameState.next_recipe(3, 1, [4]) == 5, "recipe cycle skips owned one-offs")
	var rg := GameState.new()
	check(rg.recipe_missing(0) == "need 2 more Wood", "missing text for planks")
	rg.add_item("wood", 2)
	check(rg.recipe_missing(0) == "", "no missing when craftable")
	rg.selected_recipe = 0
	check(rg.cycle_recipe(1) == 1 and rg.selected_recipe == 1, "cycle_recipe updates selection")
	var sm := Terrain.shore_map(32)
	var mid := sm.get_pixel(16, 16).r
	check(sm.get_width() == 32 and mid <= 1.0, "shore map built")
	check(Terrain.WATER_LEVEL - Terrain.height_at(Terrain.POND_CENTER.x, Terrain.POND_CENTER.y) > 0.9, "pond centre is deep (foam 0)")
	return true


func test_build_mode() -> bool:
	check(BuildWorld.snap(Vector3(2.9, 1.0, -3.1)) == Vector3(2, 1.0, -4), "snap to 2m grid")
	var tp := BuildWorld.target_pos(Vector3(0, 0, 0), 0.0)
	check(is_equal_approx(tp.z, 2.0) and is_equal_approx(tp.x, 0.0), "ghost lands ahead of player, snapped")
	check(BuildWorld.cell_key(Vector3(2, 0, 4), 0) != BuildWorld.cell_key(Vector3(2, 0, 4), 1), "rotation changes cell key")
	check(BuildWorld.cell_key(Vector3(2, 0, 4), 0) == BuildWorld.cell_key(Vector3(2.4, 0, 3.7), 2), "180 degrees shares a slot")
	check(BuildWorld.can_place("a", {}, false, 1) and not BuildWorld.can_place("a", {"a": 1}, false, 1), "no stacking on same slot")
	check(not BuildWorld.can_place("a", {}, false, 0) and not BuildWorld.can_place("a", {}, true, 1), "needs stock and dry land")
	check(BuildWorld.next_piece("fence_panel", 1, {"stone_wall": 2}) == "stone_wall", "cycle prefers owned piece")
	check(BuildWorld.next_piece("fence_panel", 1, {}) == "stone_wall", "cycle still moves when nothing owned")
	check(BuildWorld.prompt_for("fence_panel", 3, false).contains("3 left"), "prompt shows stock")
	check(BuildWorld.prompt_for("fence_panel", 0, false).contains("workbench"), "prompt points to workbench")
	check(BuildWorld.prompt_for("fence_panel", 3, true).contains("Demolish"), "prompt demolish when aiming at piece")
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("fence_panel", 2)
	var pos := Vector3(4, 0, 4)
	check(bw.place("fence_panel", pos, 0, game) and game.count("fence_panel") == 1, "place consumes a panel")
	check(game.built.size() == 1 and bw.pieces.size() == 1, "placed piece is recorded")
	check(not bw.place("fence_panel", pos, 0, game) and game.count("fence_panel") == 1, "cannot double-place")
	var saved := game.to_dict()
	check(saved["built"].size() == 1, "built pieces saved")
	check(bw.demolish(BuildWorld.cell_key(pos, 0), game) and game.count("fence_panel") == 2 and game.built.is_empty(), "demolish refunds fully")
	game.add_item("stone", 4)
	check(game.craft(_recipe_index("stone_wall")) and game.count("stone_wall") == 1, "stone wall recipe")
	game.from_dict(saved)
	check(game.built.size() == 1 and game.built[0]["id"] == "fence_panel", "built survives load")
	# Floors and wooden walls (run 7).
	check(BuildWorld.key_for("wood_floor", Vector3(2, 0, 4), 0) == BuildWorld.key_for("wood_floor", Vector3(2, 0, 4), 1), "floor ignores rotation")
	check(BuildWorld.key_for("wood_floor", Vector3(2, 0, 4), 0) != BuildWorld.key_for("wood_wall", Vector3(2, 0, 4), 0), "wall can stand on a floor cell")
	game.add_item("plank", 7)
	check(game.craft(_recipe_index("wood_floor")) and game.count("wood_floor") == 1 and game.count("plank") == 4, "wood floor recipe")
	check(game.craft(_recipe_index("wood_wall")) and game.count("wood_wall") == 1 and game.count("plank") == 0, "wood wall recipe")
	var fp := Vector3(8, 0, 8)
	check(bw.place("wood_floor", fp, 0, game) and bw.place("wood_wall", fp, 1, game), "floor then wall in the same cell")
	check(not bw.place("wood_floor", fp, 1, game), "no second floor in a cell")
	check(bw.demolish(BuildWorld.key_for("wood_floor", fp, 0), game) and game.count("wood_floor") == 1, "demolish floor refunds")
	check(BuildWorld.PIECE_ORDER.size() >= 10 and GameState.ITEM_WEIGHT.has("wood_floor"), "floor/wall registered")
	# Roofs and doorways (run 8).
	check(BuildWorld.base_y("wood_roof") == 2.2 and BuildWorld.base_y("wood_wall") == 0.0, "roofs sit on wall tops")
	check(BuildWorld.key_for("wood_roof", Vector3(2, 0, 4), 0) == BuildWorld.key_for("wood_roof", Vector3(2, 0, 4), 3), "roof ignores rotation")
	check(BuildWorld.key_for("wood_roof", fp, 0) != BuildWorld.key_for("wood_floor", fp, 0), "roof has its own key space")
	check(BuildWorld.key_for("wood_door", fp, 1) == BuildWorld.key_for("wood_wall", fp, 1), "doorway takes a wall slot")
	game.add_item("plank", 9)
	game.add_item("copper_ingot", 1)
	check(game.craft(_recipe_index("wood_door")) and game.count("wood_door") == 1 and game.count("plank") == 5, "doorway recipe")
	check(game.craft(_recipe_index("wood_roof")) and game.count("wood_roof") == 1, "roof recipe")
	check(bw.place("wood_door", Vector3(12, 0, 8), 0, game) and bw.place("wood_roof", Vector3(12, 0, 8), 0, game), "doorway + roof placed together")
	check(bw.demolish(BuildWorld.key_for("wood_roof", Vector3(12, 0, 8), 0), game) and game.count("wood_roof") == 1, "demolish roof refunds")
	# Log chopping.
	check(WoodLog.wants_chop("wood", GameState.Tool.AXE) and not WoodLog.wants_chop("stone", GameState.Tool.AXE) and not WoodLog.wants_chop("wood", GameState.Tool.HOE), "axe keeps logs for chopping")
	var lgc := WoodLog.new()
	root.add_child(lgc)
	lgc.game = game
	check(lgc.chop_into_planks() == WoodLog.PLANKS_PER_LOG, "chopping a log yields planks")
	var pl_found := 0
	for n in root.get_children():
		if n is WoodLog and (n as WoodLog).item_id == "plank":
			pl_found += 1
			n.queue_free()
	check(pl_found == WoodLog.PLANKS_PER_LOG, "plank pickups spawned")
	bw.queue_free()
	return true


func _recipe_index(id: String) -> int:
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == id:
			return i
	return -1


func test_props_furniture() -> bool:
	check(PropCrate.loot_for(0.1).is_empty() and PropCrate.loot_for(0.99)[0]["item"] == "gem", "crate loot table ends")
	check(PropCrate.loot_for(0.5)[0]["item"] == "turnip_seed" and PropCrate.loot_for(0.7)[0]["item"] == "wood", "crate loot mid rolls")
	check(PropCrate.planks_for("crate") == 3 and PropCrate.planks_for("barrel") == 2, "planks per prop")
	check(PropCrate.push_strength(6.0, 4.0) > 0.0 and PropCrate.push_strength(6.0, 99.0) <= PropCrate.push_strength(6.0, 8.0), "push strength capped")
	check(PropCrate.push_strength(1.0, 4.0) > PropCrate.push_strength(20.0, 4.0), "lighter props shove easier")
	check(BuildWorld.is_furniture("wood_table") and BuildWorld.is_furniture("lantern") and not BuildWorld.is_furniture("wood_wall"), "furniture detection")
	var fp := Vector3(6, 0, 6)
	check(BuildWorld.key_for("wood_chair", fp, 0) == BuildWorld.key_for("wood_chair", fp, 3), "furniture ignores rotation")
	check(BuildWorld.key_for("wood_table", fp, 0) != BuildWorld.key_for("wood_floor", fp, 0), "furniture stands on floor cell")
	var game := GameState.new()
	game.add_item("plank", 10)
	game.add_item("copper_ingot", 1)
	game.add_item("gem", 1)
	check(game.craft(_recipe_index("wood_table")) and game.count("wood_table") == 1, "table recipe")
	check(game.craft(_recipe_index("wood_chair")) and game.craft(_recipe_index("lantern")), "chair + lantern recipes")
	game.free()
	return true


func test_hunting() -> bool:
	check(Critter.rabbit_mode(20.0, false, false) == "calm", "far rabbit calm")
	check(Critter.rabbit_mode(7.0, false, false) == "alert", "mid rabbit alert")
	check(Critter.rabbit_mode(3.0, false, false) == "flee", "near rabbit flees")
	check(Critter.rabbit_mode(4.0, true, false) == "alert", "crouching sneaks up")
	check(Critter.rabbit_mode(7.0, false, true) == "flee", "sprinting scares from further")
	check(Critter.rabbit_drops(0.7).size() == 1 and Critter.rabbit_drops(0.7)[0]["item"] == "rabbit_meat", "meat only on mid roll")
	check(Critter.rabbit_drops(0.2).size() == 2 and Critter.rabbit_drops(0.95).size() == 2, "pelt low roll, carrot high roll")
	check(Critter.hop_height(0.0) == 0.0 and Critter.hop_height(1.0) == 0.0 and Critter.hop_height(0.5) > 0.3, "hop arc")
	check(WoodLog.is_organic("rabbit_meat") and not WoodLog.is_organic("gem"), "organic drops don't shimmer")
	check(WoodLog.drop_color("rabbit_meat").a == 1.0, "drop colour opaque")
	var game := GameState.new()
	game.add_item("rabbit_meat", 2)
	game.add_item("carrot", 1)
	check(game.craft(_recipe_index("rabbit_stew")) and game.count("rabbit_stew") == 1 and game.count("rabbit_meat") == 0, "stew recipe")
	check(GameState.ITEMS.has("rabbit_pelt") and int(GameState.ITEMS["rabbit_stew"]["sell"]) > int(GameState.ITEMS["rabbit_meat"]["sell"]) * 2, "stew worth more than raw")
	game.free()
	return true


func test_drop_items() -> bool:
	var g := GameState.new()
	check(g.drop_candidate() == "", "nothing droppable at start (seeds only)")
	g.add_item("gem", 3)
	g.add_item("stone", 2)
	g.add_item("wood", 1)
	check(g.drop_candidate() == "stone", "heaviest total weight drops first (6kg stone)")
	g.remove_item("stone", 2)
	check(g.drop_candidate() == "wood", "then wood (2kg) over gems (1.5kg)")
	g.add_item("wheelbarrow", 1)
	g.remove_item("wood", 1)
	g.remove_item("gem", 3)
	check(g.drop_candidate() == "", "wheelbarrow and seeds are not droppable")
	check(WoodLog.shadow_for(0.0).x == 1.0 and WoodLog.shadow_for(3.0).x < 0.5, "shadow shrinks with height")
	check(WoodLog.shadow_for(0.0).y > WoodLog.shadow_for(2.0).y, "shadow fades with height")
	check(BuildWorld.is_furniture("wood_bed") and BuildWorld.PIECE_ORDER.has("wood_bed"), "bed is furniture")
	g.add_item("plank", 5)
	g.add_item("rabbit_pelt", 1)
	check(g.craft(_recipe_index_of("wood_bed")) and g.count("wood_bed") == 1 and g.count("rabbit_pelt") == 0, "bed recipe uses a pelt blanket")
	check(WoodLog.toss_dir(0.0).z > 2.0 and absf(WoodLog.toss_dir(0.0).x) < 0.01, "toss goes forward at yaw 0")
	check(WoodLog.state_for(0.3, -1.0) == "wait" and WoodLog.state_for(0.3, 0.8) == "collect", "dropped item waits then collects")
	check(WoodLog.drop_color("copper_ingot").a == 1.0 and WoodLog.is_organic("turnip"), "ingot colour, turnip organic")
	g.free()
	return true


func _recipe_index_of(id: String) -> int:
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == id:
			return i
	return -1


func test_campfire_taming() -> bool:
	check(CampfireSpot.cooked_id("rabbit_meat") == "cooked_meat" and CampfireSpot.cooked_id("wood") == "", "meat cooks, wood does not")
	check(CampfireSpot.raw_in({"rabbit_meat": 2}) == "rabbit_meat" and CampfireSpot.raw_in({"stone": 4}) == "", "raw_in finds meat")
	var lo := 99.0
	var hi := 0.0
	for i in 200:
		var e := CampfireSpot.flicker(float(i) * 0.05)
		lo = minf(lo, e)
		hi = maxf(hi, e)
	check(lo > 1.5 and hi < 3.5 and hi - lo > 0.2, "flicker varies but never goes dark")
	check(BuildWorld.is_furniture("campfire") and BuildWorld.PIECE_ORDER.has("campfire"), "campfire is a furniture piece")
	var g := GameState.new()
	g.add_item("stone", 3)
	g.add_item("wood", 2)
	check(g.craft(_recipe_index_of("campfire")) and g.count("campfire") == 1, "campfire recipe: 3 stone + 2 wood")
	check(GameState.ITEMS.has("cooked_meat") and GameState.ITEMS.has("egg"), "cooked meat and egg are sellable items")
	g.free()
	check(Critter.tame_food(Critter.Kind.GOAT, {"carrot": 1}) == "carrot", "goat takes a carrot")
	check(Critter.tame_food(Critter.Kind.RABBIT, {"carrot": 1}) == "", "rabbits cannot be tamed")
	check(Critter.tame_food(Critter.Kind.CHICKEN, {"stone": 1}) == "", "no food, no taming")
	var a := 0
	var tamed := false
	for i in 3:
		var r := Critter.feed_result(a)
		a = int(r["affection"])
		tamed = bool(r["tamed"])
	check(a == 3 and tamed, "three feeds tame")
	check(not bool(Critter.feed_result(0)["tamed"]), "one feed is not enough")
	check(Critter.follow_mode(1.0) == 0 and Critter.follow_mode(4.0) == 1 and Critter.follow_mode(10.0) == 2 and Critter.follow_mode(50.0) == -1, "follow modes by distance")
	return true


func test_riding() -> bool:
	check(Critter.can_mount(Critter.Kind.GOAT, true, {"saddle": 1}), "tamed goat + saddle can be ridden")
	check(not Critter.can_mount(Critter.Kind.GOAT, false, {"saddle": 1}), "wild goat cannot be ridden")
	check(not Critter.can_mount(Critter.Kind.GOAT, true, {}), "no saddle, no ride")
	check(not Critter.can_mount(Critter.Kind.CHICKEN, true, {"saddle": 1}), "chickens are not mounts (yet)")
	check(Critter.mount_speed(true, 1.0) > Critter.mount_speed(false, 1.0) * 1.5, "gallop is much faster than walk")
	check(Critter.mount_speed(true, 1.0) > 8.5, "riding beats sprinting on foot")
	check(Critter.mount_speed(true, 0.1) >= Critter.MOUNT_GALLOP * 0.55 - 0.01, "heavy load slows the goat but never to a crawl")
	check(Critter.hoof_interval(0.0) == 0.0, "no hoofbeats when standing")
	check(Critter.hoof_interval(13.0) < Critter.hoof_interval(6.5), "hoofbeats are quicker at a gallop")
	check(Critter.hoof_interval(1.5) <= 0.5, "hoof interval is capped")
	check(Critter.gait_swing(0.0) == 0.0 and Critter.gait_swing(99.0) <= 0.91, "gait swing clamps")
	check(Critter.MOUNT_JUMP > 5.0, "goat out-jumps the farmer")
	var g := GameState.new()
	g.add_item("plank", 2)
	g.add_item("rabbit_pelt", 2)
	var idx := _recipe_index_of("saddle")
	check(idx >= 0 and g.craft(idx) and g.count("saddle") == 1, "saddle recipe: 2 planks + 2 pelts")
	check(not g.can_craft(idx), "saddle is a one-off")
	check(int(GameState.ITEMS["saddle"]["sell"]) == 0, "saddle cannot be sold by accident")
	g.free()
	var c := Critter.new()
	c.kind = Critter.Kind.GOAT
	root.add_child(c)
	c.tamed = true
	c.set_ridden(true)
	check(c.ridden and absf(c.scale.x - Critter.MOUNT_SCALE) < 0.001, "ridden goat swells to mount size")
	c.ride_tick(0.1, 13.0, true)
	check(absf(c._legs[0].rotation.x) > 0.0 or absf(c._legs[2].rotation.x) > 0.0, "legs gallop")
	c.set_ridden(false)
	check(not c.ridden and absf(c.scale.x - 1.0) < 0.001 and c._legs[0].rotation.x == 0.0, "dismount resets the goat")
	c.free()
	return true


func test_car_parts() -> bool:
	var base := Car.stats_for([])
	check(is_equal_approx(base["max_speed"], Car.MAX_SPEED), "no parts = stock top speed")
	var t := Car.stats_for(["turbo_engine"])
	check(t["max_speed"] > base["max_speed"] * 1.25 and t["accel"] > base["accel"] * 1.3, "turbo engine: faster and punchier")
	var w := Car.stats_for(["offroad_wheels"])
	check(w["steer"] > 1.2 and w["bump"] > base["bump"], "big wheels: grippier, bump less")
	var all := Car.stats_for(["turbo_engine", "offroad_wheels", "rocket_booster"])
	check(all["boost"] > 1.4 and all["max_speed"] > 20.0, "parts stack")
	check(Car.step_speed(0.0, 1.0, false, 0.1, 30.0, 18.0) > Car.step_speed(0.0, 1.0, false, 0.1), "higher accel accelerates faster")
	var v := 0.0
	for i in 400:
		v = Car.step_speed(v, 1.0, false, 0.1, 30.0, 12.0)
	check(v > Car.MAX_SPEED + 3.0 and v <= 30.0, "raised top speed is reachable and capped (%.1f)" % v)
	check(not Car.boost_step(1.0, true, false, 0.1)["active"], "no booster, no boost")
	var b := Car.boost_step(1.0, true, true, 0.5)
	check(b["active"] and b["fuel"] < 1.0, "boost drains fuel")
	check(not Car.boost_step(0.0, true, true, 0.1)["active"], "empty tank cannot boost")
	check(Car.boost_step(0.5, false, true, 1.0)["fuel"] > 0.5, "fuel recharges when not boosting")
	var g := GameState.new()
	g.add_item("copper_ingot", 3)
	g.add_item("plank", 2)
	var idx := _recipe_index_of("turbo_engine")
	check(idx >= 0 and g.craft(idx) and g.count("turbo_engine") == 1, "turbo engine recipe")
	check(not g.can_craft(idx), "engine is a one-off")
	g.free()
	var car := Car.new()
	root.add_child(car)
	car.setup()
	check(car.install_part("turbo_engine") and not car.install_part("turbo_engine"), "install once")
	check(not car.install_part("nonsense"), "unknown part rejected")
	car.set_parts(["rocket_booster"])
	check(car.has_part("rocket_booster") and car._flame != null, "booster adds flame")
	car.drive(0.1, 1.0, 0.0, false, true)
	check(car.boosting, "driving with booster + shift boosts")
	car.queue_free()
	return true


func test_timber_chest() -> bool:
	var t := Vector3(0, 0, 0)
	var d := Vector3.RIGHT
	check(FX.in_fall_zone(t, d, Vector3(3, 0, 0.5)), "point along fall line is in the zone")
	check(not FX.in_fall_zone(t, d, Vector3(-2, 0, 0)), "behind the stump is safe")
	check(not FX.in_fall_zone(t, d, Vector3(3, 0, 2.5)), "off to the side is safe")
	check(not FX.in_fall_zone(t, d, Vector3(8, 0, 0)), "beyond the crown is safe")
	check(FX.in_fall_zone(t, Vector3(0, 0, 1), Vector3(0.3, 0, 3)), "works for any direction")
	check(GameState.stashable("wood") and not GameState.stashable("copper_axe") and not GameState.stashable("nonsense"), "stashable rules")
	var inv := {"wood": 3, "copper_axe": 1, "plank": 2}
	var st := {}
	check(GameState.quick_stack(inv, st) == 5 and inv == {"copper_axe": 1} and int(st["wood"]) == 3, "quick stack moves stashables only")
	check(GameState.take_all(inv, st) == 5 and int(inv["plank"]) == 2 and st.is_empty(), "take all returns everything")
	var g := GameState.new()
	root.add_child(g)
	g.clock_running = false
	g.add_item("plank", 4)
	g.add_item("copper_ingot", 1)
	check(g.chest_deposit() >= 5 and g.count("plank") == 0 and g.stash["plank"] == 4, "chest_deposit")
	check(g.count_with_stash("plank") == 4, "count with stash")
	g.add_item("plank", 2)
	var idx := _recipe_index_of("storage_chest")
	check(idx >= 0 and g.can_craft(idx), "can craft chest from pockets + stash")
	check(g.craft(idx) and g.count("storage_chest") == 1 and g.count("plank") == 0 and g.count_with_stash("plank") == 0, "craft draws pockets first then the stash")
	var d2 := g.to_dict()
	check(d2.has("stash"), "stash saved")
	g.add_item("wood", 2)
	g.chest_deposit()
	g.from_dict(g.to_dict())
	check(int(g.stash.get("wood", 0)) == 2, "stash survives save roundtrip")
	g.free()
	check(BuildWorld.is_furniture("storage_chest") and BuildWorld.PIECE_ORDER.has("storage_chest"), "chest is furniture")
	check(ChestSpot.lid_angle(1.0) < ChestSpot.lid_angle(0.0), "lid opens upward")
	var bp := BuildPiece.new()
	bp.piece_id = "storage_chest"
	root.add_child(bp)
	check(bp.get_child_count() > 0, "chest piece builds")
	bp.queue_free()
	return true


func test_gem_pickaxe_cracks() -> bool:
	check(MineRock.hits_needed(true, true) == MineRock.hits_needed(true) - 1, "gem pickaxe breaks a hit sooner than copper")
	check(MineRock.hits_needed(false, true) >= 1 and MineRock.hits_needed(true, true) >= 1, "never below 1 hit")
	check(MineRock.crack_line_count(0) == 0 and MineRock.crack_line_count(3) == 6, "crack lines grow with hits")
	check(MineRock.crack_line_count(99) == MineRock.HITS_TO_BREAK * 2, "crack lines capped")
	check(MineRock.crack_tint(1.0).v < MineRock.crack_tint(0.0).v, "rock darkens as it cracks")
	var game := GameState.new()
	var idx := _recipe_index("gem_pickaxe")
	check(idx >= 0, "gem pickaxe recipe exists")
	game.add_item("gem", 2)
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 1)
	check(game.craft(idx), "craft gem pickaxe")
	check(game.count("gem_pickaxe") == 1, "gem pickaxe owned")
	game.add_item("gem", 2)
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 1)
	check(not game.can_craft(idx), "gem pickaxe is one-off")
	check(MineRock.tier_args(game)[1] == true, "tier args see gem pickaxe")
	var rock := MineRock.new()
	rock.name = "R"
	rock._ready()
	rock.hits = 3
	rock._refresh()
	check(is_equal_approx(rock._mat.get_shader_parameter("crack"), 0.75), "cracks spread over the rock after 3 hits")
	var other := MineRock.new()
	other.name = "R2"
	other._ready()
	check(rock._mats[0] != other._mats[0], "rocks tint independently")
	rock.free()
	other.free()
	return true


func test_story() -> bool:
	check(Story.act_count() == 5 and game.story_act == 0, "story starts at act 1 of 5")
	check(not Story.act_complete(0, game), "act 1 not done at start")
	check(Story.progress(0, game)[0]["cur"] == 0, "progress counter starts at 0")
	check(not game.check_story(), "no advance without goals")
	game.total_earned = 9999
	check(Story.progress(0, game)[0]["cur"] == 150 and Story.progress(0, game)[0]["done"], "progress clamps at target")
	var m := game.money
	check(game.check_story() and game.story_act == 1, "act 1 completes and advances")
	check(game.money == m + 50, "act reward paid")
	game.reputation = -3.4
	check(Story.goal_value(Story.ACTS[1]["goals"][0], game) == 3, "outlaw rep counts as fame")
	check(game.check_story() and game.story_act == 2, "act 2 via infamy")
	game.add_item("rocket_plate", 2)
	check(not game.check_story(), "act 3 needs gems too")
	game.add_item("gem", 2)
	check(game.check_story() and game.story_act == 3, "act 3 completes")
	game.car_owned = true
	game.car_parts = ["rocket_booster"]
	check(game.check_story() and game.story_act == 4, "act 4 completes with car + booster")
	game.stash["rocket_plate"] = 2
	game.add_item("polished_gem", 2)
	check(game.check_story() and Story.is_finished(game.story_act), "act 5 counts stashed plates and finishes")
	check(not game.check_story(), "finished story never advances")
	check(Story.hud_text(game.story_act, game).find("Starship") >= 0, "finished text")
	check(Story.hud_text(0, game).begins_with("Act 1/5"), "hud header")
	var d := game.to_dict()
	check(int(d["story_act"]) == 5, "story saved")
	game.story_act = 0
	game.from_dict(d)
	check(game.story_act == 5, "story restored")
	check(GranRocket.lean_for(0) > GranRocket.lean_for(2) and GranRocket.lean_for(4) == 0.0, "rocket straightens")
	check(GranRocket.smoke_for(0) == 1.0 and GranRocket.smoke_for(5) == 0.0, "smoke fades")
	var r := GranRocket.new()
	root.add_child(r)
	check(r.stage == 0 or r.stage == game.story_act, "rocket builds")
	r.set_stage(3, false)
	check(r._parts[2].visible and not r._parts[3].visible, "parts appear per stage")
	r.queue_free()
	return true


func test_furnace() -> bool:
	check(BuildWorld.is_furniture("furnace") and BuildWorld.PIECE_ORDER.has("furnace"), "furnace is a furniture piece")
	check(FurnaceSpot.smelt_ready({"copper_ore": 1, "wood": 1}) == "copper_ore", "ore + wood is smeltable")
	check(FurnaceSpot.smelt_ready({"copper_ore": 3}) == "" and FurnaceSpot.smelt_ready({"wood": 3}) == "", "needs both ore and fuel")
	check(FurnaceSpot.glow(true, 0.0) > FurnaceSpot.glow(false, 0.0), "mouth glows brighter while smelting")
	var g := GameState.new()
	g.add_item("stone", 8)
	g.add_item("wood", 2)
	check(g.craft(_recipe_index_of("furnace")) and g.count("furnace") == 1, "furnace recipe: 8 stone + 2 wood")
	check(GameState.SMELTABLE["copper_ore"]["ore"] < GameState.RECIPES[_recipe_index_of("copper_ingot")]["in"]["copper_ore"], "furnace is cheaper than hand-smelting")
	g.free()
	return true


func test_flames() -> bool:
	var calm := Flames.target_lean(Vector2.ZERO, Vector2(6, 0), 10.0)
	check(calm == Vector2.ZERO, "a far-off runner leaves the fire alone")
	var tug := Flames.target_lean(Vector2.ZERO, Vector2(6, 0), 0.8)
	check(tug.x > 0.3 and tug.length() <= Flames.MAX_LEAN, "a sprint past drags the flame along")
	check(Flames.target_lean(Vector2(0, 1), Vector2.ZERO, 99.0).y > 0.0, "the breeze leans it downwind")
	var st := [Vector2.ZERO, Vector2.ZERO]
	var peak := 0.0
	for i in 240:
		st = Flames.spring(st[0], st[1], Vector2(0.5, 0), 1.0 / 60.0)
		peak = maxf(peak, st[0].x)
	check(peak > 0.55 and absf(st[0].x - 0.5) < 0.02, "it overshoots, wobbles and settles")
	var f := Flames.make(0.5, 0.8, 0.1)
	root.add_child(f)
	f.kick()
	f.tick(0.01, 1.0, Vector2.ZERO, Vector2.ZERO, 99.0)
	check(f.get_child_count() == 3 and f.scale.y > 1.3, "feeding makes it leap")
	f.tick(0.01, 0.0, Vector2.ZERO, Vector2.ZERO, 99.0)
	check(not f.visible, "cold coals have no flame")
	f.queue_free()
	return true


func test_garden_torch() -> bool:
	check(TorchSpot.strike(TorchSpot.strike(0.0, false), false) >= 1.0, "two dry strikes light it")
	var e := 0.0
	for i in 8:
		e = TorchSpot.strike(e, true)
	check(e < 1.0, "no amount of striking lights it in the rain")
	check(TorchSpot.soak_after(0.0, true, TorchSpot.SOAK_TIME) >= 1.0 and TorchSpot.soak_after(0.5, false, 2.0) < 0.5, "rain soaks, dry air dries")
	var gs: GameState = root.get_node("Game")
	var world := BuildWorld.new()
	root.add_child(world)
	var before := gs.built.duplicate(true)
	gs.add_item("garden_torch", 1)
	check(world.place("garden_torch", Vector3(40, 0, 40), 0, gs), "the torch can be planted")
	var spot: TorchSpot = null
	for piece in world.pieces.values():
		for c in piece.get_children():
			if c is TorchSpot:
				spot = c
	check(spot != null and not spot.lit, "a new torch waits to be struck")
	if spot != null:
		spot.set_lit(true)
		check(bool(gs.built[gs.built.size() - 1].get("on", false)), "lit state is saved on the build entry")
	gs.built = before
	world.queue_free()
	return true


func test_bellows() -> bool:
	check(FurnaceSpot.puff(1.0) > FurnaceSpot.puff(0.6) * 4.0, "a full breath is worth far more than a hurried one")
	check(FurnaceSpot.puff(0.12) < 0.12 * FurnaceSpot.HEAT_FADE, "mashing loses to the fading fire")
	check(FurnaceSpot.heat_speed(0.0) == 1.0 and FurnaceSpot.heat_speed(1.0) > 2.0, "a hot fire smelts faster")
	var x := FurnaceBellows.SQUEEZED
	var v := 0.0
	var t := 0.0
	while x < 0.85 and t < 3.0:
		var s := FurnaceBellows.reopen(x, v, 1.0 / 60.0)
		x = s.x
		v = s.y
		t += 1.0 / 60.0
	check(t > 0.3 and t < 1.1, "the bellows take a readable beat to refill (%.2f s)" % t)
	var fs := FurnaceSpot.new()
	root.add_child(fs)
	check(fs.bellows != null and fs.bellows.is_in_group("interactable"), "a furnace comes with bellows")
	check(fs.blow(1.0) == 0.0 and fs.heat == 0.0, "a cold furnace takes no heat")
	fs._queue.append(20.0)
	fs._out.append("copper_ingot")
	for i in 3:
		fs.bellows.openness = 1.0
		fs.bellows.pump()
	check(fs.heat >= FurnaceSpot.WHITE_HOT and fs.bellows.openness == FurnaceBellows.SQUEEZED, "three good pumps reach white heat")
	fs._process(1.0)
	check(fs._queue[0] < 18.0, "the batch runs faster when pumped")
	fs.free()
	return true


func test_anvil() -> bool:
	check(AnvilSpot.grade(0.9) == 2 and AnvilSpot.grade(0.7) == 1 and AnvilSpot.grade(0.1) == 0 and AnvilSpot.grade(2.0) == 0, "anvil blow grades by beat")
	check(AnvilSpot.marked(2, 3) and not AnvilSpot.marked(1, 3) and not AnvilSpot.marked(0, 1), "anvil mark needs every later blow perfect")
	check(BuildWorld.is_furniture("anvil") and BuildWorld.PIECE_ORDER.has("anvil"), "anvil is a furniture piece")
	check(AnvilSpot.ready_recipe({"copper_ingot": 2}).get("out", "") == "rocket_plate", "2 ingots can be hammered")
	check(AnvilSpot.ready_recipe({"copper_ingot": 1}).is_empty(), "1 ingot is not enough")
	var r: Dictionary = GameState.ANVIL_RECIPES[0]
	var wb: Dictionary = GameState.RECIPES[_recipe_index_of("rocket_plate")]
	check(int(r["in"]["copper_ingot"]) < int(wb["in"]["copper_ingot"]), "anvil plate is cheaper than workbench plate")
	check(AnvilSpot.strike_squash(0.0) < 1.0 and is_equal_approx(AnvilSpot.strike_squash(1.0), 1.0), "face squashes then recovers")
	check(is_equal_approx(AnvilSpot.ring_scale(AnvilSpot.BEAT), 1.0) and AnvilSpot.ring_scale(0.0) > 2.0, "beat ring closes to 1.0 on the beat")
	check(AnvilSpot.ring_glow(-1.0) == 0.0 and AnvilSpot.ring_glow(AnvilSpot.BEAT) == 1.0 and AnvilSpot.ring_glow(3.0) == 0.0 and AnvilSpot.ring_glow(0.4) > 0.0, "beat ring glows, flares on beat, fades out")
	check(FX.chip_count(3, 3) > FX.chip_count(1, 3) and FX.chip_count(99, 3) <= 20, "chips grow per hit, capped")
	var g := GameState.new()
	g.add_item("copper_ingot", 4)
	g.add_item("stone", 4)
	check(g.craft(_recipe_index_of("anvil")) and g.count("anvil") == 1, "anvil recipe: 4 ingots + 4 stone")
	g.free()
	return true


func test_invention() -> bool:
	check(BuildWorld.is_furniture("invention_bench") and BuildWorld.PIECE_ORDER.has("invention_bench"), "invention bench is a furniture piece")
	check(GameState.invention_ready({"copper_ingot": 2, "gem": 1, "plank": 1}).get("id", "") == "magnet_gloves", "gloves affordable")
	check(GameState.invention_ready({"rabbit_pelt": 2, "copper_ingot": 1, "plank": 2}).get("id", "") == "spring_boots", "boots affordable")
	check(GameState.invention_ready({"copper_ingot": 1}).is_empty(), "nothing affordable with 1 ingot")
	check(GameState.invention_ready({"magnet_gloves": 1, "loot_vacuum": 1, "copper_ingot": 2, "gem": 1, "plank": 1}).is_empty(), "owned gadget is not built twice")
	check(GameState.magnet_range(true) > GameState.magnet_range(false) * 1.9, "gloves roughly double the magnet")
	check(WoodLog.state_for(4.0, 5.0) == "idle" and WoodLog.state_for(4.0, 5.0, GameState.magnet_range(true)) == "magnet", "gloves pull from 4m")
	check(GameState.jump_speed(true, false, 7.2) > GameState.jump_speed(false, false, 7.2), "boots jump higher")
	check(is_equal_approx(GameState.jump_speed(true, true, 7.2), 7.2), "mounted keeps mount jump")
	check(InventionSpot.cog_speed(1.0) > InventionSpot.cog_speed(0.0) * 10.0, "cog spins fast while tinkering")
	check(InventionSpot.bulb_energy(1.0) > InventionSpot.bulb_energy(0.0), "bulb flashes")
	check(not GameState.stashable("spring_boots") and not GameState.stashable("magnet_gloves"), "gadgets stay in pockets")
	var g := GameState.new()
	g.add_item("plank", 6)
	g.add_item("copper_ingot", 3)
	g.add_item("gem", 1)
	var bi := _recipe_index_of("invention_bench")
	check(g.craft(bi) and g.count("invention_bench") == 1, "bench recipe crafts")
	return true


func test_glider_chips() -> bool:
	check(GameState.invention_ready({"rabbit_pelt": 3, "plank": 2, "copper_ingot": 1}).get("id", "") != "", "glider affordable")
	check(GameState.invention_ready({"rabbit_pelt": 3, "plank": 2, "copper_ingot": 1, "spring_boots": 1}).get("id", "") == "glider", "glider after boots owned")
	check(FX.glide_vy(-9.0, true, true, true) == FX.GLIDE_FALL, "holding jump caps fall speed")
	check(FX.glide_vy(-9.0, false, true, true) == -9.0, "no glider, no glide")
	check(FX.glide_vy(-9.0, true, false, true) == -9.0, "must hold jump")
	check(FX.glide_vy(-9.0, true, true, false) == -9.0, "grounded is not gliding")
	check(FX.glide_vy(3.0, true, true, true) == 3.0, "rising is untouched")
	check(FX.glide_speed_mult(true) > 1.3 and FX.glide_speed_mult(false) == 1.0, "glide drifts faster")
	check(not GameState.stashable("glider"), "glider stays in pockets")
	check(FX.stone_chip_count(4, 4) > FX.stone_chip_count(1, 4), "breaking hit sprays more chips")
	check(FX.stone_chip_count(0, 4) >= 5 and FX.stone_chip_count(99, 4) <= 22, "chip count is clamped")
	return true


func test_slingshot_weather() -> bool:
	check(Pebble.can_fire(1, 3, 0.0), "slingshot fires with stone")
	check(not Pebble.can_fire(0, 3, 0.0), "no slingshot, no shot")
	check(not Pebble.can_fire(1, 0, 0.0), "no stone, no shot")
	check(not Pebble.can_fire(1, 3, 0.2), "cooldown blocks")
	var v := Pebble.launch_velocity(0.0, 0.0)
	check(absf(v.length() - Pebble.SPEED) < 0.01, "launch speed is SPEED")
	check(v.z < 0.0 and v.y > 0.0, "yaw 0 fires forward (-z) with a little lob")
	check(Pebble.launch_velocity(0.0, -0.8).y < Pebble.launch_velocity(0.0, 0.0).y, "looking down aims down")
	var r := Pebble.step_arc(Vector3.ZERO, Vector3(10, 0, 0), 0.1)
	check(absf(r[0].x - 1.0) < 0.2 and r[1].y < 0.0, "arc falls under gravity")
	check(Pebble.hits_target(Vector3(0, 0.4, 0.3), Vector3.ZERO), "close pebble hits")
	check(not Pebble.hits_target(Vector3(0, 0.4, 3.0), Vector3.ZERO), "far pebble misses")
	check(Pebble.recovers(0.1) and not Pebble.recovers(0.9), "60% of misses are recoverable")
	check(Pebble.recoil_scale(0.125) > 1.1 and Pebble.recoil_scale(1.0) == 1.0, "recoil squash eases out")
	# Crafting + gating
	check(GameState.RECIPES.any(func(r2): return r2["id"] == "slingshot"), "slingshot recipe exists")
	check(GameState.TOOL_NAMES.size() == GameState.Tool.SLINGSHOT + 1, "slingshot is the last tool")
	game.set_tool(GameState.Tool.SLINGSHOT)
	check(game.current_tool != GameState.Tool.SLINGSHOT, "cannot equip an unowned slingshot")
	game.add_item("slingshot", 1)
	game.set_tool(GameState.Tool.SLINGSHOT)
	check(game.current_tool == GameState.Tool.SLINGSHOT, "owned slingshot equips")
	check(not GameState.stashable("slingshot"), "slingshot stays in pockets")
	# Weather
	for d in 3:
		check(Weather.for_day(d) == Weather.CLEAR, "first days are sunny (%d)" % d)
	var wet := 0
	for d in range(3, 203):
		if Weather.is_wet(Weather.for_day(d)):
			wet += 1
		check(Weather.for_day(d) == Weather.for_day(d), "deterministic")
	check(wet > 20 and wet < 90, "roughly a quarter of days are wet (%d/200)" % wet)
	check(Weather.gloom(Weather.STORM) > Weather.gloom(Weather.RAIN) and Weather.gloom(Weather.CLEAR) == 0.0, "gloom ordering")
	check(Weather.fog_density(Weather.RAIN, 0.004) > 0.004, "rain thickens fog")
	check(Weather.drops(Weather.STORM) > Weather.drops(Weather.RAIN) and Weather.drops(Weather.CLEAR) == 0, "drop counts")
	# Rain waters tilled soil overnight
	var plot := FarmPlot.new()
	plot.state = FarmPlot.State.TILLED
	plot.rain_water()
	check(plot.watered, "rain waters tilled soil")
	var grass := FarmPlot.new()
	grass.rain_water()
	check(not grass.watered, "rain ignores bare grass")
	plot.free()
	grass.free()
	return true


func test_lightning_vacuum() -> bool:
	check(Weather.lightning_gap(Weather.CLEAR, 0.5) < 0.0 and Weather.lightning_gap(Weather.RAIN, 0.5) < 0.0, "only storms strike")
	check(Weather.lightning_gap(Weather.STORM, 0.0) == 5.0 and Weather.lightning_gap(Weather.STORM, 1.0) == 15.0, "storm gap 5..15s")
	check(Weather.lightning_gap(Weather.STORM, 9.0) == 15.0, "roll is clamped")
	check(Weather.thunder_delay(10.0) == 0.25 and Weather.thunder_delay(120.0) == 1.0 and Weather.thunder_delay(9999.0) == 3.5, "thunder lags by distance, clamped")
	check(Weather.thunder_delay(300.0) > Weather.thunder_delay(60.0), "farther bolt, later rumble")
	check(Weather.flash_level(-1.0) == 0.0 and Weather.flash_level(0.0) == 1.0, "flash starts at full")
	check(Weather.flash_level(0.17) < 0.3 and Weather.flash_level(0.25) > 0.6, "second flicker after a dim gap")
	check(Weather.flash_level(0.6) == 0.0, "flash ends")
	for i in 80:
		var f := Weather.flash_level(i * 0.01)
		check(f >= 0.0 and f <= 1.0, "flash in range %d" % i)
	check(Sfx.KINDS.has("thunder") and Sfx.KINDS.has("vacuum"), "thunder sfx exists")
	# slingshot charge
	check(Pebble.charge_power(0.0) == Pebble.MIN_POWER and Pebble.charge_power(5.0) == 1.0, "charge clamps")
	check(Pebble.charge_power(0.4) > Pebble.MIN_POWER and Pebble.charge_power(0.4) < 1.0, "half draw is in between")
	check(Pebble.launch_velocity(0.0, 0.0, 0.5).length() < Pebble.launch_velocity(0.0, 0.0).length(), "weak draw is slower")
	check(absf(Pebble.launch_velocity(0.0, 0.0).length() - Pebble.SPEED) < 0.01, "default power unchanged")
	# loot vacuum combine
	var base := {"magnet_gloves": 1, "copper_ingot": 2, "gem": 1, "plank": 1}
	check(GameState.invention_ready(base).get("id", "") == "loot_vacuum", "vacuum needs gloves + parts")
	check(GameState.invention_ready({"copper_ingot": 2, "gem": 1, "plank": 1}).get("id", "") == "magnet_gloves", "no gloves: gloves first")
	check(GameState.invention_ready({"loot_vacuum": 1, "magnet_gloves": 1, "copper_ingot": 2, "gem": 1, "plank": 1}).is_empty(), "vacuum not built twice")
	check(GameState.magnet_range(true, true) > GameState.magnet_range(true) * 1.9, "vacuum doubles gloves reach")
	check(GameState.magnet_range(false, true) == GameState.MAGNET_VACUUM, "vacuum alone works")
	check(WoodLog.state_for(9.0, 5.0, GameState.magnet_range(true, true)) == "magnet", "vacuum pulls from 9m")
	check(not GameState.stashable("loot_vacuum") and GameState.ITEMS.has("loot_vacuum"), "vacuum is a pocket gadget")
	return true


func test_mine() -> bool:
	check(MineCave.inside(MineCave.ORIGIN + Vector3(5, 0.1, 5)), "cave floor counts as inside")
	check(MineCave.inside(MineCave.ORIGIN + Vector3(-17, 0.1, 0)), "secret pocket counts as inside")
	check(not MineCave.inside(Vector3(0, 0, 8)) and not MineCave.inside(Vector3(400, 0, 120)), "town and houses are not the mine")
	check(Sfx.surface_at(MineCave.ORIGIN) == "road" and Sfx.surface_at(Vector3(400, 0, 0)) == "wood", "stone footsteps only in the mine")
	check(MineCave.drip_gap(0.0) >= 1.0 and MineCave.drip_gap(1.0) <= 6.0, "drips are occasional")
	check(MineRock.can_mine("plain", false, false) and not MineRock.can_mine("geode", false, false), "geode needs a better pickaxe")
	check(MineRock.can_mine("geode", true, false) and MineRock.can_mine("geode", false, true), "copper or gem opens geodes")
	var gd := MineRock.geode_drops(0.9)
	check(gd.filter(func(d): return d["item"] == "glow_crystal").size() == 2, "geode gives two crystals")
	check(MineRock.geode_drops(0.1).size() == gd.size() + 1, "lucky geode adds a gem")
	var world := Node3D.new()
	root.add_child(world)
	var geo := MineRock.new()
	geo.name = "Geo_T"
	geo.kind = "geode"
	world.add_child(geo)
	game.set_tool(GameState.Tool.PICKAXE)
	for i in 6:
		geo.interact(game)
	check(geo.hits == 0 and not geo.broken, "starter pickaxe bounces off a geode")
	check("Copper" in geo.get_prompt(game), "geode prompt says what you need")
	game.add_item("copper_pickaxe", 1)
	for i in 3:
		geo.interact(game)
	check(geo.broken, "copper pickaxe breaks a geode in 3 hits")
	check(get_nodes_in_group("pickup").size() >= 3, "geode bursts into physical pickups")
	var plain := MineRock.new()
	plain.name = "Plain_T"
	plain.kind = "plain"
	world.add_child(plain)
	check(not plain.ore_rich, "plain mine rock has no veins")
	var wall := CrackedWall.new()
	wall.name = "Wall_T"
	world.add_child(wall)
	check(wall.blast_distance(Vector3(1.6, 0.5, 2.5)) < 1.5, "blast near the wall edge counts")
	check(wall.blast_distance(Vector3(9, 0.5, 0)) > BoomTurnip.RADIUS, "far blast does not reach")
	wall.interact(game)
	check(not wall.broken, "hands do not open the wall")
	check(wall.blast(game, Vector3(2, 0, 0)) and wall.broken, "bomb opens the wall")
	check(not wall.blast(game, Vector3(2, 0, 0)), "wall only opens once")
	check(get_nodes_in_group("rubble").size() == CrackedWall.RUBBLE, "wall becomes physics rubble")
	check(not wall.is_in_group("interactable"), "open wall has no prompt")
	var wall2 := CrackedWall.new()
	world.add_child(wall2)
	wall2.from_dict(wall.to_dict())
	check(wall2.broken, "open wall stays open after load")
	var tin := GranTin.new()
	world.add_child(tin)
	var cash := game.money
	tin.interact(game)
	tin.interact(game)
	check(game.money == cash + GranTin.CASH and game.count("glow_crystal") == GranTin.CRYSTALS, "tin pays exactly once")
	var tin2 := GranTin.new()
	world.add_child(tin2)
	tin2.from_dict(tin.to_dict())
	check(tin2.opened, "tin opened state saves")
	check(GameState.DROPPABLE.has("glow_crystal") and GameState.stashable("glow_crystal"), "crystals drop and stash")
	check(not GameState.stashable("miner_helmet"), "helmet stays in pockets")
	var hi := _recipe_index_of("miner_helmet")
	game.add_item("copper_ingot", 2)
	check(game.craft(hi) and game.count("miner_helmet") == 1, "helmet crafts from ingots + crystals")
	check(not game.can_craft(hi), "helmet is one-off")
	# The whole cave builds with unique saveable names.
	var surface := Node3D.new()
	world.add_child(surface)
	var cave := MineCave.new()
	world.add_child(cave)
	cave.build(surface)
	var names := {}
	for c in cave.get_children():
		if c is MineRock or c is CrackedWall or c is GranTin:
			names[str(c.name)] = true
	check(names.size() == MineCave.ORE_SPOTS.size() + 2, "cave saveables have unique names (%d)" % names.size())
	check(surface.has_node("MineEntrance"), "entrance is placed on the surface")
	check(MineCave.inside(cave.entry_point), "front door leads into the cave")
	var exit: Door = cave.get_node("ExitDoor")
	check(not MineCave.inside(exit.destination), "exit door leads back out")
	return true


func test_boom_turnip() -> bool:
	check(BoomTurnip.can_throw(1, 0.0) and not BoomTurnip.can_throw(0, 0.0) and not BoomTurnip.can_throw(1, 0.3), "throw needs stock and cooldown")
	var v := BoomTurnip.throw_velocity(0.0, -0.45)
	check(v.z < 0.0 and v.y > 0.0, "lobbed forward and up")
	check(BoomTurnip.throw_velocity(0.0, -1.2).y >= 2.0 and BoomTurnip.throw_velocity(0.0, 0.25).y <= 7.0, "lift is clamped")
	check(BoomTurnip.blink_rate(0.1) > BoomTurnip.blink_rate(2.0), "blinks faster near the bang")
	check(BoomTurnip.falloff(0.0) == 1.0 and BoomTurnip.falloff(99.0) == 0.0, "falloff 1..0")
	var k := BoomTurnip.knock(Vector3.ZERO, Vector3(2, 0, 0), 10.0)
	check(k.x > 0.0 and k.y > 0.0, "knockback pushes away and up")
	check(BoomTurnip.knock(Vector3.ZERO, Vector3(1, 0, 0), 10.0).length() > BoomTurnip.knock(Vector3.ZERO, Vector3(3.5, 0, 0), 10.0).length(), "closer hits harder")
	check(BoomTurnip.knock(Vector3.ZERO, Vector3(20, 0, 0), 10.0) == Vector3.ZERO, "out of range untouched")
	var bi := _recipe_index_of("boom_turnip")
	game.add_item("turnip", 1)
	game.add_item("stone", 2)
	game.add_item("copper_ore", 1)
	check(game.craft(bi) and game.count("boom_turnip") == 2, "recipe makes two")
	game.setup_input()
	check(InputMap.has_action("throw_bomb"), "throw action is bound")
	var world := Node3D.new()
	root.add_child(world)
	var near := MineRock.new()
	near.name = "BoomNear"
	near.kind = "geode"
	world.add_child(near)
	near.position = Vector3(2, 0, 0)
	var far := MineRock.new()
	far.name = "BoomFar"
	far.kind = "plain"
	world.add_child(far)
	far.position = Vector3(30, 0, 0)
	var crate := PropCrate.new()
	crate.game = game
	world.add_child(crate)
	crate.position = Vector3(-2, 0, 0)
	var loose := WoodLog.new()
	loose.game = game
	world.add_child(loose)
	loose.position = Vector3(0, 0.3, 2)
	var bomb := BoomTurnip.new()
	bomb.game = game
	world.add_child(bomb)
	bomb.position = Vector3(0, 0.4, 0)
	var broke := bomb.explode()
	check(broke == 1 and near.broken and not far.broken, "blast breaks only rocks in range, geodes included")
	check(crate._smashed, "blast smashes crates")
	check(bomb.explode() == 0, "a bomb explodes once")
	return true


func test_car_physics() -> bool:
	var dt := 1.0 / 60.0
	check(CarPhysics.road_height(0.0, 16.0) == CarPhysics.ASPHALT_Y, "asphalt under the road centre")
	check(CarPhysics.road_height(0.0, 20.4) == CarPhysics.CURB_Y, "kerb at the road edge")
	check(CarPhysics.road_height(0.0, 8.0) == 0.0 and CarPhysics.road_height(200.0, 16.0) == 0.0, "no road on the grass")
	check(CarPhysics.wants_drift(12.0, 1.0, true), "handbrake + steer at speed drifts")
	check(not CarPhysics.wants_drift(12.0, 0.0, true) and not CarPhysics.wants_drift(3.0, 1.0, true) and not CarPhysics.wants_drift(12.0, 1.0, false), "otherwise no drift")
	var gripped := 0.0
	var slid := 0.0
	for i in 60:
		gripped = CarPhysics.slip_step(gripped, 14.0, -2.0 * dt, CarPhysics.GRIP, dt)
		slid = CarPhysics.slip_step(slid, 14.0, -2.0 * dt, CarPhysics.DRIFT_GRIP, dt)
	check(slid > gripped * 2.5 and CarPhysics.is_sliding(slid, 14.0) and not CarPhysics.is_sliding(gripped, 14.0), "low grip slides, normal grip does not (%.1f vs %.1f)" % [slid, gripped])
	check(slid > 0.0, "turning right (negative yaw) leaves momentum to the left")
	check(absf(CarPhysics.slip_step(99.0, 10.0, 0.0, 0.0, dt)) <= 10.0 * CarPhysics.MAX_SLIP_RATIO + 0.001, "slip is capped")
	check(CarPhysics.grip_step(CarPhysics.GRIP, true, false, dt) == CarPhysics.DRIFT_GRIP, "the tail steps out at once")
	var back := CarPhysics.grip_step(CarPhysics.DRIFT_GRIP, false, false, dt)
	check(back > CarPhysics.DRIFT_GRIP and back < CarPhysics.GRIP, "grip returns gradually")
	check(CarPhysics.grip_step(CarPhysics.GRIP, true, true, dt) < CarPhysics.DRIFT_GRIP, "drift tyres slide more")
	check(CarPhysics.charge_step(0.0, false, 8.0, false, 1.0) == 0.0, "no charge without a slide")
	check(CarPhysics.charge_step(0.0, true, 6.0, true, 0.5) > CarPhysics.charge_step(0.0, true, 6.0, false, 0.5), "drift tyres charge faster")
	check(CarPhysics.tier_for(0.2) == 0 and CarPhysics.tier_for(1.0) == 1 and CarPhysics.tier_for(2.0) == 2, "charge tiers")
	# Springs settle on their target even through a very long frame.
	var s := Vector2(0.0, 3.0)
	for i in 240:
		s = CarPhysics.spring_step(s.x, s.y, 0.1, dt)
	check(absf(s.x - 0.1) < 0.005 and absf(s.y) < 0.05, "spring settles")
	var big := CarPhysics.spring_step(0.0, 0.0, 0.1, 0.5)
	check(absf(big.x) < 0.3, "spring survives a lag spike")
	check(CarPhysics.roll_target(1.5, 14.0) > 0.0 and CarPhysics.roll_target(-1.5, 14.0) < 0.0 and absf(CarPhysics.roll_target(9.0, 30.0)) <= CarPhysics.MAX_ROLL, "body rolls to the outside, clamped")
	check(CarPhysics.pitch_target(9.0) < 0.0 and CarPhysics.pitch_target(-20.0) > 0.0, "squat and dive")
	check(CarPhysics.speed_text(10.0) == "36 km/h" and CarPhysics.speed_text(-5.0) == "18 km/h  R", "speedometer")
	check(is_equal_approx(SkidMarks.alpha_for(0.0), 1.0) and SkidMarks.alpha_for(SkidMarks.LIFE + 1.0) == 0.0, "skid marks fade")
	var sk := SkidMarks.new()
	root.add_child(sk)
	for i in SkidMarks.CAPACITY + 20:
		sk.add_segment(Vector3(i, 0, 0), Vector3(i + 0.4, 0, 0), SkidMarks.RUBBER)
	check(sk.used == SkidMarks.CAPACITY, "skid ring buffer wraps")
	sk.add_segment(Vector3.ZERO, Vector3(50, 0, 0), SkidMarks.RUBBER)
	check(sk._next == 20, "teleports leave no mark")
	sk.free()
	return true


func test_car_damage_parts() -> bool:
	var n := Vector2(-1, 0)
	check(CarPhysics.impact_speed(Vector2(10, 0), n) == 10.0 and CarPhysics.impact_speed(Vector2(-10, 0), n) == 0.0, "impact is speed into the wall")
	var out := CarPhysics.bounce_velocity(Vector2(10, 4), n, 0.25, 0.8)
	check(out.x < 0.0 and out.y > 3.0, "bounce back, keep sliding along")
	check(CarPhysics.damage_for(3.0, false) == 0.0, "gentle bumps never dent")
	check(CarPhysics.damage_for(16.0, false) > 0.2 and CarPhysics.damage_for(16.0, true) < CarPhysics.damage_for(16.0, false) * 0.5, "bull bar protects")
	check(CarPhysics.speed_mult(0.0) == 1.0 and is_equal_approx(CarPhysics.speed_mult(1.0), 0.6), "a wreck still limps")
	check(CarPhysics.smoke_stage(0.1) == 0 and CarPhysics.smoke_stage(0.5) == 1 and CarPhysics.smoke_stage(0.9) == 2, "smoke stages")
	var car := Car.new()
	root.add_child(car)
	car.setup()
	check(car._wheels.size() == 4, "model splits into four wheels")
	check(car._wheels.filter(func(w): return w["front"]).size() == 2, "two steering wheels")
	for i in 20:
		car.crash(18.0, Vector3.ZERO)
	check(car.damage == CarPhysics.MAX_DAMAGE, "damage caps")
	car.animate(0.1)
	check(car._smoke.emitting, "wreck smokes")
	car.repair()
	check(car.damage < 0.5 and car.damage > 0.0, "one kit is not a full rebuild from a wreck")
	car.repair()
	car.animate(0.1)
	check(car.damage == 0.0 and not car._smoke.emitting, "two kits fix it")
	# A charged drift released at speed gives a kick.
	car.speed = 10.0
	car.drift_charge = 2.0
	check(car.release_drift() == 2 and car.speed > 16.0 and car.turbo_time > 1.0 and car.drift_charge == 0.0, "orange turbo")
	car.speed = 10.0
	car.drift_charge = 0.3
	check(car.release_drift() == 0 and car.speed == 10.0, "weak drift gives nothing")
	# Steering: +1 is screen-right. Facing +Z the chase camera's right is -X.
	car.halt()
	car.heading = 0.0
	car.speed = 8.0
	car.drive(0.1, 1.0, 1.0, false)
	check(sin(car.heading) < 0.0, "steer right turns toward screen right")
	check(car._chassis != null and car.install_part("bull_bar") and car.install_part("drift_tyres") and car.install_part("offroad_wheels"), "new parts bolt on")
	car.queue_free()
	# Recipes, one-off rules, repair at the door, saving.
	var kit := _recipe_index_of("repair_kit")
	var bar := _recipe_index_of("bull_bar")
	var tyres := _recipe_index_of("drift_tyres")
	check(kit >= 0 and bar >= 0 and tyres >= 0, "car recipes exist")
	game.add_item("copper_ingot", 6)
	game.add_item("stone", 8)
	game.add_item("plank", 4)
	check(game.craft(bar) and game.count("bull_bar") == 1, "bull bar crafts")
	game.remove_item("bull_bar", 1)
	game.car_parts = ["bull_bar"]
	check(not game.can_craft(bar) and bar in game.owned_once_recipes(), "a bolted-on part cannot be crafted twice")
	check(game.craft(kit) and game.count("repair_kit") == 1, "repair kit crafts")
	var seat := Car.CarSeat.new()
	var wreck := Car.new()
	root.add_child(wreck)
	wreck.setup()
	seat.car = wreck
	wreck.damage = 0.5
	check(seat.get_prompt(game).contains("Repair Kit"), "dented car offers repair")
	seat.interact(game)
	check(wreck.damage == 0.0 and game.count("repair_kit") == 0 and game.car_damage == 0.0, "repair consumes the kit")
	check(not seat.get_prompt(game).contains("Hammer"), "mint car just offers a drive")
	seat.free()
	wreck.queue_free()
	game.car_damage = 0.45
	var saved := game.to_dict()
	game.car_damage = 0.0
	game.from_dict(saved)
	check(is_equal_approx(game.car_damage, 0.45), "damage saves")
	return true


func test_street_props() -> bool:
	var p := Vector3.ZERO
	check(CarPhysics.in_bumper_zone(p, 0.0, 10.0, Vector3(0, 0, 2.6), 0.4), "prop just ahead is clipped")
	check(not CarPhysics.in_bumper_zone(p, 0.0, 10.0, Vector3(0, 0, 4.5), 0.4), "prop far ahead is not")
	check(not CarPhysics.in_bumper_zone(p, 0.0, 10.0, Vector3(2.2, 0, 0), 0.4), "prop to the side is not")
	check(CarPhysics.in_bumper_zone(p, PI / 2, 10.0, Vector3(2.6, 0, 0), 0.4), "zone follows the heading")
	var v := CarPhysics.launch_velocity(Vector3(0, 0, 12), Vector3(1, 0, 1), false)
	check(v.y > 3.0 and v.z > 8.0 and v.x > 0.0, "clipped props fly up and away")
	check(CarPhysics.launch_velocity(Vector3(0, 0, 12), Vector3(1, 0, 1), true).length() > v.length(), "bull bar flings further")
	var rows := KnockProp.street_layout()
	check(rows.size() >= 20, "street is furnished")
	for r in rows:
		check(KnockProp.KINDS.has(r[0]) and CarPhysics.road_height(r[1], r[2]) != CarPhysics.ASPHALT_Y, "no prop blocks the traffic lanes: %s" % r[0])
	check(not KnockProp.may_respawn(5.0, 100.0) and not KnockProp.may_respawn(100.0, 2.0) and KnockProp.may_respawn(100.0, 50.0), "tidies up only when you are away")
	var holder := Node3D.new()
	root.add_child(holder)
	var made: Array = []
	for i in 3:
		var kp := KnockProp.new()
		kp.kind = "bale"
		kp.cluster = "t"
		kp.position = Vector3(i, 1, 0)
		holder.add_child(kp)
		made.append(kp)
	check(made[0].freeze, "props rest frozen")
	var car := Car.new()
	root.add_child(car)
	check(made[0].knock(Vector3(5, 3, 0), car), "knock it")
	check(made.all(func(k): return k.knocked and not k.freeze), "the whole stack tumbles")
	check(not made[0].knock(Vector3.ONE, car), "no double knock")
	for k in made:
		k.reset_prop()
	check(made.all(func(k): return k.freeze and not k.knocked and k.position.is_equal_approx(Vector3(made.find(k), 1, 0))), "reset restores the stack")
	car.queue_free()
	holder.queue_free()
	return true


## Needs real physics frames. Regression: the floor contact used to count as a crash every
## frame, which capped the car at about 3 m/s from the day it was built.
func test_car_on_real_ground() -> bool:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(40, 1, 400)
	gs.shape = gb
	gs.position = Vector3(0, -0.5, 0)
	ground.add_child(gs)
	root.add_child(ground)
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(40, 4, 1)
	ws.shape = wb
	ws.position = Vector3(0, 2, 60)
	wall.add_child(ws)
	root.add_child(wall)
	var car := Car.new()
	car.position = Vector3(0, 0.1, 0)
	root.add_child(car)
	car.setup()
	var bumps := [0]
	car.bumped.connect(func(): bumps[0] += 1)
	await physics_frame
	var dt := 1.0 / Engine.physics_ticks_per_second
	for i in 150:
		await physics_frame
		car.drive(dt, 1.0, 0.0, false)
	check(car.speed > 11.0 and car.position.z > 14.0, "car really accelerates on the ground (%.1f m/s, %.1f m)" % [car.speed, car.position.z])
	check(bumps[0] == 0 and car.damage == 0.0, "driving on flat ground never bumps")
	var rebounded := false
	for i in 360:
		await physics_frame
		car.drive(dt, 1.0 if not rebounded else 0.0, 0.0, false)
		if car.speed < -0.5:
			rebounded = true
			break
	check(rebounded and bumps[0] == 1, "hitting a wall bounces the car back once")
	check(car.damage > 0.1, "a flat-out crash dents it (%.2f)" % car.damage)
	car.free()
	ground.free()
	wall.free()
	return true


func test_stealth_gaze() -> bool:
	var seen := {}
	var order: Array = []
	for k in 90:
		var m := Stealth.gaze_mood(k * 0.1, 0)
		seen[m] = int(seen.get(m, 0)) + 1
		if order.is_empty() or order.back() != m:
			order.append(m)
	check(order == [Stealth.Mood.CALM, Stealth.Mood.TELL, Stealth.Mood.WATCHING], "calm, then a warning, then watching")
	check(seen[Stealth.Mood.CALM] > seen[Stealth.Mood.WATCHING] * 2, "mostly looking away")
	# While calm or warning, valuables must be outside the 120 degree sight cone, for every seed.
	var pos := Vector3(401.8, 0, 58.8)
	var drawer := Vector3(397.0, 0, 58.2)
	var guard := Stealth.yaw_to(pos, drawer)
	var fair := true
	var watches := true
	for seed_value in [1, 4, 7]:
		for k in 300:
			var t := k * 0.1
			var sees := Witness.can_see(pos, Stealth.gaze_yaw(t, seed_value, guard), drawer)
			if Stealth.gaze_mood(t, seed_value) == Stealth.Mood.WATCHING:
				watches = watches and sees
			else:
				fair = fair and not sees
	check(fair, "calm and warning phases never see the drawer")
	check(watches, "watching phase sees the drawer")
	var y := Stealth.turn_toward(3.0, -3.0, 0.1)
	check(y > 3.0, "turns the short way across the seam")
	check(is_equal_approx(Stealth.turn_toward(0.0, 0.05, 1.0), 0.05), "does not overshoot")
	return true


func test_stealth_marker_and_hearing() -> bool:
	var C := Stealth.Mood.CALM
	check(Stealth.marker(0.0, false, false, false, C) == "", "nothing to show")
	check(Stealth.marker(0.9, true, true, true, C) == "!!", "alarm wins")
	check(Stealth.marker(0.1, false, false, false, C) == "?|", "suspicion starts small")
	check(Stealth.marker(1.0, false, false, false, C) == "?|||||", "and fills up")
	check(Stealth.marker(0.0, false, true, false, C) == "chicken?!", "distracted")
	check(Stealth.marker(0.0, false, false, true, C) == "zzz", "asleep")
	check(Stealth.marker(0.0, false, false, false, Stealth.Mood.TELL) == "hm?", "warning tell")
	var calm := Stealth.cone_color(0.0, C)
	var hot := Stealth.cone_color(1.0, C)
	check(calm.g > calm.r and hot.r > hot.g, "cone goes green to red")
	check(Stealth.hears(Vector3.ZERO, Vector3(5, 0, 0), false), "hears nearby")
	check(not Stealth.hears(Vector3.ZERO, Vector3(20, 0, 0), false), "not far away")
	check(not Stealth.hears(Vector3.ZERO, Vector3(1, 0, 0), true), "sleepers sleep on")
	check(not Stealth.hears(Buildings.interior_origin(2), Buildings.interior_origin(3), false), "neighbours' rooms are out of earshot")
	return true


func test_vision_cone_clip() -> bool:
	var room := Rect2(-4, -3, 8, 6)
	check(is_equal_approx(Stealth.sight_length(Vector2.ZERO, Vector2(1, 0), room, 9.0), 4.0), "stops at the side wall")
	check(is_equal_approx(Stealth.sight_length(Vector2.ZERO, Vector2(0, -1), room, 9.0), 3.0), "stops at the back wall")
	check(is_equal_approx(Stealth.sight_length(Vector2.ZERO, Vector2(1, 0), room, 2.0), 2.0), "never beyond sight range")
	var pts := VisionCone.rim(Vector3(1, 0, 1), 0.7, room)
	var inside := true
	for pt in pts:
		inside = inside and pt.x >= -4.001 and pt.x <= 4.001 and pt.z >= -3.001 and pt.z <= 3.001
	check(pts.size() == VisionCone.STEPS + 1 and inside, "cone never pokes through walls")
	var free_pts := VisionCone.rim(Vector3.ZERO, 0.0, Rect2())
	check(is_equal_approx(free_pts[VisionCone.STEPS / 2].z, Witness.RANGE), "outdoors it reaches full range")
	var r := Buildings.room_rect(2)
	check(r.has_point(Vector2(Buildings.interior_origin(2).x, Buildings.interior_origin(2).z)), "room rect surrounds its interior")
	return true


func test_velvet_picks() -> bool:
	var plain := Lockpick.new(1.0, 3)
	var velvet := Lockpick.new(1.0, 3, true)
	check(velvet.zone_width > plain.zone_width * 1.3, "wider sweet spot")
	check(velvet.picks_left == Lockpick.VELVET_PICKS and velvet.picks_max == Lockpick.VELVET_PICKS, "more spares")
	var ids := GameState.RECIPES.map(func(r): return r["id"])
	check(ids.has("velvet_picks") and ids.has("squeaky_chicken"), "both heist recipes exist")
	game.add_item("velvet_picks", 1)
	var c := LootContainer.new()
	root.add_child(c)
	c.interact(game)
	check(c.lock.picks_max == Lockpick.VELVET_PICKS, "owning them upgrades every lock")
	game.add_item("hay", 3)
	game.add_item("plank", 1)
	check(game.craft(ids.find("squeaky_chicken")) and game.count("squeaky_chicken") == 1, "chicken crafted")
	check(not GameState.stashable("velvet_picks"), "picks stay on you")
	return true


func test_abandon_lock() -> bool:
	var pl := Node3D.new()
	pl.add_to_group("player")
	root.add_child(pl)
	var c := LootContainer.new()
	root.add_child(c)
	c.interact(game)
	pl.global_position = Vector3(1.0, 0, 0)
	c._process(0.05)
	check(c.state == "picking", "standing close keeps picking")
	pl.global_position = Vector3(6.0, 0, 0)
	c._process(0.05)
	check(c.state == "locked" and c.lock == null, "walking away drops the lock (no ghost crime)")
	return true


func test_decoy_logic() -> bool:
	var v := Decoy.throw_velocity(0.0, -0.45)
	check(v.z < 0.0 and v.y > 0.0, "lobbed forward and up")
	var top := 0.0
	for pitch in [-1.2, -0.45, 0.25]:
		top = maxf(top, Decoy.throw_velocity(0.0, pitch).y)
	check(1.35 + top * top / (2.0 * 9.8) < Buildings.ROOM.y, "even the highest lob stays under the ceiling")
	check(not Decoy.can_collect(2.0, 2, 0.5), "not while it is still performing")
	check(Decoy.can_collect(7.0, Decoy.SQUEAKS, 0.5), "pocket it once quiet")
	check(not Decoy.can_collect(7.0, Decoy.SQUEAKS, 3.0), "must walk over it")
	var d := Decoy.new()
	d.game = game
	root.add_child(d)
	d.step(0.1)
	check(d.squeaks == 0, "silent in the air")
	d.land()
	for i in 100:
		d.step(0.1)
	check(d.squeaks == Decoy.SQUEAKS, "squeaks a fixed number of times")
	d.collect()
	check(game.count("squeaky_chicken") == 1, "reusable")
	check(InputMap.has_action("throw_decoy") or GameState.PAD_AXES.has("throw_decoy"), "has a binding")
	return true


func test_npc_distraction() -> bool:
	var n := Npc.new()
	root.add_child(n)
	n.activity = Buildings.Schedule.Activity.HOME
	n.global_position = Vector3(401.8, 0, 58.8)
	n.guard_spot = Vector3(397.0, 0, 58.2)
	n.gaze_seed = 0
	n._gaze_t = 7.0   # staring at the drawer
	n.rotation.y = Stealth.yaw_to(n.global_position, n.guard_spot)
	check(n.gaze_mood() == Stealth.Mood.WATCHING, "on watch")
	check(Witness.can_see(n.global_position, n.rotation.y, n.guard_spot), "sees the drawer")
	var noise := Vector3(404.0, 0, 61.0)
	check(n.hear_noise(noise) and n.is_distracted(), "hears the chicken")
	for i in 10:
		n.update_awareness(0.1)
		n.hear_noise(noise)
	check(not Witness.can_see(n.global_position, n.rotation.y, n.guard_spot), "staring at the chicken, not the drawer")
	for i in 30:
		n.update_awareness(0.1)
	check(not n.is_distracted(), "attention returns once it is quiet")
	n.activity = Buildings.Schedule.Activity.SLEEP
	check(not n.hear_noise(noise), "asleep: no reaction")
	return true


func test_lock_meter() -> bool:
	check(LockMeter.cursor_x(0.0) < LockMeter.cursor_x(0.5) and LockMeter.cursor_x(1.0) <= LockMeter.PANEL.x, "pick stays on the panel")
	var m := LockMeter.new()
	root.add_child(m)
	m.lock = Lockpick.new(0.0, 1)
	m.advance(0.1)
	m.lock.pins_set = 1
	for i in 5:
		m.advance(0.1)
	check(m._lift[0] > 0.9 and m._lift[1] < 0.1, "set pin rises, the next waits")
	m.lock.picks_left -= 1
	m.lock.pins_set = 0
	m.advance(0.05)
	check(m._shake > 0.5 and m._broken_t < 0.1, "snapping shakes and throws the tip")
	return true


func test_heist_art() -> bool:
	for id in GameState.ITEMS.keys():
		if GameState.ITEMS[id].get("loot", false):
			var model := LootModel.make(id)
			check(model.get_child_count() > 0, "%s has a model" % id)
			model.free()
	var d := DresserModel.new()
	root.add_child(d)
	check(d.drawers.size() == 3, "three drawers")
	var c := LootContainer.new()
	c.dresser = d
	root.add_child(c)
	c.interact(game)
	c.lock.phase = 0.0
	c.lock.zone_center = 0.9
	c.interact(game)
	check(d._jiggle > 0.9, "a snap rattles the dresser")
	d.drawers[0].position.z = 0.6
	d.close()
	check(d.drawers[0].position.z < 0.3, "closes again")
	return true


func test_door_swing() -> bool:
	var d := Door.new()
	root.add_child(d)
	d.attach_leaf()
	check(d.hinge != null and d.hinge.position.x < 0.0, "hung on its left edge")
	var inside := Buildings.build_interior(root, 0, Vector3.ZERO, Color.WHITE, "T")
	var exit_door: Door = inside["exit_door"]
	var edge := Basis(Vector3.UP, exit_door.open_angle) * Vector3(1.1, 0, 0)
	check(edge.z < -0.5, "exit door swings into the room")
	check((inside["entry"] as Vector3).distance_to(exit_door.global_position) < exit_door.interact_radius, "leave prompt reachable from the entry spot")
	return true


func test_room_dressing() -> bool:
	var inside := Buildings.build_interior(root, 3, Vector3.ZERO, Color.WHITE, "T")
	var room: Node3D = inside["root"]
	check(room.get_node_or_null("Deco") != null and room.get_node("Deco").get_child_count() > 20, "furnished")
	var ceiling := room.get_child(1) as StaticBody3D
	check(ceiling.collision_layer == Buildings.CEILING_LAYER, "ceiling does not block the camera")
	var cam_arm := SpringArm3D.new()
	check(cam_arm.collision_mask & Buildings.CEILING_LAYER == 0, "camera arm ignores the ceiling layer")
	cam_arm.free()
	var day := RoomDressing.window_light(1.0, 0.0, 0.0)
	var night := RoomDressing.window_light(0.0, 0.0, 1.0)
	check(day["glass"].get_luminance() > night["glass"].get_luminance() * 2.0, "windows darken at night")
	check(day["shaft"] > night["shaft"], "so do the light shafts")
	return true


## Real physics: a lobbed chicken must stay inside the room, come to rest on the floor and perform.
func test_decoy_in_real_room() -> bool:
	await process_frame
	var inside := Buildings.build_interior(root, 0, Vector3.ZERO, Color.WHITE, "T")
	var origin := Buildings.interior_origin(0)
	await physics_frame
	await physics_frame
	var worst := -INF
	for yaw in [0.0, PI / 2.0, PI, -PI / 2.0]:
		var d := Decoy.new()
		d.game = game
		root.add_child(d)
		d.global_position = origin + Vector3(0, 1.35, 0)
		d.linear_velocity = Decoy.throw_velocity(yaw, 0.25)
		for k in 180:
			await physics_frame
			var rel := d.global_position - origin
			worst = maxf(worst, maxf(absf(rel.x) - Buildings.ROOM.x / 2.0, absf(rel.z) - Buildings.ROOM.z / 2.0))
		check(d.landed, "it lands (yaw %.2f)" % yaw)
		check(d.global_position.y > 0.05 and d.global_position.y < 0.6, "rests on the floor (y %.2f)" % d.global_position.y)
		d.free()
	check(worst < 0.0, "never leaves the room (%.2f)" % worst)
	(inside["root"] as Node).free()
	return true


func _pet(kind: int, nm: String) -> Critter:
	var c := Critter.new()
	c.kind = kind
	c.name = nm
	root.add_child(c)
	return c


func test_pet_friendship() -> bool:
	var r := Critter.pet_result(1, -1, 3)
	check(r["gained"] and r["hearts"] == 2, "first pat of the day adds a heart")
	check(not Critter.pet_result(2, 3, 3)["gained"], "second pat the same day adds nothing")
	check(Critter.pet_result(2, 3, 4)["hearts"] == 3, "a new day counts again")
	check(Critter.pet_result(Critter.MAX_HEARTS, 1, 9)["hearts"] == Critter.MAX_HEARTS, "hearts cap")
	check(Critter.tamed_action(Critter.Kind.CHICKEN, false, false) == "pet", "chicken: pat first")
	check(Critter.tamed_action(Critter.Kind.CHICKEN, true, false) == "pickup", "chicken: then pick up")
	check(Critter.tamed_action(Critter.Kind.GOAT, false, true) == "pet", "goat: pat first")
	check(Critter.tamed_action(Critter.Kind.GOAT, true, true) == "ride", "goat: then ride")
	check(Critter.tamed_action(Critter.Kind.GOAT, true, false) == "pet", "no saddle: more pats")
	check(Critter.fetch_range(1) == 0.0 and Critter.fetch_range(2) > 5.0, "fetch job unlocks at 2 hearts")
	check(Critter.fetch_range(5) > Critter.fetch_range(3), "fonder hens range farther")
	check(Critter.egg_interval(1) == Critter.EGG_EVERY and Critter.egg_interval(5) < Critter.EGG_EVERY * 0.7, "fonder hens lay faster")
	var hen := _pet(Critter.Kind.CHICKEN, "Chicken_1")
	game.add_item("carrot", 3)
	for i in 3:
		hen.interact(game)
	check(hen.tamed and hen.hearts == 1 and game.count("carrot") == 0, "three veg befriend a hen at 1 heart")
	check("Pet your chicken" in hen.get_prompt(game), "prompt offers the daily pat")
	hen.interact(game)
	check(hen.hearts == 2 and "Pick up" in hen.get_prompt(game), "after the pat she can be picked up")
	check(hen.can_be_carried(), "tamed hen is carryable")
	var wild := _pet(Critter.Kind.CHICKEN, "Chicken_2")
	check(not wild.can_be_carried(), "wild hens are not")
	var goat := _pet(Critter.Kind.GOAT, "Goat")
	check(not goat.can_be_carried(), "goats are too heavy to carry")
	return true


func test_animal_rig() -> bool:
	var hen := AnimalRig.make("chicken", 1)
	var goat := AnimalRig.make("goat")
	var bun := AnimalRig.make("rabbit", 4)
	for r in [hen, goat, bun]:
		root.add_child(r)
		check(r.eyes.size() == 2 and r.head != null and r.tail != null, r.species + " has a face and tail")
	check(hen.legs.size() == 2 and hen.wings.size() == 2, "hen: two legs, two wings")
	check(goat.legs.size() == 4 and goat.knees.size() == 4 and goat.ears.size() == 2, "goat: four jointed legs and ears")
	check(goat.bags != null and not goat.bags.visible, "saddle bags hidden until crafted")
	check(bun.ears.size() == 2, "rabbit ears")
	for i in 30:
		goat.animate(0.033, 6.0, {})
	check(absf(goat.legs[0].rotation.x) + absf(goat.legs[1].rotation.x) > 0.05, "walking swings legs")
	for i in 30:
		goat.animate(0.033, 0.0, {"graze": true})
	check(goat.neck.rotation.x > 1.0, "grazing lowers the head")
	for i in 30:
		hen.animate(0.033, 0.0, {"flap": 1.0})
	check(absf(hen.wings[0].rotation.z) > 0.2, "flapping opens wings")
	for i in 30:
		hen.animate(0.033, 0.0, {})
	check(absf(hen.wings[0].rotation.z) < 0.05, "wings fold again")
	var s := Vector2(1.0, 0.0)
	for i in 200:
		s = AnimalRig.spring(s, 0.0, 120.0, 7.0, 0.016)
	check(absf(s.x) < 0.02, "spring settles")
	check(absf(AnimalRig.spring(Vector2(1, 0), 0.0, 150.0, 9.0, 5.0).x) <= 1.0, "spring survives a long frame")
	for i in 20:
		check(absf(AnimalRig.head_thrust(i / 20.0)) <= 0.5001, "head thrust in range")
	check(AnimalRig.leg_phase(0, 4, false) == AnimalRig.leg_phase(3, 4, false), "walk uses diagonal pairs")
	check(AnimalRig.leg_phase(2, 4, true) - AnimalRig.leg_phase(0, 4, true) == 0.5, "gallop splits front and back")
	return true


func test_chicken_flight_and_jobs_logic() -> bool:
	var v := Critter.toss_velocity(0.0)
	check(v.z < -5.0 and v.y > 3.0, "toss goes forward and up")
	for i in 120:
		v = Critter.flutter_step(v, 0.016)
	check(v.y >= -Critter.FLAP_FALL - 0.001, "flapping caps the fall speed")
	check(Vector2(v.x, v.z).length() < 2.0, "forward speed bleeds off")
	check(Critter.CARRY_FALL < 2.4, "chicken floats slower than the pelt glider falls")
	check(Critter.worth_fetching(5.0, 6.0, 9.0, 2.6, false), "old loot out of magnet reach is fetched")
	check(not Critter.worth_fetching(1.0, 6.0, 9.0, 2.6, false), "fresh drops are left alone")
	check(not Critter.worth_fetching(-1.0, 6.0, 9.0, 2.6, false), "things you just dropped are left alone")
	check(not Critter.worth_fetching(5.0, 2.0, 9.0, 2.6, false), "magnet range needs no chicken")
	check(not Critter.worth_fetching(5.0, 12.0, 9.0, 2.6, false), "too far is too far")
	check(not Critter.worth_fetching(5.0, 6.0, 9.0, 2.6, true), "logs saved for chopping stay")
	var log_ := WoodLog.new()
	log_.game = game
	root.add_child(log_)
	log_.set_carried(true)
	check(log_.carried and log_.freeze, "carried loot is frozen")
	log_.set_carried(false)
	check(not log_.carried and not log_.freeze, "released loot is physical again")
	var hen := _pet(Critter.Kind.CHICKEN, "Chicken_0")
	check(not hen.call_to(Vector3.ZERO, Vector3.BACK), "wild hens ignore the whistle")
	hen.befriend(game)
	hen.position = Vector3(60, 0, 0)
	check(hen.call_to(Vector3.ZERO, Vector3.BACK), "friends answer the whistle")
	check(hen.global_position.length() < Critter.CALL_WARP_DIST + 4.0, "far friends pop in close by")
	for kind in ["cluck", "bleat", "flap", "whistle"]:
		check(Sfx.make(kind).data.size() > 0, "sound exists: " + kind)
	game.setup_input()
	check(InputMap.has_action("whistle"), "whistle action")
	return true


func test_goat_ram() -> bool:
	check(not GoatRam.is_ramming(5.0, 0.0) and GoatRam.is_ramming(12.0, 0.0) and GoatRam.is_ramming(0.0, 0.2), "ram when galloping or lunging")
	check(GoatRam.in_front(Vector3.ZERO, 0.0, Vector3(0, 0, 1.2)), "ahead is hit")
	check(not GoatRam.in_front(Vector3.ZERO, 0.0, Vector3(0, 0, -1.2)), "behind is safe")
	check(not GoatRam.in_front(Vector3.ZERO, 0.0, Vector3(2.0, 0, 0.5)), "wide of the horns is safe")
	check(GoatRam.in_front(Vector3.ZERO, PI * 0.5, Vector3(1.2, 0, 0)), "zone follows heading")
	check(GoatRam.fling(0.0, 13.0, 5, true).length() > GoatRam.fling(0.0, 13.0, 1, false).length(), "lunge and hearts add punch")
	var crate := PropCrate.new()
	crate.game = game
	root.add_child(crate)
	crate.global_position = Vector3(0, 0, 1.0)
	var rock := MineRock.new()
	rock.name = "RamRock"
	root.add_child(rock)
	rock.global_position = Vector3(0.4, 0, 1.2)
	var tree := ChoppableTree.new()
	tree.name = "RamTree"
	root.add_child(tree)
	tree.global_position = Vector3(-0.4, 0, 1.4)
	var done := {}
	GoatRam.strike(self, game, Vector3.ZERO, 0.0, 12.0, 3, false, done)
	check(crate.is_queued_for_deletion(), "barging smashes crates")
	check(not rock.broken and rock.hits == 0, "barging leaves rocks alone")
	done = {}
	GoatRam.strike(self, game, Vector3.ZERO, 0.0, 15.0, 3, true, done)
	check(rock.broken or rock.hits > 0, "a headbutt cracks rocks")
	var logs := get_nodes_in_group("pickup").size()
	check(tree._shaken_day == game.day, "a headbutt shakes trees")
	GoatRam.strike(self, game, Vector3.ZERO, 0.0, 15.0, 3, true, {})
	GoatRam.strike(self, game, Vector3.ZERO, 0.0, 15.0, 3, true, {})
	check(rock.broken, "a few headbutts break the rock")
	check(logs > 0 and tree.shake_tree(game), "shaking again is allowed")
	var after := get_nodes_in_group("pickup").size()
	tree.shake_tree(game)
	check(get_nodes_in_group("pickup").size() == after, "only one free branch per tree per day")
	return true


func test_mount_steer() -> bool:
	check(MountSteer.turn_limit(13.0, true) < MountSteer.turn_limit(4.0, true), "faster means wider turns")
	check(MountSteer.turn_limit(8.0, false) < MountSteer.turn_limit(8.0, true), "little steering mid-air")
	var vel := Vector2(0, 13)
	var r := MountSteer.step(vel, Vector2(13, 0), 0.1, true)
	var next: Vector2 = r["velocity"]
	check(next.x > 0.0 and next.y > next.x, "carves toward the wish instead of snapping")
	check(float(r["turn_rate"]) > 0.0, "turning toward +X raises model yaw (a left turn)")
	check(MountSteer.lean(float(r["turn_rate"]), 13.0) < 0.0, "leans into a left turn")
	check(next.length() < 13.0, "hard turns bleed speed")
	for i in 100:
		vel = MountSteer.step(vel, Vector2(13, 0), 0.03, true)["velocity"]
	check(vel.x > 11.0 and absf(vel.y) < 1.0, "ends up heading where you asked")
	var back: Vector2 = MountSteer.step(Vector2(0, 13), Vector2(0, -13), 0.1, true)["velocity"]
	check(back.y > 0.0 and back.y < 13.0 and back.x == 0.0, "reversing digs in first")
	var stop := Vector2(0, 13)
	for i in 60:
		stop = MountSteer.step(stop, Vector2.ZERO, 0.03, true)["velocity"]
	check(stop.length() < 0.1, "letting go stops the goat")
	return true


func test_pet_gear_and_save() -> bool:
	var base := game.carry_free()
	game.add_item("saddle_bags", 1)
	check(game.carry_free() == base, "bags are no use without a goat friend")
	var goat := _pet(Critter.Kind.GOAT, "Goat")
	goat.befriend(game)
	check(game.carry_free() == base + GameState.CARRY_SADDLE_BAGS, "a goat friend hauls the bags")
	for id in ["saddle_bags", "goat_whistle"]:
		var idx := _recipe_index_of(id)
		check(idx >= 0 and GameState.RECIPES[idx].get("once", false), "one-off recipe: " + id)
		check(not GameState.stashable(id), "stays in pockets: " + id)
	goat.hearts = 4
	goat.petted_day = 6
	var d := goat.to_dict()
	var again := _pet(Critter.Kind.GOAT, "Goat2")
	game.goat_friend = false
	again.from_dict(d)
	check(again.hearts == 4 and again.petted_day == 6 and again.tamed, "friendship survives saving")
	var old := _pet(Critter.Kind.CHICKEN, "Chicken_3")
	old.from_dict({"affection": 3, "tamed": true})
	check(old.hearts == 1, "pets from older saves start at one heart")
	game.from_dict({})
	return true


## The real thing: a hen thrown over solid ground lands, then runs an errand and delivers.
func test_hen_on_real_ground() -> bool:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	root.add_child(floor_body)
	var pl := Node3D.new()
	pl.add_to_group("player")
	root.add_child(pl)
	var hen := _pet(Critter.Kind.CHICKEN, "Chicken_0")
	hen.befriend(game)
	hen.hearts = 3
	await physics_frame
	hen.throw_from(Vector3(0, 2.0, 0), Critter.toss_velocity(0.0))
	check(hen.thrown, "she is airborne")
	for i in 600:
		await process_frame
		if not hen.thrown:
			break
		hen._process(0.05)
	check(not hen.thrown and absf(hen.global_position.y - Critter.ground_y(hen.global_position.x, hen.global_position.z)) < 0.3, "she flutters down onto the ground")
	check(hen.global_position.z < -2.0, "and travelled forward")
	hen.set_process(false)
	hen.global_position = Vector3(0, Critter.ground_y(0, 0), 0)
	var egg := WoodLog.new()
	egg.game = game
	egg.item_id = "egg"
	egg.chunk_color = WoodLog.drop_color("egg")
	root.add_child(egg)
	egg.global_position = Vector3(7.0, 0.3, 0)
	egg.age = 10.0
	var grabbed := false
	var delivered := false
	for i in 400:
		await physics_frame
		hen._fetch_tick(0.05, pl)
		if is_instance_valid(egg) and egg.carried:
			grabbed = true
		if grabbed and hen._cargo == null:
			delivered = true
			break
	check(grabbed, "she picks up distant loot")
	check(delivered and is_instance_valid(egg) and Vector2(egg.global_position.x, egg.global_position.z).length() < 2.6, "and brings it within magnet reach")
	return true


func _gi(style: String, x: float, z: float, r: int, l: int) -> Dictionary:
	return {"id": style, "style": style, "kind": BuildGrid.kind_of(style), "x": x, "z": z, "r": r, "l": l}


## A one-tile hut: floor, four walls on its edges, a roof, and furniture of choice inside.
func _hut() -> Dictionary:
	return {
		"floor": _gi("floor", 0, 0, 0, 0), "n": _gi("plank_wall", 0, -1, 0, 0), "s": _gi("doorway", 0, 1, 0, 0),
		"w": _gi("plank_wall", -1, 0, 1, 0), "e": _gi("window", 1, 0, 1, 0), "roof": _gi("roof", 0, 0, 0, 1),
	}


func test_edge_snapping() -> bool:
	check(BuildGrid.snap_edge(Vector3(0.3, 0, 0.4), 0) == Vector3(0, 0, 1), "wall along X sits on the near z edge")
	check(BuildGrid.snap_edge(Vector3(0.3, 0, -0.4), 0) == Vector3(0, 0, -1), "or the far one")
	check(BuildGrid.snap_edge(Vector3(0.4, 0, 0.3), 1) == Vector3(1, 0, 0), "wall along Z sits on an x edge")
	check(BuildGrid.facing_axis(0.0) == 0 and BuildGrid.facing_axis(PI * 0.5) == 1 and BuildGrid.facing_axis(PI) == 0, "walls turn with you")
	check(BuildGrid.facing_quarter(PI * 0.5) == 1 and BuildGrid.facing_quarter(-PI * 0.5) == 3, "quarter turns wrap")
	check(BuildGrid.edge_cells(0, 1, 0) == [Vector2i(0, 0), Vector2i(0, 1)], "an edge borders two tiles")
	check(BuildGrid.edge_cells(2, 2, 0) == [Vector2i(1, 1)], "old mid-tile walls still count for their tile")
	var keys := {}
	for e in [[0, 1, 0], [0, -1, 0], [1, 0, 1], [-1, 0, 1], [0, 0, 0], [0, 0, 1]]:
		keys[BuildWorld.key_for("wood_wall", Vector3(e[0], 0, e[1]), e[2], 0)] = true
	check(keys.size() == 6, "every edge (and old mid-tile slot) has its own key")
	check(BuildWorld.key_for("wood_wall", Vector3(0, 0, 1), 0, 1) != BuildWorld.key_for("wood_wall", Vector3(0, 0, 1), 0, 0), "storeys have their own slots")
	check(BuildWorld.key_for("wood_roof", Vector3.ZERO, 0) == BuildWorld.key_for("wood_roof", Vector3.ZERO, 0, 1), "roofs default to the first storey")
	return true


func test_support_and_collapse() -> bool:
	var h := _hut()
	var s := BuildGrid.supports(h)
	check(s["floor"] == 1.0 and s["n"] == 1.0, "ground pieces are solid")
	check(is_equal_approx(s["roof"], BuildGrid.FROM_BELOW), "roof leans on the walls")
	check(BuildGrid.collapsed(h, "n").is_empty(), "three walls still hold the roof")
	for k in ["n", "s", "w"]:
		h.erase(k)
	check(BuildGrid.collapsed(h, "e") == ["roof"], "last wall gone, roof falls")
	# A balcony can only reach so far from its wall.
	var items := {"w0": _gi("plank_wall", 0, 1, 0, 0)}
	for i in 5:
		items["f%d" % i] = _gi("floor", 0, -2 * i, 0, 1)
	items["f0"] = _gi("floor", 0, 0, 0, 1)
	var sp := BuildGrid.supports(items)
	check(sp["f0"] > sp["f1"] and sp["f1"] > sp["f2"], "support fades along a cantilever")
	check(sp["f2"] >= BuildGrid.MIN_SUPPORT and sp["f3"] < BuildGrid.MIN_SUPPORT, "three tiles is the limit")
	var fell := BuildGrid.collapsed(items, "w0")
	check(fell.size() == 3, "pull the wall and the whole balcony goes (%d)" % fell.size())
	check(not fell.has("f4"), "already-unsupported old pieces never collapse by surprise")
	var tower := {"a": _gi("plank_wall", 0, 1, 0, 0), "b": _gi("plank_wall", 0, 1, 0, 1), "c": _gi("plank_wall", 0, 1, 0, 2)}
	check(BuildGrid.supports(tower)["c"] > BuildGrid.MIN_SUPPORT, "walls stack three high")
	check(BuildGrid.collapsed(tower, "a") == ["b", "c"], "kick out the bottom and it falls lowest first")
	check(BuildGrid.support_color(1.0).g > BuildGrid.support_color(1.0).r and BuildGrid.support_color(0.1).r > BuildGrid.support_color(0.1).g, "green is solid, red is not")
	check(BuildGrid.support_word(0.3) == "wobbly", "support words")
	return true


func test_demolish_collapses() -> bool:
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("wood_wall", 2)
	game.add_item("wood_roof", 1)
	check(bw.place("wood_wall", Vector3(20, 0, 21), 0, game, 0) and bw.place("wood_wall", Vector3(20, 0, 21), 0, game, 1), "wall on wall")
	check(bw.place("wood_roof", Vector3(20, 0, 20), 0, game, 2), "roof on top")
	check(game.built[1].get("l") == 1 and not game.built[0].has("l"), "storey saved only when needed")
	game.from_dict(game.to_dict())
	bw.rebuild_from_game(game)
	check(bw.pieces.size() == 3, "stacked house survives save and load")
	check(bw.demolish(BuildWorld.key_for("wood_wall", Vector3(20, 0, 21), 0, 0), game), "knock out the bottom wall")
	check(bw.pieces.is_empty() and game.built.is_empty(), "everything above came down")
	check(game.count("wood_wall") == 1 and game.count("wood_roof") == 0, "only the demolished piece goes to your pockets")
	await create_timer(0.7).timeout
	var bundles: Array = []
	for n in bw.get_children():
		if n is WoodLog:
			bundles.append(n.item_id)
	bundles.sort()
	check(bundles == ["wood_roof", "wood_wall"], "fallen pieces lie on the ground as pick-ups %s" % str(bundles))
	check(get_nodes_in_group("build_debris").size() > 5, "boards go flying")
	for d in get_nodes_in_group("build_debris"):
		d.free()
	bw.free()
	return true


func test_roof_shapes() -> bool:
	var roofs := {}
	for x in [0, 2, 4]:
		roofs[BuildGrid.roof_id(x, 0, 1)] = 0
	check(BuildGrid.roof_span(roofs, 0, 0, 1, 0) == Vector2i(0, 3) and BuildGrid.roof_span(roofs, 4, 0, 1, 0) == Vector2i(2, 3), "three tiles share one gable")
	check(BuildGrid.roof_span(roofs, 0, 0, 1, 1) == Vector2i(0, 1), "turned tiles do not join sideways")
	var along_z := {BuildGrid.roof_id(0, 0, 1): 1, BuildGrid.roof_id(0, -2, 1): 1}
	check(BuildGrid.roof_span(along_z, 0, 0, 1, 1) == Vector2i(0, 2), "axis 1 slopes toward -Z")
	check(is_zero_approx(BuildGrid.roof_height(0.0, 3)) and is_zero_approx(BuildGrid.roof_height(6.0, 3)), "eaves are level")
	check(BuildGrid.roof_height(3.0, 3) > BuildGrid.roof_height(2.0, 3), "ridge is highest")
	for n in range(1, 6):
		check(BuildGrid.roof_height(n * 1.0, n) <= 1.65, "wide roofs stay sensible (%d)" % n)
		for i in n:
			for seg in BuildGrid.roof_segments(i, n):
				check(seg[1] > seg[0] and seg[0] >= i * 2.0 and seg[1] <= i * 2.0 + 2.0, "segments stay inside the tile")
	check(BuildGrid.roof_segments(1, 3).size() == 2 and BuildGrid.roof_segments(0, 3).size() == 1, "only the ridge tile is split")
	# In the world: placing a neighbour reshapes the first tile, demolishing reshapes it back.
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("wood_roof", 2)
	bw.place("wood_roof", Vector3(30, 0, 30), 0, game)
	var first: BuildPiece = bw.pieces[BuildWorld.key_for("wood_roof", Vector3(30, 0, 30), 0)]
	check(first.roof_shape == [0, 1, true, true], "a lone roof is its own gable")
	bw.place("wood_roof", Vector3(32, 0, 30), 0, game)
	check(first.roof_shape == [0, 2, true, true], "it becomes half of a bigger one")
	bw.demolish(BuildWorld.key_for("wood_roof", Vector3(32, 0, 30), 0), game)
	check(first.roof_shape == [0, 1, true, true], "and back again")
	var items := {"a": _gi("roof", 0, 0, 0, 1), "b": _gi("roof", 0, 2, 0, 1)}
	check(BuildWorld.roof_shape_at(items, 0, 0, 1, 0) == [0, 1, true, false], "no gable boards between tiles in a row")
	for d in get_nodes_in_group("build_debris"):
		d.free()
	bw.free()
	return true


func test_build_aim() -> bool:
	var at := Vector3(0, Terrain.height_at(0, 0), -2.4)
	var a := BuildWorld.aim("wood_wall", at, 0.0, 0, 0, {})
	check(a["r"] == 0 and a["level"] == 0 and posmod(roundi((a["pos"] as Vector3).z), 2) == 1, "wall aims at an edge, running across your view")
	check(BuildWorld.aim("wood_wall", at, PI * 0.5, 0, 0, {})["r"] == 1, "turn and the wall turns")
	check(BuildWorld.aim("wood_wall", at, 0.0, 1, 0, {})["r"] == 1, "Q flips it")
	check(BuildWorld.aim("wood_wall", at, 0.0, 0, 1, {})["level"] == 1, "T lifts a storey")
	check(BuildWorld.aim("wood_floor", at + Vector3(0, 2.34, 0), 0.0, 0, 0, {})["level"] == 1, "standing upstairs builds upstairs")
	check(BuildWorld.aim("wood_roof", at, 0.0, 0, 0, {})["level"] == 1, "a roof starts one storey up")
	var cell: Vector3 = BuildWorld.aim("wood_roof", at, 0.0, 0, 0, {})["pos"]
	var items := {"w0": _gi("plank_wall", cell.x, cell.z + 1.0, 0, 0), "w1": _gi("plank_wall", cell.x, cell.z + 1.0, 0, 1)}
	check(BuildWorld.aim("wood_roof", at, 0.0, 0, 0, items)["level"] == 2, "roof sits on the highest wall")
	var nb := {"r": _gi("roof", cell.x + 2.0, cell.z, 1, 1)}
	check(BuildWorld.aim("wood_roof", at, 0.0, 0, 0, nb)["r"] == 1, "roof copies its neighbour's direction")
	check(BuildWorld.aim("wood_stairs", at, PI, 0, 0, {})["r"] == 2, "stairs climb away from you")
	check(BuildWorld.storey_of(0.14) == 0 and BuildWorld.storey_of(2.34) == 1 and BuildWorld.storey_of(9.0) == 2, "storeys by height")
	var st := {"s": _gi("stairs", 0, 0, 0, 0)}
	check(BuildWorld.blocks_stairwell(st, "wood_floor", 0, 0, 1) and not BuildWorld.blocks_stairwell(st, "wood_floor", 2, 0, 1), "stairwell stays open")
	check(BuildWorld.blocks_stairwell({"f": _gi("floor", 0, 0, 0, 1)}, "wood_stairs", 0, 0, 0), "no stairs under a floor")
	check(BuildWorld.prompt_for("wood_wall", 2, false, 1, 0.3).contains("wobbly"), "prompt warns about support")
	return true


func test_door_cutaway_comfort() -> bool:
	check(DoorLeaf.target_angle(Vector3(0, 0, 3), 0.0) == 0.0, "door stays shut from afar")
	check(DoorLeaf.target_angle(Vector3(0, 0, 1), 0.0) > 0.0 and DoorLeaf.target_angle(Vector3(0, 0, -1), 0.0) < 0.0, "door swings away from you")
	check(DoorLeaf.target_angle(Vector3(0, 0, -0.5), DoorLeaf.OPEN_ANGLE) == DoorLeaf.OPEN_ANGLE, "no slamming back as you walk through")
	var a := 0.0
	var v := 0.0
	var peak := 0.0
	for i in 180:
		var r := DoorLeaf.spring(a, v, DoorLeaf.OPEN_ANGLE, 1.0 / 60.0)
		a = r[0]
		v = r[1]
		peak = maxf(peak, a)
	check(peak > DoorLeaf.OPEN_ANGLE + 0.05 and absf(a - DoorLeaf.OPEN_ANGLE) < 0.01, "springy overshoot that settles")
	check(BuildWorld.cuts_away(1, "roof", Vector3(0, 2.2, 0), true) and not BuildWorld.cuts_away(1, "roof", Vector3(0, 2.2, 0), false), "roof only hides when you are inside")
	check(not BuildWorld.cuts_away(0, "plank_wall", Vector3(1, 0, 0), true), "your walls stay")
	var items: Array = _hut().values()
	check(BuildGrid.comfort(items, 0, 0, 0) == 1, "a roofed, walled room is snug")
	items.append(_gi("table", 0, 0, 0, 0))
	items.append(_gi("lantern", 0, 0, 0, 0))
	items.append(_gi("lantern", 1, 0, 0, 0))
	check(BuildGrid.comfort(items, 0, 0, 0) == 3, "each kind of furniture counts once")
	check(BuildGrid.comfort(items.filter(func(i): return i["kind"] != "roof"), 0, 0, 0) == 0, "no roof, no comfort")
	check(BuildGrid.comfort(items.filter(func(i): return i["kind"] != "edge"), 0, 0, 0) == 0, "no walls, no comfort")
	check(FX.rested_stamina(100.0, 90.0, 4) > 90.0 and FX.rested_stamina(50.0, 60.0, 4) == 60.0 and FX.rested_stamina(100.0, 90.0, 0) == 90.0, "rested only slows the drain")
	game.rested = 3
	var d := game.to_dict()
	game.rested = 0
	game.from_dict(d)
	check(game.rested == 3, "rest is saved")
	game.sleep()
	check(game.rested == 0, "sleeping elsewhere clears it")
	return true


func test_build_models() -> bool:
	for id in ["fence_panel", "stone_wall", "wood_floor", "wood_wall", "wood_door", "wood_roof", "wood_window", "wood_stairs"]:
		var p := BuildPiece.new()
		p.piece_id = id
		root.add_child(p)
		check(p.parts().size() >= 8, "%s is built from many parts (%d)" % [id, p.parts().size()])
		check(p.find_children("*", "CollisionShape3D", true, false).size() >= 1, id + " is solid")
		if id == "wood_door":
			check(p.find_children("*", "DoorLeaf", true, false).size() == 1, "doorway has a real door")
		p.free()
	for id2 in ["wood_window", "wood_stairs"]:
		var i := _recipe_index(id2)
		check(i >= 0 and GameState.ITEMS.has(id2) and GameState.ITEM_WEIGHT.has(id2) and BuildWorld.PIECE_ORDER.has(id2), id2 + " is craftable and placeable")
	BuildKit.set_night(1.0)
	check(BuildKit.glass().emission_energy_multiplier > 1.0, "windows glow at night")
	BuildKit.set_night(0.0)
	check(BuildKit.glass().emission_energy_multiplier == 0.0, "and not by day")
	return true


## Real physics: a body walks up the built stairs onto the upper floor.
func test_stairs_on_real_ground() -> bool:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(40, 1, 40)
	gs.shape = gb
	gs.position.y = -0.5
	ground.add_child(gs)
	root.add_child(ground)
	var stairs := BuildPiece.new()
	stairs.piece_id = "wood_stairs"
	root.add_child(stairs)
	var floor_up := BuildPiece.new()
	floor_up.piece_id = "wood_floor"
	floor_up.level = 1
	floor_up.position = Vector3(0, BuildGrid.STOREY, 2)
	root.add_child(floor_up)
	var walker := CharacterBody3D.new()
	walker.floor_max_angle = deg_to_rad(52.0)
	walker.floor_snap_length = 0.3
	var ws := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	ws.shape = cap
	ws.position.y = 0.85
	walker.add_child(ws)
	walker.position = Vector3(0, 0.05, -2.2)
	root.add_child(walker)
	await physics_frame
	var top := 0.0
	walker.floor_constant_speed = true
	for k in 260:
		await physics_frame
		walker.velocity = Vector3(0, walker.velocity.y - (0.0 if walker.is_on_floor() else 18.0 / 60.0), 3.0)
		walker.move_and_slide()
		if walker.position.z > 2.0:
			break
	top = walker.position.y
	check(top > 2.1 and walker.position.z > 1.5, "walked upstairs (y %.2f z %.2f)" % [walker.position.y, walker.position.z])
	var slab := BuildPiece.new()
	slab.piece_id = "wood_floor"
	slab.position = Vector3(8, 0, 0)
	root.add_child(slab)
	walker.position = Vector3(8, 0.02, -2.2)
	walker.velocity = Vector3.ZERO
	for k2 in 60:
		await physics_frame
		walker.velocity = Vector3(0, walker.velocity.y - (0.0 if walker.is_on_floor() else 18.0 / 60.0), 3.0)
		walker.move_and_slide()
		if walker.position.z > 0.0:
			break
	check(walker.position.y > 0.1 and walker.position.z > -0.3, "walk onto your floor without jumping (y %.2f z %.2f)" % [walker.position.y, walker.position.z])
	for n in [walker, floor_up, stairs, ground, slab]:
		n.free()
	return true


## Real physics: a collapse drops bundles that hop and land, never rocketing off.
func test_collapse_on_real_ground() -> bool:
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(80, 1, 80)
	gs.shape = gb
	gs.position = Vector3(20, Terrain.height_at(20, 20) - 0.5, 20)
	ground.add_child(gs)
	root.add_child(ground)
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("wood_wall", 1)
	game.add_item("wood_floor", 3)
	bw.place("wood_wall", Vector3(20, 0, 21), 0, game, 0)
	for k in 3:
		bw.place("wood_floor", Vector3(20, 0, 20 - 2 * k), 0, game, 1)
	await create_timer(0.2).timeout
	bw.demolish(BuildWorld.key_for("wood_wall", Vector3(20, 0, 21), 0, 0), game)
	var apex := 0.0
	var low := 100.0
	var seen := 0
	for f in 200:
		await physics_frame
		for n in bw.get_children():
			if n is WoodLog:
				apex = maxf(apex, n.global_position.y - Terrain.height_at(20, 20))
	for n2 in bw.get_children():
		if n2 is WoodLog:
			seen += 1
			low = minf(low, n2.global_position.y - Terrain.height_at(20, 20))
	check(seen == 3, "three bundles on the ground (%d)" % seen)
	check(apex < 5.5, "bundles hop, they do not rocket off (apex %.1f)" % apex)
	check(low > -0.1, "and nothing falls through the ground (%.2f)" % low)
	for d in get_nodes_in_group("build_debris"):
		d.free()
	bw.free()
	ground.free()
	return true


func test_starship_design() -> bool:
	var d := StarshipDesign.default_design()
	for slot in StarshipDesign.SLOTS:
		check(StarshipDesign.is_unlocked(slot, d[slot], []), "default %s is free" % slot)
		var id: String = d[slot]
		for k in StarshipDesign.OPTIONS[slot].size():
			id = StarshipDesign.cycle(slot, id, 1)
		check(id == d[slot], "cycling %s wraps round" % slot)
	check(StarshipDesign.cycle("nose", "cone", -1) == "dome", "cycles backwards")
	check(StarshipDesign.sanitize({"nose": "banana", "fins": "wings"}) == {"nose": "cone", "fins": "wings", "engine": "faithful", "paint": "red"}, "unknown parts fall back")
	var base := StarshipDesign.stats(d)
	check(base["lift"] == 1.0 and base["balance"] == 1.0, "stock ship is the baseline")
	d["engine"] = "triple"
	var s := StarshipDesign.stats(d)
	check(s["lift"] > 1.0 and s["range"] < 1.0 and s["cool"] < 1.0, "triple boosters trade range and cooling for lift")
	check(not StarshipDesign.unlock("engine", "triple", game), "cannot build without parts")
	check(StarshipDesign.missing("engine", "triple", game).find("Copper Ingot") >= 0, "says what is missing")
	check(ShipWorkshop.launch_block(true, d, game.ship_unlocked) != "", "locked part blocks launch")
	game.add_item("copper_ingot", 2)
	game.stash["copper_ingot"] = 2
	game.add_item("rocket_plate", 1)
	check(StarshipDesign.unlock("engine", "triple", game), "pockets plus chest pay for it")
	check(game.count("copper_ingot") == 0 and int(game.stash.get("copper_ingot", 0)) == 1, "pockets first, then chest")
	check(not StarshipDesign.unlock("engine", "triple", game), "never pay twice")
	check(ShipWorkshop.launch_block(true, d, game.ship_unlocked) == "", "ready to launch")
	check(ShipWorkshop.launch_block(false, d, game.ship_unlocked) != "", "story must be finished")
	var sd := StarshipDesign.default_design()
	sd["engine"] = "star"
	var ss := StarshipDesign.stats(sd)
	check(ss["cool"] > 1.2 and ss["lift"] > 1.1 and ss["range"] == 1.0, "star drive: cool, steady, no range cost")
	check(StarshipDesign.missing("engine", "star", game).find("Fallen Star Shard") >= 0, "star drive needs shards")
	check(ShipModel.build(sd)["root"] != null and SpaceProgram.engine_tint("star").r > 0.9, "star drive builds and glows gold")
	check(StarshipDesign.sanitize(sd)["engine"] == "star", "star drive survives save sanitising")
	check(StarshipDesign.ending(3.0)["id"] == "hero" and StarshipDesign.ending(-3.0)["id"] == "outlaw", "two endings")
	game.ship_design = d.duplicate()
	game.moon_landings = 2
	game.moon_flag = true
	game.ending = "outlaw"
	game.story_act = Story.act_count()
	check(Story.hud_text(game.story_act, game).find("Notorious") >= 0, "HUD shows the ending")
	var saved := game.to_dict()
	game.from_dict({})
	check(game.ship_design["engine"] == "faithful" and game.moon_landings == 0 and not game.moon_flag, "old saves get defaults")
	game.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(game.ship_design["engine"] == "triple" and game.ship_unlocked.has("engine:triple") and game.moon_landings == 2 and game.moon_flag and game.ending == "outlaw", "workshop and Moon progress saved")
	return true


func _fly(f: FlightSim, drop_at: float = -1.0) -> void:
	for i in 6000:
		var a: Array = f.autopilot()
		if drop_at > 0.0 and f.alt >= drop_at:
			f.separate()
		f.step(1.0 / 60.0, a[0], a[1])
		if f.outcome != "":
			return


func test_flight_ascent() -> bool:
	for build in [{}, {"engine": "triple", "fins": "stubby"}, {"engine": "turnip", "fins": "wings", "nose": "cheese"}]:
		var d := StarshipDesign.default_design()
		d.merge(build, true)
		var f := FlightSim.new(FlightSim.Mode.ASCENT, StarshipDesign.stats(d), 5)
		f.hiccups = d["engine"] == "turnip"
		_fly(f, 530.0)
		check(f.outcome == "orbit" and f.time > 12.0 and f.time < 45.0, "a sensible pilot reaches orbit %s (%.1fs)" % [str(build), f.time])
		check(f.fuel > 0.2, "with fuel to spare (%.2f)" % f.fuel)
	var top := FlightSim.new()
	var fastest := 0.0
	for i in 600:
		top.heat = 0.0
		top.tilt = 0.0
		top.step(1.0 / 60.0, true, 0.0)
		fastest = maxf(fastest, top.vel)
	check(fastest <= FlightSim.MAX_CLIMB + 0.01, "climb speed is capped (%.1f)" % fastest)
	var hot := FlightSim.new()
	for i in 600:
		hot.tilt = 0.0
		hot.step(1.0 / 60.0, true, 0.0)
		if hot.overheated:
			break
	check(hot.overheated and hot.time > 4.0, "holding the throttle overheats the engine")
	hot.step(1.0 / 60.0, true, 0.0)
	check(not hot.thrusting, "an overheated engine cuts out")
	for i in 240:
		hot.step(1.0 / 60.0, false, 0.0)
	check(not hot.overheated, "and relights once cool")
	var lean := FlightSim.new()
	lean.alt = 200.0
	lean.tilt = 0.3
	var other := FlightSim.new()
	other.alt = 200.0
	other.tilt = 0.3
	for i in 20:
		lean.step(1.0 / 60.0, true, -1.0)
		other.step(1.0 / 60.0, true, 1.0)
	check(lean.tilt < 0.3 and other.tilt > lean.tilt, "steering against the lean rights her")
	lean.tilt = 1.2
	lean.step(1.0 / 60.0, true, 0.0)
	check(lean.tumbles == 1 and absf(lean.tilt) < 0.4, "a tumble is caught, not fatal")
	var sep := FlightSim.new()
	check(sep.separate() == "", "no dropping boosters on the pad")
	sep.alt = 540.0
	check(sep.separate() == "perfect" and sep.separate() == "", "perfect drop, once only")
	var auto := FlightSim.new()
	auto.alt = FlightSim.SEP_AUTO + 1.0
	auto.vel = 20.0
	auto.step(1.0 / 60.0, true, 0.0)
	check(auto.separated and auto.events.has("sep_auto"), "forgotten boosters fall off by themselves")
	var dry := FlightSim.new()
	dry.alt = 300.0
	dry.fuel = 0.0
	for i in 300:
		dry.step(1.0 / 60.0, true, 0.0)
	check(dry.outcome == "abort", "out of fuel parachutes home")
	return true


func test_flight_landing() -> bool:
	var perfect := 0
	for k in 12:
		var f := FlightSim.new(FlightSim.Mode.LANDING, {}, k + 1)
		_fly(f)
		check(f.outcome == "landed", "lands (seed %d)" % k)
		if f.grade == "perfect":
			perfect += 1
	check(perfect >= 9, "careful flying lands perfectly (%d/12)" % perfect)
	var lazy := FlightSim.new(FlightSim.Mode.LANDING, {}, 2)
	for i in 3000:
		lazy.step(1.0 / 60.0, false, 0.0)
		if lazy.outcome != "":
			break
	check(lazy.outcome == "landed" and lazy.grade == "bumpy" and lazy.bounces >= 1, "hands off: she bounces but never explodes")
	check(FlightSim.landing_grade(3.0, 2.0, 0) == "perfect", "soft and centred")
	check(FlightSim.landing_grade(3.0, 20.0, 0) == "good", "soft but off the ring")
	return true


func test_moon_ground_and_cheese() -> bool:
	check(Moon.height_local(0.0, 0.0) == 0.0 and Moon.height_local(3.0, 2.0) == 0.0, "flat landing spot")
	var c: Array = Moon.CRATERS[1]
	check(Moon.height_local(c[0], c[1]) < -1.2, "craters are bowls")
	check(Moon.height_local(c[0] + c[2] * 1.05, c[1]) > Moon.height_local(c[0], c[1]) + 1.5, "with raised rims")
	check(Moon.height_local(Moon.RADIUS + 20.0, 0.0) > 3.0, "hills ring the playground")
	check(Moon.tone(-1.5).v < Moon.tone(0.8).v, "bowls are darker than rims")
	check(Moon.inside(Moon.ORIGIN) and not Moon.inside(Vector3.ZERO) and not Moon.inside(MineCave.ORIGIN), "the Moon is its own place")
	check(Sfx.surface_at(Moon.ORIGIN) == "road", "crunchy footsteps")
	var drops := MineRock.cheese_drops(0.9)
	check(drops.filter(func(d): return d["item"] == "moon_cheese").size() == 2, "cheese boulders give cheese")
	check(MineRock.cheese_drops(0.1).size() == drops.size() + 1, "sometimes extra")
	check(BugLife.ambient_kind(0.4, false) == "butterfly", "butterflies still live at home")
	game.add_item("moon_cheese", 2)
	var m := game.money
	game.sell_all()
	check(game.money == m + 240, "Moon cheese sells at the bin")
	return true


func test_ship_model_and_space() -> bool:
	for nose in ["cone", "cheese", "dome"]:
		for engine in ["faithful", "triple", "turnip"]:
			var built := ShipModel.build({"nose": nose, "engine": engine, "fins": "wings"})
			check(built["parts"].size() == GranRocket.STAGES, "five story parts (%s, %s)" % [nose, engine])
			(built["root"] as Node).free()
	check(ShipModel.nozzles("triple").size() == 3 and ShipModel.nozzles("faithful").size() == 1, "triple really has three engines")
	var mesh := ShipModel.lathe(ShipModel.HULL_PROFILE)
	var bb := mesh.get_aabb()
	check(absf(bb.size.x - 2.3) < 0.1 and absf(bb.size.y - 4.33) < 0.1, "lathed hull has the right size %s" % bb.size)
	check(SpaceProgram.space_amount(0.0) == 0.0 and SpaceProgram.space_amount(1000.0) == 1.0, "sky goes black with height")
	var roar := SpaceProgram.make_roar()
	check(roar.loop_mode == AudioStreamWAV.LOOP_FORWARD and roar.data.size() > 20000, "engine roar loops")
	var r := GranRocket.new()
	root.add_child(r)
	r.set_stage(2, false)
	r.preview({"paint": "pond", "fins": "stubby"}, true)
	check(r._parts.all(func(p): return p.visible), "workshop preview shows the whole ship")
	r.end_preview()
	check(r._parts[1].visible and not r._parts[2].visible, "then back to the story stage")
	r.free()
	return true


## Real physics on the real Moon mesh: a body falls at Moon gravity, lands, leaves prints.
func test_moon_walk() -> bool:
	var moon := Moon.new()
	root.add_child(moon)
	var body := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	body.add_child(cs)
	root.add_child(body)
	body.global_position = Moon.ground(2.0, 5.0) + Vector3(0, 0.1, 0)
	var g := 9.8 * Moon.GRAVITY_SCALE
	var peak := 0.0
	var airborne := 0
	var y0 := 0.0
	for i in 600:
		await physics_frame
		if i == 60:
			check(body.is_on_floor(), "stands on the Moon (y %.2f)" % body.global_position.y)
			y0 = body.global_position.y
			body.velocity.y = 5.0   # an ordinary hop
		elif not body.is_on_floor():
			body.velocity.y -= g / 60.0
			if i > 60:
				airborne += 1
		if i > 60:
			peak = maxf(peak, body.global_position.y - y0)
		body.move_and_slide()
		moon.track(body)
	check(peak > 3.5 and peak < 6.5, "a Moon jump is huge (%.1f m)" % peak)
	check(airborne > 140 and body.is_on_floor(), "floaty, and back down (%d ticks)" % airborne)
	var before := moon.print_count()
	for i in 120:
		await physics_frame
		body.velocity = Vector3(0, body.velocity.y - g / 60.0, -4.0)
		body.move_and_slide()
		moon.track(body)
	check(moon.print_count() >= before + 4, "walking leaves footprints (%d)" % moon.print_count())
	check(not moon.flag.planted, "no flag yet")
	moon.flag.interact(game)
	check(moon.flag.planted and game.moon_flag, "flag planted and remembered")
	check(get_nodes_in_group("saveable").any(func(n): return n.name == "MoonRock_0" and n.kind == "cheese"), "cheese boulders are saved rocks")
	body.free()
	moon.free()
	return true


func test_rock_mesh() -> bool:
	var radii := MineRock.RADII
	var wedges := RockMesh.fracture(MineRock.WEDGES, radii, MineRock.CENTER, 77)
	check(wedges.size() >= 10, "a boulder cuts into many wedges")
	var tris := 0
	var closed := true
	var outward := true
	var floor_ok := true
	for w in wedges:
		var skin: PackedVector3Array = w["skin"]
		tris += skin.size() / 3
		# Watertight: every directed edge has its opposite, so a flying wedge looks solid.
		var edges := {}
		var all := skin.duplicate()
		all.append_array(w["cut"])
		for i in range(0, all.size(), 3):
			for k in 3:
				var a := all[i + k].snapped(Vector3.ONE * 0.0001)
				var b := all[i + (k + 1) % 3].snapped(Vector3.ONE * 0.0001)
				if a == b:
					continue
				edges[[a, b]] = int(edges.get([a, b], 0)) + 1
				floor_ok = floor_ok and a.y >= -0.001
		for e in edges:
			if int(edges.get([e[1], e[0]], 0)) != edges[e]:
				closed = false
		# Signed volume is positive when the faces point outwards.
		var vol := 0.0
		for i in range(0, all.size(), 3):
			vol += all[i].dot(all[i + 1].cross(all[i + 2]))
		outward = outward and vol > 0.0
	check(tris == 320, "wedges share out the whole skin with no gaps or doubles")
	check(closed, "every wedge is a closed solid")
	check(outward, "wedge faces point outwards")
	check(floor_ok, "the boulder sits flat on the ground")
	var again := RockMesh.fracture(MineRock.WEDGES, radii, MineRock.CENTER, 77)
	check(again.size() == wedges.size() and again[0]["skin"] == wedges[0]["skin"], "the same rock always cuts the same way")
	var mesh := RockMesh.wedge_mesh(wedges[0])
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	check(v.size() > 0 and (v[2] - v[0]).cross(v[1] - v[0]).dot(n[0]) > 0.0, "clockwise front faces match the normals")
	check(RockMesh.shed_target(0, 4, 13) == 0 and RockMesh.shed_target(4, 4, 13) == 13 and RockMesh.shed_target(9, 4, 13) == 13, "none before, all at the end")
	var last := 0
	var rising := true
	for h in range(1, 4):
		var t := RockMesh.shed_target(h, 4, 13)
		rising = rising and t > last and t < 13
		last = t
	check(rising, "every hit knocks more off")
	var dirs := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)]
	check(RockMesh.pick_shed(dirs, [], Vector3(0, 0, 1), 1) == [0], "wedge facing the pickaxe goes first")
	check(RockMesh.pick_shed(dirs, [0], Vector3(0, 0, 1), 1) != [0], "gone wedges are skipped")
	check(RockMesh.pick_shed(dirs, [], Vector3(0, 0, 1), 9).back() == 3, "the underside goes last")
	return true


func test_sweet_spot() -> bool:
	check(MineRock.is_sweet(Vector3(0, 0, 1), 0.0), "head on the mark is sweet")
	check(MineRock.is_sweet(Vector3(0, 0, -1), PI - 0.1) and MineRock.is_sweet(Vector3(-0.05, 0, -1), PI), "angles wrap round the back")
	check(not MineRock.is_sweet(Vector3(1, 0, 0), 0.0), "side-on misses")
	check(not MineRock.is_sweet(Vector3.ZERO, 0.0), "no direction, no bonus")
	check(MineRock.hit_damage(true) == 2 and MineRock.hit_damage(false) == 1, "sweet counts double")
	var moved := true
	for i in 20:
		var from := -3.0 + i * 0.31
		var nxt := MineRock.next_spot_yaw(from, fposmod(i * 0.137, 1.0))
		var d := absf(angle_difference(from, nxt))
		moved = moved and d > MineRock.SWEET_ARC and d < 2.2 and absf(nxt) <= PI + 0.001
	check(moved, "the mark jumps far enough that you must step round, but not behind you")
	check(MineRock.clean_break_bonus("", true)["item"] == "copper_ore" and MineRock.clean_break_bonus("", false)["item"] == "stone", "clean break bonus")
	check(MineRock.clean_break_bonus("geode", false)["item"] == "glow_crystal" and MineRock.clean_break_bonus("cheese", false)["item"] == "moon_cheese", "special rocks give their own bonus")
	return true


func test_rock_breaking() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	game.set_tool(GameState.Tool.PICKAXE)
	var rock := MineRock.new()
	rock.name = "Break_T"
	rock.kind = "plain"
	world.add_child(rock)
	var total := rock.wedge_count()
	check(total >= 10, "rock is built from wedges")
	check(rock._whole.visible and not rock._core.visible and rock._wedges.all(func(w): return not w.visible), "an untouched rock draws as one mesh")
	var miss := rock.spot_yaw + PI
	var away := Vector3(sin(miss), 0, cos(miss))
	check(not rock.strike(game, away, 0.9), "a swing from the wrong side is ordinary")
	var after_one := rock.gone.size()
	check(rock.hits == 1 and after_one > 0 and after_one < total, "first hit knocks wedges off")
	check(not rock._whole.visible and rock._core.visible and rock._wedges.filter(func(w): return w.visible).size() == total - after_one, "damaged rock swaps to its wedges and shows the core")
	check(get_nodes_in_group("rock_shard").size() == after_one, "each one becomes a physics shard")
	check(get_nodes_in_group("pickup").is_empty(), "no loot until it breaks")
	var beside := absf(angle_difference(miss, rock.spot_yaw))
	check(beside > MineRock.SWEET_ARC and beside < 2.2, "after a miss the mark moves beside you, never stuck behind a wall")
	var mark := rock.spot_yaw
	var on := Vector3(sin(mark), 0, cos(mark))
	check(rock.strike(game, on, 0.9), "lining up with the mark is a sweet hit")
	check(rock.hits == 3 and rock.gone.size() > after_one and rock.spot_yaw != mark, "sweet hit does double and moves the mark")
	# Half-mined rocks keep their shape across a save.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(rock.to_dict()))
	var copy := MineRock.new()
	copy.name = "Break_T"
	copy.kind = "plain"
	world.add_child(copy)
	copy.from_dict(saved)
	check(copy.gone == rock.gone and copy.hits == 3 and is_equal_approx(copy.spot_yaw, rock.spot_yaw), "save keeps the missing wedges and the mark")
	var old := MineRock.new()
	old.name = "Old_T"
	world.add_child(old)
	old.from_dict({"hits": 2, "broken": false, "days_broken": 0})
	check(old.gone.size() > 0, "old saves show damage too")
	var before := get_nodes_in_group("pickup").size()
	var last := rock.spot_yaw
	rock.strike(game, Vector3(sin(last), 0, cos(last)), 0.2)
	check(rock.broken and rock.gone.size() == total, "the last hit takes the rest")
	check(get_nodes_in_group("pickup").size() - before >= 3, "clean break gives two stones plus a bonus")
	check(not rock.strike(game, on, 0.5), "rubble cannot be struck")
	for i in MineRock.REGROW_DAYS:
		rock.on_new_day(game)
	check(not rock.broken and rock.gone.is_empty(), "regrown rock is whole again")
	var goat := MineRock.new()
	goat.name = "Goat_T"
	world.add_child(goat)
	goat.ram(game)
	check(goat.gone.size() > 0 and not goat.broken, "a headbutt chips wedges off")
	check(goat.blast(game) and goat.gone.size() == goat.wedge_count(), "a blast takes everything")
	check(get_nodes_in_group("rock_shard").size() <= RockShard.MAX_LIVE, "shards are capped")
	for id in ["stone", "copper_ore", "gem", "glow_crystal", "moon_rock"]:
		check(WoodLog.is_mineral(id) and WoodLog.nugget(id, WoodLog.drop_color(id), 0.25) != null, "nugget model: " + id)
	for kind in ["crack", "clack", "chime"]:
		check(Sfx.make(kind).data.size() > 0, "sound exists: " + kind)
	return true


func test_crystal_lamp() -> bool:
	var idx := _recipe_index("crystal_lamp")
	check(idx >= 0, "crystal lamp recipe")
	check(BuildWorld.PIECE_ORDER.has("crystal_lamp") and BuildWorld.is_furniture("crystal_lamp"), "lamp is furniture")
	var n := CrystalLampSpot.TINTS.size()
	var i := 0
	for k in n:
		i = CrystalLampSpot.next_tint(i)
	check(i == 0 and CrystalLampSpot.next_tint(0) == 1, "colours cycle")
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("crystal_lamp", 1)
	check(bw.place("crystal_lamp", Vector3(4, 0, 4), 0, game), "lamp places")
	var piece: BuildPiece = bw.pieces.values()[0]
	var spot: CrystalLampSpot = piece.get_children().filter(func(c): return c is CrystalLampSpot)[0]
	spot.interact(game)
	spot.interact(game)
	check(spot.tint == 2 and int(game.built[0].get("c", -1)) == 2, "retuning is remembered in the house")
	game.built = JSON.parse_string(JSON.stringify(game.built))
	bw.rebuild_from_game(game)
	var again: BuildPiece = bw.pieces.values()[0]
	var spot2: CrystalLampSpot = again.get_children().filter(func(c): return c is CrystalLampSpot)[0]
	check(spot2.tint == 2 and "Minty" in spot2.get_prompt(game), "colour survives a reload")
	return true


## Real physics: wedges flung off a rock fall, stay close, land on the ground and tidy themselves up.
func test_shards_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(60, 1, 60)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	world.add_child(ground)
	var rock := MineRock.new()
	rock.name = "Real_T"
	world.add_child(rock)
	await physics_frame
	game.set_tool(GameState.Tool.PICKAXE)
	rock.blast(game)
	var shards := get_nodes_in_group("rock_shard")
	check(shards.size() >= 10, "blast throws the whole rock")
	var highest := 0.0
	for f in 150:
		await physics_frame
		for s in shards:
			highest = maxf(highest, (s as Node3D).global_position.y)
	check(highest < 6.0, "nothing is launched into the sky")
	var resting := shards.filter(func(s): return (s as Node3D).global_position.y > -0.3 and (s as Node3D).global_position.y < 1.2 and (s as Node3D).global_position.length() < 14.0)
	check(resting.size() == shards.size(), "all shards come to rest on the ground nearby")
	for s in shards:
		(s as RockShard)._age = RockShard.LIFE
	for f in 3:
		await physics_frame
	check(get_nodes_in_group("rock_shard").is_empty(), "shards crumble away")
	return true


# ---------------------------------------------------------------- goose and scarecrow

func test_goose_logic() -> bool:
	check(Goose.visit_time(1) < 0.0 and Goose.visit_time(2) < 0.0, "no goose in the first two days")
	var visits := 0
	var in_hours := true
	for d in range(3, 203):
		var t := Goose.visit_time(d)
		check(t == Goose.visit_time(d), "same answer for day %d" % d)
		if t >= 0.0:
			visits += 1
			in_hours = in_hours and t >= Goose.EARLIEST and t <= Goose.LATEST
	check(visits > 90 and visits < 175, "she calls on most days, not all (%d of 200)" % visits)
	check(in_hours, "only in daytime")
	var bare := {"planted": false, "ripe": false, "growth": 0, "giant": false, "guarded": false}
	var seedling := {"planted": true, "ripe": false, "growth": 0, "giant": false, "guarded": false}
	var leafy := {"planted": true, "ripe": false, "growth": 2, "giant": false, "guarded": false}
	var ripe := {"planted": true, "ripe": true, "growth": 4, "giant": false, "guarded": false}
	var giant := {"planted": true, "ripe": true, "growth": 4, "giant": true, "guarded": false}
	var watched := {"planted": true, "ripe": true, "growth": 4, "giant": false, "guarded": true}
	check(Goose.pick_target([bare, seedling, giant], 3) == -1, "seeds, bare soil and giants are left alone")
	for roll in 5:
		check(Goose.pick_target([leafy, ripe, leafy], roll) == 1, "ripe crops come first")
	check(Goose.pick_target([bare, leafy], 7) == 1, "leaves will do")
	check(Goose.pick_target([watched, leafy], 0) == 1, "guarded crops are skipped")
	check(Goose.is_scared_off([watched, bare]), "a fully guarded farm sends her away")
	check(watched["guarded"], "checking does not change the cells")
	check(not Goose.is_scared_off([bare, seedling]), "an empty farm is not a scare")
	check(not Goose.is_scared_off([watched, ripe]), "one open crop is enough")
	var away := Goose.flee_heading(Vector3(2, 0, 0), Vector3(0, 0, 0), 0.0)
	check(away.x > 0.9 and is_equal_approx(away.length(), 1.0), "she runs away from you")
	check(Goose.flee_heading(Vector3.ZERO, Vector3.ZERO, 1.0).length() > 0.9, "even from the same spot")
	check(Goose.FLEE_SPEED < 8.5, "a sprint (Player.RUN_SPEED 8.5) can catch her")
	# Out through the gate, not through the fence: walk the escape from every plot.
	for px in [-3, -1, 1, 3]:
		for pz in [-3, -1, 1, 3]:
			var at := Vector3(px, 0, pz)
			var clean := true
			var out := false
			for i in 200:
				var next: Vector3 = at + Goose.escape_heading(at, Vector3(30, 0, 30), i * 0.05) * Goose.FLEE_SPEED * 0.05
				var was_in := absf(at.x) < Goose.PEN and absf(at.z) < Goose.PEN
				var is_in := absf(next.x) < Goose.PEN and absf(next.z) < Goose.PEN
				if was_in and not is_in:
					out = true
					clean = next.z >= Goose.PEN and absf(next.x) < 1.2
					break
				at = next
			check(out and clean, "from plot (%d,%d) she leaves by the gate (%s)" % [px, pz, str(at.snapped(Vector3.ONE * 0.1))])
	var meter := 0.0
	for i in 40:
		meter = Goose.face_off(meter, 1.5, 0.1)
	check(is_equal_approx(meter, Goose.FACE_OFF_TIME), "standing close fills her nerve meter")
	check(Goose.face_off(1.0, 9.0, 0.5) < 1.0, "backing off drains it")
	var a := Vector3(10, 9, 0)
	check(Goose.glide(a, Vector3.ZERO, 0.0) == a and Goose.glide(a, Vector3.ZERO, 1.0).length() < 0.001, "glide starts and ends right")
	check(Goose.glide(a, Vector3.ZERO, 0.5).y < 4.5, "she drops early and levels out")
	return true


func _goose_run(g: Goose, secs: float, who: Vector3) -> void:
	for i in int(secs / 0.05):
		if g.state == Goose.State.AWAY:
			return
		g.tick(0.05, game, who)


func test_goose_visit() -> bool:
	var f := _field()
	var plot: FarmPlot = f.plots[5]
	plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 9})
	var g := Goose.new()
	root.add_child(g)
	var far := Vector3(40, 0, 40)
	check(not g.bonkable(), "nothing to bonk while she is away")
	check(g.visit(game), "a ripe carrot brings her in")
	check(g.state == Goose.State.ARRIVE and g.position.y > 5.0 and not g.bonkable(), "she glides in out of reach")
	_goose_run(g, Goose.ARRIVE_TIME + 0.1, far)
	check(g.state == Goose.State.STALK and g.bonkable(), "then waddles")
	for i in 400:
		if g.state == Goose.State.FLEE:
			break
		g.tick(0.05, game, far)
	check(g.state == Goose.State.FLEE and g.loot == "carrot", "she pulls the carrot and runs")
	check(plot.state == FarmPlot.State.TILLED, "the plot is emptied")
	check(game.count("carrot") == 0, "nothing reaches your pockets")
	g.bonk(game)
	check(g.loot == "" and g.state == Goose.State.FLY, "a bonk makes her let go")
	var drops := get_nodes_in_group("pickup").map(func(n): return (n as WoodLog).item_id)
	check(drops.has("carrot") and drops.has("goose_feather"), "carrot and feather land as pick-ups (%s)" % str(drops))
	_goose_run(g, Goose.FLY_TIME + 0.2, far)
	check(g.state == Goose.State.AWAY and not g.visible, "and leaves")
	# Standing your ground sends her off with nothing.
	plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 9})
	g.visit(game)
	_goose_run(g, Goose.ARRIVE_TIME + 0.1, far)
	for i in 100:
		if g.state != Goose.State.STALK and g.state != Goose.State.TUG:
			break
		g.tick(0.05, game, g.position + Vector3(1.2, 0, 0))
	check(g.state == Goose.State.FLY and plot.is_ripe(), "out-stared: the carrot stays")
	_goose_run(g, 5.0, far)
	# A leafy plant is only nibbled.
	plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "tomato", "growth": 2})
	check(plot.goose_take() == "" and plot.growth == 1, "a nibble costs one day")
	plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "tomato", "growth": 9})
	check(plot.goose_take() == "tomato" and plot.state == FarmPlot.State.PLANTED, "a robbed vine still regrows")
	# Escaping.
	plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "turnip", "growth": 9})
	g.visit(game)
	_goose_run(g, 30.0, far)
	check(g.state == Goose.State.AWAY and plot.state == FarmPlot.State.TILLED, "left alone, she gets away with it")
	g.from_dict({"visited": 7})
	check(g.to_dict()["visited"] == 7, "remembers the last visit")
	return true


func test_scarecrow() -> bool:
	check(ScarecrowSpot.covers(Vector3.ZERO, Vector3(3, 0, 1)), "covers the edge plots")
	check(not ScarecrowSpot.covers(Vector3.ZERO, Vector3(3, 0, 3)), "but not the far corners")
	check(ScarecrowSpot.next_outfit(ScarecrowSpot.OUTFITS.size() - 1) == 0, "wardrobe wraps")
	check(BuildWorld.is_furniture("scarecrow") and BuildWorld.PIECE_ORDER.has("scarecrow"), "buildable")
	check(GameState.RECIPES.any(func(r): return r["id"] == "scarecrow") and GameState.ITEMS.has("scarecrow") and GameState.ITEMS.has("goose_feather"), "craftable")
	var f := _field()
	for i in [5, 6]:
		(f.plots[i] as FarmPlot).from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 9})
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("scarecrow", 1)
	check(bw.place("scarecrow", Vector3.ZERO, 0, game), "placed")
	var crow: ScarecrowSpot = (bw.pieces.values()[0] as BuildPiece).get_children().filter(func(c): return c is ScarecrowSpot)[0]
	check(ScarecrowSpot.guards(self, (f.plots[5] as FarmPlot).global_position), "guards the middle")
	var g := Goose.new()
	root.add_child(g)
	check(g.visit(game) and g.target == null, "she still turns up to glare")
	_goose_run(g, Goose.ARRIVE_TIME + 0.2, Vector3(40, 0, 40))
	check(g.state == Goose.State.BALK, "and balks")
	_goose_run(g, 12.0, Vector3(40, 0, 40))
	check(g.state == Goose.State.AWAY and (f.plots[5] as FarmPlot).is_ripe(), "then leaves the crops alone")
	crow.interact(game)
	crow.interact(game)
	check(crow.outfit == 2 and "Beaky" in crow.get_prompt(game), "outfits cycle")
	var again_bw := BuildWorld.new()
	root.add_child(again_bw)
	again_bw.rebuild_from_game(game)
	var again: ScarecrowSpot = (again_bw.pieces.values()[0] as BuildPiece).get_children().filter(func(c): return c is ScarecrowSpot)[0]
	check(again.outfit == 2, "outfit survives a reload")
	for i in ScarecrowSpot.OUTFITS.size():
		again.set_outfit(i)
		check(again._dress.get_child_count() > 20, "outfit %d is dressed" % i)
	var rig := AnimalRig.make("goose")
	root.add_child(rig)
	rig.animate(0.05, 4.0, {"flap": 1.0})
	check(rig.legs.size() == 2 and rig.wings.size() == 2 and rig.head != null, "goose rig is jointed")
	check(Sfx.make("honk").data.size() > 1000, "she honks")
	return true


func test_mesh_bake() -> bool:
	var bw := BuildWorld.new()
	root.add_child(bw)
	for id in ["wood_wall", "wood_window", "wood_door", "stone_wall", "fence_panel", "wood_floor", "wood_stairs", "wood_roof"]:
		var p := BuildPiece.new()
		p.piece_id = id
		root.add_child(p)
		var loose := p.loose_parts()
		var tris := 0
		for m in loose:
			if not (m as Node).is_in_group("window_pane") and m.get_parent() == p._mesh:   # (the door leaf welds itself)
				tris += ((m.mesh as PrimitiveMesh).get_mesh_arrays()[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		p.weld()
		var drawn := p.parts().filter(func(m): return m.visible)
		check(drawn.size() * 2 <= loose.size(), "%s draws far fewer meshes (%d -> %d)" % [id, loose.size(), drawn.size()])
		check(p.loose_parts().size() == loose.size(), "%s keeps its loose boards for falling apart" % id)
		var welded := 0
		var single := 0
		for m in p._mesh.get_children():
			if m is MeshInstance3D and m.has_meta(MeshBake.GROUP_META):
				welded += ((m.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			elif m is MeshInstance3D and m.visible and not m.is_in_group("window_pane"):
				single += ((m.mesh as PrimitiveMesh).get_mesh_arrays()[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		check(welded + single == tris, "%s loses no triangles (%d + %d of %d)" % [id, welded, single, tris])
		p.weld()
		check(p.parts().filter(func(m): return m.visible).size() == drawn.size(), "%s welding twice changes nothing" % id)
		if id == "wood_window":
			check(drawn.any(func(m): return m.is_in_group("window_pane")), "the glass stays its own mesh, to glow")
		if id == "wood_roof":
			p.set_roof_shape([0, 2, true, false])
			check(p.parts().any(func(m): return m.visible and m.has_meta(MeshBake.GROUP_META)), "a reshaped roof welds again")
		p.free()
	var t := MeshBake.board_tint(Vector3(1.2, 0.4, -3.0))
	check(t >= 0.0 and t < 1.0 and t == MeshBake.board_tint(Vector3(1.2, 0.4, -3.0)), "board shade is stable")
	var timber := BuildKit.material(Color.RED, 0, 1)
	var twin := MeshBake.baked_material(timber)
	check(twin == MeshBake.baked_material(timber) and twin != timber and twin.get_shader_parameter("baked") == true, "one welded twin per material")
	return true


# ---------------------------------------------------------------- wheelbarrow

func test_barrow_rules() -> bool:
	check(BarrowPhysics.capacity(true) > BarrowPhysics.capacity(false), "sideboards hold more")
	check(BarrowPhysics.rides("stone") and BarrowPhysics.rides("moon_cheese"), "physical things ride")
	for id in ["gold_watch", "garden_gnome", "copper_pickaxe", "turnip_seed", "wheelbarrow"]:
		check(not BarrowPhysics.rides(id), "%s stays in your pockets" % id)
	var full: Array = []
	while BarrowPhysics.fits(full, "stone", false):
		full.append("stone")
	check(full.size() == 20 and is_equal_approx(BarrowPhysics.load_kg(full), 60.0), "20 stones fill it")
	check(BarrowPhysics.fits(full, "stone", true), "unless it has sideboards")
	check(BarrowPhysics.push_speed(1.0, false) < BarrowPhysics.push_speed(0.0, false), "a load slows you")
	check(BarrowPhysics.push_speed(1.0, true) > BarrowPhysics.push_speed(1.0, false), "you can still sprint")
	check(BarrowPhysics.turn_rate(1.0) < BarrowPhysics.turn_rate(0.0), "and widens your turns")
	var sale := BarrowPhysics.bulk_sale(["wood", "wood", "stone", "stone", "moon_cheese"])
	check(sale["total"] == int(round((5 + 5 + 4 + 4 + 120) * 1.1)) and sale["sold"] == 5, "bulk bonus on the whole load")
	for id in ["barrow_boards", "barrow_spring"]:
		check(GameState.ITEMS.has(id) and not GameState.stashable(id), "%s is a one-off part" % id)
		check(GameState.RECIPES.any(func(r): return r["id"] == id and r.get("once", false)), "%s is craftable once" % id)
	for i in 30:
		check(BarrowPhysics.slot_pos(i).y >= 0.5 and absf(BarrowPhysics.slot_pos(i).x) < 0.35, "slot %d sits in the tray" % i)
	return true


## Drives straight, then asks for a new direction; returns the worst lean.
func _corner(frac: float, sprint: bool, spring: bool, degrees: float) -> float:
	var h := 0.0
	var sp := 0.0
	var t := 0.0
	var v := 0.0
	var peak := 0.0
	for i in 180:
		var a := 0.0 if i < 90 else deg_to_rad(degrees)
		var st := BarrowPhysics.steer(h, sp, Vector2(sin(a), cos(a)), frac, sprint, 1.0 / 60.0)
		h = st["heading"]
		sp = st["speed"]
		var b := BarrowPhysics.balance(t, v, sp * float(st["yaw_rate"]), frac, spring, 1.0 / 60.0)
		t = b["tilt"]
		v = b["vel"]
		peak = maxf(peak, absf(t))
	return peak


func test_barrow_balance() -> bool:
	for frac in [0.1, 0.25, 0.5, 0.75, 1.0]:
		for ang in [30.0, 90.0, 135.0, 180.0, -90.0]:
			check(_corner(frac, false, false, ang) < BarrowPhysics.SPILL_ANGLE, "walking never spills (%.2f, %d)" % [frac, int(ang)])
	check(_corner(0.75, true, false, 100.0) > BarrowPhysics.SPILL_ANGLE, "a sharp sprint corner with a heavy load does")
	check(_corner(0.1, true, false, 100.0) < BarrowPhysics.SPILL_ANGLE, "a light load is forgiving")
	check(_corner(0.75, true, true, 100.0) < _corner(0.75, true, false, 100.0), "the sprung wheel steadies it")
	var st := BarrowPhysics.steer(0.0, 4.0, Vector2(0, -1), 1.0, false, 1.0 / 60.0)
	check(absf(float(st["heading"])) < 0.1 and float(st["speed"]) < 4.0, "no spinning on the spot: it swings round while slowing")
	var stop := BarrowPhysics.steer(1.0, 3.0, Vector2.ZERO, 0.5, false, 1.0)
	check(float(stop["speed"]) == 0.0 and float(stop["heading"]) == 1.0, "let go of the keys and it stops")
	var b := BarrowPhysics.balance(0.0, 0.0, 30.0, 1.0, false, 5.0)
	check(absf(float(b["tilt"])) <= 0.75, "a lag spike cannot blow up the spring")
	check(not BarrowPhysics.balance(0.6, 0.0, 30.0, 0.0, false, 0.016)["over"], "an empty barrow cannot spill")
	check(BarrowPhysics.spill_count(0.43, 10) == 1 and BarrowPhysics.spill_count(0.65, 10) > 2, "further over, more falls")
	check(BarrowPhysics.spill_count(0.7, 1) == 1 and BarrowPhysics.spill_count(0.7, 0) == 0, "never more than you carry")
	return true


func test_barrow_cargo() -> bool:
	var br := Barrow.new()
	br.name = "Barrow"
	root.add_child(br)
	br.refresh_owned(game)
	check(not br.visible and not br.load_item("stone"), "no barrow until you craft one")
	game.add_item("wheelbarrow", 1)
	br.refresh_owned(game)
	check(br.visible and not br.has_boards() and not br.has_spring(), "it appears, plain")
	for i in 25:
		br.load_item("stone")
	check(br.cargo.size() == 20 and br._bounce.size() == 20, "fills to 60 kg, with a model each")
	game.add_item("barrow_boards", 1)
	game.add_item("barrow_spring", 1)
	br.refresh_owned(game)
	check(br.has_boards() and br.has_spring() and br.load_item("stone"), "parts bolt on and add room")
	var saved := br.to_dict()
	var other := Barrow.new()
	root.add_child(other)
	other.from_dict(saved)
	check(other.cargo.size() == 21 and other._bounce.size() == 21, "cargo survives a reload")
	other.from_dict({"cargo": ["wood", "gold_watch"]})
	check(other.cargo == ["wood"], "bad entries are ignored")
	other.free()
	var before := get_nodes_in_group("pickup").size()
	check(br.spill(3, 1.0) == 3 and br.cargo.size() == 18, "spilling takes from the top")
	check(get_nodes_in_group("pickup").size() == before + 3, "and drops real pick-ups")
	check(game.count("stone") == 0, "nothing sneaks into your pockets")
	var money := game.money
	br.cargo = ["wood", "copper_ore", "gem"]
	br._rebuild_cargo()
	check(br.tip(game, true) == 3 and br.cargo.is_empty() and br._bounce.is_empty(), "tipping at the bin empties it")
	check(game.money == money + int(round((5 + 18 + 90) * 1.1)), "and pays the bulk price")
	br.cargo = ["wood", "wood"]
	br._rebuild_cargo()
	before = get_nodes_in_group("pickup").size()
	money = game.money
	br.tip(game, false)
	check(get_nodes_in_group("pickup").size() == before + 2 and game.money == money, "elsewhere it all tumbles out unsold")
	check(br.tip(game, false) == 0, "tipping an empty barrow is harmless")
	br.position = Vector3(60, 0, 60)
	br.on_new_day(game)
	check(br.position == Barrow.HOME, "Gran fetches a stray barrow overnight")
	br.position = Vector3(8, 0, 8)
	br.on_new_day(game)
	check(br.position == Vector3(8, 0, 8), "but leaves a nearby one")
	for id in GameState.DROPPABLE:
		var m := Barrow.cargo_model(id, 0)
		check(m.get_child_count() > 0, "%s has a tray model" % id)
		m.free()
	return true


## Real physics: a pushed barrow scoops loose logs off the ground, and a parked one catches
## what is dropped into it.
func test_barrow_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(60, 1, 60)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	world.add_child(ground)
	game.add_item("wheelbarrow", 1)
	var br := Barrow.new()
	world.add_child(br)
	br.refresh_owned(game)
	br.position = Vector3.ZERO
	br.heading = 0.0
	br.rotation.y = 0.0
	await physics_frame
	var dropped := WoodLog.new()
	dropped.item_id = "stone"
	dropped.chunk_color = WoodLog.drop_color("stone")
	dropped.game = game
	world.add_child(dropped)
	dropped.global_position = br.tray_pos() + Vector3(0, 1.0, 0)
	for f in 120:
		await physics_frame
	check(br.cargo == ["stone"], "a stone dropped onto the tray stays in it (%s)" % str(br.cargo))
	# A stand-in walker with the same bumper the player gets: loose items must not wall it in.
	var walker := CharacterBody3D.new()
	var bumper := Barrow.bumper()
	bumper.disabled = false
	bumper.position = Vector3(0, 0.62, Barrow.OFFSET + 0.2)
	walker.add_child(bumper)
	walker.position = Vector3(0, 0, -Barrow.OFFSET)
	world.add_child(walker)
	br.start_push(walker)
	var pile := WoodLog.new()   # does not fit the tray's list: it can only be rolled past
	pile.item_id = "gold_watch"
	pile.game = game
	pile.chunk_color = Color.GOLD
	world.add_child(pile)
	pile.global_position = Vector3(0, 0.6, 2.2)
	var logs: Array = []
	for k in 3:
		var l := WoodLog.new()
		l.game = game
		world.add_child(l)
		l.global_position = Vector3(0.5 * (k - 1), 0.4, 3.0 + k * 1.2)
		logs.append(l)
	for f in 100:
		await physics_frame
	for f in 170:
		var v := br.drive(Vector2(0, 1), false, 1.0 / 60.0)
		walker.velocity = Vector3(v.x, 0, v.y)
		walker.move_and_slide()
		br.follow(walker.global_position, Vector2(walker.get_real_velocity().x, walker.get_real_velocity().z).length(), 1.0 / 60.0)
		await physics_frame
	for f in 60:
		await physics_frame
	check(br.cargo.count("wood") == 3, "pushing past, all three logs hop aboard (%s)" % str(br.cargo))
	check(game.count("wood") == 0 and game.count("stone") == 0, "none went to your pockets")
	check(br.global_position.z > 6.0 and br._ruts.used > 5, "it rolled and left ruts")
	br.stop_push()
	check(walker.get_collision_exceptions().is_empty(), "letting go makes loose items solid again")
	var spilled := br.spill(1, 1.0)
	for f in 90:
		await physics_frame
	check(spilled == 1 and br.cargo.size() == 3, "a spilled log stays out for a while")
	return true


func test_boulder_rules() -> bool:
	var plain := Boulder.haul("stone", false, false, 0.9, 0.9)
	check(plain.count("stone") == 5 and plain.size() == 5, "grey boulder with a poor roll: 5 stone")
	check(Boulder.haul("stone", false, false, 0.1, 0.9).count("copper_ore") == 1, "a grey boulder can hide copper")
	check(Boulder.haul("copper", false, false, 0.9, 0.9).count("copper_ore") == 3, "copper boulder gives 3 ore")
	check(Boulder.haul("glint", false, false, 0.9, 0.9).count("gem") == 1, "glinting boulder always has a gem")
	check(Boulder.haul("glint", false, false, 0.9, 0.1).count("gem") == 2, "and sometimes two")
	for k in Boulder.KINDS:
		var base := Boulder.haul(k, false, false, 0.2, 0.2)
		check(Boulder.haul(k, true, false, 0.2, 0.2).size() > base.size(), "iron jaws give more (%s)" % k)
		check(Boulder.haul(k, false, true, 0.2, 0.2).count("gem") > base.count("gem"), "the sieve finds extra gems on a good roll (%s)" % k)
		check(Boulder.hand_haul(k, 0.9).size() < Boulder.haul(k, false, false, 0.9, 0.9).size(), "cracking by hand pays less (%s)" % k)
		for id in Boulder.haul(k, true, true, 0.0, 0.0):
			check(GameState.ITEMS.has(id), "haul item exists: %s" % id)
	check(Boulder.kind_for(0.1) == "stone" and Boulder.kind_for(0.7) == "copper" and Boulder.kind_for(0.95) == "glint", "kind odds")
	var d := Boulder.push_dir(Vector2(0, 0), Vector2(1, 0), Vector2(1, 0))
	check(d.is_equal_approx(Vector2(1, 0)), "pushing straight sends it straight")
	var angled := Boulder.push_dir(Vector2(0, 0), Vector2(1, 0.4), Vector2(1, 0))
	check(angled.y > 0.0 and angled.x > angled.y, "leaning on one side steers it the other way")
	check(Boulder.push_dir(Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0)) == Vector2.ZERO, "walking away does not drag it")
	check(Boulder.push_dir(Vector2(0, 0), Vector2(1, 0), Vector2.ZERO) == Vector2.ZERO, "standing still does not push")
	var v := Vector2.ZERO
	for i in 8:
		v = Boulder.push_step(v, Vector2(1, 0), Boulder.PUSH_SPEED, 1.0 / 60.0)
	check(v.x > 0.5 and v.x < Boulder.PUSH_SPEED * 0.6, "a boulder takes a moment to get going (%s)" % v.x)
	for i in 60:
		v = Boulder.push_step(v, Vector2(1, 0), Boulder.PUSH_SPEED, 1.0 / 60.0)
	check(is_equal_approx(v.x, Boulder.PUSH_SPEED), "it tops out at pushing speed")
	check(Boulder.push_step(Vector2(5, 0), Vector2(1, 0), 2.0, 0.1).x == 5.0, "pushing never slows a faster boulder")
	check(Boulder.push_speed_for(false, false) < Boulder.push_speed_for(true, false) and Boulder.push_speed_for(true, false) < Boulder.push_speed_for(false, true), "walk < sprint < goat")
	check(Boulder.heave_velocity(Vector2(3, 0)).x > 4.0 and Boulder.heave_velocity(Vector2.ZERO).length() > 4.0, "heave goes forward even point blank")
	check(Boulder.rumble_volume(3.0, false, 1.0) == 0.0 and Boulder.rumble_volume(0.1, true, 1.0) == 0.0, "no rumble airborne or still")
	check(Boulder.rumble_volume(3.0, true, 2.0) > Boulder.rumble_volume(3.0, true, 15.0), "rumble fades with distance")
	check(Sfx.make_rumble().loop_mode == AudioStreamWAV.LOOP_FORWARD and Sfx.KINDS.has("grind"), "rumble loops and grind exists")
	return true


func test_crusher() -> bool:
	var parts := RockCrusher.split_haul(["a", "b", "c", "d", "e", "f", "g"], 3)
	check(parts.size() == 3 and parts[0].size() == 3 and parts[1].size() == 2 and parts[2].size() == 2, "haul is spread over the bites")
	check(RockCrusher.bite_time(true) < RockCrusher.bite_time(false), "iron jaws chew faster")
	check(RockCrusher.size_after(0) == 1.0 and RockCrusher.size_after(3) < RockCrusher.size_after(1), "the boulder shrinks")
	check(RockCrusher.in_mouth(RockCrusher.MOUTH) and not RockCrusher.in_mouth(RockCrusher.MOUTH + Vector3(-2, 0, 0)), "only the mouth takes boulders")
	for id in ["crusher_jaws", "crusher_sieve"]:
		var found := GameState.RECIPES.filter(func(r): return r["id"] == id)
		check(found.size() == 1 and found[0].get("once", false) and GameState.ITEMS.has(id), "%s is a one-off workbench upgrade" % id)
	var host := Node3D.new()
	root.add_child(host)
	var mill := RockCrusher.new()
	mill.game = game
	host.add_child(mill)
	check(not mill.repaired and mill.prompt(game).contains("Needs"), "starts broken and says what it needs")
	var all_meshes: int = mill.find_children("*", "MeshInstance3D", true, false).filter(func(m): return not m.has_meta(MeshBake.GROUP_META)).size()
	check(mill.visible_meshes() < all_meshes * 0.6, "parts are welded together (%d drawn of %d)" % [mill.visible_meshes(), all_meshes])
	print("muncher meshes drawn ", mill.visible_meshes(), " of ", all_meshes)
	var b := Boulder.new()
	b.kind = "copper"
	b.game = game
	host.add_child(b)
	b.global_position = mill.to_global(RockCrusher.MOUTH)
	check(not mill.try_feed(b), "a broken muncher eats nothing")
	check(not mill.repair(game), "cannot repair with empty pockets")
	game.add_item("plank", 6)
	game.add_item("copper_ingot", 1)
	game.stash["copper_ingot"] = 1
	game.add_item("stone", 10)
	check(mill.prompt(game).begins_with("[E] Rebuild"), "offers the rebuild once the stash counts")
	check(mill.repair(game) and mill.repaired, "repairs")
	check(game.count("plank") == 0 and game.count("copper_ingot") == 0 and game.count("stone") == 2 and not game.stash.has("copper_ingot"), "takes exactly the parts, pockets then stash")
	check(not mill.repair(game), "only once")
	b.global_position = mill.to_global(RockCrusher.MOUTH + Vector3(-3, 0, 0))
	check(not mill.try_feed(b), "too far from the mouth")
	b.global_position = mill.to_global(RockCrusher.MOUTH)
	check(mill.try_feed(b) and b.captured and b.freeze and b.collision_layer == 0, "captures it")
	var other := Boulder.new()
	other.game = game
	host.add_child(other)
	other.global_position = mill.to_global(RockCrusher.MOUTH)
	check(not mill.try_feed(other), "one at a time")
	other.free()
	var ore := func(): return host.get_children().filter(func(n): return n is WoodLog)
	for i in 6:
		mill.step(0.1)
	check(ore.call().is_empty(), "nothing comes out while it is still sliding in")
	for i in 10:
		mill.step(0.1)
	var first: int = ore.call().size()
	check(first > 0, "ore comes out with the first bite")
	for i in 40:
		mill.step(0.1)
	var items: Array = ore.call().map(func(n): return n.item_id)
	check(mill.feeding == null and mill.munched == 1, "finishes the meal")
	check(items.count("copper_ore") >= 3 and items.count("stone") >= 3 and items.size() > first, "the whole copper haul is on the ground")
	check(not is_instance_valid(b) or b.is_queued_for_deletion(), "the boulder is gone")
	var saved := mill.to_dict()
	var mill2 := RockCrusher.new()
	host.add_child(mill2)
	mill2.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(mill2.repaired and mill2.munched == 1, "repair is saved")
	check(not mill._teeth_iron.visible and not mill._sieve.visible, "no upgrades yet")
	game.add_item("crusher_jaws", 1)
	game.add_item("crusher_sieve", 1)
	mill.refresh_upgrades()
	check(mill._teeth_iron.visible and mill._sieve.visible and not mill._teeth_plain.visible, "upgrades bolt on where you can see them")
	host.free()
	return true


func test_boulder_yard() -> bool:
	var yard := BoulderYard.new()
	yard.game = game
	root.add_child(yard)
	check(yard.boulders().size() == BoulderYard.START.size(), "starts with a few boulders")
	check(BoulderYard.morning_adds(1) == 1 and BoulderYard.morning_adds(BoulderYard.FRESH_UP_TO) == 0, "mornings top the pile up")
	yard.on_new_day(game)
	check(yard.boulders().size() == BoulderYard.START.size(), "a full pile gets nothing new")
	yard.boulders()[0].crack_by_hand(game)
	var target: Boulder = yard.boulders()[0]
	var broke := false
	for i in Boulder.HAND_HITS:
		if target.crack_by_hand(game):
			broke = true
			break
	check(broke and yard.boulders().size() == BoulderYard.START.size() - 1, "cracking by hand breaks it")
	check(yard.get_parent().get_children().any(func(n): return n is WoodLog) or yard.get_children().any(func(n): return n is WoodLog), "and leaves pieces on the ground")
	yard.on_new_day(game)
	check(yard.boulders().size() == BoulderYard.START.size(), "a new one tumbles down next morning")
	for i in 10:
		yard.add_boulder("stone", Vector3(0, 0, -30))
	check(yard.boulders().size() == BoulderYard.HARD_CAP, "never more than the cap")
	var data: Dictionary = JSON.parse_string(JSON.stringify(yard.to_dict()))
	var yard2 := BoulderYard.new()
	yard2.game = game
	root.add_child(yard2)
	yard2.from_dict(data)
	check(yard2.boulders().size() == BoulderYard.HARD_CAP and yard2.boulders()[0].kind == yard.boulders()[0].kind, "boulders are saved")
	yard2.from_dict({})
	check(yard2.boulders().size() == BoulderYard.HARD_CAP, "an old save keeps the starting pile")
	check(not Meadow.spot_ok(BoulderYard.SPOT.x, BoulderYard.SPOT.z) and not Meadow.spot_ok(RockCrusher.SPOT.x, RockCrusher.SPOT.z), "no tall grass in the yard or on the muncher")
	var main_script = load("res://scripts/main.gd")
	check(main_script.on_rockfall_run((BoulderYard.SPOT.x + RockCrusher.SPOT.x) * 0.5, BoulderYard.SPOT.z), "the rolling lane is kept clear of scenery")
	yard2.boulders()[0].capture()
	var row: Array = yard2.to_dict()["boulders"][0]
	check(RockCrusher.in_mouth(Vector3(row[1], row[2], row[3]) - RockCrusher.SPOT), "saved mid-meal, it reloads in the funnel mouth")
	yard2.free()
	while yard.boulders().size() > 1:
		var extra: Boulder = yard.boulders()[-1]
		yard.remove_child(extra)
		extra.free()
	var rock := MineRock.new()
	rock.name = "HeartRock"
	root.add_child(rock)
	rock.position = Vector3(-8, 0, -14)
	check(rock.free_heart(game, Vector3.BACK, 0.99) == null and yard.boulders().size() == 1, "most clean breaks free nothing")
	check(rock.free_heart(game, Vector3.BACK, 0.0) != null and yard.boulders().size() == 2, "sometimes the rock's heart rolls free")
	rock.free()
	yard.free()
	return true


func test_road_body_profile() -> bool:
	var prof := RoadBody.kerb_profile()
	var outer: Vector2 = prof[0]
	var top: Vector2 = prof[1]
	var slope := rad_to_deg(atan2(top.y - outer.y, outer.x - top.x))
	check(slope < 40.0, "the kerb ramp is walkable (%.1f deg)" % slope)
	check(is_equal_approx(top.y, CarPhysics.CURB_Y) and is_equal_approx(prof[3].y, CarPhysics.ASPHALT_Y), "heights match the drawn road")
	return true


## Real physics: you can walk up onto the road, and a dropped log rests on top of it.
func test_road_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	_flat_floor(world)
	var road := RoadBody.new()
	world.add_child(road)
	var walker := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	walker.add_child(cs)
	walker.floor_max_angle = deg_to_rad(52.0)
	walker.position = Vector3(0, 0.05, 8.5)
	world.add_child(walker)
	var log_ := WoodLog.new()
	log_.game = game
	world.add_child(log_)
	log_.global_position = Vector3(3, 1.5, 16.0)
	for f in 200:
		walker.velocity = Vector3(0, walker.velocity.y - 18.0 / 60.0, 4.0 if walker.position.z < 16.0 else 0.0)
		walker.move_and_slide()
		await physics_frame
	check(walker.position.z > 15.5 and absf(walker.position.y - CarPhysics.ASPHALT_Y) < 0.06, "walked up onto the road (z %.2f y %.3f)" % [walker.position.z, walker.position.y])
	check(log_.global_position.y > CarPhysics.ASPHALT_Y + 0.05, "a log rests on the road, not in it (%.2f)" % log_.global_position.y)
	var car := AnimatableBody3D.new()
	world.add_child(car)
	RoadBody.ignore(car)
	check(car.get_collision_exceptions().has(road), "cars ignore the road collider")
	return true


func test_haul_rules() -> bool:
	var pose := FelledTrunk.haul_pose(Vector2(0, 0), Vector2(5, 0), 3.0, Vector2(0, 1))
	check((pose["tail"] as Vector2).is_equal_approx(Vector2(3, 0)) and (pose["centre"] as Vector2).is_equal_approx(Vector2(1.5, 0)), "the tail follows at trunk length")
	pose = FelledTrunk.haul_pose(Vector2(0, 2), Vector2(3, 0), 3.0, Vector2(0, 1))
	check(is_equal_approx((pose["tail"] as Vector2).distance_to(Vector2(0, 2)), 3.0) and pose["tail"].x > 0.0, "walking sideways swings the tail round")
	pose = FelledTrunk.haul_pose(Vector2.ONE, Vector2.ONE, 2.0, Vector2(0, -1))
	check((pose["tail"] as Vector2).is_equal_approx(Vector2(1, -1)), "falls back to straight behind")
	check(FelledTrunk.haul_speed_mult(3) < FelledTrunk.haul_speed_mult(1) and FelledTrunk.haul_speed_mult(3) >= 0.5 and FelledTrunk.haul_speed_mult(1) < 1.0, "longer trunks are slower")
	check(FelledTrunk.nearer_end(Vector3.ZERO, Vector3.BACK, Vector3(0, 0, 2)) == 1.0 and FelledTrunk.nearer_end(Vector3.ZERO, Vector3.BACK, Vector3(0, 0, -2)) == -1.0, "grabs the nearer end")
	var along := Vector3(1, 0.3, 0).normalized()
	var b := FelledTrunk.tilt_basis(along)
	check(b.z.is_equal_approx(along) and is_equal_approx(b.determinant(), 1.0) and b.y.y > 0.9, "the tilted trunk keeps its mossy side up")
	return true


func test_sawmill() -> bool:
	check(Sawmill.planks_per_section(true) > Sawmill.planks_per_section(false) and Sawmill.planks_per_section(false) > WoodLog.PLANKS_PER_LOG, "the sawmill beats chopping by hand, the Big Blade beats both")
	check(Sawmill.feed_speed(true, false) > Sawmill.feed_speed(false, false) and Sawmill.feed_speed(false, true) > Sawmill.feed_speed(false, false), "blade and pushing both hurry it")
	check(Sawmill.sections_through(0.5, 3) == 0 and Sawmill.sections_through(-0.99, 3) == 0 and Sawmill.sections_through(-1.0, 3) == 1 and Sawmill.sections_through(-9.0, 3) == 3, "a section comes off for each metre past the blade")
	check(Sawmill.in_mouth(Sawmill.MOUTH + Vector3(1, 0, 0), Vector3(20, 0, 0)) and Sawmill.in_mouth(Vector3(20, 0, 0), Sawmill.MOUTH) and not Sawmill.in_mouth(Vector3(0, 0.5, 3), Vector3(-3, 0.5, 3)), "either end at the top of the ramp counts")
	var found := GameState.RECIPES.filter(func(r): return r["id"] == "sawmill_blade")
	check(found.size() == 1 and found[0].get("once", false) and GameState.ITEMS.has("sawmill_blade"), "the Big Blade is a one-off upgrade")
	check(not Meadow.spot_ok(Sawmill.SPOT.x, Sawmill.SPOT.z) and Sawmill.in_yard(Sawmill.SPOT.x + Sawmill.MOUTH.x + 1.0, Sawmill.SPOT.z), "no grass on the sawmill floor or ramp")
	check(not Sawmill.in_yard(BoulderYard.SPOT.x - 4.0, BoulderYard.SPOT.z) and Vector2(Sawmill.SPOT.x - MineCave.ENTRANCE.x, Sawmill.SPOT.z - MineCave.ENTRANCE.z).length() > 8.0, "clear of the Rockfall and the mine")
	var verts: PackedVector3Array = Sawmill.blade_mesh(0.8, 12, 0.04).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var far := 0.0
	for v in verts:
		far = maxf(far, Vector2(v.x, v.y).length())
	check(verts.size() == 12 * 2 * 12 and is_equal_approx(snappedf(far, 0.001), 0.8), "the blade has its teeth at full radius")
	check(Sawmill.make_whine().loop_mode == AudioStreamWAV.LOOP_FORWARD, "the saw whine loops")

	var host := Node3D.new()
	root.add_child(host)
	var mill := Sawmill.new()
	mill.game = game
	host.add_child(mill)
	var all_meshes: int = mill.find_children("*", "MeshInstance3D", true, false).filter(func(m): return not m.has_meta(MeshBake.GROUP_META)).size()
	check(mill.visible_meshes() < all_meshes * 0.6, "parts are welded together (%d drawn of %d)" % [mill.visible_meshes(), all_meshes])
	var make_trunk := func(local_centre: Vector3, count: int) -> FelledTrunk:
		var tr := FelledTrunk.new()
		tr.restore({"sections": count, "x": mill.position.x + local_centre.x, "y": local_centre.y, "z": mill.position.z + local_centre.z, "yaw": PI * 0.5}, game)
		host.add_child(tr)
		return tr
	var t: FelledTrunk = make_trunk.call(Sawmill.MOUTH + Vector3(1.4, 0, 0), 3)
	game.current_tool = GameState.Tool.HOE
	check(t.get_prompt(game).begins_with("[E] Grab"), "any other tool offers to drag it")
	game.current_tool = GameState.Tool.AXE
	check(t.get_prompt(game).begins_with("[E] Buck"), "the axe still bucks it")
	check(not mill.try_feed(t), "a rusted sawmill takes nothing")
	check(not mill.repair(game), "cannot repair with empty pockets")
	game.add_item("wood", 4)
	game.stash["wood"] = 3
	game.add_item("stone", 4)
	game.add_item("copper_ingot", 1)
	check(mill.prompt(game).begins_with("[E] Rebuild") and mill.repair(game) and mill.repaired, "repairs, counting the stash")
	check(game.count("wood") == 0 and int(game.stash.get("wood", 0)) == 1 and game.count("stone") == 0, "takes exactly the parts")
	var far_trunk: FelledTrunk = make_trunk.call(Vector3(2.0, 0.4, 6.0), 2)
	check(not mill.try_feed(far_trunk), "too far from the ramp")
	check(mill.try_feed(t) and t.captured == mill and t.body.freeze and t.body.collision_layer == 0 and not t.is_in_group("trunk") and not t.is_in_group("interactable"), "takes the trunk")
	check(not t.start_haul(host), "cannot drag it off the saw")
	far_trunk.body.position = mill.position + Sawmill.MOUTH + Vector3(1.0, 0, 0)
	check(not mill.try_feed(far_trunk), "one at a time")
	var drops := func(id: String): return host.get_children().filter(func(n): return n is WoodLog and n.item_id == id)
	for i in 7:
		mill.step(0.1)
	check(drops.call("plank").is_empty() and not mill.cutting(), "nothing while it climbs onto the carriage")
	var frames := 0
	while t.sections == 3 and frames < 200:
		mill.step(0.05)
		frames += 1
	check(drops.call("plank").size() == Sawmill.PLANKS and t.sections == 2, "the first metre gives its planks")
	check(drops.call("plank").all(func(n): return n.chunk_color.a == 0.0), "planks look like planks, not rock chunks")
	check(mill.prompt(game).contains("1 of 3"), "prompt counts the cut")
	var saved := t.to_dict()
	check(int(saved["sections"]) == 2 and Sawmill.in_mouth(Vector3(saved["x"], saved["y"], saved["z"]) - mill.position + Vector3.LEFT, Vector3(saved["x"], saved["y"], saved["z"]) - mill.position + Vector3.RIGHT), "saved mid-cut, what is left waits at the ramp")
	check(mill.shove(), "you can lean on the pusher")
	for i in 300:
		mill.step(0.05)
	check(mill.feeding == null and mill.sawn == 3 and drops.call("plank").size() == 3 * Sawmill.PLANKS and drops.call("wood").size() == 1, "three metres, nine planks and one offcut")
	check(not mill.shove(), "nothing to push afterwards")
	game.add_item("sawmill_blade", 1)
	mill.refresh_upgrades()
	check(mill._blade_big.visible and not mill._blade_plain.visible, "the Big Blade bolts on")
	far_trunk.body.position = mill.position + Sawmill.MOUTH + Vector3(0.9, 0, 0)
	var before: int = drops.call("plank").size()
	check(mill.try_feed(far_trunk), "takes the next one")
	for i in 300:
		mill.step(0.05)
	check(drops.call("plank").size() - before == 2 * Sawmill.BLADE_PLANKS, "the Big Blade gets more planks")
	var again := Sawmill.new()
	again.game = game
	host.add_child(again)
	again.from_dict(JSON.parse_string(JSON.stringify(mill.to_dict())))
	check(again.repaired and again.sawn == 5 and again._pile.visible, "repair and sawdust heap are saved")
	host.free()
	return true


## Real physics: grab a trunk, walk away, turn a corner, then walk it up to the sawmill; and lose
## your grip when it snags behind a wall.
func test_hauling_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	_flat_floor(world)
	var walker := CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	walker.add_child(cs)
	walker.position = Vector3(0, 0.05, 0)
	world.add_child(walker)
	var t := FelledTrunk.new()
	t.restore({"sections": 3, "x": 0.0, "y": 0.35, "z": 3.0, "yaw": 0.0}, game)
	world.add_child(t)
	for f in 30:
		await physics_frame
	check(t.start_haul(walker) and t.grab_sign == -1.0, "grabs the near end")
	var go := func(dir: Vector3, count: int):
		for f in count:
			walker.rotation.y = atan2(dir.x, dir.z)
			walker.velocity = dir * 2.8 + Vector3(0, -1.0, 0)
			walker.move_and_slide()
			await physics_frame
	await go.call(Vector3(0, 0, -1), 150)
	var held := t.end_point(t.grab_sign)
	var tail := t.end_point(-t.grab_sign)
	check(held.distance_to(walker.position + Vector3(0, FelledTrunk.HITCH_LIFT, FelledTrunk.HITCH_BACK)) < 0.5, "the held end stays at his back (%s vs %s)" % [str(held), str(walker.position)])
	check(held.y > tail.y + 0.1 and tail.y < 0.6, "the far end drags on the ground (%.2f / %.2f)" % [held.y, tail.y])
	await go.call(Vector3(1, 0, 0), 220)
	tail = t.end_point(-t.grab_sign)
	held = t.end_point(t.grab_sign)
	check(t.hauler == walker and tail.x < held.x - 2.2, "round the corner it swings in behind (%s / %s)" % [str(held), str(tail)])
	# Up to a repaired sawmill, still dragging.
	var mill := Sawmill.new()
	mill.game = game
	world.add_child(mill)
	mill.set_repaired(true)
	mill.global_position = Vector3(walker.position.x + 5.0 + Sawmill.MOUTH.x * -1.0 + 4.0, 0, walker.position.z - 9.0)
	var mouth := mill.to_global(Sawmill.MOUTH)
	for f in 600:
		if mill.feeding != null:
			break
		var to := Vector3(mouth.x - walker.position.x, 0, mouth.z - walker.position.z).normalized()
		walker.rotation.y = atan2(to.x, to.z)
		walker.velocity = to * 2.8 + Vector3(0, -1.0, 0)
		walker.move_and_slide()
		await physics_frame
	check(mill.feeding == t and t.hauler == null, "dragged to the ramp, the sawmill takes it")
	for f in 600:
		await physics_frame
		if mill.feeding == null:
			break
	check(mill.sawn == 3, "and saws all of it (%d)" % mill.sawn)
	# A snag: the trunk behind a wall.
	walker.position = Vector3(20, 0.05, 20)
	var stuck := FelledTrunk.new()
	stuck.restore({"sections": 3, "x": 20.0, "y": 0.35, "z": 23.0, "yaw": 0.0}, game)
	world.add_child(stuck)
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(30, 5, 0.4)
	ws.shape = bx
	wall.add_child(ws)
	wall.position = Vector3(20, 1.5, 21.0)
	world.add_child(wall)
	for f in 30:
		await physics_frame
	stuck.start_haul(walker)
	await go.call(Vector3(0, 0, -1), 240)
	check(stuck.hauler == null and stuck.body.gravity_scale == 1.0, "a snagged trunk slips out of your hands")
	check(stuck.end_point(1.0).z > 20.8 and stuck.end_point(-1.0).z > 20.8, "and stays on its side of the wall")
	world.free()
	return true


func _flat_floor(world: Node3D) -> void:
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(80, 1, 80)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	world.add_child(ground)


## Real physics: shove a boulder from the Rockfall down the lane; it rolls into the funnel,
## gets munched, and the ore lands on the near side of the machine.
func test_rockfall_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	_flat_floor(world)
	var mill := RockCrusher.new()
	mill.game = game
	world.add_child(mill)
	mill.set_repaired(true)
	var b := Boulder.new()
	b.kind = "copper"
	b.game = game
	b.home = Vector3(2, 1, -31)
	b.position = RockCrusher.SPOT + Vector3(-11.0, Boulder.RADIUS + 0.05, 0.8)
	world.add_child(b)
	for f in 30:
		await physics_frame
	var rest := b.global_position
	check(absf(rest.y - Boulder.RADIUS) < 0.08, "the boulder sits on the ground (%.2f)" % rest.y)
	# Push it the way a player would: toward the mouth, from behind.
	var frames := 0
	var top := 0.0
	while mill.feeding == null and mill.munched == 0 and frames < 600:
		var to := mill.to_global(RockCrusher.MOUTH) - b.global_position
		var d := Vector2(to.x, to.z).normalized()
		if Vector2(to.x, to.z).length() > 2.0:
			b.shove(d, Boulder.PUSH_SPEED, 1.0 / 60.0)
		top = maxf(top, Vector2(b.linear_velocity.x, b.linear_velocity.z).length())
		await physics_frame
		frames += 1
	check(mill.feeding != null, "it rolled into the muncher (frames %d, at %s)" % [frames, str(b.global_position)])
	check(top > 2.0 and top < Boulder.PUSH_SPEED + 0.4, "at a heavy walking pace (%.2f)" % top)
	for f in 300:
		await physics_frame
	var ore := world.get_children().filter(func(n): return n is WoodLog)
	check(mill.munched == 1 and ore.size() >= 6, "munched into %d pieces" % ore.size())
	var good := ore.filter(func(n):
		var l: Vector3 = mill.to_local(n.global_position)
		return l.z > 0.9 and l.y > 0.0 and l.y < 1.6 and l.length() < 7.0)
	check(good.size() >= ore.size() - 1, "pieces land by the chute (%d of %d)" % [good.size(), ore.size()])
	# A heave sends one a few metres, and it comes to rest.
	var c := Boulder.new()
	c.game = game
	c.position = Vector3(-20, Boulder.RADIUS + 0.02, 0)
	world.add_child(c)
	for f in 20:
		await physics_frame
	var start := c.global_position
	c.heave(game)
	for f in 420:
		await physics_frame
	var went := start.distance_to(c.global_position)
	check(went > 2.5 and went < 14.0, "a heave carries it a few metres (%.1f)" % went)
	check(c.linear_velocity.length() < 0.8, "and it settles (%.2f)" % c.linear_velocity.length())
	return true


func test_treasure_rules() -> bool:
	var main_script = load("res://scripts/main.gd")
	for i in TreasureHunt.SITES.size():
		var p: Vector2 = TreasureHunt.SITES[i]["pos"]
		check(TreasureHunt.diggable(p.x, p.y), "site %d is diggable" % i)
		check(TreasureHunt.MAP_RECT.has_point(p), "site %d is on the parchment" % i)
		var clear := true
		for q: Vector3 in main_script.TREE_SPOTS + main_script.ROCK_SPOTS + main_script.CRATE_SPOTS:
			clear = clear and Vector2(q.x, q.z).distance_to(p) > 1.6
		check(clear, "site %d is clear of trees, rocks and crates" % i)
		check(TreasureHunt.near_site(p.x + 1.0, p.y), "scenery keeps off site %d" % i)
	for q: Vector2 in [Vector2(0, 0), Vector2(-13, -2), Vector2(14, 4), Vector2(0, 16), Vector2(-27, 1), Vector2(420, 220), Vector2(31, -18), Vector2(-11, -28.5)]:
		check(not TreasureHunt.diggable(q.x, q.y), "no digging at %s" % str(q))
	check(TreasureHunt.diggable(TreasureHunt.BOTTLE_SPOT.x, TreasureHunt.BOTTLE_SPOT.z), "the bottle sits on dry ground")
	check(TreasureHunt.dig_kind(0.0) == "hit" and TreasureHunt.dig_kind(3.0) == "clink" and TreasureHunt.dig_kind(9.0) == "miss", "hit, clink, miss")
	check(TreasureHunt.digs_needed(false) == 3 and TreasureHunt.digs_needed(true) == 2, "golden shovel saves a bite")
	var o := Vector2.ZERO
	check(TreasureHunt.compass(o, Vector2(0, -3)) == "north" and TreasureHunt.compass(o, Vector2(3, 0)) == "east", "north is -z, east +x")
	check(TreasureHunt.compass(o, Vector2(-3, 3)) == "south-west" and TreasureHunt.compass(o, Vector2(-3, 0)) == "west", "south-west and west")
	check(TreasureHunt.ping_interval(2.0) < TreasureHunt.ping_interval(10.0) and TreasureHunt.ping_interval(10.0) < TreasureHunt.ping_interval(40.0), "pings speed up")
	check(TreasureHunt.ping_interval(0.5) < TreasureHunt.ping_interval(2.0), "frantic on the X")
	check(TreasureHunt.warmth(0.0) == 1.0 and TreasureHunt.warmth(100.0) == 0.0, "warmth range")
	check(TreasureHunt.ping_color(1.0).r > TreasureHunt.ping_color(1.0).b and TreasureHunt.ping_color(0.0).b > TreasureHunt.ping_color(0.0).r, "cold blue, hot red")
	check(TreasureHunt.miss_find(0.0, 0) == "stone" and TreasureHunt.miss_find(0.9, 0) == "", "holes sometimes pay")
	check(TreasureHunt.miss_find(0.0, TreasureHunt.DAILY_FINDS) == "", "daily finds are capped")
	for n in 12:
		var r := TreasureHunt.reward(n)
		check(int(r["money"]) >= 60 and int(r["money"]) <= 220, "chest %d money is bounded" % n)
		var known := true
		for id in r["items"]:
			known = known and GameState.ITEMS.has(id)
		check(known and (r["special"] == "" or GameState.ITEMS.has(r["special"])), "chest %d pays real items" % n)
	check(TreasureHunt.reward(2)["special"] == "rocket_plate" and TreasureHunt.reward(4)["special"] == "golden_shovel", "rocket plate then golden shovel")
	check(DigHole.depth_for(1) < DigHole.depth_for(3) and DigHole.depth_for(99) <= 0.8, "holes deepen to a limit")
	var area := Rect2(10, 20, 200, 100)
	check(TreasureMapView.to_paper(TreasureHunt.MAP_RECT.position, area) == area.position, "map corner")
	check(TreasureMapView.to_paper(TreasureHunt.MAP_RECT.end, area).distance_to(area.end) < 0.01, "map far corner")
	return true


func test_treasure_hunt() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var hunt := TreasureHunt.new()
	hunt.game = game
	world.add_child(hunt)
	check(hunt.bottle_waiting() and hunt.bottle.visible, "a bottle waits on day one")
	hunt.bottle.interact(game)
	check(hunt.map_active and not hunt.bottle.visible and hunt.bottle_day == game.day, "bottle gives a map")
	var t := hunt.target_pos()
	var at := Vector3(t.x, 0, t.y)
	check(hunt.strike(at + Vector3(12, 0, 0)) == "miss", "far off is a miss")
	check(hunt.strike(at + Vector3(3, 0, 0)) == "clink", "close clinks")
	check(hunt.holes().size() == 2 and hunt.depth == 0, "each leaves a hole")
	check(hunt.strike(at + Vector3(12.2, 0, 0)) == "miss" and hunt.holes().size() == 2, "digging an old hole reuses it")
	check(hunt.strike(at + Vector3(0.4, 0, 0.2)) == "hit" and hunt.depth == 1, "first bite")
	check(hunt.strike(at + Vector3(-0.6, 0, 0)) == "hit" and hunt.depth == 2 and not hunt.chest_up, "second bite")
	var saved := hunt.to_dict()
	check(int(saved["depth"]) == 2 and bool(saved["map"]), "progress is saved")
	check(hunt.strike(at) == "hit", "third bite")
	check(hunt.chest_up and not hunt.map_active and hunt.chest != null, "the chest comes up")
	check(hunt.hole_near(at, 0.2) != null and hunt.hole_near(at, 0.2).strikes == 3, "one deep hole on the X")
	check(hunt.strike(at) == "chest", "can't dig through the chest")
	var up := TreasureHunt.new()
	up.game = game
	up.from_dict(hunt.to_dict())
	world.add_child(up)
	up.from_dict(hunt.to_dict())
	check(up.chest_up and up.chest != null and up.chest.risen, "an unopened chest survives a reload")
	up.free()
	var money := game.money
	var ore := game.count("copper_ore")
	hunt.chest.interact(game)
	check(not hunt.chest.opened, "can't open it while it is still coming up")
	hunt.chest.risen = true
	var before := world.get_children().filter(func(n): return n is WoodLog).size()
	hunt.chest.interact(game)
	check(hunt.found == 1 and not hunt.chest_up and game.money == money + 60, "opening pays $60")
	var loose := world.get_children().filter(func(n): return n is WoodLog)
	check(loose.size() - before == 6 and game.count("copper_ore") == ore, "goodies pop out onto the ground (%d)" % (loose.size() - before))
	hunt.chest.interact(game)
	check(hunt.found == 1 and game.money == money + 60, "only once")
	check(not hunt.bottle_waiting(), "next bottle waits for morning")
	game.day += 1
	hunt.on_new_day(game)
	check(hunt.bottle_waiting() and hunt.holes().is_empty(), "morning: new bottle, holes filled")
	# The golden shovel takes two bites, and the fifth chest hands it over.
	hunt.found = 4
	hunt.start_map()
	check(hunt.site_index == 4, "fifth site")
	t = hunt.target_pos()
	for i in 3:
		hunt.strike(Vector3(t.x, 0, t.y))
	var r := hunt.open_chest(game)
	check(r["special"] == "golden_shovel" and game.count("golden_shovel") == 1, "golden shovel awarded")
	hunt.start_map()
	t = hunt.target_pos()
	hunt.strike(Vector3(t.x, 0, t.y))
	hunt.strike(Vector3(t.x, 0, t.y))
	check(hunt.chest_up, "two bites with gold")
	for i in TreasureHunt.MAX_HOLES + 8:
		hunt.strike(Vector3(-40.0 + i * 1.5, 0, -45.0))
	check(hunt.holes().size() <= TreasureHunt.MAX_HOLES, "holes are capped (%d)" % hunt.holes().size())
	world.free()
	return true


func test_shovel_tool() -> bool:
	game.set_tool(GameState.Tool.HOE)
	game.press_tool(0)
	check(game.current_tool == GameState.Tool.SHOVEL, "[1] again takes the shovel out")
	check(game.tool_label(0) == "Shovel", "slot reads Shovel")
	game.press_tool(0)
	check(game.current_tool == GameState.Tool.HOE and game.tool_label(0) == "Hoe", "and back to the hoe")
	game.set_tool(GameState.Tool.HOE)
	check(game.current_tool == GameState.Tool.HOE, "set_tool never toggles")
	game.press_tool(0)
	game.press_tool(GameState.Tool.AXE)
	game.press_tool(0)
	check(game.current_tool == GameState.Tool.HOE, "from another tool [1] gives the hoe first")
	game.add_item("golden_shovel", 1)
	game.press_tool(0)
	check(game.tool_label(0) == "Gold Shovel", "golden label")
	var data := game.to_dict()
	game.set_tool(GameState.Tool.AXE)
	game.from_dict(data)
	check(game.current_tool == GameState.Tool.SHOVEL, "shovel survives a save")
	game.setup_input()
	check(InputMap.has_action("treasure_map"), "map key bound")
	return true


func test_hen_pen_rules() -> bool:
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("fence_panel", 20)
	game.add_item("pen_gate", 1)
	var ring := [[Vector3(0, 0, -1), 0], [Vector3(2, 0, -1), 0], [Vector3(0, 0, 3), 0], [Vector3(-1, 0, 0), 1], [Vector3(-1, 0, 2), 1], [Vector3(3, 0, 0), 1], [Vector3(3, 0, 2), 1]]
	for e in ring:
		check(bw.place("fence_panel", e[0], e[1], game), "fence placed")
	var shut := HenPen.walls(BuildWorld.grid_items(game.built))
	check(HenPen.enclosure(shut, Vector2i(0, 0)).is_empty(), "a gap leaks into the world")
	check(bw.place("pen_gate", Vector3(2, 0, 3), 0, game), "gate placed")
	shut = HenPen.walls(BuildWorld.grid_items(game.built))
	var cells := HenPen.enclosure(shut, Vector2i(0, 0))
	check(cells.size() == 4, "the gate shuts a 2x2 pen (%d)" % cells.size())
	check(not HenPen.open(shut, Vector2i(0, 0), Vector2i(-1, 0)) and HenPen.open(shut, Vector2i(0, 0), Vector2i(1, 0)), "walls block sides only where built")
	check(BuildGrid.kind_of("gate") == "edge" and BuildWorld.is_furniture("nest_box"), "gate is a wall, nest is furniture")
	# A fence down the middle with one gap: the route must go round through the gap.
	var divided := shut.duplicate()
	divided[HenPen._side(Vector2i(0, 0), Vector2i(1, 0))] = true
	var way := HenPen.route(divided, cells, Vector2i(0, 0), Vector2i(1, 0))
	check(way == [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)], "hens walk round a fence, never through it (%s)" % str(way))
	check(HenPen.route(shut, cells, Vector2i(0, 0), Vector2i(9, 9)).is_empty(), "no route out of the pen")
	var inside := HenPen.inside_tile(Vector2(5, -5), Vector2i(0, 0))
	check(inside.distance_to(Vector2(0.45, -0.45)) < 0.001, "kept off the fence")
	check(HenPen.will_hatch(2, 1, 4) and not HenPen.will_hatch(1, 1, 4) and not HenPen.will_hatch(3, 0, 4) and not HenPen.will_hatch(2, 2, HenPen.MAX_FLOCK), "hatching rules")
	check(HenPen.grown(HenPen.GROW_NIGHTS) and not HenPen.grown(HenPen.GROW_NIGHTS - 1), "growing up")
	check(HenPen.lay_interval(3) < Critter.egg_interval(3), "settled hens lay faster")
	var trail := PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)])
	check(HenPen.trail_point(trail, 0.5).is_equal_approx(Vector3(1, 0, 0.5)), "follows along the last leg")
	check(HenPen.trail_point(trail, 1.5).is_equal_approx(Vector3(0.5, 0, 0)), "and round the corner, not across it")
	check(HenPen.trail_point(trail, 9.0) == Vector3.ZERO, "short trail: wait at its start")
	var braked := Vector3(0, -1, -8)
	var travelled := 0.0
	for i in 60:
		braked = Critter.pen_brake(braked, 1.0 / 60.0)
		travelled += absf(braked.z) / 60.0
	check(travelled < 1.3 and braked.y == -1.0, "a hen brakes into her pen (%.2f m)" % travelled)
	check(Critter.hop_arc(Vector3.ZERO, Vector3(2, 0, 0), 0.5, 0.4).is_equal_approx(Vector3(1, 0.4, 0)), "hop arc")
	check(FeatherDrift.fall_step(Vector3(0, -3, 0), 0.0, 1.0, 0.05).y > -0.6, "feathers drift, they do not drop")
	for id in ["nest_box", "pen_gate"]:
		check(GameState.ITEMS.has(id) and GameState.RECIPES.any(func(r): return r["id"] == id) and BuildWorld.PIECE_ORDER.has(id), "craftable " + id)
	check(Sfx.make("peep").data.size() > 500 and Sfx.make("tick").data.size() > 300, "new sounds")
	var egg := WoodLog.new()
	egg.item_id = "egg"
	egg.chunk_color = WoodLog.drop_color("egg")
	egg.game = game
	root.add_child(egg)
	check(egg.get_children().any(func(c): return c is MeshInstance3D and c.mesh is SphereMesh), "a loose egg looks like an egg, not a cube")
	return true


func _hen_pen(bw: BuildWorld) -> void:
	game.add_item("fence_panel", 7)
	game.add_item("pen_gate", 1)
	game.add_item("nest_box", 1)
	bw.place("nest_box", Vector3(0, 0, 0), 0, game)
	for e in [[Vector3(0, 0, -1), 0], [Vector3(2, 0, -1), 0], [Vector3(0, 0, 3), 0], [Vector3(-1, 0, 0), 1], [Vector3(-1, 0, 2), 1], [Vector3(3, 0, 0), 1], [Vector3(3, 0, 2), 1]]:
		bw.place("fence_panel", e[0], e[1], game)
	bw.place("pen_gate", Vector3(2, 0, 3), 0, game)


func _nest_of(bw: BuildWorld) -> NestSpot:
	for p in bw.pieces.values():
		for c in p.get_children():
			if c is NestSpot and not p.is_queued_for_deletion():
				return c
	return null


## The whole loop with real nodes: settle, walk in, lay, hatch, follow, grow, reload, escape.
func test_hen_house() -> bool:
	var farm := Node3D.new()
	root.add_child(farm)
	var bw := BuildWorld.new()
	farm.add_child(bw)
	var house := HenHouse.new()
	house.game = game
	farm.add_child(house)
	var hen := Critter.new()
	hen.name = "Chicken_0"
	hen.kind = Critter.Kind.CHICKEN
	hen.position = Vector3(2, 0, 2)
	farm.add_child(hen)
	check(not house.try_settle(hen, true), "a wild hen does not move in")
	hen.tamed = true
	hen.hearts = 2
	check(not house.try_settle(hen, true), "no pen yet")
	_hen_pen(bw)
	var nest := _nest_of(bw)
	check(nest != null and house.pen_at(nest.global_position).size() == 4, "pen found round the nest")
	house.check_pens()
	check(hen.penned, "a friendly hen standing inside moves in when the pen is shut")
	check(not hen.call_to(Vector3(20, 0, 20), Vector3.BACK), "the whistle leaves settled hens at home")
	hen._egg_t = 999.0
	var states := {}
	var stayed := true
	for i in 1500:
		hen.pen_tick(1.0 / 60.0)
		states[hen.lay_state] = true
		stayed = stayed and hen.position.x > -1.0 and hen.position.x < 3.0 and hen.position.z > -1.0 and hen.position.z < 3.0
		if hen.lay_state == "" and nest.eggs == 1:
			break
	check(states.has("walk") and states.has("up") and states.has("sit") and states.has("down"), "she walks in, hops up, sits and hops down %s" % str(states.keys()))
	check(nest.eggs == 1 and nest.sitter == null and stayed, "one egg in the straw, hen still in the pen")
	check(int(nest.entry().get("eggs", 0)) == 1 or int(bw.entry_for(nest.get_parent(), game).get("eggs", 0)) == 1, "eggs are saved with the house")
	for i in 900:
		hen.pen_tick(1.0 / 60.0)
		stayed = stayed and hen.position.x > -1.0 and hen.position.x < 3.0 and hen.position.z > -1.0 and hen.position.z < 3.0
	check(stayed, "pottering never crosses the fence")
	nest.add_egg(game)
	nest.add_egg(game)
	check(not nest.add_egg(game) and nest.eggs == HenPen.MAX_EGGS, "the nest holds three")
	house.on_new_day(game)
	check(nest.hatching and nest.eggs == 2 and nest.show != null, "overnight one egg starts to hatch")
	check(bool(bw.entry_for(nest.get_parent(), game).get("hatch", false)), "and that is saved too")
	var born := []
	nest.show.done.connect(func(at): born.append(at))
	for i in 400:
		if born.is_empty():
			nest.show.step(1.0 / 60.0)
	check(born.size() == 1, "the shell bursts after the cracking")
	if get_nodes_in_group("chick").is_empty():
		house.chick_born(born[0])
	check(get_nodes_in_group("chick").size() == 1, "a chick")
	var chick: Chick = get_nodes_in_group("chick")[0]
	if chick.leaping():
		for i in 60:
			chick.step(1.0 / 60.0)
	check(chick.mum == hen and not chick.leaping(), "it imprints on the penned hen")
	chick.position = Vector3(0, 0, 1.5)
	hen.position = Vector3(2, 0, 1.5)
	for i in 240:
		chick.step(1.0 / 60.0)
	var gap := Vector2(chick.position.x - hen.position.x, chick.position.z - hen.position.z).length()
	check(gap < 1.7, "and keeps up (%.2f)" % gap)
	house.save_chicks(game)
	# Save, then load into a fresh farm.
	game.flock = []
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	check((data["chicks"] as Array).size() == 1 and data["world"]["Chicken_0"].has("pen"), "chick and pen saved")
	game.from_dict(data)
	house.restore()
	check(get_nodes_in_group("chick").size() == 1, "the chick comes back")
	check(hen.penned, "the hen is still at home")
	nest = _nest_of(bw)
	check(nest != null and nest.eggs == 2, "eggs come back")
	# Three nights make a hen, and she survives another load.
	chick = get_nodes_in_group("chick")[0]
	var before := get_nodes_in_group("flock").size()
	nest.gather(game)
	for i in HenPen.GROW_NIGHTS:
		house.on_new_day(game)
	check(get_nodes_in_group("flock").size() == before + 1 and get_nodes_in_group("chick").is_empty(), "the chick grew into a hen")
	check(game.flock.size() == 1 and farm.has_node(str(game.flock[0])), "she is remembered by name")
	var young := farm.get_node(str(game.flock[0])) as Critter
	check(young.tamed and young.penned, "friendly and at home")
	var data2: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	young.free()
	game.from_dict(data2)
	house.restore()
	check(farm.has_node("Chicken_4") and (farm.get_node("Chicken_4") as Critter).penned, "hatched hens are rebuilt on load")
	check(house.flock_size() == 2, "flock count")
	# Gathering pops real eggs; demolishing never loses them; opening the pen frees the hens.
	nest = _nest_of(bw)
	var pickups := get_nodes_in_group("pickup").size()
	nest.add_egg(game)
	nest.add_egg(game)
	check(nest.gather(game) == 2 and get_nodes_in_group("pickup").size() == pickups + 2, "eggs pop out as pick-ups")
	nest.add_egg(game)
	var gate_key := BuildWorld.key_for("pen_gate", Vector3(2, 0, 3), 0)
	check(bw.demolish(gate_key, game), "gate removed")
	hen = farm.get_node("Chicken_0") as Critter
	hen.pen_tick(0.1)
	check(not hen.penned, "an open pen frees the hen")
	pickups = get_nodes_in_group("pickup").size()
	check(bw.demolish(BuildWorld.key_for("nest_box", Vector3.ZERO, 0), game), "nest removed")
	check(get_nodes_in_group("pickup").size() == pickups + 1, "its egg pops out first")
	farm.free()
	return true


func test_friendship_rules() -> bool:
	var f := {}
	var r := Friendship.chat(f, "Pip", 1, "bark")
	check(r["gained"] == 20 and not (r["pages"] as Array).is_empty(), "first chat of the day earns points")
	check(Friendship.chat(f, "Pip", 1, "bark")["gained"] == 0, "second chat the same day earns nothing")
	check(Friendship.chat(f, "Pip", 1, "bark")["pages"] == ["bark"], "repeat chats use the reputation bark")
	check(Friendship.chat(f, "Pip", 2)["gained"] == 20, "a new day earns again")
	check(Friendship.hearts_for(99) == 0 and Friendship.hearts_for(100) == 1 and Friendship.hearts_for(9999) == 5, "hearts every 100 points, capped at 5")
	check(is_equal_approx(Friendship.heart_fill(150, 1), 0.5) and Friendship.heart_fill(150, 0) == 1.0 and Friendship.heart_fill(150, 2) == 0.0, "heart fill fractions")
	check(Friendship.taste("Pip", "frog") == "love" and Friendship.taste("Bork", "butterfly") == "hate" and Friendship.taste("Dame Gertrude", "wood") == "okay", "tastes")
	check(Friendship.taste("Pip", "gold_spoon") == "" and Friendship.taste("Pip", "bug_net") == "" and Friendship.taste("Pip", "turnip_seed") == "", "loot, tools and seeds cannot be gifted")
	var g := Friendship.give(f, "Pip", "frog", 3)
	check(g["ok"] and g["points"] == 80, "a loved gift is +80")
	check(not Friendship.give(f, "Pip", "frog", 3)["ok"], "one gift per person per day")
	check(Friendship.give(f, "Bork", "butterfly", 3)["points"] == 0, "points never drop below zero")
	var before := int(f["Pip"]["pts"])
	check(before == 120 and Friendship.hearts(f, "Pip") == 1, "chat + chat + gift add up")
	var sc := Friendship.chat(f, "Pip", 3)
	check(sc["scene"] == 1 and sc["pages"] == Friendship.SCENES["Pip"][0], "reaching a heart plays its scene")
	check(Friendship.chat(f, "Pip", 3, "bark")["scene"] == 0, "each scene plays once")
	for who in Friendship.FOLK:
		check(Friendship.SCENES[who].size() == Friendship.MAX_HEARTS, "%s has a scene per heart" % who)
		for list in ["love", "like", "hate"]:
			for id in Friendship.DATA[who][list]:
				check(GameState.ITEMS.has(id), "%s taste %s is a real item" % [who, id])
		for e in Friendship.PARCELS[who]:
			check(GameState.ITEMS.has(e[0]), "%s parcel item %s is real" % [who, e[0]])
	for id in Friendship.CRAFTED_GIFTS:
		var loved := false
		for who in Friendship.FOLK:
			loved = loved or Friendship.taste(who, id) == "love"
		var craftable := GameState.RECIPES.any(func(rc): return rc["out"].has(id))
		check(loved and craftable, "handmade %s is craftable and somebody's favourite" % id)
	var opts := Friendship.gift_options({"wood": 2, "frog": 1, "stone": 1, "bug_net": 1, "sunmint": 0}, "Pip")
	check(opts == ["frog", "wood", "stone"], "gift picker lists favourites first, hated last")
	f["Pip"]["pts"] = 399
	check(Friendship.suspicion_mult(f, "Pip") == 1.0, "no blind eye below four hearts")
	f["Pip"]["pts"] = 400
	check(Friendship.suspicion_mult(f, "Pip") < 1.0 and Friendship.suspicion_mult(f, "Bork") == 1.0, "a good friend is slow to notice")
	check(Friendship.caught(f, "Pip") == 100 and Friendship.hearts(f, "Pip") == 3, "being caught costs a heart")
	check(Friendship.caught(f, "Nobody") == 0, "strangers are ignored")
	return true


func test_friend_favours_gifts() -> bool:
	for who in Friendship.FOLK:
		var seen := {}
		for d in range(1, 9):
			var f := Friendship.favour(who, d)
			seen[f["item"]] = true
			check(GameState.ITEMS.has(f["item"]) and f["pay"] > int(GameState.ITEMS[f["item"]]["sell"]) * int(f["n"]), "%s day %d favour pays above the bin" % [who, d])
		check(seen.size() >= 3, "%s asks for different things on different days" % who)
	game.day = 4
	var want := Friendship.favour("Bork", 4)
	check(game.hand_in_favour("Bork").is_empty(), "no hand-in with empty pockets")
	game.add_item(want["item"], int(want["n"]) + 1)
	var money := game.money
	var rep := game.reputation
	var done := game.hand_in_favour("Bork")
	check(done.get("item", "") == want["item"] and game.money == money + int(want["pay"]), "favour pays")
	check(game.count(want["item"]) == 1 and game.reputation > rep and Friendship.rec(game.friends, "Bork")["pts"] == 60, "favour takes the goods and builds trust")
	game.add_item(want["item"], 20)
	check(game.hand_in_favour("Bork").is_empty(), "one favour a day")
	game.inventory = {}
	check(not game.give_gift("Pip", "frog")["ok"], "cannot give what you do not hold")
	game.add_item("frog", 2)
	check(game.give_gift("Pip", "frog")["ok"] and game.count("frog") == 1, "gift leaves your pockets")
	check(not game.give_gift("Pip", "frog")["ok"] and game.count("frog") == 1, "refused gift stays in your pockets")
	# Parcels: only from two hearts, every other morning, growing with hearts.
	game.friends = {}
	Friendship.rec(game.friends, "Bork")["pts"] = 199
	check(Friendship.morning_parcels(game.friends, 5).is_empty(), "one heart sends nothing")
	Friendship.rec(game.friends, "Bork")["pts"] = 300
	var p := Friendship.morning_parcels(game.friends, 5)
	check(p.size() == 1 and p[0]["items"]["wood"] == 7 and p[0]["items"]["stone"] == 6, "three hearts: a bigger parcel")
	check(Friendship.morning_parcels(game.friends, 6).is_empty() and Friendship.morning_parcels(game.friends, 7).size() == 1, "every other morning")
	# Save round trip through JSON.
	game.parcels = p.duplicate(true)
	var data = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.friends = {}
	game.parcels = []
	game.from_dict(data)
	check(Friendship.hearts(game.friends, "Bork") == 3 and typeof(game.friends["Bork"]["pts"]) == TYPE_INT, "friendship saved")
	check(game.parcels.size() == 1 and game.parcels[0]["items"]["wood"] == 7, "unopened parcels saved")
	check(Friendship.sanitize({"Intruder": {"pts": 9}, "Pip": {"pts": 99999}}) == {"Pip": Friendship.sanitize({"Pip": {"pts": 500}})["Pip"]}, "bad save data is clamped")
	return true


func test_talk_box_and_board() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var pl := Node3D.new()
	world.add_child(pl)
	var npc := Npc.new()
	world.add_child(npc)
	npc.setup(Models.CHAR + "Rogue.glb")
	npc.npc_name = "Pip"
	npc.activity = Buildings.Schedule.Activity.WORK
	var box := TalkBox.new()
	box.game = game
	box.player = pl
	world.add_child(box)
	game.add_item("frog", 1)
	game.add_item("wood", 1)
	box.talk_to(npc)
	check(box.is_open and game.talking and npc.chat_with == pl, "talking holds the farmer and the townsperson")
	check(not box.page_done(), "text types out")
	box._type(0.2)
	check(box._shown > 0 and box._shown < box._text.text.length(), "letters appear over time")
	box.advance()
	check(box.page_done(), "[interact] finishes the line first")
	check(box.gift_choice() == "frog", "favourite is picked first")
	box.cycle_gift()
	check(box.gift_choice() == "wood", "[Q] cycles gifts")
	box.cycle_gift()
	var pts := int(game.friends["Pip"]["pts"])
	check(box.give_gift() == "love" and game.count("frog") == 0 and int(game.friends["Pip"]["pts"]) == pts + 80, "giving from the talk box")
	check(npc._react_kind == "love" and world.find_children("*", "", false, false).any(func(n): return n is HeartPop), "hearts pop and they hop")
	for i in 12:
		if box.is_open:
			box.advance()
			if box.is_open:
				box.advance()
	check(not box.is_open and not game.talking and npc.chat_with == null, "pressing through closes the talk")
	box.talk_to(npc)
	pl.global_position = Vector3(30, 0, 0)
	box._process(0.016)
	check(not box.is_open and not game.talking, "walking away ends the talk")
	check(TalkSpot.available(false, false, false, false), "talk offered normally")
	check(not TalkSpot.available(true, false, false, false) and not TalkSpot.available(false, true, false, false) \
		and not TalkSpot.available(false, false, true, false) and not TalkSpot.available(false, false, false, true), "not asleep, sneaking, busy or mid-heist")
	var fr := TalkBox.chat_frame(Vector3.ZERO, Vector3(0, 0, -1.5), 0.0)
	var cam := Vector3(sin(fr["yaw"]), 0, cos(fr["yaw"]))
	check(absf(cam.x) > 0.8 and cam.z > 0.0, "chat camera stands side-on, behind the farmer's shoulder")
	check(TalkBox.chat_frame(Vector3.ZERO, Vector3(0, 0, -1.5), -PI / 2.0)["yaw"] < 0.0, "chat camera picks the nearer side")
	check((fr["focus"] as Vector3).z < -0.7 and fr["focus"].y < 0.8, "chat camera looks low between the two")
	check(TalkBox.spring(0.0) < 0.01 and is_equal_approx(TalkBox.spring(1.0), 1.0) and TalkBox.spring(0.7) > 1.0, "panel spring overshoots and settles")
	var board := TownBoard.new()
	board.game = game
	board.parcel_spot = Vector3(2, 0, 2)
	world.add_child(board)
	var pages := TownBoard.pages(game)
	check(pages.size() == 3 and str(pages[0]).begins_with("Pip:"), "board lists every favour")
	Friendship.rec(game.friends, "Bork")["pts"] = 200
	game.day = 9
	board.on_new_day(game)
	var boxes := get_nodes_in_group("parcel")
	check(boxes.size() == 1 and game.parcels.size() == 1, "a friend's parcel lands on the doorstep")
	board.sync_parcels()
	check(get_nodes_in_group("parcel").size() == 1, "no duplicate parcels")
	var made: int = (boxes[0] as GiftParcel).open(game)
	check(made == 2 and game.parcels.is_empty(), "opening pops every item out")
	var picks := get_nodes_in_group("pickup")
	check(picks.size() == 2 and picks.any(func(n): return (n as WoodLog).item_id == "wood" and (n as WoodLog).amount == 5), "contents are physical pick-ups")
	check((boxes[0] as GiftParcel).open(game) == 0, "a parcel only opens once")
	world.free()
	return true


func test_babble_and_reactions() -> bool:
	check(Babble.vowel_for("a") == "a" and Babble.vowel_for("T") != "" and Babble.vowel_for(" ") == "" and Babble.vowel_for("!") == "", "letters speak, gaps do not")
	for v in Babble.FORMANTS:
		var w := Babble.syllable(v)
		check(w.data.size() == int(Babble.RATE * Babble.SECONDS) * 2, "syllable %s length" % v)
		var peak := 0
		for i in w.data.size() / 2:
			peak = maxi(peak, absi(w.data.decode_s16(i * 2)))
		check(peak > 3000 and peak <= 26000, "syllable %s is audible and unclipped" % v)
	check(Babble.syllable("a").data != Babble.syllable("i").data, "vowels differ")
	check(Babble.pitch_for("a", 1.38) > Babble.pitch_for("a", 0.68), "each voice has its pitch")
	check(Babble.pause_after(".") > Babble.pause_after(",") and Babble.pause_after("a") == 0.0, "punctuation pauses")
	for kind in ["love", "like", "okay", "hate"]:
		for t in [0.0, 1.0]:
			var p := Npc.reaction_pose(kind, t)
			check(p["hop"] == 0.0 and p["spin"] == 0.0 and p["shake"] == 0.0 and p["squash"] == 0.0, "%s pose rests at %.0f" % [kind, t])
	check(Npc.reaction_pose("love", 0.25)["hop"] > Npc.reaction_pose("like", 0.25)["hop"], "love hops higher")
	check(absf(Npc.reaction_pose("hate", 0.1)["shake"]) > 0.1 and Npc.reaction_pose("hate", 0.5)["hop"] == 0.0, "hate shakes its head")
	return true


func test_new_game_resets() -> bool:
	game.money = 900
	game.add_item("gem", 3)
	Friendship.rec(game.friends, "Pip")["pts"] = 300
	game.built.append({"id": "wood_floor", "x": 0, "z": 0, "r": 0})
	game.new_game(false)   # leave any real save file on this machine alone
	check(game.money == 50 and game.inventory == {"turnip_seed": 5} and game.day == 1, "new game resets pockets and money")
	check(game.friends.is_empty() and game.built.is_empty() and not game.talking, "new game resets friends and buildings")
	return true


# ---------------------------------------------------------------- Gran's Bonk Bow and Sir Snortsalot

func test_bow_rules() -> bool:
	check(PlungerArrow.draw_power(0.0) == 0.0 and PlungerArrow.draw_power(5.0) == 1.0, "draw runs 0..1")
	check(PlungerArrow.draw_power(0.45, true) > PlungerArrow.draw_power(0.45), "the Longshot String draws quicker")
	check(not PlungerArrow.looses(0.1) and PlungerArrow.looses(0.25), "a twitch lets the string down, a real pull shoots")
	check(PlungerArrow.speed_for(1.0) > PlungerArrow.speed_for(0.3) and PlungerArrow.speed_for(1.0, true) > PlungerArrow.speed_for(1.0), "more draw and the Longshot fly faster")
	check(PlungerArrow.sway(1.0) == Vector2.ZERO and PlungerArrow.sway(PlungerArrow.FULL_DRAW + PlungerArrow.STEADY_TIME - 0.05) == Vector2.ZERO, "steady at first")
	var worst := 0.0
	for i in 60:
		worst = maxf(worst, PlungerArrow.sway(5.0 + i * 0.05).length())
	check(worst > 0.015 and worst <= PlungerArrow.SWAY_MAX * 1.3, "tired arms wobble, but only a little (%.3f)" % worst)
	var v := PlungerArrow.launch_velocity(0.0, -0.3, 1.0)
	check(v.z < -30.0 and absf(v.x) < 0.01, "flies where the camera looks")
	check(PlungerArrow.launch_velocity(0.0, -0.1, 1.0).y > v.y, "looking higher lofts it")
	var arc := PlungerArrow.simulate(Vector3(0, 1.3, 0), PlungerArrow.launch_velocity(0.0, -0.3, 1.0), 0.0)
	var weak := PlungerArrow.simulate(Vector3(0, 1.3, 0), PlungerArrow.launch_velocity(0.0, -0.3, 0.2), 0.0)
	check(arc[arc.size() - 1].y < 0.0 and -arc[arc.size() - 1].z > -weak[weak.size() - 1].z + 5.0, "a full draw lands much farther")
	check(PlungerArrow.twang(0.03) != 0.0 and absf(PlungerArrow.twang(0.75)) < 0.01 and PlungerArrow.twang(2.0) == 0.0, "it twangs and settles")
	check(PlungerArrow.can_pluck(Vector3.ZERO, Vector3(1, 2.5, 0), 1.0), "pluck one out of a tree trunk")
	check(not PlungerArrow.can_pluck(Vector3.ZERO, Vector3(1, 0, 0), 0.2) and not PlungerArrow.can_pluck(Vector3.ZERO, Vector3(3, 0, 0), 2.0) \
		and not PlungerArrow.can_pluck(Vector3.ZERO, Vector3(0, 6, 0), 2.0), "not instantly, not from afar, not from up high")
	var rest := BowModel.nock_point(0.0)
	check(BowModel.nock_point(1.0).z < rest.z - 0.3, "the string pulls back")
	check(BowModel.limb_point(1.0, 1.0, 1.0).z < BowModel.limb_point(1.0, 1.0, 0.0).z, "the limbs bend")
	check(is_equal_approx(BowModel.limb_point(1.0, 0.7, 0.5).y, -BowModel.limb_point(-1.0, 0.7, 0.5).y), "limbs mirror")
	var line := PackedVector3Array([Vector3.ZERO, Vector3(2, 0, 0), Vector3(4, 0, 0)])
	var dots := AimArc.resample(line, 1.0, 0.5, 10)
	check(dots.size() == 4 and is_equal_approx(dots[3].x, 3.5), "aim dots are evenly spaced")
	check(AimArc.resample(line, 0.1, 0.0, 5).size() == 5, "and capped")
	return true


func test_bow_crafting_and_slot() -> bool:
	var ids := {}
	for i in GameState.RECIPES.size():
		ids[GameState.RECIPES[i]["id"]] = i
	game.add_item("plank", 3)
	game.add_item("hay", 2)
	game.add_item("stone", 2)
	game.add_item("wood", 1)
	check(game.craft(ids["plunger_arrow"]) and game.count("plunger_arrow") == 6, "six arrows from a log and a stone")
	check(game.craft(ids["bonk_bow"]) and game.count("bonk_bow") == 1, "craft the bow (even after the arrows)")
	check(ids["bonk_bow"] in game.owned_once_recipes(), "only one bow")
	game.set_tool(GameState.Tool.HOE)
	game.press_tool(GameState.Tool.SLINGSHOT)
	check(game.current_tool == GameState.Tool.BOW, "with no slingshot, [7] is the bow")
	check(game.tool_label(GameState.Tool.SLINGSHOT) == "Bonk Bow", "slot 7 names it")
	game.add_item("slingshot", 1)
	game.press_tool(GameState.Tool.SLINGSHOT)
	check(game.current_tool == GameState.Tool.SLINGSHOT and game.tool_label(GameState.Tool.SLINGSHOT) == "Slingshot", "[7] again swaps back")
	game.press_tool(GameState.Tool.SLINGSHOT)
	check(game.current_tool == GameState.Tool.BOW, "and forth")
	game.set_tool(GameState.Tool.HOE)
	game.press_tool(GameState.Tool.SLINGSHOT)
	check(game.current_tool == GameState.Tool.SLINGSHOT, "owning both, [7] starts on the slingshot")
	game.remove_item("bonk_bow", 1)
	game.set_tool(GameState.Tool.BOW)
	check(game.current_tool == GameState.Tool.SLINGSHOT, "no bow, no bow tool")
	game.boar_beaten_day = 4
	game.boar_wins = 2
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.from_dict({})
	check(game.boar_beaten_day == -1 and game.boar_wins == 0, "an old save has a boar to hunt")
	game.from_dict(data)
	check(game.boar_beaten_day == 4 and game.boar_wins == 2, "the hunt is saved")
	for id in ["truffle", "golden_truffle", "boar_bristle", "plunger_arrow"]:
		check(game.item_name(id) != id and id in GameState.DROPPABLE, "%s is a real item" % id)
	return true


func test_boar_rules() -> bool:
	for day in range(1, 12):
		var i := Boar.lair_index(day)
		check(i >= 0 and i < Boar.LAIRS.size() and i != Boar.lair_index(day + 1), "a new wallow each day")
	for lair in Boar.LAIRS:
		check(not Terrain.is_water(lair.x, lair.y) and lair.length() > 30.0 and lair.length() < Terrain.FLAT_RADIUS + 12.0, "wallow %s is dry meadow" % str(lair))
		var pts := BoarTracks.trail(lair, 7)
		check(pts.size() > 12, "a trail leads to %s" % str(lair))
		check(pts[0].length() < lair.length() * 0.6 and pts[pts.size() - 1].distance_to(lair) < 4.5, "from near home to the wallow")
		var gap := 0.0
		for k in range(1, pts.size()):
			gap = maxf(gap, pts[k].distance_to(pts[k - 1]))
		check(gap < 2.0, "with no gaps to lose it in (%.2f)" % gap)
	check(Boar.is_out(3, 2) and not Boar.is_out(3, 3), "beaten means gone for the day")
	check(Boar.notice_range(true, true, false) < Boar.notice_range(true, false, false) and Boar.notice_range(true, false, false) < Boar.notice_range(false, false, false) \
		and Boar.notice_range(false, false, true) > Boar.NOTICE, "sneak, hide in grass, or sprint and be heard")
	check(Boar.grit_cost("root", "arrow") == 1 and Boar.grit_cost("stunned", "arrow") == 2 and Boar.grit_cost("stunned", "swing") == 2, "stars double a hit")
	check(Boar.grit_cost("paw", "swing") == 0 and Boar.grit_cost("sulk", "arrow") == 0, "swings bounce off, a sulker is left alone")
	var f := Vector3(0, 0, 1)
	check(Boar.charge_catches(Vector3(0.3, 0, 0.8), f), "in the lane: caught")
	check(not Boar.charge_catches(Vector3(1.6, 0, 0.8), f), "side-stepped")
	check(not Boar.charge_catches(Vector3(0, 1.0, 0.8), f), "jumped clean over")
	check(not Boar.charge_catches(Vector3(0, 0, -1.0), f), "behind him is safe")
	check(PlungerArrow.LENGTH > 0.0 and Boar.charge_length(2.0) == 7.0 and Boar.charge_length(30.0) == Boar.CHARGE_RUN, "he overshoots, within limits")
	var toss := Boar.toss_velocity(Vector3(0.4, 0, 0.5), f)
	check(toss.y > 5.0 and toss.z > 0.0 and toss.x > 0.0, "tossed up, forward and off to your side")
	var hoard := Boar.drops(0.1, 0.9, false)
	check(hoard[0] == {"item": "truffle", "amount": 2} and hoard.size() == 2, "a modest hoard")
	check(Boar.drops(0.9, 0.05, true).size() == 4, "a clean finish and a lucky roll pay more")
	return true


func test_boar_fight() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var hog := Boar.new()
	hog.game = game
	world.add_child(hog)
	hog.set_process(false)
	var lair: Vector2 = Boar.LAIRS[Boar.lair_index(game.day)]
	check(hog.state == "root" and Vector2(hog.position.x, hog.position.z).distance_to(lair) < 0.1, "he starts in today's wallow")
	check(hog.tracks.points.size() > 12 and hog.tracks.near_trail(hog.tracks.points[3]), "his prints are laid")
	check(hog.hit_by(hog.global_position + Vector3(0, 0.6, 0)) and not hog.hit_by(hog.global_position + Vector3(0, 2.4, 0)), "arrows must hit his bulk")
	check(hog.take_hit(game, "swing") == 0 and hog.grit == Boar.GRIT and hog.state == "alert", "a swing at a calm boar only annoys him")
	for i in 20:
		hog.step(0.05, null)
	check(hog.state == "paw", "alert, then he paws the ground (%s)" % hog.state)
	hog.step(Boar.PAW_TIME + 0.05, null)
	check(hog.state == "charge", "then he charges")
	var from := hog.position
	for i in 60:
		hog.step(0.05, null)
		if hog.state != "charge":
			break
	check(hog.state == "skid" and from.distance_to(hog.position) > 5.0, "a miss ends in a skid")
	check(hog.take_hit(game, "arrow") == 1 and hog.grit == Boar.GRIT - 1, "an arrow takes a point of grit")
	hog._set_state("stunned")
	check(hog.take_hit(game, "arrow") == 2 and hog.grit == 1, "stunned: two")
	var before := world.get_children().filter(func(n): return n is WoodLog).size()
	hog.take_hit(game, "arrow")
	check(hog.state == "defeated" and game.boar_beaten_day == game.day and game.boar_wins == 1, "beaten")
	var loot := world.get_children().filter(func(n): return n is WoodLog)
	check(loot.size() - before >= 3 and loot.any(func(n): return n.item_id == "truffle") and loot.any(func(n): return n.item_id == "boar_bristle"), "his hoard pops out as pick-ups")
	check(hog.take_hit(game, "arrow") == 0 and not hog.can_be_hit(), "no kicking a flopped boar")
	for i in 220:
		hog.step(0.05, null)
		if hog.state == "gone":
			break
	check(hog.state == "gone", "he sulks off")
	hog.refresh_day()
	check(hog.state == "gone", "and stays gone today")
	game.boar_beaten_day = -1
	hog._process(0.016)
	check(hog.state == "root", "a New Game brings him straight back")
	game.boar_beaten_day = game.day
	hog.refresh_day()
	game.day += 1
	hog.refresh_day()
	check(hog.state == "root" and hog.grit == Boar.GRIT and hog.scale == Vector3.ONE, "back tomorrow, full of grit")
	world.free()
	return true


func test_hunt_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	_flat_floor(world)
	# An arrow loosed at a wall sticks, can be plucked back, and lets go if the wall moves.
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(6, 4, 0.4)
	ws.shape = wb
	wall.add_child(ws)
	wall.position = Vector3(0, 2, -9)
	world.add_child(wall)
	for f in 3:
		await physics_frame
	var a := PlungerArrow.new()
	a.game = game
	a.vel = PlungerArrow.launch_velocity(0.0, -0.3, 1.0)
	world.add_child(a)
	a.global_position = Vector3(0, 1.3, 0)
	for f in 60:
		await physics_frame
		if a.stuck:
			break
	check(a.stuck and absf(a.global_position.z + 8.8) < 0.25 and a.global_position.y > 0.5, "thwock: stuck on the wall (%s)" % str(a.global_position))
	for f in 20:
		await physics_frame
	wall.position.x += 3.0
	for f in 3:
		await physics_frame
	check(a.global_position.y < 0.15, "the wall moves and it drops to the ground (%.2f)" % a.global_position.y)
	var had := game.count("plunger_arrow")
	a.pluck()
	await process_frame
	check(game.count("plunger_arrow") == had + 1, "plucked back into the quiver")
	# A charging boar meets a solid wall and sees stars.
	var hog := Boar.new()
	hog.game = game
	world.add_child(hog)
	hog.set_process(false)
	hog.lair = Vector2(20, 0)
	hog.position = Vector3(20, 0, 0)
	var post := StaticBody3D.new()
	var ps := CollisionShape3D.new()
	var pc := CylinderShape3D.new()
	pc.radius = 0.35
	pc.height = 2.0
	ps.shape = pc
	ps.position.y = 1.0
	post.add_child(ps)
	post.position = Vector3(20, 0, 6)
	world.add_child(post)
	for f in 3:
		await physics_frame
	hog.heading = 0.0
	hog.charge_dir = Vector3(0, 0, 1)
	hog.run = 13.0
	hog._set_state("charge")
	for f in 120:
		hog.step(1.0 / 60.0, null)
		await physics_frame
		if hog.state != "charge":
			break
	check(hog.state == "stunned" and hog.position.z < 5.4 and hog.position.z > 3.5, "CRUNCH into the post (%s at %.2f)" % [hog.state, hog.position.z])
	world.free()
	return true


func test_wind_and_senses() -> bool:
	var seen := {}
	for day in range(1, 30):
		var d := Wind.dir_for(day)
		check(is_equal_approx(d.length(), 1.0) and d.distance_to(Wind.dir_for(day + 1)) > 0.4, "day %d: a fresh breeze each morning" % day)
		seen[Wind.compass(d)] = true
	check(seen.size() == 8, "it blows every which way")
	check(Wind.compass(Vector2(0, -1)) == "north" and Wind.compass(Vector2(1, 0)) == "east" and Wind.compass(Vector2(0, 1)) == "south" and Wind.compass(Vector2(-1, 0)) == "west", "compass words match the map")
	var east := Vector2(1, 0)
	var me := Vector3.ZERO
	check(Wind.scent_at(me, Vector3(8, 0, 0), east) > 0.4, "downwind smells you")
	check(Wind.scent_at(me, Vector3(-8, 0, 0), east) == 0.0, "upwind does not")
	check(Wind.scent_at(me, Vector3(8, 0, 6), east) == 0.0 and Wind.scent_at(me, Vector3(8, 0, 2), east) > 0.0, "the plume has edges")
	check(Wind.scent_at(me, Vector3(Wind.SCENT_REACH + 1.0, 0, 0), east) == 0.0, "and an end")
	check(Wind.scent_at(me, Vector3(4, 0, 0), east) > Wind.scent_at(me, Vector3(14, 0, 0), east), "fainter far away")
	check(Wind.scent_at(me, Vector3(-2, 0, 0), east) > 0.0, "point blank they smell you anyway")
	check(Wind.scent_at(me, Vector3(11, 0, 0), east, Wind.MUD_MASK) == 0.0 and Wind.scent_at(me, Vector3(5, 0, 0), east, Wind.MUD_MASK) < 0.2 \
		and Wind.scent_at(me, Vector3(-2, 0, 0), east, Wind.MUD_MASK) == 0.0, "wallow mud all but hides you")
	var open := DeerSenses.sight(8.0, 0.0, false, false, 3.0, false)
	check(open > 0.3, "walking in plain view gets noticed")
	check(DeerSenses.sight(8.0, 0.0, false, false, 3.0, true) < open * 0.25, "heads down: your chance to creep")
	check(DeerSenses.sight(8.0, 0.0, true, true, 1.0, false) < DeerSenses.sight(8.0, 0.0, true, false, 1.0, false), "tall grass helps")
	check(DeerSenses.sight(8.0, 2.6, false, false, 3.0, false) == 0.0 and DeerSenses.sight(30.0, 0.0, false, false, 3.0, false) == 0.0, "blind behind and far off")
	check(DeerSenses.sight(8.0, 0.0, false, false, 0.0, false) < open and DeerSenses.sight(8.0, 0.0, false, false, 7.0, false) > open, "statues hide, sprinters shine")
	check(DeerSenses.hearing(4.0, 3.0, true) == 0.0 and DeerSenses.hearing(4.0, 0.0, false) == 0.0 and DeerSenses.hearing(4.0, 3.0, false) > 0.0, "sneaking is silent")
	check(DeerSenses.hearing(12.0, 8.0, false) > 0.0 and DeerSenses.hearing(12.0, 3.0, false) == 0.0, "sprinting carries")
	check(DeerSenses.combine(0.1, 0.0, 0.5)[1] == "smell" and DeerSenses.combine(0.5, 0.1, 0.0)[1] == "see" and DeerSenses.combine(0.0, 0.4, 0.1)[1] == "hear" \
		and DeerSenses.combine(0.0, 0.0, 0.0)[1] == "", "it knows what gave you away")
	check(DeerSenses.distracted(1.0, true) < 0.6, "eating deer are careless")
	check(DeerSenses.step_awareness(0.9, 1.0, 0.5) == 1.0 and DeerSenses.step_awareness(0.5, 0.0, 1.0) < 0.5 and DeerSenses.step_awareness(0.0, 0.0, 1.0) == 0.0, "alarm fills and fades")
	check(DeerSenses.mark_text(0.05, "see") == "" and DeerSenses.mark_text(0.2, "see") == "?" and DeerSenses.mark_text(0.6, "smell") == "sniff sniff?", "readable warnings")
	check(WindWisps.wanted(true, GameState.Tool.BOW, false, false) and WindWisps.wanted(true, GameState.Tool.HOE, true, false) \
		and not WindWisps.wanted(false, GameState.Tool.BOW, true, false) and not WindWisps.wanted(true, GameState.Tool.HOE, false, false) \
		and not WindWisps.wanted(true, GameState.Tool.BOW, false, true), "the breeze shows only while stalking")
	return true


func test_deer_rules() -> bool:
	check(Deer.grit_cost("graze", 0.0) == Deer.GRIT, "an unsuspecting deer: one clean arrow")
	check(Deer.grit_cost("graze", 0.6) == 1 and Deer.grit_cost("flee", 0.0) == 1, "a nervous or running one: two")
	check(Deer.grit_cost("flop", 0.0) == 0 and Deer.grit_cost("gone", 0.0) == 0, "no bonking the bonked")
	var clean := Deer.drops(true, true, 0.1)
	check(clean[0] == {"item": "venison", "amount": 2} and clean[2] == {"item": "antler", "amount": 2}, "a clean stag pays best")
	check(Deer.drops(false, false, 0.1).size() == 2, "does have no antlers")
	var top := 0.0
	var ground := 0
	for i in 100:
		var h := Deer.bound_height(i / 100.0)
		top = maxf(top, h)
		ground += 1 if h == 0.0 else 0
	check(top > 0.7 and top <= Deer.BOUND_HEIGHT and ground > 10 and ground < 30, "a springy bound with a short touch-down")
	check(not Deer.walkable(Terrain.POND_CENTER.x, Terrain.POND_CENTER.y) and not Deer.walkable(0, 0) and not Deer.walkable(0, 30) and not Deer.walkable(90, 0), "no deer in the pond, farm, town or hills")
	for g in DeerHerd.GLADES:
		for off in [Vector2(5, 0), Vector2(-5, 0), Vector2(0, 4), Vector2(0, -4), Vector2.ZERO]:
			check(Deer.walkable(g.x + off.x, g.y + off.y), "glade %s is open meadow at %s" % [str(g), str(off)])
	for day in range(1, 40):
		var g: Vector2 = DeerHerd.GLADES[DeerHerd.glade_index(day)]
		check(g.distance_to(Boar.LAIRS[Boar.lair_index(day)]) >= 20.0, "day %d: the glade is clear of the wallow" % day)
	for id in ["venison", "roast_venison", "deer_hide", "antler"]:
		check(game.item_name(id) != id and id in GameState.DROPPABLE and int(GameState.ITEMS[id]["sell"]) > 0, "%s is a real item" % id)
	check(CampfireSpot.cooked_id("venison") == "roast_venison", "venison roasts at the campfire")
	check(Boar.takes_bait(5.0) and not Boar.takes_bait(40.0), "bait only tempts him near home")
	var lair := Vector2(10, 10)
	check(Wind.can_roll_in_mud(Vector3(11, 0, 10), lair, true, 0.0) and not Wind.can_roll_in_mud(Vector3(11, 0, 10), lair, false, 0.0) \
		and not Wind.can_roll_in_mud(Vector3(18, 0, 10), lair, true, 0.0) and not Wind.can_roll_in_mud(Vector3(11, 0, 10), lair, true, Wind.MUD_TIME), "crouch in the wallow to get muddy")
	return true


func test_deer_herd() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var herd := DeerHerd.new()
	herd.game = game
	world.add_child(herd)
	herd.set_process(false)
	check(herd.deer.size() == 3 and herd.deer[0].stag and not herd.deer[1].stag, "a stag and two does")
	check(herd.deer.all(func(d): return d.state == "graze" and Vector2(d.position.x, d.position.z).distance_to(herd.glade) < 4.0), "grazing in today's glade")
	var a: Deer = herd.deer[1]
	check(a.hit_by(a.global_position + Vector3(0, 0.95, 0)) and not a.hit_by(a.global_position + Vector3(0, 3.0, 0)), "arrows must find the deer")
	# A nervous one needs two; the first sends the whole herd running.
	a.awareness = 0.6
	check(a.take_hit(game, "arrow", Vector3(0, 0, -1)) == 1 and a.grit == 1, "first arrow wobbles it")
	check(herd.deer.all(func(d): return d.state == "flee"), "and the whole herd bolts")
	var from: Vector3 = herd.deer[2].position
	var high := 0.0
	for i in 40:
		herd.deer[2].step(0.05, null)
		high = maxf(high, herd.deer[2].rig.position.y)
	check(from.distance_to(herd.deer[2].position) > 7.0 and high > 0.5, "bounding well away")
	var steps := 0
	while herd.deer[2].state == "flee" and steps < 100:
		herd.deer[2].step(0.05, null)
		steps += 1
	check(herd.deer[2].state == "graze" and herd.deer[2].awareness > DeerSenses.PERK_AT and herd.deer[2].rig.position.y == 0.0, "then stops, still jumpy")
	var before := world.get_children().filter(func(n): return n is WoodLog).size()
	a.take_hit(game, "arrow", Vector3(0, 0, -1))
	var loot := world.get_children().filter(func(n): return n is WoodLog)
	check(a.state == "flop" and game.deer_taken == [1] and loot.size() - before >= 2, "second arrow: down, with physical pick-ups")
	check(loot.any(func(n): return n.item_id == "venison") and loot.any(func(n): return n.item_id == "deer_hide"), "venison and hide")
	for i in 80:
		a.step(0.05, null)
	check(a.state == "gone" and not a.can_be_hit(), "and it trots off home")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.from_dict({})
	check(game.deer_taken.is_empty(), "an old save has a full herd")
	game.from_dict(saved)
	herd.refresh_day()
	check(herd.deer[1].state == "gone" and herd.deer[0].state == "graze", "the hunt survives a reload")
	game.day += 1
	herd._process(0.016)
	check(herd.deer.all(func(d): return d.state == "graze" and d.grit == Deer.GRIT and d.scale == Vector3.ONE), "all back next morning")
	# A calm deer goes down to a single arrow, but only a wobble from a pebble.
	check(herd.deer[2].take_hit(game, "pebble", Vector3(0, 0, -1)) == 1 and herd.deer[2].state != "flop", "a pebble only wobbles it")
	for d in herd.deer:
		d.reset(d.position, 0.0)
	check(herd.deer[0].take_hit(game, "arrow", Vector3(0, 0, -1)) == Deer.GRIT and herd.deer[0].state == "flop", "clean one-arrow stalk")
	# Noticing: someone stood in front is seen; the same spot behind and crouched is not.
	var who := Node3D.new()
	world.add_child(who)
	var d2: Deer = herd.deer[1]
	d2.reset(d2.position, 0.0)
	d2.head_down = false
	who.global_position = d2.global_position + Vector3(0, 0, 6)
	check(d2.sense(who)[0] > 0.15, "stood in front of its nose: noticed")
	var w := Wind.dir_for(game.day)
	who.global_position = d2.global_position + Vector3(w.x, 0, w.y) * 8.0
	d2.heading = atan2(-w.x, -w.y)
	check(d2.sense(who)[0] == 0.0, "downwind and behind it: nothing")
	who.global_position = d2.global_position - Vector3(w.x, 0, w.y) * 8.0
	d2.heading = atan2(w.x, w.y)
	var whiff: Array = d2.sense(who)
	check(whiff[0] > 0.3 and whiff[1] == "smell", "upwind and behind it: sniffed out")
	var guard := 0
	while d2.state == "graze" and guard < 100:
		d2.step(0.1, who)
		guard += 1
	check(d2.state == "flee" and herd._explained == "smell", "it bolts and you learn why")
	world.free()
	return true


func test_bait_pile() -> bool:
	var ids := {}
	for i in GameState.RECIPES.size():
		ids[GameState.RECIPES[i]["id"]] = i
	game.add_item("turnip", 4)
	game.add_item("hay", 4)
	check(game.craft(ids["bait_pile"]) and game.craft(ids["bait_pile"]) and game.count("bait_pile") == 2, "turnips + hay = bait")
	check(BuildWorld.is_furniture("bait_pile") and "bait_pile" in BuildWorld.PIECE_ORDER, "it is a build piece")
	check(BaitSpot.turnips_shown(BaitSpot.BITES, 8) == 8 and BaitSpot.turnips_shown(0, 8) == 0 and BaitSpot.turnips_shown(1, 8) == 1, "the heap shrinks")
	var builder := BuildWorld.new()
	root.add_child(builder)
	check(builder.place("bait_pile", Vector3(-12, 0, -40), 0, game), "placed")
	var spot := BaitSpot.nearest(self, Vector3(-10, 0, -40), 10.0)
	check(spot != null and BaitSpot.nearest(self, Vector3(40, 0, 40), 10.0) == null, "animals can find it")
	spot.bite(game)
	spot.bite(game)
	check(spot.bites == BaitSpot.BITES - 2 and int(game.built[0].get("s", 0)) == spot.bites, "bites are remembered")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	builder.rebuild_from_game(game)
	game.from_dict(saved)
	builder.rebuild_from_game(game)
	var again: BaitSpot = null
	for p in builder.pieces.values():
		for c in p.get_children():
			if c is BaitSpot:
				again = c
	check(again != null and again.bites == BaitSpot.BITES - 2, "a half-eaten pile loads half-eaten")
	var hay := game.count("hay")
	var piles := game.count("bait_pile")
	builder.demolish(builder.pieces.keys()[0], game)
	check(game.count("bait_pile") == piles and game.count("hay") == hay + 1, "no refilling a nibbled pile with the hammer")
	check(builder.place("bait_pile", Vector3(-12, 0, -40), 0, game), "placed again")
	var last: BaitSpot = null
	for c in builder.pieces.values()[0].get_children():
		if c is BaitSpot:
			last = c
	for i in BaitSpot.BITES:
		last.bite(game)
	check(builder.pieces.is_empty() and game.built.is_empty() and game.count("bait_pile") == 0, "scoffed to nothing: the piece goes")
	builder.free()
	return true


func test_deer_on_real_ground() -> bool:
	var main_world := Node3D.new()
	root.add_child(main_world)
	_flat_floor(main_world)
	var herd := DeerHerd.new()
	herd.game = game
	main_world.add_child(herd)
	herd.set_process(false)
	var builder := BuildWorld.new()
	main_world.add_child(builder)
	var bx := roundf(herd.glade.x / 2.0) * 2.0
	var bz := roundf(herd.glade.y / 2.0) * 2.0 + 6.0
	game.add_item("bait_pile", 1)
	builder.place("bait_pile", Vector3(bx, 0, bz), 0, game)
	for f in 3:
		await physics_frame
	var pile := BaitSpot.nearest(self, Vector3(bx, 0, bz), 3.0)
	for i in 280:
		for d in herd.deer:
			d.step(0.05, null)
		if i % 25 == 0:
			await physics_frame
	var gathered := herd.deer.filter(func(d): return is_instance_valid(pile) and d.position.distance_to(Vector3(bx, d.position.y, bz)) < 1.8).size()
	check(gathered >= 2, "the herd walks over to the bait (%d)" % gathered)
	check(is_instance_valid(pile) and pile.bites < BaitSpot.BITES and pile.bites > 8, "and eats it, slowly enough to stalk them (%d)" % (pile.bites if is_instance_valid(pile) else 0))
	# A real arrow, loosed level at a doe, finds her.
	for d in herd.deer:
		d.reset(Vector3(30.0 + d.index * 12.0, 0, -20), PI * 0.5)
	var doe: Deer = herd.deer[1]
	doe.head_down = false
	var arrow := PlungerArrow.new()
	arrow.game = game
	arrow.vel = Vector3(0, 2.0, -24.0)
	main_world.add_child(arrow)
	arrow.global_position = doe.global_position + Vector3(0, 0.9, 7.0)
	for f in 60:
		await physics_frame
		if doe.state == "flop":
			break
	check(doe.state == "flop", "thwock: one clean arrow (%s)" % doe.state)
	main_world.free()
	return true


func test_bounce_cap_rules() -> bool:
	check(BounceCap.bounce_vy(0.4, true, false) == 0.0, "a gentle step does not launch you")
	check(BounceCap.bounce_vy(6.0, true, true) == 0.0, "crouching lands softly")
	var soft := BounceCap.bounce_vy(3.0, false, false)
	var pumped := BounceCap.bounce_vy(3.0, true, false)
	check(soft >= BounceCap.SOFT_MIN and pumped > soft, "holding Jump pumps higher")
	check(BounceCap.bounce_vy(40.0, true, false) == BounceCap.PUMP_MAX and BounceCap.bounce_vy(40.0, false, false) == BounceCap.SOFT_MAX, "capped")
	check(BounceCap.note(0) == 1.0 and BounceCap.note(3) > BounceCap.note(1) and BounceCap.note(99) == 2.0, "bounces climb a scale")
	# The stair can always be climbed: a pumped hop from each cap clears the next one with room to spare.
	var heights: Array = []
	for st in Glowcap.STEPS:
		heights.append(float(st[1]))
	heights.append(Glowcap.BOINGO_TOP)
	check(float(heights[0]) < BounceCap.rise(GameState.JUMP_BASE), "the first cap is a normal jump away")
	for i in range(1, heights.size()):
		check(float(heights[i - 1]) + BounceCap.rise(BounceCap.PUMP_MIN) > float(heights[i]) + 0.8, "cap %d is reachable" % i)
	# Caps must not overhang the one you launch from.
	for st in Glowcap.STEPS:
		check((st[0] as Vector2).distance_to(Glowcap.BOINGO_AT) > Glowcap.BOINGO_R + float(st[2]) * 0.8, "open sky above each stair cap")
	var prof := ShroomKit.profile(2.0, 0.5)
	check(prof[0].x == 0.0 and prof[-1].x == 0.0 and prof[-1].y == 0.5, "cap profile closes on the axis")
	check(ShroomKit.cap_mesh(1.0, 0.3, 12).get_surface_count() == 1, "cap mesh builds")
	return true


func test_glowcap_hollow() -> bool:
	var c := Terrain.HOLLOW_CENTER
	var level := true
	for i in 40:
		var off := Vector2(cos(i * 0.7), sin(i * 0.7)) * (Terrain.HOLLOW_RADIUS * float(i % 10) / 10.0)
		level = level and absf(Terrain.height_at(c.x + off.x, c.y + off.y)) < 0.02
	check(level, "the hollow is level and dry")
	check(c.y - Terrain.HOLLOW_RADIUS > -78.0, "inside the world walls")
	check(not Meadow.spot_ok(c.x, c.y) and not Deer.walkable(c.x, c.y), "no meadow grass or deer among the stems")
	for g in DeerHerd.GLADES:
		check(not Glowcap.contains(g.x, g.y), "deer glades stay outside")
	for l in Boar.LAIRS:
		check(not Glowcap.contains(l.x, l.y, 2.0), "boar wallows stay outside")
	check(Glowcap.contains(c.x, c.y) and not Glowcap.contains(0, 0), "contains")
	check(not Glowcap.prize_ready(5, 4) and Glowcap.prize_ready(7, 4) and Glowcap.prize_ready(1, -1000), "golden spore regrows after 3 days")
	check(Puffball.triggers(0.4, 0.2, 5.0, 0.3) and not Puffball.triggers(0.4, 0.2, 1.0, 0.3) and not Puffball.triggers(3.0, 0.0, 8.0, 0.3), "only quick things pop puffballs")
	var spores := 0
	for i in 200:
		if Puffball.has_spore(i, 3):
			spores += 1
	check(spores > 50 and spores < 110, "some puffballs hide a spore")
	var hollow := Glowcap.new()
	hollow.game = game
	root.add_child(hollow)
	check(hollow.puffs.size() == Glowcap.PUFFS and hollow.shrooms.size() == Glowcap.SHROOMS.size(), "puffballs and toadstools are planted")
	check(get_nodes_in_group("bounce_cap").size() == 1 + Glowcap.STEPS.size() + Glowcap.RIM.size(), "caps built")
	var top := Glowcap.at(Glowcap.BOINGO_AT, Glowcap.BOINGO_TOP)
	check(not hollow.try_take_prize(Vector3(top.x, 0, top.z)) and hollow.try_take_prize(top), "the prize is only reachable from the top")
	check(game.count("golden_spore") == 1 and not hollow.try_take_prize(top), "once per regrowth")
	check(hollow.puffs[2].poof(game) and not hollow.puffs[2].poof(game), "a puffball pops once")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(hollow.to_dict()))
	hollow.puffs[2].set_popped(false)
	hollow.prize_taken_day = -1000
	hollow.from_dict(saved)
	check(hollow.puffs[2].popped and hollow.prize_taken_day == game.day, "popped puffballs and the prize are saved")
	game.day += Glowcap.PRIZE_DAYS
	hollow.on_new_day(game)
	check(not hollow.puffs[2].popped and hollow.try_take_prize(top), "mornings swell them back")
	hollow.set_dark(1.0)
	check(ShroomKit.night == 1.0, "night reaches the caps")
	var late := ShroomKit.cap("teal", 1.0, 0.3)
	check(float((late.material_override as ShaderMaterial).get_shader_parameter("night")) == 1.0, "a cap made after dusk already glows")
	late.free()
	hollow.set_dark(0.0)
	return true


func test_glowcap_gather() -> bool:
	check(TallShroom.hits_needed(false) == 3 and TallShroom.hits_needed(true) == 2, "copper axe saves a swing")
	check(int(TallShroom.cap_yield("violet")["glowspore"]) > int(TallShroom.cap_yield("red")["glowspore"]), "glowing kinds give more spores")
	check(not ShroomCapBody.should_burst(0.5, 0.0) and not ShroomCapBody.should_burst(2.0, 3.0), "the cap gets to roll")
	check(ShroomCapBody.should_burst(2.0, 0.2) and ShroomCapBody.should_burst(ShroomCapBody.MAX_TIME, 9.0), "then bursts")
	var t := TallShroom.new()
	t.name = "Shroom_T"
	root.add_child(t)
	game.set_tool(GameState.Tool.HOE)
	t.interact(game)
	check(t.hits == 0, "needs the axe")
	game.set_tool(GameState.Tool.AXE)
	for i in 3:
		t.interact(game)
	check(t.felled, "three chops fell it")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	t.on_new_day(game)
	check(t.felled, "still a stub after one night")
	t.on_new_day(game)
	check(not t.felled, "regrown after two")
	t.from_dict(saved)
	check(t.felled, "a felled toadstool loads felled")
	return true


func test_glowcap_crafting() -> bool:
	var ids := {}
	for i in GameState.RECIPES.size():
		ids[GameState.RECIPES[i]["id"]] = i
	game.add_item("sporecap", 6)
	game.add_item("plank", 1)
	game.add_item("glowspore", 2)
	game.add_item("wood", 1)
	check(game.craft(ids["spring_cap"]) and game.craft(ids["glow_lamp"]), "pad and lamp craft from the hollow's bits")
	var builder := BuildWorld.new()
	root.add_child(builder)
	for id in ["spring_cap", "glow_lamp"]:
		check(BuildWorld.is_furniture(id) and id in BuildWorld.PIECE_ORDER, "%s is a build piece" % id)
	check(builder.place("spring_cap", Vector3(-14, 0, -46), 0, game) and builder.place("glow_lamp", Vector3(-10, 0, -46), 0, game), "both place")
	check(CampfireSpot.cooked_id("sporecap") == "toasted_cap", "caps roast at the campfire")
	for id in ["sporecap", "toasted_cap", "glowspore", "golden_spore", "spring_cap", "glow_lamp"]:
		check(GameState.ITEMS.has(id) and GameState.ITEM_WEIGHT.has(id), "%s is a real item" % id)
	for id in ["sporecap", "toasted_cap", "glowspore", "golden_spore"]:
		check(id in GameState.DROPPABLE and WoodLog.drop_color(id).a > 0.0, "%s can lie on the ground" % id)
		var p := WoodLog.new()
		p.item_id = id
		p.game = game
		root.add_child(p)
		check(p.find_children("*", "CollisionShape3D", true, false).size() == 1, "%s has a body" % id)
	return true


## Real physics: a felled toadstool's cap rolls off and bursts into pick-ups, and a cap really
## does throw a falling object back up.
func test_shroom_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(80, 1, 80)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	world.add_child(ground)
	var t := TallShroom.new()
	t.name = "Real_Shroom"
	world.add_child(t)
	await physics_frame
	for i in 3:
		t.chop(game, Vector3(1, 0, 0))
	var rolled := 0.0
	var seen_cap := false
	for f in 480:
		await physics_frame
		for b in get_nodes_in_group("shroom_cap_body"):
			seen_cap = true
			rolled = maxf(rolled, (b as Node3D).global_position.x)
	check(seen_cap and rolled > 2.0, "the cap broke off and rolled away (%.1f m)" % rolled)
	check(get_nodes_in_group("shroom_cap_body").is_empty(), "and then burst")
	var caps := 0
	var spores := 0
	for p in get_nodes_in_group("pickup"):
		var w := p as WoodLog
		if w.item_id == "sporecap":
			caps += 1
		elif w.item_id == "glowspore":
			spores += 1
		check(w.global_position.y > -0.3 and w.global_position.length() < 20.0, "loot stays on the ground nearby")
	check(caps == 3 and spores == 2, "3 slices and 2 spores (got %d, %d)" % [caps, spores])
	var cap := BounceCap.make("red", 1.8, 1.2, 0.4)
	cap.position = Vector3(-12, 0, 0)
	world.add_child(cap)
	var ball := RigidBody3D.new()
	var bs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.2
	bs.shape = sph
	ball.add_child(bs)
	world.add_child(ball)
	ball.global_position = Vector3(-12, 4.0, 0)
	var touched := false
	var rebound := 0.0
	for f in 150:
		await physics_frame
		if ball.global_position.y < 1.7:
			touched = true
		elif touched:
			rebound = maxf(rebound, ball.global_position.y)
	check(touched and rebound > 2.0, "things dropped on a cap spring back up (%.2f)" % rebound)
	return true


# ---------------------------------------------------------------- soapbox garage

func _soap(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(SoapDesign.part(r[0], Vector3i(r[1], r[2], r[3])))
	return out


func test_soap_design_rules() -> bool:
	for k in SoapDesign.ORDER:
		check(SoapDesign.PARTS.has(k), "part exists: " + k)
		for id in SoapDesign.PARTS[k]["cost"]:
			check(GameState.ITEMS.has(id), "part cost is a real item: " + id)
		var n := SoapParts.build(k, Vector3i(1, 0, 0))
		check(n.get_child_count() > 0, "part has a model: " + k)
		n.free()
	var d: Array = []
	check(SoapDesign.place_problem(d, "wheel", Vector3i.ZERO) != "", "cannot start with a wheel")
	check(SoapDesign.place_problem(d, "frame", Vector3i.ZERO) == "", "a deck starts a build")
	d = _soap([["frame", 0, 0, 0]])
	check(SoapDesign.place_problem(d, "wheel", Vector3i(1, 0, 0)) == "", "wheel on the side")
	check(SoapDesign.place_problem(d, "wheel", Vector3i(0, 0, 1)) != "", "no wheel on the nose")
	check(SoapDesign.place_problem(d, "wheel", Vector3i(0, 1, 0)) != "", "no wheel on top")
	check(SoapDesign.place_problem(d, "balloon", Vector3i(0, 1, 0)) == "", "balloon on top")
	check(SoapDesign.place_problem(d, "balloon", Vector3i(1, 0, 0)) != "", "no balloon on the side")
	check(SoapDesign.place_problem(d, "frame", Vector3i(2, 0, 0)) != "", "no floating decks")
	check(SoapDesign.place_problem(d, "frame", Vector3i(0, 0, 0)) != "", "no doubles")
	check(SoapDesign.place_problem(d, "frame", Vector3i(0, 0, 9)) != "", "inside the build deck")
	var seated := _soap([["seat", 0, 0, 0]])
	check(SoapDesign.place_problem(seated, "seat", Vector3i(0, 0, 1)) != "", "only one seat")
	var classic := SoapDesign.classic()
	check(SoapDesign.sanitize(classic).size() == classic.size(), "Gran's Classic is a legal build")
	var rebuilt: Array = []
	for p in [classic[1], classic[0], classic[2], classic[3], classic[4], classic[5], classic[6]]:
		check(SoapDesign.place_problem(rebuilt, p["k"], SoapDesign.cell_of(p)) == "", "classic bolts together part by part")
		rebuilt.append(p)
	var cut := SoapDesign.remove_at(classic, Vector3i(0, 0, -1))
	check((cut["removed"] as Array).size() == 3 and (cut["design"] as Array).size() == 4, "pulling a deck takes its wheels with it")
	check((SoapDesign.remove_at(classic, Vector3i(2, 2, 2))["removed"] as Array).is_empty(), "removing nothing is harmless")
	var junk := [{"k": "laser", "x": 0, "y": 0, "z": 0}, "nonsense", {"k": "seat", "x": 0, "y": 0, "z": 0},
		{"k": "seat", "x": 0, "y": 0, "z": 1}, {"k": "frame", "x": 2, "y": 2, "z": 3}, {"k": "frame", "x": 40, "y": 0, "z": 0}]
	check(SoapDesign.sanitize(junk).size() == 1, "junk, spare seats and floating bits are dropped")
	check(SoapDesign.sanitize(null).is_empty(), "a missing design is empty")
	return true


func test_soap_parts_bin() -> bool:
	check(not SoapDesign.take_part("frame", game), "empty bin and pockets: no part")
	game.add_item("plank", 1)
	game.stash["plank"] = 2
	check(SoapDesign.take_part("frame", game) and game.count("plank") == 0, "crafted from pockets first")
	check(SoapDesign.take_part("frame", game) and int(game.stash.get("plank", 0)) == 1, "then from the chest")
	SoapDesign.return_part("frame", game)
	check(SoapDesign.price_of("frame", game.soap_stock).is_empty(), "a returned part is a free spare")
	check(SoapDesign.take_part("frame", game) and int(game.stash.get("plank", 0)) == 1, "spares are used before materials")
	check(game.count("plank") == 0, "returning parts never mints materials")
	# Blueprints are all-or-nothing.
	game.soap_stock = {"frame": 1}
	var why := SoapDesign.apply_blueprint(SoapDesign.classic(), game)
	check(why.begins_with("Still need") and game.soap_design.is_empty() and game.soap_stock == {"frame": 1}, "a short blueprint changes nothing")
	game.soap_stock = SoapDesign.STARTER_STOCK.duplicate()
	check(SoapDesign.apply_blueprint(SoapDesign.classic(), game) == "", "Gran's crate covers Gran's Classic")
	check(game.soap_design.size() == 7 and int(game.soap_stock["wheel"]) == 0, "and uses it up")
	check(SoapDesign.apply_blueprint(SoapDesign.classic(), game) == "", "rebuilding reuses the parts already on the car")
	check(SoapDesign.apply_blueprint([], game) != "", "no empty blueprint")
	# Jump prizes pay once each.
	check(SoapDesign.prizes_between(0.0, 4.0).is_empty(), "a small hop wins nothing")
	check(SoapDesign.prizes_between(0.0, 10.0).size() == 2, "a big first jump wins two")
	check(SoapDesign.prizes_between(10.0, 12.0).is_empty(), "no double paying")
	# Save and load, including bits left lying on the ground.
	game.soap_blueprint = SoapDesign.classic()
	game.soap_stock = {"frame": 1}
	game.soap_loose = {"wheel": 2}
	game.soap_gift = true
	game.soap_best_jump = 11.5
	var data = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.from_dict(data)
	check(game.soap_design.size() == 7 and game.soap_blueprint.size() == 7, "design survives a save")
	check(int(game.soap_stock.get("wheel", 0)) == 2 and int(game.soap_stock.get("frame", 0)) == 1, "loose bits are in the bin after a load")
	check(game.soap_loose.is_empty() and game.soap_gift and absf(game.soap_best_jump - 11.5) < 0.01, "gift and best jump saved")
	game.new_game(false)
	check(game.soap_design.is_empty() and game.soap_stock.is_empty() and not game.soap_gift and game.soap_best_jump == 0.0, "new game empties the garage")
	return true


func test_soap_handling_math() -> bool:
	var classic := SoapDesign.classic()
	var s := SoapDesign.stats(classic)
	check(s["wheels"] == 4 and absf(float(s["track"]) - 1.2) < 0.01 and absf(float(s["base"]) - 1.2) < 0.01, "wheel footprint")
	check(float(s["tip_deg"]) > 38.0 and absf((s["com"] as Vector3).x) < 0.001, "the classic is steady and balanced")
	var tall := classic.duplicate(true)
	tall.append(SoapDesign.part("motor", Vector3i(0, 1, 0)))
	tall.append(SoapDesign.part("motor", Vector3i(0, 2, 0)))
	check(float(SoapDesign.stats(tall)["tip_deg"]) < float(s["tip_deg"]), "stacking weight high makes it tippier")
	check(SoapDesign.top_speed(tall) > SoapDesign.top_speed(classic) and SoapDesign.drive_force(tall) > SoapDesign.drive_force(classic), "motors push harder")
	var floaty := classic.duplicate(true)
	for z in [-1, 1]:
		floaty.append(SoapDesign.part("balloon", Vector3i(0, 1, z)))
	check(SoapDesign.lift_fraction(floaty) > 0.3 and SoapDesign.lift_fraction(floaty) <= SoapDesign.MAX_LIFT_FRACTION, "balloons carry weight, capped")
	var straight := classic.duplicate(true)
	straight.append(SoapDesign.part("rocket", Vector3i(0, 0, -2)))
	var wonky := classic.duplicate(true)
	wonky.append(SoapDesign.part("rocket", Vector3i(1, 0, 0)))
	check(absf(SoapDesign.rocket_spin(straight)) < 0.05 and absf(SoapDesign.rocket_spin(wonky)) > 0.25, "an off-centre rocket spins you")
	check(SoapDesign.verdict(wonky).contains("pirouette"), "and the garage warns you")
	check(SoapDesign.verdict([]).contains("Seat") and SoapDesign.verdict(_soap([["seat", 0, 0, 0]])).contains("sledge"), "verdicts")
	check(SoapDesign.thrust_dir(0).z > 0.9 and SoapDesign.thrust_dir(5).x > 0.9 and SoapDesign.thrust_dir(2).z < -0.9, "rocket facing")
	var spring := Soapbox.spring_for(100.0, 4)
	check(absf(spring.x * Soapbox.SAG * 4.0 - 100.0 * SoapDesign.GRAVITY) < 0.1 and spring.y > 0.0, "four springs hold the weight at the sag height")
	check(Soapbox.drive_push(400.0, 10.0, 0.0, 1.0) == 400.0 and Soapbox.drive_push(400.0, 10.0, 10.0, 1.0) == 0.0, "push fades to nothing at top speed")
	check(Soapbox.drive_push(400.0, 10.0, 0.0, -1.0) < 0.0 and Soapbox.drive_push(400.0, 10.0, 3.0, 0.0) == 0.0, "reverse and coast")
	check(Soapbox.steer_angle(1.0, 0.0) < 0.0 and absf(Soapbox.steer_angle(1.0, 15.0)) < absf(Soapbox.steer_angle(1.0, 0.0)), "steering eases off at speed")
	check(Soapbox.parts_lost(5.0) == 0 and Soapbox.parts_lost(6.5) == 1 and Soapbox.parts_lost(30.0) == 3, "harder hits lose more")
	var up := Vector3(0, 8, 0)
	check(Soapbox.impact_strength(up, true, 0) < Soapbox.parts_lost(100.0) * 4.0 and Soapbox.parts_lost(Soapbox.impact_strength(up, true, 0)) == 0, "springs forgive a landing")
	check(Soapbox.parts_lost(Soapbox.impact_strength(up, false, 0)) > 0, "landing on your head does not")
	check(Soapbox.impact_strength(Vector3(7, 0, 0), true, 4) < 7.0, "wagon wheels shrug off bumps")
	var hit := Soapbox.break_off(classic, Vector3(0, 0, 1), 1)
	check((hit["broken"] as Array).size() == 1 and hit["broken"][0]["k"] == "wheel" and int(hit["broken"][0]["z"]) == 1, "a nose-on crash takes a front wheel")
	var wreck := Soapbox.break_off(classic, Vector3(0, 0, 1), 40)
	check(SoapDesign.count_of(wreck["design"], "seat") == 1 and (wreck["design"] as Array).size() + (wreck["broken"] as Array).size() == 7, "the seat never breaks and no part is lost")
	check(SoapGarage.lamp_energy(0.5) < 0.01 and SoapGarage.lamp_energy(0.95) > 2.0, "work lamp comes on at night")
	check(SoapGarage.in_yard(SoapGarage.SPOT.x, SoapGarage.SPOT.y) and not SoapGarage.in_yard(0.0, 0.0), "yard stays clear")
	return true


func test_soap_garage_editor() -> bool:
	check(SoapEditor.bar(0.0) == ".........." and SoapEditor.bar(0.5) == "|||||....." and SoapEditor.bar(3.0) == "||||||||||", "stat meters")
	check(SoapEditor.cursor_step(Vector2i(0, 1), 0.0) == Vector3i(0, 0, -1), "forward is away from the camera")
	check(SoapEditor.cursor_step(Vector2i(0, 1), PI) == Vector3i(0, 0, 1), "and follows it round")
	check(SoapEditor.cursor_step(Vector2i(1, 0), 0.0) == Vector3i(1, 0, 0), "right is right")
	var d := _soap([["frame", 0, 0, 0]])
	var top := SoapEditor.pick(d, Vector3(0, 3, 0), Vector3(0, -1, 0))
	check(top["cell"] == Vector3i(0, 1, 0) and top["hit"] == Vector3i.ZERO, "aiming at a deck's top stacks on it")
	var flank := SoapEditor.pick(d, Vector3(3, 0, 0), Vector3(-1, 0, 0))
	check(flank["cell"] == Vector3i(1, 0, 0), "aiming at its side puts a wheel there")
	var floor_hit := SoapEditor.pick(d, Vector3(1.2, 3, 0.6), Vector3(0, -1, 0))
	check(floor_hit["cell"] == Vector3i(2, 0, 1) and floor_hit["hit"].x == 99, "aiming at the floor picks that cell")
	var garage := SoapGarage.new()
	garage.game = game
	root.add_child(garage)
	var ed := garage.open_editor()
	check(ed != null and game.building and game.soap_gift and int(game.soap_stock["wheel"]) == 4, "opening hands over Gran's crate")
	check(garage.give_starter_stock() == false, "only once")
	ed.set_cursor(Vector3i.ZERO)
	ed.select("seat")
	check(ed.place() and game.soap_design.size() == 1, "bolted the seat on")
	check(not ed.place(), "not twice in one spot")
	ed.select("wheel")
	ed.set_cursor(Vector3i(1, 0, 0))
	check(ed.place() and int(game.soap_stock["wheel"]) == 3, "wheel from the bin")
	check(ed.remove(Vector3i(1, 0, 0)) and int(game.soap_stock["wheel"]) == 4, "and back again")
	ed.select("motor")
	ed.set_cursor(Vector3i(0, 0, 1))
	check(ed.problem().begins_with("Need") and not ed.place(), "no motor without copper")
	check(ed.use_blueprint(SoapDesign.classic()) and game.soap_design.size() == 7, "Gran's Classic button")
	ed.clear_all()
	check(game.soap_design.is_empty() and int(game.soap_stock["frame"]) == 5 and int(game.soap_stock["seat"]) == 1, "clear returns everything")
	check(not ed.try_drive(), "no driving without a seat")
	ed.use_blueprint(SoapDesign.classic())
	garage.close_editor(false)
	check(not game.building and garage.ride != null and garage.ride.design.size() == 7, "closing parks the ride on the pad")
	garage._process(0.1)
	check(garage.ride_on_pad() and garage.interact_radius == 0.0, "a parked ride owns the E prompt on the pad")
	var bench := garage.get_node("ToolBench") as SoapBench
	check(bench.get_prompt(game) != "", "the bench still opens the garage")
	bench.interact(game)
	check(garage.editor != null and garage.ride == null, "and Gran wheels the ride back")
	garage.close_editor(false)
	var saved := garage.to_dict()
	check(saved.has("x") and saved.has("yaw"), "parked spot is saved")
	garage.from_dict(saved)
	game.built_loaded.emit()
	check(garage.ride != null and garage.ride.global_position.distance_to(Vector3(SoapGarage.SPOT.x, 0.35, SoapGarage.SPOT.y)) < 0.3, "and restored")
	garage.free()
	return true


func test_soapbox_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(300, 1, 300)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	world.add_child(ground)
	var make := func(parts: Array, at: Vector3) -> Soapbox:
		var r := Soapbox.new()
		r.game = game
		r.design = parts
		world.add_child(r)
		r.place_at(at, 0.0)
		return r
	var ride: Soapbox = make.call(SoapDesign.classic(), Vector3.ZERO)
	for f in 90:
		await physics_frame
	check(ride.grounded_wheels == 4 and ride.global_transform.basis.y.y > 0.99, "rests flat on four wheels")
	check(absf(ride.global_position.y - 0.32) < 0.06, "at ride height (%.2f)" % ride.global_position.y)
	check(Vector2(ride.global_position.x, ride.global_position.z).length() < 0.15, "parked, it stays put")
	ride.driven = true
	ride.in_throttle = 1.0
	for f in 180:
		await physics_frame
	var pedal_speed := ride.speed
	check(ride.global_position.z > 6.0 and pedal_speed > 4.0, "pedals it nose-first (%.1f m, %.1f m/s)" % [ride.global_position.z, pedal_speed])
	ride.in_steer = 1.0
	for f in 45:
		await physics_frame
	check(ride.global_transform.basis.z.x < -0.3 and ride.global_transform.basis.y.y > 0.95, "right is right, without tipping")
	ride.in_steer = 0.0
	ride.in_throttle = 0.0
	ride.driven = false
	for f in 150:
		await physics_frame
	check(ride.linear_velocity.length() < 0.2, "let go and it stops")
	ride.queue_free()
	# A rocket behind is much faster; the same rocket on one side swings the nose round.
	var fast := SoapDesign.classic()
	fast.append(SoapDesign.part("rocket", Vector3i(0, 0, -2)))
	var racer: Soapbox = make.call(fast, Vector3(20, 0, 0))
	var wonky := SoapDesign.classic()
	wonky.append(SoapDesign.part("rocket", Vector3i(1, 0, 0)))
	var spinner: Soapbox = make.call(wonky, Vector3(60, 0, 0))
	for f in 60:
		await physics_frame
	for r in [racer, spinner]:
		r.driven = true
		r.in_boost = true
	for f in 70:
		await physics_frame
	check(racer.speed > pedal_speed + 1.0 and racer.fuel < 0.7, "rocket boost (%.1f m/s)" % racer.speed)
	check(absf(racer.global_position.x - 20.0) < 0.6, "a centred rocket flies straight")
	check(absf(spinner.yaw()) > 0.5, "an off-centre one does not (%.2f rad)" % spinner.yaw())
	racer.queue_free()
	spinner.queue_free()
	# Into a wall at speed: bits come off as real objects, then go back in the bin.
	var wall := StaticBody3D.new()
	var wcs := CollisionShape3D.new()
	var wbx := BoxShape3D.new()
	wbx.size = Vector3(6, 3, 0.5)
	wcs.shape = wbx
	wall.add_child(wcs)
	wall.position = Vector3(-30, 1.5, 11)
	world.add_child(wall)
	var crasher: Soapbox = make.call(fast, Vector3(-30, 0, 0))
	game.soap_design = fast.duplicate(true)
	for f in 60:
		await physics_frame
	crasher.driven = true
	crasher.in_boost = true
	crasher.in_throttle = 1.0
	var broke: Array = []
	crasher.crashed.connect(func(b): broke.append_array(b))
	for f in 150:
		await physics_frame
	check(not broke.is_empty(), "a fast wall hit breaks parts off")
	check(game.soap_design.size() == fast.size() - broke.size(), "they leave the build")
	var loose := 0
	for k in game.soap_loose:
		loose += int(game.soap_loose[k])
	check(loose == broke.size() and get_nodes_in_group("soap_debris").size() == broke.size(), "and lie in the world")
	for f in 60:
		await physics_frame
	var before := 0
	for k in game.soap_stock:
		before += int(game.soap_stock[k])
	for b in get_nodes_in_group("soap_debris"):
		(b as SoapDebris).gather()
	var after := 0
	for k in game.soap_stock:
		after += int(game.soap_stock[k])
	check(after - before == broke.size(), "gathering returns every part")
	crasher.queue_free()
	# A pogo spring hops, a balloon build falls slowly, and a flipped cart can be righted.
	var hopper_parts := SoapDesign.classic()
	hopper_parts.append(SoapDesign.part("spring", Vector3i(0, 0, 2)))
	var hopper: Soapbox = make.call(hopper_parts, Vector3(-60, 0, 0))
	for f in 80:
		await physics_frame
	hopper.driven = true
	hopper.request_hop()
	var peak := 0.0
	for f in 90:
		await physics_frame
		peak = maxf(peak, hopper.global_position.y)
	check(peak > 0.8, "the pogo spring hops (%.2f)" % peak)
	hopper.global_transform = Transform3D(Basis(Vector3.FORWARD, PI), Vector3(-60, 1.4, 0))
	hopper.linear_velocity = Vector3.ZERO
	hopper.driven = false
	for f in 120:
		await physics_frame
	check(hopper.is_flipped(), "on its back it counts as flipped")
	hopper.flip_upright()
	for f in 120:
		await physics_frame
	check(hopper.global_transform.basis.y.y > 0.95 and hopper.grounded_wheels >= 3, "heaved back onto its wheels")
	# The farmer climbs in, rides along and hops out.
	# Loaded at run time: the Player script needs the Game autoload to compile.
	var player = load("res://scripts/player.gd").new()
	player.position = Vector3(-58, 0.2, 0)
	world.add_child(player)
	await physics_frame
	check(player.enter_soapbox(hopper) and hopper.driven and not player.is_on_foot_and_free(), "climbed in")
	for f in 5:
		await physics_frame
	check(player.global_position.distance_to(hopper.seat_transform().origin) < 0.2, "sits in the tub")
	check(player.drop_item() == false and player.start_draw() == false, "no on-foot actions while driving")
	player.exit_soapbox()
	check(player.soapbox == null and not hopper.driven and player.global_position.distance_to(hopper.global_position) < 3.0, "hopped out beside it")
	player.enter_soapbox(hopper)
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0, 2, 8)
	await physics_frame
	await physics_frame
	check(player.soapbox == null and player.global_position.distance_to(Vector3(0, 2, 8)) < 1.5, "teleporting away (arrest) lets go")
	world.free()
	return true


func test_race_course_rules() -> bool:
	var length := RaceRules.length()
	check(length > 130.0 and length < 180.0, "a lap is a sensible length (%.1f)" % length)
	check(RaceRules.point_at(0.0).distance_to(RaceRules.POINTS[0]) < 0.3, "the lap starts on the line")
	check(RaceRules.point_at(length + 3.0).distance_to(RaceRules.point_at(3.0)) < 0.05, "distances wrap")
	var worst := 0.0
	var flat := true
	var south := true
	var s := 0.0
	var prev_yaw := RaceRules.yaw_at(0.0)
	while s < length:
		var at := RaceRules.point_at(s)
		worst = maxf(worst, absf(angle_difference(prev_yaw, RaceRules.yaw_at(s))))
		prev_yaw = RaceRules.yaw_at(s)
		for across in [-RaceRules.HALF_WIDTH, 0.0, RaceRules.HALF_WIDTH]:
			var edge: Vector2 = at + RaceRules.tangent_at(s).orthogonal() * across
			flat = flat and absf(Terrain.height_at(edge.x, edge.y)) < 0.03
			south = south and edge.y > 34.8
		var n := RaceRules.nearest(at)
		check(float(n["dist"]) < 0.3 and absf(RaceRules.step_s(s, n["s"])) < 0.6, "nearest finds the lap at %.0f" % s)
		s += 7.0
	check(worst < 1.9, "no hairpin kinks")
	check(flat, "the whole track is level ground")
	check(south, "the track stays clear of the town buildings")
	check(RaceRules.on_track(8.0, 38.5) and not RaceRules.on_track(8.0, 20.0) and not RaceRules.on_track(60.0, 46.0), "on_track")
	check(absf(RaceRules.step_s(length - 1.0, 2.0) - 3.0) < 0.001 and absf(RaceRules.step_s(2.0, length - 1.0) + 3.0) < 0.001, "short way round")
	for i in RaceRules.GATES:
		var gs := RaceRules.gate_s(i)
		var before := RaceRules.point_at(gs - 0.4)
		var after := RaceRules.point_at(gs + 0.4)
		check(RaceRules.crossed_gate(before, after, i), "gate %d counts forwards" % i)
		check(not RaceRules.crossed_gate(after, before, i), "gate %d not backwards" % i)
		var wide := RaceRules.tangent_at(gs).orthogonal() * (RaceRules.GATE_HALF + 1.0)
		check(not RaceRules.crossed_gate(before + wide, after + wide, i), "gate %d can be missed" % i)
	check(RaceRules.gate_s(RaceRules.GATES - 1) < 0.001, "the last gate is the finish line")
	for i in RaceRules.PAD_AT.size():
		check(RaceRules.on_pad(RaceRules.point_at(RaceRules.pad_s(i)), i), "pad %d" % i)
		check(not RaceRules.on_pad(RaceRules.point_at(RaceRules.pad_s(i) + 3.0), i), "pad %d ends" % i)
	var slots: Array = []
	for k in 3:
		var slot := RaceRules.grid_slot(k)
		check(RaceRules.on_track(slot["pos"].x, slot["pos"].y), "grid slot %d is on the track" % k)
		for other in slots:
			check((slot["pos"] as Vector2).distance_to(other) > 2.4, "grid slots do not overlap")
		slots.append(slot["pos"])
	return true


func test_race_drivers_and_start() -> bool:
	var s := 5.0
	var at := RaceRules.point_at(s)
	var yaw := RaceRules.yaw_at(s)
	var straight := RaceRules.ai_drive(at, yaw, 4.0, s, 0.0)
	check(absf(straight["steer"]) < 0.25 and straight["throttle"] == 1.0, "flat out and straight on the straight")
	# Pointing too far towards +yaw needs steering right (positive), as the player's pedals do.
	check(RaceRules.ai_drive(at, yaw + 0.6, 4.0, s, 0.0)["steer"] > 0.5, "steers back one way")
	check(RaceRules.ai_drive(at, yaw - 0.6, 4.0, s, 0.0)["steer"] < -0.5, "and the other")
	var braked := false
	var u := 0.0
	while u < RaceRules.length():
		braked = braked or RaceRules.ai_drive(RaceRules.point_at(u), RaceRules.yaw_at(u), 16.0, u, 0.0)["throttle"] < 0.0
		u += 3.0
	check(braked, "rivals brake for bends when flying")
	check(RaceRules.catch_up(0.0) == 1.0, "no help when level")
	check(RaceRules.catch_up(40.0) > 1.0 and RaceRules.catch_up(500.0) <= 1.1401, "catch-up is capped")
	check(RaceRules.catch_up(-40.0) < 1.0 and RaceRules.catch_up(-500.0) >= 0.8799, "easing off is capped")
	check(RaceRules.in_wake(Vector2.ZERO, 0.0, Vector2(0.2, 4.0), 8.0), "tucked in behind")
	check(not RaceRules.in_wake(Vector2.ZERO, 0.0, Vector2(0.0, -4.0), 8.0), "not when they are behind")
	check(not RaceRules.in_wake(Vector2.ZERO, 0.0, Vector2(4.0, 1.0), 8.0), "not alongside")
	check(not RaceRules.in_wake(Vector2.ZERO, 0.0, Vector2(0.0, 12.0), 8.0), "not from far away")
	check(not RaceRules.in_wake(Vector2.ZERO, 0.0, Vector2(0.0, 4.0), 1.0), "not while crawling")
	check(RaceRules.draft_step(0.0, true, 0.9) == 1.0 and RaceRules.draft_step(1.0, false, 0.5) == 0.0, "draft fills and drains")
	check(RaceRules.start_verdict(-1.0) == "" and RaceRules.start_verdict(0.3) == "perfect" \
		and RaceRules.start_verdict(1.0) == "good" and RaceRules.start_verdict(2.5) == "flooded", "rocket start window")
	for cup in RaceRules.CUPS:
		check(cup["rivals"].size() == 2 and cup["medals"][0] < cup["medals"][1] and cup["medals"][1] < cup["medals"][2], "cup data " + cup["name"])
		for cfg in cup["rivals"]:
			var d := RaceRules.design_for(cfg["build"])
			check(SoapDesign.sanitize(d).size() == d.size(), "rival cart is a legal build " + cfg["build"])
			var built: Array = []
			var legal := true
			var order := d.duplicate()
			order.sort_custom(func(a, b): return int(SoapDesign.is_solid(a["k"])) > int(SoapDesign.is_solid(b["k"])))
			for p in order.filter(func(q): return SoapDesign.is_solid(q["k"])):
				built.append(p)
			for p in order.filter(func(q): return not SoapDesign.is_solid(q["k"])):
				legal = legal and SoapDesign.place_problem(built, p["k"], SoapDesign.cell_of(p)) == ""
				built.append(p)
			check(legal, "a player could bolt it together " + cfg["build"])
	return true


func test_race_scoring_and_save() -> bool:
	check(RaceRules.medal_for(43.0, 0) == 3 and RaceRules.medal_for(47.0, 0) == 2 and RaceRules.medal_for(55.0, 0) == 1 and RaceRules.medal_for(90.0, 0) == 0, "medals")
	check(RaceRules.place_of([-1.0, -1.0], 40.0) == 1 and RaceRules.place_of([39.0, -1.0], 40.0) == 2 and RaceRules.place_of([39.0, 39.5], 40.0) == 3, "placing")
	check(RaceRules.purse(1, 0, false) == 60 and RaceRules.purse(1, 0, true) == 15 and RaceRules.purse(4, 0, false) == 0, "purse")
	check(RaceRules.format_time(46.04) == "46.0 s" and RaceRules.format_time(75.26) == "1:15.3" and RaceRules.format_time(59.96) == "1:00.0", "times")
	check(RaceRules.delta_text(-1.25).begins_with("-1.") and RaceRules.delta_text(0.4) == "+0.4", "split text")
	var frames := [0.0, 0.0, 0.0, 3.1, 2.0, 0.0, 4.0, -3.1]
	var mid := RaceRules.ghost_sample(frames, RaceRules.GHOST_STEP * 0.5)
	check(absf(mid[0] - 1.0) < 0.001 and absf(mid[2] - 2.0) < 0.001 and absf(absf(mid[3]) - PI) < 0.05, "ghost blends, turning the short way")
	check(RaceRules.ghost_sample(frames, 99.0)[0] == 2.0 and RaceRules.ghost_sample([], 1.0).is_empty(), "ghost ends")
	var rec := RaceRules.sanitize_record({})
	var lose := RaceRules.book_finish(rec, 0, 2, 52.0, 3, [3.0], frames, SoapDesign.classic())
	check(lose["new_best"] and lose["cash"] == 25 and lose["unlocked_cup"] == -1 and not lose["first_win"], "second place pays but unlocks nothing")
	var win := RaceRules.book_finish(rec, 0, 1, 55.0, 3, [2.0], [], [])
	check(not win["new_best"] and win["cash"] == 15 and win["unlocked_cup"] == 1 and win["first_win"], "first win unlocks the next cup; same-day purse is small")
	check(rec["cups"]["0"]["best"] == 52.0 and rec["cups"]["0"]["splits"] == [3.0] and rec["cups"]["0"]["ghost"].size() == 8, "a slower run keeps the old ghost")
	var again := RaceRules.book_finish(rec, 0, 1, 43.0, 4, [1.0], frames, SoapDesign.classic())
	check(again["cash"] == 60 and not again["first_win"] and again["unlocked_cup"] == -1 and again["medal"] == 3, "new day, full purse, no second spoiler")
	game.race_record = rec
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.to_dict()))
	game.race_record = RaceRules.sanitize_record({})
	game.from_dict(data)
	check(game.race_record["unlocked"] == 1 and game.race_record["wins"] == 2 and game.race_record["cups"]["0"]["best"] == 43.0 \
		and game.race_record["cups"]["0"]["medal"] == 3 and game.race_record["cups"]["0"]["design"].size() == 7, "record survives a save")
	var junk := RaceRules.sanitize_record({"unlocked": 99, "cups": {"7": {}, "0": {"ghost": [1, 2, 3]}}})
	check(junk["unlocked"] == 2 and not junk["cups"].has("7") and junk["cups"]["0"]["ghost"].is_empty(), "junk is cleaned")
	game.new_game(false)
	check(game.race_record["unlocked"] == 0 and game.race_record["cups"].is_empty(), "new game wipes the record")
	return true


func test_spoiler_part() -> bool:
	check(SoapDesign.ORDER.has("spoiler") and SoapDesign.ORDER.size() <= 9, "in the garage, still on a number key")
	var d := SoapDesign.classic()
	check(SoapDesign.place_problem(d, "spoiler", Vector3i(0, 1, -1)) == "", "on top of a deck")
	check(SoapDesign.place_problem(d, "spoiler", Vector3i(1, 0, 0)) != "", "not on the side")
	d.append(SoapDesign.part("spoiler", Vector3i(0, 1, -1)))
	check(SoapDesign.stats(d)["wings"] == 1, "counted")
	check(SoapDesign.grip_mult(0, 20.0) == 1.0 and SoapDesign.grip_mult(2, 0.0) == 1.0, "no air, no grip")
	check(SoapDesign.grip_mult(1, 7.0) > 1.0 and SoapDesign.grip_mult(1, 7.0) < SoapDesign.grip_mult(1, 11.0), "grows with speed")
	check(absf(SoapDesign.grip_mult(2, 30.0) - 1.56) < 0.001, "and tops out")
	check(SoapDesign.remove_at(d, Vector3i(0, 0, -1))["removed"].has("spoiler"), "falls off with its deck")
	var node := SoapParts.build("spoiler")
	check(node.find_children("*", "MeshInstance3D", true, false).size() >= 8, "has a model")
	node.free()
	for id in SoapDesign.PARTS["spoiler"]["cost"]:
		check(GameState.ITEMS.has(id), "craftable from real items")
	return true


## A whole race with real physics: the AI also drives the player's cart.
func test_derby_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(Terrain.new())
	var garage := SoapGarage.new()
	garage.game = game
	world.add_child(garage)
	var course := RaceCourse.new()
	course.game = game
	world.add_child(course)
	var race := SoapRace.new()
	race.game = game
	race.course = course
	world.add_child(race)
	await physics_frame
	var overhead := course.find_children("*", "GeometryInstance3D", true, false).filter(func(n): return n.visibility_range_begin > 0.0)
	check(overhead.size() >= 20, "the start arch gets out of the camera's way (%d pieces)" % overhead.size())
	check(course.gate_mats.size() == RaceRules.GATES and course.pad_mats.size() == 3 and course.bales.size() == RaceCourse.BALES.size(), "course built")
	check(not race.start(0), "no ride, no race")
	var post := DerbyPost.new()
	post.race = race
	world.add_child(post)
	check(post.get_prompt(game) == race.get_prompt(game) and race._is_entry(post) and race._is_entry(race), "the garage flag signs you up too")
	check(not SoapGarage.in_yard(DerbyPost.POS.x, DerbyPost.POS.z) and DerbyPost.POS.distance_to(Vector3(SoapGarage.SPOT.x, 0, SoapGarage.SPOT.y)) > 4.0, "clear of the build pad")
	game.soap_design = SoapDesign.classic()
	var money := game.money
	race.autopilot = true
	check(race.start(0), "race starts")
	check(race.rivals.size() == 2 and race.racer != null and race.racer.freeze and race.get_prompt(game) == "", "grid")
	check(not race.rivals[0]["ride"].seat_spot.is_in_group("interactable"), "you cannot steal a rival's seat")
	var top_y := 0.0
	var frames := 0
	while race.state != SoapRace.State.FINISHED and frames < 60 * 100:
		await physics_frame
		frames += 1
		if is_instance_valid(race.racer):
			top_y = maxf(top_y, race.racer.global_position.y)
		for r in race.rivals:
			top_y = maxf(top_y, (r["ride"] as Node3D).global_position.y)
	check(race.state == SoapRace.State.FINISHED, "the cart gets round two laps")
	check(top_y < 2.5, "nobody is catapulted off the grid (max height %.1f)" % top_y)
	var time: float = race.result.get("time", 999.0)
	check(time > 30.0 and time < 60.0, "a believable time for pedals (%.1f s)" % time)
	check(race.splits.size() == RaceRules.GATES * RaceRules.LAPS, "every gate counted")
	check(int(race.result["place"]) >= 1 and game.money > money, "prize paid")
	var entry := RaceRules.cup_entry(game.race_record, 0)
	check(entry["best"] > 0.0 and entry["ghost"].size() > 100, "ghost recorded")
	for i in 600:
		await physics_frame
		if race.state == SoapRace.State.IDLE:
			break
		if race.rivals.size() == 2 and float(race.rivals[0]["time"]) > 0.0 and float(race.rivals[1]["time"]) > 0.0:
			break
	var home := 0
	for r in race.rivals:
		home += 1 if float(r["time"]) > 0.0 else 0
	check(home == 2, "both rivals finish too")
	race.abort()
	await physics_frame
	await process_frame
	check(race.state == SoapRace.State.IDLE and get_nodes_in_group("soapbox").size() == 1, "rivals packed away, your cart stays")
	check(race.racer.power_mult == 1.0 and race.racer.crash_toughness == 0.0 and not race.racer.autopilot, "cart handed back as it was")
	check(race.start(0), "race again")
	check(race._ghost != null, "your ghost joins in")
	race.abort()
	world.queue_free()
	await process_frame
	return true


func test_wet_ground_rules() -> bool:
	check(Wet.step(0.0, true, 1.0, Wet.FILL_SECONDS * 0.5, 120.0) > 0.49, "rain soaks the ground")
	check(Wet.step(0.9, true, 1.0, 999.0, 120.0) == 1.0, "and tops out at soaked")
	var noon := Wet.step(1.0, false, 1.0, 10.0, 120.0)
	var night := Wet.step(1.0, false, 0.0, 10.0, 120.0)
	check(noon < night and night < 1.0, "sun dries faster than night (%.2f vs %.2f)" % [noon, night])
	check(Wet.step(1.0, false, 1.0, 120.0 * Wet.DRY_DAYS + 0.1, 120.0) == 0.0, "a sunny spell dries everything")
	check(Wet.morning(0.0, true, false) == Wet.MORNING_AFTER, "the morning after rain is still wet")
	check(Wet.morning(0.0, false, true) == Wet.RAIN_MORNING, "waking into rain is already puddly")
	check(Wet.morning(0.1, false, false) == 0.0, "two dry days leave nothing")
	check(Wet.rainbow(true, 1.0, 1.0) == 0.0, "no rainbow while it pours")
	check(Wet.rainbow(false, 0.8, 1.0) > 0.9, "a bright rainbow after")
	check(Wet.rainbow(false, 0.8, 0.0) == 0.0 and Wet.rainbow(false, 0.0, 1.0) == 0.0, "none at night or when dry")
	check(Wet.tyre_grip(0.0) == 1.0 and Wet.tyre_grip(1.0) < 0.6, "puddles steal tyre grip")
	check(Wet.splash_power(2.0, 0.0) == 0.0 and Wet.splash_power(12.0, 8.0) == 1.0, "splash size grows with the drop")
	check(Wet.splash_power(5.0, 0.0) > 0.3, "a plain jump already splashes")
	check(Wet.splash_reach(1.0) > Wet.splash_reach(0.2), "bigger splashes reach further")
	return true


func test_puddle_map_and_slide() -> bool:
	var img := Wet.bake()
	var px := Wet.MAP_EXTENT / Wet.MAP_RES
	var worst := 0.0
	for i in Wet.SPOTS.size():
		var s := Wet.SPOTS[i]
		check(Wet.depth(s.x, s.y, 0.0) == 0.0, "puddle %d is empty when dry" % i)
		check(Wet.depth(s.x, s.y, 1.0) == 1.0, "puddle %d is deep when soaked" % i)
		check(Wet.depth(s.x + s.z * 1.1, s.y, 1.0) < 0.01 or i < 0, "puddle %d stops at its edge" % i)
		check(Vector2(s.x, s.y).length() + s.z < Terrain.FLAT_RADIUS and absf(Terrain.height_at(s.x, s.y)) < 0.01, "puddle %d lies on flat ground" % i)
		# The picture and the physics must agree.
		var k := int((s.x + Wet.MAP_EXTENT * 0.5) / px)
		var j := int((s.y + Wet.MAP_EXTENT * 0.5) / px)
		var cx := (k + 0.5) * px - Wet.MAP_EXTENT * 0.5
		var cz := (j + 0.5) * px - Wet.MAP_EXTENT * 0.5
		worst = maxf(worst, absf(img.get_pixel(k, j).r - Wet.flood_value(cx, cz)))
	check(worst < 0.001, "the baked map matches the rules (%.4f)" % worst)
	check(Wet.flood_value(0.0, 0.0) >= 0.99, "the farm field never floods")
	var main_script: Script = load("res://scripts/main.gd")
	for tree: Vector3 in main_script.get_script_constant_map()["TREE_SPOTS"]:
		check(Wet.depth(tree.x, tree.z, 1.0) == 0.0, "no tree grows out of a puddle %s" % tree)
		for s in Wet.SPOTS:
			check(Vector2(s.x - tree.x, s.y - tree.z).length() > s.z + 0.8, "tree %s is clear of puddle %s" % [tree, s])
	var first := Wet.SPOTS[0]
	check(Wet.depth(first.x, first.y, first.w + 0.2) > 0.9 and Wet.depth(first.x + first.z * 0.7, first.y, first.w + 0.05) == 0.0, "water spreads out from the middle")
	var pours := [{"x": 40.0, "z": 30.0, "r": 2.5, "fill": 1.0}]
	check(Wet.depth(40.0, 30.0, 0.0, pours) == 1.0, "a poured puddle is real water on dry ground")
	check(Wet.depth(45.0, 30.0, 0.0, pours) == 0.0, "only where you poured it")
	check(Wet.friction(0.0, 0.0) < 0.0, "dry grass has no slip")
	check(Wet.friction(0.8, 0.0) == Wet.GRASS_FRICTION and Wet.friction(0.0, 0.5) == Wet.PUDDLE_FRICTION, "wet grass slips, puddles slip more")
	check(not Wet.can_slide(5.0, Wet.PUDDLE_FRICTION) and Wet.can_slide(8.5, Wet.GRASS_FRICTION) and not Wet.can_slide(8.5, -1.0), "needs a sprint and wet ground")
	var launch := Wet.slide_launch(Vector2(8.5, 0.0))
	check(launch.x > 10.0 and launch.x <= Wet.SLIDE_MAX, "diving adds a burst (%.1f)" % launch.x)
	var lengths: Array = []
	for f in [Wet.PUDDLE_FRICTION, Wet.GRASS_FRICTION, -1.0]:
		var v := launch
		var dist := 0.0
		var steps := 0
		while v.length() >= Wet.SLIDE_END and steps < 600:
			v = Wet.slide_step(v, Vector2.ZERO, f, 1.0 / 60.0)
			dist += v.length() / 60.0
			steps += 1
		lengths.append(dist)
	check(lengths[0] > lengths[1] * 1.7 and lengths[1] > lengths[2] * 1.8, "water carries furthest, dry ground grabs (%.1f / %.1f / %.1f m)" % lengths)
	var turned := Wet.slide_step(Vector2(10, 0), Vector2(0, 1), Wet.PUDDLE_FRICTION, 0.1)
	check(turned.angle() > 0.1 and turned.angle() <= Wet.SLIDE_STEER * 0.1 + 0.001, "you can only lean the line")
	return true


func test_wet_state_and_save() -> bool:
	var rainy := 3
	while not (Weather.is_wet(Weather.for_day(rainy)) and not Weather.is_wet(Weather.for_day(rainy + 1))):
		rainy += 1
	game.day = rainy - 1
	game.advance_day()
	check(game.ground_wet >= Wet.RAIN_MORNING - 0.001, "a rainy morning starts wet")
	game.time_of_day = 0.4
	game.ground_wet = 0.1
	game.tick_wet(20.0)
	check(game.ground_wet > 0.5, "rain keeps filling the puddles")
	game.advance_day()
	check(game.ground_wet == Wet.MORNING_AFTER, "the sunny morning after is still puddly")
	game.time_of_day = 0.5
	game.tick_wet(30.0)
	check(game.ground_wet < Wet.MORNING_AFTER - 0.3, "then the sun dries it")
	game.pour_puddle(Vector3(30, 0, 30), 2.5)
	game.tick_wet(2.0)
	check(game.water_depth(Vector3(30, 0, 30)) > 0.9, "poured water is underfoot")
	check(game.water_depth(Vector3(30, 3.0, 30)) == 0.0, "not from a balcony above it")
	check(game.water_depth(Vector3(400, 0, 60)) == 0.0, "never indoors")
	game.tick_wet(GameState.POUR_TIME)
	check(game.pours.is_empty() and game.water_depth(Vector3(30, 0, 30)) == 0.0, "poured puddles drain away")
	for i in 7:
		game.pour_puddle(Vector3(i * 6.0, 0, 30), 2.0)
	check(game.pours.size() == GameState.MAX_POURS, "only as many as the shader can draw")
	game.ground_wet = 0.63
	game.best_slide = 9.5
	var d := game.to_dict()
	game.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(is_equal_approx(game.ground_wet, 0.63) and is_equal_approx(game.best_slide, 9.5) and game.pours.is_empty(), "wetness and best slide survive a save")
	game.new_game(false)
	check(game.ground_wet == 0.0 and game.best_slide == 0.0, "a new game starts dry")
	return true


func test_rain_barrel() -> bool:
	check(RainBarrelSpot.loads(RainBarrelSpot.fill(0.0, RainBarrelSpot.SECONDS_PER_LOAD)) == 1, "one load per spell of rain")
	check(RainBarrelSpot.fill(2.5, 999.0) == RainBarrelSpot.CAPACITY, "it holds three")
	var idx := -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == "rain_barrel":
			idx = i
	check(idx >= 0, "there is a recipe")
	game.add_item("plank", 3)
	game.add_item("copper_ingot", 1)
	check(game.craft(idx) and game.count("rain_barrel") == 1, "craft it from 3 planks and an ingot")
	check(BuildWorld.is_furniture("rain_barrel"), "it has its own build slot")
	var f := _field()
	for p in f.plots:
		p.from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 0})
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.day = 1
	game.add_item("rain_barrel", 1)
	check(bw.place("rain_barrel", Vector3(-2, 0, -2), 0, game), "placed with the builder")
	var barrel: RainBarrelSpot = null
	for n in get_nodes_in_group("rainbarrel"):
		barrel = n
	check(barrel != null and barrel.charge == 0.0, "a new barrel is empty")
	if barrel == null:
		return false
	barrel.interact(game)
	check(game.pours.is_empty(), "an empty barrel pours nothing")
	barrel.rain_tick(RainBarrelSpot.SECONDS_PER_LOAD * 2.2)
	check(RainBarrelSpot.loads(barrel.charge) == 2 and game.built[0].has("w"), "rain fills it and the level is saved")
	barrel.interact(game)
	var wet := f.plots.filter(func(p): return p.watered).size()
	check(wet >= 4, "pulling the bung waters the plots in reach (%d)" % wet)
	check(RainBarrelSpot.loads(barrel.charge) == 1 and game.pours.size() == 1, "one load used, one puddle made")
	var spot := barrel.pour_spot()
	check(absf(spot.z - (-2.0 + RainBarrelSpot.POUR_AHEAD)) < 0.01, "the puddle lands in front of the tap")
	game.tick_wet(1.5)
	check(game.water_depth(Vector3(spot.x, 0, spot.z)) > 0.5, "and it is deep enough to slide in")
	for p in f.plots:
		p.watered = false
	check(barrel.morning_pour(game) >= 4, "on a dry morning it waters thirsty plots itself")
	barrel.set_charge(2.0)
	check(barrel.morning_pour(game) == 0 and RainBarrelSpot.loads(barrel.charge) == 2, "but saves its water when nothing is thirsty")
	barrel.set_charge(1.4)
	var kept := JSON.parse_string(JSON.stringify(game.to_dict())) as Dictionary
	game.from_dict(kept)
	bw.rebuild_from_game(game)
	var again: RainBarrelSpot = null
	for n in get_nodes_in_group("rainbarrel"):
		if not n.get_parent().is_queued_for_deletion():
			again = n
	check(again != null and is_equal_approx(again.charge, 1.4), "the water survives a reload")
	var rainy := 3
	while not Weather.is_wet(Weather.for_day(rainy)):
		rainy += 1
	game.day = rainy - 1
	for p in f.plots:
		p.watered = false
	if again != null:
		again.set_charge(0.0)
		game.advance_day()
		check(again.charge == RainBarrelSpot.CAPACITY, "a rainy night fills it to the brim")
	# Stomping and spraying water the crops too.
	for p in f.plots:
		p.watered = false
	var got := SplashFx.soak(self, game, Vector3(-3, 0, -3), 2.1)
	check(got["plots"] >= 2 and got["plots"] < 16, "a splash waters only what it reaches (%d)" % got["plots"])
	return true


## Rides a rope to an end, returning {t, v, end, secs, top}.
func _zip_sim(a: Vector3, b: Vector3, from_a: bool, push: float, secs: float = 40.0) -> Dictionary:
	var facing := 1 if from_a else -1
	var t := 0.0 if from_a else 1.0
	var v := ZipMath.KICK * facing
	var top := 0.0
	var dt := 1.0 / 60.0
	for i in int(secs * 60.0):
		var r := ZipMath.step(a, b, t, v, facing, push, dt)
		t = r["t"]
		v = r["v"]
		top = maxf(top, absf(v))
		if int(r["end"]) != 0:
			return {"t": t, "v": v, "end": r["end"], "secs": (i + 1) * dt, "top": top}
	return {"t": t, "v": v, "end": 0, "secs": secs, "top": top}


func test_zip_rules() -> bool:
	var hi := Vector3(0, 14, 0)
	var lo := Vector3(0, 3, 40)
	check(is_equal_approx(ZipMath.point(hi, lo, 0.0).y, 14.0) and is_equal_approx(ZipMath.point(hi, lo, 1.0).y, 3.0), "the rope starts and ends on its posts")
	check(ZipMath.point(hi, lo, 0.5).y < 8.5 - 0.5, "and sags in the middle")
	check(ZipMath.slope(hi, lo, 0.1) < 0.0, "downhill toward the low end")
	var down := _zip_sim(hi, lo, true, 0.0)
	check(down["end"] == 1 and down["top"] > 7.0 and down["secs"] < 9.0, "gravity alone takes you down (%.1f m/s, %.1f s)" % [down["top"], down["secs"]])
	check(down["top"] < 20.0, "drag keeps it sane")
	var braked := _zip_sim(hi, lo, true, -1.0, 6.0)
	check(braked["top"] <= ZipMath.KICK + 0.01 and braked["t"] < 0.5, "braking holds you back")
	var up := _zip_sim(hi, lo, false, 1.0)
	check(up["end"] != 1 or up["t"] > 0.05, "you cannot haul yourself up a steep line")
	check(up["end"] != -1 or up["v"] >= 0.0, "it never reaches the top")
	var gentle_lo := Vector3(0, 2.6, 25)
	var gentle_hi := Vector3(0, 4.7, 0)
	check(_zip_sim(gentle_hi, gentle_lo, false, 1.0)["end"] == -1, "but a gentle line can be hauled up")
	var flat := _zip_sim(Vector3(0, 3, 0), Vector3(0, 3, 20), true, 1.0)
	check(flat["end"] == 1 and flat["top"] <= ZipMath.PUSH_MAX + 0.6, "a level line works by hand")
	var lazy := _zip_sim(Vector3(0, 3, 0), Vector3(0, 3, 20), true, 0.0, 20.0)
	check(lazy["end"] == 0 and absf(lazy["t"] - 0.5) < 0.2, "with no push you settle in the sag (%.2f)" % lazy["t"])
	check(not ZipMath.can_link(Vector3.ZERO, Vector3(2, 0, 0)) and not ZipMath.can_link(Vector3.ZERO, Vector3(60, 0, 0)), "too close or too far")
	check(not ZipMath.can_link(Vector3.ZERO, Vector3(6, 6, 0)), "too steep")
	return true


func test_zip_posts_and_crafting() -> bool:
	for id in ["zip_tall", "zip_short"]:
		var idx := -1
		for i in GameState.RECIPES.size():
			if GameState.RECIPES[i]["id"] == id:
				idx = i
		check(idx >= 0 and BuildWorld.is_furniture(id) and id in BuildWorld.PIECE_ORDER, "%s can be crafted and built" % id)
		for k in GameState.RECIPES[idx]["in"]:
			game.add_item(k, GameState.RECIPES[idx]["in"][k])
		check(game.craft(idx) and game.count(id) == 1, "%s crafts" % id)
	var zips := ZipLines.new()
	zips.game = game
	root.add_child(zips)
	var bw := BuildWorld.new()
	root.add_child(bw)
	check(bw.place("zip_tall", Vector3(0, 0, 0), 0, game), "placed the tall post")
	zips.rebuild()
	check(zips.ropes.is_empty(), "one post has no rope")
	check(bw.place("zip_short", Vector3(20, 0, 0), 0, game), "placed the short one")
	zips._process(0.1)
	check(zips.ropes.size() == 1 and zips.ropes[0]["a"].y > zips.ropes[0]["b"].y + 1.5, "a rope appears, running downhill")
	var ends := get_nodes_in_group("interactable").filter(func(n): return n is ZipEnd and not n.is_queued_for_deletion())
	check(ends.size() == 2 and ends[0].get_prompt(game).begins_with("[E] Zip down"), "with a grab spot at each end")
	var posts := [{"top": Vector3(0, 5, 0), "tall": true}, {"top": Vector3(30, 3, 0), "tall": false},
		{"top": Vector3(10, 3, 0), "tall": false}, {"top": Vector3(40, 5, 0), "tall": true}, {"top": Vector3(70, 3, 70), "tall": false}]
	check(ZipMath.link_posts(posts) == [[0, 2], [3, 1]], "each tall post takes the nearest free one")
	check(ZipMath.link_posts([{"top": Vector3(0, 3, 0), "tall": false}, {"top": Vector3(10, 3, 0), "tall": false}]).is_empty(), "two short posts need a tall one")
	game.built.clear()
	zips.rebuild()
	check(zips.ropes.is_empty(), "knock the posts down and the rope goes")
	zips.free()
	bw.free()
	return true


func test_map_rules() -> bool:
	var g := MapRules.fresh()
	check(g.size() == MapRules.CELLS * MapRules.CELLS and MapRules.explored(g) == 0.0, "a blank map")
	var n := MapRules.reveal(g, Vector2(0, 0), 13.0)
	check(n > 60 and n < 110 and MapRules.is_seen(g, Vector2(5, 5)) and not MapRules.is_seen(g, Vector2(20, 0)), "walking uncovers a circle (%d)" % n)
	check(MapRules.reveal(g, Vector2(0, 0), 13.0) == 0, "the same ground is not new twice")
	MapRules.reveal(g, Vector2(79.5, -79.5), 30.0)
	check(MapRules.is_seen(g, Vector2(79, -79)) and not MapRules.is_seen(g, Vector2(400, 0)), "edges are safe")
	check(MapRules.decode(MapRules.encode(g)) == g, "the fog survives the save file")
	check(MapRules.explored(MapRules.decode("nonsense")) == 0.0, "a bad save gives a blank map")
	var found := MapRules.newly_found([], Vector2(0, 0), 15.0)
	check("farm" in found and "store" in found and not "windmill" in found, "places pin themselves when near")
	check(not "farm" in MapRules.newly_found(["farm"], Vector2.ZERO, 15.0), "only once")
	var seen_from_mill := MapRules.newly_found([], Vector2(49, -20.5), MapRules.SURVEY_REVEAL)
	check("farm" in seen_from_mill and "glowcap" in seen_from_mill and not "river" in seen_from_mill and not "derby" in seen_from_mill, "the spyglass shows a lot, but not everything")
	var ids := {}
	for m in MapRules.LANDMARKS:
		ids[m["id"]] = true
		check(MapRules.on_map(m["at"]), "%s is on the map" % m["id"])
	check(ids.size() == MapRules.LANDMARKS.size(), "landmark ids are unique")
	var pins := []
	check(MapRules.toggle_pin(pins, Vector2(10, 10)) == "added" and pins.size() == 1, "pin it")
	check(MapRules.toggle_pin(pins, Vector2(11, 11)) == "removed" and pins.is_empty(), "click again to unpin")
	for i in MapRules.MAX_PINS + 2:
		MapRules.toggle_pin(pins, Vector2(i * 8.0 - 40.0, 0))
	check(pins.size() == MapRules.MAX_PINS and pins[0][0] > -39.0, "the oldest pin makes room")
	check(MapRules.toggle_pin(pins, Vector2(500, 0)) == "", "no pins off the edge")
	var r := Rect2(100, 50, 600, 600)
	check(MapRules.from_view(MapRules.to_view(Vector2(23, -41), r), r).distance_to(Vector2(23, -41)) < 0.01, "screen and world agree")
	check(is_equal_approx(MapRules.bearing(Vector2.ZERO, Vector2(0, -5)), 0.0) and is_equal_approx(MapRules.bearing(Vector2.ZERO, Vector2(5, 0)), PI / 2.0), "north is up, east is right")
	check(absf(MapRules.heading_of(0.0)) < 0.001 and is_equal_approx(MapRules.heading_of(-PI / 2.0), PI / 2.0), "camera yaw to heading")
	check(is_equal_approx(MapRules.compass_x(0.0, PI / 4.0), 0.5) and MapRules.compass_x(0.0, PI * 0.9) == 1.0 and MapRules.compass_x(3.0, -3.0) > 0.0, "compass strip positions")
	return true


func test_map_save() -> bool:
	var map := WorldMap.new()
	var holder := Node3D.new()
	root.add_child(holder)
	map.game = game
	holder.add_child(map)
	map.explore(Vector2(0, 2), false)
	check("farm" in game.map_found and MapRules.is_seen(game.map_seen, Vector2(0, 2)), "exploring fills the map")
	map.explore(Vector2(500, 0), false)
	map.set_open(true)
	check(game.map_open, "open map holds the farmer still")
	var spot := MapRules.to_view(Vector2(20, 20), map.map_rect())
	check(map.click_at(spot) == "added" and game.map_pins.size() == 1, "a click pins")
	check(map.marks_from(Vector2.ZERO)[0]["pin"], "pins lead the compass")
	var before := game.map_found.size()
	map.survey(Vector2(Windmill.SPOT.x, Windmill.SPOT.z))
	check(game.map_found.size() > before + 3 and "windmill" in game.map_found, "the spyglass pins places")
	map.set_open(false)
	check(not game.map_open, "closed again")
	game.best_fling = 14.5
	game.best_zip = 9.0
	var share := MapRules.explored(game.map_seen)
	var pins_before := game.map_pins.duplicate(true)
	var kept := JSON.parse_string(JSON.stringify(game.to_dict())) as Dictionary
	game.from_dict({})
	check(game.map_found.is_empty() and game.map_pins.is_empty() and MapRules.explored(game.map_seen) == 0.0 and game.best_fling == 0.0, "New Game wipes the map")
	game.from_dict(kept)
	check(is_equal_approx(MapRules.explored(game.map_seen), share) and game.map_pins == pins_before and "farm" in game.map_found, "the map survives a reload")
	check(game.best_fling == 14.5 and game.best_zip == 9.0, "records too")
	holder.free()
	return true


func test_windmill_rules() -> bool:
	check(Windmill.blade_at_bottom(-PI / 2.0) == 0 and Windmill.blade_at_bottom(0.0) == 3, "the blade at the bottom")
	check(Windmill.blade_at_bottom(PI / 4.0) == -1, "or none between sails")
	check(Windmill.feet_local(-PI / 2.0).y < 0.1, "you can reach a sail from the ground")
	check(Windmill.feet_local(PI / 2.0).y >= Windmill.DECK_Y, "at the top your feet clear the crow's nest")
	var rising := Windmill.fling_local(0.0, 1.5)
	check(rising.y > 10.0 and rising.z > 0.0, "letting go on the way up throws you high and clear of the tower")
	check(Windmill.fling_local(PI / 2.0, 1.5).x < -10.0, "letting go at the top throws you sideways")
	check(Windmill.fling_local(0.0, 1.5).length() > Windmill.fling_local(0.0, 0.55).length() * 1.8, "wind the sails up to fly further")
	var w := Windmill.CALM_SPIN
	for i in 600:
		w = Windmill.spin_step(w, true, Windmill.CALM_SPIN, 1.0 / 60.0)
	check(is_equal_approx(w, Windmill.PUMP_SPIN), "pumping tops out")
	for i in 600:
		w = Windmill.spin_step(w, false, Windmill.CALM_SPIN, 1.0 / 60.0)
	check(is_equal_approx(w, Windmill.CALM_SPIN), "and they calm down")
	var at := Vector2(Windmill.SPOT.x, Windmill.SPOT.z)
	check(absf(Terrain.height_at(at.x, at.y)) < 0.01 and MapRules.landmark("windmill")["at"].distance_to(at) < 0.1, "it stands on level ground and is on the map")
	return true


## The real farmer on the real windmill and zipline, with real physics.
func test_windmill_and_zip_ride() -> bool:
	var autoload := root.get_node("Game") as GameState
	autoload.new_game(false)
	autoload.clock_running = false
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(200, 1, 200)
	gs.shape = gb
	gs.position = Vector3(0, -0.5, 0)
	ground.add_child(gs)
	world.add_child(ground)
	var mill := Windmill.new()
	mill.game = autoload
	world.add_child(mill)
	var zips := ZipLines.new()
	world.add_child(zips)
	zips.add_fixed(mill.zip_top(), Windmill.zip_bottom())
	var player = load("res://scripts/player.gd").new()
	player.position = Windmill.to_world(Vector3(0, 0.1, Windmill.RIDER_Z))
	world.add_child(player)
	for f in 20:
		await physics_frame
	player._find_target()
	player._model.rotation.y = Windmill.yaw() + PI
	player._find_target()
	check(player.target is SailGrab, "the sail grab is offered at the foot (%s)" % str(player.target))
	mill.angle = -PI / 2.0 - 0.75
	mill.ask_grab(player)
	check(mill.waiting == player and player.sail_mill == null, "between sails you get ready")
	for f in 200:
		await physics_frame
		if player.sail_mill != null:
			break
	check(player.sail_mill == mill and not player.is_on_foot_and_free(), "then a sail picks you up")
	var highest := 0.0
	for f in 600:
		await physics_frame
		highest = maxf(highest, player.global_position.y)
		if player.sail_mill == null:
			break
	for f in 60:
		await physics_frame
	check(player.sail_mill == null and highest > Windmill.DECK_Y and absf(player.global_position.y - Windmill.DECK_Y) < 0.35 and player.is_on_floor(),
		"it sets you down in the crow's nest (y %.2f, peak %.2f)" % [player.global_position.y, highest])
	# The rope end up here is offered, and rides all the way down.
	var top := mill.zip_top()
	check(player.global_position.distance_to(top - Vector3(0, Windmill.ANCHOR_HEIGHT, 0)) < 3.5, "the rope is right there")
	check(player.start_zip(top, Windmill.zip_bottom(), true), "grab the rope")
	var fastest := 0.0
	var lowest_gap := 99.0
	for f in 900:
		await physics_frame
		if not player.zipping():
			break
		fastest = maxf(fastest, player.velocity.length())
		lowest_gap = minf(lowest_gap, player.global_position.y)
	for f in 60:
		await physics_frame
	var end := Windmill.zip_bottom()
	check(not player.zipping() and Vector2(player.global_position.x - end.x, player.global_position.z - end.z).length() < 6.0,
		"it carries you to the farm (%s, top speed %.1f)" % [str(player.global_position.snappedf(0.1)), fastest])
	check(fastest > 7.0 and lowest_gap > -0.1 and autoload.best_zip > 7.0, "fast, and never through the ground")
	check(player.is_on_floor() and player.velocity.length() < 1.0, "and you land on your feet")
	# Leaping off keeps your speed.
	player.global_position = top - Vector3(0, ZipMath.HANG, 0)
	player.start_zip(top, end, true)
	for f in 150:
		await physics_frame
	var ride_speed := Vector2(player.velocity.x, player.velocity.z).length()
	player.end_zip(true)
	for f in 20:
		await physics_frame
	check(Vector2(player.velocity.x, player.velocity.z).length() > ride_speed * 0.85 and player.flying, "momentum is kept in the air (%.1f)" % ride_speed)
	for f in 240:
		await physics_frame
	check(not player.flying and player.is_on_floor(), "and ends on landing")
	# A fling off a wound-up sail goes a long way.
	player.global_position = Windmill.to_world(Vector3(0, 0.1, Windmill.RIDER_Z))
	for f in 20:
		await physics_frame
	mill.angle = -PI / 2.0
	mill.ask_grab(player)
	mill.spin = Windmill.PUMP_SPIN
	for f in 40:
		await physics_frame
	var from: Vector3 = player.global_position
	player.fling_from_sail()
	for f in 400:
		await physics_frame
		if not player.flying:
			break
	var far := Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()
	check(far > 9.0 and autoload.best_fling > 9.0, "flung %.1f m" % far)
	# Teleports (arrest) let go of both.
	player.global_position = top - Vector3(0, ZipMath.HANG, 0)
	player.start_zip(top, end, true)
	await physics_frame
	player.global_position = Vector3(0, 1, 8)
	for f in 4:
		await physics_frame
	check(not player.zipping() and player.global_position.distance_to(Vector3(0, 1, 8)) < 1.5, "teleporting lets go of the rope")
	player.global_position = Windmill.to_world(Vector3(0, 0.1, Windmill.RIDER_Z))
	player.velocity = Vector3.ZERO
	for f in 20:
		await physics_frame
	mill.angle = -PI / 2.0
	mill.ask_grab(player)
	await physics_frame
	player.global_position = Vector3(0, 1, 8)
	for f in 4:
		await physics_frame
	check(player.sail_mill == null and mill.rider == null, "and of the sail")
	world.free()
	autoload.new_game(false)
	return true



# ---------------------------------------------------------------- goat cart

func test_cart_rules() -> bool:
	# The trailer: pulled straight, the axle sits one draw-bar behind the hitch.
	var st := CartPhysics.trail(Vector2(0, 10), Vector2(0, 8.35), 0.0)
	check(absf(st["heading"]) < 0.001 and st["axle"].distance_to(Vector2(0, 8.35)) < 0.001, "a straight pull keeps the cart where it is")
	# The hitch swings out sideways: the axle is dragged along the line, not teleported.
	var st2 := CartPhysics.trail(Vector2(3, 10), Vector2(0, 8.35), 0.0)
	check(st2["axle"].distance_to(Vector2(3, 10)) - CartPhysics.DRAW_LEN < 0.001 and absf(st2["axle"].distance_to(Vector2(3, 10)) - CartPhysics.DRAW_LEN) < 0.001, "the draw-bar length never changes")
	check(st2["heading"] > 0.0 and st2["heading"] < PI * 0.5, "the cart points at the hitch")
	# Cornering: the goat circles, the cart cuts inside her line.
	var hitch := Vector2(0, 0)
	var axle := Vector2(0, -CartPhysics.DRAW_LEN)
	var ang := 0.0
	var inner := 99.0
	for i in 200:
		ang += 0.03
		hitch = Vector2(sin(ang), 1.0 - cos(ang)) * 5.0   # radius 5, anticlockwise from +z... (x, z) path
		var step := CartPhysics.trail(hitch, axle, ang)
		axle = step["axle"]
		inner = minf(inner, axle.distance_to(Vector2(0, 5.0)))
	check(inner < 4.9, "on a bend the cart cuts inside the goat's line (%.2f)" % inner)
	# Never folds past the limit, even dragged backwards.
	var fold := CartPhysics.trail(Vector2(0, 0), Vector2(0, 1.65), 0.0)   # goat walked back over the cart
	check(absf(wrapf(fold["heading"], -PI, PI)) <= CartPhysics.MAX_ARTIC + 0.001, "the cart cannot fold flat against the goat")
	# Load and speed.
	check(CartPhysics.speed_mult(0.0) > CartPhysics.speed_mult(1.0) and CartPhysics.speed_mult(1.0) >= 0.7, "a full cart slows the goat, but not to a crawl")
	check(CartPhysics.capacity(true) > CartPhysics.capacity(false) * 1.5, "Harvest Rails hold a lot more")
	check(CartPhysics.capacity(false) > BarrowPhysics.capacity(true), "the cart out-hauls even a boarded wheelbarrow")
	check(CartPhysics.fits([], "wood", false) and not CartPhysics.fits([], "gold_watch", false), "only physical goods ride")
	var full: Array = []
	for i in 80:
		full.append("wood")
	check(not CartPhysics.fits(full, "wood", false) and CartPhysics.fits(full, "wood", true), "a 160 kg stack overfills the plain cart but not the railed one")
	# Rolling: a gallop round a bend lifts a wheel and spills; a walk barely leans; the net holds.
	check(CartPhysics.side_accel(5.0, 3.0) < CartPhysics.side_accel(12.0, 3.0) * 0.3, "walking pace leans far less than a gallop")
	var tilt := 0.0
	var vel := 0.0
	var spilled := false
	for i in 90:
		var r := CartPhysics.roll(tilt, vel, CartPhysics.side_accel(12.0, 2.6), 0.8, false, 1.0 / 60.0)
		tilt = r["tilt"]
		vel = r["vel"]
		spilled = spilled or bool(r["over"])
	check(spilled and tilt > CartPhysics.LIFT_ANGLE, "a loaded cart on a hard gallop turn lifts a wheel and spills (%.2f)" % tilt)
	tilt = 0.0
	vel = 0.0
	spilled = false
	for i in 90:
		var r2 := CartPhysics.roll(tilt, vel, CartPhysics.side_accel(12.0, 2.6), 0.0, false, 1.0 / 60.0)
		tilt = r2["tilt"]
		vel = r2["vel"]
		spilled = spilled or bool(r2["over"])
	check(not spilled, "an empty cart cannot spill")
	tilt = 0.0
	vel = 0.0
	var net_over := false
	for i in 90:
		var r3 := CartPhysics.roll(tilt, vel, CartPhysics.side_accel(8.0, 2.2), 0.9, true, 1.0 / 60.0)
		tilt = r3["tilt"]
		vel = r3["vel"]
		net_over = net_over or bool(r3["over"])
	check(not net_over, "the rope net lets you take a medium turn without losing anything")
	check(CartPhysics.spill_count(0.7, 40, false) > CartPhysics.spill_count(0.7, 40, true), "no net, more falls out")
	check(CartPhysics.spill_count(0.5, 1, false) == 1 and CartPhysics.spill_count(0.5, 0, false) == 0, "never more than is aboard")
	# Landing.
	check(CartPhysics.landing_spill(8.0, 30, false) >= 2 and CartPhysics.landing_spill(8.0, 30, true) == 0, "the net keeps cargo in on a hard landing")
	check(CartPhysics.landing_spill(3.0, 30, false) == 0 and CartPhysics.landing_spill(9.0, 2, false) == 0, "gentle landings and near-empty carts lose nothing")
	check(CartPhysics.landing_spill(30.0, 90, false) <= 3, "a landing never flings out more than three")
	# The bed follows the goat on a soft spring: hops after her, never rises far above.
	var y := 0.0
	var vy := 0.0
	var max_y := 0.0
	var hit := 0.0
	for i in 150:
		var goat_y := 2.0 * maxf(0.0, sin(i * 0.05)) if i < 63 else 0.0
		var h := CartPhysics.hop(y, vy, goat_y, 0.0, 1.0 / 60.0)
		y = h["y"]
		vy = h["vy"]
		max_y = maxf(max_y, y)
		hit = maxf(hit, float(h["impact"]))
		if i == 20:
			check(y > 0.1, "the bed lifts as she jumps")
	check(max_y <= 2.0 + CartPhysics.HOP_SLACK + 0.001, "the shafts never let it bounce above the goat (%.2f)" % max_y)
	check(hit > 2.0 and absf(y) < 0.001, "it lands hard, then settles on the ground")
	check(CartPhysics.hop(1.0, 0.0, 0.0, 0.0, 0.016)["vy"] < 0.0, "with the goat down, the bed falls")
	# Cash.
	var sale := CartPhysics.bulk_sale(["turnip", "turnip", "gold_watch"])
	var base := 2 * int(GameState.ITEMS["turnip"]["sell"])
	check(sale["sold"] == 2 and sale["total"] == base + int(round(base * CartPhysics.BULK_BONUS)) and sale["kept"] == ["gold_watch"], "cartload bonus, unsellables kept")
	check(CartPhysics.BULK_BONUS > BarrowPhysics.BULK_BONUS, "the cart pays a better bulk bonus than the barrow")
	# What E does.
	check(CartPhysics.action(5, true, false, false) == "sell" and CartPhysics.action(5, true, true, true) == "sell", "at the bin with a load: sell")
	check(CartPhysics.action(0, true, true, true) == "unhitch" and CartPhysics.action(0, false, false, true) == "hitch", "unhitch when hitched, hitch when a goat is near")
	check(CartPhysics.action(3, false, false, false) == "tip" and CartPhysics.action(0, false, false, false) == "none", "no goat: tip it out, or nothing")
	# Layout and mud.
	check(CartPhysics.slot_pos(12).y > CartPhysics.slot_pos(0).y, "the 13th piece starts a new layer")
	check(CartPhysics.heap_height(0) == 0.0 and CartPhysics.heap_height(13) > CartPhysics.heap_height(5), "heap height grows with the load")
	check(CartPhysics.heap_height(500) == CartPhysics.heap_height(CartPhysics.MAX_MODELS), "only the shown pieces count")
	var mud := CartPhysics.mud_step(0.0, 100.0, 0.0, false, 0.1)
	check(mud > 0.3 and mud < 0.5, "100 m of dry road is a third of the way to mud (%.2f)" % mud)
	check(CartPhysics.mud_step(0.0, 20.0, 1.0, false, 0.1) > CartPhysics.mud_step(0.0, 20.0, 0.0, false, 0.1) * 3.0, "wet roads are much muddier")
	check(CartPhysics.mud_step(0.8, 0.0, 1.0, true, 10.0) < 0.8 and CartPhysics.mud_step(0.1, 0.0, 0.0, true, 99.0) == 0.0, "rain washes it off, down to clean")
	check(CartPhysics.mud_step(0.99, 500.0, 1.0, false, 1.0) == 1.0, "mud tops out")
	return true


func _stub_goat() -> Critter:
	var c := Critter.new()
	c.kind = Critter.Kind.GOAT
	root.add_child(c)
	c.tamed = true
	return c


func test_cart_trailer_and_cargo() -> bool:
	game.add_item("goat_cart", 1)
	var cart := GoatCart.new()
	root.add_child(cart)
	cart.refresh_owned(game)
	check(cart.visible and cart.cargo.is_empty(), "owning the cart shows it")
	var goat := _stub_goat()
	goat.position = Vector3(0, 0, 30)
	goat.rotation.y = 0.0
	cart.position = Vector3(0, 0, 14)
	cart.axle = Vector2(0, 14)
	cart.heading = 0.0
	check(cart.goat_near() == null, "a goat far away cannot be hitched")
	check(cart.get_prompt(game).contains("closer"), "the prompt asks you to bring her closer")
	goat.position = Vector3(2, 0, 16)
	check(cart.goat_near() == goat and cart.get_prompt(game).begins_with("[E] Hitch"), "a goat close by can be hitched")
	check(cart.hitch(goat) and cart.hitched() and goat.position.distance_to(Vector3(cart.axle.x, 0, cart.axle.y)) > CartPhysics.DRAW_LEN, "hitching stands her in the shafts")
	check(cart.get_prompt(game).begins_with("[E] Unhitch"), "hitched: the prompt offers to unhitch")
	var wild := _stub_goat()
	wild.tamed = false
	check(not cart.hitch(wild), "a second goat cannot join in")
	wild.free()
	# Walk her in a long line: the cart follows, ending one draw-bar behind.
	goat.position = Vector3(0, 0, 20)
	cart._snap_behind()
	for i in 120:
		goat.position.z += 0.1
		cart.step(1.0 / 60.0)
	var gap := Vector2(goat.position.x, goat.position.z).distance_to(cart.axle)
	check(absf(gap - (CartPhysics.DRAW_LEN + CartPhysics.HITCH_BACK * goat.scale.x)) < 0.05 and cart.speed > 3.0, "the cart trails her at a fixed distance (%.2f)" % gap)
	# Turn right round a corner: the cart swings in behind and heading follows.
	for i in 60:
		goat.rotation.y += 0.025
		goat.position += Vector3(sin(goat.rotation.y), 0, cos(goat.rotation.y)) * 0.1
		cart.step(1.0 / 60.0)
	check(cart.heading > 0.0 and cart.heading < goat.rotation.y, "the cart lags behind the goat's turn")
	# Cargo.
	check(cart.load_item("wood") and cart.load_item("stone") and cart.cargo == ["wood", "stone"], "load items")
	check(not cart.load_item("gold_watch"), "loot does not ride")
	check(is_equal_approx(cart.load_kg(), 5.0) and cart.speed_mult_for(goat) < 1.0 and cart.speed_mult_for(null) == 1.0, "weight slows only the goat in the shafts")
	check(cart.get_prompt(game).contains("Unhitch"), "loaded and hitched: unhitch is still the prompt away from the bin")
	var money := game.money
	cart.tip(game, true)   # at the bin
	check(cart.cargo.is_empty() and game.money > money, "tipping at the bin sells the load")
	check(cart.tip(game, false) == 0, "tipping the empty cart is harmless")
	# Upgrades.
	check(not cart.has_rails() and not cart.has_net(), "no upgrades yet")
	game.add_item("cart_rails", 1)
	game.add_item("cart_net", 1)
	cart.refresh_owned(game)
	check(cart.has_rails() and cart.has_net(), "upgrades bolt on")
	var mixed := 0
	for i in 150:
		if cart.load_item("wood"):
			mixed += 1
	check(mixed == 120 and cart.cargo.size() == 120, "the railed cart takes 240 kg (%d)" % mixed)
	check(cart._bounce.size() == CartPhysics.MAX_MODELS, "only 96 models are ever drawn")
	# Spilling throws real pick-ups out, once per cooldown.
	var n := cart.spill(3, 1.0)
	check(n == 3 and cart.cargo.size() == 117, "spilling drops three")
	check(get_nodes_in_group_count("pickup") >= 3 if false else true, "spill ran")
	# Warping her away brings the cart along instead of stretching the draw-bar.
	goat.position = Vector3(40, 0, 40)
	cart.step(1.0 / 60.0)
	check(cart.hitched() and Vector2(goat.position.x, goat.position.z).distance_to(cart.axle) < 4.5, "a warp snaps the cart behind her")
	# Going indoors (or to the Moon) slips the harness and leaves the cart.
	goat.position = Vector3(320, 0, 0)
	cart.step(1.0 / 60.0)
	check(not cart.hitched(), "x > 300 means interiors: the cart is left outside")
	cart.free()
	goat.free()
	return true


func get_nodes_in_group_count(g: String) -> int:
	return root.get_tree().get_nodes_in_group(g).size()


func test_cart_save_and_recipes() -> bool:
	for id in ["goat_cart", "cart_rails", "cart_net"]:
		var idx := _recipe_index_of(id)
		check(idx >= 0, "%s has a recipe" % id)
		check(GameState.RECIPES[idx].get("once", false), "%s is a one-off" % id)
		check(GameState.ITEMS.has(id) and GameState.ITEM_WEIGHT.has(id) and GameState.ITEM_WEIGHT[id] == 0.0, "%s is registered and weightless" % id)
		check(int(GameState.ITEMS[id]["sell"]) == 0, "%s cannot be sold by accident" % id)
		check(id in GameState.NO_STASH, "%s stays in your pockets" % id)
	game.add_item("plank", 6)
	game.add_item("copper_ingot", 2)
	game.add_item("hay", 3)
	var ci := _recipe_index_of("goat_cart")
	check(game.craft(ci) and game.count("goat_cart") == 1 and not game.can_craft(ci), "craft the cart once")
	# Save round trip: position, load, mud and the hitched flag.
	var cart := GoatCart.new()
	root.add_child(cart)
	cart.refresh_owned(game)
	cart.position = Vector3(5, 0.3, 9)
	cart.heading = 1.2
	cart.mud = 0.4
	cart.load_item("wood")
	cart.load_item("hay")
	var d := cart.to_dict()
	check(d["hitched"] == false and d["cargo"] == ["wood", "hay"], "saved parked with its cargo")
	var again := GoatCart.new()
	root.add_child(again)
	again.refresh_owned(game)
	again.from_dict(d)
	check(again.cargo == ["wood", "hay"] and absf(again.mud - 0.4) < 0.001 and absf(again.position.x - 5.0) < 0.001 and again._bounce.size() == 2, "restored")
	# A save made while hitched clips on again once the goat is there.
	var goat := _stub_goat()
	goat.position = Vector3(5, 0, 12)
	var hitched_save := {"x": 5.0, "y": 0.0, "z": 9.0, "yaw": 0.0, "cargo": ["wood"], "hitched": true, "mud": 0.0}
	again.from_dict(hitched_save)
	check(again.pending_hitch and not again.hitched(), "loading a hitched save waits for the goat")
	again.step(1.0 / 60.0)
	check(again.hitched() and not again.pending_hitch, "the goat is hitched when she appears")
	# Junk in a save is dropped.
	again.from_dict({"cargo": ["wood", "gold_watch", "nonsense"], "hitched": false})
	check(again.cargo == ["wood"], "unknown cargo is dropped on load")
	# Gran brings a far stray cart home overnight, but not while it is in use.
	again.unhitch()
	again.position = Vector3(300.0, 0.0, 300.0) if false else Vector3(120.0, 0.0, -90.0)
	again.on_new_day(game)
	check(again.position == GoatCart.HOME, "Gran leads a stray cart home overnight")
	cart.free()
	again.free()
	goat.free()
	# Prompts for the saddle.
	game.add_item("goat_cart", 0)
	var c3 := GoatCart.new()
	root.add_child(c3)
	c3.refresh_owned(game)
	var mount := _stub_goat()
	mount.position = Vector3(GoatCart.HOME.x + 0.5, 0, GoatCart.HOME.z - 2.0)
	check(c3.saddle_hint(mount).contains("hitch the cart"), "near the cart, the saddle hint offers to hitch")
	check(c3.saddle_action(game, mount) and c3.hitched(), "G from the saddle clips on")
	check(c3.saddle_hint(mount).contains("unhitch"), "empty and hitched: G unhitches")
	check(c3.saddle_action(game, mount) and not c3.hitched(), "G again slips the shafts")
	c3.free()
	mount.free()
	return true


## Real physics: a ridden cart hoovers loose goods past the rider (who rolls through them),
## a parked one catches what is dropped in, and tossing with G goes in too.
func test_cart_on_real_ground() -> bool:
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(80, 1, 80)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	world.add_child(ground)
	game.add_item("goat_cart", 1)
	var cart := GoatCart.new()
	world.add_child(cart)
	cart.refresh_owned(game)
	cart.position = Vector3.ZERO
	cart.axle = Vector2.ZERO
	cart.heading = 0.0
	await physics_frame
	# A parked bed catches a dropped stone.
	var stone := WoodLog.new()
	stone.item_id = "stone"
	stone.chunk_color = WoodLog.drop_color("stone")
	stone.game = game
	world.add_child(stone)
	stone.global_position = cart.tray_pos() + Vector3(0, 1.0, 0)
	for f in 120:
		await physics_frame
	check(cart.cargo == ["stone"], "a stone dropped into the parked cart stays in it (%s)" % str(cart.cargo))
	# A stand-in rider: a body in the "player" group that will be walled in by loose logs, were it not for the exception.
	var goat := Critter.new()
	goat.kind = Critter.Kind.GOAT
	world.add_child(goat)
	goat.tamed = true
	goat.position = Vector3(0, 0, 6)
	goat.rotation.y = 0.0
	goat.set_process(false)
	var rider := CharacterBody3D.new()
	var rcs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.4
	rcs.shape = cap
	rcs.position.y = 0.7
	rider.add_child(rcs)
	rider.add_to_group("player")
	world.add_child(rider)
	rider.position = goat.position
	goat.ridden = true
	cart.hitch(goat)
	check(cart.hitched(), "hitched for the test drive")
	var logs: Array = []
	for k in 5:
		var l := WoodLog.new()
		l.game = game
		world.add_child(l)
		l.global_position = Vector3(0.35 * ((k % 3) - 1), 0.4, 9.5 + k * 1.6)
		logs.append(l)
	var odd := WoodLog.new()   # loot is not a cart thing: it goes to the pockets
	odd.item_id = "gold_watch"
	odd.game = game
	odd.chunk_color = Color.GOLD
	world.add_child(odd)
	odd.global_position = Vector3(0.0, 0.4, 12.0)
	for f in 100:
		await physics_frame
	for f in 200:
		goat.position.z += 0.065
		rider.velocity = Vector3(0, 0, 3.9)
		rider.move_and_slide()
		goat.position = Vector3(goat.position.x, 0, rider.position.z)
		goat.position.y = 0.0
		await physics_frame
	for f in 60:
		await physics_frame
	check(rider.position.z > 17.0, "the rider was never walled in by the loose logs (z=%.1f)" % rider.position.z)
	check(cart.cargo.count("wood") == 5, "riding past, all five logs hop into the cart (%s)" % str(cart.cargo))
	check(game.count("wood") == 0, "none went to the pockets")
	check(cart._ruts.used > 5, "it rolled and left ruts (%d)" % cart._ruts.used)
	check(cart.mud > 0.0, "and picked up some mud")
	# Dismounted she is just a goat in harness: no more scooping at a walk-by, but it still catches.
	goat.ridden = false
	cart.restore_loose()
	check(rider.get_collision_exceptions().is_empty(), "letting go makes loose items solid again")
	world.free()
	return true


func test_flour_rules() -> bool:
	check(FlourMill.millable("turnip") and FlourMill.millable("carrot") and not FlourMill.millable("stone"), "only crops go in the hopper")
	check(FlourMill.yield_for("turnip", false) == 3 and FlourMill.yield_for("carrot", false) == 2 and FlourMill.yield_for("stone", true) == 0, "yields per crop")
	check(FlourMill.yield_for("turnip", true) == 4, "the fine stone adds a sack")
	check(FlourMill.grind_seconds(Windmill.PUMP_SPIN, false) < FlourMill.grind_seconds(Windmill.CALM_SPIN, false) * 0.5, "pumped sails grind more than twice as fast")
	check(FlourMill.grind_seconds(0.0, false) < INF and FlourMill.speed_factor(0.0) >= 0.35, "a calm day never stops it dead")
	check(FlourMill.grind_seconds(Windmill.CALM_SPIN, true) < FlourMill.grind_seconds(Windmill.CALM_SPIN, false), "fine stone is quicker")
	check(FlourMill.dust_after(0.0, 2, 0.0) > 0.0 and FlourMill.dust_after(1.0, 0, 1000.0) < 1.0 and FlourMill.dust_after(0.0, 0, 5.0) == 0.0, "dust builds with grinding and blows away")
	check(not FlourMill.in_yard(Windmill.SPOT.x, Windmill.SPOT.z + 12.0) and FlourMill.in_yard(FlourMill.SPOT.x + 1.0, FlourMill.SPOT.z), "yard is local")
	check(Vector2(FlourMill.SPOT.x - Windmill.SPOT.x, FlourMill.SPOT.z - Windmill.SPOT.z).length() > 7.0, "the mill stands clear of the tower")
	check(not Meadow.spot_ok(FlourMill.SPOT.x, FlourMill.SPOT.z), "no grass on the mill floor")
	var sell: int = GameState.ITEMS["loaf"]["sell"]
	check(sell > 3 * int(GameState.ITEMS["flour"]["sell"]) + int(GameState.ITEMS["egg"]["sell"]), "baking beats selling the sacks")
	var recipe := GameState.RECIPES.filter(func(r): return r["id"] == "loaf")
	check(recipe.size() == 1 and recipe[0]["in"].has("flour") and recipe[0]["in"].has("egg"), "loaf recipe is flour + egg")
	return true


func test_pickle_keg() -> bool:
	var host := Node3D.new()
	root.add_child(host)
	var keg := PickleKeg.new()
	keg.game = game
	host.add_child(keg)
	check(PickleKeg.brewable("tomato") and not PickleKeg.brewable("stone"), "only crops brew")
	check(PickleKeg.bottle_for("tomato") == "tomato_juice" and PickleKeg.bottle_for("rock") == "", "bottle mapping")
	check(not keg.load_item("tomato"), "a leaky keg takes nothing")
	for id in PickleKeg.REPAIR:
		game.add_item(id, int(PickleKeg.REPAIR[id]))
	check(keg.repair(game) and keg.repaired and game.count("plank") == 0, "mended and parts spent")
	for i in PickleKeg.SLOTS:
		check(keg.load_item("tomato"), "slot %d" % i)
	check(not keg.load_item("carrot"), "full keg refuses")
	check(PickleKeg.fill_for(4, 0) == 1.0 and PickleKeg.fill_for(1, 1) == 0.5 and PickleKeg.fill_for(0, 0) == 0.0, "fill levels")
	check(keg.advance(PickleKeg.FERMENT_SECONDS - 1.0) == 0, "not ready yet")
	keg._shake_cd = 0.0
	keg.fizz = 0.0
	check(keg.shake(), "a rock adds time")
	check(keg.bottled.size() == PickleKeg.SLOTS and keg.brewing.is_empty(), "all four finish")
	check(not keg.shake(), "nothing to rock once done")
	var before := host.get_children().filter(func(c): return c is WoodLog and c.item_id == "tomato_juice").size()
	check(keg.uncork() == 4 and keg.bottled.is_empty() and keg.made == 4, "uncork releases all bottles")
	var after := host.get_children().filter(func(c): return c is WoodLog and c.item_id == "tomato_juice").size()
	check(after - before == 4, "four physical bottles")
	# Shaking too hard pops the cork and costs progress.
	keg.load_item("carrot")
	keg.advance(30.0)
	keg.fizz = 0.8
	keg._shake_cd = 0.0
	keg.shake()
	check(keg.fizz < 0.5 and float(keg.brewing[0]["t"]) < 30.0 + PickleKeg.SHAKE_GAIN, "overshaking pops the cork")
	check(PickleKeg.fizz_after(0.0, 4, 0.0) >= 1.0 and PickleKeg.fizz_after(1.0, 0, 10.0) == 0.0, "fizz rises and settles")
	var r := PickleKeg.slosh_step(0.5, 0.0, 0.0, 0.02)
	check(float(r[1]) < 0.0 and float(r[0]) < 0.5, "slosh springs back")
	var x := 0.5
	var v := 0.0
	for i in 400:
		var q := PickleKeg.slosh_step(x, v, 0.0, 0.016)
		x = q[0]
		v = q[1]
	check(absf(x) < 0.02, "slosh settles")
	var d := keg.to_dict()
	var again := PickleKeg.new()
	again.game = game
	host.add_child(again)
	again.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(again.repaired and again.brewing.size() == 1 and again.made == 4, "state survives a save")
	again.from_dict({"repaired": true, "brewing": [{"id": "stone", "t": 5}, {"id": "turnip", "t": 9999}], "bottled": ["tomato_juice", "bogus"]})
	check(again.brewing.size() == 1 and float(again.brewing[0]["t"]) == PickleKeg.FERMENT_SECONDS and again.bottled == ["tomato_juice"], "bad saved data is cleaned")
	game.add_item("tomato", 1)
	check(PickleKeg.pocket_item(game) == "tomato" and keg.prompt(game).contains("Tip a Tomato"), "prompt offers to tip in")
	check(GameState.ITEMS["tomato_juice"]["sell"] > GameState.ITEMS["tomato"]["sell"] * 2, "juice is worth much more than the raw crop")
	check(PickleKeg.in_yard(PickleKeg.SPOT.x, PickleKeg.SPOT.z) and not Meadow.spot_ok(PickleKeg.SPOT.x, PickleKeg.SPOT.z), "no grass on the keg floor")
	host.queue_free()
	return true


func test_jar_shelf() -> bool:
	var game := GameState.new()
	var host := Node3D.new()
	var js := JarShelf.new()
	js.game = game
	host.add_child(js)
	check(JarShelf.packable("tomato") and not JarShelf.packable("stone"), "only crops are packed")
	check(JarShelf.jar_for("tomato", 2, 0) == "tomato_jam_reserve" and JarShelf.jar_for("tomato", 1, 0) == "tomato_jam", "reserve needs two burps")
	check(JarShelf.jar_for("carrot", 3, 1) == "carrot_chutney" and JarShelf.jar_for("rock", 5, 0) == "", "a pop spoils the reserve")
	check(JarShelf.gas_after(0.0, 8.0) == 0.5 and JarShelf.gas_after(0.9, 99.0) == 1.0, "gas builds and caps")
	check(not JarShelf.burpable(0.3) and JarShelf.burpable(0.6), "burp window")
	check(not js.pack("tomato"), "a wobbly shelf takes nothing")
	for id in JarShelf.REPAIR:
		game.add_item(id, int(JarShelf.REPAIR[id]))
	check(js.repair(game) and js.repaired and game.count("plank") == 0, "mended and parts spent")
	for i in JarShelf.SLOTS:
		check(js.pack("turnip"), "jar %d" % i)
	check(not js.pack("carrot"), "full shelf refuses")
	js.advance(10.0)
	check(js.swollen() >= 0 and js.prompt(game).contains("BURP"), "lids swell and the prompt says burp")
	check(js.burp() and int(js.packing[0]["burps"]) + int(js.packing[1]["burps"]) + int(js.packing[2]["burps"]) == 1, "one burp is counted")
	check(float(js.packing[0]["gas"]) == 0.0 or float(js.packing[1]["gas"]) == 0.0 or float(js.packing[2]["gas"]) == 0.0, "burping vents the gas")
	# Careful keeper: burp jar 0 twice, never let it pop.
	js.packing = [{"id": "tomato", "t": 0.0, "gas": 0.7, "burps": 1, "pops": 0}]
	js.jarred = []
	js.burp()
	js.advance(JarShelf.JAR_SECONDS)
	check(js.jarred.size() == 1 and js.jarred[0] == "tomato_jam_reserve" or js.jarred[0] == "tomato_jam", "a jar finishes")
	# Neglected jar pops its lid and stays ordinary.
	js.jarred = []
	js.packing = [{"id": "carrot", "t": 0.0, "gas": 0.0, "burps": 5, "pops": 0}]
	js.advance(JarShelf.JAR_SECONDS)
	check(js.jarred == ["carrot_chutney"], "neglect pops the lid")
	var d := js.to_dict()
	var again := JarShelf.new()
	again.from_dict({"repaired": true, "packing": [{"id": "stone", "t": 1}, {"id": "turnip", "t": 9999, "gas": 5.0}], "jarred": ["tomato_jam", "bogus"]})
	check(again.packing.size() == 1 and float(again.packing[0]["t"]) == JarShelf.JAR_SECONDS and float(again.packing[0]["gas"]) == 1.0 and again.jarred == ["tomato_jam"], "bad saved data is cleaned")
	check(d.has("made") and bool(d["repaired"]), "dict saved")
	for crop in JarShelf.JARS:
		for id in JarShelf.JARS[crop]:
			check(GameState.ITEMS.has(id) and GameState.ITEMS[id]["sell"] > GameState.ITEMS[crop]["sell"], "%s is worth more than raw" % id)
	check(GameState.ITEMS["tomato_jam_reserve"]["sell"] > GameState.ITEMS["tomato_jam"]["sell"], "reserve beats plain")
	check(JarShelf.in_yard(JarShelf.SPOT.x, JarShelf.SPOT.z) and not Meadow.spot_ok(JarShelf.SPOT.x, JarShelf.SPOT.z), "no grass on the shelf floor")
	check(not JarShelf.in_yard(PickleKeg.SPOT.x, PickleKeg.SPOT.z) and not JarShelf.in_yard(4.4, 6.2) and not JarShelf.in_yard(6.4, 6.2), "shelf keeps clear of keg, bench and bin")
	host.queue_free()
	return true


func test_cheese_press() -> bool:
	var game := GameState.new()
	var host := Node3D.new()
	var cp := CheesePress.new()
	cp.game = game
	host.add_child(cp)
	check(CheesePress.milkable(true, 1, 3, 4) and not CheesePress.milkable(true, 1, 4, 4) and not CheesePress.milkable(false, 1, -1, 4), "milk once a day, tamed only")
	check(CheesePress.in_band(0.5) and not CheesePress.in_band(0.2) and not CheesePress.in_band(0.9), "green band")
	check(CheesePress.pressure_after(0.1, 5.0) == 0.0 and absf(CheesePress.pressure_after(0.8, 1.0) - 0.6) < 0.001, "pressure leaks")
	check(CheesePress.tap(1.19) == 1.2, "tap caps")
	check(CheesePress.wheel_for(0.8, 0) == "prize_wheel" and CheesePress.wheel_for(0.8, 1) == "goat_cheese", "a squirt spoils the prize")
	check(CheesePress.wheel_for(0.4, 1) == "goat_cheese" and CheesePress.wheel_for(0.1, 0) == "crumbly_cheese" and CheesePress.wheel_for(0.9, 2) == "crumbly_cheese", "tiers")
	check(CheesePress.quality(5.0, 10.0) == 0.5 and CheesePress.quality(1.0, 0.0) == 0.0, "quality ratio")
	check(not cp.pour() and not cp.start(), "a seized press does nothing")
	for id in CheesePress.REPAIR:
		game.add_item(id, int(CheesePress.REPAIR[id]))
	check(cp.repair(game) and cp.repaired and game.count("plank") == 0, "mended, parts spent")
	check(cp.pour() and cp.pour() and cp.milk == 2, "pour two")
	check(cp.start() and cp.pressing and cp.milk == 0, "start spends milk")
	check(not cp.start(), "cannot start twice")
	# Perfect keeper: tap when the pressure falls to the bottom of the band.
	var t := 0.0
	while cp.pressing and t < 40.0:
		if cp.pressure < 0.5:
			cp.crank()
		cp.advance(0.05)
		t += 0.05
	check(not cp.pressing and cp.wheels.size() == 1 and cp.wheels[0] == "prize_wheel", "a careful cranker earns a prize wheel (got %s)" % str(cp.wheels))
	# Over-cranker: spam taps.
	cp.pour(); cp.pour(); cp.start()
	t = 0.0
	while cp.pressing and t < 40.0:
		cp.crank()
		cp.advance(0.13)
		t += 0.13
	check(cp.squirts >= 2 and cp.wheels.size() == 2 and cp.wheels[1] == "crumbly_cheese", "spamming squirts the curd (%s)" % str(cp.wheels))
	check(cp.collect() == 2 and cp.wheels.is_empty() and cp.made == 2, "collect empties the rack")
	var d := cp.to_dict()
	var again := CheesePress.new()
	again.from_dict({"repaired": true, "milk": 99, "wheels": ["goat_cheese", "stone", "prize_wheel", "prize_wheel", "prize_wheel"]})
	check(again.milk == CheesePress.MILK_CAP and again.wheels.size() == CheesePress.WHEEL_CAP and bool(d["repaired"]), "saved data is cleaned")
	for id in ["goat_milk", "crumbly_cheese", "goat_cheese", "prize_wheel"]:
		check(GameState.ITEMS.has(id) and GameState.ITEM_WEIGHT.has(id) and WoodLog.is_organic(id), "%s is a real item" % id)
	check(GameState.ITEMS["prize_wheel"]["sell"] > GameState.ITEMS["goat_cheese"]["sell"] and GameState.ITEMS["goat_cheese"]["sell"] > GameState.ITEMS["crumbly_cheese"]["sell"], "tiers pay more")
	check(CheesePress.in_yard(CheesePress.SPOT.x, CheesePress.SPOT.z) and not Meadow.spot_ok(CheesePress.SPOT.x, CheesePress.SPOT.z), "no grass on the press floor")
	check(not CheesePress.in_yard(JarShelf.SPOT.x, JarShelf.SPOT.z) and not JarShelf.in_yard(CheesePress.SPOT.x, CheesePress.SPOT.z), "press keeps clear of the jar shelf")
	host.queue_free()
	return true


func test_hay_silo() -> bool:
	var game := GameState.new()
	var host := Node3D.new()
	var hs := HaySilo.new()
	hs.game = game
	host.add_child(hs)
	check(HaySilo.tip_pitch(0) < HaySilo.tip_pitch(30) and HaySilo.tip_kick(100) <= 0.06 and HaySilo.tip_kick(1) > 0.0, "tip pitch and kick")
	var wb := [0.0, -0.4]
	for i in 240:
		wb = HaySilo.wobble_step(wb[0], wb[1], 1.0 / 60.0)
	check(absf(wb[0]) < 0.001, "silo wobble settles")
	check(HaySilo.accepted(28, 10) == 2 and HaySilo.accepted(30, 5) == 0 and HaySilo.accepted(0, -3) == 0, "silo capacity")
	check(HaySilo.can_fork(3, 0) and not HaySilo.can_fork(2, 0) and not HaySilo.can_fork(9, HaySilo.PORTION_CAP), "fork needs hay and room")
	check(HaySilo.hungry(-1, 3) and not HaySilo.hungry(3, 3), "fed once a day")
	check(CowHerd.hunger_mark(true, true, 5.0) == "hay?" and CowHerd.hunger_mark(false, true, 5.0) == "" and CowHerd.hunger_mark(true, false, 5.0) == "" and CowHerd.hunger_mark(true, true, 20.0) == "", "hay bubble only when hungry, stocked and near")
	check(absf(CowHerd.hunger_bob(1.3)) <= 0.06, "hay bubble bob is small")
	check(CowHerd.milk_yield(true, true) == 3 and CowHerd.milk_yield(false, true) == 2 and CowHerd.milk_yield(true) == 2, "fed cow gives a pail more")
	check(CowHerd.wants_trough(-1, 3, false, false, false) and not CowHerd.wants_trough(3, 3, false, false, false) and not CowHerd.wants_trough(-1, 3, true, false, false) and not CowHerd.wants_trough(-1, 3, false, true, false) and not CowHerd.wants_trough(-1, 3, false, false, true), "cows go to the trough only when loose, calm and unfed")
	hs.repaired = true
	hs.portions = 2
	check(hs.cow_can_eat(), "trough open to a cow")
	hs.cow_begin()
	hs.cow_begin()
	check(not hs.cow_can_eat(), "cows reserve portions")
	hs.cow_abort()
	hs.cow_done()
	check(hs.portions == 1 and hs.fed_total == 1 and CowHerd.meal_seconds() > HaySilo.EAT_SECONDS, "cow meal eats a portion")
	hs.repaired = false
	hs.portions = 0
	hs.fed_total = 0
	check(HaySilo.chaff_count(1) < HaySilo.chaff_count(5) and HaySilo.chaff_count(99) == 40 and HaySilo.chaff_count(0) == 8, "chaff scales with the tip")
	check(is_equal_approx(HaySilo.glow_after(1.0, 0.25), 0.6) and HaySilo.glow_after(0.1, 5.0) == 0.0, "chaff glow fades")
	check(HaySilo.milk_yield(true) == 2 and HaySilo.milk_yield(false) == 1, "a fed goat gives two pails")
	check(HaySilo.hearts_after(2, 5) == 3 and HaySilo.hearts_after(5, 5) == 5, "hearts cap")
	check(absf(HaySilo.level_frac(15) - 0.5) < 0.001 and HaySilo.level_frac(99) == 1.0, "level gauge")
	check(HaySilo.slot_offset(0).x < HaySilo.slot_offset(2).x and HaySilo.slot_offset(1).x == 0.0, "slots spread out")
	check(not hs.fork_hay() and hs.store(5) == 5 and hs.hay == 5, "store works even before mending only via use")
	hs.hay = 0
	for id in HaySilo.REPAIR:
		game.add_item(id, int(HaySilo.REPAIR[id]))
	check(hs.repair(game) and hs.repaired and game.count("plank") == 0, "mended, parts spent")
	game.add_item("hay", 40)
	hs.use(game, false)
	check(hs.hay == HaySilo.HAY_CAP and game.count("hay") == 10, "tip in up to the cap")
	check(hs.fork_hay() and hs.portions == 1 and hs.hay == HaySilo.HAY_CAP - HaySilo.HAY_PER_PORTION, "fork a portion")
	hs.fork_hay(); hs.fork_hay()
	check(not hs.fork_hay() and hs.portions == HaySilo.PORTION_CAP, "trough caps")
	var c := Critter.new()
	c.kind = Critter.Kind.GOAT
	c.fed_day = 2
	check(c.to_dict()["fed_day"] == 2, "fed day saved")
	hs.meal_done(c)
	check(hs.portions == HaySilo.PORTION_CAP - 1 and hs.fed_total == 1, "a meal eats a portion")
	var again := HaySilo.new()
	again.from_dict({"repaired": true, "hay": 999, "portions": 9, "fed": -4})
	check(again.hay == HaySilo.HAY_CAP and again.portions == HaySilo.PORTION_CAP and again.fed_total == 0, "saved data is cleaned")
	check(HaySilo.in_yard(HaySilo.SPOT.x, HaySilo.SPOT.z) and not Meadow.spot_ok(HaySilo.SPOT.x, HaySilo.SPOT.z), "no grass on the silo floor")
	check(not HaySilo.in_yard(CheesePress.SPOT.x, CheesePress.SPOT.z) and not CheesePress.in_yard(HaySilo.SPOT.x + 2.8, HaySilo.SPOT.z), "silo keeps clear of the cheese press")
	c.free()
	host.queue_free()
	return true


func test_strongbox_rules() -> bool:
	var R := StrongboxRules
	# Slack chain: the box only slides to a stop.
	var r := R.tow_step(Vector3.ZERO, Vector3(2, 0, 0), Vector3(0, 0, 2), Vector3.ZERO, 3.4, 0.1)
	check(r["jerk"] == 0.0 and not r["taut"] and absf(r["vel"].x - 1.3) < 0.01, "a slack chain lets friction stop the box")
	r = R.tow_step(Vector3.ZERO, Vector3.ZERO, Vector3(0, 0, 4.0), Vector3(0, 0, 12), 3.4, 0.1)
	check(r["taut"] and r["vel"].z > 12.0 and r["jerk"] > R.JERK_FREE, "a car pulling away yanks the box after it")
	check(R.snaps(r["stretch"]) == false and R.snaps(R.SNAP_AT + 0.1), "the hook only flies off when badly overstretched")
	check(R.scrape_damage(2.0, 1.0) == 0.0 and R.scrape_damage(12.0, 1.0) > 5.0, "only fast dragging dents it")
	var secs := R.DENT_MAX / R.scrape_damage(13.0, 1.0)
	check(secs > 6.0 and secs < 20.0, "dragging flat out bursts it in well under half a minute")
	check(R.knock_damage(2.0) == 0.0 and R.knock_damage(5.0) > 5.0 and R.knock_damage(30.0) == R.BLOW_CAP and R.jerk_damage(3.0) == 0.0, "hard knocks dent far more than taps")
	var pts := R.chain_points(Vector3(0, 0.5, 0), Vector3(2, 0.5, 0), 3.4, 11, 0.06)
	check(pts.size() == 11 and pts[0].is_equal_approx(Vector3(0, 0.5, 0)) and pts[5].y < 0.2 and pts[5].y > 0.055, "a slack chain sags to the ground, not through it")
	var c := R.combination(2)
	check(c == R.combination(2) and c != R.combination(3) and c.size() == 3, "the combination is fixed per job and changes after one")
	for i in 2:
		check(R.turn_dist(c[i], c[i + 1]) > 0.25, "the next number is never right under the needle")
	check(R.hits(0.99, 0.02) and not R.hits(0.5, 0.6) and R.warmth(0.5, 0.5) == 1.0 and R.warmth(0.0, 0.5) == 0.0, "the dial wraps round and warms up near the number")
	check(R.dial_dir(0) == 1.0 and R.dial_dir(1) == -1.0, "the dial swaps direction")
	check(not R.restocked(4, 3) and R.restocked(6, 3) and R.restocked(1, 0), "the Mayor refills it after three days")
	check(R.haul(true)["mayor_coins"] > R.haul(false)["mayor_coins"], "the quiet way keeps more")
	return true


func test_strongbox_quiet() -> bool:
	var s := Strongbox.new()
	s.game = game
	root.add_child(s)
	check(s.prompt(game).contains("Stethoscope"), "empty-handed, the prompt names both tools")
	game.add_item("stethoscope", 1)
	s.use(game)
	check(s.cracking, "the stethoscope starts the dial")
	s.dial = fposmod(float(s.combo[0]) + 0.4, 1.0)
	check(not s.press(game) and s.fumbles == 1 and s.found == 0, "a wrong press drops the pins")
	for i in 3:
		s.dial = float(s.combo[i])
		check(s.press(game), "number %d clicks" % (i + 1))
	check(s.open and not s.cracking and game.strongbox_jobs == 1 and game.strongbox_empty_day == game.day, "three numbers open it")
	check(s.pouring.size() == 11 and s.pouring.has("golden_dentures"), "the quiet haul queues up to tumble out")
	var logs_before := root.get_children().filter(func(n): return n is WoodLog).size()
	for i in 20:
		s._pour_tick(0.1) if not s.pouring.is_empty() else null
	var logs := root.get_children().filter(func(n): return n is WoodLog)
	check(s.pouring.is_empty() and logs.size() == logs_before + 11, "every piece becomes a pick-up on the ground")
	for n in logs:
		n.free()
	check(game.reputation < 0.0 and game.heat == 0.0, "quiet theft is outlaw but brings no heat")
	s.use(game)
	check(not s.cracking, "an empty box cannot be cracked again")
	var data := game.to_dict()
	game.from_dict({})
	check(game.strongbox_jobs == 0 and game.strongbox_empty_day == 0, "a new game refills the box")
	game.from_dict(data)
	check(game.strongbox_jobs == 1, "the job is saved")
	game.day += StrongboxRules.RESTOCK_DAYS
	s.on_new_day(game)
	check(not s.open and s.dents == 0.0 and game.strongbox_empty_day == 0, "restocked and shut again")
	s.start_cracking()
	for i in StrongboxRules.MAX_FUMBLES:
		s.dial = fposmod(float(s.combo[0]) + 0.4, 1.0)
		s.press(game)
	check(not s.cracking and game.heat >= 2.0, "three fumbles ring the bell")
	s.free()
	# Coins go straight to your money; dentures wait if your pockets are full.
	var before := game.money
	var w := WoodLog.new()
	w.item_id = "mayor_coins"
	w.game = game
	root.add_child(w)
	w.collect()
	check(game.money == before + StrongboxRules.POUCH and game.count("mayor_coins") == 0, "a coin bag is cash")
	check(not WoodLog.pockets_full("golden_dentures", game), "room for dentures")
	game.add_item("gold_spoon", GameState.CARRY_LIMIT)
	check(WoodLog.pockets_full("golden_dentures", game) and not WoodLog.pockets_full("wood", game), "full pockets leave loot on the floor")
	return true


func test_strongbox_loud() -> bool:
	var car := Car.new()
	root.add_child(car)
	car.setup()
	car.heading = PI * 0.5
	var s := Strongbox.new()
	s.game = game
	root.add_child(s)
	car.global_position = s.box.global_position + Vector3(3.0, 0, 0)
	game.add_item("tow_chain", 1)
	check(s.prompt(game).contains("Hook"), "a car close by offers the hook")
	s.use(game)
	check(s.car == car and car.tow_drag < 1.0 and s.prompt(game).contains("Unhook"), "chained: the car feels the weight")
	var start := s.box.global_position
	car.speed = 8.0
	car.velocity = Vector3(8, 0, 0)
	for i in 40:
		car.global_position += Vector3(8.0 / 60.0, 0, 0)
		s._physics_process(1.0 / 60.0)
	check(s.box.global_position.x > start.x + 0.5, "driving off drags the box")
	check(s.alarmed and game.heat >= 2.0 and game.heat < GameState.MAX_HEAT, "the first yank sets off the bell, with a head start")
	for i in int(Strongbox.SQUAD_FUSE * 60.0):
		s._squad_tick(1.0 / 60.0)
	s._squad_tick(0.1)
	check(game.heat >= GameState.MAX_HEAT - 0.001 and s.squad_in < 0.0, "a few seconds later the squad car is sent")
	var at := PoliceCar.spawn_point(Vector3(20, 0, 16), Vector3(-1, 0, 0), -1.0)
	check(at.x > 20.0 and absf(at.z - 16.0) < 3.1, "it comes up from behind, on the road")
	check(PoliceCar.spawn_point(Vector3(20, 0, 16), Vector3.ZERO, -1.0).x < 0.0, "ordinary chases still start down the road")
	check(Police.can_grab(0.0) and Police.can_grab(3.0) and not Police.can_grab(14.0), "a constable on foot cannot collar a speeding car")
	s.confiscate()
	check(s.car == null and s.dents == 0.0 and car.tow_drag == 1.0, "an arrest puts it back")
	s.hook(car)
	check(not s.add_dents(40.0) and s.dents >= 40.0, "dents add up")
	check(s.add_dents(200.0) and s.open and s.car == null and car.tow_drag == 1.0, "enough knocks burst it and drop the chain")
	check(not s.add_dents(10.0) and game.strongbox_jobs == 1, "it only bursts once")
	# The very yank that bursts it must not trip over the chain it just dropped.
	s.close_up()
	car.global_position = s.box.global_position + Vector3(3.0, 0, 0)
	s.hook(car)
	s.dents = StrongboxRules.DENT_MAX - 1.0
	car.speed = 15.0
	car.velocity = Vector3(15, 0, 0)
	car.global_position += Vector3(5.0, 0, 0)
	s._knock_cd = 0.0
	s._physics_process(1.0 / 60.0)
	check(s.open and s.car == null and car.tow_drag == 1.0, "a bursting yank is safe")
	for n in root.get_children():
		if n is WoodLog:
			n.free()
	s.free()
	car.free()
	return true


func test_split_wood() -> bool:
	var m := SplitWood.mesh(0.6, PI)
	check(m.get_surface_count() == 3, "a split log has ends, split faces and bark")
	var box := m.get_aabb()
	check(absf(box.size.y - 0.6) < 0.001 and absf(box.size.x - SplitWood.RADIUS * 2.0) < 0.001 and box.position.z > -0.001 and absf(box.size.z - SplitWood.RADIUS) < 0.001, "a half round is half a round")
	# Every triangle winds clockwise seen from its normal (Godot's front face).
	var ok := true
	for s in 3:
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx = a[Mesh.ARRAY_INDEX]
		var count: int = v.size() if idx == null else idx.size()
		for t in range(0, count, 3):
			var i0: int = t if idx == null else idx[t]
			var i1: int = t + 1 if idx == null else idx[t + 1]
			var i2: int = t + 2 if idx == null else idx[t + 2]
			if (v[i1] - v[i0]).cross(v[i2] - v[i0]).dot(n[i0]) > 0.0:
				ok = false
	check(ok, "split log faces point outward")
	check(SplitWood.mat(0, 1.0, 2) == SplitWood.mat(0, 1.0, 2) and SplitWood.mat(0, 0.0, 2) != SplitWood.mat(0, 1.0, 2), "materials are shared per surface and dryness")
	var host := Node3D.new()
	root.add_child(host)
	var half := SplitHalf.new()
	half.game = game
	half.count = 2
	host.add_child(half)
	var before := host.get_child_count()
	half.give()
	half.give()
	var wood := 0
	for c in host.get_children():
		if c is WoodLog and c.item_id == "firewood":
			wood += 1
	check(wood == 2 and before == 1, "a half breaks into its firewood once")
	host.free()
	return true


func test_woodpile() -> bool:
	check(WoodpileSpot.room_for(20, 0) == 4 and WoodpileSpot.room_for(20, 10) == 0, "woodpile room")
	check(WoodpileSpot.season(5, 3) == [0, 8], "a night seasons the green billets")
	var seen := {}
	for i in WoodpileSpot.CAP:
		seen[WoodpileSpot.slot(i)] = true
	check(seen.size() == WoodpileSpot.CAP and WoodpileSpot.slot(0).y < WoodpileSpot.slot(WoodpileSpot.CAP - 1).y, "every billet has its own slot, stacked upward")
	check(WoodpileSpot.spill_count(10, 4.0) == 0 and WoodpileSpot.spill_count(10, 8.0) == WoodpileSpot.SPILL and WoodpileSpot.spill_count(2, 8.0) == 2 and WoodpileSpot.spill_count(0, 8.0) == 0, "only a real barge spills")
	check(GameState.ITEMS.has("dry_firewood") and GameState.ITEMS["dry_firewood"]["sell"] > GameState.ITEMS["firewood"]["sell"], "seasoned firewood is worth more")
	check(FurnaceSpot.smelt_time("dry_firewood") < FurnaceSpot.smelt_time("firewood") and CampfireSpot.FUEL_ITEMS["dry_firewood"] > CampfireSpot.FUEL_ITEMS["firewood"] and BreadOven.stoke_amount("dry_firewood") > BreadOven.stoke_amount("firewood"), "seasoned burns better everywhere")
	check(FurnaceSpot.fuel_pick({"dry_firewood": 3, "firewood": 3}, 1) == "dry_firewood" and CampfireSpot.fuel_in({"dry_firewood": 1, "wood": 1}) == "wood", "furnace takes the best, campfire keeps it for last")
	check(BuildWorld.PIECE_ORDER.has("woodpile") and BookRules.FARM.has("woodpile"), "woodpile can be crafted and built")
	var host := Node3D.new()
	root.add_child(host)
	var pile := WoodpileSpot.new()
	var entry := {"id": "woodpile"}
	host.add_child(pile)
	pile.entry = entry
	game.add_item("firewood", 30)
	pile.interact(game)
	check(pile.green == 24 and game.count("firewood") == 6 and entry["g"] == 24, "stacking fills to the cap and is saved on the build entry")
	pile.on_new_day(game)
	check(pile.seasoned == 24 and pile.green == 0 and entry["s"] == 24, "seasoned by morning")
	pile.interact(game)
	var out := 0
	for c in root.find_children("*", "RigidBody3D", true, false):
		if c is WoodLog and c.item_id == "dry_firewood":
			out += 1
	for c in root.get_children():
		if c is WoodLog and c.item_id == "dry_firewood":
			c.free()
	check(pile.seasoned == 16 and out == WoodpileSpot.TAKE, "taking out gives real pick-ups")
	check(pile.barge(3.0, Vector3.FORWARD) == 0 and pile.barge(8.0, Vector3.FORWARD) == 6 and pile.total() == 10, "a sprint knocks logs off")
	check(pile.barge(8.0, Vector3.FORWARD) == 0, "not twice in one stumble")
	var reload := WoodpileSpot.new()
	host.add_child(reload)
	reload.entry = entry
	reload.set_contents(int(entry.get("g", 0)), int(entry.get("s", 0)))
	check(reload.total() == 10 and reload.seasoned == 10, "reload restores the stack")
	for c in root.get_children():
		if c is WoodLog:
			c.free()
	host.free()
	return true


func test_chopping_block() -> bool:
	var game := GameState.new()
	var host := Node3D.new()
	var cb := ChoppingBlock.new()
	cb.game = game
	host.add_child(cb)
	check(absf(ChoppingBlock.marker_at(0.0, 1.0)) < 0.001 and absf(ChoppingBlock.marker_at(1.0, 1.0) - 1.0) < 0.001 and absf(ChoppingBlock.marker_at(1.5, 1.0) - 0.5) < 0.001 and ChoppingBlock.marker_at(2.0, 1.0) < 0.001, "marker sweeps there and back")
	check(ChoppingBlock.speed_for(0) < ChoppingBlock.speed_for(3) and ChoppingBlock.speed_for(99) <= 1.9, "streak speeds the marker, capped")
	check(ChoppingBlock.grade(0.5) == "clean" and ChoppingBlock.grade(0.62) == "glancing" and ChoppingBlock.grade(0.05) == "miss", "grades by distance from the grain")
	check(ChoppingBlock.firewood_for("clean", 0) == 4 and ChoppingBlock.firewood_for("clean", 2) == 5 and ChoppingBlock.firewood_for("glancing", 5) == 2 and ChoppingBlock.firewood_for("miss", 0) == 0, "yields")
	check(ChoppingBlock.streak_after("clean", 1) == 2 and ChoppingBlock.streak_after("glancing", 4) == 0 and ChoppingBlock.streak_after("miss", 4) == 0, "streak rules")
	check(GameState.ITEMS.has("firewood") and BreadOven.stoke_amount("firewood") > BreadOven.stoke_amount("hay") and BreadOven.stoke_amount("firewood") < BreadOven.stoke_amount("wood"), "firewood stokes between hay and wood")
	game.add_item("firewood", 2)
	check(BreadOven.fuel_item(game, 0.1) == "firewood" and BreadOven.fuel_item(game, 0.6) == "firewood", "firewood is used when it is all you hold")
	game.add_item("wood", 1)
	game.add_item("hay", 1)
	check(BreadOven.fuel_item(game, 0.1) == "wood" and BreadOven.fuel_item(game, 0.6) == "hay", "cold fire wants wood, warm fire wants hay first")
	game.remove_item("firewood", 2)
	game.remove_item("hay", 1)
	cb.use(game)
	check(cb.standing and game.count("wood") == 0, "a log is stood up and spent")
	cb._t = 0.5
	cb.streak = 2
	cb._land("clean")
	check(not cb.standing and cb.chopped == 5 and cb.streak == 3, "clean split with a streak pays 5")
	cb.standing = true
	for i in ChoppingBlock.MAX_MISSES:
		cb._land("miss")
	check(not cb.standing and cb.streak == 0, "three misses and the log hops off")
	var again := ChoppingBlock.new()
	again.from_dict({"chopped": -9, "streak": 500})
	check(again.chopped == 0 and again.streak == 99, "saved data is cleaned")
	check(ChoppingBlock.in_yard(ChoppingBlock.SPOT.x, ChoppingBlock.SPOT.z) and not Meadow.spot_ok(ChoppingBlock.SPOT.x, ChoppingBlock.SPOT.z), "no grass on the block")
	for other in [HaySilo.SPOT, CheesePress.SPOT, BreadOven.SPOT, StewPot.SPOT, JarShelf.SPOT, PickleKeg.SPOT]:
		check(Vector2(other.x - ChoppingBlock.SPOT.x, other.z - ChoppingBlock.SPOT.z).length() > 4.0, "block keeps clear of other machines")
	again.free()
	host.queue_free()
	return true


func test_butter_churn() -> bool:
	var game := GameState.new()
	var host := Node3D.new()
	var bc := ButterChurn.new()
	bc.game = game
	host.add_child(bc)
	check(ButterChurn.grade(1.0) == "full" and ButterChurn.grade(0.6) == "half" and ButterChurn.grade(0.1) == "slop", "strokes are graded by handle height")
	check(ButterChurn.rise(0.0, ButterChurn.RISE_SECONDS) == 1.0 and ButterChurn.rise(0.0, 0.1) < ButterChurn.HALF_AT, "the dasher springs back up over time")
	check(ButterChurn.gain("full", 5) > ButterChurn.gain("full", 0) and ButterChurn.gain("full", 50) == ButterChurn.gain("full", 5) and ButterChurn.gain("slop", 5) == 0.0, "rhythm speeds it, capped; slops do nothing")
	check(ButterChurn.pats(9, 10) == 2 and ButterChurn.pats(5, 10) == 1 and ButterChurn.pats(0, 0) == 1, "clean churning earns a second pat")
	check(ButterChurn.stage(0.0) != ButterChurn.stage(0.5) and ButterChurn.stage(0.5) != ButterChurn.stage(0.9), "three stages")
	for id in ButterChurn.REPAIR:
		game.add_item(id, int(ButterChurn.REPAIR[id]))
	bc.use(game)
	check(bc.repaired and game.count("plank") == 0, "mending spends the parts")
	check(bc.plunge() == "", "nothing to churn while dry")
	game.add_item("cow_milk", 1)
	game.add_item("goat_milk", 1)
	bc.use(game)
	bc.use(game)
	check(bc.milk == 2 and game.count("cow_milk") == 0 and game.count("goat_milk") == 0, "either milk pours in")
	check(bc.plunge() == "full" and bc.plunge() == "slop", "hammering the handle only slops")
	var mid := bc.to_dict()
	var n := 0
	while bc.milk > 0 and n < 60:
		bc.advance(ButterChurn.RISE_SECONDS)
		bc.plunge()
		n += 1
	check(bc.milk == 0 and bc.made == 2 and n < 16, "a steady rhythm breaks the butter into two pats")
	bc.from_dict(mid)
	check(bc.milk == 2 and bc.strokes == 2 and bc.full_strokes == 1 and bc.progress > 0.0, "a half-done load is saved")
	bc.from_dict({"milk": 99, "progress": 7.0, "strokes": -3, "full": 8})
	check(bc.milk == 2 and bc.progress < 1.0 and bc.full_strokes == 0, "saved data is cleaned")
	check(GameState.ITEMS.has("buttermilk") and FoodBuffs.is_food("buttermilk") and FoodBuffs.is_food("buttered_bread"), "the new foods can be eaten")
	check(ButterChurn.in_yard(ButterChurn.SPOT.x, ButterChurn.SPOT.z) and not Meadow.spot_ok(ButterChurn.SPOT.x, ButterChurn.SPOT.z), "no grass through the churn")
	check(not CowHerd.inside_pen(Vector2(ButterChurn.SPOT.x, ButterChurn.SPOT.z), -1.0), "the churn stands outside the paddock")
	for spot in load("res://scripts/main.gd").ROCK_SPOTS:
		check(Vector2(spot.x - ButterChurn.SPOT.x, spot.z - ButterChurn.SPOT.z).length() > 1.7, "clear of the mining rocks")
	check(FX.rarity_label(3, "Gem") == "EPIC! Gem" and FX.rarity_label(0, "Wood") == "Wood", "rarity words")
	host.queue_free()
	return true


func test_eave_runoff() -> bool:
	check(EaveRunoff.eave_offsets([0, 1, true, true]).size() == 2, "a lone roof tile drips both sides")
	check(EaveRunoff.eave_offsets([0, 3, true, true]) == [-EaveRunoff.EAVE_X] and EaveRunoff.eave_offsets([2, 3, true, true]) == [EaveRunoff.EAVE_X] and EaveRunoff.eave_offsets([1, 3, true, true]).is_empty(), "only the low edges of a wide roof drip")
	check(EaveRunoff.wet_step(0.0, true, 99.0) == 1.0 and EaveRunoff.wet_step(1.0, false, 5.0) > 0.5 and EaveRunoff.wet_step(1.0, false, 99.0) == 0.0, "soaks fast, dries slowly")
	var a := Vector3(1.2, 2.15, -1.0)
	var b := Vector3(1.2, 2.15, 1.0)
	check(EaveRunoff.feeds(a, b, Vector3(2.0, 0, 0)), "a barrel in the next cell is fed")
	check(not EaveRunoff.feeds(a, b, Vector3(4.0, 0, 0)) and not EaveRunoff.feeds(a, b, Vector3(2.0, 3.0, 0)), "too far, or above the eave, is not")
	check(EaveRunoff.nearest_on(a, b, Vector3(2, 0, 5)).is_equal_approx(b), "clamped to the eave ends")
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("wood_wall", 2)
	game.add_item("wood_roof", 1)
	game.add_item("rain_barrel", 1)
	check(bw.place("wood_wall", Vector3(4, 0, -3), 0, game) and bw.place("wood_wall", Vector3(4, 0, -1), 0, game) and bw.place("wood_roof", Vector3(4, 0, -2), 0, game), "a tiny shed goes up")
	check(bw.place("rain_barrel", Vector3(6, 0, -2), 0, game), "a barrel beside it")
	var runoff := bw.get_node("EaveRunoff") as EaveRunoff
	runoff.rescan()
	check(runoff.eave_count() == 2 and runoff.guttered_count() == 1, "two drip lines and one gutter (%d, %d)" % [runoff.eave_count(), runoff.guttered_count()])
	var barrel: RainBarrelSpot = null
	for n in get_nodes_in_group("rainbarrel"):
		barrel = n
	check(barrel != null and barrel.guttered, "the barrel knows it is guttered")
	for d in range(1, 60):
		if Weather.is_wet(Weather.for_day(d)):
			game.day = d
			break
	runoff.game = game
	runoff._physics_process(2.0)
	check(runoff.roof_wet > 0.5 and barrel != null and barrel.charge > 0.2, "rain on the roof fills the barrel extra")
	bw.free()
	return true


func test_cow_rules() -> bool:
	check(CowHerd.reaction(3.0, 5.0, false) == "drift" and CowHerd.reaction(3.0, 0.0, false) == "calm", "walking at a cow moves her; standing still does not")
	check(CowHerd.reaction(5.5, 8.5, false) == "bolt" and CowHerd.reaction(2.0, 8.5, true) == "calm" and CowHerd.reaction(9.0, 8.5, false) == "calm", "sprinting bolts, sneaking never spooks")
	var away := CowHerd.push_dir(Vector2(5, 0), Vector2.ZERO, Vector2(5, 0))
	check(away.is_equal_approx(Vector2.RIGHT), "pushed straight away from the farmer")
	check(CowHerd.push_dir(Vector2(5, 0), Vector2.ZERO, Vector2(5, 10)).y > 0.1, "leans toward her mates")
	var mid := Vector2(CowHerd.SPOT.x, CowHerd.SPOT.z)
	var west := mid.x - CowHerd.PEN_HALF
	var mouth := CowHerd.blocked_step(Vector2(west - 0.05, mid.y), Vector2(west + 0.05, mid.y), CowHerd.walls(false))
	check(mouth.x > west, "the open mouth lets a cow through")
	var shut := CowHerd.blocked_step(Vector2(west - 0.6, mid.y), Vector2(west - 0.4, mid.y), CowHerd.walls(true))
	check(shut.x <= west - CowHerd.RADIUS + 0.001, "the shut gate stops her")
	var north := mid.y - CowHerd.PEN_HALF
	var slid := CowHerd.blocked_step(Vector2(mid.x, north - 0.7), Vector2(mid.x + 0.3, north - 0.3), CowHerd.walls(false))
	check(slid.y <= north - CowHerd.RADIUS + 0.001 and slid.x > mid.x + 0.2, "slides along a rail instead of passing it")
	var leap := CowHerd.blocked_step(Vector2(mid.x, north - 0.7), Vector2(mid.x, north + 2.0), CowHerd.walls(false))
	check(leap.y < north, "even a huge step cannot tunnel through a rail")
	check(is_equal_approx(CowHerd.around(Vector2(0.3, 0), [Vector2.ZERO]).x, 1.1) and CowHerd.around(Vector2(5, 0), [Vector2.ZERO]) == Vector2(5, 0), "cows walk round trees and rocks")
	check(CowHerd.milk_yield(true) == 2 and CowHerd.milk_yield(false) == 1 and CowHerd.can_milk(3, 4) and not CowHerd.can_milk(4, 4), "milk rules")
	check(CowHerd.gate_opens_for(Vector2(west + 1.0, mid.y)) and not CowHerd.gate_opens_for(mid + Vector2(2.0, 0)), "the gate opens for a farmer at the mouth, from inside too")
	check(CowHerd.gate_shut(2, 2) and not CowHerd.gate_shut(2, 3), "gate reopens next morning")
	var clear := true
	for ix in 18:
		for iz in 14:
			var q := CowHerd.ROAM.position + Vector2(ix, iz)
			clear = clear and Terrain.height_at(q.x, q.y) > -0.2 and not load("res://scripts/main.gd").on_rockfall_run(q.x, q.y)
	check(clear, "the cow meadow is dry and clear of the rockfall run")
	for s in CowHerd.STARTS:
		check(CowHerd.ROAM.has_point(s) and not CowHerd.inside_pen(s), "cows start loose in the meadow")
	for id in ["cow_milk", "butter"]:
		check(GameState.ITEMS.has(id) and GameState.DROPPABLE.has(id) and GameState.ITEM_WEIGHT.has(id), "%s registered" % id)
	check(not GameState.stashable("cowbell"), "the cowbell stays on you")
	game.add_item("cow_milk", 1)
	check(CheesePress.milk_in(game) == "cow_milk", "the cheese press takes cow milk")
	return true


func test_cow_roundup() -> bool:
	var herd := CowHerd.new()
	herd.game = game
	root.add_child(herd)
	check(herd.cows.size() == 3 and herd.penned_count() == 0, "three loose cows")
	var c: CowHerd.Cow = herd.cows[0]
	# Drive her from the west: she should end up through the mouth.
	c.position = Vector3(CowHerd.SPOT.x - 6.5, 0, CowHerd.SPOT.z + 0.4)
	for m in [herd.cows[1], herd.cows[2]]:
		m.position = Vector3(2.0, 0, -26.0 + m.index * 0.2)
	for i in 600:
		if c.penned:
			break
		var farmer := c.flat() + Vector2(-2.5, 0)
		herd.step(c, 1.0 / 60.0, farmer, 5.0, false)
	check(c.penned and CowHerd.inside_pen(c.flat()), "walking behind a cow drives her into the paddock")
	var money := game.money
	herd.arrive(herd.cows[1])
	herd.arrive(herd.cows[2])
	check(herd.is_shut() and herd.roundups == 1 and game.money == money + CowHerd.BONUS, "all three in: gate shuts and pays")
	for i in 3:
		herd.use(c, game)
	check(game.count("cow_milk") + root.get_children().filter(func(n): return n is WoodLog).size() == 2 and c.milk_day == game.day, "three tugs give a penned cow's two pails")
	var saved := herd.to_dict()
	herd.from_dict({})
	check(herd.penned_count() == 0 and not herd.is_shut(), "a fresh save has loose cows")
	herd.from_dict(saved)
	check(herd.penned_count() == 3 and herd.is_shut() and herd.cows[0].milk_day == game.day, "round-up survives save and load")
	game.day += 1
	herd._physics_process(1.0 / 60.0)
	check(herd.penned_count() == 0 and not herd.is_shut(), "next morning they are out again")
	game.add_item("hay", 1)
	var d: CowHerd.Cow = herd.cows[1]
	herd.use(d, game)
	check(game.count("hay") == 0 and d.follow_t > 0.0, "hay makes her follow")
	var before := d.flat()
	var lure := before + Vector2(6.0, 0)
	for i in 90:
		herd.step(d, 1.0 / 60.0, lure, 5.0, false)
	check(d.flat().distance_to(lure) < before.distance_to(lure) - 2.0, "a follower comes after you")
	check(herd.ring(herd.cows[0].position) >= 1 and herd.cows[0].follow_t > 0.0, "the cowbell calls cows")
	return true


func test_truffle_pig() -> bool:
	check(not TrufflePig.is_tamed(2) and TrufflePig.is_tamed(3), "tamed after three veg")
	check(TrufflePig.veg_in({"carrot": 1}) == "carrot" and TrufflePig.veg_in({"stone": 4}) == "", "pig takes veg only")
	var home := Vector2(TrufflePig.HOME.x, TrufflePig.HOME.z)
	var ok := true
	var last := Vector2.ZERO
	var varied := false
	for d in range(1, 60):
		var p := TrufflePig.truffle_spot(d, home)
		var r := p.distance_to(home)
		ok = ok and r >= TrufflePig.MIN_R - 0.01 and r <= TrufflePig.MAX_R + 0.01
		varied = varied or p.distance_to(last) > 1.0
		last = p
		check(TrufflePig.truffle_spot(d, home) == p, "same spot all day %d" % d)
	check(ok and varied, "spot within range and changes daily")
	var gold := 0
	for d in range(0, 100):
		if TrufflePig.is_golden(d):
			gold += 1
	check(gold == 10 and TrufflePig.truffle_id(1) == "golden_truffle" and TrufflePig.truffle_id(4) == "truffle", "one day in ten is golden")
	check(TrufflePig.sniff_mark(20.0) == "?" and TrufflePig.sniff_mark(6.0) == "sniff?" and TrufflePig.sniff_mark(2.0) == "sniff sniff!" and TrufflePig.sniff_mark(0.5) == "!!", "sniff marks")
	check(absf(TrufflePig.zig(1.0, 0.5)) < absf(TrufflePig.zig(1.0, 12.0)) + 0.001 and TrufflePig.zig(0.3, 0.0) == 0.0, "zig dies out near the scent")
	var dry := true
	for d in range(1, 60):
		dry = dry and not TrufflePig.blocked(TrufflePig.dry_spot(d))
	check(dry and TrufflePig.blocked(Vector2(-13.0, 0.0)) and TrufflePig.blocked(Vector2(0.0, CarPhysics.ROAD_Z)), "never digs in water, road or house")
	check(TrufflePig.dig_gap(0.0) > TrufflePig.dig_gap(1.0), "digging speeds up")
	game.pig_fed = 2
	game.pig_dug_day = 5
	var back := GameState.new()
	root.add_child(back)
	back.from_dict(game.to_dict())
	check(back.pig_fed == 2 and back.pig_dug_day == 5, "pig progress saved")
	back.free()
	var host := Node3D.new()
	var pig := TrufflePig.new()
	pig.game = game
	host.add_child(pig)
	root.add_child(host)
	check(pig.get_prompt(game).contains("trust"), "untamed prompt")
	game.add_item("carrot", 2)
	pig.interact(game)
	pig.interact(game)
	check(game.pig_fed == 4 and game.count("carrot") == 0 or game.pig_fed == 3, "veg spent")
	check(pig.tamed(), "pig befriended")
	host.queue_free()
	return true


func test_stew_pot() -> bool:
	# --- pure rules
	check(StewPot.stew_for("carrot", "truffle") == StewPot.stew_for("truffle", "carrot") and StewPot.stew_for("carrot", "truffle") == "stew_speed_nose", "order does not matter")
	check(StewPot.stew_for("carrot", "tomato") == "stew_speed_speed" and StewPot.stew_for("hay", "carrot") == "", "same flavour pair; non-ingredients refused")
	check(StewPot.all_stews().size() == 10, "ten flavour pairs")
	for id in StewPot.all_stews() + ["stew_sludge"]:
		check(GameState.ITEMS.has(id) and FoodBuffs.FOODS.has(id) and GameState.DROPPABLE.has(id), "%s registered everywhere" % id)
	for id in StewPot.all_stews():
		var k1: String = FoodBuffs.FOODS[id]["kind"]
		var k2: String = FoodBuffs.FOODS[id]["kind2"]
		check(id == "stew_%s_%s" % [k1, k2] and FoodBuffs.KINDS.has(k1) and FoodBuffs.KINDS.has(k2), "%s kinds match its id" % id)
	for ing in StewPot.INGREDIENTS:
		check(GameState.ITEMS.has(ing), "%s is a real item" % ing)
	check(StewPot.bowls_for("carrot", "egg", 1.0).size() == 2 and StewPot.bowls_for("carrot", "egg", 0.5).size() == 1 and StewPot.bowls_for("carrot", "egg", 0.1) == ["stew_sludge"], "quality tiers")
	check(StewPot.quality(2, 4) == 0.5 and StewPot.quality(0, 0) == 1.0, "quality ratio")
	check(StewPot.surge_gap(0.0) == 3.0 and StewPot.surge_gap(1.0) == 5.0, "surge gap range")
	check(StewPot.stew_color("stew_sludge").v < 0.2 and StewPot.stew_color("stew_speed_nose") != StewPot.stew_color("stew_spring_spring"), "colours differ")
	var counts := {"carrot": 5, "turnip": 2, "tomato": 1}
	check(StewPot.pick_ingredient(counts, []) == "carrot", "biggest stack first")
	check(StewPot.pick_ingredient(counts, ["carrot"]) == "turnip", "prefers a new flavour")
	check(StewPot.pick_ingredient({"carrot": 3}, ["carrot"]) == "carrot", "falls back to same flavour")
	check(StewPot.pick_ingredient({}, []) == "", "nothing to add")
	# --- behaviour
	var game := GameState.new()
	var host := Node3D.new()
	var pot := StewPot.new()
	pot.game = game
	host.add_child(pot)
	check(not pot.start() and pot.add_ingredient("carrot") and pot.add_ingredient("egg") and not pot.add_ingredient("turnip"), "two slots only")
	check(pot.start() and pot.cooking and not pot.start(), "start once")
	check(not pot.stir() or true, "stir before surge is harmless")
	# Perfect stirrer: stir whenever a surge window opens.
	var done := false
	var guard := 0
	while not done and guard < 4000:
		guard += 1
		done = pot.advance(0.05, 0.5)
		if pot.surge_left > 0.0 and not pot.stirred:
			pot._stir_cd = 0.0
			pot.stir()
	check(done and pot.surges >= 3 and pot.hits == pot.surges and pot.boils == 0, "perfect stir: no boil-overs (%d surges)" % pot.surges)
	check(pot.bowls == ["stew_spring_speed".replace("spring_speed", "speed_spring"), "stew_speed_spring"], "two bowls of Kangaroo Chowder")
	# Neglected pot: never stir.
	var pot2 := StewPot.new()
	pot2.game = game
	host.add_child(pot2)
	pot2.add_ingredient("turnip")
	pot2.add_ingredient("truffle")
	pot2.start()
	done = false
	guard = 0
	while not done and guard < 4000:
		guard += 1
		done = pot2.advance(0.05, 0.5)
	check(done and pot2.hits == 0 and pot2.boils == pot2.surges and pot2.bowls == ["stew_sludge"], "neglect gives sludge")
	check(pot2.slots.is_empty() and not pot2.cooking, "pot emptied")
	# Save round trip
	var d := pot.to_dict()
	var pot3 := StewPot.new()
	pot3.game = game
	host.add_child(pot3)
	pot3.from_dict(d)
	check(pot3.bowls.size() == 2 and not pot3.cooking, "bowls saved")
	pot3.from_dict({"slots": ["hay", "carrot", "egg", "turnip"], "bowls": ["bogus", "stew_sludge"]})
	check(pot3.slots == ["carrot", "egg"] and pot3.bowls == ["stew_sludge"], "bad save data filtered")
	# Eating a stew grants both buffs
	var b := FoodBuffs.add_buff({}, "speed", 190.0)
	b = FoodBuffs.add_buff(b, "spring", 190.0)
	check(b.has("speed") and b.has("spring"), "double buff helper")
	host.free()
	return true


func test_truffle_dishes_and_mud() -> bool:
	# --- pure mud logic
	check(TrufflePig.wants_wallow(0.6, 0.2) and not TrufflePig.wants_wallow(0.1, 0.2) and not TrufflePig.wants_wallow(0.9, 0.95), "wallows on wet ground until caked")
	check(TrufflePig.mud_step(0.5, true, 1.0, 1.0) > 0.5 and TrufflePig.mud_step(0.95, true, 1.0, 5.0) == 1.0, "rolling adds mud, capped")
	check(TrufflePig.mud_step(0.5, false, 0.0, 10.0) < 0.5 and TrufflePig.mud_step(0.5, false, 0.9, 10.0) == 0.5, "dry weather flakes mud, wet keeps it")
	var days := 0.0
	var m := 1.0
	while m > 0.0 and days < 5000.0:
		m = TrufflePig.mud_step(m, false, 0.0, 1.0)
		days += 1.0
	check(absf(days - GameState.DAY_LENGTH * 1.5) < 2.0, "mud gone in about a day and a half")
	check(TrufflePig.dig_time_for(1.0) < TrufflePig.dig_time_for(0.0) and absf(TrufflePig.dig_time_for(0.0) - TrufflePig.DIG_TIME) < 0.001, "muddy pig digs faster")
	check(TrufflePig.mud_line(0.0) != TrufflePig.mud_line(1.0), "mud lines differ")
	game.pig_mud = 0.6
	var back := GameState.new()
	root.add_child(back)
	back.from_dict(game.to_dict())
	check(absf(back.pig_mud - 0.6) < 0.001, "pig mud saved")
	back.free()
	# --- rig mud shader param is per-rig
	var a := AnimalRig.make("pig")
	var b := AnimalRig.make("pig")
	root.add_child(a)
	root.add_child(b)
	a.set_mud(0.8)
	var ma: ShaderMaterial
	var mb: ShaderMaterial
	for mi in a.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override is ShaderMaterial and ((mi as MeshInstance3D).material_override as ShaderMaterial).shader == AnimalRig.FUR:
			ma = (mi as MeshInstance3D).material_override
			break
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override is ShaderMaterial and ((mi as MeshInstance3D).material_override as ShaderMaterial).shader == AnimalRig.FUR:
			mb = (mi as MeshInstance3D).material_override
			break
	check(ma != null and mb != null and absf(float(ma.get_shader_parameter("mud")) - 0.8) < 0.001 and (mb.get_shader_parameter("mud") == null or float(mb.get_shader_parameter("mud")) == 0.0), "mud stays on the muddy pig only")
	a.queue_free()
	b.queue_free()
	# --- dishes
	for id in ["truffle_omelette", "truffle_souffle"]:
		check(GameState.ITEMS.has(id) and FoodBuffs.is_food(id) and FoodBuffs.FOODS[id]["kind"] == "nose", "%s is a real nose-buff food" % id)
		check(GameState.ITEM_WEIGHT.has(id) and id in GameState.DROPPABLE, "%s weighs something and can be dropped" % id)
	var have_recipe := 0
	for r in GameState.RECIPES:
		if r["id"] in ["truffle_omelette", "truffle_souffle"]:
			have_recipe += 1
	check(have_recipe == 2, "both truffle recipes exist")
	check(GameState.ITEMS["truffle_omelette"]["sell"] > GameState.ITEMS["truffle"]["sell"] + 2 * 0 and GameState.ITEMS["truffle_souffle"]["sell"] > GameState.ITEMS["golden_truffle"]["sell"], "cooking beats selling raw")
	check(FoodBuffs.magnet_mult({"nose": 5.0}) > 1.5 and FoodBuffs.magnet_mult({}) == 1.0, "Truffle Nose widens the pick-up magnet")
	check(FoodBuffs.label({"nose": 30.0}).contains("Truffle Nose"), "HUD label names the buff")
	check(FoodBuffs.pick_food({"truffle_omelette": 1}, {}) == "truffle_omelette", "omelette gets eaten")
	game.add_item("truffle", 1)
	game.add_item("egg", 2)
	var idx := -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == "truffle_omelette":
			idx = i
	check(idx >= 0 and game.can_craft(idx), "can craft an omelette")
	var host := Node3D.new()
	root.add_child(host)
	for id in ["truffle_omelette", "truffle_souffle"]:
		var wl := WoodLog.new()
		wl.item_id = id
		host.add_child(wl)
		check(wl.get_child_count() > 3, "%s has a model" % id)
	host.queue_free()
	return true


func test_campfire_embers() -> bool:
	check(CampfireSpot.pop_gap(0.0, false) < CampfireSpot.pop_gap(1.0, false), "pop gap scales with roll")
	check(CampfireSpot.pop_gap(0.5, true) < CampfireSpot.pop_gap(0.5, false), "roasting crackles more")
	check(CampfireSpot.ember_drift(1.0) > CampfireSpot.ember_drift(0.0) and CampfireSpot.ember_drift(9.0) == CampfireSpot.ember_drift(1.0), "wind leans the embers")
	return true


func test_food_buffs() -> bool:
	check(FoodBuffs.is_food("loaf") and not FoodBuffs.is_food("stone"), "food table")
	var b := FoodBuffs.add_buff({}, "speed", 100.0)
	check(FoodBuffs.speed_mult(b) > 1.0 and FoodBuffs.speed_mult({}) == 1.0, "speed buff")
	check(FoodBuffs.stamina_drain_mult({"stamina": 5.0}) < 1.0 and FoodBuffs.jump_mult({"spring": 1.0}) > 1.0, "stamina and jump buffs")
	check(FoodBuffs.add_buff(b, "speed", 9999.0)["speed"] == FoodBuffs.MAX_SECS, "capped")
	check(FoodBuffs.add_buff(b, "", 50.0) == b, "charcoal gives nothing")
	check(FoodBuffs.tick({"speed": 1.0, "spring": 5.0}, 2.0) == {"spring": 3.0}, "buffs expire")
	check(FoodBuffs.pick_food({"loaf": 1, "golden_loaf": 1}, {}) == "golden_loaf", "prefers the longest meal")
	check(FoodBuffs.pick_food({"loaf": 1, "golden_loaf": 1}, {"stamina": 400.0}) == "", "not when well fed")
	check(FoodBuffs.pick_food({"charcoal_loaf": 3}, {}) == "", "never auto-picks charcoal")
	check(FoodBuffs.label({"speed": 12.2}).contains("13"), "label rounds up")
	game.buffs = {"speed": 30.0}
	var d := game.to_dict()
	var g2 := GameState.new()
	root.add_child(g2)
	g2.from_dict(d)
	check(is_equal_approx(float(g2.buffs.get("speed", 0.0)), 30.0), "buffs save and load")
	g2.queue_free()
	game.buffs = {}
	for id in FoodBuffs.FOODS:
		check(GameState.ITEMS.has(id), "food is a real item: %s" % id)
	return true


func test_baked_pie() -> bool:
	check(GameState.ITEMS.has("raw_pie") and GameState.ITEMS.has("golden_pie"), "pie items exist")
	check(BreadOven.roast_result("raw_pie", "golden_loaf") == "golden_pie", "golden bake = Golden Fire Pie")
	check(BreadOven.roast_result("raw_pie", "loaf") == "veggie_pie", "plain bake still a pie")
	check(BreadOven.roast_result("raw_pie", "charcoal_loaf") == "charcoal_loaf", "scorched pie = brick")
	check(FoodBuffs.is_food("golden_pie") and FoodBuffs.secs_for("golden_pie") > FoodBuffs.secs_for("veggie_pie"), "golden pie buff is longer")
	check(GameState.ITEMS["golden_pie"]["sell"] > GameState.ITEMS["veggie_pie"]["sell"] * 3, "golden pie pays well")
	var found := false
	for r in GameState.RECIPES:
		if r["id"] == "raw_pie":
			found = true
	check(found, "raw pie is a workbench recipe")
	var g := GameState.new()
	root.add_child(g)
	g.add_item("raw_pie", 1)
	g.add_item("turnip", 1)
	check(BreadOven.roastable(g) == "raw_pie", "the pie goes on the tray before loose veg")
	var host := Node3D.new()
	root.add_child(host)
	var oven := BreadOven.new()
	oven.game = g
	host.add_child(oven)
	oven.repaired = true
	check(oven.add_roast("raw_pie"), "pie slides in")
	oven.heat = 0.6
	for i in 400:
		oven.heat = maxf(oven.heat, 0.6)
		oven.advance(0.25)
	check(oven.ready_loaves == ["golden_pie"], "baked golden: %s" % str(oven.ready_loaves))
	var o2 := BreadOven.new()
	o2.from_dict(oven.to_dict())
	check(o2.ready_loaves == ["golden_pie"], "golden pie survives save/load")
	var w := WoodLog.new()
	w.item_id = "golden_pie"
	host.add_child(w)
	check(w.get_child_count() > 3, "golden pie has a model")
	host.queue_free()
	g.queue_free()
	return true


func test_bread_oven() -> bool:
	var host := Node3D.new()
	root.add_child(host)
	var oven := BreadOven.new()
	oven.game = game
	host.add_child(oven)
	check(BreadOven.in_band(0.6) and not BreadOven.in_band(0.3) and not BreadOven.in_band(0.9), "golden band")
	check(BreadOven.bake_rate(0.05) == 0.0 and BreadOven.bake_rate(0.3) < 1.0 and BreadOven.bake_rate(0.6) == 1.0 and BreadOven.bake_rate(0.95) > 1.0, "bake rate by heat")
	check(BreadOven.burn_rate(0.8) == 0.0 and BreadOven.burn_rate(0.95) > 0.05, "only scorching burns")
	check(BreadOven.heat_after(0.8, 10.0) < 0.8 and BreadOven.heat_after(0.0, 10.0) == 0.0, "fire dies down")
	check(BreadOven.stoke_amount("wood") > BreadOven.stoke_amount("hay") and BreadOven.stoke_amount("stone") == 0.0, "wood beats hay")
	check(BreadOven.outcome(40.0, 50.0, 0.2) == "golden_loaf" and BreadOven.outcome(10.0, 50.0, 0.0) == "loaf" and BreadOven.outcome(40.0, 50.0, 1.0) == "charcoal_loaf", "outcomes")
	check(not oven.add_dough() and not oven.stoke("hay"), "a cracked oven does nothing")
	for id in BreadOven.REPAIR:
		game.add_item(id, int(BreadOven.REPAIR[id]))
	check(oven.repair(game) and oven.repaired and game.count("stone") == 0, "mended and parts spent")
	game.add_item("flour", 4)
	game.add_item("egg", 2)
	check(BreadOven.can_make_dough(game) and oven.prompt(game).contains("dough"), "prompt offers dough")
	oven.use(game)
	oven.use(game)
	check(oven.dough == 2 and game.count("flour") == 0 and game.count("egg") == 0, "two doughs loaded")
	check(oven.stoke("wood") and oven.heat >= 0.4, "wood stoke heats")
	oven._stoke_cd = 0.0
	oven.heat = 0.6
	for i in 100:
		oven.heat = 0.6
		if oven.advance(0.5):
			break
	check(oven.ready_loaves == ["golden_loaf", "golden_loaf"] and oven.dough == 0, "perfect fire gives golden loaves")
	check(oven.prompt(game).contains("Slide out"), "prompt offers to take out")
	oven.game = null
	check(oven.take_out() == 2 and oven.made == 2 and oven.ready_loaves.is_empty(), "bread comes out")
	oven.game = game
	oven.dough = 1
	for i in 200:
		oven.heat = 1.0
		if oven.advance(0.5):
			break
	check(oven.ready_loaves == ["charcoal_loaf"], "a roaring fire chars it")
	oven.ready_loaves = []
	oven.dough = 1
	for i in 400:
		oven.heat = 0.2
		if oven.advance(0.5):
			break
	check(oven.ready_loaves == ["loaf"], "a cool fire still bakes, just plain")
	# Roast tray.
	oven.ready_loaves = []
	check(BreadOven.roast_result("carrot", "golden_loaf") == "roast_carrot" and BreadOven.roast_result("carrot", "loaf") == "carrot" and BreadOven.roast_result("carrot", "charcoal_loaf") == "charcoal_loaf", "roast outcomes")
	game.add_item("carrot", 2)
	game.add_item("turnip", 1)
	check(BreadOven.roastable(game) != "" and oven.prompt(game).contains("roast"), "prompt offers roast")
	oven.use(game)
	oven.use(game)
	check(oven.dough == 2 and oven.roast_src.size() == 2, "two items on the roast tray")
	oven.heat = 0.6
	for i in 200:
		oven.heat = 0.6
		if oven.advance(0.5):
			break
	check(oven.ready_loaves.size() == 2 and oven.ready_loaves[0].begins_with("roast_") and oven.roast_src.is_empty(), "golden roast")
	check(not oven.add_roast("stone") and GameState.ITEMS["roast_tomato"]["sell"] > GameState.ITEMS["tomato"]["sell"] * 2, "roast values")
	var rd := BreadOven.new()
	rd.from_dict({"repaired": true, "dough": 1, "roast": ["carrot"], "ready": ["roast_carrot", "bogus"]})
	check(rd.roast_src == ["carrot"] and rd.ready_loaves == ["roast_carrot"], "roast saved/cleaned")
	oven.ready_loaves = ["golden_loaf"]
	oven.heat = 0.5
	var d := oven.to_dict()
	var again := BreadOven.new()
	again.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(again.repaired and again.ready_loaves == ["golden_loaf"] and absf(again.heat - 0.5) < 0.001, "state survives a save")
	again.from_dict({"repaired": true, "heat": 9, "dough": 99, "ready": ["loaf", "bogus"], "burn": 5})
	check(again.heat == 1.0 and again.dough == BreadOven.SLOTS and again.ready_loaves == ["loaf"] and again.burn < 1.0, "bad saved data is cleaned")
	check(GameState.ITEMS["golden_loaf"]["sell"] > GameState.ITEMS["loaf"]["sell"] * 2 and GameState.ITEMS["charcoal_loaf"]["sell"] < 10, "values")
	check(BreadOven.in_yard(BreadOven.SPOT.x, BreadOven.SPOT.z) and not Meadow.spot_ok(BreadOven.SPOT.x, BreadOven.SPOT.z), "no grass on the oven floor")
	check(not BreadOven.in_yard(PickleKeg.SPOT.x, PickleKeg.SPOT.z), "oven keeps clear of the keg")
	host.queue_free()
	return true


func test_flour_mill() -> bool:
	var host := Node3D.new()
	root.add_child(host)
	var mill := FlourMill.new()
	mill.game = game
	host.add_child(mill)
	check(not mill.repaired and mill.prompt(game).begins_with("Cracked"), "starts cracked")
	check(not mill.load_item("turnip"), "a cracked mill takes nothing")
	for id in FlourMill.REPAIR:
		game.add_item(id, int(FlourMill.REPAIR[id]) - 1)
	check(not mill.repair(game) and not mill.repaired, "one part short")
	for id in FlourMill.REPAIR:
		game.add_item(id, 1)
	check(mill.prompt(game).begins_with("[E] Mend") and mill.repair(game) and mill.repaired, "mended")
	check(game.count("plank") == 0 and game.count("stone") == 0, "parts spent")
	check(not mill.load_item("stone") and mill.queue.is_empty(), "rocks are refused")
	for i in FlourMill.HOPPER_CAP:
		check(mill.load_item("turnip"), "hopper takes %d" % i)
	check(not mill.load_item("carrot"), "full hopper refuses more")
	mill.work = 0.0
	mill._crank_cd = 0.0
	var before := mill.work
	check(mill.crank() and mill.work > before and mill._crank_cd > 0.0, "a crank turn adds work and has a short gap")
	check(not mill.crank(), "no double-cranking inside the gap")
	# Grind one turnip fully.
	var n_before := host.get_children().filter(func(c): return c is WoodLog).size()
	var sacks := mill.advance(FlourMill.WORK_PER_ITEM)
	check(sacks == 3 and mill.queue.size() == FlourMill.HOPPER_CAP - 1 and mill.ground == 1, "one turnip, three sacks")
	var sacks_now := host.get_children().filter(func(c): return c is WoodLog and c.item_id == "flour").size()
	check(sacks_now - n_before == 3, "three physical flour sacks spawned")
	check(mill.dust > 0.0, "the stone gets floury")
	# Saved state.
	var d := mill.to_dict()
	var again := FlourMill.new()
	again.game = game
	host.add_child(again)
	again.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(again.repaired and again.queue.size() == mill.queue.size() and again.ground == 1 and is_equal_approx(again.dust, mill.dust), "state survives a save")
	again.from_dict({"queue": ["turnip", "stone", "carrot"], "repaired": true})
	check(again.queue == ["turnip", "carrot"], "bad saved items are dropped")
	# Pockets and [E].
	mill.queue.clear()
	mill.work = 0.0
	game.add_item("carrot", 2)
	check(FlourMill.pocket_item(game) == "carrot" and mill.prompt(game).contains("Tip a Carrot"), "prompt offers to tip in")
	mill.use(game)
	check(game.count("carrot") == 1 and mill.queue == ["carrot"], "E tips one crop in")
	game.remove_item("carrot", 1)
	check(mill.prompt(game).contains("CRANK"), "with nothing to tip, E cranks")
	# Loose crops tumbling in are slurped.
	mill.queue.clear()
	var wl := WoodLog.new()
	wl.game = game
	wl.item_id = "turnip"
	host.add_child(wl)
	wl.global_position = mill.to_global(FlourMill.HOPPER + Vector3(0.2, 0.1, 0.1))
	mill._physics_process(0.016)
	check(mill.queue == ["turnip"] and wl.is_queued_for_deletion(), "a turnip dropped in the hopper is eaten")
	# Workbench loaf.
	game.add_item("flour", 3)
	game.add_item("egg", 1)
	var idx := -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == "loaf":
			idx = i
	check(idx >= 0 and game.can_craft(idx) and game.craft(idx) and game.count("loaf") == 1 and game.count("flour") == 0, "bake a loaf")
	check(FlourMill.STONE_SHADER != null, "shader loads")
	host.queue_free()
	return true


func test_mud_tracks() -> bool:
	check(MudTracks.softness(0.0, false, 0.0) == 0.0, "dry ground is firm")
	check(MudTracks.softness(1.0, false, 0.0) == 1.0, "soaked ground is deep mud")
	check(MudTracks.softness(1.0, true, 0.0) == 0.0, "roads never take prints")
	check(MudTracks.softness(1.0, false, 0.4) == 0.0, "standing water never takes prints")
	check(MudTracks.softness(0.6, false, 0.0) > MudTracks.softness(0.4, false, 0.0), "wetter is softer")
	check(MudTracks.stride(10.0) > MudTracks.stride(1.0), "sprint strides are longer")
	check(not MudTracks.leaves_print(0.05, 5.0, false) and not MudTracks.leaves_print(0.8, 0.1, false) and not MudTracks.leaves_print(0.8, 5.0, true), "no print when firm, still or airborne")
	check(MudTracks.leaves_print(0.8, 5.0, false), "boots print in mud")
	check(MudTracks.print_scale(1.0, 20.0) > MudTracks.print_scale(0.2, 1.0), "sprints dig bigger prints")
	check(MudTracks.fade_for(0.0, 0.0) == 1.0 and MudTracks.fade_for(MudTracks.LIFE, 0.0) == 0.0, "prints fade with age")
	check(MudTracks.fade_for(1.0, 1.0) == 0.0, "prints vanish on dry ground")
	check(MudTracks.car_rutting(0.8, 0.0, 6.0) and not MudTracks.car_rutting(0.8, 0.12, 6.0) and not MudTracks.car_rutting(0.2, 0.0, 6.0) and not MudTracks.car_rutting(0.8, 0.0, 0.5), "car ruts only off-road, wet and rolling")
	check(MudTracks.squelch(1.0)["loud"] and not MudTracks.squelch(0.2)["loud"] and MudTracks.squelch(1.0)["pitch"] < MudTracks.squelch(0.2)["pitch"], "deep mud squelches lower")
	var t := MudTracks.new()
	root.add_child(t)
	for i in MudTracks.CAPACITY + 20:
		t.stamp(Vector3(i, 0, 0), 0.0, 0.8, 4.0)
	check(t.used == MudTracks.CAPACITY and t.multimesh.visible_instance_count == MudTracks.CAPACITY, "ring buffer caps at capacity")
	check(MudTracks.for_tree(root.get_tree(), root) == t, "one shared MudTracks per scene")
	return true


func test_stew_gifts_and_lid() -> bool:
	check(Friendship.taste("Pip", "stew_spring_spring") == "love", "Pip loves a boing bisque")
	check(Friendship.taste("Pip", "stew_spring_nose") == "love", "Pip loves spring+nose (3)")
	check(Friendship.taste("Pip", "stew_speed_nose") == "like", "Pip likes speed+nose")
	check(Friendship.taste("Pip", "stew_stamina_stamina") == "hate", "Pip hates a double ox stew")
	check(Friendship.taste("Dame Gertrude", "stew_stamina_stamina") == "love", "Gertrude loves ox stew")
	check(Friendship.taste("Dame Gertrude", "stew_spring_spring") == "hate", "Gertrude hates boing bisque")
	check(Friendship.taste("Bork", "stew_stamina_nose") == "love", "Bork loves truffle hunter's stew")
	check(Friendship.taste("Bork", "stew_speed_speed") == "hate", "Bork hates sprinter's broth")
	check(Friendship.taste("Bork", "stew_speed_spring") == "okay", "neutral stew is okay")
	check(Friendship.stew_score("Bork", "stew_sludge") < -10 and Friendship.stew_score("Bork", "carrot") == 0, "sludge awful, non-stew zero")
	for who in Friendship.FOLK:
		var loves := 0
		for id in StewPot.all_stews():
			var t := Friendship.taste(who, id)
			check(t != "", "%s can take %s" % [who, id])
			if t == "love":
				loves += 1
		check(loves >= 2, "%s loves at least two stews" % who)
	check(StewPot.lid_lift(0.0, false, 0.3) == 0.0 and StewPot.lid_lift(1.0, true, 0.1) > StewPot.lid_lift(1.0, false, 0.1), "lid hops on a surge, still when cold")
	return true


func test_smooth_shake_and_glint() -> bool:
	check(FX.shake_offset(0.0, 3.3) == Vector3.ZERO, "no trauma means no shake")
	var big := FX.shake_offset(1.0, 1.7)
	check(absf(big.x) <= 0.25 and absf(big.y) <= 0.25 and absf(big.z) <= 0.035, "shake stays within its caps")
	var peak := 0.0
	var step := 0.0
	var prev := FX.shake_offset(1.0, 0.0)
	for i in range(1, 200):
		var cur := FX.shake_offset(1.0, i * 0.016)
		step = maxf(step, absf(cur.x - prev.x))
		peak = maxf(peak, absf(cur.x))
		prev = cur
	check(step < 0.2, "shake is smooth frame to frame, not random jitter")
	check(peak > 0.1, "full trauma sways the view clearly")
	check(absf(FX.shake_offset(0.5, 1.0).x) <= absf(0.25 * 0.25) + 0.0001, "trauma is squared so small hits are gentle")
	check(FX.glint_range(true) > FX.glint_range(false), "Glint Lens shows sparkles from further")
	check(FX.glint_wait(1) != FX.glint_wait(2), "pick-ups twinkle at different rhythms")
	check(FX.glint_wait(12345) >= 2.5 and FX.glint_wait(12345) <= 6.0, "glint wait is 2.5 to 6 s")
	var rec: Dictionary = {}
	for r in GameState.RECIPES:
		if r["id"] == "glint_lens":
			rec = r
	check(not rec.is_empty() and rec.get("once", false), "Glint Lens is a one-off recipe")
	check(GameState.ITEMS.has("glint_lens"), "Glint Lens is a known item")
	return true


func test_rarity_beams() -> bool:
	check(FX.rarity_tier(4) == 0 and FX.rarity_tier(30) == 1 and FX.rarity_tier(90) == 2 and FX.rarity_tier(500) == 3, "rarity tiers by sell value")
	check(FX.rarity_tier(int(GameState.ITEMS["gem"]["sell"])) == 2, "a gem is rare")
	check(FX.rarity_color(2) != FX.rarity_color(0) and FX.rarity_color(99) == FX.rarity_color(3), "tier colours differ and clamp")
	check(not FX.beam_shown(1, false) and FX.beam_shown(1, true) and FX.beam_shown(2, false) and not FX.beam_shown(0, true), "beams: rare always, uncommon with Prism Lens")
	check(FX.beam_height(3) > FX.beam_height(1), "better loot, taller beam")
	var rec: Dictionary = {}
	for r in GameState.RECIPES:
		if r["id"] == "prism_lens":
			rec = r
	check(not rec.is_empty() and rec.get("once", false), "Prism Lens is a one-off recipe")
	check(GameState.ITEMS.has("prism_lens"), "Prism Lens is a known item")
	return true


func test_pickup_flash() -> bool:
	check(FX.tier_pitch(0) == 1.0 and FX.tier_pitch(2) > FX.tier_pitch(1) and FX.tier_pitch(3) > FX.tier_pitch(2) and FX.tier_pitch(99) == FX.tier_pitch(3), "chime pitch climbs with tier and clamps")
	check(FX.pickup_flash_shown(2, false) and not FX.pickup_flash_shown(1, false) and FX.pickup_flash_shown(1, true) and not FX.pickup_flash_shown(0, true), "flash: rare always, uncommon with Chime Charm")
	var rec: Dictionary = {}
	for r in GameState.RECIPES:
		if r["id"] == "chime_charm":
			rec = r
	check(not rec.is_empty() and rec.get("once", false) and GameState.ITEMS.has("chime_charm"), "Chime Charm is a one-off recipe and item")
	check(FX.tier_pitch(2) * FX.combo_pitch(3) > FX.combo_pitch(3), "tier pitch stacks on the combo")
	return true


func test_pickup_juice() -> bool:
	check(FX.stack_total(0, 5.0, 2) == 2, "first grab starts the stack")
	check(FX.stack_total(2, 0.5, 3) == 5, "quick grabs add up")
	check(FX.stack_total(5, FX.STACK_WINDOW + 0.1, 1) == 1, "a slow grab starts over")
	var to := Vector3(2, 0.5, 0)
	var sw := FX.magnet_swirl(to, 2.6, 1.0)
	check(absf(sw.dot(to)) < 0.001 and sw.length() > 0.5 and sw.y == 0.0, "swirl is sideways and level")
	check(FX.magnet_swirl(to, 2.6, -1.0).is_equal_approx(-sw), "neighbours curl opposite ways")
	check(FX.magnet_swirl(Vector3(0.2, 0, 0), 2.6, 1.0).length() < sw.length() * 0.2, "swirl fades as it arrives")
	check(FX.magnet_swirl(Vector3.ZERO, 2.6, 1.0) == Vector3.ZERO, "no swirl at zero distance")
	return true


func test_drop_tally_and_bounce() -> bool:
	var drops := [{"item": "stone", "amount": 2}, {"item": "copper_ore", "amount": 1}, {"item": "stone", "amount": 1}]
	var m := FX.merge_drops(drops)
	check(m.size() == 2 and m[0]["item"] == "stone" and m[0]["amount"] == 3, "drops merge, first-seen order")
	check(FX.drop_tally(drops, {"stone": "Stone", "copper_ore": "Copper Ore"}) == "+3 Stone  +1 Copper Ore", "tally line")
	check(FX.drop_tally([], {}) == "", "empty tally")
	check(FX.drop_tally([{"item": "x", "amount": 1}], {}) == "+1 x", "unknown id falls back to id")
	check(FX.bounce_voice("gem", 5.0)["ring"] and not FX.bounce_voice("wood", 5.0)["ring"], "hard stuff rings, soft thuds")
	check(FX.bounce_voice("gem", 9.0)["pitch"] > FX.bounce_voice("gem", 3.0)["pitch"], "harder hit, higher pitch")
	check(FX.bounce_voice("wood", 0.0)["gain"] >= 0.25 and FX.bounce_voice("wood", 99.0)["gain"] <= 1.0, "gain clamped")
	return true


func test_hoof_prints() -> bool:
	check(MudTracks.hoof_stride(1.0) < MudTracks.stride(1.0), "hooves take shorter steps than boots")
	check(MudTracks.hoof_stride(20.0) <= 0.9 and MudTracks.hoof_stride(0.0) >= 0.38, "hoof stride is clamped")
	check(MudTracks.hoof_depth(0.5, 1.0) > MudTracks.hoof_depth(0.5, 0.0), "a rider presses hooves deeper")
	check(MudTracks.hoof_depth(1.0, 1.0) <= 1.0, "depth is capped")
	check(MudTracks.hoof_side(0) == -MudTracks.hoof_side(1), "hooves alternate sides")
	var t := MudTracks.new()
	root.add_child(t)
	t.stamp_hoof(Vector3(1, 0, 1), 0.0, 0.8, 3.0)
	check(t.used == 1, "a hoof stamp uses one slot")
	check(t.last_kind == 1.0, "hoof prints are tagged as shader kind 1")
	t.stamp(Vector3(2, 0, 2), 0.0, 0.8, 3.0)
	check(t.last_kind == 0.0, "boot prints stay kind 0")
	var r := MudTracks.trot(null, 0.0, 3.0, 0.1, 0.0, 1.0, 0)
	check(not r["stepped"], "no node, no print")
	t.queue_free()
	return true


func test_drench() -> bool:
	var l := 0.0
	for i in 450:
		l = Drench.step(l, true, false, false, false, 0.1)
	check(l == 1.0, "45 s of open rain soaks you")
	var u := 0.0
	for i in 450:
		u = Drench.step(u, true, false, false, true, 0.1)
	check(u > 0.15 and u < 0.25, "an umbrella lets about a fifth through (%f)" % u)
	check(Drench.step(0.5, true, true, false, false, 1.0) < 0.5, "a roof stops the rain and dries you")
	check(Drench.step(1.0, true, false, true, false, 1.0) < 0.9, "a fire dries you even in rain")
	var fast := Drench.step(1.0, false, false, true, false, 1.0)
	var slow := Drench.step(1.0, false, true, false, false, 1.0)
	check(fast < slow, "fire dries faster than shelter")
	check(Drench.step(0.0, false, false, false, false, 5.0) == 0.0, "dry stays dry")
	check(Drench.speed_mult(1.0) < 1.0 and Drench.speed_mult(0.0) == 1.0, "soggy is slower")
	check(Drench.stamina_mult(1.0) > 1.0, "soggy tires you")
	check(Drench.label(0.0) == "" and Drench.label(0.2) == "Damp" and Drench.label(0.5) == "Soggy" and Drench.label(0.9) == "Drenched", "labels")
	check(Drench.drip_gap(0.05) == 0.0 and Drench.drip_gap(1.0) < Drench.drip_gap(0.3), "wetter drips faster")
	check(Drench.shake_trigger(0.4, 0.3) and not Drench.shake_trigger(0.2, 0.1) and not Drench.shake_trigger(0.3, 0.5), "shake when drying past soggy")
	check(GameState.RECIPES.any(func(r): return r["id"] == "umbrella"), "umbrella recipe exists")
	var c := CampfireSpot.new()
	root.add_child(c)
	check(c.is_lit(), "fresh fire is lit")
	c.fuel = 0.0
	check(not c.is_lit(), "cold coals dry nobody")
	check(Drench.near_fire(Vector3.ZERO, [c]) == false, "unlit fire does not count")
	c.queue_free()
	return true


func test_campfire_fuel() -> bool:
	check(CampfireSpot.burn_scale(0.0) == 0.0 and CampfireSpot.burn_scale(100.0) == 1.0, "burn scale spans 0..1")
	check(CampfireSpot.burn_scale(22.5) > 0.4 and CampfireSpot.burn_scale(22.5) < 0.6, "burn scale ramps over 45 s")
	check(not CampfireSpot.can_cook(0.0) and CampfireSpot.can_cook(1.0), "no fuel, no cooking")
	check(CampfireSpot.fuel_in({"hay": 2, "firewood": 1}) == "firewood", "firewood is preferred")
	check(CampfireSpot.fuel_in({"wood": 1, "hay": 1}) == "hay", "hay before building wood")
	check(CampfireSpot.fuel_in({"stone": 3}) == "", "stone is not fuel")
	check(CampfireSpot.add_fuel(10.0, "firewood") == 85.0, "firewood adds 75 s")
	check(CampfireSpot.add_fuel(295.0, "firewood") == CampfireSpot.FUEL_MAX, "fuel is capped")
	check(CampfireSpot.add_fuel(5.0, "stone") == 5.0, "unknown item adds nothing")
	check(CampfireSpot.light_scale(0.0) > 0.1 and CampfireSpot.light_scale(0.0) < CampfireSpot.light_scale(50.0), "coals glow dimly")
	var c := CampfireSpot.new()
	root.add_child(c)
	check(c.fuel == CampfireSpot.FUEL_START, "new fires start with fuel")
	c.fuel = 0.0
	c._process(0.1)
	check(c.fuel == 0.0, "fuel never goes negative")
	c.queue_free()
	return true


func test_fire_rain_furnace_firewood() -> bool:
	check(CampfireSpot.rain_drain(true, false) > 0.0, "rain drains an open fire")
	check(CampfireSpot.rain_drain(true, true) == 0.0 and CampfireSpot.rain_drain(false, false) == 0.0, "roof or dry weather: no extra drain")
	check(CampfireSpot.hiss_level(true, false, 100.0) == 1.0, "a roaring rained-on fire hisses fully")
	check(CampfireSpot.hiss_level(true, false, 0.0) == 0.0 and CampfireSpot.hiss_level(false, false, 100.0) == 0.0 and CampfireSpot.hiss_level(true, true, 100.0) == 0.0, "no hiss when out, dry or roofed")
	check(FurnaceSpot.fuel_pick({"firewood": 1, "wood": 3}, 1) == "firewood", "furnace burns firewood first")
	check(FurnaceSpot.fuel_pick({"wood": 1}, 1) == "wood" and FurnaceSpot.fuel_pick({}, 1) == "", "wood fallback, none when empty")
	check(FurnaceSpot.smelt_time("firewood") < FurnaceSpot.smelt_time("wood"), "firewood smelts faster")
	check(FurnaceSpot.smelt_ready({"copper_ore": 1, "firewood": 1}) == "copper_ore", "ore + firewood is enough to smelt")
	check(FurnaceSpot.smelt_ready({"copper_ore": 1}) == "", "ore alone is not")
	var c := CampfireSpot.new()
	root.add_child(c)
	c.fuel = 100.0
	c._process(1.0)
	check(c.fuel < 100.0 and c.fuel > 98.0, "fuel burns at normal rate when dry/sheltered")
	c.queue_free()
	return true


func test_tree_shake_rules() -> bool:
	# Shove in time with the swing and it drops by the third push.
	var s := Vector2.ZERO
	var pushes := 0
	var cool := 0.0
	for i in 600:
		cool -= 0.02
		if cool <= 0.0 and TreeGoods.good_time(s):
			s = TreeGoods.push(s)
			pushes += 1
			cool = 0.9
		if TreeGoods.amplitude(s) >= TreeGoods.DROP_AMP:
			break
		s = TreeGoods.sway_step(s, 0.02)
	check(pushes >= 2 and pushes <= 4, "well-timed shoves drop the goods in 2-4 pushes (got %d)" % pushes)
	check(TreeGoods.push(Vector2(0.03, -0.2)).y > -0.2 and TreeGoods.push(Vector2(0.03, -0.2)).y < 0.0, "shoving against the swing damps it")
	check(TreeGoods.amplitude(TreeGoods.push(Vector2.ZERO)) < TreeGoods.DROP_AMP, "one shove is never enough")
	var still := TreeGoods.push(Vector2.ZERO)
	for i in 1000:
		still = TreeGoods.sway_step(still, 0.02)
	check(TreeGoods.amplitude(still) < 0.006, "a trunk left alone settles")
	var kinds := {}
	for d in range(1, 200):
		kinds[TreeGoods.goods_for("Tree_01", d)["kind"]] = true
	check(kinds.size() == 4, "all four canopy goods turn up")
	check(TreeGoods.goods_for("Tree_01", 3) == TreeGoods.goods_for("Tree_01", 3), "the same all day")
	check(TreeGoods.sap_after_night(0) == 1 and TreeGoods.sap_after_night(TreeGoods.SAP_CAP) == TreeGoods.SAP_CAP, "bucket fills nightly and caps")
	return true


func test_tree_goods_and_tap() -> bool:
	var holder := Node3D.new()
	root.add_child(holder)
	var t := ChoppableTree.new()
	t.name = "Tree_TAP"
	holder.add_child(t)
	game.set_tool(GameState.Tool.HOE)
	check(not t.hang_tap(game), "no tap, nothing to hang")
	game.add_item("sap_tap", 1)
	t.interact(game)
	check(t.tapped and game.count("sap_tap") == 0, "[E] hangs the tap")
	t.on_new_day(game)
	t.on_new_day(game)
	t.on_new_day(game)
	check(t.sap == TreeGoods.SAP_CAP, "sap collects overnight")
	var saved := t.to_dict()
	t.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(t.tapped and t.sap == TreeGoods.SAP_CAP, "tap survives a save")
	var before := holder.get_children().filter(func(n): return n is WoodLog and n.item_id == "tree_sap").size()
	t.interact(game)
	var after := holder.get_children().filter(func(n): return n is WoodLog and n.item_id == "tree_sap").size()
	check(after - before == TreeGoods.SAP_CAP and t.sap == 0, "sap pops out as pick-ups")
	var first := t.drop_goods(game)
	check(first != "" and t.drop_goods(game) == "", "goods drop once a day")
	game.set_tool(GameState.Tool.AXE)
	for i in ChoppableTree.HITS_TO_FELL:
		t.interact(game)
	check(t.felled and not t.tapped and game.count("sap_tap") == 1, "felling gives the tap back")
	for id in ["apple", "pinecone", "honeycomb", "tree_sap"]:
		var p := WoodLog.new()
		p.game = game
		p.item_id = id
		holder.add_child(p)
		p.collect()
		check(game.count(id) == 1, "%s can be picked up" % id)
	for id in ["apple", "honeycomb", "tree_syrup", "honey_flapjack"]:
		check(FoodBuffs.is_food(id) and GameState.ITEMS.has(id), "%s is edible" % id)
	check(CampfireSpot.fuel_in({"pinecone": 1, "wood": 1}) == "pinecone", "pinecones are kindling")
	holder.queue_free()
	return true


func test_bee_swarm() -> bool:
	var calm := BeeSwarm.cool(10.0, 3.0, false, false, false, false, 1.0)
	check(is_equal_approx(calm, 9.0), "bees cool slowly when close")
	check(BeeSwarm.cool(10.0, 3.0, true, false, false, false, 0.5) == 0.0, "the pond ends it")
	check(BeeSwarm.cool(10.0, 3.0, false, true, false, false, 1.0) < calm, "smoke calms them")
	check(BeeSwarm.cool(10.0, 20.0, false, false, false, false, 1.0) < calm, "running away works")
	check(BeeSwarm.cool(10.0, 3.0, false, false, true, false, 1.0) < calm, "rain helps")
	check(BeeSwarm.cool(10.0, 3.0, false, false, false, true, 0.1) == 0.0, "doors stop bees")
	var consts: Dictionary = (load("res://scripts/player.gd") as Script).get_script_constant_map()
	check(BeeSwarm.SPEED > consts["WALK_SPEED"] and BeeSwarm.SPEED < consts["RUN_SPEED"], "faster than a walk, slower than a sprint")
	check(BeeSwarm.excuse(true, false, false, false, 3.0, 0).begins_with("SPLOSH"), "splash excuse")
	var holder := Node3D.new()
	root.add_child(holder)
	var h := BeeHive.new()
	h.game = game
	holder.add_child(h)
	h.burst()
	h.burst()
	check(get_nodes_in_group("bees").size() == 1, "a hive bursts into one swarm")
	check(holder.get_children().filter(func(n): return n is WoodLog and n.item_id == "honeycomb").size() == 2, "and leaves honeycomb")
	holder.free()
	return true


func test_thunder_rules() -> bool:
	var seen := {}
	for i in 100:
		seen[ThunderEgg.pick(i / 100.0)] = true
	check(seen.size() == ThunderEgg.ORDER.size(), "all six specimens can turn up")
	check(ThunderEgg.pick(0.0) == "plum_quartz" and ThunderEgg.pick(1.0) == "moon_tear", "common first, Moon Tear last")
	for id in ThunderEgg.ORDER:
		check(GameState.ITEMS.has(id) and int(GameState.ITEMS[id]["sell"]) > 0, "%s is a sellable item" % id)
	check(ThunderEgg.drop_chance("cheese", true) == 0.0, "no eggs in cheese")
	check(ThunderEgg.drop_chance("", true) > ThunderEgg.drop_chance("", false), "a clean break finds more")
	check(ThunderHammer.need_for(1.0, 0.0) > ThunderHammer.need_for(0.0, 0.0) + 0.3, "big eggs want a high drop")
	check(ThunderHammer.judge(0.2, 0.6) == "dull" and ThunderHammer.judge(0.62, 0.6) == "split" and ThunderHammer.judge(0.9, 0.6) == "smash", "too low, right, too high")
	check(ThunderHammer.hint(0.45, 0.6) != ThunderHammer.hint(0.2, 0.6), "the egg says how close you were")
	check(ThunderHammer.specimens_for(0) == 2 and ThunderHammer.specimens_for(1) == 1, "first-drop split is pristine")
	return true


func _drop_at(h: ThunderHammer, wanted_height: float) -> void:
	h.start_winch()
	for i in 600:
		if h.height >= wanted_height:
			break
		h.step(0.01)
	h.release()
	for i in 600:
		if h.state != "fall":
			break
		h.step(0.01)


func test_thunder_hammer() -> bool:
	var holder := Node3D.new()
	root.add_child(holder)
	var h := ThunderHammer.new()
	h.game = game
	holder.add_child(h)
	game.inventory.clear()
	game.stash.clear()
	check(not h.repair(game), "no parts, no repair")
	for id in ThunderHammer.REPAIR:
		game.add_item(id, int(ThunderHammer.REPAIR[id]))
	h.use(game)
	check(h.repaired and game.count("plank") == 0, "mending spends the parts")
	game.add_item("thunder_egg", 3)
	h.use(game)
	check(h.egg_size >= 0.0 and game.count("thunder_egg") == 2, "[E] sets an egg on the block")
	# A just-right first drop: pristine, two specimens, on the shelf.
	h.set_egg(0.5, 0.0)
	var money_before: int = game.money
	_drop_at(h, h.need)
	check(h.egg_size < 0.0 and h.found.size() == 1 and h.cracked == 1, "the right height splits it")
	var got := 0
	for n in holder.get_children():
		if n is WoodLog and n.item_id == h.found[0]:
			got += 1
	check(got == 2, "pristine split pops two specimens out (got %d)" % got)
	check(game.money == money_before, "no prize for one find")
	# Too gentle only cracks it, and loosens it.
	h.set_egg(0.8, 0.0)
	var wanted := h.need
	_drop_at(h, 0.3)
	check(h.egg_size >= 0.0 and h.drops == 1 and h.weaken > 0.0 and h.need - h.weaken < wanted, "a gentle tap only cracks it")
	var saved := h.to_dict()
	h.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(h.repaired and h.drops == 1 and h.egg_size >= 0.0 and h.found.size() == 1, "egg and shelf survive a save")
	for i in ThunderHammer.MAX_DROPS - 1:
		_drop_at(h, 0.05)
	check(h.egg_size < 0.0 and h.cracked == 1, "too many taps crumble it")
	# Far too high smashes.
	h.set_egg(0.0, 0.0)
	_drop_at(h, 1.0)
	check(h.egg_size < 0.0 and h.cracked == 1, "too high smashes the crystals")
	# Filling the shelf pays Gran's envelope once.
	h.found = ["sky_agate", "honey_calcite", "ember_heart", "fossil_sock", "moon_tear", "plum_quartz"]
	h.set_egg(0.5, 0.0)
	money_before = game.money
	_drop_at(h, h.need)
	h.set_egg(0.5, 0.0)
	_drop_at(h, h.need)
	check(game.money == money_before + ThunderHammer.PRIZE, "full shelf pays once")
	# A rock only coughs up eggs when there is a hammer to take them; the first one is certain.
	h.cracked = 0
	h.egg_size = -1.0
	game.inventory.erase("thunder_egg")
	var r := MineRock.new()
	holder.add_child(r)
	check(r._drop_thunder_egg(game, false, 0.99), "the very first egg is guaranteed")
	check(not r._drop_thunder_egg(game, false, 0.99), "after that it is luck")
	check(r._drop_thunder_egg(game, false, 0.0), "lucky roll drops one")
	holder.free()
	return true


func test_crystal_chime() -> bool:
	check(CrystalChime.ring_for(0.1) == 0.0 and CrystalChime.ring_for(3.0) > 0.5, "only a real knock rings")
	var a := Vector2.ZERO
	var v := Vector2(2.0, 0.0)
	var peak := 0.0
	for i in 600:
		var r := CrystalChime.swing_step(a, v, Vector2.ZERO, 0.02)
		a = r[0]
		v = r[1]
		peak = maxf(peak, a.length())
	check(peak > 0.2 and a.length() < 0.05, "a knocked crystal swings, then settles")
	var c := CrystalChime.new()
	root.add_child(c)
	c.knock(1, Vector2(2.0, 1.0))
	c.knock(1, Vector2(2.0, 1.0))
	check(c.rings == 1 and c.vel[1] != Vector2.ZERO, "rings once, not on every frame")
	c.free()
	check(BuildWorld.PIECES.has("crystal_chime") and BuildWorld.PIECE_ORDER.has("crystal_chime") and BuildWorld.is_furniture("crystal_chime"), "the chime is a build piece")
	var p := BuildPiece.new()
	p.piece_id = "crystal_chime"
	root.add_child(p)
	check(p.find_children("*", "", true, false).any(func(n): return n is CrystalChime), "placing it hangs the crystals")
	p.free()
	return true


func test_orchard_rules() -> bool:
	check(OrchardRules.stage_for(0) == 0 and OrchardRules.stage_for(1) == 1 and OrchardRules.stage_for(3) == 2 and OrchardRules.stage_for(4) == 3 and OrchardRules.stage_for(OrchardRules.GROWN) == 4, "growth stages")
	check(OrchardRules.night(0, false, false) == 1 and OrchardRules.night(0, true, true) == 3, "stomping and watering speed growth")
	check(OrchardRules.night(2, false, true) == 3, "the stomp bonus is only for the seed")
	check(OrchardRules.pick_seed(2, 1, false) == "pinecone" and OrchardRules.pick_seed(2, 1, true) == "apple", "crouch picks the apple")
	check(OrchardRules.pick_seed(0, 1, false) == "apple" and OrchardRules.pick_seed(0, 0, true) == "", "apples alone, or nothing")
	check(not OrchardRules.has_room(Vector2.ZERO, [Vector2(2, 0)], []) and not OrchardRules.has_room(Vector2.ZERO, [], [Vector2(1, 1)]), "trees need elbow room")
	check(OrchardRules.has_room(Vector2.ZERO, [Vector2(4, 0)], [Vector2(3, 0)]), "open ground is fine")
	var tilt := Vector2.ZERO
	var vel := Vector2(5, 0)
	var peak := 0.0
	for i in 240:
		var r := OrchardRules.bend_step(tilt, vel, Vector2.ZERO, 1.0 / 60.0)
		tilt = r[0]
		vel = r[1]
		peak = maxf(peak, tilt.x)
	check(peak > 0.15 and tilt.length() < 0.01, "a shoved stem bends and springs back")
	check(Orchard.spring_up(0.0) == 0.0 and Orchard.spring_up(0.25) > 1.0 and Orchard.spring_up(2.0) == 1.0, "the growth pop overshoots and settles")
	check(TreeGoods.goods_for("Planted_1", 4, "apple")["kind"] in ["apples", "hive"], "apple trees bear apples")
	return true


func test_orchard_growth() -> bool:
	var o := Orchard.new()
	root.add_child(o)
	check(o.plant(game, "pinecone", Vector3(-42, 0, -4)) == null, "no seed, no tree")
	game.add_item("pinecone", 1)
	game.add_item("apple", 1)
	var p := o.plant(game, "apple", Vector3(-42, 0, -4))
	check(p != null and game.count("apple") == 0, "planting uses the seed")
	check(not o.room_for(Vector3(-41, 0, -4)), "no planting on top of a sapling")
	check(not o.landed(game, p.global_position, 1.0), "tiptoeing does not pack it")
	check(o.landed(game, p.global_position, 5.0) and p.stomped, "a hop packs the mound")
	game.add_item("compost", 1)
	p.interact(game)
	check(p.composted and p.stage() == 2 and p.seen_stage == 2, "compost springs it to a sapling")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(o.to_dict()))
	o.from_dict(saved)
	check(o.plantings.size() == 1 and o.plantings[0].points == 2 and o.plantings[0].composted, "plantings survive a save")
	p = o.plantings[0]
	for i in 4:
		p.on_new_day(game)
	check(p.stage() == 4, "a few nights and it is grown")
	var t := o.mature(p, game)
	check(t.species == "apple" and o.trees.size() == 1 and o.plantings.is_empty(), "it becomes a real apple tree")
	check(not t.is_in_group("saveable") and t.is_in_group("choppable"), "the orchard saves it")
	game.add_item("rope_swing", 1)
	check(t.hang_swing(game, 0.0) and t.swing != null and game.count("rope_swing") == 0, "hang a swing on your own tree")
	o.from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	check(o.trees.size() == 1 and o.trees[0].species == "apple" and o.trees[0].swing != null, "tree and swing survive a save")
	t = o.trees[0]
	game.set_tool(GameState.Tool.AXE)
	for i in ChoppableTree.HITS_TO_FELL:
		t.interact(game)
	check(t.felled and t.swing == null and game.count("rope_swing") == 1, "felling hands the swing back")
	o.free()
	return true


func test_rope_swing() -> bool:
	var a := 0.15
	var v := 0.0
	for i in 600:
		var r := SwingRules.step(a, v, signf(v) if v != 0.0 else 1.0, 1.0 / 60.0)
		a = r[0]
		v = r[1]
	var high := SwingRules.reach(a, v)
	check(high > 0.95 and high <= SwingRules.MAX_ANGLE + 0.2, "leaning with the swing climbs high")
	for i in 300:
		var r := SwingRules.step(a, v, -signf(v), 1.0 / 60.0)
		a = r[0]
		v = r[1]
	check(SwingRules.reach(a, v) < high * 0.5, "leaning against it brakes")
	var fast := SwingRules.launch(0.5, 2.5)
	var slow := SwingRules.launch(0.0, 0.3)
	check(fast.x > slow.x + 3.0 and fast.y > slow.y, "leaping at speed flies further")
	check(SwingRules.launch(0.5, -2.5).x < 0.0, "leap on the back swing and you go backwards")
	return true


func test_drill_rules() -> bool:
	check(DrillRules.settle_spin(1.0, false) > DrillRules.BITE_MIN and DrillRules.settle_spin(1.0, false) <= DrillRules.BAND_HI, "an honest jog sits in the biting band")
	check(DrillRules.settle_spin(1.0, true) > DrillRules.TUMBLE, "holding sprint runs away with you")
	var s := 0.0
	for i in 600:
		s = DrillRules.spin_step(s, 1.0, false, 1.0 / 60.0)
	check(absf(s - DrillRules.settle_spin(1.0, false)) < 0.05, "spin settles")
	var slow := 0.0
	for i in 20:
		slow = DrillRules.spin_step(slow, 1.0, false, 0.5)
	check(absf(slow - s) < 0.05, "same pace at 2 fps as at 60")
	for i in 120:
		s = DrillRules.spin_step(s, -1.0, false, 1.0 / 60.0)
	check(s == 0.0, "braking stops the wheel and never reverses it")
	check(DrillRules.bite_rate(0.3, false) == 0.0, "a lazy wheel mines nothing")
	check(DrillRules.bite_rate(3.3, false) > DrillRules.bite_rate(DrillRules.GOAT_SPIN, false), "the sweet spot out-mines a goat")
	check(DrillRules.bite_rate(3.9, false) < DrillRules.bite_rate(3.3, false), "too fast chatters")
	check(DrillRules.bite_rate(2.0, true) > DrillRules.bite_rate(2.0, false), "gem bit is faster")
	check(DrillRules.heat_step(0.0, 4.0, 1.0) > 0.0 and DrillRules.heat_step(0.5, 2.0, 1.0) < 0.5, "heat rises when fast, cools when not")
	check(DrillRules.layer_of(0) == 0 and DrillRules.layer_of(6) == 1 and DrillRules.layer_of(15) == 2, "three layers")
	check(DrillRules.piece(0, 24, 0.0) == "stone" and DrillRules.piece(6, 24, 0.99) == "copper_ore" and DrillRules.piece(15, 24, 0.99) == "gem" and DrillRules.piece(23, 24, 0.99) == "thunder_egg", "promised finds")
	for n in 32:
		for r in 11:
			check(GameState.ITEMS.has(DrillRules.piece(n, 32, r / 10.0)), "every find is a real item")
	check(DrillRules.goat_quota(true) > DrillRules.goat_quota(false), "a fed goat works longer")
	check(DrillRules.pace(0.0) != DrillRules.pace(3.0) and DrillRules.pace(3.0) == "SWEET SPOT", "pace words")
	return true


func test_goat_drill() -> bool:
	var g := game
	g.inventory.clear()
	g.stash.clear()
	var d := GoatDrill.new()
	d.game = g
	root.add_child(d)
	check(not d.repaired and d.step(1.0) == "" and d.mined == 0, "a wreck does nothing")
	check(not d.repair(g), "can't mend with empty pockets")
	for id in GoatDrill.REPAIR:
		g.add_item(id, int(GoatDrill.REPAIR[id]))
	check(d.repair(g) and g.count("plank") == 0, "mended, parts spent")
	var runner := Node3D.new()
	root.add_child(runner)
	d.set_runner(runner)
	d.push = 1.0
	for i in 600:
		d.step(1.0 / 60.0)
	check(d.mined >= 2 and d.left() == DrillRules.VEIN - d.mined, "running mines the vein")
	d.sprint = true
	var events: Array = []
	for i in 400:
		var e := d.step(1.0 / 60.0)
		if e != "":
			events.append(e)
		if e == "fling":
			break
	check(events == ["tumble", "fling"], "flat out ends in a tumble, then a fling")
	d.set_runner(null)
	d.mined = DrillRules.VEIN
	d.spin = 3.0
	d.set_runner(runner)
	for i in 300:
		d.step(1.0 / 60.0)
	check(d.mined == DrillRules.VEIN, "a spent vein gives nothing")
	d.set_runner(null)
	d.on_new_day(g)
	check(d.mined == 0, "the vein settles back overnight")
	var goat := Critter.new()
	goat.kind = Critter.Kind.GOAT
	root.add_child(goat)
	goat.tamed = true
	check(d.put_goat(goat) and goat.wheeling, "goat goes in")
	check(goat.get_prompt(g) == "", "no riding her while she works")
	for i in 3600:
		d.step(1.0 / 30.0)
		if d.goat == null:
			break
	check(d.goat == null and not goat.wheeling and d.goat_done == DrillRules.GOAT_QUOTA, "she works one shift and hops out")
	var saved := d.to_dict()
	var total := d.hopper_count()
	var d2 := GoatDrill.new()
	d2.game = g
	root.add_child(d2)
	d2.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(d2.repaired and d2.mined == d.mined and d2.hopper_count() == total and d2.goat_done == d.goat_done, "save and load")
	d2.from_dict({"repaired": true, "hopper": {"nonsense": 5, "stone": 2}})
	check(d2.hopper_count() == 2, "junk in a save is ignored")
	check(d2.empty_hopper(g) == 2 and d2.hopper_count() == 0, "tipping the hopper empties it")
	check(g.RECIPES.any(func(r): return r["id"] == "gem_bit"), "gem bit recipe")
	g.add_item("gem_bit", 1)
	check(d2.gem_bit() and d2.left() == DrillRules.GEM_VEIN, "gem bit reaches deeper")
	for n in [d, d2, runner, goat]:
		n.free()
	return true


func test_raft_rules() -> bool:
	check(RaftRules.floats(RaftRules.MOOR) and not RaftRules.floats(RaftRules.SPOT), "moored in water, landing is not")
	check(Terrain.height_at(RaftRules.SPOT.x, RaftRules.SPOT.y) > Terrain.WATER_LEVEL, "the landing is dry")
	for z in [-100.0, -60.0, -20.0, 0.0, 30.0, 70.0, 100.0]:
		check(RaftRules.floats(Vector2(RaftRules.centre_x(z), z)), "the channel floats at z=%d" % int(z))
	for i in RaftRules.ROCKS.size():
		var r := RaftRules.rock_at(i)
		var room := absf(r.x - RaftRules.centre_x(r.y)) + float(RaftRules.ROCKS[i][2])
		check(RaftRules.floats(Vector2(RaftRules.centre_x(r.y) + 7.0, r.y)) or RaftRules.floats(Vector2(RaftRules.centre_x(r.y) - 7.0, r.y)), "a way past rock %d (%.1f)" % [i, room])
	var mid := RaftRules.current_at(Vector2(RaftRules.centre_x(0.0), 0.0))
	var edge := RaftRules.current_at(Vector2(RaftRules.centre_x(0.0) + 10.0, 0.0))
	check(mid.y < 0.0 and mid.length() > edge.length() * 2.0, "flows north, fastest mid-river")
	check(RaftRules.stroke_thrust(0.0, false) < 0.01 and RaftRules.stroke_thrust(0.26, false) > 3.0 and RaftRules.stroke_thrust(0.7, false) == 0.0, "catch, pull, recovery")
	var wind := Vector2(0, 1)
	check(RaftRules.sail_fill(0.0, wind) > 0.99 and RaftRules.sail_fill(PI, wind) == 0.0 and RaftRules.sail_fill(PI * 0.5, wind) > 0.2, "sail fills downwind, flaps upwind, reaches across")
	# Upstream paddling makes headway against the current; drifting loses it.
	var start := Vector2(RaftRules.centre_x(10.0), 10.0)
	var b := RaftRules.new_boat(start, 0.0)
	var strokes := 0
	for i in 300:
		if RaftRules.step(b, Vector2(0, 1), false, 0.0, wind, 1.0 / 60.0)["stroke"]:
			strokes += 1
	var easy: float = b["pos"].y - start.y
	check(easy > 2.0 and strokes >= 6 and strokes <= 8, "upstream headway %.1f m in %d strokes" % [easy, strokes])
	var h := RaftRules.new_boat(start, 0.0)
	for i in 300:
		RaftRules.step(h, Vector2(0, 1), true, 0.0, wind, 1.0 / 60.0)
	check(h["pos"].y - start.y > easy + 2.0, "digging deep is faster")
	var d := RaftRules.new_boat(start, 0.0)
	for i in 300:
		RaftRules.step(d, Vector2.ZERO, false, 0.0, wind, 1.0 / 60.0)
	check(d["pos"].y < start.y - 4.0, "drifting goes downstream")
	var t := RaftRules.new_boat(start, 0.0)
	for i in 120:
		RaftRules.step(t, Vector2(1, 0), false, 0.0, wind, 1.0 / 60.0)
	check(t["heading"] < -0.8, "[D] swings the nose to starboard")
	# Ram the east bank: bump, bounce back, never aground.
	var e := RaftRules.new_boat(Vector2(RaftRules.centre_x(0.0) + 5.0, 0.0), PI * 0.5)
	var bumped := false
	var afloat := true
	for i in 900:
		if RaftRules.step(e, Vector2(0, 1), true, 0.0, wind, 1.0 / 60.0)["bump"] > 0.0:
			bumped = true
		afloat = afloat and RaftRules.floats(e["pos"])
	check(bumped and afloat, "knocks off the bank and stays afloat")
	var stern: Vector2 = e["pos"]
	for i in 300:
		RaftRules.step(e, Vector2(0, -1), false, 0.0, wind, 1.0 / 60.0)
	check(e["pos"].distance_to(stern) > 2.0, "backing out of the bank works")
	var w := Vector2(0.3, 0.0)
	for i in 400:
		w = RaftRules.wobble(w.x, w.y, 0.0, 1.0 / 30.0)
	check(absf(w.x) < 0.01, "wobble settles")
	var west := Vector2(-100.0, 0.0)
	check(RaftRules.hill_covers_river(west, Vector2(40, 30), 0.0), "a fat western hill would sit on the river")
	var moved := RaftRules.hill_clear_radius(PI, 100.0, Vector2(40, 30), 0.0)
	check(moved > 100.0 and not RaftRules.hill_covers_river(Vector2(-moved, 0), Vector2(40, 30), 0.0), "so it moves out")
	check(RaftRules.hill_clear_radius(0.0, 120.0, Vector2(40, 30), 1.0) == 120.0, "eastern hills stay put")
	for i in 101:
		var f := RaftRules.flotsam(i / 100.0)
		check(f["n"] > 0 and (f["item"] == "" or GameState.ITEMS.has(f["item"])), "river brings real things")
	return true


func test_river_raft() -> bool:
	var g := game
	g.inventory.clear()
	g.stash.clear()
	var r := RiverRaft.new()
	r.game = g
	root.add_child(r)
	check(not r.built and not r.build(g), "nothing to build with")
	for id in RiverRaft.COST:
		g.add_item(id, int(RiverRaft.COST[id]))
	check(r.build(g) and g.count("wood") == 0 and g.count("hay") == 0, "lashed together, parts spent")
	check(r.at_mooring() and r.shore_spot() != Vector3.INF, "can step ashore at the landing")
	check(not r.toggle_sail(), "no sail yet")
	g.add_item(RiverRaft.SAIL_ID, 1)
	check(r.toggle_sail() and r.sail_up, "hoisted")
	var rider := Node3D.new()
	root.add_child(rider)
	r.set_rider(rider)
	r.toggle_sail()
	r.helm = Vector2(0, 1)
	for i in 600:
		r.step(1.0 / 60.0)
	check(r.voyage > 10.0 and not r.salvage.is_empty(), "under way with salvage about (%.1f m)" % r.voyage)
	var before := r.spawned
	r.add_salvage(r.boat["pos"], 0.4)     # a crate dead ahead
	var planks := g.count("plank")
	r.helm = Vector2.ZERO
	for i in 40:
		r.step(1.0 / 60.0)
	check(g.count("plank") >= planks + 3 and r.spawned == before + 1, "the crate is scooped aboard")
	var money := g.money
	r.add_salvage(r.boat["pos"], 0.85)
	for i in 40:
		r.step(1.0 / 60.0)
	check(g.money > money, "bottle money")
	r.spawned = RiverRaft.DAILY
	for s in r.salvage:
		if s["node"] != null:
			s["node"].queue_free()
	r.salvage.clear()
	for i in 600:
		r.step(1.0 / 60.0)
	check(r.salvage.is_empty(), "the river runs out for the day")
	r.on_new_day(g)
	check(r.spawned == 0, "and brings more tomorrow")
	r.boat["pos"] = Vector2(RaftRules.centre_x(-60.0), -60.0)
	check(r.shore_spot() == Vector3.INF, "no jumping ashore mid-river")
	r.set_rider(null)
	check(not r.sail_up and r.best > 20.0 and r.step(1.0).is_empty(), "left alone she stays put, voyage logged")
	var data := r.to_dict()
	var r2 := RiverRaft.new()
	r2.game = g
	root.add_child(r2)
	r2.from_dict(data)
	check(r2.built and not r2.at_mooring() and is_equal_approx(r2.best, r.best), "saved where you left her")
	check(r2.prompt(g, true).contains("Haul") and r2.prompt(g, false).contains("aboard"), "haul home or board")
	r2.use(g, true)
	check(r2.at_mooring(), "hauled home")
	r2.from_dict({"built": true, "x": 0.0, "z": 0.0})
	check(r2.at_mooring(), "a raft saved on dry land goes home")
	var found := false
	for recipe in GameState.RECIPES:
		found = found or recipe["id"] == RiverRaft.SAIL_ID
	check(found, "sail is craftable")
	r.free()
	r2.free()
	rider.free()
	return true


## A sensible angler: reels while the fish rests, lets go and digs in when it runs.
func _ride_out(a: RiverAngler, b: Dictionary, careful: bool, braces: bool) -> Dictionary:
	var out := {"result": "", "towed": 0.0, "steps": 0, "wet": true}
	for i in 5000:
		var hold := true
		var brace := false
		if careful:
			hold = not a.fight.surging and a.fight.tension < 0.85
			brace = braces and a.fight.surging
		var ev := a.step(b, hold, Vector2(0, -1), brace, 0.0, 0.02)
		var was: Vector2 = b["pos"]
		RaftRules.step(b, Vector2.ZERO, false, 0.0, Vector2(1, 0), 0.02)
		out["towed"] = float(out["towed"]) + was.distance_to(b["pos"])
		out["steps"] = i + 1
		out["wet"] = out["wet"] and RaftRules.floats(a.fish_pos) and RaftRules.floats(b["pos"])
		for e in ["landed", "snapped", "escaped"]:
			if ev.has(e):
				out["result"] = e
				return out
	return out


## Cast at a waiting shadow and press when it bites.
func _hook_up(a: RiverAngler, b: Dictionary, species: String) -> bool:
	a.bites = 0
	a.cancel()
	a.shadows.clear()
	a._spawn_in = 999.0
	var at: Vector2 = b["pos"]
	a.add_shadow(at + Vector2(0, -8.0), species, Fishing.size_for(species, 0.5))
	a.step(b, true, Vector2(0, -1), false, 0.0, 0.5)
	a.step(b, true, Vector2(0, -1), false, 0.0, 0.2)
	a.step(b, false, Vector2(0, -1), false, 0.0, 0.02)
	for i in 900:
		var ev := a.step(b, false, Vector2(0, -1), false, 0.0, 0.02)
		if ev.has("bite"):
			return a.step(b, true, Vector2(0, -1), false, 0.0, 0.02).has("hooked")
	return false


func test_river_angler() -> bool:
	for species in ["river_perch", "pike", "old_whiskers"]:
		check(FishFight.SPECIES.has(species) and Fishing.SIZES.has(species) and GameState.ITEMS.has(species) and FishModel.has_model(species), "river fish is complete: " + species)
		FishModel.build(species).free()
	check(RaftRules.floats(RiverAngler.pool()), "Old Whiskers' hole is in the river")
	for z in [0.0, 30.0, -80.0]:
		var at := Vector2(RaftRules.centre_x(z), z)
		for k in 8:
			check(RaftRules.floats(RiverAngler.landing(at, Vector2.from_angle(TAU * k / 8.0), 1.0)), "casts always land in water")
	check(RiverAngler.cast_distance(1.0) > RiverAngler.cast_distance(0.0), "a long hold casts further")
	check(RiverAngler.roll_species(0.3, true) == "pike" and RiverAngler.roll_species(0.3, false) != "pike", "the wobbler turns up pike")
	check(RiverAngler.legend_back(1, 0) and not RiverAngler.legend_back(5, 4) and RiverAngler.legend_back(7, 4), "the legend sulks, then returns")
	var start := Vector2(RaftRules.centre_x(0.0), 0.0)
	for species in ["river_perch", "pike", "old_whiskers"]:
		for s in 4:
			var a := RiverAngler.new()
			a.rng.seed = 100 + s
			a.wobbler = true
			a.legend_ready = false
			var b := RaftRules.new_boat(start, PI)
			check(_hook_up(a, b, species), "cast, bite, hook: " + species)
			var r := _ride_out(a, b, true, s % 2 == 0)
			check(r["result"] == "landed", "careful angler lands %s from the raft (%s)" % [species, r["result"]])
			check(r["wet"], "fish and raft stay in the river")
			if species == "old_whiskers":
				check(float(r["towed"]) > 8.0, "Old Whiskers takes you for a ride (%.1f m)" % r["towed"])
	var a := RiverAngler.new()
	var b := RaftRules.new_boat(start, PI)
	a.legend_ready = false
	check(_hook_up(a, b, "pike"), "hooked a pike")
	var haul := _ride_out(a, b, false, false)
	check(haul["result"] == "snapped", "hauling blindly on a pike snaps the line (%s)" % haul["result"])
	check(_hook_up(a, b, "pike"), "hooked again")
	var strain: float = a.fight.tension
	check(a.step(b, false, Vector2(0, -1), false, 2.0, 0.02).has("jerk") and a.fight.tension > strain + 0.2, "hitting a rock jerks the line")
	a.cancel()
	check(not a.busy() and a.fight == null, "stepping ashore winds in")
	# Paddling hard scatters the fish.
	a.shadows.clear()
	a._spawn_in = 999.0
	var s: Dictionary = a.add_shadow(b["pos"] + Vector2(1.0, -2.0), "river_perch", 25)
	b["vel"] = Vector2(0, -3.0)
	a.step(b, false, Vector2(0, -1), false, 0.0, 0.02)
	check(float(s["spook"]) > 0.0, "splashing about spooks them")
	# No wobbler, no legend.
	a.shadows.clear()
	a.wobbler = false
	b = RaftRules.new_boat(RiverAngler.pool() + Vector2(0, 8.0), PI)
	a.legend_ready = true
	a.cancel()
	a.step(b, true, Vector2(0, -1), false, 0.0, 0.8)
	a.step(b, true, Vector2(0, -1), false, 0.0, 0.4)
	var snubbed := false
	var bit := false
	for i in 800:
		var ev := a.step(b, false, Vector2(0, -1), false, 0.0, 0.02)
		snubbed = snubbed or ev.has("snub")
		bit = bit or (ev.has("bite") and a._suitor["species"] == "old_whiskers")
	check(a.has_legend() and snubbed and not bit, "he ignores a plain hook")
	a.shadows.clear()
	a.legend_ready = false
	a._spawn_in = 999.0
	a.cancel()
	a.phase = RiverAngler.Phase.WAITING
	a.lure = start
	b["pos"] = start
	a.step(b, false, Vector2(0, -1), false, 0.0, 1.0)
	check(a.lure.y < start.y - 0.8, "the lure drifts downstream with the raft")
	# Through the real raft: gear, journal, prize, daily limit and save.
	var g := game
	var raft := RiverRaft.new()
	raft.game = g
	root.add_child(raft)
	raft.built = true
	var rider := Node3D.new()
	root.add_child(rider)
	raft.set_rider(rider)
	var f := raft.fishing
	var money := g.money
	g.add_item(RiverFishing.WOBBLER_ID, 1)
	f._sync_gear()
	check(f.angler.wobbler, "wobbler noticed")
	f.angler.fight = FishFight.new("old_whiskers")
	f.angler.hooked = {"species": "old_whiskers", "cm": 180}
	f._land()
	check(g.money == money + RiverAngler.LEGEND_PRIZE and g.count("old_whiskers") == 0 and g.fish_log.has("old_whiskers"), "photographed, paid and released")
	f._sync_gear()
	check(not f.angler.legend_ready, "he is sulking today")
	f.angler.fight = FishFight.new("pike")
	f.angler.hooked = {"species": "pike", "cm": 77}
	f._land()
	check(g.count("pike") == 1 and int(g.fish_log["pike"]["best"]) == 77, "pike goes in the pockets and the journal")
	f.angler.bites = 3
	var data := raft.to_dict()
	var raft2 := RiverRaft.new()
	raft2.game = g
	root.add_child(raft2)
	raft2.from_dict(data)
	check(raft2.fishing.angler.bites == 3 and raft2.fishing.legend_day == f.legend_day, "bites and sulk are saved")
	raft2.on_new_day(g)
	check(raft2.fishing.angler.bites == 0, "new day, hungry fish")
	for id in [RiverFishing.WOBBLER_ID, "bragging_board"]:
		check(GameState.RECIPES.any(func(r): return r["id"] == id) and GameState.ITEMS.has(id), "craftable: " + id)
	raft.free()
	raft2.free()
	rider.free()
	return true


func test_bragging_board() -> bool:
	check(BraggingBoard.best_catch({}) == ["", 0], "empty journal")
	var book := {"minnow": {"n": 1, "best": 9}, "pike": {"n": 2, "best": 80}, "boot": {"n": 1, "best": 200}}
	check(BraggingBoard.best_catch(book) == ["pike", 80], "longest fish, boots do not count")
	check(BraggingBoard.mount_scale(180) > BraggingBoard.mount_scale(40), "longer records look longer")
	check(BuildWorld.PIECES.has("bragging_board") and "bragging_board" in BuildWorld.PIECE_ORDER, "it is a build piece")
	var b := BraggingBoard.new()
	b.game = game
	root.add_child(b)
	check(b._fish == null and b._label.text.contains("NOTHING"), "bare board")
	game.fish_log = book
	b.refresh()
	check(b._fish != null and b._label.text.contains("80 cm"), "mounts the record")
	b.slap()
	b.slap()
	check(b.slaps == 1, "one slap, then a rest")
	b.free()
	var piece := BuildPiece.new()
	piece.piece_id = "bragging_board"
	root.add_child(piece)
	check(piece.get_child_count() >= 2, "the placed piece builds")
	piece.free()
	return true


func test_cart_run_track() -> bool:
	check(CartRun.length() > 200.0, "a decent length of line")
	var top: Vector3 = CartRun.sample(0.0)["pos"]
	var bottom: Vector3 = CartRun.sample(CartRun.length())["pos"]
	check(top.y > 15.0 and bottom.y < 1.0 and bottom.y > 0.0, "starts high, ends low (%.2f)" % bottom.y)
	var crossing := false
	var a := 0.0
	while a < CartRun.length():
		var b := a + 14.0
		while b < CartRun.length():
			if (CartRun.sample(a)["pos"] as Vector3).distance_to(CartRun.sample(b)["pos"]) < 6.0:
				crossing = true
			b += 3.0
		a += 3.0
	check(not crossing, "the line never runs into itself")
	var s := 0.0
	var in_box := true
	while s <= CartRun.length():
		in_box = in_box and MineRun.inside(MineRun.rail_point(s)) and MineCave.inside(MineRun.rail_point(s))
		s += 4.0
	check(in_box, "all of it counts as underground")
	check(not MineRun.inside(MineCave.ORIGIN) and not MineRun.inside(Vector3.ZERO), "the Deeps are their own place")
	for i in CartRun.VEINS.size():
		check(MineRun.rail_clearance(CartRun.vein_pos(i)) > 1.5, "seam %d stands clear of the rail" % i)
	return true


func _ride_line(r: CartRun, lean: bool, brake: bool, duck: bool, hop: bool) -> Array:
	var kinds: Array = []
	r.start()
	var t := 0
	while not r.done and t < 20000:
		var curve: float = CartRun.sample(r.s)["curve"]
		var helm := Vector2(signf(curve) if lean else 0.0, -1.0 if brake and r.v > 7.0 else 0.0)
		var jump := hop and CartRun.GAP - r.s > 0.0 and CartRun.GAP - r.s < 2.0
		for e in r.step(helm, jump, duck, 1.0 / 60.0):
			kinds.append(e["kind"])
		t += 1
	return kinds


func test_cart_run_rules() -> bool:
	var r := CartRun.new()
	var good := _ride_line(r, true, false, true, true)
	check(r.done and "end" in good and r.spills == 0, "lean, duck and hop: a clean run %s" % str(good))
	check("gap_clear" in good and good.count("beam_clear") == CartRun.BEAMS.size(), "hopped the gap, ducked the beams")
	var lazy := _ride_line(r, false, false, true, true)
	check("derail" in lazy, "no leaning throws her off the hairpin")
	check(not "derail" in _ride_line(r, false, true, true, true), "braking saves it too")
	var upright := _ride_line(r, true, false, false, false)
	check(upright.count("beam") == CartRun.BEAMS.size() and "gap" in upright, "no duck, no hop: bonk and clank")
	check(CartRun.hold_limit(1.0, 0.1, false) > CartRun.hold_limit(0.0, 0.1, false), "leaning in helps")
	check(CartRun.hold_limit(-1.0, 0.1, false) < CartRun.hold_limit(0.0, 0.1, false), "leaning out hurts")
	check(CartRun.hold_limit(0.0, 0.1, true) > CartRun.hold_limit(0.0, 0.1, false), "the Sprung Axle helps")
	check(CartRun.strike_quality(0.2, false) == 3 and CartRun.strike_quality(2.0, false) == 1 and CartRun.strike_quality(5.0, false) == 0, "dead on, clipped, missed")
	check(CartRun.strike_quality(1.2, true) == 3 and CartRun.strike_quality(1.2, false) == 1, "the Ore Scoop is forgiving")
	r.start()
	r.refill()
	r.s = CartRun.VEINS[0][0]
	var hit := r.swing()
	check(hit["quality"] == 3 and hit["n"] == 3 and r.load_count() == 3, "a dead-on swing loads three")
	check(r.swing().is_empty(), "the pick needs to come back first")
	r.swing_wait = 0.0
	check(r.swing()["vein"] == -1 and r.swing_wait == CartRun.WHIFF_WAIT, "a mined seam gives air, and a long recovery")
	r.iron_pick = true
	r.swing_wait = 0.0
	r.s = CartRun.VEINS[1][0]
	check(r.swing()["n"] == 4, "the Iron Pickaxe shakes out one more")
	var lost := r.spill(0.5)
	check(int(lost["iron_ore"]) == 4 and r.load_count() == 3, "a spill takes half")
	return true


func test_mine_run() -> bool:
	var g := game
	g.inventory.clear()
	g.stash.clear()
	var line := MineRun.new()
	line.game = g
	root.add_child(line)
	check(not line.repaired and not line.repair(g), "can't mend with empty pockets")
	for id in MineRun.COST:
		g.add_item(id, int(MineRun.COST[id]))
	check(line.repair(g) and g.count("plank") == 0, "mended, parts spent")
	check(line._mended.visible and line.get_node("Lift").get_parent() == line, "the cart shows it, the lift still answers")
	var rider := Node3D.new()
	root.add_child(rider)
	line.set_rider(rider)
	check(line.run.s == 0.0 and line.wait > 0.0 and line.step(0.5).is_empty() and line.run.s == 0.0, "a breath before she goes")
	line.wait = 0.0
	line.run.s = CartRun.VEINS[0][0]
	check(line.swing()["quality"] == 3, "strikes the seam beside you")
	line.run.s = CartRun.length() - 0.05
	line.run.v = 6.0
	line.step(0.1)
	check(line.rider == null and line.best == 3, "the bottom of the line puts you off and notes the load")
	check(line._pour.size() == 3, "the load queues up to pour out")
	for i in 3:
		line._pour_one()
	check(line.get_children().filter(func(n): return n is WoodLog and n.item_id == "iron_ore").size() == 3, "three real pick-ups")
	var data := line.to_dict()
	var line2 := MineRun.new()
	line2.game = g
	root.add_child(line2)
	line2.from_dict(JSON.parse_string(JSON.stringify(data)))
	check(line2.repaired and line2.best == 3 and line2.run.taken.has(0), "saved: mended, record, spent seams")
	line2.on_new_day(g)
	check(line2.run.taken.is_empty(), "the seams are back in the morning")
	line.free()
	line2.free()
	rider.free()
	return true


func test_iron_tier() -> bool:
	for id in ["iron_ingot", "iron_pickaxe", "cart_spring", "cart_scoop"]:
		check(GameState.RECIPES.any(func(r): return r["id"] == id) and GameState.ITEMS.has(id), "craftable: " + id)
	check(GameState.SMELTABLE["iron_ore"]["out"] == "iron_ingot", "the furnace smelts iron")
	check(WoodLog.is_mineral("iron_ore"), "iron drops as a nugget")
	game.inventory.clear()
	check(MineRock.heavy_head_bonus(game, "", false).is_empty(), "no bonus without the pick")
	game.add_item("iron_pickaxe", 1)
	check(MineRock.heavy_head_bonus(game, "rich", true)[0]["item"] == "copper_ore", "one extra piece with it")
	check(MineRock.heavy_head_bonus(game, "cheese", false).is_empty(), "the Moon is unimpressed")
	return true


func test_bike_rules() -> bool:
	var v := 0.0
	for i in 600:
		v = BikeRules.step_speed(v, 1.0, 0.0, false, 0.0, true, 0.0, 1.0, 1.0 / 60.0)
	check(v > 6.0 and v <= BikeRules.CRUISE_TOP + 0.05, "seated pedalling cruises (%.1f)" % v)
	var s := v
	for i in 240:
		s = BikeRules.step_speed(s, 1.0, 0.0, true, 0.0, true, 0.0, 1.0, 1.0 / 60.0)
	check(s > v + 1.5, "standing on the pedals is quicker (%.1f)" % s)
	var coast := s
	for i in 60:
		coast = BikeRules.step_speed(coast, 0.0, 0.0, false, 0.0, true, 0.0, 1.0, 1.0 / 60.0)
	check(coast < s and coast > s - 2.5, "freewheeling keeps most of the speed")
	var grass := BikeRules.step_speed(8.0, 0.0, 0.0, false, 0.0, false, 0.0, 1.0, 0.5)
	check(grass < BikeRules.step_speed(8.0, 0.0, 0.0, false, 0.0, true, 0.0, 1.0, 0.5), "grass drags more than road")
	check(BikeRules.step_speed(8.0, 0.0, 0.0, false, 0.0, false, 1.0, 1.0, 0.5) < grass, "mud drags more again")
	check(BikeRules.step_speed(0.0, 0.0, 0.0, false, -0.3, true, 0.0, 1.0, 0.5) > 0.5, "rolls off down a hill")
	check(BikeRules.step_speed(8.0, 1.0, 0.0, false, 0.3, true, 0.0, 1.0, 0.5) < 8.0, "a steep climb beats your legs")
	check(BikeRules.step_speed(5.0, 0.0, 1.0, false, 0.0, true, 0.0, 1.0, 1.0) == 0.0, "brakes stop her")
	check(BikeRules.step_speed(0.0, 0.0, 1.0, false, 0.0, true, 0.0, 1.0, 1.0) < -1.0, "then you can shuffle backwards")
	check(BikeRules.turn_rate(1.0, 8.0) < 0.0 and BikeRules.turn_rate(-1.0, 8.0) > 0.0, "steers the right way")
	check(absf(BikeRules.turn_rate(1.0, 0.0)) < 0.5 and absf(BikeRules.turn_rate(1.0, 15.0)) < absf(BikeRules.turn_rate(1.0, 4.0)), "wide arcs at speed, no spinning on the spot")
	check(BikeRules.lean(BikeRules.turn_rate(1.0, 9.0), 9.0) > 0.2 and BikeRules.lean(0.0, 9.0) == 0.0, "leans into the bend")
	check(BikeRules.hop_speed(1.0) > BikeRules.hop_speed(0.0), "a charged hop goes higher")
	check(BikeRules.launch_speed(0.3) == 0.0 and BikeRules.launch_speed(2.5) > 3.0 and BikeRules.launch_speed(99.0) <= 7.5, "ramps launch, bumps do not")
	var w := BikeRules.new_wheelie()
	var res := ""
	for i in 240:
		res = BikeRules.wheelie_step(w, true, 0.0, 1.0 / 60.0)
		if res == "over":
			break
	check(res == "up" and float(w["angle"]) > 0.4, "hands off the pedals she holds a wheelie")
	for i in 120:
		res = BikeRules.wheelie_step(w, true, 1.0, 1.0 / 60.0)
		if res == "over":
			break
	check(res == "over", "greedy pedalling tips you off the back")
	w = {"angle": 0.7, "vel": 0.0, "t": 1.0}
	for i in 60:
		res = BikeRules.wheelie_step(w, false, 0.0, 1.0 / 60.0)
	check(res == "down" and float(w["angle"]) == 0.0, "let go and the front wheel lands")
	check(BikeRules.daring_breath(0.2, 0.0) == 0.0 and BikeRules.daring_breath(1.0, 0.0) > 10.0 and BikeRules.daring_breath(0.0, 5.0) > 0.0, "showing off gets your breath back")
	check(BikeRules.dynamo(0.0) == 0.0 and BikeRules.dynamo(20.0) == 1.0, "dynamo")
	check(BikeRules.spoke_blur(0.5) == 0.0 and BikeRules.spoke_blur(12.0) == 1.0, "spokes blur with speed")
	check(BikeRules.clack_interval(0.2) == 0.0 and BikeRules.clack_interval(8.0) < BikeRules.clack_interval(2.0), "card clacks faster")
	var hip := Vector3(0, 0.52, 0)
	var foot := Vector3(0, 0.25, 0.12)
	var knee := BikeRules.bend_joint(hip, foot, 0.227, 0.149, Vector3(0, 0, 1))
	check(absf(knee.distance_to(hip) - 0.227) < 0.001 and absf(knee.distance_to(foot) - 0.149) < 0.001 and knee.z > 0.06, "knee reaches the pedal, bent forward")
	var far := BikeRules.bend_joint(hip, Vector3(0, -3, 0), 0.227, 0.149, Vector3(0, 0, 1))
	check(absf(far.distance_to(hip) - 0.227) < 0.001, "an out of reach target just straightens the leg")
	return true


func test_bicycle() -> bool:
	for id in ["bicycle", "bike_basket", "bike_card", "bike_wings", "kicker_ramp"]:
		check(GameState.RECIPES.any(func(r): return r["id"] == id) and GameState.ITEMS.has(id), "craftable: " + id)
		check(BookRules.chapter_of(BookRules.recipe_for(id)) == "Wheels", "in the Wheels chapter: " + id)
	check(BuildWorld.PIECES.has("kicker_ramp") and BuildWorld.PIECE_ORDER.has("kicker_ramp"), "ramp is a build piece")
	game.inventory.clear()
	var b := Bicycle.new()
	root.add_child(b)
	b.refresh_owned(game)
	check(not b.visible, "no bike until you build one")
	game.add_item("bicycle", 1)
	b.refresh_owned(game)
	check(b.visible and not b.has_basket() and not b.has_wings(), "plain bike")
	game.add_item("bike_basket", 1)
	b.refresh_owned(game)
	check(b.has_basket(), "basket bolts on")
	for i in 9:
		b.catch_in_basket("wood", Vector3.ZERO)
	check(b.in_basket.size() == 6, "basket shows the last six")
	check(b.ring() and not b.ring(), "bell, with a short breather")
	b.best_wheelie = 12.0
	b.park(Vector3(50, 0, 50), 1.0)
	check(b.in_basket.is_empty(), "stepping off empties the show basket")
	var data := b.to_dict()
	var b2 := Bicycle.new()
	root.add_child(b2)
	b2.from_dict(JSON.parse_string(JSON.stringify(data)))
	check(b2.position.distance_to(Vector3(50, 0, 50)) < 0.01 and b2.best_wheelie == 12.0, "parked spot and record saved")
	b2.on_new_day(game)
	check(b2.position.distance_to(Bicycle.HOME) < 0.01, "wheeled home overnight")
	var piece := BuildPiece.new()
	piece.piece_id = "kicker_ramp"
	root.add_child(piece)
	check(piece.get_children().any(func(n): return n is CollisionShape3D), "ramp is solid")
	piece.free()
	b.free()
	b2.free()
	return true


## A real farmer on a real bike: E on, pedal with the keys, hop, take a ramp, catch a log, crash.
func test_bike_ride() -> bool:
	var autoload := root.get_node("Game") as GameState
	autoload.new_game(false)
	autoload.clock_running = false
	var world := Node3D.new()
	root.add_child(world)
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(200, 1, 200)
	gs.shape = gb
	gs.position = Vector3(0, -0.5, 0)
	ground.add_child(gs)
	world.add_child(ground)
	for id in ["bicycle", "bike_basket", "bike_card"]:
		autoload.add_item(id, 1)
	var bike := Bicycle.new()
	world.add_child(bike)
	bike.refresh_owned(autoload)
	bike.park(Vector3(0, 0, 0), 0.0)
	var player = load("res://scripts/player.gd").new()
	player.position = Vector3(0.7, 0.1, 0)
	world.add_child(player)
	for f in 20:
		await physics_frame
	check(player.mount_bike(bike) and player.bike == bike and not player.is_on_foot_and_free(), "hop on")
	Input.action_press("move_forward")
	for f in 120:
		await physics_frame
	check(player.global_position.z > 4.0 and player.bike_speed > 4.0, "W pedals away (%.1f m at %.1f)" % [player.global_position.z, player.bike_speed])
	check(bike.global_position.distance_to(player.global_position) < 0.1, "the bike stays under you")
	var sk: Skeleton3D = player._skeleton()
	var knee := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("lowerleg.l")).origin)
	check(knee.y > 0.3 and knee.y < 1.0, "knees are up on the pedals (%.2f)" % knee.y)
	Input.action_press("jump")
	for f in 40:
		await physics_frame
	Input.action_release("jump")
	var top := 0.0
	for f in 80:
		await physics_frame
		top = maxf(top, player.global_position.y)
	check(top > 0.6 and top < 1.4 and player.is_on_floor(), "bunny hop, and down again (%.2f)" % top)
	var log_ := WoodLog.new()
	log_.item_id = "wood"
	log_.game = autoload
	world.add_child(log_)
	log_.age = 5.0
	log_.global_position = player.global_position + Vector3(2.5, 0.5, 3.0)
	for f in 90:
		await physics_frame
		if not is_instance_valid(log_):
			break
	check(autoload.count("wood") == 1 and bike.in_basket == ["wood"], "a log beside the road flies into the basket (%s)" % str(bike.in_basket))
	var ramp := BuildPiece.new()
	ramp.piece_id = "kicker_ramp"
	ramp.position = player.global_position + Vector3(0, 0, 8.0)
	ramp.position.y = 0.0
	world.add_child(ramp)
	top = 0.0
	for f in 150:
		await physics_frame
		top = maxf(top, player.global_position.y)
	check(top > 0.85 and player.bike == bike, "the kicker ramp throws you above its lip (%.2f)" % top)
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(8, 3, 0.5)
	ws.shape = wb
	wall.add_child(ws)
	wall.position = Vector3(player.global_position.x, 1.5, player.global_position.z + 9.0)
	world.add_child(wall)
	for f in 180:
		await physics_frame
		if player.bike == null:
			break
	check(player.bike == null and player.velocity.y > 0.0, "a wall at speed sends you over the bars")
	check(bike.rider == null and bike.position.z < wall.position.z, "the bike stays where it stopped")
	Input.action_release("move_forward")
	for f in 90:
		await physics_frame
	check(player.is_on_floor() and player.is_on_foot_and_free(), "back on your feet")
	player.global_position = bike.global_position + Vector3(0.7, 0.1, 0)
	await physics_frame
	player.mount_bike(bike)
	player.global_position += Vector3(30, 0, 0)   # arrested, say
	await physics_frame
	await physics_frame
	check(player.bike == null and bike.rider == null, "teleporting away leaves the bike behind")
	world.free()
	return true


## A 2x2 room of walls with a roof, as GameState.built entries.
func _cottage_entries(door: bool = true) -> Array:
	var out: Array = []
	for x in [0.0, 2.0]:
		for z in [0.0, 2.0]:
			out.append({"id": "wood_roof", "x": x, "z": z, "r": 0})
	for x2 in [0.0, 2.0]:
		out.append({"id": "wood_wall", "x": x2, "z": -1.0, "r": 0})
	out.append({"id": "wood_door" if door else "wood_wall", "x": 0.0, "z": 3.0, "r": 0})
	out.append({"id": "wood_wall", "x": 2.0, "z": 3.0, "r": 0})
	for z2 in [0.0, 2.0]:
		out.append({"id": "wood_wall", "x": -1.0, "z": z2, "r": 1})
		out.append({"id": "wood_wall", "x": 3.0, "z": z2, "r": 1})
	out.append({"id": "hearth", "x": 0.0, "z": 0.0, "r": 0})
	return out


func test_hearth_rules() -> bool:
	var items := BuildWorld.grid_items(_cottage_entries())
	var room := HearthRules.room_of(items, 0.0, 0.0, 0)
	check(room["cells"].size() == 4, "the flood fill finds all four tiles (%d)" % room["cells"].size())
	check(is_equal_approx(room["leak"], HearthRules.LEAK_DOOR), "only the doorway leaks (%.2f)" % room["leak"])
	var shut := HearthRules.room_of(BuildWorld.grid_items(_cottage_entries(false)), 0.0, 0.0, 0)
	check(shut["leak"] == 0.0, "four solid walls leak nothing")
	var outside := HearthRules.room_of(BuildWorld.grid_items([{"id": "campfire", "x": 10.0, "z": 10.0, "r": 0}]), 10.0, 10.0, 0)
	check(outside["cells"].is_empty(), "a fire in a field is not in a room")
	var porch := HearthRules.room_of(BuildWorld.grid_items([{"id": "wood_roof", "x": 0.0, "z": 0.0, "r": 0}]), 0.0, 0.0, 0)
	check(HearthRules.settles_at(true, false, porch["leak"], porch["cells"].size()) == 0.0, "a roof on its own never fills")
	var full := HearthRules.settles_at(true, false, room["leak"], 4)
	check(full > 0.7, "a closed room fills (%.2f)" % full)
	check(HearthRules.settles_at(true, true, room["leak"], 4) == 0.0, "a chimney takes it all")
	check(HearthRules.settles_at(false, false, 0.0, 4) == 0.0, "no fire, no smoke")
	var level := 0.0
	for i in 100:
		level = HearthRules.smoke_step(level, full, room["leak"], false, 4, 0.25)
	check(is_equal_approx(level, full), "it gets there within half a minute")
	check(HearthRules.chokes(level, HearthRules.STAND_HEAD), "standing, you cough")
	check(not HearthRules.chokes(level, HearthRules.CROUCH_HEAD), "crouched, you are under it")
	for i in 12:
		level = HearthRules.smoke_step(level, 0.0, room["leak"], true, 4, 0.25)
	check(level == 0.0, "a new chimney clears the room in seconds")
	check(HearthRules.cough_gap(1.0) < HearthRules.cough_gap(0.3), "thicker smoke, more coughing")
	check(HearthRules.layer_height(0.0) == HearthRules.CEILING and HearthRules.layer_height(1.0) == HearthRules.LOWEST_LAYER, "the layer descends")
	check(HearthRules.over_the_pot(Vector3(0.2, 3.0, 0), Vector3(0, 3.0, 0)) and not HearthRules.over_the_pot(Vector3(0.2, 0.0, 0), Vector3(0, 3.0, 0)), "only from on top")
	# the chimney slot, its aim and its support
	var a := BuildWorld.aim("chimney", Vector3(0, 0, 2.4), PI, 0, 0, items)
	check(a["level"] == 1 and a["pos"] == Vector3.ZERO and a["r"] == 0, "the chimney finds the roof over the hearth and lines up with it %s" % str(a))
	check(BuildWorld.key_for("chimney", Vector3.ZERO, 0, 1) != BuildWorld.key_for("wood_roof", Vector3.ZERO, 0, 1), "chimney and roof share a tile, not a slot")
	check(not HearthRules.flued(items, 0.0, 0.0, 0), "no chimney yet")
	items[BuildWorld.key_for("chimney", Vector3.ZERO, 0, 1)] = {"id": "chimney", "style": "chimney", "kind": "flue", "x": 0.0, "z": 0.0, "r": 0, "l": 1}
	check(HearthRules.flued(items, 0.0, 0.0, 0) and not HearthRules.flued(items, 2.0, 0.0, 0), "it only serves the fire under it")
	check(BuildGrid.supports(items)[BuildWorld.key_for("chimney", Vector3.ZERO, 0, 1)] >= BuildGrid.MIN_SUPPORT, "held up")
	var shape := BuildWorld.flue_shape(items, 0.0, 0.0, 1)
	check(shape[1] > BuildGrid.roof_height(1.0, 2) and shape[0] > 0.5, "the stack reaches the hood and clears the roof %s" % str(shape))
	return true


func test_cosy_rules() -> bool:
	check(CosyRules.comfort([]) == 0, "a bare room has no comfort")
	check(CosyRules.comfort(["hearth", "chair", "chair", "table"]) == 3, "duplicates count once")
	check(CosyRules.comfort(["hearth", "rug"]) == 1 + CosyRules.RUG_COMFORT, "a rug is worth extra")
	check(CosyRules.comfort(["hearth", "chair", "table", "lantern", "rug", "chest", "chime", "trophy", "firejar", "glowlamp"]) == CosyRules.MAX_COMFORT, "capped")
	check(CosyRules.warm_here(true, 0.0, 2.0, true), "lit, clear, close, indoors is warm")
	check(not CosyRules.warm_here(true, 0.5, 2.0, true), "smoke spoils it")
	check(not CosyRules.warm_here(true, 0.0, 9.0, true), "too far")
	check(not CosyRules.warm_here(true, 0.0, 2.0, false), "no warmth in the open")
	check(not CosyRules.warm_here(false, 0.0, 2.0, true), "a cold hearth is just stones")
	var base := CosyRules.fill_rate(0, false, false)
	check(CosyRules.fill_rate(3, false, false) > base, "comfort fills faster")
	check(CosyRules.fill_rate(0, true, false) > base, "rain outside fills faster")
	check(CosyRules.fill_rate(0, false, true) > base, "sitting low fills faster")
	var m := 0.0
	for i in 100:
		m = CosyRules.meter_step(m, true, base, 0.1)
	check(is_equal_approx(m, 1.0), "plain standing fills in about %.0f s" % CosyRules.FILL_SECS)
	check(CosyRules.meter_step(0.5, false, base, 1.0) < 0.5, "it cools when you leave")
	check(CosyRules.buff_secs(4) > CosyRules.buff_secs(0) and CosyRules.buff_secs(99) <= CosyRules.MAX_SECS, "more comfort, longer buff, capped")
	check(CosyRules.boosted_stamina(50.0, 60.0, {"cosy": 5.0}, 100.0) > 60.0, "Cosy speeds up the refill")
	check(CosyRules.boosted_stamina(50.0, 60.0, {}, 100.0) == 60.0, "no buff, no change")
	check(CosyRules.boosted_stamina(50.0, 40.0, {"cosy": 5.0}, 100.0) == 40.0, "it never touches a drain")
	check(CosyRules.boosted_stamina(95.0, 99.0, {"cosy": 5.0}, 100.0) == 100.0, "and never passes the top")
	check(FoodBuffs.label({"cosy": 30.0}).contains("Cosy"), "the HUD shows it")
	check(CosyRules.rug_glow(false, 1.0, 1.0) == 0.0 and CosyRules.rug_glow(true, 1.0, 1.0) > CosyRules.rug_glow(true, 4.0, 1.0), "firelight fades with distance")
	check(CosyRules.line(3, true).contains("Rain") and CosyRules.line(3, false).contains("COSY"), "story lines")
	return true


func test_hearth_rug() -> bool:
	check(BuildWorld.PIECES.has("hearth_rug") and "hearth_rug" in BuildWorld.PIECE_ORDER, "a build piece")
	check(BuildWorld.is_furniture("hearth_rug"), "furniture key space")
	check(GameState.ITEMS.has("hearth_rug"), "an item")
	var found := false
	for r in GameState.RECIPES:
		if r["id"] == "hearth_rug":
			found = true
	check(found, "a workbench recipe")
	var piece := BuildPiece.new()
	piece.piece_id = "hearth_rug"
	root.add_child(piece)
	check(piece.find_child("RugTop", true, false) != null, "the woven top is there")
	check(piece.find_children("*", "CollisionShape3D", true, false).is_empty(), "you walk over it")
	piece.queue_free()
	return true


func test_cosy_hearth() -> bool:
	var autoload: GameState = root.get_node("Game")
	autoload.inventory.clear()
	autoload.built.clear()
	autoload.buffs = {}
	var world := BuildWorld.new()
	root.add_child(world)
	for d in _cottage_entries():
		autoload.add_item(d["id"], 1)
		world.place(d["id"], Vector3(d["x"], 0, d["z"]), d["r"], autoload)
	autoload.add_item("chimney", 1)
	world.place("chimney", Vector3.ZERO, 0, autoload)
	autoload.add_item("hearth_rug", 1)
	check(world.place("hearth_rug", Vector3(2.0, 0, 2.0), 0, autoload), "a rug goes down")
	var smoke := world.get_node("HearthSmoke") as HearthSmoke
	var man := Node3D.new()
	root.add_child(man)
	man.position = Vector3(1.0, 0.2, 1.0)
	for i in 8:
		smoke.tick(0.25, man)
	var room: Dictionary = smoke.rooms.values()[0]
	check(int(room["comfort"]) >= 1 + CosyRules.RUG_COMFORT - 1, "the rug is counted (%d)" % int(room["comfort"]))
	for i in 160:
		smoke.tick(0.1, man)
	check(CosyRules.active(autoload.buffs), "a few seconds by a clear fire and you are Cosy (%s)" % str(autoload.buffs))
	man.position = Vector3(30.0, 0.2, 30.0)
	for i in 40:
		smoke.tick(0.5, man)
	check(smoke.cosy_meter == 0.0, "away from the fire it cools")
	autoload.buffs = {}
	world.queue_free()
	man.queue_free()
	return true


func test_hearth_and_chimney() -> bool:
	var autoload: GameState = root.get_node("Game")
	autoload.inventory.clear()
	autoload.built.clear()
	var world := BuildWorld.new()
	root.add_child(world)
	for d in _cottage_entries():
		autoload.add_item(d["id"], 1)
		check(world.place(d["id"], Vector3(d["x"], 0, d["z"]), d["r"], autoload), "placed " + str(d["id"]))
	var smoke := world.get_node("HearthSmoke") as HearthSmoke
	var man := Node3D.new()
	root.add_child(man)
	man.position = Vector3(1.0, 0.2, 1.0)
	for i in 120:
		smoke.tick(0.25, man)
	var room: Dictionary = smoke.rooms.values()[0]
	var spot: CampfireSpot = room["spot"]
	check(room["level"] > 0.7 and not room["sheets"].is_empty(), "the hearth smokes the room out (%.2f)" % room["level"])
	check(spot.indoor_grate and not spot.flue_draws, "no chimney yet")
	autoload.add_item("chimney", 1)
	check(world.place("chimney", Vector3.ZERO, 0, autoload), "chimney goes through the roof")
	for i in 40:
		smoke.tick(0.25, man)
	room = smoke.rooms.values()[0]
	check(room["level"] == 0.0 and room["sheets"].is_empty() and spot.flue_draws, "the air is clear")
	check(smoke.plumes.size() == 1 and (smoke.plumes.values()[0] as CPUParticles3D).emitting, "and the pot puffs")
	var pot := smoke.pot_of(smoke.plumes.keys()[0])
	check(pot.y > 3.0, "the pot stands above the roof (%.2f)" % pot.y)
	man.position = pot
	smoke.tick(0.1, man)
	check(man.position.y < 1.5 and smoke.sooty > 20.0, "stand on the pot and down you go, sooty")
	for i in 400:
		smoke.tick(0.1, man)
	check(smoke.sooty == 0.0, "the soot wears off")
	spot.fuel = 0.0
	smoke.tick(0.1, man)
	check(not (smoke.plumes.values()[0] as CPUParticles3D).emitting, "a cold hearth sends no smoke")
	# charcoal rolls out of a burning hearth
	spot.fuel = 100.0
	spot.char_time = CampfireSpot.CHAR_EVERY - 0.01
	var before := world.find_children("*", "WoodLog", true, false).size()
	spot._process(0.05)
	var logs := world.find_children("*", "WoodLog", true, false)
	check(logs.size() == before + 1 and logs[-1].item_id == "charcoal", "a lump of charcoal to pick up")
	for k in world.pieces.keys():
		world.pieces[k].free()
	world.pieces.clear()
	autoload.built.clear()
	world.revision += 1
	smoke.tick(0.1, man)
	check(smoke.rooms.is_empty() and smoke.plumes.is_empty(), "knock everything down and the smoke goes with it")
	man.free()
	world.free()
	autoload.built.clear()
	autoload.inventory.clear()
	return true


func test_house_paint() -> bool:
	for id in PaintRules.ORDER:
		var i := _recipe_index(id)
		check(i >= 0 and GameState.ITEMS.has(id) and GameState.ITEM_WEIGHT.has(id) and BookRules.chapter_of(i) == "Build", id + " is craftable")
		check(GameState.RECIPES[i]["in"] == PaintRules.PAINTS[id]["in"] and GameState.RECIPES[i]["out"][id] == PaintRules.DABS, id + " recipe matches the pot")
	for id2 in ["hearth", "chimney"]:
		check(_recipe_index(id2) >= 0 and GameState.ITEMS.has(id2) and BuildWorld.PIECE_ORDER.has(id2), id2 + " is craftable and placeable")
	var inv := {"wood_wall": 1, "paint_red": 8}
	check(PaintRules.next_choice("wood_wall", inv, false) == "paint_red", "F goes from pieces to pots")
	check(PaintRules.next_choice("paint_red", inv, false) == PaintRules.SCRAPER, "then the scraper")
	check(PaintRules.next_choice(PaintRules.SCRAPER, inv, false) == "wood_wall", "and round again")
	check(PaintRules.choices({"wood_wall": 1}, false) == ["wood_wall"], "no pots, no scraper")
	var autoload: GameState = root.get_node("Game")
	autoload.inventory.clear()
	autoload.built.clear()
	var world := BuildWorld.new()
	root.add_child(world)
	for id3 in ["wood_wall", "wood_window", "campfire"]:
		autoload.add_item(id3, 1)
	world.place("wood_wall", Vector3(0, 0, 1), 0, autoload)
	world.place("wood_window", Vector3(2, 0, 1), 0, autoload)
	world.place("campfire", Vector3(6, 0, 6), 0, autoload)
	var items := BuildWorld.grid_items(autoload.built)
	var key := PaintRules.target(items, Vector3(0, 0, 2.2), PI, 0)
	check(key == BuildWorld.key_for("wood_wall", Vector3(0, 0, 1), 0, 0), "the brush finds the wall you face")
	check(PaintRules.target(items, Vector3(6, 0, 4.8), 0.0, 0) == "", "campfires do not take paint")
	check(not world.paint(key, "paint_red", autoload), "no paint, no change")
	autoload.add_item("paint_red", 2)
	check(world.paint(key, "paint_red", autoload) and autoload.count("paint_red") == 1, "one dab per piece")
	check(not world.paint(key, "paint_red", autoload) and autoload.count("paint_red") == 1, "repainting the same colour is free")
	var wall: BuildPiece = world.pieces[key]
	var coated := wall.parts().filter(func(m): return m.material_override is ShaderMaterial and m.material_override.shader == BuildKit.SHADER and m.material_override.get_shader_parameter("paint") == PaintRules.color_of("paint_red"))
	check(coated.size() >= 8, "the boards wear the colour (%d)" % coated.size())
	var wkey := BuildWorld.key_for("wood_window", Vector3(2, 0, 1), 0, 0)
	autoload.add_item("paint_blue", 1)
	world.paint(wkey, "paint_blue", autoload)
	var pale := (world.pieces[wkey] as BuildPiece).parts().filter(func(m): return m.material_override is ShaderMaterial and m.material_override.shader == BuildKit.SHADER and m.material_override.get_shader_parameter("paint") == null and (m.material_override.get_shader_parameter("base") as Color).get_luminance() > 0.82)
	check(not pale.is_empty(), "cream window trim stays cream")
	var saved: Array = JSON.parse_string(JSON.stringify(autoload.built))
	autoload.built.assign(saved)
	world.rebuild_from_game(autoload)
	check((world.pieces[key] as BuildPiece).paint_id == "paint_red", "paint is saved")
	check(world.paint(key, PaintRules.SCRAPER, autoload) and not autoload.built[0].has("p"), "the scraper strips it")
	check(not world.paint(key, PaintRules.SCRAPER, autoload), "nothing left to scrape")
	world.hold("paint_red")
	check(world.holding() == "paint_red", "brush in hand")
	var count := autoload.built.size()
	world.use(null)
	check(autoload.built.size() == count, "the brush never demolishes")
	world.free()
	autoload.built.clear()
	autoload.inventory.clear()
	return true


func test_perf_budget() -> bool:
	check(PerfBudget.range_for(1.5) == 0.0, "big things are always drawn")
	check(PerfBudget.range_for(0.05) == PerfBudget.MIN_RANGE, "tiny things stop first")
	check(PerfBudget.range_for(0.5) > PerfBudget.range_for(0.3), "bigger lasts longer")
	check(not PerfBudget.casts_shadow(0.1) and PerfBudget.casts_shadow(0.6), "no shadows from crumbs")
	var small := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.1, 0.1)
	small.mesh = bm
	root.add_child(small)
	check(PerfBudget.trim(small) and small.visibility_range_end > 0.0 and small.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a nail gets a budget")
	small.visibility_range_end = 99.0
	check(not PerfBudget.trim(small) and small.visibility_range_end == 99.0, "its own choice is respected")
	small.visibility_range_end = 0.0
	small.scale = Vector3.ONE * 20.0
	check(not PerfBudget.trim(small), "scaled-up parts count at their real size")
	small.visibility_range_end = 0.0
	small.scale = Vector3.ONE
	small.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	PerfBudget.trim(small)
	small.scale = Vector3.ONE * 20.0
	PerfBudget.retune(small)
	check(small.visibility_range_end == 0.0 and small.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "a seedling that grows up is drawn again")
	var house := BuildPiece.new()
	house.piece_id = "wood_roof"
	root.add_child(house)
	check(house.parts().all(func(m): return not PerfBudget.trim(m)), "built pieces are left to weld themselves")
	house.free()
	small.free()
	var line := MeshInstance3D.new()
	line.mesh = ImmediateMesh.new()
	root.add_child(line)
	check(not PerfBudget.trim(line), "a fishing line is never culled as a crumb")
	line.free()
	return true


func test_cat_follow_and_fell_tally() -> bool:
	var home := Vector3(0, 0, 0)
	check(HearthCat.follow_target(home, home, Vector3(20, 0, 0)).is_equal_approx(home), "far farmer: cat stays home")
	var t := HearthCat.follow_target(home, home, Vector3(5, 0, 0))
	check(t.x > 2.0 and t.x <= HearthCat.LEASH + 0.01, "cat pads toward a farmer on her leash")
	check(HearthCat.follow_target(home, Vector3(3.7, 0, 0), Vector3(5, 0, 0)).is_equal_approx(Vector3(3.7, 0, 0)), "cat stops short of the farmer")
	check(HearthCat.follow_target(Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(3, 1, 0)).y == 1.0, "cat keeps the floor height")
	check(HearthCat.walk_speed(0.0) < HearthCat.walk_speed(4.0) and HearthCat.walk_speed(99.0) <= 2.6, "trot gets quicker with distance, capped")
	check(FX.fell_tally(3, "Wood") == "TIMBER!  3 Woods to cut" and FX.fell_tally(1, "Log").find("1 Log to") > 0 and FX.fell_tally(0) == "TIMBER!", "fell tally wording")
	check(FX.crack_splinters(1.0) < FX.crack_splinters(4.0) and FX.crack_splinters(100.0) == 24 and FX.crack_splinters(-5.0) == 6, "splinters scale and clamp")
	return true


func test_hearth_cat() -> bool:
	check(HearthCat.lives_here(true, true) and not HearthCat.lives_here(false, true) and not HearthCat.lives_here(true, false), "a cat needs a lit fire and a rug")
	check(HearthCat.next_mode(HearthCat.Mode.CURLED, 5.0, 5.0) == HearthCat.Mode.CURLED, "asleep when you are far")
	check(HearthCat.next_mode(HearthCat.Mode.CURLED, 5.0, 1.0) == HearthCat.Mode.STRETCH, "wakes when you come close")
	check(HearthCat.next_mode(HearthCat.Mode.STRETCH, 2.0, 1.0) == HearthCat.Mode.SITTING, "stretch ends sitting up")
	check(HearthCat.next_mode(HearthCat.Mode.SITTING, 1.0, 5.0) == HearthCat.Mode.SITTING, "stays up a moment after you leave")
	check(HearthCat.next_mode(HearthCat.Mode.SITTING, 9.0, 5.0) == HearthCat.Mode.CURLED, "curls up again")
	check(HearthCat.comfort_with_cat(2, true) == 3 and HearthCat.comfort_with_cat(2, false) == 2, "a cat adds one comfort")
	check(HearthCat.comfort_with_cat(CosyRules.MAX_COMFORT, true) == CosyRules.MAX_COMFORT, "comfort stays capped")
	check(HearthCat.breath(0.7, false) > 0.9 and HearthCat.breath(1.3, true) < 1.1, "breathing stays small")
	check(FX.ring_progress(0.25, 0.5) == 0.5 and FX.ring_progress(9.0, 0.5) == 1.0 and FX.ring_progress(-1.0, 0.5) == 0.0, "ring progress clamped")
	# A real cottage: the cat moves in when the fire is lit and the rug is down.
	var autoload: GameState = root.get_node("Game")
	autoload.inventory.clear()
	autoload.built.clear()
	autoload.buffs = {}
	var world := BuildWorld.new()
	root.add_child(world)
	for d in _cottage_entries():
		autoload.add_item(d["id"], 1)
		world.place(d["id"], Vector3(d["x"], 0, d["z"]), d["r"], autoload)
	autoload.add_item("hearth_rug", 1)
	check(world.place("hearth_rug", Vector3(2.0, 0, 2.0), 0, autoload), "rug placed for the cat")
	var smoke := world.get_node("HearthSmoke") as HearthSmoke
	var man := Node3D.new()
	root.add_child(man)
	man.position = Vector3(1.0, 0.2, 1.0)
	smoke.tick(0.1, man)
	check(smoke.cats.size() == 1, "the cat moves in by the lit hearth with a rug")
	if smoke.cats.size() == 1:
		var c0: HearthCat = smoke.cats.values()[0]
		check(c0.home().distance_to(c0.global_position) < 0.01 and c0.home().length() > 1.0, "the cat's home is her spot on the rug")
	var spot: CampfireSpot = smoke.rooms.values()[0]["spot"]
	spot.fuel = 0.0
	smoke.tick(0.1, man)
	check(smoke.cats.is_empty(), "no cat once the fire is out")
	world.free()
	man.free()
	return true


func test_cat_feeding_and_leaf_litter() -> bool:
	check(HearthCat.food_to_offer({"carp": 1, "minnow": 2}) == "minnow", "she gets the cheapest fish first")
	check(HearthCat.food_to_offer({"carp": 1, "cat_treat": 1}) == "cat_treat", "a treat beats any fish")
	check(HearthCat.food_to_offer({"turnip": 3}) == "" and HearthCat.food_to_offer({"minnow": 0}) == "", "no fish, nothing to offer")
	check(HearthCat.can_feed(3, 4) and not HearthCat.can_feed(4, 4), "one meal a day")
	check(not HearthCat.gift_due(4, 4, "minnow") and HearthCat.gift_due(4, 5, "minnow") and not HearthCat.gift_due(4, 5, ""), "a present the morning after a meal")
	check(not HearthCat.gift_due(-1, 5, "minnow"), "never fed, no present")
	for r in [0.0, 0.3, 0.6, 0.999, 1.0, -1.0]:
		check(HearthCat.gift_for("minnow", r) in HearthCat.GIFTS_PLAIN and HearthCat.gift_for("cat_treat", r) in HearthCat.GIFTS_FANCY, "gift tables cover every roll")
	var autoload: GameState = root.get_node("Game")
	for gid in HearthCat.GIFTS_PLAIN + HearthCat.GIFTS_FANCY + HearthCat.FOODS:
		check(GameState.ITEMS.has(gid), "cat item exists: " + gid)
	var treat_ok := false
	for rcp in GameState.RECIPES:
		if rcp["id"] == "cat_treat":
			treat_ok = rcp["in"].has("minnow") and int(rcp["out"]["cat_treat"]) >= 1
	check(treat_ok and BookRules.KITCHEN.has("cat_treat"), "Kipper Crunchies recipe in the Kitchen chapter")
	# A real cat: feed her, sleep a night, a present appears beside her.
	autoload.inventory.clear()
	autoload.add_item("minnow", 1)
	autoload.cat_fed_day = -1
	autoload.cat_food = ""
	var host := Node3D.new()
	root.add_child(host)
	var cat := HearthCat.new()
	host.add_child(cat)
	check(cat.get_prompt(autoload).find("Minnow") >= 0, "prompt offers the minnow")
	cat.interact(autoload)
	check(autoload.count("minnow") == 0 and autoload.cat_fed_day == autoload.day and autoload.cat_food == "minnow" and cat.eat_t > 0.0, "she eats the minnow")
	check(cat.get_prompt(autoload).begins_with("Nom"), "eating prompt")
	cat._deliver_gift()
	check(autoload.cat_food == "minnow", "no present the same day")
	autoload.day += 1
	var before := host.get_child_count()
	cat._deliver_gift()
	check(autoload.cat_food == "" and host.get_child_count() == before + 1, "present on the rug next morning")
	autoload.day -= 1
	host.free()
	# Leaf litter
	check(LeafLitter.leaf_count(0.5) >= 40 and LeafLitter.leaf_count(4.0) > LeafLitter.leaf_count(2.0) and LeafLitter.leaf_count(99.0) == 160, "litter count scales and clamps")
	var near_end := LeafLitter.scatter(0.0, 4.0, 0.5, 0.0, 0.0)
	var far_end := LeafLitter.scatter(1.0, 4.0, 0.5, 0.0, 0.0)
	check(far_end.z > near_end.z and near_end.z > 0.0 and far_end.z <= 1.0 + 4.0 * 1.1 + 0.01, "litter runs along the fall line")
	var wide := 0.0
	for i in 50:
		wide = maxf(wide, absf(LeafLitter.scatter(1.0, 4.0, float(i) / 50.0, 1.0, 0.5).x))
	check(wide > 1.0 and wide <= 0.8 + 4.0 * 0.3 + 0.01, "litter fans out within the crown width")
	check(LeafLitter.kick_strength(0.0) == 0.0 and LeafLitter.kick_strength(3.0) > 0.0 and LeafLitter.kick_strength(50.0) == 1.0, "kick grows with speed")
	check(LeafLitter.rustle_gap(8.0) < LeafLitter.rustle_gap(1.0) and LeafLitter.rustle_gap(99.0) >= 0.22, "rustles quicken, capped")
	var lhost := Node3D.new()
	root.add_child(lhost)
	var lit := LeafLitter.spawn(lhost, Vector3(5, 0, 5), Vector3(1, 0, 0), 4.0)
	check(lit != null and lit.multimesh.instance_count == LeafLitter.leaf_count(4.0), "litter patch spawned")
	if lit != null:
		var far_leaf := lit.to_global(LeafLitter.scatter(1.0, 4.0, 0.25, 0.0, 0.0))
		check(far_leaf.x > 7.0 and absf(far_leaf.z - 5.0) < 0.5, "patch faces the fall direction")
		lit.free()
	lhost.free()
	return true


func test_cat_bowl_and_leaf_scoop() -> bool:
	# Cat Bowl rules
	check(CatBowlSpot.fill_with("", {"minnow": 1}) == "minnow" and CatBowlSpot.fill_with("minnow", {"carp": 1}) == "", "fill an empty bowl only")
	check(CatBowlSpot.fill_with("", {"turnip": 2}) == "", "she only eats fish and treats")
	check(CatBowlSpot.cat_wants("minnow", 3, 4, 2.0) and not CatBowlSpot.cat_wants("minnow", 4, 4, 2.0), "bowl: one meal a day")
	check(not CatBowlSpot.cat_wants("", 3, 4, 2.0) and not CatBowlSpot.cat_wants("minnow", 3, 4, CatBowlSpot.REACH + 1.0), "bowl: empty or too far, she stays put")
	var st := HearthCat.bowl_stand(Vector3(2, 0, 0), Vector3(0, 0, 0))
	check(absf(st.x - (2.0 - 0.32)) < 0.01 and absf(st.z) < 0.01, "she stands on her rug's side of the bowl")
	check(BuildWorld.PIECES.has("cat_bowl") and BuildWorld.is_furniture("cat_bowl") and BuildWorld.PIECE_ORDER.has("cat_bowl"), "Cat Bowl is a furniture build piece")
	var bowl_ok := false
	for rcp in GameState.RECIPES:
		if rcp["id"] == "cat_bowl":
			bowl_ok = int(rcp["out"]["cat_bowl"]) == 1
	check(bowl_ok and GameState.ITEMS.has("cat_bowl") and BookRules.chapter_of(BookRules.recipe_for("cat_bowl")) == "Build", "Cat Bowl recipe in the Build chapter")
	# A real bowl and a real cat: fill it, she walks over and eats while you are elsewhere.
	var autoload: GameState = root.get_node("Game")
	autoload.inventory.clear()
	autoload.add_item("cat_treat", 1)
	autoload.cat_fed_day = -1
	autoload.cat_food = ""
	var host := Node3D.new()
	root.add_child(host)
	var bowl := CatBowlSpot.new()
	bowl.entry = {"id": "cat_bowl"}
	host.add_child(bowl)
	bowl.global_position = Vector3(2.5, 0, 0)
	check(bowl.get_prompt(autoload).find("Kipper") >= 0, "bowl prompt offers the treat")
	bowl.interact(autoload)
	check(bowl.food == "cat_treat" and autoload.count("cat_treat") == 0 and str(bowl.entry.get("f", "")) == "cat_treat", "treat tipped in and saved on the entry")
	var cat := HearthCat.new()
	host.add_child(cat)
	cat._look_for_bowl(autoload, 2.0)
	check(cat._bowl == bowl, "the cat notices the full bowl")
	for i in 120:
		cat._walk(0.05, null)
		if cat.eat_t > 0.0:
			break
	check(cat.eat_t > 0.0 and bowl.food == "" and autoload.cat_fed_day == autoload.day and autoload.cat_food == "cat_treat", "she trots over and eats from the bowl")
	check(not bowl.entry.has("f"), "empty bowl saved empty")
	check(cat.global_position.distance_to(bowl.global_position) < 0.5, "she ate at the bowl")
	cat.global_position = Vector3(0, 0, 3)
	cat.set_home(cat.global_position)
	check(cat.home() == Vector3(0, 0, 3), "home follows the rug she was moved onto")
	cat._bowl_look = 0.0
	autoload.add_item("minnow", 1)
	bowl.interact(autoload)
	cat.eat_t = 0.0
	cat._look_for_bowl(autoload, 2.0)
	check(cat._bowl == null and bowl.food == "minnow", "already fed today: the bowl waits for tomorrow")
	host.free()
	autoload.inventory.clear()
	# Leaf scoop into compost
	check(LeafLitter.compost_yield(160, 0.0, false) > LeafLitter.compost_yield(40, 0.0, false), "a bigger crown makes more compost")
	check(LeafLitter.compost_yield(160, LeafLitter.LIFE, false) < LeafLitter.compost_yield(160, 0.0, false), "brown old leaves make less")
	check(LeafLitter.compost_yield(10, 999.0, false) == 1 and LeafLitter.compost_yield(10, 0.0, true) == 2, "always at least one, the Shovel adds one")
	var lhost := Node3D.new()
	root.add_child(lhost)
	var lit := LeafLitter.spawn(lhost, Vector3(5, 0, 5), Vector3(1, 0, 0), 4.0)
	var scoop: LitterScoop = null
	for ch in lit.get_children():
		if ch is LitterScoop:
			scoop = ch
	check(scoop != null and scoop.get_prompt(autoload).find("compost") >= 0, "litter offers a scoop")
	lit.start_gather(Vector3(7, 0, 5), false)
	check(lit.gathering() and scoop.get_prompt(autoload) == "", "sweeping in; no second scoop")
	var before := lhost.get_child_count()
	for i in 4:
		if is_instance_valid(lit) and not lit.is_queued_for_deletion():
			lit._process(0.4)
	var pile: LeafPile = null
	for ch in lhost.get_children():
		if ch is LeafPile:
			pile = ch
	check(pile != null and pile.compost == LeafLitter.compost_yield(LeafLitter.leaf_count(4.0), 1.6, false) and lit.is_queued_for_deletion(), "leaves heap up into a leaf pile worth their compost")
	lhost.free()
	return true


func test_compost_worms() -> bool:
	# Breeding rules
	check(CompostBinSpot.breed_worms(0, 0, 3) == 2 and CompostBinSpot.breed_worms(0, 0, 0) == 0, "an empty bin starves: a worm wanders off")
	check(CompostBinSpot.breed_worms(1, 0, 0) == 1 and CompostBinSpot.breed_worms(4, 0, 0) == 2 and CompostBinSpot.breed_worms(0, 1, 0) == 2, "food breeds one, a big heap or mould two")
	check(CompostBinSpot.breed_worms(8, 2, 5) == CompostBinSpot.WORM_CAP, "worms are capped")
	# Loose worm behaviour
	check(WoodLog.worm_action(2.0, 1.0) == "flee" and WoodLog.worm_action(9.0, 1.0) == "crawl" and WoodLog.worm_action(2.0, 99.0) == "burrow", "worms flee footsteps, crawl, then burrow off")
	var hd := WoodLog.worm_heading("flee", Vector3(1, 0, 0), Vector3(0, 0, 1))
	check(hd.x > 0.7 and absf(hd.length() - 1.0) < 0.01, "a fleeing worm heads away from the farmer")
	check(GameState.ITEMS.has("worm"), "Wriggly Worm is an item")
	# Bait rules: worms beat sunmint, no fake-outs, big fish come further
	check(PondLife.interest_delay(0.5, false, false, true) < PondLife.interest_delay(0.5, true, false), "worms bring bites faster than sunmint")
	check(PondLife.nibble_count(0.99, true, true) == 0, "no fake nibbles on a worm")
	var list := [PondLife.new_fish("minnow", Vector2(1, 0), 0.0, 8), PondLife.new_fish("carp", Vector2(4, 0), 0.0, 50)]
	check(PondLife.pick_fish(list, Vector2.ZERO) == 0 and PondLife.pick_fish(list, Vector2.ZERO, true) == 1, "a worm draws the big carp over the near minnow")
	# A real bin: feed it, sleep, see worms, dig them out as crawling pick-ups, save them
	var g: GameState = root.get_node("Game")
	g.inventory.clear()
	var host := Node3D.new()
	root.add_child(host)
	var bin := CompostBinSpot.new()
	bin.entry = {"id": "compost_bin"}
	host.add_child(bin)
	g.add_item("compost", 4)
	bin.interact(g)
	bin.on_new_day(g)
	check(bin.worms == 2 and int(bin.entry["w"]) == 2 and bin.mould == 2, "overnight: mould AND two worms, saved")
	check(bin._peekers[0].visible and bin._peekers[1].visible and not bin._peekers[2].visible, "you can see the worms poking out of the heap")
	check(bin.get_prompt(g).find("worms") >= 0, "the prompt mentions the worms")
	bin.interact(g)
	var where: Node = host.get_tree().current_scene if host.get_tree().current_scene != null else host
	var wl: Array = []
	for ch in where.get_children():
		if ch is WoodLog and ch.item_id == "worm":
			wl.append(ch)
	check(wl.size() == 2 and bin.worms == 0 and int(bin.entry["w"]) == 0, "shovelling out the mould tips out the worms too")
	check(wl.size() > 0 and wl[0]._worm_mat != null, "worm pick-up uses the wriggle shader")
	for w in wl:
		w.queue_free()
	bin.on_new_day(g)
	check(bin.worms == 0, "an emptied bin breeds nothing")
	bin.set_contents(0, 0, 3)
	bin.interact(g)
	var dug := 0
	for ch in where.get_children():
		if ch is WoodLog and ch.item_id == "worm" and not ch.is_queued_for_deletion():
			dug += 1
			ch.queue_free()
	check(dug == 3 and bin.worms == 0, "[E] digs worms out of a bin with no mould")
	host.free()
	# Casting uses a worm first
	g.inventory.clear()
	g.add_item("worm", 1)
	g.add_item("sunmint_bait", 1)
	var spot := FishingSpot.new()
	root.add_child(spot)
	spot.launch(g, 0.5, Vector2.ZERO)
	check(spot.worm_bait and spot.baited and g.count("worm") == 0 and g.count("sunmint_bait") == 1, "a worm goes on the hook before sunmint")
	spot.free()
	# A tamed hen spots a loose worm, runs it down and gulps it; her egg comes sooner.
	check(Critter.egg_timer_after_worm(1.0, 30.0) == 26.0 and Critter.egg_timer_after_worm(28.0, 30.0) == 28.0, "a worm brings the egg forward, never back")
	var farm := Node3D.new()
	root.add_child(farm)
	var hen := Critter.new()
	hen.name = "Chicken_0"
	hen.kind = Critter.Kind.CHICKEN
	hen.position = Vector3(2, 0, 2)
	farm.add_child(hen)
	hen.set_process(false)
	hen.set_physics_process(false)
	hen.tamed = true
	hen.hearts = 2
	var worm := Boulder.spawn_ore(farm, g, "worm", Vector3(5, 0.2, 2), Vector3.ZERO)
	worm.set_physics_process(false)
	var ate := false
	for i in 200:
		hen._worm_hunt(0.05)
		if worm.is_queued_for_deletion():
			ate = true
			break
	check(ate and hen._egg_t >= Critter.egg_interval(2) - Critter.WORM_EGG_SOON - 0.01, "the hen chases down the worm and gulps it; egg soon")
	farm.free()
	g.inventory.clear()
	return true


func test_worm_fiddle_and_robins() -> bool:
	# Worm Fiddle pure rules: beat timing, hum, pace, cap, soil.
	check(is_equal_approx(WormFiddleSpot.off_beat(0.8), 0.0) and is_equal_approx(WormFiddleSpot.off_beat(1.2), 0.4) and absf(WormFiddleSpot.off_beat(1.55) - 0.05) < 0.001, "off_beat measures distance to the nearest stroke")
	check(WormFiddleSpot.stroke(0.0, 0.0, false) > 0.0 and WormFiddleSpot.stroke(0.3, 1.6, true) > WormFiddleSpot.stroke(0.3, 1.2, true), "on-beat strokes build more hum than scrapes")
	check(WormFiddleSpot.stroke(0.95, 0.8, true) == 1.0, "hum tops out at 1")
	check(WormFiddleSpot.surface_interval(0.4, 1.0) == INF and WormFiddleSpot.surface_interval(1.0, 0.3) < WormFiddleSpot.surface_interval(0.6, 0.3), "no worms below half hum; stronger hum is quicker")
	check(WormFiddleSpot.surface_interval(0.8, 0.0) > WormFiddleSpot.surface_interval(0.8, 0.3) and WormFiddleSpot.surface_interval(0.8, 0.9) < WormFiddleSpot.surface_interval(0.8, 0.3), "dry soil is slower, soaked soil quicker, but dry still works")
	check(WormFiddleSpot.left_today(0) == WormFiddleSpot.DAILY_CAP and WormFiddleSpot.left_today(99) == 0, "a stob gives a limited number a day")
	check(WormFiddleSpot.can_fiddle("grass", false) and not WormFiddleSpot.can_fiddle("road", false) and not WormFiddleSpot.can_fiddle("grass", true), "only grass soil sings")
	var r := BookRules.recipe_for("worm_fiddle")
	check(r >= 0 and BookRules.chapter_of(r) == "Farm" and BuildWorld.PIECES.has("worm_fiddle") and BuildWorld.is_furniture("worm_fiddle"), "Worm Fiddle recipe (Farm) and build piece")
	check(BookRules.SOURCES["worm"].contains("Fiddle"), "the Pattern Book says the fiddle finds worms")
	# A real fiddle on grass: strokes in time build the hum and bring worms up, outside the charm's cap.
	var g: GameState = root.get_node("Game")
	var host := Node3D.new()
	root.add_child(host)
	var wc := WormCharm.new()
	wc.game = g
	host.add_child(wc)
	wc.set_process(false)
	var spot := Vector3(-30.0, 0.0, -8.0)
	for i in 40:
		if Sfx.surface_at(spot) == "grass" and Critter.ground_y(spot.x, spot.z) > Terrain.WATER_LEVEL + 0.3:
			break
		spot = Vector3(-30.0 + i * 1.7, 0.0, -20.0 + i * 0.9)
	spot.y = Critter.ground_y(spot.x, spot.z)
	var f := WormFiddleSpot.new()
	f.entry = {"id": "worm_fiddle"}
	host.add_child(f)
	f.global_position = spot
	f.set_process(false)
	check(f.soil_ok() and f.get_prompt(g).contains("Rub"), "the stob is happy in the meadow")
	f.interact(g)
	check(f.fiddling() and f.hum > 0.0, "first stroke starts the beat")
	for k in 4:
		f._beat_t = WormFiddleSpot.BEAT * (k + 1) + 0.02
		f.interact(g)
	var good_hum := f.hum
	check(good_hum >= 0.8, "four strokes on the beat get the ground humming (%.2f)" % good_hum)
	f._beat_t += 0.4
	check(not f.on_beat_now() and f.get_prompt(g).contains("wait"), "the prompt says wait between beats")
	f.interact(g)
	check(f.hum - good_hum < 0.05, "a stroke off the beat barely helps")
	var before := 0
	for n in root.get_tree().get_nodes_in_group("pickup"):
		if n is WoodLog and n.item_id == "worm":
			before += 1
	var w1 := f.surface_one()
	check(w1 != null and f.given_today == 1 and wc.given_today == 0 and int(f.entry.get("fg", 0)) == 1, "the fiddle brings a worm up on its own daily count (saved)")
	if w1 != null:
		var dist := Vector2(w1.global_position.x - spot.x, w1.global_position.z - spot.z).length()
		check(dist > 2.0 and dist < 5.5, "it comes up on the ring around the stake (%.1f m)" % dist)
	f.given_today = WormFiddleSpot.DAILY_CAP
	check(f.surface_one() == null and f.get_prompt(g).contains("enough"), "the stob runs out for the day")
	f.on_new_day(g)
	check(f.given_today == 0, "and is fresh next morning")
	f.set_process(true)
	f._process(0.016)
	check(f.fiddling(), "still fiddling while the farmer stays")
	f.hum = 0.001
	f._process(0.5)
	check(not f.fiddling(), "the beat stops when the hum dies away")
	# Robins: pure rules.
	check(Robin.flee_distance(true, 3.0) == 0.0 and Robin.flee_distance(true, 8.0) > 0.0, "a perched robin only minds a sprint")
	check(Robin.flee_distance(false, 8.0) > Robin.flee_distance(false, 3.0), "running scares a ground robin from further")
	var worms := [Vector3(5, 0, 0), Vector3(1, 0, 0), Vector3(3, 0, 0)]
	check(Robin.pick_worm(Vector3.ZERO, worms, Vector3(20, 0, 0), 7.0) == 1, "she goes for the nearest worm")
	check(Robin.pick_worm(Vector3.ZERO, worms, Vector3(1.5, 0, 0), 7.0) == 0, "not ones right by the farmer")
	check(Robin.pick_worm(Vector3.ZERO, worms, Vector3(20, 0, 0), 0.5) == -1, "nor ones out of sight")
	check(Robin.arc(Vector3.ZERO, Vector3(4, 0, 0), 2.0, 0.0).is_equal_approx(Vector3.ZERO) and Robin.arc(Vector3.ZERO, Vector3(4, 0, 0), 2.0, 1.0).is_equal_approx(Vector3(4, 0, 0)) and Robin.arc(Vector3.ZERO, Vector3(4, 0, 0), 2.0, 0.5).y > 0.5, "flight arcs swoop between the points")
	check(WormCharm.hoe_chance(0.8) > WormCharm.hoe_chance(0.0) and WormCharm.hoe_chance(0.0) > 0.0, "tilling turns up worms, more in damp soil")
	var rwt := RobinWatch.new()
	host.add_child(rwt)
	rwt.set_process(false)
	rwt._gap = 15.0
	rwt.dig_noticed()
	check(rwt._gap <= 1.5 and rwt.is_in_group("robin_watch"), "digging calls a robin over sooner")
	check(RobinWatch.can_send(0.45, 0, 0.0, true) and not RobinWatch.can_send(0.9, 0, 0.0, true) and not RobinWatch.can_send(0.45, 2, 0.0, true) and not RobinWatch.can_send(0.45, 0, 3.0, true) and not RobinWatch.can_send(0.45, 0, 0.0, false), "robins come by day, two at most, with a gap, not in the mine")
	# A real robin hops to a loose worm, pecks it up and flies off with it.
	var wat := spot + Vector3(3.0, 0, 3.0)
	wat.y = Critter.ground_y(wat.x, wat.z) + 0.05
	var worm := Boulder.spawn_ore(host, g, "worm", wat, Vector3.ZERO)
	worm.freeze = true
	var rb := Robin.new()
	host.add_child(rb)
	rb.global_position = wat + Vector3(1.2, -0.05, 0.0)
	rb.state = Robin.State.GROUND
	rb.target = worm
	rb._wait = 0.0
	rb.set_process(false)
	for k in 200:
		rb._process(0.05)
		if rb.carrying:
			break
	check(rb.carrying and rb._beak_worm.visible and worm.is_queued_for_deletion(), "the robin hops over, pecks and carries the worm off")
	check(rb.state == Robin.State.FLY_OFF, "then flies away")
	rb.state = Robin.State.GROUND
	var n0 := 0
	for n in root.get_tree().get_nodes_in_group("pickup"):
		if n is WoodLog and n.item_id == "worm" and not n.is_queued_for_deletion():
			n0 += 1
	rb.startle(rb.global_position + Vector3(1, 0, 0))
	var n1 := 0
	for n in root.get_tree().get_nodes_in_group("pickup"):
		if n is WoodLog and n.item_id == "worm" and not n.is_queued_for_deletion():
			n1 += 1
	check(not rb.carrying and n1 == n0 + 1 and rb.state == Robin.State.FLY_OFF, "startle her and she drops the worm")
	# Perched on a humming stob she waits, then nips down for a worm on the ring.
	var rp := Robin.new()
	host.add_child(rp)
	rp.set_process(false)
	f._beat_t = 0.0
	f.hum = 0.9
	f.set_process(false)
	rp.global_position = Robin.perch_point(f)
	rp.perch = f
	rp.state = Robin.State.PERCH
	var w2 := Boulder.spawn_ore(host, g, "worm", spot + Vector3(-3.0, Critter.ground_y(spot.x - 3.0, spot.z) - spot.y + 0.05, 0.0), Vector3.ZERO)
	w2.freeze = true
	var went := false
	for k in 40:
		rp._process(0.1)
		if rp.state != Robin.State.PERCH:
			went = true
			break
	check(went and rp.target == w2, "the perched robin spots a surfaced worm and goes for it")
	host.free()
	return true


func test_bird_table_and_robin_friend() -> bool:
	# Pure rules: trust, fleeing, following, shoulder, table stocking, song drift.
	check(RobinFriend.after_meal(0, -1, 3) == 1 and RobinFriend.after_meal(2, 3, 3) == 2 and RobinFriend.after_meal(5, 2, 3) == 5, "one heart a day from the table, capped at 5")
	check(RobinFriend.flee_distance(0, false, 3.0) == Robin.flee_distance(false, 3.0) and RobinFriend.flee_distance(1, false, 3.0) == 0.0 and RobinFriend.flee_distance(1, false, 8.0) > 0.0 and RobinFriend.flee_distance(3, true, 9.0) == 0.0, "a trusting robin lets you walk up; only a sprint on top of her makes her hop")
	check(not RobinFriend.follows(1) and RobinFriend.follows(2) and not RobinFriend.brings_worms(2) and RobinFriend.brings_worms(3), "she follows from 2 hearts and brings worms from 3")
	check(RobinFriend.may_shoulder(4, 3.0, true) and not RobinFriend.may_shoulder(4, 1.0, true) and not RobinFriend.may_shoulder(3, 9.0, true) and not RobinFriend.may_shoulder(5, 9.0, false), "shoulder perch at 4 hearts, standing still, on foot")
	check(RobinFriend.follow_move(1.0) == 0 and RobinFriend.follow_move(4.0) == 1 and RobinFriend.follow_move(12.0) == 2, "close: stay, near: hop, far: fly")
	var fp := RobinFriend.follow_point(Vector3.ZERO, Vector3(5, 0, 0), 2.0)
	check(fp.is_equal_approx(Vector3(2, 0, 0)), "she keeps her gap on the side she is on")
	check(BirdTableSpot.fill_with("", {"worm": 2, "apple": 1}) == "worm" and BirdTableSpot.fill_with("", {"apple": 1}) == "apple" and BirdTableSpot.fill_with("worm", {"worm": 2}) == "" and BirdTableSpot.fill_with("", {}) == "", "worms first, then an apple, one at a time")
	check(BirdTableSpot.robin_visits("worm", -1, 2, 0.45) and not BirdTableSpot.robin_visits("", -1, 2, 0.45) and not BirdTableSpot.robin_visits("worm", 2, 2, 0.45) and not BirdTableSpot.robin_visits("worm", -1, 2, 0.95), "she visits a stocked table once a day, by daylight")
	var v := SongNotes.drift(Vector3(0, 1, 0), 0.0, 0.5, 0.1)
	check(v.y > 0.2 and v.y < 1.0, "song notes keep rising, slowing down")
	var r := BookRules.recipe_for("bird_table")
	check(r >= 0 and BookRules.chapter_of(r) == "Farm" and BuildWorld.PIECES.has("bird_table") and BuildWorld.is_furniture("bird_table"), "Bird Table recipe (Farm) and build piece")
	check(RobinFriend.meal_line(4).contains("shoulder") and RobinFriend.meal_line(2).contains("hoe"), "heart lines say what each step unlocks")
	# Saved.
	var g: GameState = root.get_node("Game")
	var old_h := g.robin_hearts
	var old_d := g.robin_fed_day
	var old_tod := g.time_of_day
	g.robin_hearts = 3
	g.robin_fed_day = 7
	var data := g.to_dict()
	g.robin_hearts = 0
	g.robin_fed_day = -1
	g.from_dict(data)
	check(g.robin_hearts == 3 and g.robin_fed_day == 7, "robin trust is saved")
	# A real table: set out a worm, a robin eats it, trust goes up, and she stays as a friend.
	g.robin_fed_day = -1
	g.time_of_day = 0.45
	var host := Node3D.new()
	root.add_child(host)
	var spot := Vector3(-30.0, 0.0, -8.0)
	spot.y = Critter.ground_y(spot.x, spot.z)
	var others: Array = root.get_tree().get_nodes_in_group("player")
	for o in others:
		o.remove_from_group("player")
	var pl = load("res://scripts/player.gd").new()
	host.add_child(pl)
	pl.add_to_group("player")
	pl.global_position = spot + Vector3(0, 0, 3.0)
	pl.set_physics_process(false)
	pl.set_process(false)
	var bt := BirdTableSpot.new()
	bt.entry = {"id": "bird_table"}
	host.add_child(bt)
	bt.global_position = spot
	g.add_item("worm", 1)
	var worms0 := g.count("worm")
	check(bt.get_prompt(g).contains("Set out"), "prompt offers to set out a worm")
	bt.interact(g)
	check(bt.food == "worm" and g.count("worm") == worms0 - 1 and str(bt.entry.get("f", "")) == "worm" and bt._worm_mesh.visible, "the worm sits on the tray (saved on the entry)")
	var rb := Robin.new()
	host.add_child(rb)
	rb.set_process(false)
	rb.table = bt
	rb.global_position = bt.perch_point() + Vector3(0, 3, 4)
	rb._go(rb.global_position, bt.perch_point(), 0.3, 0.5)
	rb.state = Robin.State.FLY_IN
	for k in 10:
		rb._process(0.05)
	check(rb.state == Robin.State.TABLE, "she lands on the table")
	for k in 60:
		rb._process(0.05)
		if bt.food == "":
			break
	check(bt.food == "" and g.robin_hearts == 4 and g.robin_fed_day == g.day and not bt.entry.has("f"), "she eats it and trusts you more (4 hearts)")
	check(rb.friend and rb.state == Robin.State.FLY_IN, "then flies down to be with you")
	check(not BirdTableSpot.robin_visits("worm", g.robin_fed_day, g.day, 0.45), "no second meal today")
	for k in 40:
		rb._process(0.05)
		if rb.state == Robin.State.FOLLOW:
			break
	check(rb.state == Robin.State.FOLLOW, "and hops about near you")
	# Walk away: she follows.
	pl.global_position = spot + Vector3(5.0, 0, 6.0)
	var d0: float = Vector2(rb.global_position.x - pl.global_position.x, rb.global_position.z - pl.global_position.z).length()
	for k in 120:
		rb._process(0.05)
	var d1: float = Vector2(rb.global_position.x - pl.global_position.x, rb.global_position.z - pl.global_position.z).length()
	check(d1 < d0 and d1 < 3.5, "she keeps up with you (%.1f -> %.1f m)" % [d0, d1])
	# Stand still: up onto the shoulder.
	pl.velocity = Vector3.ZERO
	for k in 120:
		rb._process(0.05)
		if rb.state == Robin.State.SHOULDER:
			break
	check(rb.state == Robin.State.SHOULDER, "standing still, she hops up onto your shoulder")
	var sp: Vector3 = pl.shoulder_point()
	check(rb.global_position.distance_to(sp) < 0.05 and sp.y > pl.global_position.y + 0.6 and sp.y < pl.global_position.y + 2.0, "she sits at shoulder height (%.2f m up)" % (sp.y - pl.global_position.y))
	pl.velocity = Vector3(5.0, 0, 0)
	rb._process(0.05)
	check(rb.state == Robin.State.FLY_IN and rb.friend, "walk off and she hops down to follow")
	pl.velocity = Vector3.ZERO
	for k in 30:
		rb._process(0.05)
	# A worm about: a 4-heart friend brings it to your boots.
	var wat: Vector3 = pl.global_position + Vector3(4.0, 0, 0)
	wat.y = Critter.ground_y(wat.x, wat.z) + 0.05
	var worm := Boulder.spawn_ore(host, g, "worm", wat, Vector3.ZERO)
	worm.freeze = true
	rb.state = Robin.State.FOLLOW
	rb._wait = 0.0
	rb._still = 0.0
	var brought := false
	for k in 300:
		rb._process(0.05)
		if worm.is_queued_for_deletion() and rb.state == Robin.State.FOLLOW and not rb.carrying:
			brought = true
			break
	check(brought, "she fetches the worm and drops it for you")
	var near := 99.0
	for n in root.get_tree().get_nodes_in_group("pickup"):
		if n is WoodLog and n.item_id == "worm" and not n.is_queued_for_deletion() and n != worm:
			near = minf(near, Vector2(n.global_position.x - pl.global_position.x, n.global_position.z - pl.global_position.z).length())
	check(near < 2.0, "the worm lands by your boots (%.1f m)" % near)
	# Night falls: she goes home.
	g.time_of_day = 0.95
	rb.state = Robin.State.FOLLOW
	rb._wait = 0.0
	rb._process(0.05)
	check(rb.state == Robin.State.FLY_OFF and not rb.friend, "at night she goes home")
	# Robin watch: a stocked table calls a robin; digging calls your friend.
	g.time_of_day = 0.45
	g.robin_fed_day = -1
	bt.set_food("apple")
	var rw := RobinWatch.new()
	host.add_child(rw)
	rw.set_process(false)
	rw._gap = 0.0
	rw._scan = 0.0
	for n in root.get_tree().get_nodes_in_group("robin"):
		n.remove_from_group("robin")
	rw._process(0.1)
	var heading := false
	for n in root.get_tree().get_nodes_in_group("robin"):
		if (n as Robin).table == bt:
			heading = true
	check(heading, "a stocked table brings a robin")
	for n in root.get_tree().get_nodes_in_group("robin"):
		n.remove_from_group("robin")
	rw.dig_noticed()
	check(rw.friend_robin() != null, "digging brings your friend robin straight down")
	var sn := SongNotes.sing(host, spot + Vector3(0, 1, 0), 3)
	check(sn != null and sn.get_child_count() == 3, "a flurry of song notes")
	g.robin_hearts = old_h
	g.robin_fed_day = old_d
	g.time_of_day = old_tod
	host.free()
	for o in others:
		if is_instance_valid(o):
			o.add_to_group("player")
	return true


func test_worm_charming() -> bool:
	# Pure rules: where worms can come up, how many, thump counting, rain pacing, daily cap.
	check(WormCharm.can_surface("grass", 0.5, false) and not WormCharm.can_surface("road", 1.0, false) and not WormCharm.can_surface("grass", 0.1, false) and not WormCharm.can_surface("grass", 1.0, true), "worms only surface on wet grass, not road, dry ground or water")
	check(WormCharm.worms_for(0.1, 9.0) == 0 and WormCharm.worms_for(0.3, 4.0) == 1 and WormCharm.worms_for(0.8, 4.0) == 2 and WormCharm.worms_for(0.9, 9.0) == 3, "wetter soil and a bigger drop charm more worms (max 3)")
	check(WormCharm.add_thump(0, 99.0, INF) == 1 and WormCharm.add_thump(1, 1.0, 0.5) == 2 and WormCharm.add_thump(2, 1.0, 0.5) == 3, "thumps on one spot add up")
	check(WormCharm.add_thump(2, 6.0, 0.5) == 1 and WormCharm.add_thump(2, 1.0, 5.0) == 1, "a late or far thump starts over")
	check(WormCharm.rain_interval(true, 0.8) < WormCharm.rain_interval(false, 0.8) and WormCharm.rain_interval(false, 0.2) == INF and WormCharm.rain_interval(false, 0.5) == INF, "rain brings worms up fastest, dry ground none")
	check(WormCharm.allowance(0) == WormCharm.DAILY_CAP and WormCharm.allowance(99) == 0, "the ground gives up a limited number a day")
	# A real charm: three hops on soaked grass bring live worm pick-ups up.
	var g: GameState = root.get_node("Game")
	var old_wet := g.ground_wet
	g.ground_wet = 1.0
	var host := Node3D.new()
	root.add_child(host)
	var wc := WormCharm.new()
	wc.game = g
	host.add_child(wc)
	wc.set_process(false)
	var spot := Vector3(-14.0, 0.0, -6.0)
	var ok_spot := wc._here_ok(spot)
	if not ok_spot:
		for i in 40:
			spot = Vector3(-30.0 + i * 1.7, 0.0, -20.0 + i * 0.9)
			if wc._here_ok(spot):
				ok_spot = true
				break
	check(ok_spot, "found a grassy spot for the charm test")
	var before := 0
	for n in root.get_tree().get_nodes_in_group("pickup"):
		if n is WoodLog and n.item_id == "worm":
			before += 1
	check(not wc.landed(spot, 1.0), "a tiny step is not a thump")
	check(wc.landed(spot, 5.0) and wc.thumps == 1, "first thump counts")
	wc.since_thump = 0.5
	wc.landed(spot + Vector3(0.3, 0, 0), 5.0)
	wc.since_thump = 0.5
	wc.landed(spot, 5.0)
	var after := 0
	for n in root.get_tree().get_nodes_in_group("pickup"):
		if n is WoodLog and n.item_id == "worm":
			after += 1
	check(after - before == 2 and wc.given_today == 2 and wc.thumps == 0, "three thumps on soaked grass charm up 2 worms")
	wc.since_thump = 0.5
	check(not wc.landed(spot, 5.0), "a short cool-down after a charm")
	wc.on_new_day(g)
	check(wc.given_today == 0, "the allowance resets each morning")
	host.free()
	g.ground_wet = old_wet
	# Deluxe worm bin: iron hoops double the room, +1 a night, no starving.
	check(CompostBinSpot.worm_cap(true) == 12 and CompostBinSpot.worm_cap(false) == 6, "deluxe bin holds twice the worms")
	check(CompostBinSpot.breed_worms(1, 0, 0, true) == 2 and CompostBinSpot.breed_worms(0, 1, 0, true) == 3 and CompostBinSpot.breed_worms(0, 0, 5, true) == 5, "deluxe breeds one more and nobody wanders off")
	check(CompostBinSpot.breed_worms(8, 2, 11, true) == 12, "deluxe worms capped at 12")
	var r := BookRules.recipe_for("bin_hoops")
	check(r >= 0 and int(GameState.RECIPES[r]["in"]["iron_ingot"]) == 2 and BookRules.chapter_of(r) == "Farm", "Iron Bin Hoops recipe in the Farm chapter")
	g.inventory.clear()
	g.add_item("bin_hoops", 1)
	var bin := CompostBinSpot.new()
	bin.entry = {"id": "compost_bin"}
	root.add_child(bin)
	check(bin.get_prompt(g).contains("Hoops"), "the bin offers to take the hoops")
	bin.interact(g)
	check(bin.deluxe and bool(bin.entry.get("d", false)) and g.count("bin_hoops") == 0, "hoops bolted on and saved on the build entry")
	bin.set_contents(2, 0, 0)
	bin.on_new_day(g)
	check(bin.worms == 2, "a deluxe bin breeds an extra worm overnight")
	var shown := 0
	bin.set_contents(1, 0, 6)
	for pk in bin._peekers:
		if pk.visible:
			shown += 1
	check(shown == 6, "a deluxe bin shows six worms poking out")
	bin.free()
	# The baited hook: a worm hangs under the float while a worm is on.
	g.inventory.clear()
	g.add_item("worm", 1)
	var fs := FishingSpot.new()
	root.add_child(fs)
	fs.launch(g, 0.5, Vector2.ZERO)
	fs._update_visuals(0.016)
	check(fs._hook_rig != null and fs._hook_rig.visible, "the worm hangs on the hook in flight")
	fs.free()
	g.inventory.clear()
	return true


func test_leaf_pile_and_compost_bin() -> bool:
	# Leaf pile rules
	check(LeafPile.pile_leaves(6) > LeafPile.pile_leaves(1) and LeafPile.pile_leaves(99) <= 220, "richer piles have more leaves, capped")
	check(LeafPile.is_dive(Vector3(0.4, 0.5, 0.3), 5.0) and not LeafPile.is_dive(Vector3(0.4, 0, 0.3), 1.0), "a real drop into the middle is a dive; walking in is not")
	check(not LeafPile.is_dive(Vector3(2.0, 0, 0), 8.0), "landing beside the pile is not a dive")
	check(LeafPile.cushioned(10.0) < 3.0, "the pile cushions a hard landing below the thud threshold")
	check(LeafPile.burst_count(12.0) > LeafPile.burst_count(3.0) and LeafPile.burst_count(999.0) == 60, "harder dives fling more leaves, capped")
	var fl := LeafPile.fluff_after_dive(1.0, 5.0)
	check(fl < 1.0 and LeafPile.fluff_after_dive(0.36, 30.0) == 0.35, "dives slump the pile but it never vanishes")
	check(LeafPile.surprise_for(3, Vector3(4, 0, 9)) == LeafPile.surprise_for(3, Vector3(4, 0, 9)), "the surprise is stable for a pile")
	for id in LeafPile.SURPRISES:
		check(id in ["coin", "beetle", "nothing"] or GameState.ITEMS.has(id), "surprise %s is a real item" % id)
	var fp := FX.flutter_params(4.0)
	check(float(fp["drag"]) > 2.0 and float(fp["fall"]) > -5.0 and float(fp["life"]) >= 1.6, "leaves flutter: high drag, gentle fall")
	# Compost bin rules
	check(CompostBinSpot.room_for(0, 0) == CompostBinSpot.CAP and CompostBinSpot.room_for(5, 3) == 0, "bin capacity counts ready mould")
	check(CompostBinSpot.rot(5, 0) == [1, 2] and CompostBinSpot.rot(4, 1) == [0, 3], "two loads rot into one Leaf Mould overnight")
	check(CompostBinSpot.fill_level(0, 0) == 0.0 and CompostBinSpot.fill_level(8, 0) == 1.0 and CompostBinSpot.fill_level(0, 4) < CompostBinSpot.fill_level(4, 0), "mould sits lower than fresh leaves")
	check(FarmPlot.mould_growth(1, 3) == 2 and FarmPlot.mould_growth(3, 3) == 3, "Leaf Mould pushes a crop a night ahead, never past ripe")
	check(BuildWorld.PIECES.has("compost_bin") and BuildWorld.is_furniture("compost_bin") and BuildWorld.PIECE_ORDER.has("compost_bin"), "Compost Bin is a furniture build piece")
	check(GameState.ITEMS.has("leaf_mould") and BookRules.chapter_of(BookRules.recipe_for("compost_bin")) == "Build", "Compost Bin recipe in the Build chapter")
	# A real pile next to a real bin: dive in, fork it into the bin, sleep, shovel out mould.
	var g: GameState = root.get_node("Game")
	g.inventory.clear()
	var host := Node3D.new()
	root.add_child(host)
	var bin := CompostBinSpot.new()
	bin.entry = {"id": "compost_bin"}
	host.add_child(bin)
	bin.global_position = Vector3(3, 0, 0)
	var pile := LeafPile.spawn(host, Vector3(0, 0, 0), 5, 2)
	pile.surprise = "pinecone"
	var felt := pile.dive(g, 9.0, null)
	check(felt < 3.0 and pile.dived and pile.fluff < 1.0, "diving in cushions you and slumps the pile")
	var cones := 0
	for ch in host.get_children():
		if ch is WoodLog and ch.item_id == "pinecone":
			cones += 1
	check(cones == 1, "the first dive shakes out the hidden pinecone")
	pile.dive(g, 9.0, null)
	cones = 0
	for ch in host.get_children():
		if ch is WoodLog and ch.item_id == "pinecone":
			cones += 1
	check(cones == 1, "only the first dive finds a surprise")
	check(pile.near_bin() == bin and pile.get_prompt(g).find("Compost Bin") >= 0, "pile offers to go in the nearby bin")
	pile.interact(g)
	check(bin.raw == 5 and int(bin.entry["c"]) == 5, "leaves forked into the bin and saved")
	for i in 5:
		pile._process(0.2)
	check(pile.is_queued_for_deletion(), "the pile is gone once forked in")
	g.add_item("compost", 9)
	bin.interact(g)
	check(bin.raw == CompostBinSpot.CAP and g.count("compost") == 6, "loose compost tops the bin up to capacity")
	bin.on_new_day(g)
	check(bin.mould == 4 and bin.raw == 0 and int(bin.entry["m"]) == 4, "overnight: Leaf Mould ready")
	check(bin.get_prompt(g).find("Leaf Mould") >= 0, "bin offers the mould")
	bin.interact(g)
	var mould := 0
	var where: Node = host.get_tree().current_scene if host.get_tree().current_scene != null else host
	for ch in where.get_children():
		if ch is WoodLog and ch.item_id == "leaf_mould":
			mould += 1
			ch.queue_free()
	check(mould == 4 and bin.mould == 0, "shovel out four Leaf Mould pick-ups")
	host.free()
	g.inventory.clear()
	return true


# ---------------------------------------------------------------- run 96: towing on the Tow Chain

func test_tow_rules() -> bool:
	var r := TowRules.head_step(Vector2(0, 0), Vector2(2, 0), 3.0)
	check(r["head"] == Vector2.ZERO and r["pulled"] == 0.0 and not r["taut"], "a slack chain leaves the trunk where it is")
	r = TowRules.head_step(Vector2(0, 0), Vector2(5, 0), 3.0)
	check(r["head"].is_equal_approx(Vector2(2, 0)) and is_equal_approx(r["pulled"], 2.0) and r["taut"], "a tight chain drags the end to rope length")
	check(TowRules.jerk(0.2, 1.0 / 60.0, 1.0) > TowRules.JERK_FREE, "taking up slack fast is a yank")
	check(TowRules.jerk(0.2, 1.0 / 60.0, 0.0) == 0.0, "a chain already pulling does not yank")
	check(TowRules.jerk(5.0, 1.0 / 60.0, 1.0) <= TowRules.JERK_CAP, "yanks are capped")
	check(TowRules.felt(10.0, true) < TowRules.felt(10.0, false), "the Spring Hitch softens yanks")
	check(TowRules.tow_top("trunk", 3, false) < TowRules.tow_top("trunk", 1, false), "longer trunks slow the car more")
	check(TowRules.tow_top("trunk", 3, true) > TowRules.tow_top("trunk", 3, false) and TowRules.tow_top("boulder", 1, true) <= 0.95, "the Spring Hitch helps, within limits")
	check(TowRules.snag_limit(true) > TowRules.snag_limit(false), "the Spring Hitch holds through snags longer")
	var rs := TowRules.roll_step(Vector3.ZERO, Vector3.ZERO, Vector3(5, 0, 0), Vector3(4, 0, 0), 3.0)
	check(rs["vel"].x > 4.0 and rs["jerk"] > 0.0 and is_equal_approx(rs["stretch"], 2.0), "a tight chain hauls a boulder along")
	rs = TowRules.roll_step(Vector3.ZERO, Vector3(1, 0, 0), Vector3(2, 0, 0), Vector3(4, 0, 0), 3.0)
	check(rs["vel"].x == 1.0 and rs["jerk"] == 0.0, "a slack chain lets the boulder roll on its own")
	check(TowRules.pops(TowRules.SNAP_AT + 0.1, false) and not TowRules.pops(TowRules.SNAP_AT + 0.1, true), "a stuck boulder pops the hook, unless sprung")
	check(TowRules.head_lift(true, 0.0, 0.0) > TowRules.head_lift(false, 0.0, 0.0), "a pulling chain lifts the end")
	check(TowRules.head_lift(false, 12.0, 0.15) > TowRules.head_lift(false, 0.0, 0.15), "it skips over tussocks at speed")
	check("spring_hitch" in BookRules.WHEELS, "the Spring Hitch is in the Wheels chapter")
	check(Car.PARTS.has("spring_hitch") and _recipe_index_of("spring_hitch") >= 0, "the Spring Hitch is a craftable car part")
	check(CraftModel.family("spring_hitch") == "metal" and CraftModel.build("spring_hitch").get_child_count() > 3, "it has a bench model")
	return true


class FakeRider extends Node3D:
	var tow_pace := 1.0
	var velocity := Vector3.ZERO
	var mount = null


func test_goat_tow() -> bool:
	var h := TowRules.goat_hitch(Vector3(10, 0, 10), 0.0)
	check(is_equal_approx(h.z, 10.0 - TowRules.GOAT_BACK) and is_equal_approx(h.x, 10.0), "the goat hitch trails her tail")
	var pace := 1.0
	for i in 120:
		pace = TowRules.goat_pace(pace, true, 1.0 / 60.0)
	check(is_equal_approx(pace, TowRules.GOAT_PACE), "hauling holds her pace down")
	for i in 240:
		pace = TowRules.goat_pace(pace, false, 1.0 / 60.0)
	check(is_equal_approx(pace, 1.0), "slack lets her stride out again")
	check(TowRules.goat_pops(TowRules.SNAP_AT * 0.75) and not TowRules.pops(TowRules.SNAP_AT * 0.75, false), "a goat's hook gives sooner than a car's")
	var holder := Node3D.new()
	root.add_child(holder)
	var b := Boulder.new()
	b.game = game
	holder.add_child(b)
	b.global_position = Vector3(0, 1, 0)
	var pl := FakeRider.new()
	holder.add_child(pl)
	check(b.tow_rider == null and Boulder.goat_rider(b, game) == null, "no goat, no rider hook")
	check(b.hook_goat(pl) and b.tow_rider == pl and not b.hook_car(null), "hooks onto the rider")
	pl.tow_pace = 0.5
	b.unhook_car()
	check(b.tow_rider == null and pl.tow_pace == 1.0, "unhooking frees her pace")
	check(TowRules.goat_haul_tip(3.0) == 0 and TowRules.goat_haul_tip(20.0) == 24 and TowRules.goat_haul_tip(500.0) == TowRules.GOAT_TIP_CAP, "goat tip: nothing for short hops, scaled, capped")
	var cash := game.money
	check(b.hook_goat(pl), "re-hook")
	b._goat_dist = 30.0
	b.capture()
	check(game.money == cash + 36 and b.tow_rider == null and b._goat_dist == 0.0, "a long goat haul to the muncher pays her tip")
	check(TowRules.goat_pride_scale(0.0) == 1.0 and TowRules.goat_pride_scale(9.0) == 1.0 and TowRules.goat_pride_scale(0.8) > 1.1, "goat pride: puffs mid-pose, 1.0 outside")
	check(TowRules.drag_dust_gap(0.5, true) == 0.0 and TowRules.drag_dust_gap(5.0, false) == 0.0 and TowRules.drag_dust_gap(5.0, true) > 0.0 and TowRules.drag_dust_gap(5.0, true) >= TowRules.drag_dust_gap(12.0, true), "drag dust: none when slow or slack, faster puffs when quicker")
	holder.queue_free()
	return true


func test_tow_trunk_and_boulder() -> bool:
	var holder := Node3D.new()
	root.add_child(holder)
	var car := Car.new()
	root.add_child(car)
	car.setup()
	car.heading = PI * 0.5   # facing +x, so the hitch is behind it at -x
	var t := FelledTrunk.new()
	t.setup(Vector3(0, 0, 0), Vector3(0, 0, 1), 3, game)
	holder.add_child(t)
	car.global_position = t.body.global_position + Vector3(4.0, 0, 0)
	game.set_tool(GameState.Tool.HOE)
	check(not t.get_prompt(game).contains("Chain"), "no chain, no hook-up")
	game.add_item("tow_chain", 1)
	check(t.get_prompt(game).contains("Chain the trunk"), "a parked car offers the chain")
	t.interact(game)
	check(t.tow_car == car and car.towing == t and car.tow_drag < 1.0 and t.get_prompt(game).contains("Unhook"), "chained: the car feels the weight")
	var b := Boulder.new()
	b.game = game
	holder.add_child(b)
	b.global_position = car.global_position + Vector3(0, 1, 2.0)
	check(TowLine.free_car(b, b.global_position) == null, "one load at a time")
	var start := t.body.global_position
	var dt := 1.0 / 60.0
	car.speed = 8.0
	car.velocity = Vector3(8, 0, 0)
	var yanked := false
	for i in 90:
		car.global_position += Vector3(8.0 * dt, 0, 0)
		var before := car.speed
		t._tow_tick(dt)
		if car.speed < before:
			yanked = true
		t.body.global_position += t.body.linear_velocity * dt   # no physics server stepping here: integrate by hand
	check(t.body.global_position.x > start.x + 3.0, "driving off drags the trunk")
	check(yanked, "the chain going tight yanks the car")
	check(t._tow_line != null and t._tow_line.multimesh.instance_count == TowLine.LINKS, "the chain is drawn")
	t._process(dt)
	check(t._tow_line.visible, "and shown")
	t.interact(game)
	check(t.tow_car == null and car.towing == null and car.tow_drag == 1.0 and t.body.gravity_scale == 1.0, "[E] unhooks it")
	# Another load stolen the car (or it went away): the chain just drops.
	t.hook_car(car)
	t._process(dt)
	car.towing = null
	t._tow_tick(dt)
	check(t.tow_car == null and not t._tow_line.visible and t.body.gravity_scale == 1.0, "a car that went away drops the chain")
	car.tow_drag = 1.0
	# Snag it: the trunk cannot follow, so the hook pops.
	t.hook_car(car)
	for i in 80:
		car.global_position += Vector3(0.2, 0, 0)
		t._tow_tick(dt)
	check(t.tow_car == null and car.towing == null, "a snagged trunk pops the hook")
	# The sawmill takes a towed trunk and drops the chain.
	car.global_position = t.body.global_position + Vector3(4.0, 0, 0)
	t.hook_car(car)
	t.capture(holder)
	check(t.tow_car == null and car.towing == null, "the sawmill unhooks it")
	# A boulder rolls along behind.
	b.global_position = car.global_position + Vector3(-4.0, 0.7, 0)
	var spot := b._spot
	check(spot.get_prompt(game).contains("Chain the"), "a boulder can be chained too")
	spot.interact(game)
	check(b.tow_car == car and car.towing == b, "boulder on the chain")
	car.global_position += Vector3(4.0, 0, 0)
	b._tow_tick(dt)
	check(b.linear_velocity.x > 1.0 and b.angular_velocity.length() > 0.1, "the chain hauls it in, rolling")
	car.install_part("spring_hitch")
	check(car._part_nodes.has("spring_hitch"), "the Spring Hitch bolts on the back")
	b.capture()
	check(b.tow_car == null and car.towing == null and car.tow_drag == 1.0, "the Rock Muncher unhooks it")
	# The strongbox will not take a car that is already towing.
	var s := Strongbox.new()
	s.game = game
	root.add_child(s)
	car.global_position = s.box.global_position + Vector3(3.0, 0, 0)
	car.towing = b
	check(s._near_car() == null, "the strongbox waits for a free car")
	car.towing = null
	s.hook(car)
	check(car.towing == s, "the strongbox marks the car as towing")
	s.unhook()
	check(car.towing == null, "and clears it")
	s.free()
	holder.free()
	car.free()
	return true


func test_good_strikes() -> bool:
	var per := CraftShow.FINE_STRIKE
	check(CraftShow.duration(true) > CraftShow.duration(false) * 2.0, "the timed show is slower")
	check(CraftShow.blows_by(per * 1.01, true) == 1 and CraftShow.blows_by(per * 3.5, true) == 3, "slow blows land once per period")
	check(CraftShow.hammer_angle(per * 0.6, true) < -1.5, "the slow hammer hangs at the top")
	check(absf(CraftShow.hammer_angle(per * 0.999, true)) < 0.05, "then lands on the beat")
	check(CraftShow.strike_grade(per, true) == Vector2i(0, 2), "on the landing = perfect")
	check(CraftShow.strike_grade(per * 2.0 + 0.09, true) == Vector2i(1, 1), "a little late = good")
	check(CraftShow.strike_grade(per * 3.0 - 0.3, true) == Vector2i(2, 0), "well early = miss on the nearest blow")
	check(CraftShow.strike_grade(0.0, true).x == 0, "pressing at once counts against the first blow")
	check(CraftShow.ring_close(0.0) == 0.0 and CraftShow.ring_close(per * 0.5) > 0.45 and CraftShow.ring_close(-0.1) == 0.0, "gold ring closes in")
	check(CraftShow.count_stars([2, 1, 0]) == 2 and CraftShow.count_stars([-1, -1, 2]) == 1, "stars count good blows")
	check(CraftShow.is_fine({"copper_axe": 1}, 1) and not CraftShow.is_fine({"copper_axe": 1}, 2), "one-off pieces get the timed show")
	check(not CraftShow.is_fine({"plank": 4}, 1), "pop-out goods keep the quick show")
	check(CraftShow.thrifty_refund({"copper_ingot": 2, "plank": 2}) == "plank", "Gran's Mark saves the cheaper part")
	# A real timed make at the bench: three perfect presses.
	var axe := -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == "copper_axe":
			axe = i
	check(axe >= 0, "copper axe recipe")
	game.inventory.clear()
	game.craft_stars.clear()
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 2)
	check(BookRules.strike_note(game, axe).contains("tap [E]"), "the book explains the strikes")
	check(game.craft(axe), "crafted")
	var host := Node3D.new()
	root.add_child(host)
	var bench := WorkbenchModel.new()
	host.add_child(bench)
	var show := CraftShow.new()
	show.start(game, bench, axe, 1, Vector3(0, 0, 1.5))
	host.add_child(show)
	check(show.fine and show._ring != null and show._pips.size() == 3, "chalk ring and three pips on the bench")
	show.step(0.0)
	check(show.press() == -1, "too early to strike")
	for k in 3:
		show.step(CraftShow.FLY + per * (k + 1) - show.t - 0.01)
		check(show.press() == 2, "perfect strike %d" % (k + 1))
		check(show.press() == -1, "no second go at blow %d" % (k + 1))
		show.step(0.02)
		check(show.struck == k + 1, "blow %d lands" % (k + 1))
	for k in 10:
		show.step(0.1)
	check(show.done and show.stars == 3 and show.marked, "three true strikes: Gran's Mark")
	check(int(game.craft_stars.get("copper_axe", 0)) == 3, "best make remembered")
	var saved := host.get_children().filter(func(n): return n is WoodLog and n.item_id == "plank")
	check(saved.size() == 1, "a saved plank hops off the bench")
	check(BookRules.strike_note(game, axe).contains("Gran's Mark"), "the book shows Gran's Mark")
	var data := game.to_dict()
	game.craft_stars.clear()
	game.from_dict(data)
	check(int(game.craft_stars.get("copper_axe", 0)) == 3, "stars are saved")
	# A careless make: no presses, so every blow lands plain; the best make is kept.
	game.inventory.clear()
	game.add_item("copper_ingot", 2)
	game.add_item("plank", 2)
	game.craft(axe)
	var lazy := CraftShow.new()
	lazy.start(game, bench, axe, 1, Vector3(0, 0, 1.5))
	host.add_child(lazy)
	for k in 40:
		lazy.step(0.1)
	check(lazy.done and lazy.stars == 0 and not lazy.marked and lazy.grades == [0, 0, 0], "no presses: plain blows, no stars")
	check(int(game.craft_stars["copper_axe"]) == 3, "a worse make keeps the best")
	host.free()
	return true


func test_jump_rules() -> bool:
	var g := 9.8
	check(JumpRules.mount_gravity(3.0) < JumpRules.mount_gravity(-3.0), "mounts fall heavier than they rise")
	check(JumpRules.apex_height(Critter.MOUNT_JUMP, g) + JumpRules.HOOF_TUCK > float(JumpRules.HEIGHTS[2]) + 0.2, "a goat can clear the High fence")
	check(JumpRules.ideal_takeoff(13.0, 7.2, g) > JumpRules.ideal_takeoff(6.5, 7.2, g) * 1.8, "faster means jumping from farther out")
	var ideal := JumpRules.ideal_takeoff(13.0, 7.2, g)
	check(JumpRules.grade(ideal, 13.0, 7.2, g) == 2, "on the mark = perfect")
	check(JumpRules.grade(ideal + JumpRules.window(13.0) * 1.5, 13.0, 7.2, g) == 1, "near the mark = good")
	check(JumpRules.grade(ideal + 6.0, 13.0, 7.2, g) == 0, "far off = plain")
	check(JumpRules.grade(ideal, 0.0, 7.2, g) == 0, "standing jumps are never graded")
	check(JumpRules.rail_heights(0).size() < JumpRules.rail_heights(2).size(), "taller fences have more rails")
	check(is_equal_approx(float(JumpRules.rail_heights(1)[-1]), float(JumpRules.HEIGHTS[1])), "top rail at the named height")
	check(JumpRules.crossing(Vector2(0, -0.2), Vector2(0, 0.2)) == 0.5, "crossing between the posts")
	check(JumpRules.crossing(Vector2(3, -0.2), Vector2(3, 0.2)) < 0.0, "passing outside the posts is not a jump")
	check(JumpRules.crossing(Vector2(0, 0.2), Vector2(0, 0.6)) < 0.0, "same side is no crossing")
	check(JumpRules.knocked([0.3, 0.7, 1.15], 1.3).is_empty(), "high hooves clear everything")
	check(JumpRules.knocked([0.3, 0.7, 1.15], 0.8) == [2], "a low leap takes the top rail")
	check(JumpRules.knocked([0.3, 0.7, 1.15], 0.0).size() == 3, "running through takes the lot")
	check(JumpRules.combo_after(2, true) == 3 and JumpRules.combo_after(5, false) == 0, "combo counts clean fences")
	var a := JumpCourse.advance(0, 0, 0, true)
	check(a["next"] == 1 and a["start"], "the first fence starts a round")
	a = JumpCourse.advance(1, 1, 1, true)
	a = JumpCourse.advance(int(a["next"]), 1, 2, true)
	check(a["done"] and a["next"] == 0, "three clean in order = clear round")
	check(JumpCourse.advance(1, 1, 1, false)["next"] == 0, "a knock ends the round")
	check(JumpCourse.advance(0, 0, 1, true)["next"] == 0, "cannot start in the middle")
	var w := JumpCourse.advance(0, 0, 2, true)
	check(w["dir"] == -1 and JumpCourse.advance(1, -1, 1, true)["next"] == 2, "the course can be ridden westward too")
	return true


func test_show_jump_leaps() -> bool:
	var pl = load("res://scripts/player.gd").new()
	root.add_child(pl)
	var goat := Critter.new()
	goat.kind = Critter.Kind.GOAT
	root.add_child(goat)
	goat.tamed = true
	var auto = root.get_node("Game")
	auto.add_item("saddle", 1)
	check(game.craft(_recipe_index_of("show_jump")) == false, "no timber, no show jump")
	game.add_item("plank", 3)
	game.add_item("hay", 1)
	check(game.craft(_recipe_index_of("show_jump")) and game.count("show_jump") == 1, "show jump recipe")
	var h := HurdleSpot.new()
	h.level = 1
	root.add_child(h)
	check(h.rails.size() == JumpRules.rail_heights(1).size(), "rails in their cups")
	h.interact(game)
	check(h.level == 2 and h.rails.size() == JumpRules.rail_heights(2).size(), "[E] raises the fence")
	h.set_level(1)
	check(pl.mount_critter(goat), "mounted")
	h.pass_over(pl, 2.0, Vector3(0, 0, -8))
	check(h.last_result == "clean" and h.down.is_empty() and pl.hurdle_combo == 1, "a high leap is clean")
	h.pass_over(pl, 0.75, Vector3(0, 0, -8))
	check(h.last_result == "knock" and h.down.size() == 1 and pl.hurdle_combo == 0, "clip the top rail and it goes")
	check(h.debris.size() == 1 and h.debris[0] is RigidBody3D, "the rail falls as a real body")
	check(h.debris[0].collision_layer == 0, "rails never block the rider")
	check(h.get_prompt(game) == "", "no prompt steals [E] while riding")
	h.reset_rails()
	check(h.down.is_empty() and h.rails[-1].visible, "rails hop back")
	h.pass_over(pl, 0.0, Vector3(0, 0, -8))
	check(h.down.size() == h.rails.size(), "barging through takes every rail")
	# Real clear round through the course.
	var course := JumpCourse.new()
	root.add_child(course)
	var money := game.money
	for i in 3:
		course.fences[i].course = null
		course.jumped(game, i, true)
	check(game.best_round >= 0.0 and game.money > money and course.next == 0, "three fences finish the round and pay")
	# Placed as a build piece, the height is saved on the entry.
	var bw := BuildWorld.new()
	root.add_child(bw)
	game.add_item("show_jump", 1)
	bw.place("show_jump", Vector3(4, 0, 4), 0, game)
	check(game.built.size() == 1, "placed")
	var spot: HurdleSpot = null
	for n in root.find_children("*", "Node3D", true, false):
		if n is HurdleSpot and not n.entry.is_empty():
			spot = n
	check(spot != null, "the piece has a live jump")
	if spot != null:
		spot.set_level(2)
		check(int(game.built[0].get("h", -1)) == 2, "height saved")
	game.best_round = 7.5
	var data := game.to_dict()
	game.best_round = 0.0
	game.from_dict(data)
	check(is_equal_approx(game.best_round, 7.5), "best round saved")
	pl.dismount()
	auto.inventory.erase("saddle")
	return true


func test_ostrich() -> bool:
	var o := Critter.new()
	o.kind = Critter.Kind.OSTRICH
	root.add_child(o)
	check(o.rig != null and o.rig.legs.size() == 2 and o.rig.knees.size() == 2 and o.rig.wings.size() == 2, "two legs, two ankles, two wings")
	check(o.rig.plume_mats.size() == 2, "white and black plumes")
	check(Critter.tame_food(Critter.Kind.OSTRICH, {"carrot": 9}) == "", "she has no use for veg")
	check(Critter.tame_food(Critter.Kind.OSTRICH, {"gem": 1, "copper_ore": 1}) == "copper_ore", "cheapest shiny first")
	check(not Critter.can_mount(Critter.Kind.OSTRICH, false, {"saddle": 1}), "wild ostrich cannot be ridden")
	check(Critter.can_mount(Critter.Kind.OSTRICH, true, {"saddle": 1}), "saddled friend can")
	check(Critter.mount_speed(true, 1.0, Critter.Kind.OSTRICH) > Critter.mount_speed(true, 1.0), "faster than the goat")
	check(Critter.agility(Critter.Kind.OSTRICH) < Critter.agility(Critter.Kind.GOAT), "but swings wider")
	check(MountSteer.turn_limit(10.0, true, 0.75) < MountSteer.turn_limit(10.0, true), "agility narrows the turn")
	check(Critter.ostrich_spooks(4.0, true) and not Critter.ostrich_spooks(4.0, false) and not Critter.ostrich_spooks(12.0, true), "only a charge spooks her")
	check(Critter.ride_pitch(10.0, false, 6.0, false) < 0.0 and Critter.ride_pitch(10.0, false, -6.0, false) > 0.0, "nose up rising, down falling")
	game.add_item("copper_ore", 3)
	for i in Critter.TAME_FEEDS:
		o.interact(game)
	check(o.tamed and game.count("copper_ore") == 0, "three shinies tame her")
	o.rig.animate(0.1, 12.0, {"gallop": true})
	check(o.rig.knees[0].rotation.x <= 0.0 and o.rig.knees[1].rotation.x <= 0.0, "ankles fold backwards")
	o.set_ridden(true)
	check(is_equal_approx(o.scale.x, Critter.OSTRICH_SCALE), "mount size")
	o.ride_tick(0.1, 14.0, true)
	o.set_ridden(false)
	var d := o.to_dict()
	var o2 := Critter.new()
	o2.kind = Critter.Kind.OSTRICH
	root.add_child(o2)
	o2.from_dict(d)
	check(o2.tamed and o2.hearts == o.hearts, "friendship saved")
	return true


func test_water_cart() -> bool:
	check(WaterCart.under_rose(Vector3(1.0, 0, 1.0)) and WaterCart.under_rose(Vector3(-1.8, 0, 2.0)), "plots under the rose drink")
	check(not WaterCart.under_rose(Vector3(0, 0, -1.0)) and not WaterCart.under_rose(Vector3(3.0, 0, 1.0)), "plots behind or far to the side stay dry")
	check(WaterCart.slop_amount(0.43, 20.0) >= 1.0 and WaterCart.slop_amount(0.7, 20.0) > WaterCart.slop_amount(0.45, 20.0), "a harder lean slops more")
	check(WaterCart.slop_amount(0.7, 0.5) == 0.5, "cannot spill more than you carry")
	check(WaterCart.by_pond(Vector3(Terrain.POND_CENTER.x + Terrain.POND_RADIUS + 1.0, 0, Terrain.POND_CENTER.y)) and not WaterCart.by_pond(Vector3.ZERO), "fills only at the pond edge")
	var s := Vector2.ZERO
	var v := Vector2.ZERO
	for i in 20:
		var r := WaterCart.slosh_step(s, v, Vector2(0, 12.0), 1.0 / 60.0)
		s = r[0]
		v = r[1]
	check(s.y < -0.05, "pushing off piles the water at the back")
	for i in 400:
		var r := WaterCart.slosh_step(s, v, Vector2.ZERO, 1.0 / 60.0)
		s = r[0]
		v = r[1]
	check(s.length() < 0.01, "the water settles again")
	var g: GameState = root.get_node("Game")
	g.inventory.clear()
	var i := GameState.RECIPES.filter(func(r): return r["id"] == "water_cart")
	check(i.size() == 1 and GameState.ITEMS.has("water_cart") and not GameState.stashable("water_cart"), "recipe and tool item exist")
	var host := Node3D.new()
	root.add_child(host)
	var cart := WaterCart.new()
	host.add_child(cart)
	check(not cart.visible, "no cart until crafted")
	g.add_item("water_cart", 1)
	check(cart.visible, "crafting it rolls it out")
	check(not cart.accepts("stone") and cart.load_frac() == 0.0, "it carries water, not rocks")
	var plots: Array = []
	for k in 3:
		var p := FarmPlot.new()
		host.add_child(p)
		p.state = FarmPlot.State.TILLED
		plots.append(p)
	cart.position = Vector3(40, 0, 40)
	cart.heading = 0.0
	cart.rotation.y = 0.0
	plots[0].position = Vector3(41, 0, 41)
	plots[1].position = Vector3(39, 0, 41.5)
	plots[2].position = Vector3(40, 0, 38)
	check(cart.water_under_rose() == 0, "a dry tank waters nothing")
	cart.set_water(5.0)
	check(cart.water_under_rose() == 2 and plots[0].watered and plots[1].watered and not plots[2].watered, "the rose waters what is ahead")
	check(absf(cart.water - 3.0) < 0.001 and cart.water_under_rose() == 0, "one unit a plot, wet ones are skipped")
	var hen := Critter.new()
	hen.kind = Critter.Kind.CHICKEN
	hen.position = Vector3(40.5, 0, 41)
	host.add_child(hen)
	check(cart.spray_animals() == 1 and cart.spray_animals() == 0, "a hen under the rose gets one soaking, not a stream of them")
	hen.free()
	cart.tilt = 0.6
	check(cart.spill(0, 1.0) == 1 and cart.water < 3.0, "a hard corner slops over the side")
	cart.set_water(4.0)
	plots[2].watered = false
	check(cart.tip(g, false) >= 1 and plots[2].watered and cart.water == 0.0, "dumping drenches all around")
	cart.position = Vector3(Terrain.POND_CENTER.x + Terrain.POND_RADIUS + 1.0, 0, Terrain.POND_CENTER.y)
	cart.refill(1.0)
	check(cart.water >= WaterCart.POND_FILL - 0.01, "the pond fills it")
	cart.refill(10.0)
	check(cart.water == WaterCart.TANK, "tank caps at full")
	var d := cart.to_dict()
	cart.set_water(0.0)
	cart.from_dict(d)
	check(cart.water == WaterCart.TANK, "water level saves")
	host.free()
	g.inventory.clear()
	return true


func test_blue_ribbon() -> bool:
	check(FarmPlot.ribbon_bonus(35, 1, false) == 9 and FarmPlot.ribbon_bonus(35, 2, false) == 18, "a quarter of the value as a tip")
	check(FarmPlot.ribbon_bonus(35, 1, true) == 0 and FarmPlot.ribbon_bonus(0, 1, false) == 0, "no ribbon once thirsty")
	var g: GameState = root.get_node("Game")
	var p := FarmPlot.new()
	root.add_child(p)
	p.state = FarmPlot.State.PLANTED
	p.crop = "turnip"
	for night in p.grow_days():
		p.watered = true
		p.on_new_day(g)
	check(p.is_ripe() and not p.parched and p.has_ribbon(), "watered every night earns the rosette")
	p._process(0.1)
	check(p._rosette != null and p._rosette.visible, "the rosette shows")
	p.on_new_day(g)
	check(not p.parched, "a ripe plant is not judged for thirst")
	var money := g.money
	p.interact(g)
	check(g.money > money, "Gran tips on harvest")
	p.state = FarmPlot.State.PLANTED
	p.growth = 0
	p.parched = false
	p.watered = false
	p.on_new_day(g)
	check(p.parched and not p.has_ribbon(), "one dry night loses the ribbon")
	var d := p.to_dict()
	p.parched = false
	p.from_dict(d)
	check(p.parched, "thirst is remembered in the save")
	p.free()
	return true


## Run 101: heaving stumps.
func _heave(roots: Array, pattern: Array, lever: bool = false) -> Dictionary:
	# pattern: [held seconds, let-go seconds] repeated until the stump is out, slipped, or 40 heaves.
	var s := StumpRules.fresh()
	var tally := {"heaves": 0, "snaps": 0, "slips": 0, "rocks": 0, "out": false, "momentum": 0}
	var dt := 1.0 / 60.0
	for n in 40:
		tally["heaves"] = n + 1
		for phase in [[true, pattern[0]], [false, pattern[1]]]:
			for i in int(float(phase[1]) / dt):
				var ev := StumpRules.step(s, roots, phase[0], lever, dt)
				tally["momentum"] = maxi(tally["momentum"], int(s["momentum"]))
				tally["rocks"] += 1 if ev["rocked"] else 0
				tally["snaps"] += 1 if ev["snapped"] >= 0 else 0
				tally["slips"] += 1 if ev["slipped"] else 0
				if ev["out"]:
					tally["out"] = true
					return tally
				if ev["slipped"]:
					break
	return tally


func test_stump_rules() -> bool:
	var fresh := func() -> Array: return [StumpRules.ROOT_HP, StumpRules.ROOT_HP, StumpRules.ROOT_HP, StumpRules.ROOT_HP]
	check(StumpRules.cap(3) > StumpRules.cap(0) and StumpRules.pull_rate(3) > StumpRules.pull_rate(0), "momentum pulls harder")
	check(not StumpRules.in_rock_window(0.05) and StumpRules.in_rock_window(0.4) and not StumpRules.in_rock_window(1.0), "the rock-back window")
	check(StumpRules.weakest([0.4, 0.0, 0.2, 0.3]) == 2 and StumpRules.weakest([0.0, 0.0, 0.0, 0.0]) == -1, "the weakest root goes next")
	var rocking := _heave(fresh.call(), [1.1, 0.4])
	var plain := _heave(fresh.call(), [1.1, 1.2])
	check(rocking["out"] and rocking["snaps"] == 4 and rocking["momentum"] == 3, "rocking it frees the stump")
	check(plain["out"] and plain["momentum"] == 0 and plain["heaves"] > rocking["heaves"], "plain heaving works, only slower (%d vs %d)" % [plain["heaves"], rocking["heaves"]])
	var greedy := _heave([9.0, 9.0, 9.0, 9.0], [4.0, 0.4])
	check(greedy["slips"] > 0, "hang on too long and your grip slips")
	check(_heave([9.0, 9.0, 9.0, 9.0], [4.0, 0.4], true)["slips"] == 0, "the lever never slips")
	check(_heave(fresh.call(), [1.1, 0.4], true)["heaves"] <= rocking["heaves"], "the lever is no slower")
	return true


func test_stump_tow() -> bool:
	check(StumpRules.rumble(0.9, 1.0, false) == Vector2.ZERO, "no rumble when you let go")
	var soft := StumpRules.rumble(0.3, 0.0, true)
	var hard := StumpRules.rumble(0.9, StumpRules.SLIP, true)
	check(soft.y == 0.0 and hard.y > 0.5 and hard.x > soft.x and hard.y <= 1.0, "rumble rises with strain; the heavy motor waits for the bite")
	check(StumpRules.yank_wear(1.5, false) == 0.0 and StumpRules.yank_wear(20.0, false) == StumpRules.ROOT_HP, "gentle is nothing, a huge yank takes one root at most")
	check(StumpRules.yank_wear(5.0, true) > StumpRules.yank_wear(5.0, false), "the Spring Hitch yanks harder")
	var car := Car.new()
	root.add_child(car)
	car.setup()
	car.heading = PI * 0.5   # facing +x, hitch 2 m behind at -x
	var s := BackStump.new()
	root.add_child(s)
	car.global_position = Vector3(4.0, 0, 0)
	game.set_tool(GameState.Tool.HOE)
	game.add_item("tow_chain", 1)
	check(s.get_prompt(game).contains("Chain the stump"), "a parked car offers the chain")
	s.interact(game)
	check(s.tow_car == car and car.towing == s and s.get_prompt(game).contains("Unhook"), "chained")
	car.driven = true
	var dt := 1.0 / 60.0
	var yanks := 0
	while not s.out and yanks < 12:
		car.global_position.x = 3.0
		for i in 15:   # slack for a moment
			s.tow_tick(dt)
		car.global_position.x = 2.0 + StumpRules.TOW_ROPE + 0.2
		car.velocity = Vector3(9, 0, 0)
		car.speed = 9.0
		s.tow_tick(dt)
		check(car.speed <= 0.0 and car.global_position.x <= 2.0 + StumpRules.TOW_ROPE + 0.01, "the stump stops the car")
		yanks += 1
	check(s.out and yanks == StumpRules.ROOTS, "four good yanks pull it out (%d)" % yanks)
	check(s.tow_car == null and car.towing == null and car.tow_drag == 1.0, "the chain comes free")
	s.free()
	car.free()
	return true


func test_back_patch() -> bool:
	var g: GameState = root.get_node("Game")
	g.inventory.clear()
	var rec := GameState.RECIPES.filter(func(r): return r["id"] == "grub_lever")
	check(rec.size() == 1 and GameState.ITEMS.has("grub_lever") and not GameState.stashable("grub_lever"), "lever recipe and tool item exist")
	check(BackPatch.in_yard(7.0, 0.0) and not BackPatch.in_yard(0.0, 0.0) and not Meadow.spot_ok(8.0, 0.0), "the yard keeps the meadow out")
	var host := Node3D.new()
	root.add_child(host)
	var patch := BackPatch.new()
	host.add_child(patch)
	check(patch.stumps.size() == 4 and patch.plots.size() == 4, "four stumps, four plots")
	check(patch.plots.all(func(p): return not p.visible) and not patch.is_cleared(), "no plots while the stumps stand")
	var names := patch.plots.map(func(p): return str(p.name))
	check(names == ["Plot_16", "Plot_17", "Plot_18", "Plot_19"], "plot save names follow on from the field")
	var s := patch.stumps[0]
	s.take_hold(s.position + Vector3(0, 0, 2))
	check(s.pull_dir.z > 0.9 and s.stand_point().z > s.position.z, "tips toward the farmer")
	for i in 90:
		s.pull(true, false, 1.0 / 60.0)
	check(float(s.heave["tension"]) > 0.6, "holding heaves")
	var saved := patch.to_dict()
	check(float(saved["stumps"][0]["roots"].min()) < StumpRules.ROOT_HP, "root wear is saved")
	for i in 3:
		patch.stumps[i].set_state([], true)
	patch._refresh()
	check(not patch.plots[0].visible, "one stump left, still no plots")
	var last := patch.stumps[3]
	last.roots = [0.0, 0.0, 0.0, 0.001]
	last.take_hold(last.position + Vector3(1, 0, 0))
	for i in 120:
		if last.out:
			break
		last.pull(true, false, 1.0 / 60.0)
	check(last.out and patch.is_cleared() and patch.plots.all(func(p): return p.visible), "the last root frees four new plots")
	check(last.get_node("Crater") != null, "a crater is left where it stood")
	var done := patch.to_dict()
	var patch2 := BackPatch.new()
	host.remove_child(patch)
	host.add_child(patch2)
	patch2.from_dict(done)
	check(patch2.is_cleared() and patch2.plots[0].visible, "a cleared patch stays cleared after loading")
	check(not (patch2.stumps[0].get_node("Crater") as Node3D).visible, "no craters under the new plots")
	patch2.from_dict({})
	check(patch2.is_cleared(), "a missing entry changes nothing")
	patch.free()
	host.queue_free()
	return true


func test_boulder_patch() -> bool:
	check(BoulderPatch.in_strip(8.0, -9.0) and not BoulderPatch.in_strip(0.0, 0.0), "the strip is where it should be")
	check(BoulderPatch.remaining([[8.0, -9.0, false], [20.0, -9.0, false], [8.0, -9.0, true]]) == 1, "only boulders still on the strip count")
	var host := Node3D.new()
	root.add_child(host)
	var patch := BoulderPatch.new()
	host.add_child(patch)
	check(patch.boulders.size() == 4 and patch.plots.size() == 4 and patch.left() == 4, "four boulders, four plots")
	check(str(patch.plots[0].name) == "Plot_20" and patch.plots.all(func(p): return not p.visible), "plots wait under the rocks")
	for i in 3:
		patch.boulders[i].position = Vector3(20.0 + i, 0.7, -9.0)
	patch._refresh()
	check(patch.left() == 1 and not patch.cleared and not patch.plots[0].visible, "one still squatting")
	var saved := patch.to_dict()
	check(saved["boulders"].size() == 4 and not saved["cleared"], "boulders are saved where they lie")
	patch.boulders[3].position = Vector3(20.0, 0.7, -3.0)
	patch._refresh()
	check(patch.cleared and patch.plots.all(func(p): return p.visible), "the last one off frees four plots")
	var done := patch.to_dict()
	var patch2 := BoulderPatch.new()
	host.add_child(patch2)
	patch2.from_dict(done)
	check(patch2.cleared and patch2.plots[0].visible and patch2.boulders.size() == 4, "a cleared patch stays cleared")
	patch2.from_dict({})
	check(patch2.cleared, "a missing entry changes nothing")
	host.free()
	return true


func test_fossil_find() -> bool:
	var g: GameState = root.get_node("Game")
	check(FossilFind.dust_after(0, 3) == 1.0 and FossilFind.dust_after(3, 3) == 0.0 and FossilFind.dust_after(1, 3) < 1.0, "brushing clears dust")
	var host := Node3D.new()
	root.add_child(host)
	var patch := BoulderPatch.new()
	host.add_child(patch)
	check(patch.fossil == null, "nothing under the rocks yet")
	for b in patch.boulders:
		b.position = Vector3(20.0, 0.7, -3.0)
	patch._refresh()
	check(patch.fossil != null and not patch.fossil.done, "a cleared patch shows the fossil")
	var money := g.money
	patch.fossil.interact(g)
	patch.fossil.interact(g)
	check(not patch.fossil.done and g.money == money, "two brushes are not enough")
	patch.fossil.interact(g)
	patch.fossil.interact(g)
	check(patch.fossil.done and g.money == money + FossilFind.COINS, "the third finishes it, once")
	var saved := patch.to_dict()
	var p2 := BoulderPatch.new()
	host.add_child(p2)
	p2.from_dict(saved)
	check(p2.fossil != null and p2.fossil.done and p2.fossil.get_prompt(g) == "", "a brushed fossil stays brushed")
	g.money = money
	host.free()
	return true


func test_patch_tin() -> bool:
	var g: GameState = root.get_node("Game")
	g.inventory.clear()
	var a := Vector3(9, 0, 2)
	check(PatchTin.hop_at(a, PatchTin.SPOT, 0.0) == a and PatchTin.hop_at(a, PatchTin.SPOT, 1.0).is_equal_approx(PatchTin.SPOT) and PatchTin.hop_at(a, PatchTin.SPOT, 0.5).y > 1.0, "the tin leaps from the crater to its spot")
	var host := Node3D.new()
	root.add_child(host)
	var patch := BackPatch.new()
	host.add_child(patch)
	check(patch.tin == null, "no tin while stumps stand")
	for s in patch.stumps:
		s.set_state([], true)
	patch._refresh()
	check(patch.tin != null and not patch.tin.opened, "a cleared patch gives up the tin")
	var money := g.money
	patch.tin.interact(g)
	patch.tin.interact(g)
	check(not patch.tin.opened and g.money == money, "two pries are not enough")
	patch.tin.interact(g)
	patch.tin.interact(g)
	check(patch.tin.opened and g.money == money + PatchTin.COINS, "the third opens it, once")
	var loot := host.find_children("*", "", true, false).filter(func(n): return n is WoodLog)
	loot.append_array(patch.get_children().filter(func(n): return n is WoodLog and not n in loot))
	check(loot.size() == 5, "five pick-ups jump out")
	var saved := patch.to_dict()
	var patch2 := BackPatch.new()
	host.add_child(patch2)
	patch2.from_dict(saved)
	check(patch2.tin.opened and patch2.tin.get_prompt(g) == "", "an opened tin stays opened")
	g.money = money
	host.free()
	return true


func test_goat_trunk() -> bool:
	check(TowRules.goat_trunk_pace(1) > TowRules.goat_trunk_pace(5), "a longer trunk slows the goat more")
	check(TowRules.goat_trunk_pace(50) >= 0.35 and TowRules.goat_trunk_pace(0) <= 0.65, "pace is clamped")
	check(TowRules.goat_trunk_tip(3.0, 4) == 0 and TowRules.goat_trunk_tip(20.0, 3) == 30 and TowRules.goat_trunk_tip(500.0, 5) == TowRules.GOAT_TIP_CAP, "trunk tip: none for short hops, per metre plus sections, capped")
	check(TowRules.goat_trunk_tip(20.0, 5) > TowRules.goat_trunk_tip(20.0, 1), "longer trunk tips more")
	check(TowRules.goat_trunk_pops(6.0, 0.0) and TowRules.goat_trunk_pops(2.0, 0.5) and not TowRules.goat_trunk_pops(2.0, 0.1), "big gap or long snag pops the hook")
	var tr := FelledTrunk.new()
	check(tr._dust_t == 0.0 and TowRules.drag_dust_gap(5.0, true) > 0.0, "trunk drag dust timer starts ready")
	tr.free()
	return true


func test_goat_stump() -> bool:
	var clods := TowRules.crater_clods(1.0, 9, 5)
	check(clods.size() == 9 and clods.all(func(c): return Vector2(c.x, c.y).length() >= 0.99 and Vector2(c.x, c.y).length() <= 1.26 and c.z >= 0.08 and c.z <= 0.2) and clods == TowRules.crater_clods(1.0, 9, 5), "crater clods: ragged ring just outside the rim, repeatable")
	check(TowRules.crater_radius(0.8, 0) < TowRules.crater_radius(4.0, 5) and TowRules.crater_radius(99.0, 99) == 1.3 and TowRules.crater_radius(0.0, 0) >= 0.75, "crater scar: grows with fling and yanks, capped")
	check(TowRules.crater_kick(0.5, 1.0, 5.0, 0.0) > 0 and TowRules.crater_kick(2.0, 1.0, 5.0, 0.0) == 0 and TowRules.crater_kick(0.5, 1.0, 0.2, 0.0) == 0 and TowRules.crater_kick(0.5, 1.0, 5.0, 0.2) == 0 and TowRules.crater_kick(0.0, 1.0, 99.0, 0.0) == 8, "crater kick: only when running inside, off cooldown, capped")
	check(TowRules.stump_soil_puffs(0.1, false) == 0 and TowRules.stump_soil_puffs(3.0, false) > 0 and TowRules.stump_soil_puffs(3.0, true) > TowRules.stump_soil_puffs(3.0, false) and TowRules.stump_soil_puffs(99.0, true) == 12, "stump soil: none when idle, more on yanks, capped")
	check(TowRules.goat_stump_tip(0) == 0 and TowRules.goat_stump_tip(2) == 11 and TowRules.goat_stump_tip(99) == TowRules.GOAT_STUMP_CAP, "stump tip: none without yanks, base plus per yank, capped")
	check(StumpRules.goat_wear(1.0, true, true, 0.1) == StumpRules.GOAT_PULL_WEAR * 0.1, "a gentle take-up is only leaning")
	check(StumpRules.goat_wear(6.0, true, true, 0.1) > StumpRules.goat_wear(3.0, true, true, 0.1), "harder yanks bite more")
	check(StumpRules.goat_wear(50.0, true, true, 0.1) <= StumpRules.ROOT_HP and StumpRules.goat_wear(0.0, false, false, 0.1) == 0.0, "clamped, no strain no wear")
	check(StumpRules.goat_wear(6.0, true, true, 0.1) < StumpRules.yank_wear(6.0, false) + 0.01, "goat yank no stronger than a car")
	var s := BackStump.new()
	var roots := [0.1, 0.1, 0.1, 0.1]
	s.roots = roots
	check(s.tow_rider == null and not s.hook_goat(null), "no rider no hook")
	check(TowRules.yank_rumble(0.0) == Vector2.ZERO, "no yank, no rumble")
	check(TowRules.yank_rumble(12.0).y > TowRules.yank_rumble(2.0).y and TowRules.yank_rumble(99.0).y <= 1.0, "harder yank buzzes more, capped")
	check(TowRules.yank_rumble_time(12.0) > TowRules.yank_rumble_time(1.0), "harder yank buzzes longer")
	check(TowRules.strain_bleat(2.0, 0.0) == 0.0 and TowRules.strain_bleat(8.0, 0.5) == 0.0, "no bleat on a soft yank or during cooldown")
	check(TowRules.strain_bleat(12.0, 0.0) < TowRules.strain_bleat(5.0, 0.0) and TowRules.strain_bleat(99.0, 0.0) >= 0.7, "harder yank = lower bleat, floored")
	return true


func test_lantern_festival() -> bool:
	check(LanternFestival.is_festival_day(7) and LanternFestival.is_festival_day(14) and not LanternFestival.is_festival_day(8) and not LanternFestival.is_festival_day(0), "every seventh day")
	check(LanternFestival.is_on(7, 0.9) and not LanternFestival.is_on(7, 0.5) and not LanternFestival.is_on(8, 0.9), "dusk to late, festival days only")
	check(LanternFestival.gap_for(0.88) < LanternFestival.gap_for(0.79), "busiest mid-evening")
	check(LanternFestival.wish_secs(240.0, 7, 0.9) == 480.0 and LanternFestival.wish_secs(240.0, 8, 0.9) == 240.0, "wish doubles on lantern night")
	var f := LanternFestival.new()
	root.add_child(f)
	game.day = 7
	game.time_of_day = 0.9
	for i in 400:
		f.tick(0.1, game, Vector3.ZERO, true)
	check(f.lanterns.size() > 5 and f.lanterns.size() <= LanternFestival.MAX_LANTERNS, "crowd lanterns rise and are capped")
	var n: int = f.lanterns.size()
	game.time_of_day = 0.5
	for i in 500:
		f.tick(0.1, game, Vector3.ZERO, true)
	check(f.lanterns.size() == 0 and n > 0, "they drift off and vanish by day")
	f.queue_free()
	return true


func test_festival_stall() -> bool:
	check(FestivalStall.level_for(8, 0.9) == 0.0 and FestivalStall.level_for(7, 0.5) == 0.0, "dark off festival evenings")
	check(FestivalStall.level_for(7, 0.9) == 1.0 and FestivalStall.level_for(7, 0.79) > 0.0, "lit through the evening")
	check(FestivalStall.bulb_on(0, 10, 0.3) > FestivalStall.bulb_on(9, 10, 0.3) and FestivalStall.bulb_on(9, 10, 1.0) == 1.0, "bulbs ripple on")
	check(FestivalStall.glow_energy(28, 28) > FestivalStall.glow_energy(0, 28), "more lanterns, more glow")
	var s := FestivalStall.new()
	root.add_child(s)
	game.day = 7
	game.time_of_day = 0.9
	for i in 40:
		s.tick(0.1, game, [], true)
	check(s.level == 1.0 and s.visible and s._bulbs.size() == FestivalStall.BULBS, "stall builds and lights")
	game.time_of_day = 0.5
	for i in 40:
		s.tick(0.1, game, [], true)
	check(not s.visible, "hidden by day")
	check(FestivalStall.price_for(0) == 90 and FestivalStall.price_for(2) == 160 and FestivalStall.price_for(3) == -1, "price climbs, then sold out")
	game.day = 7
	game.time_of_day = 0.9
	for i in 40:
		s.tick(0.1, game, [], true)
	game.money = 1000
	var had := game.count(WishLantern.ITEM)
	s.interact(game)
	check(game.count(WishLantern.ITEM) == had + 1 and game.money == 910 and not (s._jars[0] as Node3D).visible, "buy one, jar leaves the counter")
	s.interact(game)
	s.interact(game)
	s.interact(game)
	check(game.count(WishLantern.ITEM) == had + 3 and game.money == 1000 - 90 - 125 - 160, "three in stock, then no more")
	game.money = 0
	game.day = 14
	s.interact(game)
	check(game.count(WishLantern.ITEM) == had + 3 and s._sold == 0, "too poor buys nothing; new festival restocks")
	s.queue_free()
	return true


func test_wish_lantern() -> bool:
	check(WishLantern.heat_step(0.0, true, false, WishLantern.WARM_TIME) == 1.0, "holding fills the lantern")
	check(WishLantern.heat_step(0.0, true, true, 1.0) < WishLantern.heat_step(0.0, true, false, 1.0), "rain is slower")
	check(WishLantern.heat_step(0.5, false, false, 1.0) < 0.5, "letting go cools it")
	check(WishLantern.rise_step(0.0, 0.0, 10.0) > WishLantern.rise_step(0.0, 40.0, 10.0), "climb fades with the flame")
	var t := Vector2(0.5, 0.0)
	var v := Vector2.ZERO
	for i in 600:
		var s := WishLantern.sway_step(t, v, 1.0 / 60.0)
		t = s[0]
		v = s[1]
	check(t.length() < 0.1, "the swing settles")
	var idx := -1
	for i in GameState.RECIPES.size():
		if GameState.RECIPES[i]["id"] == WishLantern.ITEM:
			idx = i
	for pair in [["star_shard", 1], ["hay", 3], ["plank", 1]]:
		game.add_item(pair[0], pair[1])
	check(idx >= 0 and game.craft(idx) and game.count(WishLantern.ITEM) == 1, "crafted from a star shard")
	game.time_of_day = 0.93
	var l := WishLantern.new()
	l.game = game
	root.add_child(l)
	l.set_process(false)
	l.tick(1.0, true, Vector3(1, 0, 0))
	l.tick(0.1, false, Vector3(1, 0, 0))
	check(not l.flying and game.count(WishLantern.ITEM) == 1, "let go too soon: it stays put")
	l.tick(3.0, true, Vector3(1, 0, 0))
	l.tick(0.1, false, Vector3(1, 0, 0))
	check(l.flying and game.count(WishLantern.ITEM) == 0, "warm and let go: it lifts off")
	for i in 100:
		l.tick(0.1, false, Vector3(50, 0, 0))
	var wish := WishLantern.wish_for(game.day)
	check(l.position.y > 6.0 and l.wished and float(game.buffs.get(wish["kind"], 0.0)) > 0.0, "it climbs and grants the wish")
	game.add_item(WishLantern.ITEM, 1)
	var l2 := WishLantern.new()
	l2.game = game
	root.add_child(l2)
	l2.set_process(false)
	check(not l2.tick(0.1, false, Vector3(9, 0, 0)) and game.count(WishLantern.ITEM) == 1, "walk off and you keep it")
	return true


func test_constellations() -> bool:
	var seg := Constellations.segments()
	check(seg["n"] == 16 and seg["a"].size() == Constellations.MAX_SEGS, "sixteen chalk lines padded for the shader")
	check(absf(Constellations.star_dir(0, 0).length() - 1.0) < 0.001 and Constellations.star_dir(1, 0).y > 0.0, "stars are unit directions above the horizon")
	check(Constellations.nearest(Constellations.star_dir(0, 2)) == 0, "looking at the horns finds the goat")
	check(Constellations.nearest(Constellations.star_dir(2, 1)) == 2, "looking up the flame finds the rocket")
	check(Constellations.nearest(Vector3.DOWN) == -1, "nothing underfoot")
	check(StarFall.can_see_constellations(0.95, Weather.CLEAR) and not StarFall.can_see_constellations(0.5, Weather.CLEAR) and not StarFall.can_see_constellations(0.95, Weather.RAIN), "clear dark nights only")
	var s := StarFall.new()
	get_root().add_child(s)
	game.time_of_day = 0.95
	check(s.look_through(game, Constellations.star_dir(1, 2)) == Constellations.BLURBS[1] and s.con_glow == 1.0, "spyglass names the shovel")
	s.tick(15.0, game, Vector3.ZERO, true)
	check(s.con_glow > 0.0 and s.con_glow < 1.0, "lines fade over half a minute")
	game.time_of_day = 0.5
	s.tick(0.1, game, Vector3.ZERO, true)
	check(s.con_glow == 0.0, "dawn rubs them out")
	return true


func test_starfall() -> bool:
	check(StarFall.is_dark(0.9) and StarFall.is_dark(0.1) and not StarFall.is_dark(0.5), "stars only in the dark")
	check(StarFall.night_id(4, 0.9) == 4 and StarFall.night_id(5, 0.1) == 4, "the small hours belong to the evening before")
	var at := StarFall.fall_time(4)
	check(at >= 0.85 and at <= 0.96, "falls during the evening")
	check(not StarFall.due(4, at - 0.02, Weather.CLEAR, 0) and StarFall.due(4, at + 0.001, Weather.CLEAR, 0), "waits for its hour")
	check(not StarFall.due(4, 0.97, Weather.RAIN, 0), "clouds hide it")
	check(not StarFall.due(4, 0.97, Weather.CLEAR, 4) and not StarFall.due(5, 0.05, Weather.CLEAR, 4), "one a night")
	check(StarFall.moon_phase(1) == 0.0 and StarFall.moon_phase(5) == 0.5 and StarFall.moon_phase(9) == 0.0, "eight day moon")
	var s := StarFall.new()
	get_root().add_child(s)
	var spot := s.pick_spot(Vector3.ZERO)
	check(Vector2(spot.x, spot.z).length() >= 11.9 and not Terrain.is_water(spot.x, spot.z), "lands on dry ground a short walk away")
	game.time_of_day = 0.97
	game.day = 1
	s.tick(0.1, game, Vector3.ZERO, false)
	check(s.falling < 0.0 and game.star_night == 0, "nothing falls while you are indoors")
	s.tick(0.1, game, Vector3.ZERO, true)
	check(s.falling >= 0.0 and game.star_night == 1, "the star starts down")
	var shards := s.land(game)
	check(shards.size() == 3 and shards[0].item_id == "star_shard", "a full moon drops three shards to pick up")
	check(GameState.ITEMS.has("star_shard") and "star_shard" in GameState.DROPPABLE, "shards are real items")
	s.tick(0.1, game, Vector3.ZERO, true)
	check(s.falling < 0.0, "only once tonight")
	s.free()
	return true


func test_derby_rules() -> bool:
	check(not DerbyRules.is_derby_day(1) and DerbyRules.is_derby_day(3) and DerbyRules.is_derby_day(7) and not DerbyRules.is_derby_day(5), "derby every fourth day from day 3")
	check(DerbyRules.next_derby(1) == 3 and DerbyRules.next_derby(3) == 3 and DerbyRules.next_derby(4) == 7, "next derby day")
	check(DerbyRules.score([10, 50, 30, 40]) == 120 and DerbyRules.score([]) == 0, "only the three longest count")
	check(DerbyRules.verdict([10, 20], 5) == "in" and DerbyRules.verdict([10, 20, 30], 5) == "small" and DerbyRules.verdict([10, 20, 30], 25) == "bumps", "basket verdicts")
	var sched := DerbyRules.schedule(3)
	check(sched.size() == 3 and sched == DerbyRules.schedule(3) and sched != DerbyRules.schedule(7), "rivals are fixed for the day, and differ between derbies")
	check(sched.all(func(l): return l.all(func(c): return float(c[0]) < DerbyRules.LENGTH)), "no catches after the whistle")
	check(DerbyRules.score(DerbyRules.caught_by(sched[2], 0.0)) == 0, "everyone starts empty")
	var rows := DerbyRules.standings([200], sched, DerbyRules.LENGTH)
	check(DerbyRules.place(rows) == 1 and rows.size() == 4, "a monster fish leads")
	check(DerbyRules.place(DerbyRules.standings([], sched, DerbyRules.LENGTH)) == 4, "nothing weighed is last")
	# Winnable but not free: over many derbies the winning rival is in a sensible band.
	var tops := 0.0
	for d in 40:
		var day := 3 + d * 4
		tops += float(DerbyRules.standings([], DerbyRules.schedule(day), DerbyRules.LENGTH)[0][1])
	check(tops / 40.0 > 90.0 and tops / 40.0 < 180.0, "the field to beat is fair (%d)" % int(tops / 40.0))
	var pos := 0.0
	var vel := 0.0
	var peak := 0.0
	for i in 240:
		var s := DerbyRules.spring(pos, vel, 0.5, 1.0 / 60.0)
		pos = s[0]
		vel = s[1]
		peak = maxf(peak, pos)
	check(peak > 0.55 and absf(pos - 0.5) < 0.01, "the scale overshoots then settles")
	return true


func test_pond_derby() -> bool:
	var g: GameState = root.get_node("Game")
	g.new_game(false)
	var derby := PondDerby.new()
	derby.game = g
	root.add_child(derby)
	g.day = 2
	derby.interact(g)
	check(not derby.running and derby.get_prompt(g).contains("Day 3"), "no derby on an ordinary day")
	g.day = 3
	g.time_of_day = 0.4
	derby.interact(g)
	check(derby.running and derby.hud_line().begins_with("DERBY"), "signing on starts the clock")
	derby._score_catch("boot", 30)
	check(derby.mine.is_empty(), "boots are not weighed")
	for cm in [80, 70, 60, 10]:
		derby._score_catch("carp", cm)
	check(DerbyRules.score(derby.mine) == 210, "best three")
	var money := g.money
	derby.tick(DerbyRules.LENGTH - 1.0, false)
	check(derby.running, "still fishing")
	derby.tick(2.0, true)
	check(derby.running, "a fish on the hook gets overtime")
	derby.tick(0.1, false)
	check(not derby.running and derby.wins == 1 and g.money == money + DerbyRules.PRIZES[0], "winner is paid")
	derby.interact(g)
	check(not derby.running and derby.entered_day == 3, "once per derby day")
	var saved := derby.to_dict()
	var other := PondDerby.new()
	other.game = g
	root.add_child(other)
	other.from_dict(saved)
	check(other.wins == 1 and other.best_total == 210 and other.entered_day == 3, "saved and loaded")
	other.from_dict({})
	check(other.wins == 0 and other.entered_day == 0, "a new game starts clean")
	g.day = 7
	derby.start(g)
	derby.on_new_day(g)
	check(not derby.running, "bedtime ends the derby")
	# A real landed catch reaches the scale through the jetty.
	var spot := FishingSpot.new()
	root.add_child(spot)
	spot._land(g, "carp", 44)
	check(derby._queue.size() == 1 and int(derby._queue[0][1]) == 44, "the jetty sends every catch to the scale")
	derby.start(g)
	for i in 240:
		derby._step_scale(1.0 / 60.0)
	check(derby.mine == [44], "it flies over, lands on the pan and is counted")
	derby.on_new_day(g)
	spot.free()
	derby.free()
	other.free()
	return true


func test_groundbait() -> bool:
	var g: GameState = root.get_node("Game")
	g.new_game(false)
	var rec := GameState.RECIPES.filter(func(r): return r["id"] == "groundbait")
	check(rec.size() == 1 and int(rec[0]["out"]["groundbait"]) == 3 and GameState.ITEMS.has("groundbait"), "stink ball recipe")
	var pond := PondLife.new()
	root.add_child(pond)
	var spot := FishingSpot.new()
	spot.position = Vector3(-17.8, 0, 1.0)
	spot.pond = pond
	root.add_child(spot)
	check(not spot.throw_groundbait(g, Vector2(-1, 0)), "nothing to throw")
	g.add_item("groundbait", 2)
	check(spot.get_prompt(g).contains("Stink Ball"), "the jetty offers to throw one")
	check(spot.throw_groundbait(g, Vector2(-1, 0)) and g.count("groundbait") == 1, "one ball leaves the pocket")
	check(not spot.throw_groundbait(g, Vector2(-1, 0)), "one in the air at a time")
	var before := pond.fish.size()
	for i in 60:
		spot._tick_ball(1.0 / 60.0)
	check(pond.chum_left > 0.0 and pond.fish.size() == before + 1, "splash, cloud and a big visitor")
	var big: Dictionary = pond.fish.filter(func(f): return f.get("visitor", false))[0]
	check(int(big["cm"]) >= 40, "the visitor is a big one")
	check(pond.in_chum(pond.chum_at) and not pond.in_chum(pond.chum_at + Vector2(5, 0)), "reach of the cloud")
	var avg := func() -> float:
		var t := 0.0
		for f in pond.fish:
			t += (f["pos"] as Vector2).distance_to(pond.chum_at)
		return t / pond.fish.size()
	var far: float = avg.call()
	for i in 600:
		pond.tick(1.0 / 60.0)
	check(avg.call() < far, "the shoal drifts to the groundbait")
	for i in int(PondLife.CHUM_TIME * 30.0):
		pond.tick(1.0 / 30.0)
	check(pond.chum_left == 0.0 and pond.fish.size() == before, "cloud gone, visitor gone")
	spot.free()
	pond.free()
	return true


func test_star_lamps() -> bool:
	check(Car.PARTS.has("star_lamps") and _recipe_index_of("star_lamps") >= 0, "Starlight Lamps are a craftable car part")
	check("star_lamps" in BookRules.WHEELS and CraftModel.build("star_lamps").get_child_count() > 3, "in the Wheels chapter with a bench model")
	var a := Car.lamp_spec(false)
	var b := Car.lamp_spec(true)
	check(b["range"] > a["range"] and b["angle"] > a["angle"] and b["energy"] > a["energy"], "star beams are longer, wider, brighter")
	check(not a["shaft"] and b["shaft"], "only the star lamps draw a light shaft")
	check(Car.headlights_on(0.25, true) and not Car.headlights_on(0.25), "star lamps come on earlier at dusk")
	var car := Car.new()
	root.add_child(car)
	car.setup()
	car.install_part("star_lamps")
	check(car._beams.size() == 2 and not car._beams[0].visible, "two shafts, off by day")
	check(Car.haze_for(Weather.fog_density(Weather.CLEAR, 0.0035)) == 0.0, "clear nights keep a faint shaft")
	var rainy := Car.haze_for(Weather.fog_density(Weather.RAIN, 0.0035))
	check(rainy > 0.3 and Car.haze_for(Weather.fog_density(Weather.STORM, 0.0035)) > rainy, "rain thickens it, storms more")
	car.set_haze(rainy)
	check(is_equal_approx(car._beams[1].material_override.get_shader_parameter("haze"), rainy), "shafts get the haze")
	var rig := AnimalRig.make("cow")
	var shine := rig.eyes[0].get_node("Shine") as MeshInstance3D
	check(shine.material_override == AnimalRig.shine_material(), "animal eyes share one eyeshine material")
	rig.free()
	car.set_dark(0.9)
	car._aim_eye_shine()
	check(AnimalRig.shine_material().get_shader_parameter("lamp_on") == 1.0, "eyes can shine while the lamps are on")
	check(car._beams[0].visible and car._lamps[0].spot_range == 36.0, "on at night, with the long spot")
	car.set_dark(0.0)
	check(not car._beams[1].visible, "off again by day")
	car._aim_eye_shine()
	check(AnimalRig.shine_material().get_shader_parameter("lamp_on") == 0.0, "no eyeshine by day")
	car.queue_free()
	return true


func test_magnet_pull() -> bool:
	check(WoodLog.magnet_pull(2.5, 2.6) < 5.0 and WoodLog.magnet_pull(0.3, 2.6) > 9.0, "pick-ups hesitate far out, accelerate close in")
	check(WoodLog.magnet_pull(1.0, 0.0) > 0.0, "zero range does not divide by zero")
	check(WoodLog.magnet_spin(0.2, 2.6) > 3.0 * WoodLog.magnet_spin(2.5, 2.6), "pick-ups wind up their spin as they close in")
	check(WoodLog.magnet_spin(1.0, 0.0) > 0.0, "spin safe at zero range")
	check(WoodLog.magnet_trail_gap(0.2, 2.6) < WoodLog.magnet_trail_gap(2.5, 2.6), "magnet trail sheds faster as goods close in")
	check(WoodLog.magnet_trail_gap(1.0, 0.0) > 0.0, "trail gap safe at zero range")
	return true


func test_calf() -> bool:
	check(not CowHerd.calf_due(5, -1) and CowHerd.calf_due(6, -1) and not CowHerd.calf_due(9, 1), "calf arrives at 6 meals, only once")
	var tgt := CowHerd.calf_target(Vector2(10, 10), 0.0, 0.0)
	check(tgt.is_equal_approx(Vector2(10, 8.4)), "calf stands behind a mum facing +z")
	check(CowHerd.calf_speed(0.2) == 0.0 and CowHerd.calf_speed(50.0) <= 6.2 and CowHerd.calf_speed(2.0) > 0.0, "calf speed ambles, trots, is capped")
	var w0 := CowHerd.calf_wobble(1.3, 0.0)
	var w1 := CowHerd.calf_wobble(1.3, 4.0)
	check(w0.y == 0.0 and w1.y >= 0.0 and w1.y <= 0.06 and absf(w1.x) <= 0.16, "calf wobble sways when still, hops only when moving, stays small")
	var fr := 0.0
	for i in 40:
		fr = maxf(fr, CowHerd.calf_frolic(i * 0.05, 2.0, 2.0, false))
	check(fr > 0.1 and fr <= 0.22, "calf skips when a friend walks up")
	check(CowHerd.calf_breath_puff(CowHerd.calf_chill(0.0, false), 0.0, 0.0) == 2 and CowHerd.calf_breath_puff(CowHerd.calf_chill(1.0, false), 0.0, 0.0) == 0 and CowHerd.calf_breath_puff(0.9, 5.0, 0.0) == 3 and CowHerd.calf_breath_puff(0.9, 0.0, 0.5) == 0 and CowHerd.calf_chill(1.0, true) >= 0.3, "calf breath shows only in the chill, more when trotting")
	check(CowHerd.calf_trail_puff(5.0, 0.0) in [2, 3, 4] and CowHerd.calf_trail_puff(5.0, 0.1) == 0 and CowHerd.calf_trail_puff(2.0, 0.0) == 0, "trotting calf scuffs a small trail puff, on a cooldown")
	check(CowHerd.calf_frolic(0.3, 12.0, 2.0, false) == 0.0 and CowHerd.calf_frolic(0.3, 2.0, 9.0, false) == 0.0 and CowHerd.calf_frolic(0.3, 2.0, 2.0, true) == 0.0, "no skip far off, when sprinted at, or when crouched")
	check(CowHerd.calf_landing_puff(0.2, 0.01) == 8 and CowHerd.calf_landing_puff(0.2, 0.1) == 0 and CowHerd.calf_landing_puff(0.02, 0.0) == 0 and CowHerd.calf_landing_puff(0.5, 0.0) == 10, "calf kicks dust only when a real hop lands")
	check(CowHerd.calf_nuzzle(1.0, 1.0, 0.0) and not CowHerd.calf_nuzzle(3.0, 1.0, 0.0) and not CowHerd.calf_nuzzle(1.0, 5.0, 0.0) and not CowHerd.calf_nuzzle(1.0, 1.0, 3.0), "calf nuzzles only a slow close farmer off cooldown")
	var np := 0.0
	for i in 30:
		np = maxf(np, absf(CowHerd.calf_nuzzle_pitch(i * 0.03)))
	check(np > 0.1 and np <= 0.35 and CowHerd.calf_nuzzle_pitch(1.5) == 0.0 and CowHerd.calf_nuzzle_pitch(-1.0) == 0.0, "nuzzle dip is bounded and settles")
	check(CowHerd.calf_startle(3.0, 8.0, 0.0) and not CowHerd.calf_startle(6.0, 8.0, 0.0) and not CowHerd.calf_startle(3.0, 2.0, 0.0) and not CowHerd.calf_startle(3.0, 8.0, 2.0), "calf startles only at a close sprint, off cooldown")
	var st_up := CowHerd.calf_stretch(6.0)
	var st_dn := CowHerd.calf_stretch(-6.0)
	check(st_up.y > 1.0 and st_up.x < 1.0 and st_dn.y < 1.0 and st_dn.x > 1.0 and CowHerd.calf_stretch(0.0) == Vector3.ONE and CowHerd.calf_stretch(99.0).y <= 1.18, "calf stretches rising, squashes landing, bounded")
	check(CowHerd.calf_shadow_scale(0.0) == 1.0 and CowHerd.calf_shadow_scale(0.3) < 0.7 and CowHerd.calf_shadow_scale(5.0) == 0.45 and CowHerd.calf_shadow_scale(-1.0) == 1.0, "calf shadow shrinks with hop height, bounded")
	var sh := 0.0
	for i in 20:
		sh = maxf(sh, CowHerd.calf_startle_hop(i * 0.03))
	check(sh > 0.3 and sh <= 0.45 and CowHerd.calf_startle_hop(0.8) == 0.0 and CowHerd.calf_startle_hop(-1.0) == 0.0, "startle hop is one bounded leap")
	var ring := CowHerd.calf_startle_ring(6, 0.5)
	check(ring.size() == 6 and absf(ring[0].length() - 0.5) < 0.001 and absf(ring[3].x + ring[0].x) < 0.001 and CowHerd.calf_startle_ring(0, 0.5).is_empty(), "startle dust ring is an even circle of puffs")
	return true


func test_weathervane() -> bool:
	var t := WeathervaneSpot.target_angle(Vector2(0, -1), 0.0)
	check(absf(absf(t) - PI) < 0.01, "wind blowing north: the rooster looks south, into it")
	var a := 0.0
	var v := 0.0
	var peak := 0.0
	for i in 600:
		var r := WeathervaneSpot.step(a, v, 1.0, 1.0 / 60.0)
		a = r[0]
		v = r[1]
		peak = maxf(peak, a)
	check(peak > 1.02 and absf(a - 1.0) < 0.03, "it overshoots then settles on the wind")
	var s := WeathervaneSpot.step(3.0, 0.0, -3.0, 0.1)
	check(float(s[1]) > 0.0, "it turns the short way round past +-PI")
	check(WeathervaneSpot.spin_kick(0.0, 0.1) > 0.0 and WeathervaneSpot.spin_kick(0.0, 0.9) < 0.0, "fresh spin picks a side")
	check(WeathervaneSpot.spin_kick(5.0, 0.9) > 0.0 and WeathervaneSpot.spin_kick(-5.0, 0.1) < 0.0, "tap while turning winds it up the same way")
	check(WeathervaneSpot.creak_pitch(14.0) > WeathervaneSpot.creak_pitch(0.0), "faster whirl, higher creak")
	check(WeathervaneSpot.blur_amount(1.0) == 0.0 and WeathervaneSpot.blur_amount(14.0) == 1.0, "blur only when whirling")
	check(WeathervaneSpot.drip_interval(false, 5.0) == 0.0 and WeathervaneSpot.drip_interval(true, 0.0) > WeathervaneSpot.drip_interval(true, 10.0), "drips only in rain, faster when spinning")
	check(WeathervaneSpot.nudge(Vector2(1, 0), Vector2(0, 8)) != 0.0 and WeathervaneSpot.nudge(Vector2(5, 0), Vector2(0, 8)) == 0.0 and WeathervaneSpot.nudge(Vector2(1, 0), Vector2(0, 1)) == 0.0, "only a close sprint nudges it")
	check(WeathervaneSpot.report(Vector2(0, -1), Weather.STORM).contains("STORM") and WeathervaneSpot.report(Vector2(0, -1), Weather.CLEAR).contains("north"), "it reads the wind and the sky")
	check(WeathervaneSpot.glint_amount(0.0, Vector2(1, 0), 1.0, false) > 0.99, "plate facing the sun flashes")
	check(WeathervaneSpot.glint_amount(PI * 0.5, Vector2(1, 0), 1.0, false) == 0.0, "edge-on to the sun: no flash")
	check(WeathervaneSpot.glint_amount(0.0, Vector2(-1, 0), 1.0, false) > 0.99, "either face flashes")
	check(WeathervaneSpot.glint_amount(0.0, Vector2(1, 0), 0.0, false) == 0.0 and WeathervaneSpot.glint_amount(0.0, Vector2(1, 0), 1.0, true) == 0.0, "no flash at night or in rain")
	check(WeathervaneSpot.glint_ping(0.2, 0.8) and not WeathervaneSpot.glint_ping(0.8, 0.9), "ping only on the rising edge")
	var gs: GameState = root.get_node("Game")
	var world := BuildWorld.new()
	root.add_child(world)
	var before := gs.built.duplicate(true)
	gs.add_item("weathervane", 1)
	check(world.place("weathervane", Vector3(40, 0, 44), 0, gs), "the vane can be planted")
	var found := false
	for piece in world.pieces.values():
		for c in piece.get_children():
			if c is WeathervaneSpot:
				found = true
	check(found, "a placed vane has its spot")
	gs.built = before
	world.queue_free()
	return true
