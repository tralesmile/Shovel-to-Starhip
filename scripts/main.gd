extends Node3D
## Builds the Phase 0 test map: Bumpkin Bay farm, store, sell bin, trees,
## and a very closed spaceport. Placeholder art; real models come in Phase 1.

var player: Player
var sun: DirectionalLight3D
var env: Environment
var _clouds: Array[Node3D] = []
var _sky_mat: ShaderMaterial
var _starfall: StarFall
var _festival: LanternFestival
var _stall: FestivalStall
var _lamps: Array[OmniLight3D] = []
var _lamp_mat: ShaderMaterial
var _fireflies: Array[CPUParticles3D] = []
var _rain: CPUParticles3D
var _bolt_timer := -1.0      ## seconds to next strike (storms only)
var _bolt_age := 99.0        ## seconds since the last strike flash
var _thunder_in := -1.0      ## countdown to the rumble
var _bolt_dist := 0.0
var _rain_level := 0.0   ## eased 0..1 so rain fades in/out
var _day_critters: Array[Node3D] = []
var goose: Goose
var _npcs: Array[Npc] = []
var _water_mat: ShaderMaterial
var _police: Police
var _police_car: PoliceCar
var space: SpaceProgram

const TREE_SPOTS := [
	Vector3(-8, 0, -9), Vector3(-4, 0, -11), Vector3(2, 0, -10), Vector3(7, 0, -9),
	Vector3(11, 0, -4), Vector3(-17, 0, -10), Vector3(-36, 0, 8), Vector3(-17, 0, 9),
	Vector3(9, 0, -14), Vector3(-1, 0, -16), Vector3(-12, 0, -15), Vector3(3, 0, -19),
	Vector3(24, 0, 2), Vector3(-37, 0, -6),
]


func _sync_wind_global(_d: int = 0) -> void:
	RenderingServer.global_shader_parameter_set("wind_dir", Wind.dir_for(Game.day))


func _ready() -> void:
	_sync_wind_global()
	Game.day_changed.connect(_sync_wind_global)
	_build_environment()
	_build_ground()
	_build_farm()
	_build_house()
	_build_store()
	_build_sell_bin()
	_build_workbench()
	var barrow := Barrow.new()
	barrow.name = "Barrow"
	add_child(barrow)
	add_child(BackPatch.new())
	add_child(BoulderPatch.new())
	var water_cart := WaterCart.new()
	water_cart.name = "WaterCart"
	add_child(water_cart)
	var cart := GoatCart.new()
	cart.name = "GoatCart"
	add_child(cart)
	add_child(Bicycle.new())
	_build_fence()
	_build_fishing_spot()
	_build_pond_derby()
	_build_delivery_depot()
	_build_car_dealer()
	_build_police()
	_build_police_car()
	_build_trees()
	_build_rocks()
	_build_mine()
	var deep_line := MineRun.new()
	deep_line.game = Game
	add_child(deep_line)
	_build_rockfall()
	_build_sawmill()
	_build_flour_mill()
	_build_pickle_keg()
	_build_jar_shelf()
	_build_cheese_press()
	_build_stew_pot()
	_build_hay_silo()
	_build_chopping_block()
	var hammer := ThunderHammer.new()
	hammer.game = Game
	add_child(hammer)
	var drill := GoatDrill.new()
	drill.game = Game
	add_child(drill)
	var strongbox := Strongbox.new()
	strongbox.game = Game
	add_child(strongbox)
	var raft := RiverRaft.new()
	raft.game = Game
	add_child(raft)
	_build_truffle_pig()
	var cows := CowHerd.new()
	cows.game = Game
	add_child(cows)
	var churn := ButterChurn.new()
	churn.game = Game
	add_child(churn)
	_build_bread_oven()
	var garage := SoapGarage.new()
	garage.game = Game
	add_child(garage)
	var course := RaceCourse.new()
	course.game = Game
	add_child(course)
	var derby := SoapRace.new()
	derby.game = Game
	derby.course = course
	add_child(derby)
	var post := DerbyPost.new()
	post.race = derby
	add_child(post)
	var glowcap := Glowcap.new()
	glowcap.game = Game
	add_child(glowcap)
	glowcap.bind_ground((get_node("Terrain") as Terrain).ground_material)
	var orchard := Orchard.new()
	orchard.game = Game
	add_child(orchard)
	var hunt := TreasureHunt.new()
	hunt.game = Game
	add_child(hunt)
	var mill := Windmill.new()
	mill.game = Game
	add_child(mill)
	_build_crates()
	_build_street_props()
	add_child(BuildWorld.new())
	add_child(WormCharm.new())   # run 93: worms surface in rain / when you thump wet grass
	add_child(RobinWatch.new())   # run 94: robins pinch loose worms and sit on the Worm Fiddle
	var zips := ZipLines.new()
	zips.game = Game
	add_child(zips)
	zips.add_fixed(mill.zip_top(), Windmill.zip_bottom())
	var landing := ZipLines.post_model(ZipLines.GROUND_POST - 0.12)
	landing.position = Windmill.zip_bottom() - Vector3(0, ZipLines.GROUND_POST - 0.12, 0)
	var line := ZipLines.GROUND_END - Windmill.SPOT
	landing.rotation.y = atan2(line.x, line.z)
	add_child(landing)
	var bug_life := BugLife.new()
	bug_life.name = "BugLife"
	bug_life.game = Game
	add_child(bug_life)
	_build_road_and_signs()
	_build_interiors()
	_build_town_board()
	_build_spaceport()
	_build_scenery()
	_build_flowers()
	_build_critters()
	var boar := Boar.new()
	boar.game = Game
	add_child(boar)
	var herd := DeerHerd.new()
	herd.game = Game
	add_child(herd)
	_build_lamps()
	_build_bounds()
	Graphics.apply_high(env, sun)
	_mirror_signs()

	player = Player.new()
	player.name = "Player"
	player.position = Vector3(0, 0.5, 8)
	add_child(player)

	var sfx := Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	var music := Music.new()
	music.name = "Music"
	add_child(music)

	var menu := SettingsMenu.new()
	menu.name = "SettingsMenu"
	add_child(menu)

	var hud := Hud.new()
	hud.player = player
	add_child(hud)

	var pattern_book := PatternBook.new()
	pattern_book.name = "PatternBook"
	add_child(pattern_book)
	var declutter := SignDeclutter.new()
	declutter.name = "SignDeclutter"
	add_child(declutter)
	var world_map := WorldMap.new()
	world_map.game = Game
	world_map.player = player
	add_child(world_map)

	var talk := TalkBox.new()
	talk.name = "TalkBox"
	talk.game = Game
	talk.player = player
	add_child(talk)

	space = SpaceProgram.new()
	space.name = "SpaceProgram"
	space.player = player
	space.hud_layer = hud
	space.rocket = get_node("Spaceport/GranRocket")
	add_child(space)
	(get_node("Spaceport/LaunchConsole") as LaunchConsole).program = space

	if not Graphics.is_high() and not OS.get_cmdline_user_args().has("--nobudget"):
		var budget := PerfBudget.new()
		budget.name = "PerfBudget"
		budget.world = self
		add_child(budget)

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			var director: Node = load("res://tests/screenshot_director.gd").new()
			director.set("out_dir", arg.trim_prefix("--shots="))
			add_child(director)
			return

	var loaded := Game.load_game()
	_spawn_player_car()
	if OS.get_cmdline_user_args().has("--launch-ready"):
		_playtest_launch_ready()
	boar.refresh_day()   # the loaded day decides his wallow
	herd.refresh_day()
	if OS.get_cmdline_user_args().has("--goose"):
		_playtest_goose()
	if OS.get_cmdline_user_args().has("--hunt"):
		_playtest_hunt()
	if OS.get_cmdline_user_args().has("--deer"):
		_playtest_deer()
	if OS.get_cmdline_user_args().has("--garage"):
		_playtest_garage()
	if OS.get_cmdline_user_args().has("--race"):
		_playtest_race()
	if OS.get_cmdline_user_args().has("--windmill"):
		_playtest_windmill()
	if OS.get_cmdline_user_args().has("--hollow"):
		_playtest_hollow()
	if OS.get_cmdline_user_args().has("--puddles"):
		_playtest_puddles()
	if OS.get_cmdline_user_args().has("--ostrich"):
		_playtest_ostrich()
	if OS.get_cmdline_user_args().has("--goatcart"):
		_playtest_goatcart()
	if OS.get_cmdline_user_args().has("--muncher"):
		_playtest_muncher()
	if OS.get_cmdline_user_args().has("--flour"):
		_playtest_flour()
	if OS.get_cmdline_user_args().has("--churn"):
		_playtest_churn()
	if OS.get_cmdline_user_args().has("--eaves"):
		_playtest_eaves()
	if OS.get_cmdline_user_args().has("--cows"):
		_playtest_cows()
	if OS.get_cmdline_user_args().has("--orchard"):
		_playtest_orchard()
	if OS.get_cmdline_user_args().has("--shake"):
		_playtest_shake()
	if OS.get_cmdline_user_args().has("--pig"):
		_playtest_pig()
	if OS.get_cmdline_user_args().has("--deepline"):
		_playtest_deepline()
	if OS.get_cmdline_user_args().has("--thunder"):
		_playtest_thunder()
	if OS.get_cmdline_user_args().has("--drill"):
		_playtest_drill()
	if OS.get_cmdline_user_args().has("--raft"):
		_playtest_raft()
	if OS.get_cmdline_user_args().has("--whiskers"):
		_playtest_whiskers()
	if OS.get_cmdline_user_args().has("--chop"):
		_playtest_chop()
	if OS.get_cmdline_user_args().has("--watercart"):
		_playtest_watercart()
	if OS.get_cmdline_user_args().has("--woodpile"):
		_playtest_woodpile()
	if OS.get_cmdline_user_args().has("--weathervane"):
		Game.add_item("weathervane", 2)
		Game.say("Playtest: build the Weathervane, sprint past it, press [E] to spin it.")
	if OS.get_cmdline_user_args().has("--torch"):
		Game.time_of_day = 0.9
		Game.add_item("garden_torch", 4)
		Game.say("Playtest: build the Garden Torch, then press [E] twice to strike it alight.")
	if OS.get_cmdline_user_args().has("--derby"):
		_playtest_derby()
	if OS.get_cmdline_user_args().has("--lantern"):
		Game.time_of_day = 0.9
		Game.add_item(WishLantern.ITEM, 3)
		Game.say("Playtest: outdoors, hold Crouch and press [E] to set a lantern down.")
	if OS.get_cmdline_user_args().has("--stumps"):
		_playtest_stumps()
	if OS.get_cmdline_user_args().has("--boulders"):
		player.position = Vector3(4.0, 1.0, -9.0)
		Game.say("Playtest: four boulders squat on the patch east of here. Walk into them, heave with [E], or chain them to the car. Clear the strip for four new plots.")
	if OS.get_cmdline_user_args().has("--book"):
		for pair in [["wood", 14], ["plank", 8], ["stone", 6], ["copper_ingot", 3], ["hay", 7], ["gem", 1]]:
			Game.add_item(pair[0], pair[1])
		player.global_position = Vector3(4.4, 0.2, 7.2)
		player._model.rotation.y = PI
		Game.say("Playtest: [E] at the workbench opens Gran's Pattern Book. [Q] there repeats the last thing.")
	if OS.get_cmdline_user_args().has("--bike"):
		_playtest_bike()
	if OS.get_cmdline_user_args().has("--hearth"):
		_playtest_hearth()
	if OS.get_cmdline_user_args().has("--cosy"):
		_playtest_cosy()
	if OS.get_cmdline_user_args().has("--fiddle"):
		_playtest_fiddle()
	if OS.get_cmdline_user_args().has("--robin"):
		_playtest_robin()
	if OS.get_cmdline_user_args().has("--safe"):
		_playtest_safe()
	if OS.get_cmdline_user_args().has("--tow"):
		_playtest_tow()
	if OS.get_cmdline_user_args().has("--silo"):
		_playtest_silo()
	if OS.get_cmdline_user_args().has("--stew"):
		_playtest_stew()
	if OS.get_cmdline_user_args().has("--cheese"):
		_playtest_cheese()
	if OS.get_cmdline_user_args().has("--jars"):
		_playtest_jars()
	if OS.get_cmdline_user_args().has("--keg"):
		_playtest_keg()
	if OS.get_cmdline_user_args().has("--oven"):
		_playtest_oven()
	if OS.get_cmdline_user_args().has("--sawmill"):
		_playtest_sawmill()
	if OS.get_cmdline_user_args().has("--treasure"):
		_playtest_treasure()
	if OS.get_cmdline_user_args().has("--henhouse"):
		_playtest_henhouse()
	if OS.get_cmdline_user_args().has("--friends"):
		_playtest_friends()
	if loaded:
		hud.set_help_visible(false)
		Game.say("Welcome back to Bumpkin Bay! Day %d." % Game.day)
	else:
		Game.say("Welcome to Bumpkin Bay! Press H for help.")
		var prompts := InputPrompts.new()
		prompts.name = "InputPrompts"
		add_child(prompts)
		var tut := Tutorial.new()
		tut.name = "Tutorial"
		add_child(tut)
	if not MainMenu.consume_skip():
		var title_menu := MainMenu.new()
		title_menu.name = "MainMenu"
		title_menu.has_save = loaded
		title_menu.new_game_requested.connect(Game.new_game)
		add_child(title_menu)


## Playtest shortcut (run with  -- --launch-ready): Gran's story finished, spare parts in your
## pockets and you standing by the launch console. It changes the save it is used on.
func _playtest_launch_ready() -> void:
	Game.story_act = Story.act_count()
	Game.story_advanced.emit(Game.story_act)
	for spec in [["plank", 12], ["copper_ingot", 10], ["turnip", 12], ["gem", 2], ["polished_gem", 2], ["rocket_plate", 2], ["copper_pickaxe", 1]]:
		Game.add_item(spec[0], spec[1])
	player.position = (get_node("Spaceport/LaunchConsole") as Node3D).global_position + Vector3(-1.2, 0.5, 1.8)
	Game.say("Playtest: the Starship is ready. Use the launch console.")


## Playtest shortcut (run with  -- --garage): materials in your pockets and you standing at
## the Soapbox Garage. It changes the save it is used on.
func _playtest_garage() -> void:
	for spec in [["plank", 14], ["wood", 16], ["hay", 10], ["copper_ingot", 8], ["stone", 8]]:
		Game.add_item(spec[0], maxi(0, spec[1] - Game.count(spec[0])))
	player.position = Vector3(SoapGarage.SPOT.x - 2.6, 0.5, SoapGarage.SPOT.y + 1.0)
	player._yaw = -PI / 2.0
	Game.say("GARAGE: [E] on the blueprint pad. Gran's Classic, then Drive It at the ramp.")


## Playtest shortcut (run with  -- --race): a free Gran's Classic if you have no ride, and
## you standing at the Derby sign-up board behind the town.
func _playtest_race() -> void:
	if SoapDesign.count_of(Game.soap_design, "seat") == 0:
		Game.soap_design = SoapDesign.classic()
		Game.soap_blueprint = SoapDesign.classic()
	player.position = SoapRace.BOARD_POS + Vector3(0.0, 0.5, -1.4)
	player._yaw = PI
	Game.say("DERBY: [E] at the sign-up board. Pedal just before GREEN for a rocket start.")


## Playtest shortcut (run with  -- --hunt): the Bonk Bow, 18 arrows, and you stand a short
## walk from today's wallow.
func _playtest_hunt() -> void:
	if Game.count("bonk_bow") == 0:
		Game.add_item("bonk_bow", 1)
	Game.add_item("plunger_arrow", maxi(0, 18 - Game.count("plunger_arrow")))
	Game.boar_beaten_day = -1
	var boar := get_node("Boar") as Boar
	boar.refresh_day()
	var near := boar.lair * 0.72
	player.position = Vector3(near.x, Critter.ground_y(near.x, near.y) + 0.5, near.y)
	player._yaw = atan2(-(boar.lair.x - near.x), -(boar.lair.y - near.y))
	Game.set_tool(GameState.Tool.BOW)
	Game.say("HUNT: [click] hold to draw, release to loose. Follow the hoofprints.")


## Playtest shortcut (run with  -- --deer): bow, arrows, bait to place, and you stand
## downwind of today's glade.
func _playtest_deer() -> void:
	if Game.count("bonk_bow") == 0:
		Game.add_item("bonk_bow", 1)
	Game.add_item("plunger_arrow", maxi(0, 18 - Game.count("plunger_arrow")))
	Game.add_item("bait_pile", maxi(0, 3 - Game.count("bait_pile")))
	Game.deer_taken = []
	var herd := get_node("DeerHerd") as DeerHerd
	herd.refresh_day()
	var wind := Wind.dir_for(Game.day)
	var at := herd.glade + wind * 20.0     # the wind carries your smell away from them
	if not Deer.walkable(at.x, at.y):
		at = herd.glade * 0.55
	player.position = Vector3(at.x, Critter.ground_y(at.x, at.y) + 0.5, at.y)
	player._yaw = atan2(-(herd.glade.x - at.x), -(herd.glade.y - at.y))
	Game.set_tool(GameState.Tool.BOW)
	Game.say("DEER: crouch [C] to creep, move while heads are down, and mind which way the seeds drift.")


## Playtest shortcut (run with  -- --goose): ripe crops, a scarecrow to place and Lady
## Honksworth on her way. It changes the save it is used on.
func _playtest_goose() -> void:
	for i in [0, 5, 6, 10]:
		var plot := get_node("Farm/Plot_%02d" % i) as FarmPlot
		plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 9})
	Game.add_item("scarecrow", 2)
	player.position = Vector3(0, 0.5, 9.0)
	get_tree().create_timer(6.0).timeout.connect(func(): goose.visit(Game))


## Playtest shortcut (run with  -- --windmill): zip post parts in your pockets and you under
## Old Whirligig's sails. It changes the save it is used on.
func _playtest_windmill() -> void:
	Game.add_item("zip_tall", 2)
	Game.add_item("zip_short", 2)
	player.position = Windmill.to_world(Vector3(0.0, 0.5, Windmill.RIDER_Z + 0.4))
	player._yaw = Windmill.yaw()
	Game.say("Playtest: [E] grabs a sail. Ride to the top, or [Space] to be flung. [N] map.")


## Playtest shortcut (run with  -- --hollow): the Axe in hand, spring-pad parts in your pockets
## and you at the Glowcap Hollow sign. It changes the save it is used on.
func _playtest_hollow() -> void:
	for spec in [["sporecap", 6], ["glowspore", 4], ["plank", 4], ["wood", 2]]:
		Game.add_item(spec[0], spec[1])
	Game.set_tool(GameState.Tool.AXE)
	player.position = Glowcap.at(Vector2(0.0, 18.0), 0.5)
	player._yaw = 0.0
	Game.say("Playtest: hop on the teal cap, hold Jump and climb the caps to the golden spore.")


## Playtest shortcut (run with  -- --puddles): a soaked world, rain barrel parts in your
## pockets and you lined up with the farm gate puddle. It changes the save it is used on.
func _playtest_puddles() -> void:
	Game.ground_wet = 1.0
	Game.add_item("plank", 6)
	Game.add_item("copper_ingot", 2)
	Game.add_item("rain_barrel", 1)
	player.position = Vector3(10.0, 0.5, 9.5)
	player._yaw = PI / 2.0
	Game.say("Playtest: sprint, then tap Crouch to belly-slide. Jump into a puddle. Build the Rain Barrel.")


## Playtest shortcut (run with  -- --ostrich): a saddled, friendly ostrich at Gran's Paddock
## Jumps, and two Show Jumps of your own to put up.
func _playtest_ostrich() -> void:
	var bird := get_tree().get_first_node_in_group("flock_ostrich") as Critter
	bird.befriend(Game)
	bird.hearts = 3
	Game.add_item("saddle", 1)
	Game.add_item("show_jump", 2)
	bird.position = JumpCourse.SPOT + Vector3(-9.0, 0.0, 0.0)
	bird.home = bird.position
	player.position = bird.position + Vector3(-1.6, 0.5, 0.0)
	Game.say("Playtest: [E] to ride Duchess, gallop east at the jumps and press Space on the gold chalk mark.")


## Playtest shortcut (run with  -- --goatcart): a friendly saddled goat already in the shafts,
## the cart yours, and a scatter of logs and stone ahead. It changes the save it is used on.
func _playtest_goatcart() -> void:
	var goat := get_tree().get_first_node_in_group("flock_goat") as Critter
	var cart := get_node("GoatCart") as GoatCart
	if goat == null:
		return
	goat.tamed = true
	goat.hearts = maxi(goat.hearts, 3)
	Game.goat_friend = true
	for id in ["saddle", "goat_cart"]:
		if Game.count(id) == 0:
			Game.add_item(id, 1)
	cart.unhitch()
	cart.hitch(goat)
	player.position = goat.position + Vector3(-1.4, 0.5, 0.0)
	for k in 14:
		var l := WoodLog.new()
		l.item_id = ["wood", "stone", "wood", "hay"][k % 4]
		if l.item_id != "wood":
			l.chunk_color = WoodLog.drop_color(l.item_id)
		l.game = Game
		l.position = Vector3(-12.0 + k * 1.3, 0.8, 10.5 + sin(k * 1.3) * 1.2)
		add_child(l)
	Game.say("Playtest: [E] saddles up. Ride past the pile, gallop round a corner, jump, [G] at the sell bin.")


## Playtest shortcut (run with  -- --muncher): the parts to rebuild the Rock Muncher, and you
## standing by the Rockfall. It changes the save it is used on.
func _playtest_muncher() -> void:
	for id in RockCrusher.REPAIR:
		Game.add_item(id, int(RockCrusher.REPAIR[id]))
	player.position = BoulderYard.SPOT + Vector3(7.0, 0.5, 3.0)
	Game.say("Playtest: rebuild the Rock Muncher, then roll boulders into its funnel.")


## Playtest shortcut (run with  -- --henhouse): fence, gate and nest box in your pockets and
## the hens already your friends. It changes the save it is used on.
func _playtest_henhouse() -> void:
	Game.add_item("fence_panel", 7)
	Game.add_item("pen_gate", 1)
	Game.add_item("nest_box", 1)
	for h in get_tree().get_nodes_in_group("flock"):
		(h as Critter).befriend(Game)
	Game.current_tool = GameState.Tool.BUILD
	Game.tool_changed.emit(Game.current_tool)
	player.position = Vector3(-13, 0.5, 9.0)
	Game.say("Playtest: fence a 2x2 pen (with the gate), put the nest inside, then carry hens in.")


## Playtest shortcut (run with  -- --cows): hay and a Cowbell, you beside the paddock.
func _playtest_cows() -> void:
	Game.add_item("hay", 6)
	Game.add_item("cowbell", 1)
	player.position = Vector3(7.0, 0.6, -19.0)
	Game.say("Playtest: walk at the cows to drive them into the paddock (don't sprint). [R] rings the bell, [E] feeds and milks.")


## Playtest shortcut (run with  -- --churn): mending parts and milk, you at the Dash Churn.
func _playtest_churn() -> void:
	for id in ButterChurn.REPAIR:
		Game.add_item(id, int(ButterChurn.REPAIR[id]))
	Game.add_item("cow_milk", 4)
	player.position = ButterChurn.SPOT + Vector3(0.0, 1.0, 2.0)
	Game.say("Playtest: mend the Dash Churn, pour 2 milks, then [E] each time the knob flashes gold.")


## Playtest shortcut (run with  -- --orchard): shovel in hand, seeds, compost and a rope swing.
func _playtest_orchard() -> void:
	Game.add_item("pinecone", 3)
	Game.add_item("apple", 3)
	Game.add_item("compost", 6)
	Game.add_item("rope_swing", 1)
	Game.current_tool = GameState.Tool.SHOVEL
	Game.tool_changed.emit(Game.current_tool)
	player.position = Vector3(-42.0, 0.6, -4.0)
	Game.say("Playtest: [E] digs, [E] again plants (crouch for an apple), HOP on it. Mulch it, then walk up.")


## Playtest shortcut (run with  -- --shake): two Sap Taps and you beside the farm trees.
func _playtest_shake() -> void:
	Game.add_item("sap_tap", 2)
	player.position = TREE_SPOTS[3] + Vector3(0.0, 1.0, 2.2)
	Game.say("Playtest: [E] hangs a tap, then shoves the tree like a swing. If it's a hive: RUN (Shift).")


## Playtest shortcut (run with  -- --eaves): a rainy morning with roofs and a barrel to place.
func _playtest_eaves() -> void:
	for day in range(1, 40):
		if Weather.is_wet(Weather.for_day(day)):
			Game.day = day
			break
	Game.add_item("wood_roof", 4)
	Game.add_item("wood_wall", 4)
	Game.add_item("rain_barrel", 1)
	Game.current_tool = GameState.Tool.BUILD
	Game.tool_changed.emit(Game.current_tool)
	player.position = Vector3(-13, 0.5, 9.0)
	Game.say("Playtest: wall and roof a shed, then stand the Rain Barrel just outside an eave.")


## Playtest shortcut (run with  -- --pig): veg in your pockets, you by Pigsley.
func _playtest_pig() -> void:
	Game.add_item("carrot", 3)
	player.position = TrufflePig.HOME + Vector3(2.0, 1.0, 3.0)
	Game.say("Playtest: offer Pigsley three veg with [E], then follow her snuffling to the truffle.")


## Playtest shortcut (run with  -- --deepline): mending parts beside Gran's cart in the Old Mine.
func _playtest_deepline() -> void:
	for id in MineRun.COST:
		Game.add_item(id, int(MineRun.COST[id]))
	player.position = MineCave.ORIGIN + MineRun.CART_AT + Vector3(1.8, 0.4, -0.9)
	Game.say("Playtest: [E] mends the cart, [E] again rides. Lean, brake, duck, hop, swing at the rusty seams.")


## Playtest shortcut (run with  -- --bike): the Bone-Shaker with every extra, and two kicker ramps.
func _playtest_bike() -> void:
	for id in [Bicycle.ID, Bicycle.BASKET, Bicycle.CARD, Bicycle.WINGS]:
		Game.add_item(id, 1)
	Game.add_item("kicker_ramp", 4)
	player.global_position = Bicycle.HOME + Vector3(-1.1, 0.2, 0.2)
	Game.say("Playtest: [E] hops on. Ride the road, hills and your own ramps (Build tool).")


const COTTAGE := Vector2i(-5, -19)   ## north-west tile of the playtest cottage (in 2 m tiles)


## Put up a small 2x2 cottage with a hearth and no chimney.
func build_test_cottage() -> void:
	var bw := get_node("BuildWorld") as BuildWorld
	var base := Vector2(COTTAGE.x * 2.0, COTTAGE.y * 2.0)
	var put := func(id: String, x: float, z: float, r: int) -> void:
		Game.add_item(id, 1)
		bw.place(id, Vector3(base.x + x, 0, base.y + z), r, Game)
	for x in [0.0, 2.0]:
		for z in [0.0, 2.0]:
			put.call("wood_floor", x, z, 0)
	for x2 in [0.0, 2.0]:
		put.call("wood_wall", x2, -1.0, 0)
	put.call("wood_door", 0.0, 3.0, 0)
	put.call("wood_wall", 2.0, 3.0, 0)
	for z2 in [0.0, 2.0]:
		put.call("wood_wall", -1.0, z2, 1)
	put.call("wood_wall", 3.0, 0.0, 1)
	put.call("wood_window", 3.0, 2.0, 1)
	for x3 in [0.0, 2.0]:
		for z3 in [0.0, 2.0]:
			put.call("wood_roof", x3, z3, 0)
	put.call("hearth", 0.0, 0.0, 0)


## Playtest shortcut (run with  -- --hearth): a smoky cottage, a chimney to fix it and paint.
func _playtest_hearth() -> void:
	build_test_cottage()
	for pair in [["chimney", 1], ["firewood", 12], ["rabbit_meat", 3], ["paint_red", 16], ["paint_white", 16], ["paint_blue", 8], ["paint_green", 8], ["wood_stairs", 2], ["spring_cap", 1], ["charcoal", 2], ["stone", 20], ["tomato", 4]]:
		Game.add_item(pair[0], pair[1])
	player.position = Vector3(COTTAGE.x * 2.0, 0.6, COTTAGE.y * 2.0 + 6.0)
	Game.current_tool = GameState.Tool.BUILD
	Game.say("Playtest: go in and wait for the smoke. [F] picks the Stone Chimney or a paint pot (Builder tool [6]).")


## Playtest shortcut (run with  -- --cosy): the cottage with its chimney, a rug, a chair and a lantern.
func _playtest_cosy() -> void:
	build_test_cottage()
	var bw := get_node("BuildWorld") as BuildWorld
	var base := Vector2(COTTAGE.x * 2.0, COTTAGE.y * 2.0)
	for pair in [["chimney", 0.0, 0.0, 0], ["hearth_rug", 2.0, 0.0, 0], ["wood_chair", 2.0, 2.0, 2], ["lantern", 0.0, 2.0, 0]]:
		Game.add_item(pair[0], 1)
		bw.place(pair[0], Vector3(base.x + pair[1], 0, base.y + pair[2]), pair[3], Game)
	Game.add_item("firewood", 12)
	Game.add_item("hay", 8)
	Game.add_item("rabbit_pelt", 1)
	player.position = Vector3(COTTAGE.x * 2.0 + 1.0, 0.6, COTTAGE.y * 2.0 + 1.5)
	Game.say("Playtest: stand by the hearth (crouch to sit low) and wait about 8 s for Cosy. Rain makes it quicker.")


## Playtest shortcut (run with  -- --fiddle): Gran's Worm Fiddle planted in the west meadow,
## a spare one to place yourself, and a worm left lying about for a robin to find.
func _playtest_fiddle() -> void:
	var bw := get_node("BuildWorld") as BuildWorld
	var at := Vector3(-30.0, 0, -8.0)
	Game.add_item("worm_fiddle", 2)
	bw.place("worm_fiddle", at, 0, Game)
	player.position = at + Vector3(0, 0.6, 1.4)
	Game.time_of_day = 0.4
	Game.say("Playtest: [E] at the stob, then tap [E] each time the top gleams (RUB NOW). A robin will come and watch.")


## Playtest shortcut (run with  -- --robin): a Robin's Bird Table in the west meadow with a
## worm on it, worms and the Hoe in your pockets, and the robin already trusting you (3 hearts),
## so she eats, becomes your friend (4 hearts) and follows you; stand still for her to perch.
func _playtest_robin() -> void:
	var bw := get_node("BuildWorld") as BuildWorld
	var at := Vector3(-30.0, 0, -8.0)
	Game.add_item("bird_table", 2)
	bw.place("bird_table", at, 0, Game)
	Game.add_item("worm", 4)
	for t in get_tree().get_nodes_in_group("bird_table"):
		(t as BirdTableSpot).set_food("worm")
	Game.robin_hearts = 3
	Game.robin_fed_day = -1
	player.position = at + Vector3(-1.6, 0.6, 0.0)
	Game.time_of_day = 0.4
	Game.say("Playtest: watch the robin eat at the Bird Table, then hoe or dig: she follows. Stand still to have her perch.")


## Playtest shortcut (run with  -- --raft): timber, hay and a quilt sail at Gran's Landing.
func _playtest_raft() -> void:
	for id in RiverRaft.COST:
		Game.add_item(id, int(RiverRaft.COST[id]))
	Game.add_item(RiverRaft.SAIL_ID, 1)
	player.position = Vector3(RaftRules.SPOT.x + 0.5, 0.6, RaftRules.SPOT.y)
	Game.say("Playtest: lash the raft together with [E], step aboard, paddle off.")


## Playtest shortcut (run with  -- --whiskers): afloat above Old Whiskers' hole with a wobbler.
func _playtest_whiskers() -> void:
	_playtest_raft()
	var r := get_node("RiverRaft") as RiverRaft
	r.build(Game)
	Game.add_item(RiverFishing.WOBBLER_ID, 1)
	for id in ["plank", "wood"]:
		Game.add_item(id, 3)
	r.boat = RaftRules.new_boat(RiverAngler.pool() + Vector2(0, 9.0), PI)
	player.position = r.seat()
	player.board_raft.call_deferred(r)
	Game.say("Playtest: hold [Click] to cast at the big shadow. Let go when he runs, hold [S] to dig in.")


## Playtest shortcut (run with  -- --drill): mending parts and a friendly goat beside the Goat Drill.
func _playtest_drill() -> void:
	for id in GoatDrill.REPAIR:
		Game.add_item(id, int(GoatDrill.REPAIR[id]))
	var goat := get_tree().get_first_node_in_group("flock_goat") as Critter
	if goat != null:
		goat.befriend(Game)
		goat.petted_day = Game.day
		goat.global_position = GoatDrill.SPOT + Vector3(2.6, 0.0, -1.4)
		goat.home = goat.position
	player.position = GoatDrill.SPOT + Vector3(2.4, 1.0, 0.4)
	Game.say("Playtest: mend the drill, then [E] puts the goat in (crouch + [E] to run it yourself).")


## Playtest shortcut (run with  -- --thunder): mending parts and five Thunder Eggs at the hammer.
func _playtest_thunder() -> void:
	for id in ThunderHammer.REPAIR:
		Game.add_item(id, int(ThunderHammer.REPAIR[id]))
	Game.add_item(ThunderEgg.ID, 5)
	player.position = ThunderHammer.SPOT + Vector3(1.2, 1.0, 2.2)
	Game.say("Playtest: [E] mends, [E] sets an egg, [E] winches, [E] lets go. Bigger egg = higher drop.")


## Playtest shortcut (run with  -- --chop): logs in your pockets, you at the Chopping Block.
func _playtest_chop() -> void:
	Game.add_item("wood", 8)
	player.position = ChoppingBlock.SPOT + Vector3(1.5, 1.0, 2.5)
	Game.say("Playtest: [E] stands a log on the block, then [E] again when the marker is in the green. Firewood stokes the oven.")


## Playtest shortcut (run with  -- --watercart): the cart full at the field gate, a thirsty field.
func _playtest_watercart() -> void:
	Game.add_item("water_cart", 1)
	for i in 16:
		var plot := get_node("Farm/Plot_%02d" % i) as FarmPlot
		plot.state = FarmPlot.State.PLANTED
		plot.crop = "turnip" if i % 8 < 4 else "carrot"
		plot.growth = 1
		plot.watered = false
		plot._refresh()
	var cart := get_node("WaterCart") as WaterCart
	cart.position = Vector3(0.0, 0.0, 6.6)
	cart.heading = PI
	cart.rotation.y = PI
	cart.set_water(WaterCart.TANK)
	player.position = Vector3(0.0, 1.0, 8.4)
	Game.say("Playtest: [E] takes the handles, walk north over the field. Refill at the pond (west). [G] dumps.")


## Playtest shortcut (run with  -- --stumps): beside the back patch, lever parts in pocket.
func _playtest_stumps() -> void:
	Game.add_item("plank", 2)
	Game.add_item("copper_ingot", 1)
	player.position = BackPatch.SPOTS[2] + Vector3(-0.2, 1.0, 1.4)
	Game.say("Playtest: [E] grabs a stump. HOLD to heave, let go, grab again on the rock-back. The workbench makes a Grubbing Lever.")


## Playtest shortcut (run with  -- --woodpile): a Woodpile by the Chopping Block, pockets full of logs.
func _playtest_woodpile() -> void:
	Game.add_item("wood", 10)
	Game.add_item("firewood", 20)
	var at := ChoppingBlock.SPOT + Vector3(-2.8, 0.0, -0.8)
	var bw := get_node("BuildWorld") as BuildWorld
	if bw != null:
		at.y = Terrain.height_at(at.x, at.z)
		Game.add_item("woodpile", 1)
		bw.place("woodpile", at, 0, Game)
	player.position = at + Vector3(0.0, 1.0, 2.4)
	Game.say("Playtest: [E] stacks, sleep to season, then sprint into it for a clatter. The block is just west.")


## Playtest shortcut (run with  -- --safe): both heist tools, a car by the Mayor's Counting Shed.
func _playtest_safe() -> void:
	Game.add_item("stethoscope", 1)
	Game.add_item("tow_chain", 1)
	Game.car_owned = true
	Game.car_pos = [Strongbox.SPOT.x - 0.5, 0.0, Strongbox.SPOT.z - 5.2, -PI * 0.5]
	_spawn_player_car()
	player.position = Strongbox.SPOT + Vector3(1.4, 1.0, -1.6)
	Game.say("Playtest: [E] at the box listens (or chains it, with the car this close). Quiet or loud: your call.")


## Playtest shortcut (run with  -- --tow): a Tow Chain and a Spring Hitch, the sawmill mended,
## a felled trunk lying east of it and the car parked beside it. It changes the save it is used on.
func _playtest_tow() -> void:
	Game.add_item("tow_chain", 1)
	Game.add_item("spring_hitch", 1)
	Game.set_tool(GameState.Tool.HOE)
	var mill: Sawmill = null
	for n in get_children():
		if n is Sawmill:
			mill = n
	if mill != null:
		mill.set_repaired(true)
	var at := Sawmill.SPOT + Vector3(16.0, 0.0, 5.0)
	at.y = Terrain.height_at(at.x, at.z)
	var t := FelledTrunk.new()
	t.setup(at, Vector3(0, 0, 1), 3, Game)
	add_child(t)
	Game.car_owned = true
	Game.car_pos = [at.x - 4.5, 0.0, at.z + 1.5, -PI * 0.5]   # facing the sawmill, hitch by the trunk
	_spawn_player_car()
	player.position = at + Vector3(2.0, 1.0, -1.2)
	Game.say("Playtest: [E] at the trunk chains it to the car (bolt on the Spring Hitch at the car first if you like). Drive it up the sawmill ramp. Boulders by the Rockfall tow too.")


## Playtest shortcut (run with  -- --silo): mending parts and hay, you at the Hay Silo.
func _playtest_silo() -> void:
	for id in HaySilo.REPAIR:
		Game.add_item(id, int(HaySilo.REPAIR[id]))
	Game.add_item("hay", 12)
	player.position = HaySilo.SPOT + Vector3(2.0, 1.0, 4.0)
	Game.say("Playtest: mend the Hay Silo, tip hay in, fork it into the trough, then whistle your tamed goat/hens over.")


## Playtest shortcut (run with  -- --stew): a basket of ingredients, you at the Stew Pot.
func _playtest_stew() -> void:
	for id in ["carrot", "tomato", "turnip", "egg", "goat_milk", "truffle", "rabbit_meat", "sunmint"]:
		Game.add_item(id, 2)
	player.position = StewPot.SPOT + Vector3(0.0, 1.0, 3.0)
	Game.say("Playtest: [E] adds ingredients, [E] again starts simmering, then tap [E] when the rim flashes gold. [Y] eats.")


## Playtest shortcut (run with  -- --cheese): mending parts and milk, you at the Cheese Press.
func _playtest_cheese() -> void:
	for id in CheesePress.REPAIR:
		Game.add_item(id, int(CheesePress.REPAIR[id]))
	Game.add_item("goat_milk", 4)
	player.position = CheesePress.SPOT + Vector3(0.0, 1.0, 3.0)
	Game.say("Playtest: mend the Cheese Press, pour 2 milks, then tap [E] to crank. Keep the needle in the green.")


## Playtest shortcut (run with  -- --jars): mending parts and crops, you at the Jar Shelf.
func _playtest_jars() -> void:
	for id in JarShelf.REPAIR:
		Game.add_item(id, int(JarShelf.REPAIR[id]))
	Game.add_item("tomato", 2)
	Game.add_item("carrot", 2)
	Game.add_item("turnip", 2)
	player.position = JarShelf.SPOT + Vector3(0.0, 1.0, 3.0)
	Game.say("Playtest: mend the Jar Shelf, pack crops, burp swollen lids with [E] (twice, no pops = Reserve).")


## Playtest shortcut (run with  -- --keg): mending parts and crops, you at the Pickle Keg.
func _playtest_keg() -> void:
	for id in PickleKeg.REPAIR:
		Game.add_item(id, int(PickleKeg.REPAIR[id]))
	Game.add_item("tomato", 3)
	Game.add_item("carrot", 2)
	Game.add_item("turnip", 2)
	player.position = PickleKeg.SPOT + Vector3(0.0, 1.0, 3.0)
	Game.say("Playtest: mend Gran's Pickle Keg, tip in crops, rock it with [E] (not too hard!), uncork the bottles.")


## Playtest shortcut (run with  -- --oven): mending parts, dough makings and fuel, you at the oven.
func _playtest_oven() -> void:
	for id in BreadOven.REPAIR:
		Game.add_item(id, int(BreadOven.REPAIR[id]))
	Game.add_item("flour", 6)
	Game.add_item("egg", 3)
	Game.add_item("hay", 8)
	Game.add_item("wood", 4)
	player.position = BreadOven.SPOT + Vector3(0.0, 1.0, 3.5)
	Game.say("Playtest: mend Gran's Bread Oven, slide in dough, stoke with hay/wood to keep the gauge in the gold.")


## Playtest shortcut (run with  -- --flour): mending parts, crops and an egg, you at the millstone.
func _playtest_flour() -> void:
	for id in FlourMill.REPAIR:
		Game.add_item(id, int(FlourMill.REPAIR[id]))
	Game.add_item("turnip", 6)
	Game.add_item("carrot", 4)
	Game.add_item("egg", 2)
	player.position = FlourMill.SPOT + Vector3(2.0, 1.0, 5.5)
	Game.say("Playtest: mend Gran's Millstone, tip in turnips, spin the windmill sails, bake a loaf at the workbench.")


## Playtest shortcut (run with  -- --sawmill): the parts to rebuild the sawmill, the Axe in
## hand and you standing by the nearest trees. It changes the save it is used on.
func _playtest_sawmill() -> void:
	for id in Sawmill.REPAIR:
		Game.add_item(id, int(Sawmill.REPAIR[id]))
	Game.set_tool(GameState.Tool.AXE)
	player.position = Sawmill.SPOT + Vector3(6.0, 0.5, 6.0)
	Game.say("Playtest: rebuild Gran's Sawmill, fell a tree, then drag the whole trunk up the ramp.")


## Playtest shortcut (run with  -- --treasure): a map in hand, a Boot-o-Meter, the Shovel out
## and you a little way from the X. It changes the save it is used on.
func _playtest_treasure() -> void:
	var hunt := get_tree().get_first_node_in_group("treasure") as TreasureHunt
	if not hunt.map_active and not hunt.chest_up:
		hunt.start_map()
	if Game.count("boot_meter") == 0:
		Game.add_item("boot_meter", 1)
	Game.set_tool(GameState.Tool.SHOVEL)
	var t := hunt.target_pos()
	player.position = Vector3(t.x + 7.0, 0.5, t.y + 2.0)
	Game.say("Playtest: follow the boot to the X and dig. [M] reads the map.")


## Playtest shortcut (run with  -- --friends): handmade gifts and today's favours in your pockets,
## two neighbours nearly at a new heart. It changes the save it is used on.
func _playtest_friends() -> void:
	for id in Friendship.CRAFTED_GIFTS:
		Game.add_item(id, 2)
	for who in Friendship.FOLK:
		var f := Friendship.favour(who, Game.day)
		Game.add_item(f["item"], int(f["n"]))
	Friendship.rec(Game.friends, "Pip")["pts"] = 190
	Friendship.rec(Game.friends, "Bork")["pts"] = 190
	player.position = Vector3(5.5, 0.5, 10.4)
	Game.say("Playtest: read the favour board, then find your neighbours (they work outdoors by day). Sleep for parcels.")


var _creak_t := 0.0
var _creak_n := 0
var _bark_t := 0.0
var _bark_n := 0
var _bark_last := ""


func _process(delta: float) -> void:
	for c in _clouds:
		c.position.x += delta * 0.8
		if c.position.x > 110.0:
			c.position.x = -110.0
	_update_daylight()
	_update_starfall(delta)
	if space != null:
		space.apply_environment(env, sun, _sky_mat)
		if space.away():
			_rain.emitting = false
			_rain.visible = false
			_thunder_in = -1.0
			_sky_mat.set_shader_parameter("rainbow", 0.0)
	for n in _npcs:
		n.update_routine(Game.time_of_day, delta)
	_update_witnesses(delta)
	_update_barks(delta)
	var busted := false
	var off_world := space != null and space.away()
	var on_foot_catch: bool = not off_world and _police != null and _police.update_police(delta, player.global_position, Game.heat, player.crouching, Game.time_of_day, player.in_cover)
	if on_foot_catch and Police.can_grab(player.vehicle.speed if player.vehicle != null else (player.bike_speed if player.bike != null else 0.0)):
		busted = true
	if not off_world and _police_car and _police_car.update_chase(delta, player.global_position, Game.heat, player.vehicle != null):
		busted = true
		Game.say("Squad car: \"Pull over! Your tyres look suspiciously stolen!\"")
	var chased: bool = _police != null and _police.state == Police.State.CHASE
	var unseen := not chased and not (_police_car != null and _police_car.active) \
		and not (_police != null and _police.sees_player(player.global_position, player.crouching, Game.time_of_day, player.in_cover))
	if Game.in_closet and not _near_closet():
		Game.in_closet = false
	var ck := Closet.creak_tick(_creak_t, delta, Game.in_closet)
	_creak_t = ck["timer"]
	if ck["creak"]:
		_creak_n += 1
		Game.say(Closet.creak_line(_creak_n))
	player.set_model_shown(Closet.model_visible(Game.in_closet, player.vehicle != null) and not Game.building and not (space != null and space.flying()))
	Game.cool_heat(delta, Police.is_hidden(player.global_position), chased, unseen, player.crouching, Game.in_closet)
	if busted:
		player.exit_car()
		player.exit_soapbox(false)
		get_tree().call_group("strongbox", "confiscate")
		var r := Game.arrest()
		player.global_position = Vector3(0, 2, 8)
		Game.say("Busted! Fined $%d and %d stolen item(s) confiscated. Heat: %s" % [r["fine"], r["loot"], Game.heat_name()])


## Shooting stars, and the one a night that comes down near the farmer.
func _update_starfall(delta: float) -> void:
	if _starfall == null:
		_starfall = StarFall.new()
		_starfall.name = "StarFall"
		_starfall.sky_mat = _sky_mat
		add_child(_starfall)
	var outside: bool = player != null and not (space != null and space.away()) and not MineCave.inside(player.global_position) \
		and not MineRun.inside(player.global_position) and not Game.building and not Game.in_closet
	_starfall.tick(delta, Game, player.global_position if player != null else Vector3.ZERO, outside)
	if _festival == null:
		_festival = LanternFestival.new()
		_festival.name = "LanternFestival"
		add_child(_festival)
	_festival.tick(delta, Game, player.global_position if player != null else Vector3.ZERO, outside)
	if _stall == null:
		_stall = FestivalStall.new()
		_stall.name = "FestivalStall"
		add_child(_stall)
	_stall.tick(delta, Game, _festival.lanterns, outside)


## Watchers fill a suspicion meter while the player picks a lock in their view.
func _update_witnesses(delta: float) -> void:
	var crime := false
	for c in get_tree().get_nodes_in_group("lootbox"):
		if c.state == "picking":
			crime = true
	var safe := get_node_or_null("Strongbox") as Strongbox
	if safe != null and safe.cracking:
		crime = true
	Game.crime_suspicion = 0.0
	var sneaking: bool = crime or player.crouching
	for n in _npcs:
		var seen := crime and n.can_witness() and Witness.can_see(n.global_position, n.rotation.y, player.global_position)
		var d := n.global_position.distance_to(player.global_position)
		if n.witness.update(delta * Friendship.suspicion_mult(Game.friends, n.npc_name), seen, d, player.crouching):
			var lost := Friendship.caught(Game.friends, n.npc_name)
			if lost > 0:
				HeartPop.burst(self, n.global_position + Vector3(0, 2.1, 0), 3, true)
			n.raise_alarm()
			Sfx.play_on(player, "squeak", 0.45)
			Game.shake.emit(0.3)
			Game.add_heat(1.0)
			Game.say("%s: \"HEY! Is that MY spoon?!\"  Heat: %s" % [n.npc_name, Game.heat_name()])
		Game.crime_suspicion = maxf(Game.crime_suspicion, n.witness.suspicion)
		n.show_awareness(delta, sneaking, player.global_position)
		n.talk_spot.refresh(player, crime)
		n.show_favour_flag(not sneaking and not n.is_asleep() and Friendship.favour_ready(Game.friends, Game.inventory, n.npc_name, Game.day))


## Sun, moon, sky colours, lamps and fireflies follow the clock.
func _update_daylight() -> void:
	var angle := (Game.time_of_day - 0.25) * TAU     # 0 = sunrise, PI/2 = noon
	var sun_dir := Vector3(cos(angle), sin(angle), -0.35).normalized()
	var elev := sun_dir.y
	var day: float = smoothstep(0.08, 0.35, elev)
	var night: float = 1.0 - smoothstep(-0.22, 0.0, elev)
	var sunset: float = clamp(1.0 - day - night, 0.0, 1.0)
	_sky_mat.set_shader_parameter("sun_dir", sun_dir)
	_sky_mat.set_shader_parameter("day", day)
	_sky_mat.set_shader_parameter("sunset", sunset)
	_sky_mat.set_shader_parameter("night", night)
	# The light comes from the sun by day and the moon by night (kept above the horizon for shadows).
	var src := sun_dir if elev > -0.05 else -sun_dir
	src.y = max(src.y, 0.32)
	src = src.normalized()
	sun.global_transform = Transform3D(Basis.looking_at(-src, Vector3.UP), Vector3.ZERO)
	sun.light_color = Color(1, 0.97, 0.92) * day + Color(1.0, 0.62, 0.38) * sunset + Color(0.55, 0.65, 1.0) * night
	sun.light_energy = 0.95 * day + 0.7 * sunset + 0.28 * night
	env.ambient_light_color = Color(0.75, 0.8, 0.95) * day + Color(0.8, 0.6, 0.6) * sunset + Color(0.3, 0.36, 0.6) * night
	env.ambient_light_energy = 0.45 * day + 0.4 * sunset + 0.32 * night
	env.fog_light_color = Color(0.72, 0.82, 0.93) * day + Color(0.95, 0.65, 0.5) * sunset + Color(0.07, 0.09, 0.18) * night
	var grade := FX.grade_for(day, sunset, night)
	RoomDressing.update_light(day, sunset, night)
	env.adjustment_enabled = true
	env.adjustment_saturation = grade["saturation"]
	env.adjustment_contrast = grade["contrast"]
	env.adjustment_brightness = grade["brightness"]
	var dark: float = night + sunset * 0.5
	for l in _lamps:
		l.visible = dark > 0.3
		l.light_energy = 4.5 * dark
	_lamp_mat.set_shader_parameter("emission_energy", 2.5 * dark)
	for lt in get_tree().get_nodes_in_group("lantern"):
		lt.visible = dark > 0.3
		lt.light_energy = 3.2 * dark
	_update_weather(day, sunset, night)
	var underground := player != null and MineCave.inside(player.global_position)
	if underground:
		MineCave.apply_light(env, sun)
		if MineRun.inside(player.global_position):
			MineRun.apply_light(env)
	if player != null:
		player.set_helmet(Game.count("miner_helmet") > 0, underground or dark > 0.35)
	Toon.set_night(dark)
	get_tree().call_group("night_glow", "set_dark", dark)
	BuildKit.set_night(dark)
	for c in get_tree().get_nodes_in_group("car"):
		if c.has_method("set_dark"):
			c.set_dark(dark)
			c.set_haze(Car.haze_for(env.fog_density))
	for f in _fireflies:
		f.emitting = night > 0.5
	for c in _day_critters:
		c.visible = day + sunset > 0.4


func _update_weather(day: float, sunset: float, night: float) -> void:
	var w := Game.weather()
	var want := Weather.gloom(w)
	_rain_level = lerpf(_rain_level, want, 0.02)
	_sky_mat.set_shader_parameter("overcast", _rain_level)
	env.fog_density = Weather.fog_density(w, 0.0035) if _rain_level >= want else 0.0035 * (1.0 + 2.2 * _rain_level)
	# Grey the light and colours when it rains.
	sun.light_energy *= 1.0 - 0.45 * _rain_level
	env.adjustment_saturation = lerpf(env.adjustment_saturation, 0.78, _rain_level * 0.8)
	env.fog_light_color = env.fog_light_color.lerp(Color(0.5, 0.54, 0.6) * (1.0 - night * 0.8), _rain_level * 0.7)
	if _rain == null:
		_rain = Weather.make_rain()
		add_child(_rain)
	_update_lightning(w, get_process_delta_time())
	var indoors := player != null and Police.is_hidden(player.global_position)
	_update_wet_ground(w, day, sunset, night, indoors)
	_rain.emitting = _rain_level > 0.05 and not indoors
	_rain.visible = not indoors
	var n := Weather.drops(w)
	if n > 0 and _rain.amount != n:
		_rain.amount = n
	if player != null and player.camera != null:
		_rain.global_position = player.global_position + Vector3(0, 10, 0)


var _wet_mats: Array[ShaderMaterial] = []


## Hand the puddle map to the ground and the road film once.
func _setup_wet_ground() -> void:
	var map := ImageTexture.create_from_image(Wet.bake())
	var film := MeshInstance3D.new()
	film.name = "RoadFilm"
	var plane := PlaneMesh.new()
	plane.size = Vector2(Wet.MAP_EXTENT, CarPhysics.ROAD_ASPHALT_HALF * 2.0)
	film.mesh = plane
	film.position = Vector3(0, CarPhysics.ASPHALT_Y + 0.018, CarPhysics.ROAD_Z)
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fm := ShaderMaterial.new()
	fm.shader = load("res://scripts/shaders/road_puddle.gdshader")
	film.material_override = fm
	add_child(film)
	_wet_mats = [(get_node("Terrain") as Terrain).ground_material, fm]
	for m in _wet_mats:
		m.set_shader_parameter("puddle_map", map)
		m.set_shader_parameter("puddle_extent", Wet.MAP_EXTENT)


func _update_wet_ground(w: String, day: float, sunset: float, night: float, indoors: bool) -> void:
	if _wet_mats.is_empty():
		_setup_wet_ground()
	var raining := Weather.is_wet(w)
	var falling := _rain_level if raining else 0.0
	var discs := PackedVector4Array()
	for p in Game.pour_discs():
		discs.append(Vector4(p["x"], p["z"], p["r"], p["fill"]))
	while discs.size() < GameState.MAX_POURS:
		discs.append(Vector4.ZERO)
	SplashFx.night_dim = night
	var mirror := Color(0.62, 0.76, 0.95) * day + Color(0.98, 0.62, 0.5) * sunset + Color(0.1, 0.14, 0.3) * night
	mirror = mirror.lerp(Color(0.55, 0.59, 0.66) * (1.0 - night * 0.75), _rain_level * 0.8)
	var sun_dir := sun.global_transform.basis.z
	for m in _wet_mats:
		m.set_shader_parameter("wetness", Game.ground_wet)
		m.set_shader_parameter("raining", clampf(falling * 1.5, 0.0, 1.0))
		m.set_shader_parameter("pours", discs)
		m.set_shader_parameter("sky_mirror", Vector3(mirror.r, mirror.g, mirror.b))
		m.set_shader_parameter("sun_mirror", sun_dir)
		m.set_shader_parameter("sun_glint", (1.0 - _rain_level) * (1.0 - night * 0.7))
	get_node("RoadFilm").visible = Game.ground_wet > 0.01 or not Game.pours.is_empty()
	_sky_mat.set_shader_parameter("rainbow", Wet.rainbow(raining, Game.ground_wet, day) * (1.0 - _rain_level))
	var sfx := get_node_or_null("Sfx") as Sfx
	if sfx != null:
		var away := space != null and space.away()
		sfx.set_rain(0.0 if away or (player != null and MineCave.inside(player.global_position)) else falling, indoors)


## Storm lightning: sky flash + brief light surge, then the rumble arrives later (farther bolt = longer wait).
func _update_lightning(w: String, delta: float) -> void:
	if w == Weather.STORM and _rain_level > 0.6:
		if _bolt_timer < 0.0:
			_bolt_timer = Weather.lightning_gap(w, randf())
		_bolt_timer -= delta
		if _bolt_timer <= 0.0:
			_bolt_timer = -1.0
			_bolt_age = 0.0
			_bolt_dist = randf_range(30.0, 320.0)
			_thunder_in = Weather.thunder_delay(_bolt_dist)
	else:
		_bolt_timer = -1.0
	_bolt_age += delta
	var f := Weather.flash_level(_bolt_age)
	_sky_mat.set_shader_parameter("flash", f)
	if f > 0.0:
		sun.light_energy += 2.6 * f
		env.ambient_light_energy += 1.8 * f
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0 and player != null:
			Sfx.play_on(player, "thunder", randf_range(0.85, 1.1))
			Game.shake.emit(clampf(1.0 - _bolt_dist / 360.0, 0.05, 0.6) * 0.5)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://scripts/shaders/sky.gdshader")
	sky.sky_material = _sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.95)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.82, 0.93)
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.0
	env.glow_enabled = false
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.5
	add_child(sun)


func _build_ground() -> void:
	add_child(Terrain.new())
	var water := MeshInstance3D.new()
	water.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(Terrain.SIZE, Terrain.SIZE)
	plane.subdivide_width = 120
	plane.subdivide_depth = 120
	water.mesh = plane
	var wm := ShaderMaterial.new()
	wm.shader = load("res://scripts/shaders/water.gdshader")
	wm.set_shader_parameter("shore_tex", ImageTexture.create_from_image(Terrain.shore_map(256)))
	wm.set_shader_parameter("world_size", Terrain.SIZE)
	_water_mat = wm
	water.material_override = wm
	water.position.y = Terrain.WATER_LEVEL
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# Reeds and lily pads around the pond.
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for k in 10:
		var a := rng.randf() * TAU
		var r := Terrain.POND_RADIUS + rng.randf_range(-0.5, 1.5)
		var p := Vector3(Terrain.POND_CENTER.x + cos(a) * r, 0, Terrain.POND_CENTER.y + sin(a) * r)
		p.y = Terrain.height_at(p.x, p.z)
		Models.put(self, Models.MED + "waterplant_A.gltf", p, rng.randf_range(4.0, 6.0), rng.randf() * TAU)
	Models.solid(self, Models.MED + "bucket_empty.gltf", Vector3(Terrain.POND_CENTER.x + 6.5, 0, Terrain.POND_CENTER.y + 5.0), 4.0)
	var sign := Art.label("POND\n(no swimming, the fish are shy)", 44, Color(0.85, 0.95, 1))
	sign.position = Vector3(Terrain.POND_CENTER.x + 7.5, 1.6, Terrain.POND_CENTER.y + 4.5)
	add_child(sign)


func _build_farm() -> void:
	var farm := Node3D.new()
	farm.name = "Farm"
	add_child(farm)
	var i := 0
	for x in [-3, -1, 1, 3]:
		for z in [-3, -1, 1, 3]:
			var plot := FarmPlot.new()
			plot.name = "Plot_%02d" % i
			plot.position = Vector3(x, 0, z)
			farm.add_child(plot)
			i += 1
	var field := FarmField.new()
	for k in i:
		field.plots.append(farm.get_node("Plot_%02d" % k))
	farm.add_child(field)
	goose = Goose.new()
	add_child(goose)
	# Wooden fence around the field, with a gap on the south side.
	var fence := Models.MED + "fence_wood_straight.gltf"
	for k in 5:
		var t := -3.84 + k * 1.92
		Models.solid(farm, fence, Vector3(-4.8, 0, t), 1.8)
		Models.solid(farm, fence, Vector3(4.8, 0, t), 1.8)
		Models.solid(farm, fence, Vector3(t, 0, -4.8), 1.8, PI / 2)
		if k != 2:
			Models.solid(farm, fence, Vector3(t, 0, 4.8), 1.8, PI / 2)
	var sign := Art.label("YOUR FARM\n(it's a start)", 56, Color(1, 0.95, 0.7))
	sign.position = Vector3(0, 1.6, 5.3)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	farm.add_child(sign)
	Models.put(farm, Models.MED + "flag_red.gltf", Vector3(-1.2, 0.0, 5.0), 4.0)
	Models.put(farm, Models.MED + "flag_red.gltf", Vector3(1.2, 0.0, 5.0), 4.0)


func _build_house() -> void:
	var house := Node3D.new()
	house.name = "House"
	house.position = Vector3(-13, 0, -2)
	add_child(house)
	Models.solid(house, Models.MED + "building_home_B_red.gltf", Vector3.ZERO, 5.0, 0.0, 0.8)
	Models.solid(self, Models.MED + "building_windmill_red.gltf", Vector3(-23, 0, -11), 6.0, 0.4, 0.6)
	Models.solid(self, Models.MED + "building_well_red.gltf", Vector3(-7, 0, -7.5), 3.2, 0.3, 0.6)
	# Farm clutter, because every farm has a pile of stuff.
	Models.solid(house, Models.MED + "barrel.gltf", Vector3(3.4, 0, 1.2), 4.5)
	Models.solid(house, Models.MED + "barrel.gltf", Vector3(3.9, 0, 0.2), 4.5)
	Models.solid(house, Models.MED + "crate_A_big.gltf", Vector3(-3.4, 0, 1.6), 4.5, 0.3)
	Models.solid(house, Models.MED + "crate_B_small.gltf", Vector3(-3.2, 0.95, 1.6), 4.5, 0.8)
	Models.put(house, Models.MED + "sack.gltf", Vector3(-2.6, 0, 2.6), 4.5, 0.4)
	Models.solid(house, Models.MED + "wheelbarrow.gltf", Vector3(5.5, 0, 3.0), 4.5, 2.2)
	Models.solid(self, Models.MED + "resource_lumber.gltf", Vector3(-8, 0, -12), 4.5, 0.2)
	for bx in [-2.0, 2.0]:
		Models.put(house, Models.CITY + "bush.gltf", Vector3(bx, 0, 2.8), 3.0)


func _build_store() -> void:
	var store := Node3D.new()
	store.name = "Store"
	store.position = Vector3(14, 0, 4)
	add_child(store)
	Models.solid(store, Models.MED + "building_market_red.gltf", Vector3.ZERO, 5.0, 0.0, 0.85)
	var sign := Art.label("GENERAL STORE\nseeds · snacks · questionable advice", 60, Color(1, 1, 0.8))
	sign.position = Vector3(0, 6.2, 3.6)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	store.add_child(sign)


## Interiors for the player house, the store and three town homes, plus NPCs
## with daily routines. Interiors live far away; doors teleport the player.
func _build_interiors() -> void:
	var interiors := Node3D.new()
	interiors.name = "Interiors"
	add_child(interiors)
	# 0: player house (the bed finally moved indoors)
	var house := get_node("House") as Node3D
	var out0 := house.global_position + Vector3(0, 0.1, 4.2)
	var in0 := Buildings.build_interior(interiors, 0, out0, Art.WALL, "HOME SWEET HOME\n(rent: free, quality: also free)")
	Buildings.add_front_door(house, Vector3(0, 0, 2.7), in0["entry"], "Enter your house")
	var bed := Station.new()
	bed.name = "Bed"
	bed.kind = Station.Kind.BED
	bed.position = Vector3(-2.4, 0, -1.6)
	bed.interact_radius = 1.6
	in0["root"].add_child(bed)
	Buildings.solid_box(bed, Vector3(1.2, 0.4, 2.1), Vector3(0, 0.2, 0), Art.WOOD)
	Buildings.solid_box(bed, Vector3(1.3, 0.9, 0.12), Vector3(0, 0.45, -1.05), Art.WOOD.darkened(0.15))
	var sheet := Art.box(Vector3(1.1, 0.15, 1.5), Color(0.35, 0.55, 0.85))
	sheet.position = Vector3(0, 0.47, 0.25)
	bed.add_child(sheet)
	var pillow := Art.box(Vector3(0.9, 0.18, 0.4), Color(0.97, 0.95, 0.9))
	pillow.position = Vector3(0, 0.48, -0.72)
	bed.add_child(pillow)
	# 1: general store
	var store := get_node("Store") as Node3D
	var out1 := store.global_position + Vector3(-2.5, 0.1, 5.2)
	var in1 := Buildings.build_interior(interiors, 1, out1, Color(0.9, 0.78, 0.6), "GENERAL STORE\nseeds, snacks, questionable advice")
	Buildings.add_front_door(store, Vector3(-2.5, 0, 3.3), in1["entry"], "Enter the store")
	var counter := Station.new()
	counter.name = "ShopCounter"
	counter.kind = Station.Kind.SHOP
	counter.position = Vector3(0, 0, -0.2)
	counter.interact_radius = 1.9
	in1["root"].add_child(counter)
	Models.solid(counter, Models.FOOD + "crate_onions.gltf", Vector3(-1.3, 0, 0), 0.55)
	Models.solid(counter, Models.FOOD + "crate_carrots.gltf", Vector3(0, 0, 0), 0.55)
	Models.solid(counter, Models.FOOD + "crate_tomatoes.gltf", Vector3(1.3, 0, 0), 0.55)
	var keeper := Models.put(in1["root"], Models.CHAR + "Mage.glb", Vector3(0, 0, -1.6), 0.72, 0.0)
	var ap: AnimationPlayer = keeper.find_children("*", "AnimationPlayer", true, false)[0]
	Models.set_loops(ap, ["Idle"])
	ap.play("Idle")
	for n in ["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff"]:
		var node := keeper.find_child(n, true, false)
		if node:
			node.visible = false
	# 2-4: town homes across the road, each with a resident on a daily routine.
	var town := get_node("Town") as Node3D
	var homes := [
		{"x": -36.0, "color": Color(0.85, 0.9, 0.95), "model": "Rogue.glb", "work": Vector3(11, 0, 9), "shift": 0.0, "name": "Pip"},
		{"x": -25.5, "color": Color(0.95, 0.85, 0.85), "model": "Knight.glb", "work": Vector3(-10, 0, 20), "shift": 0.5, "name": "Dame Gertrude"},
		{"x": -15.0, "color": Color(0.88, 0.95, 0.85), "model": "Barbarian.glb", "work": Vector3(-18, 0, 3), "shift": -0.5, "name": "Bork"},
	]
	for i in homes.size():
		var h: Dictionary = homes[i]
		var outside := Vector3(h["x"], 0.1, 22.8)
		var inside := Buildings.build_interior(interiors, 2 + i, outside, h["color"], "%s's place" % h["name"])
		Buildings.add_front_door(town, Vector3(h["x"], 0, 24.4), inside["entry"], "Enter %s's home" % h["name"])
		var drawer := LootContainer.new()
		drawer.name = "Drawer_%d" % i
		drawer.position = Vector3(-3.0, 0, -1.8)
		drawer.difficulty = float(i)
		drawer.seed_value = 100 + i
		drawer.loot_id = LootContainer.roll_loot(0.15 + 0.3 * i)
		drawer.interact_radius = 1.5
		inside["root"].add_child(drawer)
		var dresser_body := Buildings.solid_box(drawer, Vector3(1.0, 0.9, 0.5), Vector3(0, 0.45, 0), Art.WOOD.darkened(0.2))
		dresser_body.get_child(0).visible = false   # the DresserModel is the visible part
		drawer.dresser = DresserModel.new()
		drawer.add_child(drawer.dresser)
		var closet := Closet.new()
		closet.name = "Closet_%d" % i
		closet.position = Vector3(3.0, 0, -1.8)
		closet.interact_radius = 1.5
		inside["root"].add_child(closet)
		Buildings.solid_box(closet, Vector3(1.0, 2.0, 0.6), Vector3(0, 1.0, 0), Art.WOOD.lightened(0.1))
		var npc := Npc.new()
		npc.name = "Npc_%d" % i
		add_child(npc)
		npc.setup(Models.CHAR + h["model"])
		npc.home_spot = interior_pos(2 + i, Vector3(1.8, 0, -1.2))
		npc.work_spot = h["work"]
		npc.door_outside = outside
		npc.wake_shift = h["shift"]
		npc.npc_name = h["name"]
		npc.guard_spot = drawer.global_position
		npc.gaze_seed = i * 3 + 1
		npc.room = Buildings.room_rect(2 + i)
		npc.global_position = npc.home_spot
		npc.talk_spot = TalkSpot.new()
		npc.talk_spot.name = "TalkSpot"
		npc.talk_spot.npc = npc
		npc.add_child(npc.talk_spot)
		_npcs.append(npc)


func _near_closet() -> bool:
	for c in get_tree().get_nodes_in_group("closet"):
		if not Closet.out_of_reach(player.global_position, (c as Node3D).global_position):
			return true
	return false


func _build_police_car() -> void:
	_police_car = PoliceCar.new()
	_police_car.name = "SquadCar"
	add_child(_police_car)
	_police_car.setup()


func _build_police() -> void:
	_police = Police.new()
	_police.name = "ConstableBumble"
	add_child(_police)
	_police.setup()
	_police.spotted.connect(func(): Game.say("Constable Bumble: \"STOP! In the name of the turnip!\""))
	_police.gave_up.connect(func(): Game.say(Police.give_up_line(randi())))
	_police.waypoints = [Vector3(-30, 0, 18), Vector3(-10, 0, 18), Vector3(-10, 0, 8), Vector3(-30, 0, 8)]


func interior_pos(index: int, local: Vector3) -> Vector3:
	return Buildings.interior_origin(index) + local


## The favour board by the road, which also delivers friends' parcels to your doorstep.
func _build_town_board() -> void:
	var board := TownBoard.new()
	board.game = Game
	board.position = Vector3(5.5, 0, 12.2)
	board.parcel_spot = (get_node("House") as Node3D).position + Vector3(1.7, 0, 3.6)
	add_child(board)
	Game.built_loaded.connect(board.sync_parcels)


func _build_car_dealer() -> void:
	var dealer := Station.new()
	dealer.name = "CarDealer"
	dealer.kind = Station.Kind.CAR_DEALER
	dealer.position = Vector3(14, 0, 10.5)
	dealer.interact_radius = 2.4
	add_child(dealer)
	dealer.car_bought.connect(_spawn_player_car)
	Models.solid(dealer, Models.CITY + "car_hatchback.gltf", Vector3(0, 0, 0), 4.4, 0.4)
	var post := Art.box(Vector3(0.15, 2.4, 0.15), Art.WOOD)
	post.position = Vector3(-2.2, 1.2, 0)
	dealer.add_child(post)
	var l := Art.label("HONEST HANK'S CARS\nonly one previous owner", 56, Color(1, 0.95, 0.6))
	l.position = Vector3(-2.2, 3.0, 0)
	dealer.add_child(l)
	var hank := Models.put(dealer, Models.CHAR + "Rogue.glb", Vector3(-1.2, 0, 1.4), 0.72, PI)
	var found := hank.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		Models.set_loops(found[0], ["Idle"])
		found[0].play("Idle")


## Spawns (or re-spawns after load) the owned car where it was last parked.
func _spawn_player_car() -> void:
	if not Game.car_owned:
		return
	var existing := get_tree().get_first_node_in_group("car")
	if existing:
		existing.queue_free()
	var car := Car.new()
	car.name = "PlayerCar"
	car.position = Vector3(Game.car_pos[0], 0.1, Game.car_pos[2])
	car.heading = float(Game.car_pos[3])
	car.rotation.y = car.heading
	add_child(car)
	car.setup()
	car.set_parts(Game.car_parts)
	car.damage = Game.car_damage


func _build_workbench() -> void:
	var wb := Station.new()
	wb.name = "Workbench"
	wb.kind = Station.Kind.WORKBENCH
	wb.position = Vector3(4.4, 0, 6.2)
	wb.interact_radius = 1.8
	add_child(wb)
	var top := WorkbenchModel.new()
	wb.add_child(top)
	wb.bench = top
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(1.7, WorkbenchModel.TOP_Y, 0.9)
	shape.shape = slab
	shape.position.y = WorkbenchModel.TOP_Y * 0.5
	body.add_child(shape)
	wb.add_child(body)
	var lamp := OmniLight3D.new()   # warm workshop glow
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 1.2
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 1.8, 0)
	wb.add_child(lamp)
	var embers := FX.emitter(wb, Color(1.0, 0.65, 0.2), 4, 2.0, 0.05, Vector3(0.3, 0.1, 0.3), Vector3(0, 0.5, 0), true, "sphere")
	embers.position.y = 1.0
	var l := Art.label("WORKBENCH\ncraft stuff", 44, Color(1, 0.9, 0.7))
	l.position.y = 2.35
	wb.add_child(l)


func _build_sell_bin() -> void:
	var bin := Station.new()
	bin.name = "SellBin"
	bin.kind = Station.Kind.SELL_BIN
	bin.position = Vector3(6.4, 0, 6.2)
	bin.interact_radius = 1.6
	add_child(bin)
	Models.solid(bin, Models.MED + "crate_A_big.gltf", Vector3.ZERO, 5.0)
	Models.put(bin, Models.MED + "flag_red.gltf", Vector3(0.6, 1.0, 0.0), 4.0)
	var l := Art.label("SELL BIN\nturnips & wood", 44, Color(1, 0.9, 0.9))
	l.position.y = 2.2
	bin.add_child(l)


## Shady Sal lurks behind the town homes, fittingly next to a lamp that is "broken".
## Little jetty spot on the pond's east shore.
func _build_fishing_spot() -> void:
	var spot := FishingSpot.new()
	spot.name = "FishingSpot"
	spot.position = Vector3(-17.8, 0, 1.0)
	spot.position.y = Terrain.height_at(spot.position.x, spot.position.z)
	spot.interact_radius = 2.2
	var pond := PondLife.new()
	pond.name = "PondLife"
	pond.water_mat = _water_mat
	pond.game = Game
	add_child(pond)
	spot.pond = pond
	add_child(spot)
	var l := Art.label("FISHING\n(bring patience)", 40, Color(0.7, 0.9, 1.0))
	l.position.y = 1.8
	spot.add_child(l)


## Run 102: the weighing station for Gran's Pond Derby, beside the jetty.
func _build_pond_derby() -> void:
	var derby := PondDerby.new()
	derby.game = Game
	derby.position = PondDerby.SPOT
	derby.position.y = Terrain.height_at(derby.position.x, derby.position.z)
	derby.rotation.y = PI * 0.5
	add_child(derby)


## Playtest shortcut (run with  -- --derby): derby morning, stink balls and worms in pocket.
func _playtest_derby() -> void:
	Game.day = DerbyRules.FIRST_DAY
	Game.time_of_day = 0.42
	Game.add_item("groundbait", 6)
	Game.add_item("worm", 6)
	Game.day_changed.emit(Game.day)
	(get_node("PondDerby") as PondDerby).on_new_day(Game)
	player.position = PondDerby.SPOT + Vector3(1.8, 1.0, 0.6)
	Game.say("Playtest: [E] signs on at the scale. At the jetty, Crouch + [E] throws a Stink Ball, then cast into it.")


func _build_delivery_depot() -> void:
	var depot := DeliveryDepot.new()
	depot.name = "DeliveryDepot"
	depot.position = Vector3(19.0, 0, 10.5)
	depot.position.y = Terrain.height_at(depot.position.x, depot.position.z)
	depot.interact_radius = 1.8
	add_child(depot)
	Models.solid(depot, Models.MED + "crate_A_big.gltf", Vector3(0.9, 0, 0), 4.0)
	var m := Models.put(depot, Models.CHAR + "Rogue.glb", Vector3.ZERO, 0.72, PI)
	var l := Art.label("PARCEL PETE\nfast-ish delivery", 44, Color(1.0, 0.9, 0.6))
	l.position.y = 2.4
	depot.add_child(l)


func _build_fence() -> void:
	var fence := Station.new()
	fence.name = "Fence"
	fence.kind = Station.Kind.FENCE
	fence.position = Vector3(-44.0, 0, 28.0)
	fence.interact_radius = 1.8
	add_child(fence)
	Models.solid(fence, Models.MED + "crate_A_big.gltf", Vector3(0.9, 0, 0), 4.0)
	var m := Models.put(fence, Models.CHAR + "Rogue.glb", Vector3.ZERO, 0.72, PI)
	var l := Art.label("SHADY SAL\nno questions", 44, Color(0.8, 1.0, 0.8))
	l.position.y = 2.4
	fence.add_child(l)


const ROCK_SPOTS := [Vector3(-8, 0, -14), Vector3(-11.5, 0, -12), Vector3(9, 0, -16), Vector3(12, 0, -13.5), Vector3(-3, 0, -19)]


func _build_rocks() -> void:
	var rocks := Node3D.new()
	rocks.name = "Rocks"
	add_child(rocks)
	for i in ROCK_SPOTS.size():
		var r := MineRock.new()
		r.name = "Rock_%02d" % i
		r.position = ROCK_SPOTS[i]
		r.position.y = Terrain.height_at(r.position.x, r.position.z)
		rocks.add_child(r)


## The Rockfall (loose boulders) and Gran's Rock Muncher a short roll to the east.
func _build_rockfall() -> void:
	var yard := BoulderYard.new()
	yard.game = Game
	add_child(yard)
	var mill := RockCrusher.new()
	mill.game = Game
	add_child(mill)


## Gran's Sawmill: drag a whole felled trunk up its ramp.
func _build_sawmill() -> void:
	var saw := Sawmill.new()
	saw.game = Game
	add_child(saw)


## Gran's Pickle Keg beside the workbench.
func _build_pickle_keg() -> void:
	var pk := PickleKeg.new()
	pk.game = Game
	add_child(pk)


## Gran's Preserves Shelf south of the workbench.
func _build_jar_shelf() -> void:
	var js := JarShelf.new()
	js.game = Game
	add_child(js)


## Gran's Cheese Press west of the Jar Shelf.
func _build_truffle_pig() -> void:
	var pig := TrufflePig.new()
	pig.game = Game
	add_child(pig)


func _build_hay_silo() -> void:
	var hs := HaySilo.new()
	hs.game = Game
	add_child(hs)


func _build_chopping_block() -> void:
	var cb := ChoppingBlock.new()
	cb.game = Game
	add_child(cb)


func _build_stew_pot() -> void:
	var sp := StewPot.new()
	sp.game = Game
	add_child(sp)


func _build_cheese_press() -> void:
	var cp := CheesePress.new()
	cp.game = Game
	add_child(cp)


## Gran's Bread Oven beside the Pickle Keg.
func _build_bread_oven() -> void:
	var bo := BreadOven.new()
	bo.game = Game
	add_child(bo)


## Gran's Millstone beside the windmill: sail-powered flour.
func _build_flour_mill() -> void:
	var fm := FlourMill.new()
	fm.game = Game
	add_child(fm)


## Gran's Old Mine: surface entrance plus the cave itself.
func _build_mine() -> void:
	var mine := MineCave.new()
	mine.name = "Mine"
	add_child(mine)
	mine.build(self)


const CRATE_SPOTS := [Vector3(4, 0, -6), Vector3(5.2, 0, -6.4), Vector3(-6, 0, 9), Vector3(11, 0, 4), Vector3(-13, 0, -4), Vector3(2.5, 0, 12)]


## Shove-able, smashable props scattered around the farm (physics fun + plank source).
func _build_crates() -> void:
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	for i in CRATE_SPOTS.size():
		var c := PropCrate.new()
		c.name = "Crate_%02d" % i
		c.kind = "barrel" if i % 3 == 2 else "crate"
		c.game = Game
		props.add_child(c)
		c.position = CRATE_SPOTS[i] + Vector3(0, Terrain.height_at(CRATE_SPOTS[i].x, CRATE_SPOTS[i].z) + 0.05, 0)


func _build_trees() -> void:
	var trees := Node3D.new()
	trees.name = "Trees"
	add_child(trees)
	for i in TREE_SPOTS.size():
		var t := ChoppableTree.new()
		t.name = "Tree_%02d" % i
		t.position = TREE_SPOTS[i]
		trees.add_child(t)
	# Background forest clumps (not choppable, they're shy).
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for k in 26:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(42.0, 70.0)
		var pos := Vector3(cos(ang) * r, 0, sin(ang) * r)
		if pos.z > 10 and pos.z < 40:
			continue   # keep the town side open
		if Terrain.is_water(pos.x, pos.z) or Terrain.is_water(pos.x + 4, pos.z) or Terrain.is_water(pos.x - 4, pos.z):
			continue
		pos.y = Terrain.height_at(pos.x, pos.z) - 0.2
		var clump := "trees_A_large.gltf" if k % 2 == 0 else "trees_B_large.gltf"
		var clump_size := rng.randf_range(6.0, 8.0)
		var clump_yaw := rng.randf() * TAU
		if Glowcap.contains(pos.x, pos.z, 6.0) or RaceRules.on_track(pos.x, pos.z, 5.5) or CowHerd.in_yard(pos.x, pos.z, 2.0) or CowHerd.ROAM.has_point(Vector2(pos.x, pos.z)):
			continue
		if Vector2(pos.x - Windmill.SPOT.x, pos.z - Windmill.SPOT.z).length() < 15.0:
			continue   # Old Whirligig needs room for its sails, and to be seen
		Models.solid(trees, Models.MED + clump, pos, clump_size, clump_yaw, 0.6)
	# Rocks.
	for k in 14:
		var pos := Vector3(rng.randf_range(-35, 35), 0, rng.randf_range(-35, 8))
		if pos.length() < 9.0 or (Vector2(pos.x, pos.z) - Terrain.POND_CENTER).length() < Terrain.POND_RADIUS + 2.0:
			continue
		if Vector2(pos.x - MineCave.ENTRANCE.x, pos.z - MineCave.ENTRANCE.z).length() < 7.0:
			continue   # mine mouth
		if Strongbox.in_yard(pos.x, pos.z, 1.0) or RiverRaft.in_yard(pos.x, pos.z, 1.0) or GoatDrill.in_yard(pos.x, pos.z, 1.0) or ThunderHammer.in_yard(pos.x, pos.z) or ButterChurn.in_yard(pos.x, pos.z) or on_rockfall_run(pos.x, pos.z) or Sawmill.in_yard(pos.x, pos.z) or FlourMill.in_yard(pos.x, pos.z) or PickleKeg.in_yard(pos.x, pos.z) or JarShelf.in_yard(pos.x, pos.z) or StewPot.in_yard(pos.x, pos.z) or CheesePress.in_yard(pos.x, pos.z) or HaySilo.in_yard(pos.x, pos.z) or BreadOven.in_yard(pos.x, pos.z) or CowHerd.in_yard(pos.x, pos.z, 1.0) or TreasureHunt.near_site(pos.x, pos.z):
			continue
		var rock: String = ["rock_single_A.gltf", "rock_single_B.gltf", "rock_single_C.gltf", "rock_single_E.gltf"][k % 4]
		Models.solid(trees, Models.MED + rock, pos, rng.randf_range(3.0, 5.0), rng.randf() * TAU)


## Pure: the open lane boulders are rolled along (kept clear of scenery).
static func on_rockfall_run(x: float, z: float) -> bool:
	return x > -6.0 and x < 17.0 and z > -37.0 and z < -26.0


## A few ambient cars loop the road, one lane each way.
func _spawn_traffic(parent: Node3D) -> void:
	var specs := [["car_taxi.gltf", 1.0, 14.4, -40.0], ["car_hatchback.gltf", -1.0, 17.6, 30.0], ["car_sedan.gltf", 1.0, 14.4, 20.0]]
	for sp in specs:
		var t := TrafficCar.new()
		t.model = sp[0]
		t.dir = sp[1]
		t.lane_z = sp[2]
		t.position = Vector3(sp[3], 0.1, sp[2])
		t.name = "Traffic_" + String(sp[0]).get_basename()
		parent.add_child(t)
		t.setup()


## Cones, picket panels, mailboxes and a bale pyramid: things that exist to be driven into.
func _build_street_props() -> void:
	var holder := Node3D.new()
	holder.name = "StreetProps"
	add_child(holder)
	for row in KnockProp.street_layout():
		var kp := KnockProp.new()
		kp.kind = row[0]
		kp.game = Game
		kp.cluster = row[5]
		var y: float = Terrain.height_at(row[1], row[2]) + CarPhysics.road_height(row[1], row[2]) \
			+ KnockProp.KINDS[row[0]]["size"].y * 0.5 + float(row[4])
		kp.position = Vector3(row[1], y, row[2])
		kp.rotation.y = row[3]
		holder.add_child(kp)


func _build_road_and_signs() -> void:
	var town := Node3D.new()
	town.name = "Town"
	add_child(town)
	town.add_child(RoadBody.new())
	var tile := 9.6
	for k in range(-6, 7):
		var piece := "road_straight_crossing.gltf" if k == 0 else "road_straight.gltf"
		Models.put(town, Models.CITY + piece, Vector3(k * tile, 0.0, 16), 4.8, PI / 2)
	# Buildings across the road.
	var names := ["building_A", "building_C", "building_E", "building_B", "building_G", "building_F", "building_D", "building_H"]
	for k in names.size():
		var x := -36.0 + k * 10.5
		Models.solid(town, Models.CITY + names[k] + ".gltf", Vector3(x, 0, 27), 4.8, PI, 0.95)
	for k in range(-5, 6):
		Models.put(town, Models.CITY + "streetlight.gltf", Vector3(k * 10.0 + 3.0, 0, 21.2), 4.0, PI)
	Models.solid(town, Models.CITY + "car_police.gltf", Vector3(-14, 0.62, 19.2), 4.4, PI / 2)
	Models.solid(town, Models.CITY + "car_taxi.gltf", Vector3(8, 0.62, 19.2), 4.4, -PI / 2)
	Models.solid(town, Models.CITY + "car_sedan.gltf", Vector3(24, 0.62, 12.8), 4.4, PI / 2)
	Models.solid(town, Models.CITY + "car_hatchback.gltf", Vector3(-30, 0.62, 12.8), 4.4, -PI / 2)
	_spawn_traffic(town)
	Models.solid(town, Models.CITY + "bench.gltf", Vector3(-4, 0, 21.4), 4.0, PI)
	Models.solid(town, Models.CITY + "firehydrant.gltf", Vector3(2, 0, 21.4), 4.0)
	Models.solid(town, Models.CITY + "dumpster.gltf", Vector3(18, 0, 22), 4.0, PI)
	Models.solid(self, Models.CITY + "watertower.gltf", Vector3(-34, 0, -20), 8.0, 0.0, 0.5)
	var sign := Art.label("BUMPKIN BAY\nPop. 12 (and a goat)", 72, Color(1, 1, 1))
	sign.position = Vector3(-6, 2.6, 11.6)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(sign)
	var post := Art.box(Vector3(0.2, 2.0, 0.2), Art.WOOD)
	post.position = Vector3(-6, 1.0, 11.5)
	add_child(post)


func _build_spaceport() -> void:
	var port := Node3D.new()
	port.name = "Spaceport"
	port.position = Vector3(34, 0, -28)
	add_child(port)
	Models.solid(port, Models.SPACE + "landingpad_large.gltf", Vector3.ZERO, 6.0, 0.0, 1.0)
	Models.put(port, Models.SPACE + "lander_A.gltf", Vector3(0, 3.0, 0), 6.5, 0.6)
	Models.solid(port, Models.SPACE + "structure_tall.gltf", Vector3(-11, 0, -2), 5.0, 0.0, 0.8)
	Models.solid(port, Models.SPACE + "windturbine_tall.gltf", Vector3(11, 0, -6), 4.5, -0.5, 0.4)
	Models.solid(port, Models.SPACE + "cargo_B_stacked.gltf", Vector3(-9, 0, 7), 3.0, 0.3)
	Models.solid(port, Models.SPACE + "solarpanel.gltf", Vector3(-3, 0, -11), 4.0, 0.2)
	Models.solid(port, Models.SPACE + "spacetruck.gltf", Vector3(-1, 0, 10), 4.4, 2.6)
	var gran := GranRocket.new()
	gran.name = "GranRocket"
	gran.position = Vector3(-9.0, 0, 13.0)   # out front where you can see it
	port.add_child(gran)
	var console := LaunchConsole.new()
	console.name = "LaunchConsole"
	console.position = Vector3(-12.2, 0, 15.4)
	console.rotation.y = -0.6
	port.add_child(console)
	var l := Art.label("SPACEPORT\nlunch is finally over", 100, Color(0.85, 0.95, 1))
	l.position = Vector3(0, 4.5, 9.0)
	l.visibility_range_end = 0.0
	port.add_child(l)


func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Rolling low-poly hills ring the valley, with forest on the near ones.
	for k in 26:
		var ang := k * TAU / 26.0 + rng.randf_range(-0.06, 0.06)
		var r := rng.randf_range(115.0, 140.0)
		var hill := Art.sphere(1.0, Color(0.27, 0.47, 0.3).lerp(Color(0.38, 0.55, 0.38), rng.randf()), 5, 7)
		hill.scale = Vector3(rng.randf_range(28, 45), rng.randf_range(14, 30), rng.randf_range(22, 35))
		var yaw := rng.randf() * TAU
		r = RaftRules.hill_clear_radius(ang, r, Vector2(hill.scale.x, hill.scale.z), yaw)
		hill.position = Vector3(cos(ang) * r, -4.0, sin(ang) * r)
		hill.rotation.y = yaw
		add_child(hill)
	for k in 30:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(80.0, 105.0)
		var clump := "trees_A_large.gltf" if k % 2 == 0 else "trees_B_large.gltf"
		var fp := Vector3(cos(ang) * r, 0, sin(ang) * r)
		if Terrain.is_water(fp.x, fp.z):
			continue
		fp.y = Terrain.height_at(fp.x, fp.z) - 0.3
		Models.put(self, Models.MED + clump, fp, rng.randf_range(9.0, 13.0), rng.randf() * TAU)
	# Clouds.
	for k in 9:
		var c := Models.put(self, Models.MED + ("cloud_big.gltf" if k % 2 == 0 else "cloud_small.gltf"),
			Vector3(rng.randf_range(-90, 90), rng.randf_range(38, 55), rng.randf_range(-90, 60)), rng.randf_range(4.0, 7.0), rng.randf() * TAU)
		_clouds.append(c)
	# Grass: bends underfoot, can be cut for hay, hides a crouching farmer.
	var meadow := Meadow.new()
	meadow.game = Game
	add_child(meadow)


func _build_flowers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var colors := [Color(1.0, 0.85, 0.2), Color(1.0, 0.45, 0.55), Color(0.95, 0.95, 1.0), Color(0.6, 0.5, 1.0), Color(1.0, 0.55, 0.2)]
	var spots: Array[Transform3D] = []
	var tints: Array[Color] = []
	var centers: Array[Vector3] = []
	while centers.size() < 34:
		var c := Vector3(rng.randf_range(-45, 45), 0, rng.randf_range(-45, 10))
		if abs(c.x) < 7 and abs(c.z) < 14:
			continue
		if c.x > 8 and c.x < 21 and c.z > -2 and c.z < 11:
			continue
		if c.x > 22 and c.z < -14:
			continue
		if c.x > -17 and c.x < -8 and c.z > -6 and c.z < 3:
			continue
		if Strongbox.in_yard(c.x, c.z, 1.5) or RiverRaft.in_yard(c.x, c.z, 1.5) or GoatDrill.in_yard(c.x, c.z, 1.5) or ThunderHammer.in_yard(c.x, c.z) or ButterChurn.in_yard(c.x, c.z) or Terrain.height_at(c.x, c.z) < -0.4 or on_rockfall_run(c.x, c.z) or Sawmill.in_yard(c.x, c.z) or FlourMill.in_yard(c.x, c.z) or PickleKeg.in_yard(c.x, c.z) or JarShelf.in_yard(c.x, c.z) or StewPot.in_yard(c.x, c.z) or CheesePress.in_yard(c.x, c.z) or HaySilo.in_yard(c.x, c.z) or BreadOven.in_yard(c.x, c.z) or SoapGarage.in_yard(c.x, c.z) or Windmill.in_yard(c.x, c.z) or CowHerd.in_yard(c.x, c.z, 1.5):
			continue
		centers.append(c)
	for c in centers:
		var col: Color = colors[rng.randi() % colors.size()]
		for k in rng.randi_range(6, 14):
			var p := c + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
			p.y = Terrain.height_at(p.x, p.z)
			if Wet.flood_value(p.x, p.z) < 0.99:
				p.y -= 5.0   # no daisies in the puddles (hidden, so the colour list stays in step)
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), p))
			tints.append(col.lightened(rng.randf_range(-0.1, 0.15)))
	var stem := CylinderMesh.new()
	stem.top_radius = 0.015
	stem.bottom_radius = 0.02
	stem.height = 0.32
	stem.radial_segments = 4
	stem.rings = 1
	var head := SphereMesh.new()
	head.radius = 0.08
	head.height = 0.12
	head.radial_segments = 6
	head.rings = 2
	for pass_i in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = pass_i == 1
		mm.mesh = stem if pass_i == 0 else head
		mm.instance_count = spots.size()
		for k in spots.size():
			var xf := spots[k]
			xf.origin.y += 0.16 if pass_i == 0 else 0.33
			mm.set_instance_transform(k, xf)
			if pass_i == 1:
				mm.set_instance_color(k, tints[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var fm := ShaderMaterial.new()
		fm.shader = Toon.TOON
		fm.set_shader_parameter("albedo_color", Color(0.3, 0.55, 0.25) if pass_i == 0 else Color.WHITE)
		fm.set_shader_parameter("use_vertex_color", pass_i == 1)
		mmi.material_override = fm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	# Butterflies hang around the flower patches during the day.
	for k in 10:
		var b := Critter.new()
		b.kind = Critter.Kind.BUTTERFLY
		b.roam = 2.5
		b.position = centers[k * 3 % centers.size()]
		add_child(b)
		_day_critters.append(b)


func _build_critters() -> void:
	var coop := HenHouse.new()
	coop.name = "HenHouse"
	add_child(coop)
	for k in 4:
		var c := Critter.new()
		c.name = "Chicken_%d" % k
		c.kind = Critter.Kind.CHICKEN
		c.roam = 2.8
		c.position = Vector3(-8.0 + k * 0.6, 0, 6.5 + (k % 2) * 0.8)
		add_child(c)
	# Wild rabbits in the meadow beyond the farm: they bolt when you get close.
	for k in 6:
		var r := Critter.new()
		r.name = "Rabbit_%d" % k
		r.kind = Critter.Kind.RABBIT
		r.roam = 3.0
		var ang := k * 1.05 + 0.4
		r.position = Vector3(cos(ang) * (16.0 + k * 1.5), 0, sin(ang) * (16.0 + k * 1.5) - 6.0)
		add_child(r)
	var ostrich := Critter.new()
	ostrich.name = "Ostrich"
	ostrich.kind = Critter.Kind.OSTRICH
	ostrich.roam = 4.0
	ostrich.position = Vector3(31.0, 0, -8.0)
	add_child(ostrich)
	var course := JumpCourse.new()
	course.name = "JumpCourse"
	add_child(course)
	var goat := Critter.new()
	goat.name = "Goat"
	goat.kind = Critter.Kind.GOAT
	goat.roam = 3.5
	goat.position = Vector3(-12, 0, 8.5)
	add_child(goat)
	for f in 2:
		for k in 5:
			var bird := Critter.new()
			bird.kind = Critter.Kind.BIRD
			bird.roam = 28.0 + f * 12.0
			bird.position = Vector3(f * 10.0 - 5.0, 26.0 + f * 6.0 + k * 0.6, -10.0)
			bird.set("_phase", k * 0.09 + f * 2.0)
			add_child(bird)
			_day_critters.append(bird)
	# Fireflies over the farm and the pond at night.
	for spot in [Vector3(0, 1.0, 0), Vector3(Terrain.POND_CENTER.x, 0.6, Terrain.POND_CENTER.y), Vector3(-14, 1.2, 6)]:
		var ff := FX.emitter(self, Color(0.95, 1.0, 0.45), 26, 5.0, 0.07, Vector3(7, 1.2, 7), Vector3(0, 0.05, 0), true, "sphere")
		ff.position = spot
		ff.emitting = false
		_fireflies.append(ff)


func _lamp(pos: Vector3, energy_range: float = 9.0, bulb: bool = true) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.78, 0.45)
	l.omni_range = energy_range
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	l.visible = false
	add_child(l)
	_lamps.append(l)
	if bulb:
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		b.mesh = sm
		b.material_override = _lamp_mat
		b.position = pos
		add_child(b)


func _build_lamps() -> void:
	_lamp_mat = ShaderMaterial.new()
	_lamp_mat.shader = Toon.TOON
	_lamp_mat.set_shader_parameter("albedo_color", Color(0.5, 0.35, 0.15))
	_lamp_mat.set_shader_parameter("emission_color", Vector3(1.0, 0.72, 0.3))
	# Streetlights along the road (bulb hangs over the pavement).
	for k in range(-5, 6):
		_lamp(Vector3(k * 10.0 + 3.0, 3.6, 20.3))
	# Porch lanterns.
	for p in [Vector3(-13, 2.6, 1.6), Vector3(14, 2.8, 7.3), Vector3(-4.8, 1.3, 4.8), Vector3(4.8, 1.3, 4.8), Vector3(34, 2.5, -19)]:
		var post := Art.box(Vector3(0.12, p.y, 0.12), Art.WOOD.darkened(0.2))
		post.position = Vector3(p.x, p.y * 0.5, p.z)
		add_child(post)
		_lamp(p + Vector3(0, 0.15, 0), 8.0)


## Flat signs get a twin on the back so they read correctly from both sides.
func _mirror_signs() -> void:
	for n in find_children("*", "Label3D", true, false):
		var l := n as Label3D
		if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			continue
		l.double_sided = false
		var back := l.duplicate() as Label3D
		back.rotation.y += PI
		l.get_parent().add_child(back)


func _build_bounds() -> void:
	for p in [Vector3(0, -5, -78), Vector3(0, -5, 78)]:
		var w := Art.solid_box(self, p, Vector3(160, 40, 1), Color(0, 0, 0, 0))
		w.get_child(1).visible = false
	for p in [Vector3(-78, -5, 0), Vector3(78, -5, 0)]:
		var w := Art.solid_box(self, p, Vector3(1, 40, 160), Color(0, 0, 0, 0))
		w.get_child(1).visible = false


func _update_barks(delta: float) -> void:
	if Game.talking:
		return
	var near_npc: Npc = null
	for n in _npcs:
		if not n.indoors and n.global_position.distance_to(player.global_position) < 4.0:
			near_npc = n
			break
	var r := Npc.bark_tick(_bark_t, delta, near_npc != null and player.vehicle == null)
	_bark_t = r["timer"]
	if r["fire"]:
		_bark_n += 1
		var fb := Npc.fresh_bark(Game.reputation, _bark_n, _bark_last, Game.loot_count() > 0, near_npc.npc_name, Police.is_night(Game.time_of_day))
		_bark_n = fb["idx"]
		_bark_last = fb["line"]
		Game.say("%s: \"%s\"" % [near_npc.npc_name, fb["line"]])
