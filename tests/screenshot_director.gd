extends Node
## QA helper: when the game is started with  -- --shots=<dir>  it sets up a few
## scenes, saves screenshots and quits. Never active in normal play.

var out_dir := ""
var main: Node3D


func _ready() -> void:
	main = get_parent()
	Game.clock_running = false
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _wanted(file: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			return file.substr(0, 2) in a.trim_prefix("--only=").split(",")
	return true


func _shot(file: String) -> void:
	if not _wanted(file):
		return
	await _wait(20)
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(file))
	print("saved ", file)


func _view(p: Player, t: float, pos: Vector3, yaw: float, pitch: float, zoom: float, file: String) -> void:
	if not _wanted(file):
		return
	Game.time_of_day = t
	p.global_position = pos
	p._yaw = yaw
	p._pitch = pitch
	p._zoom = zoom
	p._pivot.global_position = pos + Vector3(0, 1.4, 0)
	await _wait(45)
	await _shot(file)


func _run() -> void:
	var p: Player = main.player
	if OS.get_cmdline_user_args().has("--only=wm"):
		await _worm_shots(p)
	if OS.get_cmdline_user_args().has("--only=tc"):
		await _torch_shots(p)
	if OS.get_cmdline_user_args().has("--only=fl"):
		await _flame_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=bl"):
		await _bellows_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=fo"):
		await _fossil_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=gt"):
		await _gran_tin_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=es"):
		await _eye_shine_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=wl"):
		await _wish_lantern_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=sf"):
		await _starfall_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=pd"):
		await _pond_derby_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=bp"):
		await _back_patch_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=cw"):
		await _water_cart_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=wp"):
		await _woodpile_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=os"):
		await _ostrich_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=gs"):
		await _good_strike_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=fr"):
		await _fiddle_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=rb"):
		await _robin_friend_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=wc"):
		await _charm_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=lf"):
		await _litter_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=rg"):
		await _ring_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=pf"):
		await _perf_probe(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=h1"):
		await _hearth_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=c1"):
		await _cosy_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=v1"):
		await _bike_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=b2"):
		await _notch_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=b1"):
		await _book_play(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=s1"):
		await _safe_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=tw"):
		await _tow_play(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=s2"):
		await _safe_play(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=i1"):
		await _deep_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=i2"):
		await _deep_play(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=y5"):
		var c := Vector3(RiverAngler.pool().x, Terrain.WATER_LEVEL, RiverAngler.pool().y)
		Game.time_of_day = 0.42
		p.global_position = c + Vector3(12.0, 1.5, 8.0)
		_free_cam(c + Vector3(4.0, 5.5, 13.0), c + Vector3(-9.0, 0.5, -1.0), 60.0)
		await _wait(30)
		await _now("y5_pool.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=y3"):
		await _whisker_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=y4"):
		await _whisker_play(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=y1"):
		await _raft_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=y2"):
		await _raft_play(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=o2")):
		await _orchard_play(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=o1")):
		await _orchard_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=g2")):
		await _drill_play(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=g1")):
		await _drill_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=q1")):
		await _thunder_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=t1")):
		await _tree_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=u1")):
		await _churn_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=m1")):
		await _cow_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=x1")):
		await _loot_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--find-spots"):
		await _find_spots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=w1")):
		await _windmill_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=g1")):
		await _pig_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=k1")):
		await _chop_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=o1")):
		await _oven_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=s1")):
		await _stew_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=c1")):
		await _cheese_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=h1")):
		await _silo_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=j1")):
		await _jar_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=k1")):
		await _keg_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=f1")):
		await _flour_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=m0"):
		await _map_before(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=p")):
		await _puddle_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=rg")):
		await _derby_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=7")):
		await _heist_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=21,22,23,24,25"):
		await _pet_action_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=26"):
		await _whistle_shot(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=a1")):
		await _hunt_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=a0"):
		await _hunt_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=d0"):
		await _deer_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=d2"):
		var herd := main.get_node("DeerHerd") as DeerHerd
		herd.set_process(false)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		for i in DeerHerd.GLADES.size():
			var g: Vector2 = DeerHerd.GLADES[i]
			herd.glade = g
			for k in herd.deer.size():
				herd.deer[k].reset(Vector3(g.x + (k - 1) * 2.4, 0, g.y - k * 0.8), 1.2 * k)
				herd.deer[k].step(0.05, null)
			await _view(p, 0.45, Vector3(g.x, 0.1, g.y + 9.0), 0.0, -0.55, 11.0, "d2_glade%d.png" % i)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=d1")):
		await _deer_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=n0"):
		await _town_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=n1"):
		await _town_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=h2"):
		await _coop_real_input(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=h1"):
		await _coop_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=h0"):
		await _coop_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=t0"):
		await _treasure_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=t1"):
		await _treasure_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=s1"):
		await _sawmill_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=s0"):
		await _sawmill_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=c0"):
		await _crusher_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=c1"):
		await _crusher_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=gc0"):
		await _cart_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=gc2"):
		await _cart_corner(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=gc1"):
		await _cart_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=w"):
		await _barrow_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=g0"):
		await _farm_overview(p, "g0_farm.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=g1"):
		await _goose_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=greal"):
		await _goose_real_input(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=perf"):
		await _perf_shot(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=20"):
		await _pet_shots(p, "20")
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=w1")):
		await _windmill_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=m0"):
		Game.story_act = Story.act_count()
		Game.story_advanced.emit(Game.story_act)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(60)
		await _view(p, 0.45, Vector3(34, 0.2, -16), 0.15, -0.12, 11.0, "m0_before.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=m0real"):
		await _space_real_input(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=m1,")):
		await _space_shots(p)
		get_tree().quit()
		return
	if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=k1")):
		await _rock_after(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=b0"):
		await _house_before(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=b1,b2,b3,b4,b5,b6,b7,b8"):
		await _house_after(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=b9"):
		await _house_walk(p)
		get_tree().quit()
		return
	# Prepare a farm in mixed states so the shot shows every stage.
	var plots := get_tree().get_nodes_in_group("daily").filter(func(n): return n is FarmPlot)
	for i in plots.size():
		var plot: FarmPlot = plots[i]
		if i % 4 == 0:
			continue
		plot.state = FarmPlot.State.TILLED if i % 4 == 1 else FarmPlot.State.PLANTED
		plot.watered = i % 3 == 0
		plot.growth = (i / 4) % 3
		plot.from_dict(plot.to_dict())
	Game.add_item("turnip", 3)
	Game.add_item("wood", 6)

	Game.time_of_day = 0.42
	p.global_position = Vector3(0, 0.1, 6.5)
	p._yaw = 0.0
	p._pitch = -0.5
	p._zoom = 8.0
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	Game.say("Welcome to Bumpkin Bay! Press H for help.")
	if _wanted("99_logs.png") and OS.get_cmdline_user_args().has("--only=99"):
		var tree: ChoppableTree = main.get_node("Trees/Tree_00")
		Game.set_tool(GameState.Tool.AXE)
		p.global_position = tree.global_position + Vector3(0, 0.1, 3.5)
		p._yaw = 0.0
		p._pitch = -0.3
		p._zoom = 8.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		p.global_position = tree.global_position + Vector3(2.5, 0.1, 3.0)   # swing from the south-east: it falls north-west
		p._yaw = -0.6
		for i in 3:
			tree.interact(Game)
		await _wait(38)
		await _shot("99_fall_mid.png")
		await _wait(70)
		await _shot("99_logs.png")
		print("LOGS ", get_tree().get_nodes_in_group("pickup").size())
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=30"):
		await _farm_overview(p, "30_farm.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=31,32,33,34,35,36"):
		await _farm_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=40"):
		await _car_before_shot(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=41,42,43,44,45"):
		await _car_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=50,51,52,53,54,55,56,57"):
		await _fishing_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=60,61,62,63,64,65,66"):
		await _timber_and_bug_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=70,71,72,73"):
		var md: Meadow = p.meadow()
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		var spot := Vector2(9.5, -8.0)
		for o in main.get_node("Trees").get_children():
			(o as Node3D).visible = (o as Node3D).global_position.distance_to(Vector3(spot.x, 0, spot.y)) > 8.0
		var at := Vector3(spot.x, 0.1, spot.y + 0.4)
		p._model.rotation.y = PI * 0.75
		await _view(p, 0.70, at, 0.15, -0.42, 6.0, "70_meadow.png")
		p._model.rotation.y = PI
		await _wait(5)
		Game.add_item("scythe", 1)
		Game.set_tool(GameState.Tool.HOE)
		p.global_position = at
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		await _wait(20)
		var before := md.tall_count(p.global_position, 3.0)
		Engine.time_scale = 0.12   # slow motion: software frames are too long to catch a 0.2s slash
		print("SWING cut=", p.swing_grass(), " tall before=", before)
		await get_tree().create_timer(0.3, true, false, true).timeout   # outlast the hit-stop
		Engine.time_scale = 0.12
		p._sweep_arc(Meadow.SCYTHE_RADIUS, 360.0)
		md._blade_burst(p.global_position + Vector3(1.4, 0.4, 0.3), p.global_position, 0.3)
		md._blade_burst(p.global_position + Vector3(-1.2, 0.4, 0.8), p.global_position, 0.9)
		await _wait(3)
		var img := get_viewport().get_texture().get_image()
		img.save_png(out_dir.path_join("71_scythe_swing.png"))
		Engine.time_scale = 1.0
		await _wait(6)
		await _shot("72_stubble_hay.png")
		print("PICKUPS ", get_tree().get_nodes_in_group("pickup").size(), " hay in pockets ", Game.count("hay"))
		var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
		Game.add_item("hay_bale", 1)
		bw.place("hay_bale", Vector3(-4, 0, 16 - 22), 0, Game)
		var top := Vector3(-4, Terrain.height_at(-4, -6) + 3.4, -6)
		p.global_position = top
		p.velocity = Vector3.ZERO
		p._yaw = 0.5
		p._pitch = -0.2
		p._zoom = 6.0
		p._pivot.global_position = top
		Input.action_press("jump")
		var peak := 0.0
		var shot := false
		for i in 240:
			await get_tree().physics_frame
			if i % 20 == 0:
				print("  y=", p.global_position.y, " vy=", p.velocity.y, " floor=", p.is_on_floor())
			if p.velocity.y > 6.0 and not shot:
				shot = true
				print("BOUNCE vy=", p.velocity.y)
				await _wait(2)
				get_viewport().get_texture().get_image().save_png(out_dir.path_join("73_hay_bounce.png"))
		Input.action_release("jump")
		print("BOUNCED ", shot)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=88"):
		var gr: GranRocket = main.get_node("Spaceport/GranRocket")
		Game.time_of_day = 0.45
		Game.total_earned = 200
		var rp := gr.global_position + Vector3(-9, 0.1, 2)
		p.global_position = rp
		p._yaw = -1.57
		p._pitch = -0.15
		p._zoom = 9.0
		p._pivot.global_position = rp + Vector3(0, 1.4, 0)
		await _wait(45)
		await _shot("88_rocket_wreck.png")
		Game.story_act = 4
		gr.set_stage(4, false)
		await _wait(30)
		await _shot("88_rocket_almost.png")
		Game.story_act = 5
		gr.set_stage(5, true)
		await _wait(50)
		await _shot("88_rocket_done.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=95"):
		var bw: BuildWorld = main.get_node("BuildWorld")
		Game.time_of_day = 16.5
		Game.add_item("fence_panel", 6)
		Game.add_item("stone_wall", 3)
		Game.set_tool(GameState.Tool.BUILD)
		p.global_position = Vector3(4, Terrain.height_at(4, -4), -4)
		p._yaw = 0.0
		p._pitch = -0.35
		p._zoom = 7.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		for i in 4:
			bw.place("fence_panel", Vector3(0 + i * 2, 0, -8), 0, Game)
		bw.place("fence_panel", Vector3(6, 0, -6), 1, Game)
		bw.place("stone_wall", Vector3(-2, 0, -6), 1, Game)
		bw.place("stone_wall", Vector3(-2, 0, -4), 1, Game)
		await _wait(30)
		p._model.rotation.y = 0.0
		p.global_position = Vector3(1, Terrain.height_at(1, -3.0), -3.0)
		await _wait(3)
		p._model.rotation.y = PI
		await _wait(10)
		await _shot("95_build_mode.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=93"):
		var bw3: BuildWorld = main.get_node("BuildWorld")
		Game.time_of_day = 20.0
		Game.add_item("campfire", 1)
		Game.add_item("rabbit_meat", 2)
		var p3: Player = main.player
		p3.global_position = Vector3(4, Terrain.height_at(4, -2), -2)
		p3._yaw = 1.0
		p3._pitch = -0.35
		p3._zoom = 5.5
		p3._pivot.global_position = p3.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		bw3.place("campfire", Vector3(4, 0, -5), 0, Game)
		await _wait(30)
		var cf: CampfireSpot = null
		for n in get_tree().get_nodes_in_group("interactable"):
			if n is CampfireSpot:
				cf = n
		cf.interact(Game)
		await _wait(60)
		await _shot("93_campfire.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=94"):
		var bw4: BuildWorld = main.get_node("BuildWorld")
		Game.time_of_day = 15.5
		Game.add_item("wood_floor", 6)
		Game.add_item("wood_wall", 6)
		p.global_position = Vector3(4, Terrain.height_at(4, -2), -2)
		p._yaw = 0.3
		p._pitch = -0.4
		p._zoom = 8.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		for fx in 2:
			for fz in 2:
				bw4.place("wood_floor", Vector3(fx * 2, 0, -8 + fz * 2), 0, Game)
		bw4.place("wood_wall", Vector3(0, 0, -9), 0, Game)
		bw4.place("wood_wall", Vector3(2, 0, -9), 0, Game)
		bw4.place("wood_wall", Vector3(-1, 0, -8), 1, Game)
		bw4.place("wood_wall", Vector3(-1, 0, -6), 1, Game)
		Game.add_item("wood_door", 2)
		Game.add_item("wood_roof", 4)
		bw4.place("wood_door", Vector3(2, 0, -7), 0, Game)
		bw4.place("wood_roof", Vector3(0, 0, -8), 0, Game)
		bw4.place("wood_roof", Vector3(2, 0, -8), 0, Game)
		var lg4 := WoodLog.new()
		lg4.game = Game
		main.add_child(lg4)
		lg4.global_position = Vector3(5, Terrain.height_at(5, -4) + 0.6, -4)
		await _wait(40)
		lg4.chop_into_planks()
		await _wait(8)
		await _shot("94_wood_build.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=91"):
		Game.time_of_day = 0.55
		var goat := main.get_node("Goat") as Critter
		goat.tamed = true
		Game.add_item("saddle", 1)
		p.global_position = Vector3(2, Terrain.height_at(2, 2), 2)
		goat.global_position = p.global_position + Vector3(1.6, 0, 0)
		p._yaw = 0.0
		p._pitch = -0.3
		p._zoom = 6.0
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		p.mount_critter(goat)
		p._model.rotation.y = PI
		Input.action_press("move_forward")
		Input.action_press("sprint")
		await _wait(50)
		p._yaw = 0.5
		await _wait(20)
		await _shot("91_riding.png")
		Input.action_release("move_forward")
		Input.action_release("sprint")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=90"):
		Game.time_of_day = 0.55
		Game.car_owned = true
		Game.car_parts = ["turbo_engine", "offroad_wheels", "rocket_booster"]
		main._spawn_player_car()
		var car := get_tree().get_first_node_in_group("car") as Car
		car.global_position = Vector3(6, Terrain.height_at(6, 6) + 0.1, 6)
		p.global_position = Vector3(2, Terrain.height_at(2, 6), 6)
		p._yaw = 1.2
		p._pitch = -0.25
		p._zoom = 8.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(20)
		car._flame.emitting = true
		await _wait(20)
		await _shot("90_car_parts.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=92"):
		Game.time_of_day = 0.6
		var rb := main.get_node("Rabbit_0") as Critter
		p.global_position = Vector3(4, Terrain.height_at(4, -2), -2)
		rb.home = Vector3(5.2, 0, 0.0)
		rb.position = rb.home
		rb.global_position = Vector3(5.2, Terrain.height_at(5.2, 0.0), 0.0)
		p._yaw = 0.3
		p._pitch = -0.4
		p._zoom = 6.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		p._zoom = 3.5
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		rb.set_process(false)
		await _wait(30)
		await _shot("92_hunting.png")
		rb.set_process(true)
		rb.bonk(Game)
		await _wait(25)
		await _shot("92_hunting_bonk.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=98"):
		var bw8: BuildWorld = main.get_node("BuildWorld")
		Game.time_of_day = 0.45
		Game.add_item("storage_chest", 1)
		Game.add_item("wood", 4)
		var p8: Player = main.player
		var base := Vector3(4, Terrain.height_at(4, -2), -2)
		p8.global_position = base
		p8._yaw = 1.0
		p8._pitch = -0.4
		p8._zoom = 7.0
		p8._pivot.global_position = p8.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		bw8.place("storage_chest", Vector3(6, 0, -5), 0, Game)
		await _wait(20)
		for n in get_tree().get_nodes_in_group("interactable"):
			if n is ChestSpot:
				n.interact(Game)
		var tr := ChoppableTree.new()
		tr.name = "ShotTree"
		main.add_child(tr)
		tr.global_position = Vector3(2.5, Terrain.height_at(2.5, -7), -7)
		await _wait(5)
		tr.hits = 2
		Game.current_tool = GameState.Tool.AXE
		tr.interact(Game)
		await _wait(22)
		await _shot("98_timber_chest.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=87"):
		var bw9: BuildWorld = main.get_node("BuildWorld")
		Game.time_of_day = 0.45
		Game.add_item("anvil", 1)
		Game.add_item("copper_ingot", 2)
		var p9: Player = main.player
		p9.global_position = Vector3(4, Terrain.height_at(4, -2), -2)
		p9._yaw = 1.0
		p9._pitch = -0.4
		p9._zoom = 6.0
		p9._pivot.global_position = p9.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		bw9.place("anvil", Vector3(6, 0, -5), 0, Game)
		await _wait(20)
		var tr9 := ChoppableTree.new()
		main.add_child(tr9)
		tr9.global_position = Vector3(2.5, Terrain.height_at(2.5, -7), -7)
		await _wait(5)
		Game.current_tool = GameState.Tool.AXE
		tr9.interact(Game)
		for n in get_tree().get_nodes_in_group("interactable"):
			if n is AnvilSpot:
				n.interact(Game)
		await _wait(8)
		await _shot("87_anvil_chips.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=84"):
		var d84 := 3
		while Weather.for_day(d84) != Weather.STORM:
			d84 += 1
		Game.day = d84
		Game.time_of_day = 0.45
		var p84: Player = main.player
		p84.global_position = Vector3(4, Terrain.height_at(4, -2), -2)
		p84._yaw = 1.0
		p84._pitch = -0.1
		p84._zoom = 6.0
		main._rain_level = 0.9
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		await _shot("84_storm_calm.png")
		main._bolt_age = 0.02
		main._bolt_timer = 99.0
		await _wait(1)
		await _shot("84_storm_flash.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=85"):
		var d85 := 3
		while Weather.for_day(d85) != Weather.RAIN:
			d85 += 1
		Game.day = d85
		Game.time_of_day = 0.45
		Game.add_item("slingshot", 1)
		Game.add_item("stone", 5)
		Game.set_tool(GameState.Tool.SLINGSHOT)
		var p85: Player = main.player
		p85.global_position = Vector3(4, Terrain.height_at(4, -2), -2)
		p85._yaw = 1.0
		p85._pitch = -0.2
		p85._zoom = 5.0
		main._rain_level = 0.55
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		p85._fire_slingshot()
		await _wait(8)
		await _shot("85_rain_slingshot.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=86"):
		var bw10: BuildWorld = main.get_node("BuildWorld")
		Game.time_of_day = 0.8
		Game.add_item("invention_bench", 1)
		Game.add_item("copper_ingot", 2)
		Game.add_item("gem", 1)
		Game.add_item("plank", 1)
		var p10: Player = main.player
		p10.global_position = Vector3(4, Terrain.height_at(4, -2), -2)
		p10._yaw = 1.0
		p10._pitch = -0.35
		p10._zoom = 5.0
		p10._pivot.global_position = p10.global_position + Vector3(0, 1.4, 0)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		await _wait(10)
		bw10.place("invention_bench", Vector3(6, 0, -5), 0, Game)
		await _wait(20)
		for n in get_tree().get_nodes_in_group("interactable"):
			if n is InventionSpot:
				n.interact(Game)
		await _wait(6)
		await _shot("86_invention_bench.png")
		get_tree().quit()
		return
	if "--only=80,81,82,83,84,85" in OS.get_cmdline_user_args():
		await _mine_shots(p)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=96"):
		Game.time_of_day = 0.45
		p.global_position = Vector3(Terrain.POND_CENTER.x + 8.0, 0.1, Terrain.POND_CENTER.y + 1.0)
		p._yaw = 1.57
		p._pitch = -0.35
		p._zoom = 9.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		await _wait(20)
		await _shot("96_pond_foam.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=97"):
		var wb: Node3D = main.get_node("Workbench")
		Game.time_of_day = 19.5
		Game.add_item("wood", 2)
		p.global_position = wb.global_position + Vector3(0, 0.1, 3.5)
		p._yaw = 0.0
		p._pitch = -0.3
		p._zoom = 6.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		await _wait(20)
		wb.interact(Game)
		await _wait(8)
		await _shot("97_workbench.png")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--only=89"):
		var rock: MineRock = main.get_node("Rocks/Rock_00")
		Game.set_tool(GameState.Tool.PICKAXE)
		main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
		p.global_position = rock.global_position + Vector3(0, 0.1, -3.5)
		p._yaw = 0.0
		p._pitch = -0.3
		p._zoom = 5.0
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		rock.interact(Game)
		await _wait(6)
		await _shot("89_rock_chips.png")
		Game.add_item("glider", 1)
		p._set_glider_wing(true)
		for i in 2:
			rock.interact(Game)
		await _wait(30)
		await _shot("89_rock_cracked.png")
		rock.interact(Game)
		await _wait(12)
		await _shot("89_rock_broken.png")
		print("CHUNKS ", get_tree().get_nodes_in_group("pickup").size())
		get_tree().quit()
		return
	await _shot("01_farm.png")
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)

	p.global_position = Vector3(12, 0.1, 13)
	p._yaw = -0.9
	p._pitch = -0.35
	p._zoom = 11.0
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	await _wait(30)
	await _shot("02_store_and_bin.png")

	p.global_position = Vector3(26, 0.1, -10)
	p._yaw = -0.5
	p._pitch = -0.15
	p._zoom = 9.0
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	await _wait(30)
	await _shot("03_spaceport.png")

	await _view(p, 0.74, Vector3(-6, 0.1, 5), 0.7, -0.38, 11.0, "04_sunset_house.png")
	await _view(p, 0.97, Vector3(2, 0.1, 15), 0.25, -0.3, 10.0, "05_night_town.png")
	await _view(p, 0.40, Vector3(-17, 0.1, 9), 1.9, -0.42, 9.0, "06_pond_animals.png")
	await _view(p, 0.88, Vector3(0, 0.1, 7), 0.0, -0.55, 9.0, "07_night_farm.png")
	await _view(p, 0.93, Vector3(-4, 0.1, 13), PI, -0.25, 11.0, "08_night_shops.png")
	# Furniture room + crates at night (lantern glow).
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	for id in ["wood_floor", "wood_table", "wood_chair", "lantern", "wood_wall"]:
		Game.add_item(id, 3)
	for cx in [0, 2]:
		bw.place("wood_floor", Vector3(-2 + cx, 0, 3), 0, Game)
	bw.place("wood_table", Vector3(-2, 0, 3), 0, Game)
	bw.place("wood_chair", Vector3(0, 0, 3), 0, Game)
	bw.place("lantern", Vector3(2, 0, 3), 0, Game)
	bw.place("wood_wall", Vector3(-2, 0, 1), 0, Game)
	await _view(p, 0.95, Vector3(-1, 0.1, 7), 0.0, -0.3, 6.0, "09_furniture_night.png")
	# Bed + dropped items with contact shadows.
	Game.add_item("wood_bed", 1)
	bw.place("wood_bed", Vector3(-4, 0, 3), 0, Game)
	p.global_position = Vector3(-1, 0.1, 6)
	p._model.rotation.y = PI
	for it in ["stone", "stone", "gem", "wood", "copper_ore"]:
		Game.add_item(it, 1)
	for i in 5:
		p.drop_item()
		await _wait(8)
	await _view(p, 0.5, Vector3(-1, 0.1, 6.5), 0.0, -0.4, 6.5, "10_bed_and_drops.png")
	# Targeting check: stand south of a plot facing north (-Z) and see what we'd use.
	p.global_position = Vector3(-1, 0.1, 4.6)
	p._model.rotation.y = PI     # facing -Z
	await _wait(3)
	p._find_target()
	print("TARGET_CHECK plot -> ", p.target.name if p.target else "none")
	p.global_position = Vector3(6.4, 0.1, 8.2)
	p._model.rotation.y = PI
	await _wait(3)
	p._find_target()
	print("TARGET_CHECK sellbin -> ", p.target.name if p.target else "none")
	p.play_action("1H_Melee_Attack_Chop", 0.5)
	await get_tree().physics_frame
	print("ANIM_CHECK ", p._anim.current_animation, " t=", p._action_time)
	get_tree().quit()


## Felled trunk, bucking, domino, meadow critters and the Firefly Jar at night.
func _timber_and_bug_shots(p: Player) -> void:
	await _domino_shot(p)
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	var tree: ChoppableTree = main.get_node("Trees/Tree_05")   # open ground west of the farm
	var base := tree.global_position
	Game.set_tool(GameState.Tool.AXE)
	p.global_position = base + Vector3(2.6, 0.1, 0.6)
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	var cam := _free_cam(base + Vector3(0.5, 4.2, 7.0), base + Vector3(-2.2, 0.4, 0))
	await _wait(10)
	for i in 3:
		tree.interact(Game)
	await get_tree().create_timer(2.6, true, false, true).timeout
	await _shot("60_trunk_down.png")
	print("TRUNK ", tree.has_trunk(), " at ", tree.trunk.body.global_position if tree.has_trunk() else Vector3.ZERO)
	var tk: FelledTrunk = tree.trunk
	p.global_position = tk.body.global_position + Vector3(0.2, 0.1, 1.2)
	p._model.rotation.y = PI
	await _wait(10)
	p._find_target()
	print("TARGET is trunk: ", p.target == tk)
	for i in FelledTrunk.CUTS_PER_SECTION:
		tk.interact(Game)
		p.play_action("1H_Melee_Attack_Chop", 0.55)
		await get_tree().create_timer(0.15, true, false, true).timeout
	await get_tree().create_timer(0.5, true, false, true).timeout
	Engine.time_scale = 1.0
	await _shot("61_bucked.png")
	print("sections left ", tk.sections, " logs ", get_tree().get_nodes_in_group("pickup").size())
	# Daytime meadow with butterflies and flushed hoppers.
	var life: BugLife = main.get_node("BugLife")
	var spot := Vector3(9.5, 0.1, -8.0)
	for o in main.get_node("Trees").get_children():
		if o is Node3D:
			(o as Node3D).visible = (o as Node3D).global_position.distance_to(spot) > 9.0
	Game.add_item("bug_net", 1)
	Game.set_tool(GameState.Tool.HOE)
	p.global_position = spot + Vector3(0, 0, 2.2)
	p._model.rotation.y = PI
	cam.global_position = spot + Vector3(3.0, 2.3, 4.2)
	cam.look_at(spot + Vector3(0, 0.45, 0.3))
	cam.fov = 55.0
	await _wait(10)
	for i in 4:
		var a := i * 1.7
		life.spawn("butterfly", spot + Vector3(cos(a) * 1.4, 1.0 + 0.15 * i, sin(a) * 1.0 + 0.3))
	var fg := life.spawn("frog", spot + Vector3(1.2, 0, 2.2), true)
	var gh := life.spawn("grasshopper", spot + Vector3(-0.5, 0, 2.9), true)
	for b in [fg, gh]:
		b._hop_wait = 30.0
	await _wait(4)
	await _shot("62_critters_day.png")
	p._model.rotation.y = PI * 0.4   # side on, so the net shows
	Engine.time_scale = 0.12
	p.swing_net()
	await _wait(5)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("63_net_swing.png"))
	Engine.time_scale = 1.0
	p._model.rotation.y = PI
	# Night: fireflies and the jar.
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	Game.add_item("firefly_jar", 1)
	bw.place("firefly_jar", Vector3(12, Terrain.height_at(12, -8), -8), 0, Game)
	Game.time_of_day = 0.9
	await _wait(30)
	for b in life.bugs("butterfly"):
		b.queue_free()
	for i in 14:
		life.spawn("firefly", spot + Vector3(randf_range(-3.5, 3.0), randf_range(0.6, 1.8), randf_range(-3.0, 2.6)))
	await _wait(25)
	await _shot("64_fireflies_night.png")
	print("BUGS ", life.bugs().size())


## Fell Tree_00 straight at Tree_01 and report whether the neighbour got clipped.
func _domino_shot(p: Player) -> void:
	Game.time_of_day = 0.42
	var a: ChoppableTree = main.get_node("Trees/Tree_00")
	var b: ChoppableTree = main.get_node("Trees/Tree_01")
	var d := b.global_position - a.global_position
	d.y = 0.0
	b.hits = 2   # already notched: it should go over too
	Game.set_tool(GameState.Tool.AXE)
	p.global_position = a.global_position - d.normalized() * 1.8 + Vector3(0, 0.1, 0)
	var mid := (a.global_position + b.global_position) * 0.5
	var cam := _free_cam(mid + Vector3(2.0, 6.5, 8.5), mid + Vector3(-1.0, 0.4, 0))
	await _wait(10)
	for i in 3:
		a.interact(Game)
	await get_tree().create_timer(1.55, true, false, true).timeout
	await _shot("65_domino_mid.png")
	await get_tree().create_timer(3.0, true, false, true).timeout
	await _shot("66_two_trunks.png")
	print("DOMINO neighbour felled=", b.felled, " trunks=", get_tree().get_nodes_in_group("trunk").size())
	cam.queue_free()
	for t in [a, b]:
		if t.has_trunk():
			t.trunk.queue_free()


## A free camera that ignores the player rig, so small things can always be framed.
## The field with every crop at every stage: a before/after view for the farm.
func _farm_overview(p: Player, file: String) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	var crops := ["turnip", "carrot", "tomato"]
	for i in 16:
		var plot: FarmPlot = main.get_node("Farm/Plot_%02d" % i)
		var col := i / 4     # x column
		var row := i % 4     # z row (3 = nearest the south gate)
		plot.from_dict({"state": FarmPlot.State.PLANTED if col < 3 else FarmPlot.State.TILLED,
			"crop": crops[mini(col, 2)], "growth": [99, 2, 1, 0][3 - row] if row < 3 else 99, "watered": (i % 2) == 0})
	p.global_position = Vector3(1.0, 0.1, 7.5)
	_free_cam(Vector3(3.2, 4.6, 7.4), Vector3(-0.4, 0.0, 0.4), 52.0)
	await _wait(60)
	await _shot(file)


func _snap(file: String) -> void:
	await _wait(2)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))
	print("saved ", file)


## Wait for `seconds` of scaled game time (software frames are far too slow to time shots by wall clock).
func _game_wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


## Watering pour, the harvest pop, a giant crop (rooted then loose) and a sprinkler, with real physics.
func _farm_shots(p: Player) -> void:
	await _farm_overview(p, "31_overview_start.png")
	var plot: FarmPlot = main.get_node("Farm/Plot_03")
	plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 2, "watered": false})
	var cam := _free_cam(Vector3(-0.7, 2.7, 4.5), Vector3(-3.0, 0.4, 2.8), 55.0)
	p.global_position = Vector3(-4.4, 0.1, 2.5)
	p._model.rotation.y = PI * 0.4
	Game.set_tool(GameState.Tool.WATER)
	await _wait(20)
	Engine.time_scale = 0.1
	plot.interact(Game)
	await _game_wait(0.27)
	await _snap("31_pour.png")
	Engine.time_scale = 1.0
	await _wait(30)
	plot.from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 3, "composted": true})
	p.global_position = Vector3(-4.4, 0.1, 3.4)
	await _wait(10)
	Engine.time_scale = 0.15
	plot.interact(Game)
	await _game_wait(0.5)
	await _snap("32_harvest_pop.png")
	Engine.time_scale = 1.0
	cam.queue_free()
	# A composted turnip block overnight.
	var field: FarmField = main.get_node("Farm/FarmField")
	for i in [5, 6, 9, 10]:
		(field.plots[i] as FarmPlot).from_dict({"state": FarmPlot.State.PLANTED, "crop": "turnip", "growth": 9, "watered": true, "composted": true})
	for n in get_tree().get_nodes_in_group("pickup"):
		n.queue_free()
	Game.advance_day()
	Game.time_of_day = 0.42
	print("GIANTS ", field.giants().size())
	var g: GiantCrop = field.giants()[0]
	p.global_position = g.global_position + Vector3(1.9, 0.1, 1.7)
	p._model.rotation.y = atan2(-1.9, -1.7)
	var cam2 := _free_cam(Vector3(4.6, 3.6, 6.4), Vector3(0.0, 0.7, 0.2), 50.0)
	await _wait(90)
	await _shot("33_giant_rooted.png")
	for k in GiantCrop.TUGS:
		g.interact(Game)
		await _wait(8)
	var ball: GiantBall = field.loose_giants()[0]
	var popped := 0.0
	for k in 60:
		await get_tree().physics_frame
		popped = maxf(popped, ball.global_position.y)
	print("UPROOT apex ", popped, " rest ", ball.global_position)
	await _wait(30)
	await _shot("34_giant_loose.png")
	cam2.queue_free()
	var from := ball.global_position
	p.global_position = from + Vector3(-1.7, 0.0, -0.4)
	ball.heave(Game)
	var apex := 0.0
	for k in 60:
		await get_tree().physics_frame
		apex = maxf(apex, ball.global_position.y)
	print("HEAVE moved ", ball.global_position - from, " apex ", apex)
	# Roll it down to the bin and watch the weigh-in.
	ball.linear_velocity = Vector3.ZERO
	ball.global_position = Vector3(6.4, 1.0, 10.5)
	p.global_position = Vector3(6.4, 0.1, 12.6)
	var cam3 := _free_cam(Vector3(10.8, 3.2, 10.6), Vector3(6.3, 0.9, 6.9), 52.0)
	await _wait(30)
	ball.linear_velocity = Vector3(0, 0, -3.2)
	var money := Game.money
	var guard := 0
	while is_instance_valid(ball) and Game.money == money and guard < 900:
		guard += 1
		await get_tree().physics_frame
	print("WEIGHED ", Game.money - money, " frames ", guard)
	Engine.time_scale = 0.15
	await _game_wait(0.35)
	await _snap("35_weigh_in.png")
	Engine.time_scale = 1.0
	cam3.queue_free()
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	for i in 16:
		(field.plots[i] as FarmPlot).from_dict({"state": FarmPlot.State.PLANTED, "crop": ["turnip", "carrot", "tomato"][(i / 4) % 3], "growth": 1 + i % 4})
	Game.add_item("sprinkler", 4)
	for at in [Vector3(-2, 0, -2), Vector3(2, 0, -2), Vector3(-2, 0, 2), Vector3(2, 0, 2)]:
		bw.place("sprinkler", at, 0, Game)
	p.global_position = Vector3(0, 0.1, 6.5)
	_free_cam(Vector3(0.6, 5.4, 7.6), Vector3(0.0, 0.0, 0.2), 52.0)
	await _wait(40)
	for n in get_tree().get_nodes_in_group("sprinkler"):
		n.spray(60.0)
	await _wait(25)
	await _shot("36_sprinklers.png")


## Fells the tree nearest `at` (real axe hits) so its trunk lies on the ground.
func _fell_tree(p: Player, idx: int) -> ChoppableTree:
	var t := main.get_node("Trees/Tree_%02d" % idx) as ChoppableTree
	p.global_position = t.global_position + Vector3(0, 0.1, 1.6)
	Game.set_tool(GameState.Tool.AXE)
	await _phys_wait(0.3)
	for i in ChoppableTree.HITS_TO_FELL:
		if not t.felled:
			t.interact(Game)
		await _phys_wait(0.35)
	await _phys_wait(1.8)
	return t


func _sawmill_before(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var t := await _fell_tree(p, 0)
	p.global_position = t.global_position + Vector3(4.0, 0.1, 3.0)
	var cam := _free_cam(t.global_position + Vector3(2.6, 2.4, 2.0), t.global_position + Vector3(0.0, 0.2, -2.2), 55.0)
	await _wait(30)
	await _snap("s0_trunk_before.png")
	cam.global_position = Vector3(-9.0, 9.0, -17.0)
	cam.look_at(Vector3(-11.0, 0.0, -27.0))
	cam.fov = 62.0
	p.global_position = Vector3(-9.0, 0.1, -23.0)
	await _wait(30)
	await _snap("s0_site_before.png")


## Steers the farmer with the real movement key through the way-points (flat x/z).
func _walk_route(p: Player, points: Array, until: Callable, max_frames: int = 1500) -> int:
	var frames := 0
	var i := 0
	Input.action_press("move_forward")
	while frames < max_frames and not until.call() and i < points.size():
		var to := Vector2(points[i].x - p.global_position.x, points[i].y - p.global_position.z)
		if to.length() < 0.6:
			i += 1
			continue
		p._yaw = atan2(-to.x, -to.y)
		await get_tree().physics_frame
		frames += 1
	Input.action_release("move_forward")
	return frames


## Real input: fell a tree, grab its trunk with E, drag it to the ramp and watch it get sawn.
func _sawmill_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var mill: Sawmill = main.get_node("Sawmill")
	var cam := _free_cam(mill.global_position + Vector3(2.2, 3.6, 5.6), mill.global_position + Vector3(0.6, 0.8, 0.0), 55.0)
	p.global_position = mill.global_position + Vector3(8, 0.1, 5)
	await _phys_wait(0.8)
	await _wait(10)
	await _snap("s1_rusted.png")
	for id in Sawmill.REPAIR:
		Game.add_item(id, int(Sawmill.REPAIR[id]))
	print("REPAIR ", mill.repair(Game))
	await _phys_wait(2.2)
	await _wait(10)
	await _snap("s2_rebuilt.png")
	var t := await _fell_tree(p, 9)
	var trunk := t.trunk
	cam.global_position = trunk.body.global_position + Vector3(3.2, 2.2, 3.6)
	cam.look_at(trunk.body.global_position)
	await _wait(30)
	await _snap("s3_trunk_bark.png")
	# Stand beside it with the hoe and press E for real.
	Game.set_tool(GameState.Tool.HOE)
	var side := trunk.axis().cross(Vector3.UP).normalized()
	var near := trunk.end_point(-1.0)
	p.global_position = near + side * 0.9
	p.global_position.y = 0.1
	p._model.rotation.y = atan2(-side.x, -side.z)
	await _phys_wait(0.4)
	print("TARGET is trunk ", p.target == trunk, " ", p.target)
	_tap("interact")
	await _phys_wait(0.5)
	print("HAULING ", p.hauling == trunk)
	var mouth := mill.to_global(Sawmill.MOUTH)
	var route := [Vector2(mouth.x + 4.5, mouth.z + 2.5), Vector2(mouth.x + 3.0, mouth.z + 0.2), Vector2(mouth.x + 0.4, mouth.z)]
	var snapped := [false]
	var start := p.global_position
	var frames := await _walk_route(p, route, func():
		if not snapped[0] and p.global_position.distance_to(start) > 5.0 and p.hauling != null:
			snapped[0] = true
			return true
		return mill.feeding != null)
	cam.global_position = p.global_position + Vector3(1.5, 3.2, 5.2)
	cam.look_at(p.global_position + Vector3(0.3, 0.4, -0.3))
	await _snap("s4_dragging.png")
	print("midway frames=", frames, " hauling=", p.hauling != null, " player=", p.global_position, " trunk=", trunk.body.global_position)
	frames = await _walk_route(p, route.slice(1) if p.global_position.x < mouth.x + 4.0 else route, func(): return mill.feeding != null)
	print("DRAG frames=", frames, " fed=", mill.feeding != null, " hauling=", p.hauling != null, " player=", p.global_position)
	cam.global_position = mill.global_position + Vector3(1.2, 2.5, 4.6)
	cam.look_at(mill.global_position + Vector3(0.2, 0.8, 0.0))
	await _phys_wait(2.4)
	print("AT SAW hauling=", p.hauling != null, " feeding=", mill.feeding != null, " done=", mill._done_sections)
	await _snap("s5_sawing.png")
	p.global_position = mill.to_global(Vector3(0.9, 0.1, 2.3))
	p._model.rotation.y = PI
	await _phys_wait(0.2)
	print("LEVER prompt: ", p.target.get_prompt(Game) if p.target != null else "none")
	var pushes := [0.0]
	_tap("interact")
	for i in 6:
		await get_tree().physics_frame
		pushes[0] = maxf(pushes[0], mill._shove)
	print("SHOVE ", pushes[0] > 0.0, " ", pushes[0], " t=", mill._t, " frames_target=", p.target == mill._spot, " action=", p._action_time)
	await _phys_wait(1.2)
	await _snap("s6_pushing.png")
	await _phys_wait(5.0)
	await _wait(6)
	print("SAWN ", mill.sawn, " pickups=", get_tree().get_nodes_in_group("pickup").size(), " planks in pockets=", Game.count("plank"), " has_trunk=", t.has_trunk())
	await _snap("s7_planks.png")
	Game.add_item("sawmill_blade", 1)
	var t2 := await _fell_tree(p, 10)
	p.global_position = mill.global_position + Vector3(8, 0.1, 5)
	var tr2 := t2.trunk
	tr2.body.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), mill.to_global(Sawmill.MOUTH + Vector3(1.4, 0.2, 0)))
	await _phys_wait(2.6)
	cam.global_position = mill.global_position + Vector3(-0.6, 1.9, 3.3)
	cam.look_at(mill.global_position + Vector3(0.0, 0.85, 0.0))
	await _snap("s8_big_blade.png")
	await _phys_wait(4.0)
	cam.current = false
	p.camera.current = true
	p.global_position = mill.to_global(Vector3(1.4, 0.1, 3.2))
	p._yaw = 0.25
	p._pitch = -0.45
	p._zoom = 6.5
	Game.time_of_day = 0.42
	await _phys_wait(0.8)
	await _wait(10)
	await _snap("s9_player_view.png")
	var t3 := await _fell_tree(p, 3)
	Game.set_tool(GameState.Tool.HOE)
	var tr3 := t3.trunk
	var side3 := tr3.axis().cross(Vector3.UP).normalized()
	p.global_position = tr3.end_point(1.0) + side3 * 0.9
	p.global_position.y = 0.1
	p._model.rotation.y = atan2(-side3.x, -side3.z)
	await _phys_wait(0.4)
	_tap("interact")
	await _phys_wait(1.0)
	var took := p.hauling == tr3
	_tap("interact")
	await _phys_wait(1.0)
	print("GRAB/DROP took=", took, " dropped=", p.hauling == null and tr3.hauler == null, " resting y=", tr3.body.global_position.y)


func _crusher_before(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	p.global_position = Vector3(2.0, 0.3, 16.0)
	var road_cam := _free_cam(Vector3(4.6, 1.5, 18.6), Vector3(1.6, 0.6, 15.8), 45.0)
	await _phys_wait(1.0)
	await _wait(20)
	await _snap("c0_road_before.png")
	p.global_position = Vector3(6.0, 0.1, -4.0)
	road_cam.global_position = Vector3(6.0, 7.5, 0.5)
	road_cam.look_at(Vector3(15.0, 0.0, -13.0))
	road_cam.fov = 60.0
	await _wait(30)
	await _snap("c0_site_before.png")


## Real input: stand west of a boulder and walk east, steering round it, until the muncher has it.
func _crusher_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	p.global_position = Vector3(2.0, 0.6, 16.0)
	var cam := _free_cam(Vector3(4.6, 1.5, 18.6), Vector3(1.6, 0.6, 15.8), 45.0)
	await _phys_wait(1.2)
	await _wait(20)
	print("ROAD y=", p.global_position.y)
	await _snap("c1_road_after.png")
	var yard: BoulderYard = main.get_node("BoulderYard")
	var mill: RockCrusher = main.get_node("RockCrusher")
	p.global_position = Vector3(-5.0, 0.1, -27.0)
	cam.global_position = Vector3(5.0, 6.5, -20.5)
	cam.look_at(Vector3(7.0, 0.4, -31.5))
	cam.fov = 62.0
	await _phys_wait(0.8)
	await _wait(10)
	await _snap("c2_yard_broken.png")
	Game.add_item("plank", 6)
	Game.add_item("copper_ingot", 2)
	Game.add_item("stone", 8)
	print("REPAIR ", mill.repair(Game))
	await _phys_wait(1.2)
	await _wait(10)
	await _snap("c3_repaired.png")
	# Push the copper boulder to the mouth with the real movement keys.
	var b: Boulder = yard.boulders()[0]
	var mouth := mill.to_global(RockCrusher.MOUTH)
	p.global_position = b.global_position + Vector3(-1.2, -0.5, 0)
	p._yaw = -PI * 0.5   # forward = +X
	Input.action_press("move_forward")
	var snapped := false
	var frames := 0
	while mill.feeding == null and mill.munched == 0 and frames < 900:
		var to := Vector2(mouth.x - b.global_position.x, mouth.z - b.global_position.z).normalized()
		# Walk to the far side of the boulder from the mouth, then lean in.
		var want := Vector2(b.global_position.x, b.global_position.z) - to * 0.95
		var me := Vector2(p.global_position.x, p.global_position.z)
		var walk := to if me.distance_to(want) < 0.45 else (want - me).normalized()
		p._yaw = atan2(-walk.x, -walk.y)
		await get_tree().physics_frame
		frames += 1
		if not snapped and b.global_position.x > 6.0:
			snapped = true
			cam.global_position = b.global_position + Vector3(1.0, 2.0, 4.2)
			cam.look_at(b.global_position + Vector3(0.3, 0.0, 0.0))
			cam.fov = 52.0
			await _snap("c4_pushing.png")
	Input.action_release("move_forward")
	print("PUSH frames=", frames, " fed=", mill.feeding != null, " boulder=", b.global_position if is_instance_valid(b) else Vector3.ZERO, " player=", p.global_position)
	p.global_position = Vector3(8.0, 0.1, -27.0)
	cam.global_position = mill.global_position + Vector3(-3.2, 3.2, 4.4)
	cam.look_at(mill.global_position + Vector3(0.0, 0.8, 0.2))
	cam.fov = 52.0
	await _phys_wait(1.4)
	await _snap("c5_munching.png")
	await _phys_wait(2.2)
	await _wait(6)
	var ore := get_tree().get_nodes_in_group("pickup")
	print("MUNCHED ", mill.munched, " pieces on ground ", ore.size(), " pockets stone=", Game.count("stone"), " cu=", Game.count("copper_ore"))
	await _snap("c6_haul.png")
	# Upgrades and the glinting boulder.
	Game.add_item("crusher_jaws", 1)
	Game.add_item("crusher_sieve", 1)
	var g := yard.add_boulder("glint", Vector3(9.7, 0.05, -31.0))
	g.game = Game
	await _phys_wait(0.3)
	g.global_position = mill.to_global(RockCrusher.MOUTH)
	await _phys_wait(1.15)
	cam.global_position = mill.global_position + Vector3(-2.7, 2.4, 3.6)
	cam.look_at(mill.global_position + Vector3(0.0, 0.9, 0.2))
	await _snap("c7_upgraded.png")
	await _phys_wait(2.5)
	# The player's own camera at the machine, with the prompt.
	cam.current = false
	p.camera.current = true
	p.global_position = mill.to_global(Vector3(-0.9, 0.1, 3.2))
	p._yaw = 0.35
	p._pitch = -0.42
	p._zoom = 6.5
	await _phys_wait(1.0)
	await _wait(10)
	await _snap("c8_player_view.png")
	Game.time_of_day = 0.93
	cam.current = true
	cam.global_position = mill.global_position + Vector3(-4.5, 3.0, 5.0)
	cam.look_at(mill.global_position + Vector3(-0.4, 0.8, 0.0))
	await _wait(60)
	await _snap("c9_night.png")


func _free_cam(from: Vector3, at: Vector3, fov: float = 65.0) -> Camera3D:
	var c := Camera3D.new()
	c.fov = fov
	main.add_child(c)
	c.global_position = from
	c.look_at(at)
	c.current = true
	return c


## Gran's Old Mine: entrance, gameplay view, a Boom Turnip in flight, the blast and the secret pocket.
func _mine_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.45
	var e := MineCave.ENTRANCE
	p.global_position = e + Vector3(1.4, 0.2, 4.0)
	var outside := _free_cam(e + Vector3(4.5, 3.6, 9.5), e + Vector3(0, 1.9, 0))
	await _wait(30)
	await _shot("80_mine_entrance.png")
	outside.queue_free()
	p.camera.current = true
	Game.set_tool(GameState.Tool.PICKAXE)
	await _view(p, 0.45, MineCave.ORIGIN + Vector3(0.5, 0.2, 6.0), 0.0, -0.32, 7.0, "81_mine_cave.png")
	var o := MineCave.ORIGIN
	Game.add_item("miner_helmet", 1)
	Game.add_item("boom_turnip", 3)
	p.global_position = o + Vector3(-5.0, 0.1, 1.0)
	p._yaw = PI / 2.0
	p._model.rotation.y = -PI / 2.0
	var cam := _free_cam(o + Vector3(-1.0, 3.6, 5.8), o + Vector3(-10.5, 1.3, -0.5))
	await _wait(30)
	await _shot("82_cracked_wall.png")
	var bomb := p.throw_bomb()
	await _wait(2)
	var early := get_viewport().get_texture().get_image()
	early.save_png(out_dir.path_join("82_boom_thrown.png"))
	if bomb != null and is_instance_valid(bomb):
		bomb.freeze = true
		bomb.global_position = o + Vector3(-8.6, 0.7, 0.6)
		await _wait(1)
		Engine.max_fps = 0
		bomb.explode()
	# Slow the world right down: software rendering is so slow the blast would be over in one frame.
	for i in 3:
		await get_tree().process_frame
		Engine.time_scale = 0.12
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("83_boom.png"))
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.6).timeout
	await _shot("83_wall_open.png")
	cam.global_position = o + Vector3(-12.2, 2.9, 2.5)
	cam.look_at(o + Vector3(-17.0, 0.8, -0.3))
	p.global_position = o + Vector3(-15.0, 0.1, 0.8)
	p._model.rotation.y = -PI / 2.0
	await _wait(30)
	await _shot("84_secret_pocket.png")
	cam.global_position = o + Vector3(4.5, 2.6, -3.0)
	cam.look_at(o + Vector3(9.0, 1.0, -7.6))
	await _wait(20)
	await _shot("85_geode.png")


## The pond and fishing, from a fixed free camera so before/after shots line up.
func _fishing_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.45
	var spot: FishingSpot = main.get_node("FishingSpot")
	var pond := spot.pond
	p.global_position = spot.global_position + Vector3(0.2, 0.2, 0)
	p._model.rotation.y = -PI / 2.0
	p._yaw = PI / 2.0
	var cam := _free_cam(Vector3(-15.0, 5.2, 8.5), Vector3(-23.5, -0.6, 0.5), 55.0)
	await _wait(40)
	await _shot("50_pond.png")
	spot.held_override = 1
	spot.interact(Game)
	while spot.charge < 0.75:
		await _wait(1)
	await _shot("51_windup.png")
	spot.held_override = 0
	while spot.phase != FishingSpot.Phase.LINE:
		await _wait(1)
	await _wait(6)
	await _shot("52_cast.png")
	var guard := 0
	while spot.fishing != null and spot.fishing.state != "bite" and guard < 3000:
		guard += 1
		await _wait(1)
	spot.fishing.timer = -1000.0   # hold the bite open for the camera
	await _wait(3)
	var close := _free_cam(Vector3(spot.bobber_pos.x + 2.6, 1.7, spot.bobber_pos.y + 3.0), Vector3(spot.bobber_pos.x, -0.8, spot.bobber_pos.y), 50.0)
	await _shot("53_bite.png")
	close.queue_free()
	cam.current = true
	spot.interact(Game)
	# Fight it with a thrash on screen, then cheat the last stretch.
	spot.fight.surging = true
	spot.fight._phase_left = 1000.0
	spot.fight.tension = 0.75
	spot.held_override = 0
	await _wait(14)
	spot.fight.tension = 0.8
	await _shot("54_fight.png")
	spot.fight.surging = false
	spot.fight.progress = 0.99
	spot.fight.tension = 0.2
	spot.held_override = 1
	while spot.phase == FishingSpot.Phase.FIGHT:
		await _wait(1)
	spot.held_override = 0
	# Slow time right down and use a side camera so the leap and the flop can be seen.
	Engine.time_scale = 0.12
	var side := _free_cam(p.global_position + Vector3(0.6, 3.2, 5.2), p.global_position + Vector3(-2.2, 0.2, 0.0), 55.0)
	await _wait(14)
	await _shot("55_catch_flying.png")
	var fish_items := get_tree().get_nodes_in_group("pickup").filter(func(n): return n is WoodLog and FishModel.has_model(n.item_id))
	if not fish_items.is_empty():
		fish_items[0].age = -60.0   # leave it flopping for the camera
		Engine.time_scale = 1.0
		await _wait(12)
		side.look_at(fish_items[0].global_position)
		side.fov = 32.0
		Engine.time_scale = 0.2
		await _shot("56_catch_after.png")
	Engine.time_scale = 1.0
	side.queue_free()
	cam.current = true
	# Models side by side.
	var i := 0
	for species in Fishing.SIZES:
		var m := FishModel.build(species)
		main.add_child(m)
		m.position = Vector3(-16.8 + (i % 3) * 0.75, 1.6 - (i / 3) * 0.65, 3.4)
		i += 1
	var mc := _free_cam(Vector3(-16.05, 1.45, 5.4), Vector3(-16.05, 1.28, 3.4), 50.0)
	await _wait(10)
	await _shot("57_catch_models.png")
	mc.queue_free()


func _spawn_shot_car(at: Vector3, heading: float) -> Car:
	Game.car_owned = true
	Game.car_pos = [at.x, at.y, at.z, heading]
	var old := get_tree().get_first_node_in_group("car")
	if old != null:
		old.free()
	main._spawn_player_car()
	return get_tree().get_first_node_in_group("car") as Car


func _car_before_shot(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.45
	var car := _spawn_shot_car(Vector3(4.0, 0.1, 9.0), PI / 2)
	p.global_position = Vector3(4.0, 0.1, 3.0)
	await _wait(40)
	_free_cam(car.global_position + Vector3(3.6, 1.9, -4.6), car.global_position + Vector3(0, 0.6, 0), 50.0)
	await _shot("40_car_grass.png")
	car.global_position = Vector3(4.0, 0.6, 14.4)
	await _wait(40)
	_free_cam(car.global_position + Vector3(3.6, 1.9, -4.6), car.global_position + Vector3(0, 0.6, 0), 50.0)
	await _shot("40_car_road.png")
	print("CARY ", car.global_position.y)


## Drives the car for `secs` of physics time with fixed inputs.
func _drive_for(car: Car, secs: float, throttle: float, steer: float, hand: bool) -> void:
	var dt := 1.0 / Engine.physics_ticks_per_second
	var t := 0.0
	while t < secs:
		await get_tree().physics_frame
		car.drive(dt, throttle, steer, hand)
		t += dt


## The player's real driving path: scripted key presses, chase camera and dashboard.
func _hold(actions: Array, secs: float) -> void:
	for a in actions:
		Input.action_press(a)
	var t := 0.0
	while t < secs:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	for a in actions:
		Input.action_release(a)


func _car_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.45
	for t in get_tree().get_nodes_in_group("traffic"):
		t.free()
	# 41: drifting on the road through the real player input path.
	var car := _spawn_shot_car(Vector3(-56.0, 0.1, 15.2), PI / 2)
	p.global_position = car.global_position + Vector3(0, 0, -2)
	await _wait(10)
	p.enter_car(car)
	await _hold(["move_forward"], 2.6)
	print("SPEED before drift ", car.speed)
	for a in ["move_forward", "jump", "move_right"]:
		Input.action_press(a)
	var t := 0.0
	while t < 0.62:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	Engine.time_scale = 0.04
	await _grab("42_drift_chasecam.png")
	var fwd := Vector3(sin(car.heading), 0, cos(car.heading))
	var cam := _free_cam(car.global_position + Vector3(5.0, 4.2, -6.0), car.global_position + Vector3(-2.2, 0.2, 0), 60.0)
	await _grab("41_drift.png")
	print("DRIFT lat=", car.lat, " v=", car.speed, " charge=", car.drift_charge, " marks=", car.skids.used, " dmg=", car.damage)
	for a in ["move_forward", "jump", "move_right"]:
		Input.action_release(a)
	Engine.time_scale = 1.0
	cam.queue_free()
	p.camera.current = true
	p.exit_car()
	car.global_position = Vector3(-60, 0.1, -40)
	# 43: cones and the bale pyramid getting bowled over.
	car = _spawn_shot_car(Vector3(30.0, 0.1, 8.6), PI / 2)
	car.speed = 13.0
	car.set_parts(["bull_bar", "drift_tyres"])
	var cam2 := _free_cam(Vector3(48.5, 3.4, 16.5), Vector3(44.5, 1.1, 8.4), 52.0)
	var dt := 1.0 / Engine.physics_ticks_per_second
	var hit := false
	var after := 0.0
	while after < 0.28 and car.global_position.x < 52.0:
		await get_tree().physics_frame
		car.drive(dt, 1.0, 0.0, false)
		hit = hit or get_tree().get_nodes_in_group("knockable").any(func(k): return k.cluster == "pyramid" and k.knocked)
		if hit:
			after += dt
	Engine.time_scale = 0.04
	car.driven = false
	await _grab("43_bowling.png")
	Engine.time_scale = 1.0
	cam2.queue_free()
	# 44: the new bolt-on parts, parked.
	car.halt()
	car.global_position = Vector3(2.0, 0.1, 9.0)
	car.heading = PI / 2
	car.rotation.y = car.heading
	await _wait(60)
	var cam3 := _free_cam(car.global_position + Vector3(4.6, 1.7, -3.4), car.global_position + Vector3(0.4, 0.6, 0), 48.0)
	await _shot("44_parts.png")
	cam3.queue_free()
	# 45: a wreck at dusk, smoking, brake lights on.
	car.set_parts(["offroad_wheels"])
	car.global_position = Vector3(-8.0, 0.4, 15.0)
	car.damage = 0.85
	car.driven = true
	car.braking = true
	Game.time_of_day = 0.76
	var cam4 := _free_cam(car.global_position + Vector3(-5.2, 2.2, -3.6), car.global_position + Vector3(0, 1.0, 0), 52.0)
	await _wait(100)
	await _shot("45_wreck_dusk.png")
	cam4.queue_free()


## Grab the next rendered frame without the long settle that _shot uses (for things in motion).
func _grab(file: String) -> void:
	await _wait(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))
	print("saved ", file)


## Heist check: pick the drawer in Pip's home while Pip is in.
func _heist_before(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	hud._click_hint.modulate.a = 0.0
	Game.time_of_day = 0.76
	var drawer: LootContainer = main.get_node("Interiors/Interior_2/Drawer_0")
	var npc: Npc = main.get_node("Npc_0")
	p.global_position = drawer.global_position + Vector3(0.9, 0.1, 1.35)
	p._model.rotation.y = PI + 0.55
	p._yaw = -0.5
	p._pitch = -0.55
	p._zoom = 5.0
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	await _wait(30)
	npc._gaze_t = 6.0 - float(npc.gaze_seed % 7) * 1.3   # head about to turn
	drawer.interact(Game)
	drawer.lock.phase = drawer.lock.zone_center
	drawer.interact(Game)
	await _wait(14)
	drawer.set_process(false)
	drawer.lock.phase = drawer.lock.zone_center
	await _shot("70_pick.png")
	npc.witness.suspicion = 0.6
	npc._gaze_t = 7.6 - float(npc.gaze_seed % 7) * 1.3
	await _wait(10)
	await _shot("71_spotted.png")
	npc.witness.suspicion = 0.0
	drawer.lock.picks_left -= 1
	await _wait(5)
	await _shot("72_snap.png")
	for i in 2:
		drawer.lock.phase = drawer.lock.zone_center
		drawer.interact(Game)
	Engine.time_scale = 0.2
	await _wait(14)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1800:
		await get_tree().process_frame
	await _freeze_shot("73_open.png")
	await _wait(80)
	Game.add_item("squeaky_chicken", 1)
	drawer.dresser.close()
	p.global_position = drawer.global_position + Vector3(2.3, 0.1, 1.9)
	p._yaw = -0.1
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	p._zoom = 5.5
	await _wait(10)
	p.crouching = true
	var d := Decoy.new()
	d.game = Game
	main.add_child(d)
	d.global_position = drawer.global_position + Vector3(5.6, 1.2, 1.4)
	await _wait(14)
	await _freeze_shot("74_decoy.png")
	print("DECOY landed=", d.landed, " squeaks=", d.squeaks, " pos=", d.global_position - drawer.global_position, " npc_distracted=", npc.is_distracted())
	var door: Door = main.get_node("Interiors/Interior_2/ExitDoor")
	p.global_position = door.global_position + Vector3(0.3, 0.1, -1.7)
	p._yaw = PI - 0.35
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	p._zoom = 3.5
	await _wait(40)
	Engine.time_scale = 0.1
	door.interact(Game)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 1500:
		await get_tree().process_frame
	await _freeze_shot("75_door.png")
	await _wait(10)
	await _room_shots(p)


## The other dressed rooms: your house at night and the shop by day.
func _room_shots(p: Player) -> void:
	for cfg in [[0, 0.95, "76_home_night.png"], [1, 0.45, "77_shop.png"]]:
		Game.time_of_day = cfg[1]
		p.crouching = false
		p.global_position = Buildings.interior_origin(cfg[0]) + Vector3(0.9, 0.1, 1.5)
		p._yaw = 0.25
		p._pitch = -0.55
		p._zoom = 5.2
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		await _wait(30)
		await _shot(cfg[2])


## Screenshot with the action held almost still.
func _freeze_shot(file: String) -> void:
	var was := Engine.time_scale
	Engine.time_scale = 0.001
	await _shot(file)
	Engine.time_scale = was if was < 0.999 else 1.0
	Engine.time_scale = 1.0


## Animal check: the farm pets up close, then riding.
func _pet_shots(p: Player, prefix: String) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	hud._click_hint.modulate.a = 0.0
	Game.time_of_day = 0.45
	var goat := main.get_node("Goat") as Critter
	var spot := Vector3(-2.0, 0, 13.0)
	spot.y = Terrain.height_at(spot.x, spot.z)
	p.global_position = spot + Vector3(-3.4, 0.1, -0.6)
	p._model.rotation.y = PI
	goat.set_process(false)
	spot.y = Critter.ground_y(spot.x, spot.z)
	goat.global_position = spot + Vector3(-1.2, 0, 0)
	goat.rotation.y = 0.9
	for k in 4:
		var c := main.get_node("Chicken_%d" % k) as Critter
		c.set_process(false)
		var at := spot + Vector3(0.1 + k * 0.62, 0, 0.5 - (k % 2) * 0.8)
		at.y = Critter.ground_y(at.x, at.z)
		c.global_position = at
		c.rotation.y = -0.7 + k * 0.4
	var bun := main.get_node("Rabbit_0") as Critter
	bun.set_process(false)
	bun.global_position = spot + Vector3(1.0, 0.0, 1.3)
	bun.rotation.y = -0.4
	for n in [goat, bun] + range(4).map(func(k): return main.get_node("Chicken_%d" % k)):
		for i in 20:
			(n as Critter).rig.animate(0.033, 0.0, {})
	var cam := _free_cam(spot + Vector3(0.4, 1.4, 3.3), spot + Vector3(0.3, 0.5, 0), 50.0)
	await _wait(30)
	await _shot(prefix + "_animals.png")
	cam.queue_free()
	p.camera.current = true


## Carrying, floating, fetching, headbutting and riding with saddle bags (real player code).
func _pet_action_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	hud._click_hint.modulate.a = 0.0
	Game.time_of_day = 0.45
	var hen := main.get_node("Chicken_1") as Critter
	var goat := main.get_node("Goat") as Critter
	var spot := _clear_spot(p)
	print("clear spot ", spot)
	spot.y = Critter.ground_y(spot.x, spot.z)
	p.global_position = spot + Vector3(0, 0.1, 0)
	p._yaw = 0.5
	p._pitch = -0.2
	p._zoom = 5.0
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	hen.befriend(Game)
	hen.hearts = 3
	print("pickup ", p.pickup_pet(hen))
	p._model.rotation.y = 0.5
	await _wait(30)
	var close := _free_cam(p.global_position + Vector3(2.2, 1.9, -2.8), p.global_position + Vector3(0, 1.4, 0), 45.0)
	await _shot("21_carry.png")
	close.queue_free()
	p.camera.current = true
	# Jump off a height and parachute down.
	p.global_position = spot + Vector3(0, 4.5, 0)
	p.velocity = Vector3.ZERO
	Input.action_press("jump")
	await _game_wait(0.8)
	print("floating ", p.floating, " vy=", p.velocity.y)
	close = _free_cam(p.global_position + Vector3(2.8, 0.6, 3.0), p.global_position + Vector3(0, 1.3, 0), 48.0)
	await _freeze_shot("22_float.png")
	close.queue_free()
	p.camera.current = true
	Input.action_release("jump")
	await _game_wait(1.5)
	# Throw, then let the hen run an errand for loot dropped well away.
	var thrown := p.throw_pet()
	await _game_wait(0.35)
	await _freeze_shot("23_throw.png")
	for i in 80:
		if not thrown.thrown:
			break
		await _game_wait(0.1)
	print("player ", p.global_position)
	print("landed ", not thrown.thrown, " at ", thrown.global_position)
	var loot := WoodLog.new()
	loot.game = Game
	loot.item_id = "egg"
	loot.chunk_color = WoodLog.drop_color("egg")
	main.add_child(loot)
	loot.global_position = p.global_position + Vector3(6.5, 0.5, 0)
	var eggs := Game.count("egg")
	var carried := false
	for i in 200:
		await _game_wait(0.1)
		if is_instance_valid(loot) and loot.carried:
			carried = true
		if Game.count("egg") > eggs:
			break
	print("fetch carried=", carried, " delivered=", Game.count("egg") > eggs)
	# Goat: saddle, bags, and a headbutt into a row of crates and cones.
	goat.befriend(Game)
	goat.hearts = 3
	Game.add_item("saddle", 1)
	Game.add_item("saddle_bags", 1)
	spot.y = 0.0
	spot.x -= 2.0
	p.global_position = spot + Vector3(0, Critter.ground_y(spot.x, spot.z) + 0.1, 0)
	p.velocity = Vector3.ZERO
	goat.global_position = p.global_position
	print("mounted ", p.mount_critter(goat))
	p._model.rotation.y = PI * 0.5
	p._yaw = -PI * 0.5 + 0.9
	p._pitch = -0.28
	p._zoom = 6.5
	var targets: Array = []
	for i in 3:
		var c := PropCrate.new()
		c.game = Game
		main.add_child(c)
		c.global_position = p.global_position + Vector3(4.2, 0.1, (i - 1) * 0.75)
		targets.append(c)
	await _game_wait(0.8)
	close = _free_cam(p.global_position + Vector3(1.3, 1.9, 3.4), p.global_position + Vector3(0.5, 1.0, 0), 45.0)
	await _shot("24_mounted.png")
	close.queue_free()
	p.camera.current = true
	Input.action_press("move_forward")
	p._yaw = -PI * 0.5
	for i in 60:
		await get_tree().physics_frame
		if p.global_position.x > spot.x + 2.4:
			break
	p._yaw = -PI * 0.5
	print("at ", p.global_position, " v ", p.velocity, " crate ", targets[1].global_position)
	print("headbutt ", p.headbutt())
	for i in 40:
		await get_tree().physics_frame
		if targets.any(func(c): return not is_instance_valid(c) or c.is_queued_for_deletion()):
			break
	Input.action_release("move_forward")
	close = _free_cam(p.global_position + Vector3(0.2, 2.4, 4.6), p.global_position + Vector3(1.0, 0.8, 0), 52.0)
	await _game_wait(0.12)
	await _freeze_shot("25_headbutt.png")
	print("crates smashed ", targets.filter(func(c): return not is_instance_valid(c) or c.is_queued_for_deletion()).size())


## First open patch of ground (nothing solid within a 16 x 8 m box) near the farm.
func _clear_spot(p: Player) -> Vector3:
	var box := BoxShape3D.new()
	box.size = Vector3(15.0, 6.0, 7.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.exclude = [p.get_rid()]
	var space := p.get_world_3d().direct_space_state
	for r in range(8, 40, 2):
		for a in 24:
			var at := Vector3(cos(a * TAU / 24.0) * r, 0, sin(a * TAU / 24.0) * r)
			q.transform = Transform3D(Basis.IDENTITY, at + Vector3(3.0, Critter.ground_y(at.x, at.z) + 3.8, 0))
			if absf(Terrain.height_at(at.x, at.z)) < 0.05 and space.intersect_shape(q, 1).is_empty():
				return at
	return Vector3(14, 0, 4)


## Blow the Goat Whistle from across the farm and watch the friends arrive.
func _whistle_shot(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	hud._click_hint.modulate.a = 0.0
	Game.time_of_day = 0.45
	var at := _clear_spot(p)
	p.global_position = at + Vector3(3.0, Critter.ground_y(at.x + 3.0, at.z) + 0.1, 0)
	p._yaw = 0.0
	p._pitch = -0.4
	p._zoom = 8.0
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	var pets: Array = [main.get_node("Goat")] + range(4).map(func(k): return main.get_node("Chicken_%d" % k))
	for c in pets:
		(c as Critter).befriend(Game)
	Game.add_item("goat_whistle", 1)
	await _wait(10)
	print("answered ", p.whistle())
	await _game_wait(0.5)
	await _freeze_shot("26_whistle.png")
	await _game_wait(5.0)
	for c in pets:
		print("  ", c.name, " dist ", snappedf((c as Critter).global_position.distance_to(p.global_position), 0.1))


## Clears trees around the building plot so the house can be framed.
func _house_site() -> Vector3:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var at := Vector3(12, 0, -10)
	for o in main.get_node("Trees").get_children():
		(o as Node3D).visible = (o as Node3D).global_position.distance_to(at) > 12.0
	return at


## What a player could build before the run-31 overhaul: walls only fit in tile centres.
func _house_before(p: Player) -> void:
	var at := _house_site()
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	for id in ["wood_floor", "wood_wall", "wood_door", "wood_roof"]:
		Game.add_item(id, 40)
	for cx in 3:
		for cz in 2:
			bw.place("wood_floor", at + Vector3(cx * 2, 0, cz * 2), 0, Game)
			bw.place("wood_roof", at + Vector3(cx * 2, 0, cz * 2), 0, Game)
	for cx in 3:
		bw.place("wood_wall" if cx != 1 else "wood_door", at + Vector3(cx * 2, 0, 2), 0, Game)
		bw.place("wood_wall", at + Vector3(cx * 2, 0, 0), 0, Game)
	bw.place("wood_wall", at + Vector3(0, 0, 2), 1, Game)
	bw.place("wood_wall", at + Vector3(4, 0, 2), 1, Game)
	Game.time_of_day = 0.42
	p.global_position = at + Vector3(2, 0.1, 9)
	_free_cam(at + Vector3(9.0, 5.2, 10.0), at + Vector3(2.0, 1.4, 1.0), 50.0)
	await _wait(60)
	await _shot("b0_house_before.png")


## A two-room cottage with real corners, windows, a swinging door and one shared roof.
func _cottage(bw: BuildWorld, at: Vector3) -> void:
	for id in ["wood_floor", "wood_wall", "wood_door", "wood_roof", "wood_window", "wood_stairs", "wood_table", "wood_chair", "wood_bed", "lantern", "stone_wall", "fence_panel"]:
		Game.add_item(id, 60)
	for cx in 3:
		for cz in 2:
			bw.place("wood_floor", at + Vector3(cx * 2, 0, cz * 2), 0, Game, 0)
		bw.place("wood_wall" if cx == 1 else "wood_window", at + Vector3(cx * 2, 0, -1), 0, Game, 0)
		bw.place("wood_door" if cx == 1 else "wood_window", at + Vector3(cx * 2, 0, 3), 0, Game, 0)
	for cz2 in 2:
		bw.place("wood_wall", at + Vector3(-1, 0, cz2 * 2), 1, Game, 0)
		bw.place("wood_window" if cz2 == 1 else "wood_wall", at + Vector3(5, 0, cz2 * 2), 1, Game, 0)


func _roof_over(bw: BuildWorld, at: Vector3) -> void:
	for cx in 3:
		for cz in 2:
			bw.place("wood_roof", at + Vector3(cx * 2, 0, cz * 2), 1, Game, 1)


func _house_after(p: Player) -> void:
	var at := _house_site()
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	_cottage(bw, at)
	await _game_wait(1.2)
	_roof_over(bw, at)
	for x in [0, 2, 4]:
		bw.place("fence_panel", at + Vector3(x - 4.0, 0, 5), 0, Game, 0)
	bw.place("stone_wall", at + Vector3(8, 0, 3), 0, Game, 0)
	bw.place("lantern", at + Vector3(6, 0, 4), 0, Game, 0)
	Game.time_of_day = 0.42
	p.global_position = at + Vector3(8, 0.1, 8)
	var cam := _free_cam(at + Vector3(9.5, 5.0, 10.5), at + Vector3(1.8, 1.3, 1.0), 50.0)
	# Mid-assembly: slow motion while the roof is still flying together.
	Engine.time_scale = 0.12
	await _wait(2)
	for i in 400:
		await get_tree().process_frame
		if i > 4:
			break
	await _freeze_shot("b4_assembling.png")
	await _game_wait(1.5)
	await _shot("b1_cottage.png")
	Game.time_of_day = 0.93
	await _wait(40)
	await _shot("b2_cottage_night.png")
	# Walk up to the door: it swings, and the roof cuts away once inside.
	Game.time_of_day = 0.45
	cam.global_position = at + Vector3(5.0, 3.0, 8.0)
	cam.look_at(at + Vector3(2.0, 1.0, 2.5))
	p.global_position = at + Vector3(2.0, 0.2, 4.1)
	p._model.rotation.y = PI
	await _game_wait(1.2)
	await _shot("b3_door.png")
	cam.current = false
	p.camera.current = true
	bw.place("wood_bed", at + Vector3(0, 0, 0), 0, Game, 0)
	bw.place("wood_table", at + Vector3(4, 0, 0), 0, Game, 0)
	bw.place("wood_chair", at + Vector3(4, 0, 2), 2, Game, 0)
	var bed: BuildPiece = bw.pieces[BuildWorld.key_for("wood_bed", at, 0)]
	print("COMFORT ", bw.comfort_at(bed))
	await _view(p, 0.45, at + Vector3(2.0, 0.25, 1.2), 0.3, -0.62, 6.0, "b5_indoors.png")
	print("HIDDEN ", bw._hidden.size())
	# An upstairs balcony with stairs, and the support-coloured ghost.
	var b2 := at + Vector3(-10, 0, 2)
	bw.place("wood_stairs", b2 + Vector3(0, 0, -2), 0, Game, 0)
	for x2 in [0, 2]:
		bw.place("wood_wall", b2 + Vector3(x2, 0, 1), 0, Game, 0)
		bw.place("wood_floor", b2 + Vector3(x2, 0, 0), 0, Game, 1)
		bw.place("wood_floor", b2 + Vector3(x2, 0, 2), 0, Game, 1)
		bw.place("wood_window", b2 + Vector3(x2, 0, 3), 0, Game, 1)
	bw.place("wood_wall", b2 + Vector3(3, 0, 0), 1, Game, 1)
	bw.place("fence_panel", b2 + Vector3(-1, 0, 0), 1, Game, 1)
	Game.set_tool(GameState.Tool.BUILD)
	bw.piece_id = "wood_floor"
	p.global_position = b2 + Vector3(2.0, 2.5, 0.2)
	p._model.rotation.y = PI * 0.5
	cam.current = true
	cam.global_position = b2 + Vector3(9.0, 5.6, -7.0)
	cam.look_at(b2 + Vector3(1.0, 1.8, 0.5))
	await _game_wait(1.5)
	print("GHOST support=", bw._ghost_support, " level=", bw._ghost_level, " ok=", bw._ghost_ok, " py=", p.global_position.y)
	await _shot("b6_upstairs_ghost.png")
	# Pull out both supporting walls: the whole balcony comes down.
	Game.set_tool(GameState.Tool.HOE)
	p.global_position = b2 + Vector3(7, 0.2, -3)
	bw.demolish(BuildWorld.key_for("wood_wall", b2 + Vector3(0, 0, 1), 0, 0), Game)
	await _game_wait(0.8)
	bw.demolish(BuildWorld.key_for("wood_wall", b2 + Vector3(2, 0, 1), 0, 0), Game)
	Engine.time_scale = 1.0
	await _game_wait(0.55)
	await _freeze_shot("b7_collapse.png")
	await _game_wait(4.5)
	await _shot("b8_rubble_bundles.png")
	print("PICKUPS ", get_tree().get_nodes_in_group("pickup").size(), " debris ", get_tree().get_nodes_in_group("build_debris").size())


func _walk(p: Player, secs: float) -> void:
	Input.action_press("move_forward")
	var t := 0.0
	while t < secs:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	await _game_wait(0.3)


## Real player, real input: through the swinging door, up the stairs, and a placement via use().
func _house_walk(p: Player) -> void:
	var at := _house_site()
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	_cottage(bw, at)
	_roof_over(bw, at)
	Game.time_of_day = 0.45
	await _game_wait(1.0)
	p.global_position = at + Vector3(2.0, 0.2, 6.0)
	p._yaw = 0.0   # forward is -Z, into the house
	await _game_wait(0.5)
	await _walk(p, 1.5)
	var door: BuildPiece = bw.pieces[BuildWorld.key_for("wood_door", at + Vector3(2, 0, 3), 0)]
	print("WALKED_IN z=", p.global_position.z - at.z, " covered=", bw.is_covered(p.global_position), " door_angle=", door.find_children("*", "DoorLeaf", true, false)[0].angle)
	var s0 := at + Vector3(-8, 0, 0)
	bw.place("wood_stairs", s0, 0, Game, 0)
	bw.place("wood_wall", s0 + Vector3(0, 0, 3), 0, Game, 0)
	bw.place("wood_floor", s0 + Vector3(0, 0, 2), 0, Game, 1)
	await _game_wait(1.0)
	p.global_position = s0 + Vector3(0, 0.2, -2.4)
	p._yaw = PI    # forward is +Z, up the stairs
	await _game_wait(0.4)
	await _walk(p, 1.5)
	print("CLIMBED y=", p.global_position.y, " z=", p.global_position.z - s0.z)
	await _walk(p, 0.45)
	print("TOP y=", p.global_position.y, " z=", p.global_position.z - s0.z)
	Game.set_tool(GameState.Tool.BUILD)
	bw.piece_id = "fence_panel"
	p.global_position = at + Vector3(-4, 0.2, 8)
	p._model.rotation.y = 0.0
	await _game_wait(0.8)
	var n := Game.built.size()
	var anim := bw.use(p)
	await _game_wait(0.8)
	print("USE placed=", Game.built.size() - n, " anim=", anim, " entry=", Game.built[-1])
	n = Game.built.size()
	await _game_wait(0.2)
	bw.use(p)
	await _game_wait(0.3)
	print("USE demolished=", n - Game.built.size())


func _until(cond: Callable, max_frames: int = 3000) -> void:
	for i in max_frames:
		if cond.call():
			return
		await get_tree().process_frame
	print("TIMEOUT waiting")


## The whole trip with a scripted pilot: workshop, launch, landing, Moon walk and home again.
func _space_shots(p: Player) -> void:
	var sp: SpaceProgram = main.space
	var hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	main._playtest_launch_ready()
	await _wait(40)
	await _view(p, 0.45, p.global_position, 0.1, -0.1, 9.0, "m1_pad.png")
	sp.open_workshop()
	await _game_wait(1.0)
	await _shot("m2_workshop.png")
	sp.workshop.flip("fins", 1)
	sp.workshop.unlock_current()
	sp.workshop.flip("engine", 1)
	sp.workshop.unlock_current()
	sp.workshop.flip("paint", 2)
	sp.workshop.flip("nose", 1)
	await _game_wait(1.5)
	await _shot("m3_workshop_custom.png")
	sp.workshop.unlock_current()
	var pilot := func():
		if sp.sim == null:
			return [false, 0.0, false]
		var a: Array = sp.sim.autopilot()
		return [a[0], a[1], sp.sim.alt > 520.0]
	sp.scripted = pilot
	sp.launch()
	await _until(func(): return sp._t > 2.3)
	await _shot("m4_countdown.png")
	await _until(func(): return sp.sim.alt > 45.0)
	await _shot("m5_liftoff.png")
	await _until(func(): return sp.sim.separated)
	await _wait(8)
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("m6_separation.png"))
	await _until(func(): return sp.sim.alt > 880.0)
	await _shot("m7_high.png")
	await _until(func(): return sp.state == SpaceProgram.State.TRANSIT)
	print("ORBIT time=", sp.sim.time, " fuel=", sp.sim.fuel, " tumbles=", sp.sim.tumbles)
	await _until(func(): return sp.state == SpaceProgram.State.LANDING)
	await _until(func(): return sp.sim.alt < 55.0)
	await _shot("m8_landing.png")
	await _until(func(): return sp.state == SpaceProgram.State.MOON)
	print("LANDED grade=", sp.sim.grade if sp.sim != null else "-", " landings=", Game.moon_landings, " ending=", Game.ending)
	await _game_wait(1.5)
	await _shot("m9_ending.png")
	sp.ui.card_title = ""
	sp.ui.visible = false
	await _game_wait(0.6)
	await _shot("n1_moon.png")
	# Real input: walk about, jump, plant the flag, mine cheese.
	var y0 := p.global_position.y
	p._yaw = 0.5
	await _walk(p, 1.6)
	Input.action_press("move_forward")
	Input.action_press("jump")
	await _wait(2)
	Input.action_release("jump")
	var peak := p.global_position.y
	for i in 40:
		await get_tree().physics_frame
		peak = maxf(peak, p.global_position.y)
	await _shot("n2_jump.png")
	Input.action_release("move_forward")
	await _game_wait(2.5)
	print("MOON jump rise=", peak - y0, " prints=", sp.moon.print_count(), " y=", p.global_position.y)
	sp.moon.flag.interact(Game)
	var f := sp.moon.flag.global_position
	p.global_position = f + Vector3(-1.4, 0.3, 1.0)
	await _game_wait(1.5)
	p.set_view(-0.35, -0.12, 7.5)
	await _game_wait(0.8)
	await _shot("n3_flag.png")
	var rock: MineRock = sp.moon.get_node("MoonRock_0")
	Game.set_tool(GameState.Tool.PICKAXE)
	p.global_position = rock.global_position + Vector3(0, 0.4, 2.0)
	p._model.rotation.y = PI
	p.set_view(0.15, -0.35, 6.5)
	await _game_wait(1.2)
	await _shot("n4_cheese.png")
	for i in 4:
		rock.interact(Game)
		await _game_wait(0.25)
	await _game_wait(0.35)
	await _shot("n5_cheese_pop.png")
	await _game_wait(3.0)
	print("CHEESE held=", Game.count("moon_cheese"), " broken=", rock.broken)
	sp.fly_home()
	await _until(func(): return sp.ship != null and sp.state == SpaceProgram.State.HOMEWARD and sp.ui.fade < 0.05 and sp.rocket.visible == false and sp._chute != null)
	await _game_wait(1.4)
	await _shot("n6_parachute.png")
	await _until(func(): return sp.state == SpaceProgram.State.IDLE)
	await _game_wait(1.0)
	print("HOME state=", sp.state, " pos=", p.global_position, " gravity=", p.gravity_scale, " rocket_visible=", sp.rocket.visible)
	await _shot("n7_home.png")


func _tap(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)


func _key(action: String, on: bool) -> void:
	if on and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not on and Input.is_action_pressed(action):
		Input.action_release(action)


## Headless check with real input actions only (no scripted pilot): E at the console, the
## LAUNCH button, Space + A/D to orbit and to land, then walk, jump, and fly home.
##   godot --headless --path . -- --shots=/tmp/x --only=m0real
func _space_real_input(p: Player) -> void:
	var sp: SpaceProgram = main.space
	main._playtest_launch_ready()
	var console: Node3D = main.get_node("Spaceport/LaunchConsole")
	p.global_position = console.global_position + Vector3(-0.4, 0.2, 1.3)
	p._model.rotation.y = PI
	await _game_wait(0.6)
	await _tap("interact")
	await _game_wait(0.4)
	print("WORKSHOP open=", sp.workshop != null)
	if sp.workshop == null:
		return
	await _tap("pause")
	await _game_wait(0.4)
	print("ESC closed=", sp.workshop == null, " state=", sp.state, " player_active=", p.is_physics_processing(), " settings_open=", main.get_node("SettingsMenu").is_open())
	await _game_wait(1.2)
	await _tap("interact")
	await _game_wait(0.4)
	print("REOPEN ok=", sp.workshop != null)
	sp.workshop._launch.pressed.emit()
	await _until(func(): return sp.state == SpaceProgram.State.ASCENT, 20000)
	print("LIFTOFF model_shown=", p._model.visible)
	var overheats := 0
	while sp.state == SpaceProgram.State.ASCENT:
		var f := sp.sim
		_key("jump", f.heat < 0.82)
		_key("move_left", f.tilt > 0.08)
		_key("move_right", f.tilt < -0.08)
		if f.can_separate() and f.alt > 520.0:
			await _tap("interact")
		await get_tree().process_frame
	for a in ["jump", "move_left", "move_right"]:
		_key(a, false)
	print("ASCENT end state=", sp.state, " outcome=", sp.sim.outcome, " t=", snappedf(sp.sim.time, 0.1), " fuel=", snappedf(sp.sim.fuel, 0.01), " tumbles=", sp.sim.tumbles, " sep=", sp.sim.separated)
	await _until(func(): return sp.state == SpaceProgram.State.LANDING, 40000)
	while sp.state == SpaceProgram.State.LANDING:
		var l := sp.sim
		_key("jump", l.vel < -clampf(l.alt * 0.16, 3.5, 18.0))
		var want := clampf(-l.side * 0.6, -4.0, 4.0)
		_key("move_left", l.side_vel > want + 0.4)
		_key("move_right", l.side_vel < want - 0.4)
		await get_tree().process_frame
	for a in ["jump", "move_left", "move_right"]:
		_key(a, false)
	print("LANDING grade=", sp.sim.grade, " side=", snappedf(sp.sim.side, 0.1))
	await _until(func(): return sp.state == SpaceProgram.State.MOON, 40000)
	await _game_wait(1.5)
	var y0 := p.global_position.y
	print("ON MOON floor=", p.is_on_floor(), " gravity=", p.gravity_scale, " clock=", Game.clock_running)
	var peak := y0
	_key("jump", true)
	for i in 30:
		await get_tree().physics_frame
		peak = maxf(peak, p.global_position.y)
	_key("jump", false)
	for i in 200:
		await get_tree().physics_frame
		peak = maxf(peak, p.global_position.y)
	print("JUMP rise=", snappedf(peak - y0, 0.01), " landed=", p.is_on_floor())
	p.set_view(PI, -0.3, 7.0)
	await _walk(p, 1.5)
	print("WALK prints=", sp.moon.print_count(), " pos=", p.global_position - Moon.ORIGIN)
	# Run at the edge for a long while: the fence must hold.
	p.set_view(0.0, -0.3, 7.0)
	_key("sprint", true)
	await _walk(p, 12.0)
	_key("sprint", false)
	var q := p.global_position - Moon.ORIGIN
	print("EDGE radius=", snappedf(Vector2(q.x, q.z).length(), 0.1), " y=", snappedf(q.y, 0.1))
	var spot: Node3D = sp.moon.get_node("LanderSpot")
	p.global_position = spot.global_position + Vector3(0, 0.4, 1.4)
	p._model.rotation.y = PI
	await _game_wait(2.0)
	print("TARGET at lander=", p.target is LanderSpot)
	await _tap("interact")
	await _until(func(): return sp.state == SpaceProgram.State.IDLE, 60000)
	await _game_wait(0.5)
	print("HOME gravity=", p.gravity_scale, " floor=", p.is_on_floor(), " model=", p._model.visible, " rocket=", sp.rocket.visible, " moon_hidden=", not sp.moon.visible, " clock=", Game.clock_running, " physics=", p.is_physics_processing())
	# A second flight with hands off the controls must parachute home, never get stuck.
	sp.launch()
	await _until(func(): return sp.state == SpaceProgram.State.ASCENT, 20000)
	sp.sim.fuel = 0.02
	_key("jump", true)
	await _until(func(): return sp.state == SpaceProgram.State.IDLE, 60000)
	_key("jump", false)
	print("ABORT recovered state=", sp.state, " model=", p._model.visible, " physics=", p.is_physics_processing(), " rocket=", sp.rocket.visible)


## Before/after view: three kinds of rock side by side on open ground.
func _rock_row(p: Player) -> Array:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.set_tool(GameState.Tool.PICKAXE)
	var at := _clear_spot(p) + Vector3(3.0, 0, 0)
	for t in main.find_children("*", "Node3D", true, false):
		if t is TrafficCar:
			t.queue_free()
	var rocks := []
	for i in 3:
		var r := MineRock.new()
		r.name = ["ShotRockA", "ShotRockB", "ShotRockC"][i]
		r.kind = ["", "rich", "geode"][i]
		r.position = at + Vector3(-2.6 + 2.6 * i, 0, 0)
		r.position.y = Terrain.height_at(r.position.x, r.position.z)
		main.add_child(r)
		rocks.append(r)
	return rocks


func _rock_cam(target: Vector3, off: Vector3, fov: float = 45.0) -> void:
	_free_cam(target + off, target + Vector3(0, 0.6, 0), fov)


func _rock_after(p: Player) -> void:
	var rocks := _rock_row(p)
	var mid: MineRock = rocks[1]
	var at := mid.global_position
	Game.time_of_day = 0.42
	await _wait(30)
	# The player stands in front of the middle rock, with the gold mark turned toward them.
	p.global_position = at + Vector3(0.9, 0.1, 1.7)
	p._model.rotation.y = PI + 0.4
	mid.spot_yaw = 0.15
	mid._refresh()
	_rock_cam(at, Vector3(0.6, 2.2, 5.6))
	await _wait(40)
	await _shot("k1_rocks.png")
	_rock_cam(at, Vector3(-0.5, 1.5, 2.9))
	await _shot("k2_sweetspot.png")
	mid.strike(Game, Vector3(1, 0, 0.9).normalized(), 0.9)
	await _wait(150)
	Engine.time_scale = 1.0
	mid.spot_yaw = -0.1
	mid._refresh()
	_rock_cam(at, Vector3(0.4, 1.8, 3.6))
	await _shot("k3_cracked.png")
	mid.strike(Game, Vector3(0, 0, 1), 0.3)
	await _game_wait(0.14)
	_rock_cam(at, Vector3(0.6, 2.2, 4.8))
	await _freeze_shot("k4_sweet_hit.png")
	await _wait(30)
	var yaw: float = mid.spot_yaw
	mid.strike(Game, Vector3(sin(yaw), 0, cos(yaw)), 0.6)
	await _game_wait(0.2)
	await _freeze_shot("k5_burst.png")
	p.global_position = at + Vector3(-12, 0.1, 9)
	await _game_wait(1.6)
	_rock_cam(at, Vector3(0.3, 2.6, 4.2))
	await _freeze_shot("k6_loot.png")
	# Crystal Lamps beside a cheese boulder at night.
	var bw: BuildWorld = main.get_tree().get_first_node_in_group("buildworld")
	for i in 5:
		Game.add_item("crystal_lamp", 1)
		var spot := Vector3(roundf(at.x) - 4.0 + 2.0 * i, 0, roundf(at.z) + 2.0)
		bw.place("crystal_lamp", spot, 0, Game)
		var piece: BuildPiece = bw.pieces[BuildWorld.key_for("crystal_lamp", spot, 0)]
		piece.set_tint(i)
	Game.time_of_day = 0.92
	await _wait(60)
	_rock_cam(at + Vector3(0, 0, 1.5), Vector3(0.8, 2.4, 6.5), 50.0)
	await _shot("k7_lamps_night.png")


## Draw calls for a roofed cottage, measured by the renderer.
func _perf_shot(p: Player) -> void:
	var at := _house_site()
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	_free_cam(at + Vector3(9.0, 5.2, 10.0), at + Vector3(2.0, 1.4, 1.0), 50.0)
	p.global_position = at + Vector3(9, 0.1, 9)
	Game.time_of_day = 0.42
	await _wait(40)
	var empty := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_cottage(bw, at)
	await _game_wait(1.2)
	_roof_over(bw, at)
	await _game_wait(2.5)
	await _wait(10)
	var built := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("DRAWCALLS empty=", empty, " with_cottage=", built, " cottage=", built - empty)
	await _snap("p_cottage.png")


## Lady Honksworth's visit driven by hand-stepped ticks (software frames are too slow to time),
## then the scarecrow wardrobe, its placement ring and her huff.
func _goose_shots(p: Player) -> void:
	await _farm_overview(p, "none")
	var goose: Goose = main.goose
	goose.set_process(false)
	var far := Vector3(30, 0, 30)
	var plot: FarmPlot = main.get_node("Farm/Plot_07")
	var cam := get_viewport().get_camera_3d()
	cam.queue_free()
	goose.visit(Game)
	plot = goose.target
	print("TARGET ", plot.name, " ", plot.crop)
	for i in 30:
		goose.tick(0.05, Game, far)
	var c := _free_cam(goose.position + Vector3(2.6, 0.6, 3.4), goose.position, 52.0)
	await _snap("g1_glide.png")
	c.queue_free()
	for i in 400:
		if goose.state == Goose.State.TUG:
			break
		goose.tick(0.05, Game, far)
	for i in 28:
		goose.tick(0.05, Game, far)
	var at := plot.global_position
	var c2 := _free_cam(at + Vector3(1.9, 1.5, 2.5), at + Vector3(0, 0.55, 0), 48.0)
	await _snap("g2_tug.png")
	for i in 400:
		if goose.state == Goose.State.FLEE:
			break
		goose.tick(0.05, Game, far)
	p.global_position = goose.position + Vector3(-1.5, 0.1, -0.6)
	p._model.rotation.y = atan2(1.5, 0.6)
	for i in 6:
		goose.tick(0.05, Game, p.global_position)
	c2.queue_free()
	var c3 := _free_cam(goose.position + Vector3(1.0, 1.5, 3.3), goose.position + Vector3(-0.4, 0.6, 0), 50.0)
	await _snap("g3_chase.png")
	goose.bonk(Game)
	Engine.time_scale = 0.12
	await _game_wait(0.22)
	await _snap("g4_bonk.png")
	Engine.time_scale = 1.0
	await _wait(25)
	await _snap("g5_drops.png")
	goose._leave()
	c3.queue_free()
	# The wardrobe.
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	Game.add_item("scarecrow", 8)
	for n in get_tree().get_nodes_in_group("pickup"):
		n.queue_free()
	for i in 5:
		bw.place("scarecrow", Vector3(-4 + i * 2, 0, 8), 0, Game)
	await _game_wait(0.8)
	var row := 0
	for piece in bw.pieces.values():
		for ch in piece.get_children():
			if ch is ScarecrowSpot:
				ch.set_outfit(row)
				ch._ring_t = 0.0
				row += 1
	p.global_position = Vector3(6.5, 0.1, 9)
	var c4 := _free_cam(Vector3(0.3, 2.1, 13.4), Vector3(0, 1.1, 8), 50.0)
	await _wait(60)
	await _snap("g6_wardrobe.png")
	c4.queue_free()
	for k in bw.pieces.keys():
		bw.demolish(k, Game)
	for n in get_tree().get_nodes_in_group("pickup") + get_tree().get_nodes_in_group("build_debris"):
		n.queue_free()
	await _game_wait(0.3)
	for i in [5, 6, 9]:
		(main.get_node("Farm/Plot_%02d" % i) as FarmPlot).from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 9})
	for i in [0, 1, 2, 3, 4, 7, 8, 11, 12, 13, 14, 15, 10]:
		(main.get_node("Farm/Plot_%02d" % i) as FarmPlot).from_dict({"state": FarmPlot.State.TILLED})
	bw.place("scarecrow", Vector3(0, 0, 0), 0, Game)
	goose.visit(Game)
	for i in 75:
		goose.tick(0.05, Game, far)
	print("BALK state ", goose.state)
	p.global_position = Vector3(0.5, 0.1, 10.5)
	_free_cam(Vector3(5.6, 5.4, 9.8), Vector3(0.0, 0.2, 2.2), 52.0)
	await _wait(8)
	for piece in bw.pieces.values():
		for ch in piece.get_children():
			if ch is ScarecrowSpot:
				ch.show_reach(20.0)
	await _wait(25)
	await _snap("g7_guarded.png")


## The real game, real input actions: let her steal, sprint after her, swing, walk over the loot.
func _goose_real_input(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var goose: Goose = main.goose
	var results: Array = []
	for round in 5:
		for n in get_tree().get_nodes_in_group("pickup"):
			n.queue_free()
		Game.inventory.erase("carrot")
		Game.inventory.erase("goose_feather")
		for i in 16:
			(main.get_node("Farm/Plot_%02d" % i) as FarmPlot).from_dict({"state": FarmPlot.State.TILLED})
		var at: int = [5, 0, 15, 3, 10][round]
		(main.get_node("Farm/Plot_%02d" % at) as FarmPlot).from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 9})
		p.global_position = Vector3(0.0, 0.2, 8.5)
		p.velocity = Vector3.ZERO
		Game.set_tool(GameState.Tool.HOE)
		await _wait(10)
		goose.visit(Game)
		await _until(func(): return goose.state == Goose.State.FLEE)
		var started := goose.position
		var t := 0.0
		var swings := 0
		var cool := 0.0
		while goose.state == Goose.State.FLEE and t < 8.0:
			var to := goose.global_position - p.global_position
			p._yaw = atan2(-to.x, -to.z)
			_key("move_forward", true)
			_key("sprint", true)
			cool -= get_process_delta_time()
			if Vector2(to.x, to.z).length() < 1.7 and cool <= 0.0:
				_tap("interact")
				swings += 1
				cool = 0.35
			await get_tree().process_frame
			t += get_process_delta_time()
		_key("move_forward", false)
		_key("sprint", false)
		var bonked := goose.loot == "" and goose.state == Goose.State.FLY and t < Goose.FLEE_TIME
		# Walk to whatever dropped.
		var w := 0.0
		while w < 6.0:
			var items := get_tree().get_nodes_in_group("pickup")
			if items.is_empty():
				break
			var to2: Vector3 = (items[0] as Node3D).global_position - p.global_position
			p._yaw = atan2(-to2.x, -to2.z)
			_key("move_forward", Vector2(to2.x, to2.z).length() > 0.4)
			await get_tree().process_frame
			w += get_process_delta_time()
		_key("move_forward", false)
		print("ROUND plot ", at, " bonked=", bonked, " chase_s=", snappedf(t, 0.1), " swings=", swings, " ran_from=", started.snapped(Vector3.ONE * 0.1), " carrot=", Game.count("carrot"), " feather=", Game.count("goose_feather"), " player=", p.global_position.snapped(Vector3.ONE * 0.1))
		goose._leave()
		await _wait(10)


## Gran's wheelbarrow, driven with the real input actions: parked, grabbed, scooping logs,
## loaded, a sprint corner that spills, and a bulk sale at the bin.
func _barrow_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var br: Barrow = main.get_node("Barrow")
	p.global_position = Vector3(0.4, 0.1, 10.4)
	var cam := _free_cam(Vector3(-0.2, 2.7, 11.6), Vector3(3.2, 0.4, 7.2), 50.0)
	await _wait(40)
	await _snap("w0_before.png")
	Game.add_item("wheelbarrow", 1)
	await _phys_wait(0.8)
	await _wait(10)
	await _snap("w1_parked.png")
	# Grab it and walk down the open grass, scooping as we go.
	var start := Vector3(-8.0, 0.1, 13.0)
	br.position = start
	br.heading = PI * 0.5
	br.rotation.y = br.heading
	p.global_position = start - br.forward() * Barrow.OFFSET
	await _wait(4)
	print("GRAB ", p.grab_barrow(br))
	var kinds := ["wood", "wood", "stone", "copper_ore", "hay", "wood", "stone", "carrot", "turnip", "plank", "wood", "gem"]
	for k in kinds.size():
		var l := WoodLog.new()
		l.item_id = kinds[k]
		if l.item_id != "wood" and l.item_id != "plank":
			l.chunk_color = WoodLog.drop_color(l.item_id)
		l.game = Game
		main.add_child(l)
		l.global_position = start + Vector3(2.2 + k * 0.55, 0.5, 0.55 * ((k % 3) - 1))
	await _phys_wait(1.0)
	p._yaw = -PI * 0.5      # "forward" is +X
	cam.global_position = start + Vector3(4.6, 2.3, 4.2)
	cam.look_at(start + Vector3(2.6, 0.5, 0.0))
	Input.action_press("move_forward")
	await _snap("w2_scooping.png")
	await _phys_wait(1.2)
	Input.action_release("move_forward")
	await _phys_wait(0.6)
	var at := br.global_position
	print("CARGO ", br.cargo.size(), " ", br.cargo, " kg=", br.load_kg(), " pockets_wood=", Game.count("wood"), " moved=", at.distance_to(start))
	cam.global_position = at + Vector3(1.9, 1.7, 2.1)
	cam.look_at(at + Vector3(-0.35, 0.55, 0.0))
	await _wait(8)
	await _snap("w3_loaded.png")
	# Upgrades bolt on.
	Game.add_item("barrow_boards", 1)
	Game.add_item("barrow_spring", 1)
	for k in 12:
		br.load_item(["wood", "hay", "plank"][k % 3])
	await _phys_wait(0.8)
	cam.global_position = at + Vector3(1.5, 1.35, 1.9)
	cam.look_at(at + Vector3(0.0, 0.55, 0.1))
	await _wait(8)
	await _snap("w4_upgraded.png")
	# The player's own camera, with the HUD prompt.
	cam.current = false
	p.camera.current = true
	p._yaw = -PI * 0.5
	p._pitch = -0.45
	p._zoom = 6.0
	await _wait(30)
	await _snap("w5_player_view.png")
	# Sprint, then wrench it round without the sprung wheel: the load goes over the side.
	Game.remove_item("barrow_spring", 1)
	br.refresh_owned(Game)
	br.position = Vector3(-10.0, br.position.y, 13.0)
	p.global_position = br.position - br.forward() * Barrow.OFFSET
	p._push_from = p.global_position
	cam.current = true
	for k in 14:
		br.load_item("stone")
	await _phys_wait(0.5)
	var had := br.cargo.size()
	print("SPILL load frac=", br.load_frac())
	Input.action_press("sprint")
	Input.action_press("move_forward")
	await _phys_wait(1.0)
	cam.global_position = br.global_position + Vector3(4.6, 3.0, 2.0)
	cam.look_at(br.global_position + Vector3(1.0, 0.4, -0.6))
	Input.action_release("move_forward")
	Input.action_press("move_left")
	var peak := 0.0
	var snapped := false
	var t := 0.0
	while t < 0.8:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		peak = maxf(peak, absf(br.tilt))
		if not snapped and br.cargo.size() < had:
			await _wait(3)
			await _snap("w6_spill.png")
			snapped = true
	Input.action_release("move_left")
	Input.action_release("sprint")
	print("SPILL had=", had, " now=", br.cargo.size(), " peak_tilt=", peak)
	await _phys_wait(1.0)
	# Park by the sell bin and tip it.
	br.position = Vector3(6.4, 0.0, 8.5)
	br.heading = PI
	br.rotation.y = PI
	p.global_position = br.position - br.forward() * Barrow.OFFSET
	p._push_from = p.global_position
	await _phys_wait(0.6)
	var money := Game.money
	cam.global_position = Vector3(10.0, 2.6, 10.6)
	cam.look_at(Vector3(6.2, 0.8, 7.4))
	print("NEARBIN ", br.near_bin(), " prompt=", br.get_prompt(Game))
	var ev := InputEventAction.new()
	ev.action = "drop_item"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _phys_wait(0.2)
	await _snap("w7_tip_sale.png")
	print("SALE money +", Game.money - money, " cargo=", br.cargo.size())
	var use := InputEventAction.new()
	use.action = "interact"
	use.pressed = true
	Input.parse_input_event(use)
	await _phys_wait(0.3)
	print("RELEASED ", p.barrow == null, " pusher=", br.pusher)
	# And grab it again with a real E press, from the target the player finds on its own.
	await _phys_wait(0.8)
	print("TARGET ", p.target)
	var again := InputEventAction.new()
	again.action = "interact"
	again.pressed = true
	Input.parse_input_event(again)
	await _phys_wait(0.3)
	print("REGRAB ", p.barrow == br)
	# Walls stop a barrow: shove it at the workbench corner and see that it does not go through.
	br.load_item("wood")
	var wall := Art.solid_box(main, br.global_position + br.forward() * 2.4, Vector3(4.0, 1.5, 0.3), Color(0.6, 0.6, 0.6))
	var wall_z := wall.global_position.z
	p._yaw = atan2(-br.forward().x, -br.forward().z)
	Input.action_press("move_forward")
	await _phys_wait(1.5)
	Input.action_release("move_forward")
	var nose := br.global_position + br.forward() * (Barrow.WHEEL_Z + 0.27)
	print("WALL nose_z=", nose.z, " wall_z=", wall_z, " player=", p.global_position, " still_pushing=", p.barrow == br)


## Waits in physics time: slow software frames drop physics steps, so wall/frame time lies.
func _phys_wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await get_tree().physics_frame


## The first hiding place before this feature had anything to say about it.
func _treasure_before(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	await _wait(40)
	await _view(p, 0.42, Vector3(1.6, 0.1, -7.0), 0.5, -0.5, 4.5, "t0_before.png")


## The whole hunt through real key presses: bottle, map, shovel, boot, digging, chest.
func _treasure_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var hunt: TreasureHunt = main.get_node("TreasureHunt")
	Game.delete_save()
	Game.toast.connect(func(msg): print("toast: ", msg))
	await _wait(40)
	var b := TreasureHunt.BOTTLE_SPOT
	p._model.rotation.y = -PI / 2.0
	await _view(p, 0.42, Vector3(b.x + 1.9, 0.1, b.z - 0.2), 0.9, -0.55, 3.2, "t1k_bottle_close.png")
	p._model.rotation.y = PI / 2.0
	await _view(p, 0.42, Vector3(b.x - 0.1, 0.1, b.z + 1.1), 0.25, -0.5, 4.5, "t1a_bottle.png")
	p._model.rotation.y = PI
	await _wait(20)
	print("prompt: ", p.target.get_prompt(Game) if p.target != null else "none")
	await _tap("interact")
	await _wait(30)
	print("map active: ", hunt.map_active)
	await _shot("t1b_map.png")
	await _tap("treasure_map")
	Game.add_item("boot_meter", 1)
	await _tap("tool_1")   # the Hoe is already out, so one press swaps to the Shovel
	print("tool: ", Game.tool_label(0), " ", Game.current_tool == GameState.Tool.SHOVEL)
	var t := hunt.target_pos()
	var at := Vector3(t.x, 0.1, t.y)
	p.global_position = at + Vector3(5.0, 0, 0)
	p._model.rotation.y = -PI / 2.0
	await _view(p, 0.42, at + Vector3(5.0, 0, 0), 0.35, -0.5, 6.0, "t1c_boot_cool.png")
	# A near miss, then three bites on the X.
	p.global_position = at + Vector3(3.9, 0, 0)
	await _wait(10)
	await _tap("interact")
	await _wait(60)
	await _view(p, 0.42, at + Vector3(TreasureHunt.REACH, 0, 0), 0.35, -0.55, 5.0, "t1d_boot_hot.png")
	for i in 3:
		p._model.rotation.y = -PI / 2.0
		await _wait(4)
		await _tap("interact")
		if i == 1:
			await _phys_wait(0.35)
			await _grab("t1e_dig.png")
		await _phys_wait(1.0)
		print("depth ", hunt.depth, " chest up ", hunt.chest_up, " target ", p.target, " yaw ", p.face_yaw, " pos ", p.global_position, " X ", t, " holes ", hunt.holes().size())
		if i == 1:
			await _shot("t1f_hole.png")
	await _phys_wait(1.5)
	await _shot("t1g_chest.png")
	p.global_position = at + Vector3(1.4, 0, 0)
	p._model.rotation.y = -PI / 2.0
	await _wait(20)
	print("prompt: ", p.target.get_prompt(Game) if p.target != null else "none")
	var money := Game.money
	await _tap("interact")
	await _phys_wait(0.45)
	await _grab("t1h_open.png")
	await _phys_wait(0.5)
	print("found ", hunt.found, " paid ", Game.money - money)
	await _shot("t1i_loot.png")
	await _phys_wait(2.5)
	print("inventory ", Game.inventory)
	# Night ping, to see the boot light and rings.
	hunt.start_map()
	var t2 := hunt.target_pos()
	await _view(p, 0.88, Vector3(t2.x + 4.0, 0.1, t2.y), 0.35, -0.55, 6.0, "t1j_night.png")


## Before the Hen House: a hand-built fence square and friendly hens with nowhere to live.
func _coop_before(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	Game.add_item("fence_panel", 8)
	for e in [[Vector3(-10, 0, 3), 0], [Vector3(-8, 0, 3), 0], [Vector3(-10, 0, 7), 0], [Vector3(-8, 0, 7), 0], [Vector3(-11, 0, 4), 1], [Vector3(-11, 0, 6), 1], [Vector3(-7, 0, 4), 1], [Vector3(-7, 0, 6), 1]]:
		bw.place("fence_panel", e[0], e[1], Game)
	var i := 0
	for n in get_tree().get_nodes_in_group("flock"):
		var hen := n as Critter
		hen.befriend(Game)
		hen.position = Vector3(-10.0 + (i % 2) * 1.6, 0, 4.2 + (i / 2) * 1.4)
		i += 1
	await _view(p, 0.42, Vector3(-9, 0.2, 9.0), 0.0, -0.7, 6.0, "h0_before.png")


## The Hen House, played through: shut a pen, carry-throw hens in, watch one lay, gather,
## leave a pair overnight, watch the hatch and the chick march after its mum.
func _coop_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	var house := get_tree().get_first_node_in_group("henhouse") as HenHouse
	var hens: Array = []
	for n in get_tree().get_nodes_in_group("flock"):
		(n as Critter).befriend(Game)
		(n as Critter).position = Vector3(20, 0, 20)   # out of the way until they are put in
		(n as Critter).tamed = false
		hens.append(n)
	Game.add_item("fence_panel", 9)
	Game.add_item("pen_gate", 1)
	Game.add_item("nest_box", 1)
	bw.place("nest_box", Vector3(-14, 0, 4), 0, Game)
	for e in [[Vector3(-14, 0, 3), 0], [Vector3(-12, 0, 3), 0], [Vector3(-12, 0, 7), 0], [Vector3(-15, 0, 4), 1], [Vector3(-15, 0, 6), 1], [Vector3(-11, 0, 4), 1], [Vector3(-11, 0, 6), 1]]:
		bw.place("fence_panel", e[0], e[1], Game)
	bw.place("pen_gate", Vector3(-14, 0, 7), 0, Game)
	var cam := Vector3(-13, 0.2, 9.2)
	await _view(p, 0.42, cam, 0.0, -0.75, 5.5, "h1a_pen.png")
	house.celebrate(house.pen_at(Vector3(-14, 0, 4)))
	await _game_wait(0.6)
	await _snap("h1k_pen_complete.png")
	for i in 2:
		var h: Critter = hens[i + 1]
		h.tamed = true
		h.global_position = Vector3(-12.2 + i * 0.5, 0.1, 5.0 + i * 1.0)
		house.try_settle(h)
	await _game_wait(0.3)
	var mum: Critter = hens[1]
	mum._egg_t = 999.0
	await _until(func(): return mum.lay_state == "up", 900)
	await _snap("h1b_hop_in.png")
	await _until(func(): return mum.lay_state == "sit" and mum._lay_t > 2.0, 900)
	_free_cam(Vector3(-12.6, 2.0, 6.4), Vector3(-14, 0.35, 4.0), 42.0)
	await _snap("h1c_sitting.png")
	await _until(func(): return mum.lay_state == "sit" and mum._lay_t > Critter.SIT_LAY_AT + 0.35, 900)
	await _snap("h1d_bawk.png")
	await _until(func(): return mum.lay_state == "", 900)
	var nest := get_tree().get_first_node_in_group("nest") as NestSpot
	nest.add_egg(Game)
	nest.add_egg(Game)
	for h in hens:
		(h as Critter)._egg_t = -999.0
	await _game_wait(1.2)
	var close := _free_cam(Vector3(-13.3, 1.35, 5.25), Vector3(-14, 0.28, 4.0), 40.0)
	await _snap("h1e_eggs_in_straw.png")
	p.global_position = Vector3(-13.2, 0.2, 9.6)
	house.on_new_day(Game)
	await _until(func(): return nest.show != null and nest.show.t > 2.7, 900)
	await _snap("h1f_cracking.png")
	await _until(func(): return not get_tree().get_nodes_in_group("chick").is_empty(), 900)
	await _game_wait(0.3)
	await _snap("h1g_hatched.png")
	for i in 2:
		house.chick_born(Vector3(-13.0 - i * 0.4, 0, 5.2))
	for c in get_tree().get_nodes_in_group("chick"):
		(c as Chick).mum = mum
		(c as Chick).global_position = mum.global_position + Vector3(0.2, 0, 0.2)
	house._line_up()
	close.queue_free()
	await _game_wait(5.0)
	_free_cam(mum.global_position + Vector3(0.6, 2.4, 2.6), mum.global_position + Vector3(0, 0.1, 0), 42.0)
	await _game_wait(0.1)
	await _snap("h1h_chick_line.png")
	print("COOP flock ", house.flock_size(), " penned ", house.hens_in(house.pen_at(nest.global_position)).size())
	var had := nest.eggs
	nest.gather(Game)
	_free_cam(Vector3(-12.4, 2.4, 6.6), Vector3(-14, 0.4, 4.3), 45.0)
	await _game_wait(0.18)
	await _snap("h1i_gather.png")
	print("COOP gathered ", had, " pickups ", get_tree().get_nodes_in_group("pickup").size())
	get_viewport().get_camera_3d().queue_free()
	p.global_position = Vector3(20, 0.5, 20)
	await _view(p, 0.76, Vector3(-13, 0.2, 9.2), 0.0, -0.75, 5.5, "h1j_evening.png")


## Real input only (E and walking): pick a hen up, throw her over the fence, go in through the
## gate, gather an egg at the nest, then save and reload.
##   godot --headless --path . -- --shots=/tmp/x --only=h2
func _coop_real_input(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	var house := get_tree().get_first_node_in_group("henhouse") as HenHouse
	var others := get_tree().get_nodes_in_group("flock") + get_tree().get_nodes_in_group("flock_goat")
	var hen := get_tree().current_scene.find_child("Chicken_1", true, false) as Critter if get_tree().current_scene != null else null
	if hen == null:
		hen = main.get_node("Chicken_1") as Critter
	for o in others:
		if o != hen:
			(o as Critter).position = Vector3(24, 0, 22)
			(o as Critter).home = (o as Critter).position
	Game.add_item("fence_panel", 7)
	Game.add_item("pen_gate", 1)
	Game.add_item("nest_box", 1)
	bw.place("nest_box", Vector3(-14, 0, 4), 0, Game)
	for e in [[Vector3(-14, 0, 3), 0], [Vector3(-12, 0, 3), 0], [Vector3(-12, 0, 7), 0], [Vector3(-15, 0, 4), 1], [Vector3(-15, 0, 6), 1], [Vector3(-11, 0, 4), 1], [Vector3(-11, 0, 6), 1]]:
		bw.place("fence_panel", e[0], e[1], Game)
	bw.place("pen_gate", Vector3(-14, 0, 7), 0, Game)
	hen.befriend(Game)
	hen.petted_day = Game.day
	hen.global_position = Vector3(-12, 0.1, 10.0)
	hen.home = hen.position
	p.global_position = Vector3(-12, 0.3, 12.4)
	await _phys_wait(0.5)
	await _walk_route(p, [Vector2(-12, 9.0)], func(): return p.global_position.z < 11.0, 300)
	await _phys_wait(0.4)
	print("COOP prompt: ", p.target.get_prompt(Game) if p.target != null else "(none)")
	await _tap("interact")
	await _phys_wait(0.5)
	print("COOP held ", p.held_pet != null)
	await _snap("h2a_carry.png")
	await _walk_route(p, [Vector2(-12, 9.0)], func(): return p.global_position.z < 9.1, 300)
	p._yaw = 0.0
	await _phys_wait(0.3)
	await _tap("interact")
	await _phys_wait(0.35)
	await _snap("h2b_thrown.png")
	await _phys_wait(2.0)
	print("COOP penned after throw ", hen.penned, " at ", hen.global_position)
	if not hen.penned:
		get_tree().quit()
		return
	var gate: GateLeaf = null
	for piece in bw.pieces.values():
		for c in (piece as BuildPiece)._mesh.get_children():
			if c is GateLeaf:
				gate = c
	var opened := [0.0]
	await _walk_route(p, [Vector2(-14, 8.4), Vector2(-14, 6.0), Vector2(-14, 5.3)], func():
		opened[0] = maxf(opened[0], absf(gate.angle))
		return p.global_position.z < 5.6, 600)
	print("COOP walked through gate, swung ", snappedf(opened[0], 0.01), " now at ", p.global_position)
	var nest := get_tree().get_first_node_in_group("nest") as NestSpot
	hen._egg_t = 999.0
	await _until(func(): return nest.eggs > 0, 4000)
	await _until(func(): return hen.lay_state == "", 2000)
	hen._egg_t = -999.0
	print("COOP nest eggs ", nest.eggs)
	hen.global_position = Vector3(-12, hen.global_position.y, 4)
	hen._target = hen.position
	hen._wait = 30.0
	var had := Game.count("egg")
	await _walk_route(p, [Vector2(-14, 4.9)], func(): return p.global_position.z < 5.15, 300)
	await _phys_wait(0.4)
	print("COOP prompt: ", p.target.get_prompt(Game) if p.target != null else "(none)")
	await _tap("interact")
	await _phys_wait(0.4)
	await _snap("h2c_gathered.png")
	await _phys_wait(2.5)
	if Game.count("egg") == had:
		var left := get_tree().get_nodes_in_group("pickup").filter(func(n): return n.item_id == "egg")
		if not left.is_empty():
			var at: Vector3 = left[0].global_position
			await _walk_route(p, [Vector2(at.x, at.z)], func(): return Game.count("egg") > had, 400)
	print("COOP eggs in pockets ", had, " -> ", Game.count("egg"), " nest now ", nest.eggs)
	nest.add_egg()
	nest.add_egg()
	Game.save_game()
	Game.from_dict(JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH)))
	await _phys_wait(1.0)
	var again := get_tree().get_first_node_in_group("nest") as NestSpot
	print("COOP reload: nests ", get_tree().get_nodes_in_group("nest").size(), " eggs ", again.eggs, " penned ", hen.penned)
	Game.delete_save()


## Run 40: what meeting a townsperson looked like, and the roadside where the notice board went.
func _town_before(p: Player) -> void:
	var npc := main.get_node("Npc_0") as Npc
	npc.indoors = false
	npc.work_spot = Vector3(2.0, 0, 11.0)
	npc.global_position = npc.work_spot
	npc.rotation.y = 0.0
	npc.activity = 2
	main.set_process(true)
	await _view(p, 0.45, Vector3(2.0, 0.2, 12.4), 0.0, -0.25, 4.5, "n0_before.png")


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Run 40, played with real input actions: read the board, chat, hand in a favour, give gifts,
## then the morning parcel.
func _town_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var box := main.get_node("TalkBox") as TalkBox
	var board := get_tree().get_first_node_in_group("townboard") as TownBoard
	await _view(p, 0.45, board.global_position + Vector3(0.0, 0.2, 2.3), 0.0, -0.2, 3.6, "n1a_board.png")
	p._model.rotation.y = PI
	await _wait(10)
	print("target at board: ", p.target)
	await _tap("interact")
	await _secs(3.0)
	await _shot("n1b_board_read.png")
	box.close()
	var npc := main.get_node("Npc_0") as Npc
	var spot := Vector3(-3.0, 0, 11.2)
	npc.work_spot = spot
	npc.indoors = false
	npc.global_position = spot
	var want := Friendship.favour("Pip", Game.day)
	Game.add_item(want["item"], int(want["n"]))
	Game.add_item("meadow_bouquet", 1)
	Game.add_item("stone", 2)
	await _view(p, 0.43, spot + Vector3(0.6, 0.2, 1.5), 0.35, -0.22, 4.2, "n1c_favour_flag.png")
	p._model.rotation.y = atan2(-0.6, -1.5)
	await _wait(10)
	print("target at pip: ", p.target.get_prompt(Game) if p.target else "none")
	var money := Game.money
	await _tap("interact")
	await _secs(0.5)
	print("open=", box.is_open, " talking=", Game.talking, " favour paid ", Game.money - money)
	await _shot("n1d_typing.png")
	await _secs(2.8)
	await _shot("n1e_favour_page.png")
	var guard := 0
	while box._page + 1 < box._pages.size() and guard < 12:
		await _tap("interact")
		guard += 1
	await _secs(3.0)
	var y := p.global_position.y
	Engine.time_scale = 0.12   # software frames are slow; keep the hearts on screen for the camera
	await _tap("jump")   # give the bouquet
	await _wait(3)
	print("gift left=", Game.count("meadow_bouquet"), " hearts=", Friendship.hearts(Game.friends, "Pip"), " pts=", Game.friends["Pip"]["pts"], " farmer jumped=", p.global_position.y - y > 0.2)
	await _snap("n1f_gift_love.png")
	await _wait(4)
	await _snap("n1g_gift_love2.png")
	for n in get_tree().get_root().find_children("*", "MeshInstance3D", true, false):
		if n is HeartPop:
			print("heart at ", n.global_position, " scale ", n.scale.x, " pip ", npc.global_position)
	Engine.time_scale = 1.0
	while box.is_open and guard < 30:
		await _tap("interact")
		await _secs(0.1)
		guard += 1
	print("closed=", not box.is_open, " talking=", Game.talking)
	# A second heart, then the morning parcel on the doorstep.
	Friendship.rec(Game.friends, "Pip")["pts"] = 230
	Friendship.rec(Game.friends, "Bork")["pts"] = 310
	Game.advance_day()
	Game.time_of_day = 0.4
	var door := board.parcel_spot
	await _view(p, 0.4, door + Vector3(0.4, 0.2, 2.6), 0.0, -0.45, 4.2, "n1h_parcels.png")
	var parcels := get_tree().get_nodes_in_group("parcel")
	print("parcels=", parcels.size())
	p.global_position = (parcels[0] as Node3D).global_position + Vector3(0, 0.2, 1.0)
	p._model.rotation.y = PI
	await _wait(20)
	var wood := Game.count("turnip_seed")
	await _tap("interact")
	await _wait(3)
	await _snap("n1i_parcel_burst.png")
	await _secs(2.5)
	print("seeds gained=", Game.count("turnip_seed") - wood, " parcels left=", Game.parcels.size())
	Friendship.rec(Game.friends, "Bork")["chat_day"] = 0
	var bork := main.get_node("Npc_2") as Npc
	spot = Vector3(-3.0, 0, 9.5)
	bork.work_spot = spot
	bork.indoors = false
	bork.global_position = spot
	p.global_position = spot + Vector3(0.6, 0.2, 1.5)
	await _wait(10)
	Game.add_item("butterfly", 1)
	box.talk_to(bork)
	await _secs(2.5)
	await _shot("n1j_bork.png")
	print("bork talk open=", box.is_open)
	for i in 20:
		if box.gift_choice() == "butterfly":
			break
		box.cycle_gift()
	Engine.time_scale = 0.12
	box.give_gift()
	await _wait(5)
	await _snap("n1k_bork_hate.png")
	box.close()


## Run 41 baseline: hunting a rabbit with the slingshot.
func _hunt_before(p: Player) -> void:
	Game.add_item("slingshot", 1)
	Game.add_item("stone", 5)
	Game.set_tool(GameState.Tool.SLINGSHOT)
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var r := main.get_node("Rabbit_0") as Node3D
	r.set_process(false)
	await _view(p, 0.45, r.global_position + Vector3(0.6, 0.3, 5.5), 0.0, -0.25, 6.0, "a0_before.png")


func _deer_before(p: Player) -> void:
	Game.add_item("bonk_bow", 1)
	Game.add_item("plunger_arrow", 20)
	Game.set_tool(GameState.Tool.BOW)
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	await _view(p, 0.45, Vector3(-8, 0.1, -37), 0.0, -0.36, 7.5, "d0_before.png")


func _steps(herd: DeerHerd, who: Player, n: int, dt: float = 0.05) -> void:
	for i in n:
		for d in herd.deer:
			d.step(dt, who)
		await get_tree().process_frame


## Run 42: the deer glade, the wind you can see, bait piles and wallow mud.
func _deer_shots(p: Player) -> void:
	Game.day = 1
	Game.add_item("bonk_bow", 1)
	Game.add_item("plunger_arrow", 20)
	Game.set_tool(GameState.Tool.BOW)
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var herd := main.get_node("DeerHerd") as DeerHerd
	herd.refresh_day()
	herd.set_process(false)
	var g := Vector3(herd.glade.x, 0, herd.glade.y)
	var w := Wind.dir_for(1)
	var wind := Vector3(w.x, 0, w.y)
	print("glade ", herd.glade, " wind ", Wind.compass(w))
	# Stage them so the picture reads.
	herd.deer[0].reset(g + Vector3(-1.8, 0, -1.0), 1.1)
	herd.deer[1].reset(g + Vector3(1.8, 0, 0.3), -1.9)
	herd.deer[2].reset(g + Vector3(0.2, 0, -3.2), 0.4)
	for d in herd.deer:
		d._wait = 30.0
		d._head_t = 30.0
	herd.deer[2].head_down = false
	await _steps(herd, null, 20)
	# a: close look at the herd.
	await _view(p, 0.45, g + Vector3(0.4, 0.1, 4.2), 0.05, -0.3, 4.0, "d1a_herd.png")
	# b: stalking from downwind with the breeze and your scent plume on show.
	var back := g + wind * 13.0
	var yaw := atan2(wind.x, wind.z)
	await _view(p, 0.45, back + Vector3(0, 0.1, 0), yaw, -0.5, 8.5, "d1b_downwind.png")
	# c: from upwind: the plume reaches them, they catch a whiff.
	var up := g - wind * 9.0
	p.global_position = up + Vector3(0, 0.1, 0)
	await _wait(10)
	for i in 14:
		await _steps(herd, p, 1, 0.04)
	await _view(p, 0.45, up + Vector3(0, 0.1, 0), yaw + PI, -0.62, 9.5, "d1c_whiff.png")
	print("awareness ", herd.deer.map(func(d): return [d.state, snappedf(d.awareness, 0.01), d.why]))
	# d: they bolt.
	herd.spook(p.global_position)
	await _steps(herd, p, 14, 0.05)
	var mid := (herd.deer[0].position + herd.deer[1].position + herd.deer[2].position) / 3.0
	var side := Vector3(wind.z, 0, -wind.x)
	await _view(p, 0.45, mid + side * 6.0 + Vector3(0, 0.1, 0), atan2(side.x, side.z), -0.28, 5.0, "d1d_bound.png")
	# e: a clean bonk and the picnic it leaves.
	Game.deer_taken = []
	herd.refresh_day()
	herd.deer[1].hide_away()
	herd.deer[2].hide_away()
	herd.deer[0].reset(g, 1.2)
	p.global_position = g + Vector3(0.5, 0.1, 5.0)
	await _wait(10)
	herd.deer[0].take_hit(Game, "arrow", Vector3(0, 0, -1))
	for i in 10:
		herd.deer[0].step(0.04, p)
		await get_tree().process_frame
	await _view(p, 0.45, g + Vector3(1.2, 0.1, 4.0), 0.25, -0.45, 4.2, "d1e_flop.png")
	await _wait(60)
	await _shot("d1f_loot.png")
	# g: a bait pile brings them in.
	Game.deer_taken = []
	herd.refresh_day()
	var builder := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	var bx := roundf(g.x / 2.0) * 2.0
	var bz := roundf(g.z / 2.0) * 2.0
	Game.add_item("bait_pile", 2)
	builder.place("bait_pile", Vector3(bx, 0, bz), 0, Game)
	for d in herd.deer:
		d._head_t = 60.0
		d.head_down = true
	p.global_position = Vector3(60, 0.1, 60)
	await _steps(herd, null, 150, 0.05)
	await _view(p, 0.45, Vector3(bx + 2.6, 0.1, bz + 3.0), 0.7, -0.5, 4.6, "d1g_bait.png")
	for d in herd.deer:
		d.hide_away()
	# h: Sir Snortsalot cannot resist either.
	var boar := main.get_node("Boar") as Boar
	boar.refresh_day()
	boar.set_process(false)
	var lx := roundf((boar.lair.x + 6.0) / 2.0) * 2.0
	var lz := roundf((boar.lair.y + 4.0) / 2.0) * 2.0
	builder.place("bait_pile", Vector3(lx, 0, lz), 0, Game)
	for i in 160:
		boar.step(0.05, null)
		if i % 4 == 0:
			await get_tree().process_frame
	await _view(p, 0.45, Vector3(lx + 2.8, 0.1, lz + 2.8), 0.75, -0.5, 4.6, "d1h_boar_bait.png")
	# i: roll in his wallow.
	var lair := Vector3(boar.lair.x, 0.1, boar.lair.y)
	p.global_position = lair
	await _wait(10)
	p.coat_in_mud()
	await _view(p, 0.45, lair, PI + 0.4, -0.3, 3.6, "d1i_muddy.png")


## Run 41: the Bonk Bow and Sir Snortsalot. Real physics, scripted string and steps.
func _hunt_shots(p: Player) -> void:
	Game.day = 1
	Game.add_item("bonk_bow", 1)
	Game.add_item("plunger_arrow", 20)
	Game.add_item("carrot", 3)
	Game.set_tool(GameState.Tool.BOW)
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var boar := main.get_node("Boar") as Boar
	boar.refresh_day()
	boar.set_process(false)
	var lair := Vector3(boar.lair.x, 0, boar.lair.y)
	var home := -lair.normalized()           # from the wallow back towards the farm
	var yaw_to := atan2(home.x, home.z)      # camera yaw that looks at the wallow
	var trail_at := boar.tracks.points[int(boar.tracks.points.size() * 0.62)]
	var next_at := boar.tracks.points[int(boar.tracks.points.size() * 0.62) + 3]
	var tdir := (next_at - trail_at).normalized()
	await _view(p, 0.45, trail_at - tdir * 0.6, atan2(-tdir.x, -tdir.z), -0.62, 5.0, "a1_trail.png")
	# Close-up of the boar rooting in the wallow.
	boar.heading = atan2(home.x, home.z) + 1.0
	for i in 8:
		boar.step(0.05, null)
		await get_tree().process_frame
	await _view(p, 0.45, lair + home * 3.4 + Vector3(0, 0.1, 0), yaw_to + 0.25, -0.38, 3.2, "a2_wallow.png")
	# Drawing the bow at him.
	var spot := lair + home * 9.0
	p.global_position = spot + Vector3(0, 0.1, 0)
	p._yaw = yaw_to
	p._pitch = -0.3
	p._zoom = 6.0
	boar.heading = atan2(home.x, home.z) + 1.4
	await _wait(20)
	p.bow_scripted = true
	Engine.time_scale = 0.25
	p.start_draw()
	for i in 60:
		p._pitch = -0.31
		await get_tree().process_frame
	p._bow_held = 1.2
	await _wait(20)
	await _shot("a3_draw.png")
	p._yaw = yaw_to + 0.0
	p._model.rotation.y = 0.0
	# He notices and paws: the lane.
	p.cancel_draw()
	boar.heading = atan2(home.x, home.z)
	boar._set_state("paw")
	for i in 20:
		boar.step(0.045, p)
		await get_tree().process_frame
	p._pitch = -0.55
	p._zoom = 8.0
	await _wait(30)
	await _shot("a4_paw.png")
	# Jump aside: he thunders past into something.
	boar.step(0.5, p)
	var side := Vector3(home.z, 0, -home.x)
	p.global_position += side * 2.6
	for i in 6:
		boar.step(0.05, p)
		await get_tree().process_frame
	await _shot("a5_charge.png")
	boar._crash(boar)
	for i in 10:
		boar.step(0.05, p)
		await get_tree().process_frame
	await _view(p, 0.45, boar.global_position + side * 2.8 + home * 2.6 + Vector3(0, 0.1, 0), yaw_to + 0.75, -0.42, 4.0, "a6_stunned.png")
	# Real arrows into the stunned boar.
	var from := boar.global_position + home * 6.0
	p.global_position = from + Vector3(0, 0.1, 0)
	p._yaw = yaw_to
	p._pitch = -0.36
	boar.grit = 2
	boar.t = 0.0
	await _wait(10)
	Engine.time_scale = 1.0
	p.start_draw()
	await _wait(5)
	p._bow_held = 1.0
	var arrow := p.loose_arrow()
	for i in 40:
		await get_tree().physics_frame
		if boar.state == "defeated":
			break
	print("arrow hit -> boar state ", boar.state, " grit ", boar.grit, " arrow ", arrow != null)
	if boar.state != "defeated":
		boar.take_hit(Game, "arrow", Vector3(0, 0, -1))
	Engine.time_scale = 0.2
	for i in 14:
		boar.step(0.05, p)
		await get_tree().process_frame
	await _view(p, 0.45, boar.global_position + home * 3.6 + Vector3(0, 0.1, 0), yaw_to, -0.45, 4.5, "a7_defeat.png")
	Engine.time_scale = 1.0
	# Arrows stuck in the ground and a tree, then plucked.
	var tree := main.get_node("Trees/Tree_00") as Node3D
	p.global_position = tree.global_position + Vector3(0, 0.1, 7.0)
	p._yaw = 0.0
	p._pitch = -0.12
	await _wait(20)
	var have := Game.count("plunger_arrow")
	for k in 5:
		p._bow_cd = 0.0
		p.start_draw()
		await _wait(2)
		p._bow_held = [1.0, 1.0, 0.3, 0.45, 0.6][k]
		p._yaw = [0.0, 0.02, -0.12, 0.14, 0.22][k]
		p.loose_arrow()
		for i in 30:
			await get_tree().physics_frame
	var stuck := get_tree().get_nodes_in_group("arrow_stuck")
	print("fired 5, arrows ", have, " -> ", Game.count("plunger_arrow"), ", stuck ", stuck.size(), " at ", stuck.map(func(a): return a.global_position))
	await _view(p, 0.45, tree.global_position + Vector3(2.4, 0.1, 3.6), 0.55, -0.22, 4.0, "a8_stuck.png")
	var got := Game.count("plunger_arrow")
	for a in stuck:
		if is_instance_valid(a):
			p.global_position = Vector3(a.global_position.x, Critter.ground_y(a.global_position.x, a.global_position.z) + 0.1, a.global_position.z + 1.0)
			for i in 20:
				await get_tree().physics_frame
	print("plucked ", Game.count("plunger_arrow") - got, " back")
	# A charge that connects: the farmer somersaults.
	boar.grit = Boar.GRIT
	boar.scale = Vector3.ONE
	boar._set_state("root")
	boar.position = Vector3(44, 0, -3)
	boar.lair = Vector2(44, -3)
	boar.charge_dir = Vector3(0, 0, 1)
	boar.heading = 0.0
	p.global_position = Vector3(44, 0.1, 0.5)
	p._yaw = 1.35
	p._pitch = -0.2
	p._zoom = 7.0
	await _wait(30)
	boar.run = 12.0
	boar._tossed = false
	boar._set_state("charge")
	Engine.time_scale = 0.25
	for i in 200:
		boar.step(get_process_delta_time(), p)
		await get_tree().process_frame
		if boar.state == "gloat" and boar.t > 0.3:
			break
	print("toss -> ", boar.state, " player y ", p.global_position.y)
	var img := get_viewport().get_texture().get_image()
	print("airborne y ", p.global_position.y)
	img.save_png(out_dir.path_join("a9_toss.png"))
	Engine.time_scale = 1.0


## The Backfield Derby: board, course from above, grid, rocket start, racing, finish, ghost, night.
func _derby_shots(p: Player) -> void:
	if OS.get_cmdline_user_args().has("--debug"):
		Game.soap_gift = true
		Game.soap_design = SoapDesign.classic()
		var r := main.get_node("SoapRace") as SoapRace
		r.autopilot = true
		r.start(0)
		r.racer.contact_monitor = true
		r.racer.max_contacts_reported = 8
		for f in 600:
			await get_tree().physics_frame
			if f % 60 == 0:
				print(f, " me ", r.racer.global_position.snappedf(0.1), " v ", snappedf(r.racer.speed, 0.1), " thr ", r.racer.in_throttle, " st ", snappedf(r.racer.in_steer,0.01), " gw ", r.racer.grounded_wheels, " frz ", r.racer.freeze, " pm ", r.racer.power_mult, " parts ", r.racer.design.size(), " hit ", r.racer.get_colliding_bodies().map(func(b): return str(b.get_path()) + str(b.global_position.snappedf(0.1))))
		return
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	await _view(p, 0.45, Vector3(12.5, 0.2, 36.8), 0.0, -0.3, 7.0, "r1_board.png")
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.position = Vector3(1, 40, 77)
	cam.look_at(Vector3(1, 0, 45))
	cam.fov = 60.0
	cam.far = 300.0
	cam.current = true
	await _shot("r2_aerial.png")
	p.camera.current = true
	await _view(p, 0.45, DerbyPost.POS + Vector3(-1.0, 0.2, 2.5), -0.5, -0.3, 7.0, "r13_flag.png")
	var race := main.get_node("SoapRace") as SoapRace
	Game.soap_gift = true
	Game.soap_design = SoapDesign.classic()
	Game.soap_design.append(SoapDesign.part("spoiler", Vector3i(0, 1, -1)))
	p.global_position = SoapRace.BOARD_POS + Vector3(0, 0.3, -1.4)
	race.autopilot = true
	race.start(0)
	var marks := [[1.4, "r3_grid.png"], [3.45, "r4_go.png"], [5.5, "r5_racing.png"], [11.8, "r6_gate.png"], [20.0, "r7_bend.png"], [35.0, "r8_lap2.png"]]
	var from := Engine.get_physics_frames()
	var limit := 60 * 90
	while race.state != SoapRace.State.FINISHED and Engine.get_physics_frames() - from < limit:
		await get_tree().physics_frame
		var t := (Engine.get_physics_frames() - from) / 60.0
		if not marks.is_empty() and t >= float(marks[0][0]):
			var file: String = marks.pop_front()[1]
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))
			print("saved ", file, " gate ", race.gate, " v ", snappedf(race.racer.speed, 0.1))
	print("RESULT ", race.result.get("place"), " ", race.result.get("time"))
	await _shot("r9_finish.png")
	await get_tree().create_timer(9.0).timeout
	# Second run: night, with the ghost of the first one.
	p.exit_soapbox()
	await _wait(60)
	p.global_position = SoapRace.BOARD_POS + Vector3(0, 0.3, -1.4)
	Game.time_of_day = 0.86
	race.start(0)
	from = Engine.get_physics_frames()
	marks = [[6.0, "r10_night.png"], [9.5, "r11_night_ghost.png"]]
	while not marks.is_empty() and Engine.get_physics_frames() - from < limit:
		await get_tree().physics_frame
		if (Engine.get_physics_frames() - from) / 60.0 >= float(marks[0][0]):
			var file: String = marks.pop_front()[1]
			race._held = -1.0
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))
			print("saved ", file)
	race.abort()
	p.exit_soapbox()
	Game.soap_design = SoapDesign.classic()
	Game.soap_design.append(SoapDesign.part("spoiler", Vector3i(0, 1, -1)))
	var garage := main.get_node("SoapGarage") as SoapGarage
	p.global_position = Vector3(SoapGarage.SPOT.x - 2.0, 0.3, SoapGarage.SPOT.y)
	Game.time_of_day = 0.45
	var ed := garage.open_editor()
	if ed != null:
		ed.select("spoiler")
	await _wait(60)
	await _shot("r12_editor.png")


## The first day from day 3 with the wanted weather (after a wet day, if asked).
func _weather_day(w: String, after_wet: bool = false) -> int:
	for d in range(3, 200):
		if Weather.for_day(d) == w and (not after_wet or Weather.is_wet(Weather.for_day(d - 1))):
			return d
	return 3


## Rain, puddles and the morning after.
func _puddle_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.day = _weather_day(Weather.RAIN)
	Game.ground_wet = 0.9
	main._rain_level = 0.55
	await _view(p, 0.45, Vector3(5.0, 0.2, 10.5), 0.35, -0.36, 8.0, "p1_rain_farm.png")
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.position = Vector3(0, 46, 30)
	cam.look_at(Vector3(0, 0, 2))
	cam.fov = 60.0
	cam.far = 300.0
	cam.current = true
	await _shot("p2_rain_aerial.png")
	p.camera.current = true
	Game.day = _weather_day(Weather.CLEAR, true)
	main._rain_level = 0.0
	Game.ground_wet = 0.85
	await _view(p, 0.31, Vector3(5.0, 0.2, 10.5), 1.35, -0.08, 8.0, "p3_morning_after.png")
	if OS.get_cmdline_user_args().has("--puddle-play"):
		await _puddle_play(p, cam)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _pgrab(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))
	print("saved ", file)


## Real input events: scan the puddle spots, belly-slide, cannonball, rain barrel, car, night.
func _puddle_play(p: Player, cam: Camera3D) -> void:
	Game.toast.connect(func(t: String): print("  toast: ", t))
	# Is anything solid standing in a puddle?
	var space := p.get_world_3d().direct_space_state
	for i in Wet.SPOTS.size():
		var s := Wet.SPOTS[i]
		var found := {}
		for k in 25:
			var r := 0.0 if k == 0 else s.z * (0.4 if k <= 8 else 0.75)
			var at := Vector3(s.x + cos(k * TAU / 8.0) * r, 6.0, s.y + sin(k * TAU / 8.0 + (0.3 if k > 16 else 0.0)) * r)
			var q := PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 8, 0))
			q.exclude = [p.get_rid()]
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and not (hit["collider"] is Terrain or hit["collider"] is RoadBody):
				found[str((hit["collider"] as Node).get_path())] = true
		if not found.is_empty():
			print("spot ", i, " ", s, " blocked by ", found.keys())
	Game.day = _weather_day(Weather.CLEAR, true)
	Game.time_of_day = 0.42
	Game.ground_wet = 1.0
	main._rain_level = 0.0
	p.camera.current = true
	# Sprint west into the big puddle and dive.
	p.global_position = Vector3(33.0, 0.15, 5.4)
	p.velocity = Vector3.ZERO
	p._yaw = PI / 2.0
	p._pitch = -0.34
	p._zoom = 6.5
	await _frames(30)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _frames(70)
	print("running at ", snappedf(Vector2(p.velocity.x, p.velocity.z).length(), 0.1), " x ", snappedf(p.global_position.x, 0.1))
	Input.action_press("crouch")
	await _frames(2)
	Input.action_release("crouch")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var from := p.global_position
	print("belly ", p.belly)
	for f in 240:
		await get_tree().physics_frame
		if f == 22:
			await _pgrab("p4_belly.png")
		if f % 20 == 0:
			print("  t", f, " x ", snappedf(p.global_position.x, 0.1), " v ", snappedf(Vector2(p.velocity.x, p.velocity.z).length(), 0.1), " belly ", p.belly, " depth ", snappedf(Game.water_depth(p.global_position), 0.1))
		if not p.belly:
			break
	print("slid ", snappedf(p.global_position.distance_to(from), 0.1), " m, best ", snappedf(Game.best_slide, 0.1), " muddy ", p.muddy_time > 0.0)
	await _frames(30)
	print("upright: model pos ", p._model.position, " rot x ", snappedf(p._model.rotation.x, 0.01))
	# Cannonball: jump on the spot in the deep middle.
	var big := Wet.SPOTS[14]
	p.global_position = Vector3(big.x, 0.15, big.y)
	p.velocity = Vector3.ZERO
	p._yaw = 0.5
	p._zoom = 5.5
	await _frames(40)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	var air := false
	for f in 120:
		await get_tree().physics_frame
		if not p.is_on_floor():
			air = true
		elif air:
			break
	await _frames(9)
	await _pgrab("p5_cannonball.png")
	# Crouch on dry ground does not slide.
	Game.ground_wet = 0.0
	p.global_position = Vector3(20.0, 0.15, 3.0)
	p._yaw = -PI / 2.0
	await _frames(30)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _frames(60)
	Input.action_press("crouch")
	await _frames(3)
	print("dry crouch -> belly ", p.belly, " crouching ", p.crouching)
	Input.action_release("crouch")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	# Rain barrel by the farm: build it, pull the bung with E, slide on a sunny day.
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	if bw == null:
		for n in main.get_children():
			if n is BuildWorld:
				bw = n
	var plots := get_tree().get_nodes_in_group("farmplot")
	for n in plots:
		(n as FarmPlot).from_dict({"state": FarmPlot.State.PLANTED, "crop": "carrot", "growth": 1})
	Game.add_item("rain_barrel", 1)
	print("placed ", bw.place("rain_barrel", Vector3(6, 0, -2), 3, Game))
	var barrel := get_tree().get_first_node_in_group("rainbarrel") as RainBarrelSpot
	barrel.fill_up()
	p.global_position = Vector3(6.9, 0.15, -0.4)
	p._yaw = 0.75
	p._pitch = -0.42
	p._zoom = 6.0
	p._model.rotation.y = atan2(6.0 - 6.9, -2.0 + 0.4)
	await _frames(60)
	print("target ", p.target, " prompt ", p.target.get_prompt(Game) if p.target != null else "")
	await _pgrab("p6_barrel_full.png")
	Input.action_press("interact")
	await _frames(2)
	Input.action_release("interact")
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	if barrel.charge >= RainBarrelSpot.CAPACITY:
		Input.parse_input_event(ev)
	await _frames(40)
	await _pgrab("p7_poured.png")
	print("loads left ", RainBarrelSpot.loads(barrel.charge), " pours ", Game.pours.size(), " watered ", plots.filter(func(n): return n.watered).size())
	# The car through the road puddles.
	Game.ground_wet = 1.0
	var car := _spawn_shot_car(Vector3(-6.0, 0.3, 17.0), PI / 2)
	cam.current = true
	cam.position = Vector3(10.5, 3.2, 10.8)
	cam.look_at(Vector3(5.5, 0.2, 17.2))
	car.global_position = Vector3(-6.0, 0.3, 17.0)
	car.heading = PI / 2.0
	car.rotation.y = car.heading
	car.speed = 12.0
	var shot := false
	var min_grip := 99.0
	for f in 150:
		await get_tree().physics_frame
		car.drive(1.0 / 60.0, 0.5, 0.0, false)
		min_grip = minf(min_grip, car.grip)
		if f % 15 == 0:
			print("  car ", car.global_position.snappedf(0.1), " v ", snappedf(car.speed, 0.1), " wd ", snappedf(Game.water_depth(car.global_position), 0.01))
		if not shot and car.global_position.x > 7.3:
			shot = true
			await _pgrab("p8_car_spray.png")
	print("car ended x ", snappedf(car.global_position.x, 0.1), " min grip ", snappedf(min_grip, 0.01), " of ", CarPhysics.GRIP)
	p.camera.current = true
	# Puddles at dusk and a stormy night.
	Game.day = _weather_day(Weather.RAIN)
	main._rain_level = 0.55
	await _view(p, 0.755, Vector3(3.0, 0.2, 11.0), 0.55, -0.3, 6.5, "p9_dusk_rain.png")
	await _view(p, 0.97, Vector3(3.0, 0.2, 11.0), 0.55, -0.34, 6.5, "p10_night_rain.png")
	cam.current = true
	cam.position = Vector3(0, 46, 30)
	cam.look_at(Vector3(0, 0, 2))
	Game.day = _weather_day(Weather.CLEAR, true)
	main._rain_level = 0.0
	Game.time_of_day = 0.45
	await _shot("p11_aerial_after.png")
	p.camera.current = true


func _find_spots(p: Player) -> void:
	await _frames(40)
	var space := p.get_world_3d().direct_space_state
	var blockers := func(cx: float, cz: float, rad: float) -> Array:
		var found := {}
		for k in 41:
			var r := 0.0 if k == 0 else rad * (0.35 + 0.35 * ((k - 1) / 16))
			var at := Vector3(cx + cos(k * TAU / 16.0) * r, 6.0, cz + sin(k * TAU / 16.0) * r)
			var q := PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 8, 0))
			q.exclude = [p.get_rid()]
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and not (hit["collider"] is Terrain or hit["collider"] is RoadBody or str((hit["collider"] as Node).name).begins_with("Traffic")):
				found[str((hit["collider"] as Node).get_path())] = true
		return found.keys()
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--at="):
			continue
		var v := a.trim_prefix("--at=").split(",")
		var x := float(v[0])
		var z := float(v[1])
		var rad := float(v[2])
		print("at ", x, ",", z, " blockers ", blockers.call(x, z, rad))
		for ring in 14:
			var done := false
			for k in maxi(1, ring * 8):
				var cx := x + cos(k * TAU / maxi(1, ring * 8)) * ring * 0.7
				var cz := z + sin(k * TAU / maxi(1, ring * 8)) * ring * 0.7
				if (blockers.call(cx, cz, rad + 0.3) as Array).is_empty():
					print("want ", x, ",", z, " r ", rad, " -> clear at ", snappedf(cx, 0.1), ",", snappedf(cz, 0.1))
					done = true
					break
			if done:
				break


## Before the windmill: the whole valley from above, and the view west over the farm.
func _map_before(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.visible = false
	Game.time_of_day = 0.45
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 150.0
	cam.position = Vector3(0, 150, 0)
	cam.rotation = Vector3(-PI / 2.0, 0, 0)
	cam.far = 400.0
	cam.current = true
	main.env.fog_enabled = false
	await _wait(30)
	await _shot("m0_top.png")
	main.env.fog_enabled = true
	p.camera.current = true
	await _view(p, 0.45, Vector3(0, 0.2, 12), 0.9, -0.2, 12.0, "m0_west.png")


func _press(action: String, on: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = on
	Input.parse_input_event(ev)


## Old Whirligig, the sail ride, the zipline and Gran's map, played with real input events.
func _windmill_shots(p: Player) -> void:
	# (use --only=w1,w2,w3,w4,w5,w6,w7,w8,w9 to save every still)
	Game.toast.connect(func(t: String): print("  toast: ", t))
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var mill := main.get_node("Windmill") as Windmill
	var map := main.get_node("WorldMap") as WorldMap
	Game.time_of_day = 0.42
	map.toasts_on = false
	var air := Camera3D.new()
	main.add_child(air)
	air.position = Windmill.to_world(Vector3(-15.0, 13.0, 25.0))
	air.look_at(Windmill.SPOT + Vector3(0, 7.5, 0))
	air.fov = 52.0
	air.far = 300.0
	air.current = true
	await _shot("w15_portrait.png")
	air.global_position = Vector3(24, 34, 12)
	air.look_at(Vector3(42, 0, -20))
	await _shot("w16_aerial.png")
	air.queue_free()
	p.camera.current = true
	await _view(p, 0.42, Vector3(6, 0.2, 10), -PI / 2.0 + 0.45, -0.07, 8.0, "w1_from_farm.png")
	await _view(p, 0.42, Windmill.to_world(Vector3(-2.0, 0.2, 7.0)), Windmill.yaw() - 0.3, 0.12, 9.0, "w2_mill.png")
	# Walk in under the sails and press [E] like a player.
	p.global_position = Windmill.to_world(Vector3(0, 0.1, Windmill.RIDER_Z + 0.3))
	p._model.rotation.y = Windmill.yaw() + PI
	p._yaw = Windmill.yaw() - 0.75
	p._pitch = -0.12
	p._zoom = 13.0
	mill.angle = -PI / 2.0 - 0.8
	await _frames(20)
	await _shot("w3_ready.png")
	_press("interact", true)
	await _frames(2)
	_press("interact", false)
	var f := 0
	while p.sail_mill == null and f < 400:
		await _frames(1)
		f += 1
	print("GRABBED ", p.sail_mill != null, " after ", f)
	f = 0
	while mill.rider_angle() < 0.0 and f < 400:
		await _frames(1)
		f += 1
	await _pgrab("w4_riding.png")
	f = 0
	while p.sail_mill != null and f < 600:
		await _frames(1)
		f += 1
	await _frames(40)
	print("NEST at ", p.global_position.snappedf(0.1), " floor ", p.is_on_floor())
	p._yaw = PI / 2.0 + 0.1
	p._pitch = -0.28
	p._zoom = 7.0
	await _frames(40)
	await _pgrab("w5_nest.png")
	# The spyglass.
	p.global_position = Windmill.to_world(Vector3(-0.8, Windmill.DECK_Y + 0.1, -0.2))
	var glass := Windmill.to_world(Vector3(-1.5, Windmill.DECK_Y, -0.6))
	p._model.rotation.y = atan2(glass.x - p.global_position.x, glass.z - p.global_position.z)
	await _frames(20)
	print("TARGET ", p.target, " ", p.target.get_prompt(Game) if p.target != null else "")
	map.set_open(true)
	await _wait(20)
	await _shot("w6_map_before.png")
	map.set_open(false)
	_press("interact", true)
	await _frames(2)
	_press("interact", false)
	await get_tree().create_timer(0.5).timeout
	await _shot("w7_map_unrolling.png")
	await get_tree().create_timer(2.0).timeout
	# Click two pins with real mouse events.
	for at in [Vector2(-27, 1), Vector2(1, -57)]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = MapRules.to_view(at, map.map_rect())
		click.global_position = click.position
		get_viewport().push_input(click, true)
		await _wait(2)
	print("PINS ", Game.map_pins)
	await _shot("w8_map_pins.png")
	_press("world_map", true)
	await _wait(3)
	_press("world_map", false)
	await _wait(3)
	print("MAP OPEN ", map.open)
	# Take the rope home.
	var top := mill.zip_top()
	var to := Windmill.zip_bottom() - top
	p.global_position = Vector3(top.x, Windmill.DECK_Y + 0.05, top.z) - Vector3(to.x, 0, to.z).normalized() * 0.7
	p._model.rotation.y = atan2(to.x, to.z)
	p._yaw = atan2(-to.x, -to.z) + 0.25
	p._pitch = -0.32
	await _frames(30)
	print("TARGET ", p.target, " ", p.target.get_prompt(Game) if p.target != null else "")
	await _pgrab("w9_rope_top.png")
	_press("interact", true)
	await _frames(2)
	_press("interact", false)
	await _frames(100)
	p._yaw = atan2(-to.x, -to.z) + 0.75
	p._pitch = -0.2
	await _frames(35)
	print("ZIP ", p.zipping(), " v ", p.velocity.length())
	await _pgrab("w10_zipping.png")
	f = 0
	while p.zipping() and f < 600:
		await _frames(1)
		f += 1
	await _frames(60)
	print("ARRIVED ", p.global_position.snappedf(0.1), " best ", Game.best_zip)
	await _view(p, 0.45, Vector3(-4, 0.2, 9), 1.15, -0.05, 8.0, "w11_beacons.png")
	# Your own zipline between two posts.
	var bw := main.get_node("BuildWorld") as BuildWorld
	Game.add_item("zip_tall", 1)
	Game.add_item("zip_short", 1)
	print("BUILD ", bw.place("zip_tall", Vector3(-4, 0, -4), 0, Game), bw.place("zip_short", Vector3(10, 0, -6), 0, Game))
	await _frames(40)
	await _view(p, 0.45, Vector3(1, 0.2, 5), 0.1, -0.12, 11.0, "w12_posts.png")
	p.global_position = Vector3(-4.6, 0.2, -4.0)
	p._model.rotation.y = PI / 2.0
	await _frames(20)
	print("TARGET ", p.target, " ", p.target.get_prompt(Game) if p.target != null else "")
	_press("interact", true)
	await _frames(2)
	_press("interact", false)
	_press("move_forward", true)
	await _frames(55)
	await _pgrab("w13_own_zip.png")
	await _frames(240)
	_press("move_forward", false)
	await _frames(60)
	print("OWN ZIP done ", not p.zipping(), " at ", p.global_position.snappedf(0.1))
	Game.time_of_day = 0.87
	for c in main.get_children():
		if c is Hud:
			c.visible = false
	await _view(p, 0.87, Windmill.to_world(Vector3(-2.5, 0.2, 7.5)), Windmill.yaw() - 0.35, 0.12, 9.0, "w14_night.png")
	var dusk := Camera3D.new()
	main.add_child(dusk)
	dusk.position = Windmill.to_world(Vector3(-13.0, 7.0, 21.0))
	dusk.look_at(Windmill.SPOT + Vector3(0, 8.0, 0))
	dusk.current = true
	await _shot("w17_night_portrait.png")


## The goat before it had anything to pull.
func _cart_before(p: Player) -> void:
	_cart_setup(p)
	var g := _cart_goat()
	g.position = Vector3(-6.0, 0.0, 13.0)
	p.global_position = g.position + Vector3(0, 0.1, 0)
	await _wait(10)
	print("MOUNT ", p.mount_critter(g))
	p._model.rotation.y = PI * 0.5
	await _wait(30)
	_free_cam(Vector3(-5.0, 2.6, 18.2), Vector3(-6.8, 0.8, 13.0), 48.0)
	await _wait(20)
	await _snap("gc0_before.png")


func _cart_goat() -> Critter:
	return get_tree().get_first_node_in_group("flock_goat") as Critter


func _cart_setup(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	var g := _cart_goat()
	g.tamed = true
	g.hearts = 3
	Game.goat_friend = true
	Game.add_item("saddle", 1)


## The whole Goat Cart in real physics: parked, hitched and ridden past loose goods, loaded
## with both upgrades, thrown round a corner, and tipped out at the sell bin.
func _cart_shots(p: Player) -> void:
	_cart_setup(p)
	for n in main.get_children():
		if n is TrafficCar:
			n.queue_free()   # the open road for the test drive (traffic would queue and shove)
	var cart: GoatCart = main.get_node("GoatCart")
	var g := _cart_goat()
	Game.add_item("goat_cart", 1)
	p.global_position = Vector3(-10.0, 0.1, 4.0)
	var cam := _free_cam(GoatCart.HOME + Vector3(3.4, 2.3, 3.6), GoatCart.HOME + Vector3(0, 0.6, 0.3), 46.0)
	await _phys_wait(1.0)
	await _snap("gc1_parked.png")
	var start := Vector3(-24.0, 0.1, 13.0)
	g.position = start
	g.rotation.y = PI * 0.5
	cart.axle = Vector2(start.x - 2.4, start.z)
	cart.heading = PI * 0.5
	p.global_position = start
	await _wait(4)
	print("MOUNT ", p.mount_critter(g))
	p._model.rotation.y = PI * 0.5
	p._yaw = -PI * 0.5
	print("HITCH ", cart.saddle_action(Game, p.mount))
	await _phys_wait(0.8)
	cam.global_position = start + Vector3(1.5, 2.4, 5.6)
	cam.look_at(start + Vector3(-1.0, 0.8, 0.0))
	await _wait(8)
	await _snap("gc2_hitched.png")
	var kinds := ["wood", "wood", "stone", "copper_ore", "hay", "wood", "stone", "carrot", "turnip", "plank", "wood", "gem"]
	for k in 24:
		var l := WoodLog.new()
		l.item_id = kinds[k % kinds.size()]
		if l.item_id != "wood" and l.item_id != "plank":
			l.chunk_color = WoodLog.drop_color(l.item_id)
		l.game = Game
		main.add_child(l)
		l.global_position = start + Vector3(3.0 + k * 0.55, 0.5, 0.9 * ((k % 3) - 1))
	await _phys_wait(1.0)
	var pockets := Game.count("wood")
	cam.global_position = start + Vector3(9.0, 2.6, 6.0)
	cam.look_at(start + Vector3(7.0, 0.6, 0.0))
	Input.action_press("move_forward")
	for i in 5:
		await _phys_wait(0.25)
		print("RIDE goat=", g.position, " cart=", cart.position, " aboard=", cart.cargo.size(), " v=", p.velocity)
	await _snap("gc3_scooping.png")
	for i in 5:
		await _phys_wait(0.24)
		print("RIDE goat=", g.position, " cart=", cart.position, " aboard=", cart.cargo.size(), " v=", p.velocity)
	Input.action_release("move_forward")
	await _phys_wait(1.5)
	print("CARGO ", cart.cargo.size(), " ", cart.cargo, " kg=", cart.load_kg(), " pocket_wood_gained=", Game.count("wood") - pockets, " goat=", g.position, " cart=", cart.position)
	var f := cart.forward()
	var side := Vector3(f.z, 0, -f.x)
	cam.global_position = cart.global_position + side * 3.8 - f * 1.6 + Vector3(0, 2.3, 0)
	cam.look_at(cart.global_position + f * 0.9 + Vector3(0, 0.8, 0))
	await _wait(8)
	await _snap("gc4_loaded.png")
	Game.add_item("cart_rails", 1)
	Game.add_item("cart_net", 1)
	for k in 34:
		cart.load_item(["wood", "hay", "plank", "stone"][k % 4])
	cart.mud = 0.85
	await _phys_wait(1.0)
	cam.global_position = cart.global_position + side * 3.2 - f * 0.6 + Vector3(0, 1.7, 0)
	cam.look_at(cart.global_position + Vector3(0, 0.9, 0))
	await _wait(8)
	await _snap("gc5_upgraded_muddy.png")
	cam.current = false
	p.camera.current = true
	p._yaw = -PI * 0.5 + 0.5
	p._pitch = -0.42
	p._zoom = 9.0
	await _wait(40)
	await _snap("gc6_player_view.png")
	# No net, a full load, flat out and a hard turn.
	Game.remove_item("cart_net", 1)
	cart.mud = 0.2
	cart.unhitch()
	p.global_position = Vector3(-24.0, 0.2, 13.0)
	g.position = p.global_position
	p._model.rotation.y = PI * 0.5
	g.rotation.y = PI * 0.5
	cart.axle = Vector2(-26.3, 13.0)
	cart.heading = PI * 0.5
	cart.cargo.clear()
	cart._rebuild_cargo()
	for k in 40:
		cart.load_item(["wood", "stone"][k % 2])
	p.velocity = Vector3.ZERO
	p._yaw = -PI * 0.5
	await _wait(4)
	print("REHITCH ", cart.hitch(g), " load=", cart.load_frac())
	await _phys_wait(0.8)
	var had := cart.cargo.size()
	cam.current = true
	Input.action_press("sprint")
	Input.action_press("move_forward")
	await _phys_wait(1.1)
	Input.action_release("move_forward")
	Input.action_press("move_left")
	var peak := 0.0
	var shot := false
	for i in 70:
		await get_tree().physics_frame
		peak = maxf(peak, absf(cart.tilt))
		if not shot and cart.cargo.size() < had and absf(cart.tilt) > 0.2:
			shot = true
			cam.global_position = cart.global_position - cart.forward() * 4.4 + Vector3(0, 2.0, 0)
			cam.look_at(cart.global_position + Vector3(0, 0.8, 0))
			await _wait(5)
			await _snap("gc7_corner.png")
	Input.action_release("move_left")
	Input.action_release("sprint")
	print("CORNER peak tilt=", peak, " spilled=", had - cart.cargo.size(), " shot=", shot)
	await _phys_wait(1.0)
	# A jump with no net: the bed lands hard.
	var before_jump := cart.cargo.size()
	Input.action_press("move_forward")
	await _phys_wait(0.4)
	Input.action_press("jump")
	var top := 0.0
	var gtop := 0.0
	for i in 100:
		await get_tree().physics_frame
		top = maxf(top, cart.position.y)
		gtop = maxf(gtop, g.position.y)
	Input.action_release("jump")
	Input.action_release("move_forward")
	print("JUMP goat top=", gtop, " cart top y=", top, " spilled=", before_jump - cart.cargo.size())
	# Sell it all at the bin.
	var bin: Node3D = main.get_node("SellBin")
	p.global_position = bin.global_position + Vector3(0.6, 0.1, 3.4)
	g.position = p.global_position
	p.velocity = Vector3.ZERO
	p._model.rotation.y = PI * 0.5
	g.rotation.y = PI * 0.5
	await _phys_wait(1.0)
	var money := Game.money
	cam.global_position = bin.global_position + Vector3(4.2, 3.2, 6.2)
	cam.look_at(bin.global_position + Vector3(-0.6, 0.8, 2.4))
	print("NEAR BIN ", cart.near_bin(), " pieces=", cart.cargo.size())
	cart.saddle_action(Game, p.mount)
	await _phys_wait(0.28)
	await _snap("gc8_sell.png")
	print("SOLD for ", Game.money - money, " left=", cart.cargo.size())
	# On foot, she follows you with the cart in tow.
	p.dismount()
	p.global_position += Vector3(7.0, 0.2, 2.0)
	await _phys_wait(2.5)
	cam.global_position = cart.global_position + Vector3(2.0, 2.6, 5.0)
	cam.look_at((cart.global_position + p.global_position) * 0.5 + Vector3(0, 0.6, 0))
	await _wait(8)
	await _snap("gc9_follow.png")
	print("FOLLOW goat-axle=", Vector2(g.position.x, g.position.z).distance_to(cart.axle), " goat-player=", g.position.distance_to(p.global_position))


## A full load at a gallop into a hard turn, with a camera that rides along beside the cart.
func _cart_corner(p: Player) -> void:
	_cart_setup(p)
	for n in main.get_children():
		if n is TrafficCar:
			n.queue_free()
	var cart: GoatCart = main.get_node("GoatCart")
	var g := _cart_goat()
	Game.add_item("goat_cart", 1)
	var start := Vector3(-26.0, 0.1, 13.0)
	g.position = start
	g.rotation.y = PI * 0.5
	cart.axle = Vector2(start.x - 2.4, start.z)
	cart.heading = PI * 0.5
	p.global_position = start
	await _wait(4)
	p.mount_critter(g)
	p._model.rotation.y = PI * 0.5
	p._yaw = -PI * 0.5
	cart.hitch(g)
	for k in 44:
		cart.load_item(["wood", "stone", "hay"][k % 3])
	cart.mud = 0.35
	var cam := _free_cam(start, start, 55.0)
	await _phys_wait(0.6)
	Input.action_press("sprint")
	Input.action_press("move_forward")
	var had := cart.cargo.size()
	var t := 0.0
	var turned := false
	var shot := false
	while t < 7.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var f := cart.forward()
		var side := Vector3(f.z, 0, -f.x)
		cam.global_position = cart.global_position - f * 3.2 + side * 3.6 + Vector3(0, 1.7, 0)
		cam.look_at(cart.global_position + Vector3(0, 0.8, 0))
		if int(t * 4.0) != int((t - 1.0 / 60.0) * 4.0):
			print("CORNER t=%.2f goat=%s speed=%.1f tilt=%.2f aboard=%d" % [t, g.position, cart.speed, cart.tilt, cart.cargo.size()])
		if t > 1.4 and not turned:
			turned = true
			Input.action_press("move_left")
		if turned and not shot and absf(cart.tilt) > 0.2:
			shot = true
			await _wait(2)
			await _snap("gc2_corner.png")
			print("CORNER tilt=", cart.tilt, " aboard=", cart.cargo.size(), "/", had)
			break
	Input.action_release("move_left")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	print("CORNER done shot=", shot, " peak-ish tilt=", cart.tilt)


## Gran's Millstone: wreck, mended, grinding with a full hopper, sacks on the ground.
func _flour_shots(p: Player) -> void:
	# (use --only=f1,f2,f3,f4)
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var mill := main.get_node("FlourMill") as FlourMill
	p.visible = false
	var look := func(pos: Vector3, yaw: float, file: String):
		await _view(p, 0.4, mill.to_global(pos), yaw, -0.18, 7.0, file)
	await _wait(30)
	await look.call(Vector3(2.0, 0.3, 6.5), mill.rotation.y + 0.3, "f1_wreck.png")
	for id in FlourMill.REPAIR:
		Game.add_item(id, int(FlourMill.REPAIR[id]))
	mill.repair(Game)
	for k in 4:
		mill.load_item("turnip" if k % 2 == 0 else "carrot")
	await look.call(Vector3(2.0, 0.3, 6.5), mill.rotation.y + 0.3, "f2_mended.png")
	for k in 40:
		mill.advance(0.5)
		await _wait(2)
	await look.call(Vector3(-1.8, 0.3, 5.0), mill.rotation.y + 0.2, "f3_grinding.png")
	await _wait(120)
	await look.call(Vector3(5.0, 0.3, 8.5), mill.rotation.y + 0.6, "f4_far.png")


## Gran's Pickle Keg: leaky, mended, brewing, fizzing and uncorked bottles.
func _keg_shots(p: Player) -> void:
	# (use --only=k1,k2,k3,k4)
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var keg := main.get_node("PickleKeg") as PickleKeg
	p.visible = false
	var look := func(pos: Vector3, yaw: float, file: String):
		await _view(p, 0.4, keg.to_global(pos), yaw, -0.15, 5.0, file)
	await _wait(30)
	await look.call(Vector3(0.8, 0.3, 3.6), 0.2, "k1_leaky.png")
	for id in PickleKeg.REPAIR:
		Game.add_item(id, int(PickleKeg.REPAIR[id]))
	keg.repair(Game)
	keg.load_item("tomato")
	keg.load_item("carrot")
	keg.load_item("tomato")
	await look.call(Vector3(0.8, 0.3, 3.6), 0.2, "k2_brewing.png")
	keg.fizz = 0.7
	for k in 6:
		keg._shake_cd = 0.0
		keg.fizz = 0.5
		keg.shake()
		await _wait(5)
	await look.call(Vector3(0.0, 0.3, 3.2), 0.0, "k3_sloshing.png")
	keg.advance(200.0)
	await look.call(Vector3(0.8, 0.3, 3.6), 0.2, "k4_ready.png")
	keg.uncork()
	await _wait(55)
	await look.call(Vector3(1.5, 0.3, 4.5), 0.3, "k5_bottles.png")


## Gran's Cheese Press: seized, loaded, mid-press, squirting (use --only=c1,c2,c3,c4).
func _cheese_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var cp := main.get_node("CheesePress") as CheesePress
	p.visible = false
	var cam := Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var look := func(file: String):
		if not _wanted(file):
			return
		Game.time_of_day = 0.4
		cam.make_current()
		cam.global_position = cp.to_global(Vector3(1.0, 1.8, 3.0))
		cam.look_at(cp.to_global(Vector3(0.0, 0.9, 0.0)), Vector3.UP)
		await _wait(40)
		await _shot(file)
	await _wait(30)
	await look.call("c1_seized.png")
	for id in CheesePress.REPAIR:
		Game.add_item(id, int(CheesePress.REPAIR[id]))
	cp.repair(Game)
	cp.pour()
	cp.pour()
	await look.call("c2_loaded.png")
	cp.start()
	for i in 4:
		cp.crank()
		cp.advance(0.2)
	await look.call("c3_pressing.png")
	for i in 3:
		cp.pressure = 0.9
		cp.crank()
	await look.call("c4_squirt.png")


## Gran's Hay Silo: leaning, mended and stocked, animals munching (use --only=h1,h2,h3).
func _silo_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var hs := main.get_node("HaySilo") as HaySilo
	p.visible = false
	var cam := Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var look := func(file: String):
		if not _wanted(file):
			return
		Game.time_of_day = 0.4
		cam.make_current()
		cam.global_position = hs.to_global(Vector3(3.2, 2.4, 6.5))
		cam.look_at(hs.to_global(Vector3(1.6, 1.4, 0.0)), Vector3.UP)
		await _wait(40)
		await _shot(file)
	await _wait(30)
	await look.call("h1_leaning.png")
	for id in HaySilo.REPAIR:
		Game.add_item(id, int(HaySilo.REPAIR[id]))
	hs.repair(Game)
	hs.store(22)
	hs.fork_hay()
	hs.fork_hay()
	await look.call("h2_stocked.png")
	var goat := Critter.new()
	goat.kind = Critter.Kind.GOAT
	goat.tamed = true
	goat.position = hs.slot_pos(0)
	main.add_child(goat)
	goat.go_eat(hs, 0)
	hs._eaters.append(goat)
	await _wait(60)
	goat.feed_eating = 3.0
	goat._feed_arrived = true
	await look.call("h3_munching.png")


## Gran's Jar Shelf: wobbly, packed, lids swelling, jars ready (use --only=j1,j2,j3,j4).
func _jar_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var js := main.get_node("JarShelf") as JarShelf
	p.visible = false
	var cam := Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var look := func(file: String):
		if not _wanted(file):
			return
		Game.time_of_day = 0.4
		cam.make_current()
		cam.global_position = js.to_global(Vector3(0.6, 1.7, 2.3))
		cam.look_at(js.to_global(Vector3(0.0, 1.2, 0.0)), Vector3.UP)
		await _wait(40)
		await _shot(file)
	await _wait(30)
	await look.call("j1_wobbly.png")
	for id in JarShelf.REPAIR:
		Game.add_item(id, int(JarShelf.REPAIR[id]))
	js.repair(Game)
	js.pack("tomato")
	js.pack("carrot")
	js.pack("turnip")
	js.advance(5.0)
	await look.call("j2_packed.png")
	js.advance(11.0)
	await look.call("j3_swollen.png")
	js.advance(200.0)
	await look.call("j4_ready.png")


## Gran's Bread Oven: cracked, mended, baking at three heats, and bread flying out.
func _oven_shots(p: Player) -> void:
	# (use --only=o1)
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var oven := main.get_node("BreadOven") as BreadOven
	p.visible = false
	if OS.get_cmdline_user_args().has("--scan"):
		for n in main.get_children():
			if n is Node3D and n.global_position.x > -2.0 and n.global_position.x < 24.0 and n.global_position.z > -4.0 and n.global_position.z < 16.0:
				print("SCAN ", n.name, " ", n.global_position)
	var cam := Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var look := func(pos: Vector3, _yaw: float, file: String):
		if not _wanted(file):
			return
		Game.time_of_day = 0.78
		cam.make_current()
		cam.global_position = oven.to_global(Vector3(-2.0, 1.7, 3.4))
		cam.look_at(oven.to_global(Vector3(0.0, 0.8, 0.5)), Vector3.UP)
		await _wait(40)
		await _shot(file)
	await _wait(30)
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o1_cracked.png")
	for id in BreadOven.REPAIR:
		Game.add_item(id, int(BreadOven.REPAIR[id]))
	oven.repair(Game)
	oven.dough = 3
	oven.heat = 0.1
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o2_cold.png")
	oven.heat = 0.62
	oven.progress = 20.0
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o3_golden.png")
	oven.stoke("wood")
	oven.heat = 0.95
	oven.burn = 0.5
	await _wait(6)
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o4_scorching.png")
	oven.progress = 49.8
	oven.burn = 0.0
	oven.sweet = 45.0
	oven.heat = 0.6
	await _wait(30)
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o5_done.png")
	oven.take_out()
	await _wait(50)
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o6_loaves.png")
	oven.ready_loaves = []
	oven.heat = 0.6
	oven.add_roast("carrot")
	oven.add_roast("tomato")
	oven.add_roast("turnip")
	oven.progress = 25.0
	await _wait(40)
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o7_roast.png")
	oven.progress = 49.9
	oven.sweet = 45.0
	oven.heat = 0.6
	await _wait(30)
	await look.call(Vector3(3.0, 0.3, 2.6), 0.86, "o8_roast_done.png")


func _pig_shots(p: Player) -> void:
	# (use --only=g1)
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var pig := main.get_node("TrufflePig") as TrufflePig
	p.visible = false
	Game.pig_fed = 3
	var cam := Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var look := func(file: String):
		if not _wanted(file):
			return
		Game.time_of_day = 0.4
		cam.make_current()
		cam.global_position = pig.global_position + Vector3(1.6, 1.0, 2.2)
		cam.look_at(pig.global_position + Vector3(0, 0.4, 0), Vector3.UP)
		await _wait(8)
		await _shot(file)
	await _wait(4)
	pig.set_process(false)
	await look.call("g1_sniff.png")
	var sp := TrufflePig.dry_spot(Game.day)
	pig.global_position = Vector3(sp.x, Terrain.height_at(sp.x, sp.y), sp.y)
	pig.set_process(true)
	pig._set_state("dig")
	pig.t = 0.2
	await look.call("g2_dig.png")
	pig.t = TrufflePig.DIG_TIME
	await _wait(3)
	await look.call("g3_proud.png")
	await _pig_mud_shots(p, pig, look)


## Mud shots for Pigsley (use --only=g1,g4,g5,g6): clean, caked, mid-wallow.
func _pig_mud_shots(p: Player, pig: TrufflePig, look: Callable) -> void:
	pig.set_process(false)
	pig.global_position = Vector3(TrufflePig.HOME.x, Terrain.height_at(TrufflePig.HOME.x, TrufflePig.HOME.z), TrufflePig.HOME.z)
	Game.pig_mud = 0.0
	pig.rig.set_mud(0.0)
	await look.call("g4_clean.png")
	Game.pig_mud = 1.0
	pig.rig.set_mud(1.0)
	await look.call("g5_mud.png")
	pig.rig.rotation.z = 1.2
	pig.rig.position.y = -0.18
	await look.call("g6_wallow.png")


## Stew Pot shots (use --only=s1,s2,s3,s4): empty, two ingredients, surge, boil-over splat.
func _stew_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var pot := main.get_node("StewPot") as StewPot
	p.visible = false
	var cam := Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var look := func(file: String):
		if not _wanted(file):
			return
		Game.time_of_day = 0.78
		cam.make_current()
		cam.global_position = pot.global_position + Vector3(1.2, 3.3, 2.4)
		cam.look_at(pot.global_position + Vector3(0, 1.3, 0), Vector3.UP)
		await _wait(10)
		await _shot(file)
	await _wait(4)
	await look.call("s1_empty.png")
	pot.add_ingredient("carrot")
	pot.add_ingredient("truffle")
	await look.call("s2_loaded.png")
	pot.start()
	pot.set_physics_process(false)
	pot.advance(3.0, 0.5)
	await look.call("s3_surge.png")
	pot.advance(2.0, 0.5)
	pot._boil_over()
	await look.call("s4_boilover.png")


## Gran's cows and paddock: close portrait, herding, round-up, milking (use --only=m1).
func _cow_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	var herd := main.get_node("CowHerd") as CowHerd
	herd.set_physics_process(false)
	p.visible = false
	Game.time_of_day = 0.42
	var a: CowHerd.Cow = herd.cows[0]
	var cam := _free_cam(a.position + Vector3(2.6, 1.7, 2.6), a.position + Vector3(0, 0.9, 0), 50.0)
	a.heading = 0.2
	a.rotation.y = a.heading
	await _wait(25)
	await _shot("m1_cow.png")
	cam.global_position = CowHerd.SPOT + Vector3(-14.0, 7.5, 7.5)
	cam.look_at(CowHerd.SPOT + Vector3(-4.0, 0.5, 0))
	await _wait(10)
	await _shot("m1_meadow.png")
	for c in herd.cows:
		c.position = CowHerd.SPOT + Vector3(-1.6 + c.index * 1.5, 0, -1.2 + c.index * 1.1)
		c.heading = -1.3 + c.index * 0.5
		c.rotation.y = c.heading
		herd.arrive(c)
	herd.set_physics_process(true)
	cam.global_position = CowHerd.SPOT + Vector3(-9.0, 5.5, 6.0)
	cam.look_at(CowHerd.SPOT + Vector3(-0.5, 0.6, 0))
	await _wait(30)
	await _shot("m1_roundup.png")
	var b: CowHerd.Cow = herd.cows[1]
	herd.cows[2].position = CowHerd.SPOT + Vector3(2.4, 0, 2.2)
	cam.global_position = b.position + Vector3(-1.0, 1.9, 3.4)
	cam.look_at(b.position + Vector3(0, 0.8, 0))
	for i in 3:
		herd.use(b, Game)
	await _wait(18)
	await _shot("m1_milk.png")


## Loot beams and the pickup flash, at dusk (use --only=x1).
func _loot_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.76
	var at := Vector3(3.0, 0.0, -19.0)
	main.get_node("CowHerd").visible = false
	p.global_position = at + Vector3(0, 0.1, 5.0)
	p.visible = false
	Game.add_item("prism_lens", 1)
	var ids := ["gem", "golden_truffle", "prize_wheel", "wood"]
	for i in ids.size():
		var d := Boulder.spawn_ore(main, Game, ids[i], at + Vector3(-2.4 + i * 1.6, 0.6, 0), Vector3.ZERO)
		print(ids[i], " tier ", FX.rarity_tier(int(GameState.ITEMS[ids[i]]["sell"])), " ", d.name)
	var cam := _free_cam(at + Vector3(0, 2.6, 6.0), at + Vector3(0, 0.8, 0), 60.0)
	await get_tree().create_timer(3.5).timeout
	cam.make_current()
	await _shot("x1_beams.png")
	FX.pickup_flash(main, at + Vector3(0, 0.3, 1.2), 3, "Golden Truffle")
	await _game_wait(0.3)
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("x1_flash.png"))


## Gran's Chopping Block: idle, a log standing with the timing strip, and the split (use --only=k1).
func _chop_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var cb := main.get_node("ChoppingBlock") as ChoppingBlock
	p.visible = false
	Game.time_of_day = 0.4
	var cam := _free_cam(cb.to_global(Vector3(1.0, 1.6, 3.2)), cb.to_global(Vector3(0, 0.9, 0)), 55.0)
	await _wait(40)
	await _shot("k1_idle.png")
	cb.stand_log()
	cb._t = 0.0
	await _wait(25)
	await _shot("k1_standing.png")
	cb._land("clean")
	await _wait(14)
	await _shot("k1_split.png")
	cam.queue_free()


## The Dash Churn (wreck, mid-churn, butter flying), then a roofed shed dripping onto a guttered barrel.
func _churn_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	p.visible = false
	Game.time_of_day = 0.42
	var churn := main.get_node("ButterChurn") as ButterChurn
	var at := churn.global_position
	var cam := _free_cam(at + Vector3(1.3, 1.9, 2.8), at + Vector3(-0.1, 0.85, 0), 48.0)
	await _wait(20)
	await _shot("u1_wreck.png")
	churn.repaired = true
	churn.milk = 2
	churn.progress = 0.8
	churn._refresh()
	await _wait(20)
	await _shot("u1_churning.png")
	churn.progress = 0.99
	churn.height = 1.0
	churn.plunge()
	await _game_wait(0.35)
	await _snap("u1_butter.png")
	# Shed on a rainy day.
	for d in range(1, 60):
		if Weather.is_wet(Weather.for_day(d)):
			Game.day = d
			break
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	for id in ["wood_wall", "wood_roof", "rain_barrel"]:
		Game.add_item(id, 4)
	var base := Vector3(-12, 0, 12)
	bw.place("wood_wall", base + Vector3(0, 0, -1), 0, Game)
	bw.place("wood_wall", base + Vector3(0, 0, 1), 0, Game)
	bw.place("wood_roof", base, 0, Game)
	bw.place("rain_barrel", base + Vector3(2, 0, 0), 0, Game)
	p.global_position = base + Vector3(1.0, 0.5, 3.0)
	cam.global_position = base + Vector3(3.6, 2.6, 4.6)
	cam.look_at(base + Vector3(0.9, 1.3, 0))
	await _game_wait(4.0)
	await _snap("u1_eaves.png")


## Gran's Thunder Hammer (wreck, winched, cracked, split, full shelf) and the Singing Chime.
func _thunder_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	p.visible = false
	Game.time_of_day = 0.42
	var h := main.get_node("ThunderHammer") as ThunderHammer
	var at := h.global_position
	var fwd := Vector3(0, 0, 1).rotated(Vector3.UP, h.rotation.y)
	var cam := _free_cam(at + fwd * 5.0 + Vector3(0.3, 2.6, 0), at + Vector3(-0.3, 1.35, 0), 50.0)
	p.global_position = at + fwd * 2.0
	await _wait(20)
	await _shot("q1_a_wreck.png")
	h.repaired = true
	h.set_egg(0.75, 0.0)
	h.drops = 2
	h._build_egg()
	h._refresh()
	h.start_winch()
	await _game_wait(1.6)
	await _snap("q1_b_winch.png")
	h.release()
	await _game_wait(1.2)
	cam.global_position = at + fwd * 2.4 + Vector3(0, 1.9, 0)
	cam.look_at(at + Vector3(0, 0.8, 0))
	h.found = ["plum_quartz", "sky_agate", "honey_calcite", "ember_heart", "fossil_sock", "moon_tear"]
	h._show_halves("plum_quartz", ThunderHammer.radius_for(0.7))
	h.egg_size = -1.0
	h._build_egg()
	h.cracked = 6
	h._refresh()
	await _game_wait(1.0)
	await _snap("q1_c_split.png")
	cam.global_position = at + fwd * 3.0 + Vector3(-1.4, 1.6, 0)
	cam.look_at(at + Vector3(-1.2, 0.7, 0))
	await _game_wait(0.3)
	await _snap("q1_d_shelf.png")
	var egg := WoodLog.new()
	egg.item_id = "thunder_egg"
	egg.game = Game
	main.add_child(egg)
	egg.global_position = at + fwd * 1.6 + Vector3(0.6, 0.5, 0)
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	Game.add_item("crystal_chime", 1)
	var base := Vector3(-14, 0, 2)
	bw.place("crystal_chime", base, 0, Game)
	p.global_position = base + Vector3(3.0, 0.5, 3.0)
	cam.global_position = base + Vector3(1.2, 1.7, 3.2)
	cam.look_at(base + Vector3(0, 1.2, 0))
	await _game_wait(1.5)
	await _snap("q1_e_chime.png")
	Game.time_of_day = 0.9
	await _game_wait(1.0)
	await _snap("q1_f_chime_night.png")


func _tree_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var tree := main.get_node("Trees/Tree_03") as ChoppableTree
	var at := tree.global_position
	# Pick a day on which this tree carries a hive, and one with apples.
	var hive_day := 1
	var apple_day := 1
	for d in range(1, 300):
		var k: String = TreeGoods.goods_for("Tree_03", d)["kind"]
		if k == "hive":
			hive_day = d
		elif k == "apples":
			apple_day = d
	Game.day = apple_day
	tree._hang_goods(Game.day)
	p.global_position = at + Vector3(1.1, 0.3, 1.6)
	var cam := _free_cam(at + Vector3(2.2, 2.2, 5.2), at + Vector3(0, 1.8, 0), 52.0)
	await _wait(30)
	await _shot("t1_apples.png")
	Game.add_item("sap_tap", 1)
	tree.hang_tap(Game)
	tree.tap_yaw = 0.5
	tree.sap = 2
	tree._show_tap()
	p.visible = false
	cam.global_position = at + Vector3(2.5, 1.4, 2.9)
	cam.look_at(at + Vector3(0.5, 0.6, 0.6))
	await _wait(30)
	await _shot("t1_tap.png")
	cam.global_position = at + Vector3(2.2, 2.2, 5.6)
	cam.look_at(at + Vector3(0, 1.7, 0))
	p.visible = true
	tree.drop_goods(Game)
	tree._leaf_fall(60)
	await _game_wait(0.7)
	await _snap("t1_shaken.png")
	await _game_wait(3.0)
	Game.day = hive_day
	tree._shaken_day = -1
	tree._hang_goods(Game.day)
	await _wait(10)
	await _snap("t1_hive.png")
	p.global_position = at + Vector3(1.0, 0.3, 2.2)
	tree.drop_goods(Game)
	await _game_wait(1.4)
	await _snap("t1_bees.png")
	var swarm := get_tree().get_first_node_in_group("bees") as Node3D
	if swarm != null:
		cam.global_position = swarm.global_position + Vector3(1.6, 0.8, 2.8)
		cam.look_at(swarm.global_position)
		await _wait(3)
		await _snap("t1_beeclose.png")


func _orchard_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var o := get_tree().get_first_node_in_group("orchard") as Orchard
	o.game = Game
	var at := Vector3(-42.0, Terrain.height_at(-42.0, -6.0), -6.0)
	p.global_position = at + Vector3(0.0, 0.3, 3.5)
	var cam := _free_cam(at + Vector3(0.5, 3.0, 7.0), at + Vector3(0, 1.2, 0), 55.0)
	print("room_for playtest spot: ", o.room_for(at + Vector3(0, 0, 1)))
	await _wait(30)
	await _shot("o1_a_before.png")
	# one of each stage in a row
	var row: Array = []
	for i in 4:
		Game.add_item("pinecone" if i % 2 == 0 else "apple", 1)
		var x := -45.0 + i * 2.0
		var pl := o.plant(Game, "pinecone" if i % 2 == 0 else "apple", Vector3(x, Terrain.height_at(x, -5.0), -5.0))
		pl.points = [0, 1, 2, 4][i]
		pl.seen_stage = pl.stage()
		pl._show()
		row.append(pl)
	cam.global_position = at + Vector3(0.0, 1.8, 5.4)
	cam.look_at(at + Vector3(0, 0.6, 1.0))
	p.visible = false
	await _wait(30)
	await _shot("o1_b_stages.png")
	for pl in row:
		pl.free()
	o.plantings.clear()
	# grown trees: pine and apple, with a swing on the apple
	var made: Array = []
	for i in 2:
		var kind: String = ["apple", "pine"][i]
		var x := -43.5 + i * 6.0
		made.append(o._spawn_tree(90 + i, kind, Vector3(x, Terrain.height_at(x, -7.0), -7.0)))
	Game.add_item("rope_swing", 1)
	var apple: ChoppableTree = made[0]
	apple.hang_swing(Game, 0.15)
	cam.global_position = at + Vector3(1.5, 2.6, 8.5)
	cam.look_at(at + Vector3(0.2, 2.0, -1.0))
	await _wait(30)
	await _shot("o1_c_trees.png")
	var sw := apple.swing
	p.visible = true
	p.global_position = sw.global_position + Vector3(0, 0.2, 0.6)
	p._model.rotation.y = PI * 0.5
	sw.interact(Game)
	p.set_physics_process(false)
	for i in 900:
		p.swing_tick(signf(sw.speed) if sw.speed != 0.0 else 1.0, 1.0 / 60.0)
		if i > 500 and sw.angle > 0.8:
			break
	var at_swing := sw.global_position
	cam.global_position = at_swing + Vector3(0.6, 2.0, 5.6)
	cam.look_at(at_swing + Vector3(0, 1.7, 0))
	await _wait(4)
	await _snap("o1_d_swing.png")
	p.set_physics_process(true)
	cam.current = false
	p.camera.current = true
	p._pitch = -0.25
	await _wait(25)
	await _snap("o1_e_ride.png")


## Play the orchard loop with the real player and real inputs (works headless; prints PLAY lines).
func _orchard_play(p: Player) -> void:
	var o := get_tree().get_first_node_in_group("orchard") as Orchard
	Game.add_item("pinecone", 1)
	Game.add_item("rope_swing", 1)
	Game.current_tool = GameState.Tool.SHOVEL
	Game.tool_changed.emit(Game.current_tool)
	p.global_position = Vector3(-42.0, 0.4, -4.0)
	p._model.rotation.y = 0.0
	await _game_wait(1.0)
	p._use()
	await _game_wait(1.0)
	p._use()
	await _game_wait(0.8)
	print("PLAY planted: ", o.plantings.size() == 1 and Game.count("pinecone") == 0)
	if o.plantings.is_empty():
		return
	var pl := o.plantings[0]
	p.global_position = pl.global_position + Vector3(0, 0.05, 0)
	await _game_wait(0.4)
	Input.action_press("jump")
	await _game_wait(0.1)
	Input.action_release("jump")
	await _game_wait(1.2)
	print("PLAY stomped by a real jump: ", pl.stomped)
	var t := o._spawn_tree(80, "apple", Vector3(-38.0, 0.0, -4.0))
	t.hang_swing(Game, 0.0)
	var sw := t.swing
	p.global_position = sw.global_position + Vector3(0, 0.2, 0.4)
	p._model.rotation.y = PI * 0.5
	await _game_wait(0.3)
	print("PLAY sat: ", p.start_swing(sw))
	var top := 0.0
	var elapsed := 0.0
	while elapsed < 14.0:
		var s: float = sw.speed * p._swing_sign
		Input.action_release("move_forward")
		Input.action_release("move_back")
		Input.action_press("move_back" if s < 0.0 else "move_forward")
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
		top = maxf(top, absf(sw.angle))
		if elapsed > 10.0 and sw.angle * p._swing_sign > 0.2 and sw.speed * p._swing_sign > 1.2:
			break
	Input.action_release("move_forward")
	Input.action_release("move_back")
	print("PLAY pumped to %.2f rad after %.1f s" % [top, elapsed])
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	print("PLAY leapt: ", p.swing == null, " velocity ", p.velocity)
	await _game_wait(2.5)
	print("PLAY best leap %.1f m, on floor %s, model offset %s" % [Game.best_swing_leap, p.is_on_floor(), p._model.position])


## Gran's Goat Drill: wreck, goat shift, farmer running, the tumble and the full hopper (--only=g1).
func _drill_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var d := main.get_node("GoatDrill") as GoatDrill
	var at := d.global_position
	var cam := _free_cam(at + Vector3(7.2, 3.4, -0.6), at + Vector3(0, 1.4, 1.4), 54.0)
	p.global_position = at + Vector3(2.6, 0.3, -1.6)
	await _wait(40)
	await _shot("g1_wreck.png")
	for id in GoatDrill.REPAIR:
		Game.add_item(id, int(GoatDrill.REPAIR[id]))
	d.repair(Game)
	var goat := get_tree().get_first_node_in_group("flock_goat") as Critter
	goat.befriend(Game)
	goat.global_position = at + Vector3(2.4, 0, 0)
	d.put_goat(goat)
	d.mined = 8
	d.spin = DrillRules.GOAT_SPIN
	await _wait(50)
	await _shot("g1_goat.png")
	d.release_goat()
	goat.global_position = at + Vector3(2.6, 0, -2.2)
	d.mined = 17
	p.enter_wheel(d)
	Input.action_press("move_forward")
	await _wait(60)
	d.spin = 3.3
	d.heat = 0.7
	cam.make_current()
	await _wait(8)
	await _shot("g1_run.png")
	p.camera.make_current()
	await _wait(10)
	await _shot("g1_playercam.png")
	cam.make_current()
	Input.action_press("sprint")
	for i in 600:
		await get_tree().process_frame
		if d.tumble_t > 0.0 and d.tumble_t < 0.8:
			break
	await _wait(1)
	await _shot("g1_tumble.png")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(120)
	print("after tumble wheel=", p.wheel, " pos=", p.global_position - at, " mined=", d.mined)
	d.hopper = {"stone": 5, "copper_ore": 4, "gem": 2, "thunder_egg": 1}
	d._refresh()
	cam.global_position = at + Vector3(3.8, 1.9, 3.4)
	cam.look_at(at + Vector3(0.4, 0.8, 2.6))
	await _wait(20)
	await _shot("g1_hopper.png")


func _tap_action(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(3)


## Real-input playthrough of the Goat Drill: mend, goat shift while you walk off, hopper, run it, hop out.
func _drill_play(p: Player) -> void:
	var d := main.get_node("GoatDrill") as GoatDrill
	var at := d.global_position
	for id in GoatDrill.REPAIR:
		Game.add_item(id, int(GoatDrill.REPAIR[id]))
	var goat := get_tree().get_first_node_in_group("flock_goat") as Critter
	goat.befriend(Game)
	goat.petted_day = Game.day
	goat.global_position = at + Vector3(4.0, 0, -2.0)
	goat.home = goat.position
	p.global_position = at + Vector3(2.0, 0.3, 0.2)
	p._model.rotation.y = -PI * 0.5
	await _wait(30)
	print("prompt: ", p.target.get_prompt(Game) if p.target else "-")
	await _tap_action("interact")
	await _wait(10)
	print("repaired=", d.repaired, " prompt: ", p.target.get_prompt(Game) if p.target else "-")
	await _tap_action("interact")
	await _wait(5)
	print("goat in=", d.goat != null)
	p.global_position = at + Vector3(30.0, 0.5, 8.0)
	Engine.time_scale = 6.0
	for i in 3000:
		await get_tree().process_frame
		if d.goat == null:
			break
	Engine.time_scale = 1.0
	print("shift over: goat_done=", d.goat_done, " hopper=", d.hopper)
	p.global_position = at + Vector3(2.6, 0.3, 2.0)
	p._model.rotation.y = -PI * 0.5
	await _wait(30)
	print("prompt: ", p.target.get_prompt(Game) if p.target else "-")
	await _tap_action("interact")
	await _wait(10)
	print("hopper left=", d.hopper_count(), " stone=", Game.count("stone"))
	p.global_position = at + Vector3(2.0, 0.3, 0.0)
	p._model.rotation.y = -PI * 0.5
	await _wait(60)
	print("prompt: ", p.target.get_prompt(Game) if p.target else "-")
	Input.action_press("crouch")
	await _wait(5)
	await _tap_action("interact")
	Input.action_release("crouch")
	print("in wheel=", p.wheel != null)
	var before := d.mined
	Input.action_press("move_forward")
	Engine.time_scale = 3.0
	for i in 150:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("ran: mined ", before, " -> ", d.mined, " spin=", d.spin, " pace=", d.pace_text())
	await _shot("g2_run.png")
	Input.action_release("move_forward")
	await _tap_action("jump")
	await _wait(30)
	print("hopped out=", p.wheel == null, " pos=", p.global_position - at, " floor=", p.is_on_floor())
	await _shot("g2_after.png")


## Gran's River Raft: the landing before and after, paddling, salvage, the sail and dusk (--only=y1).
func _raft_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var r := main.get_node("RiverRaft") as RiverRaft
	var land := Vector3(RaftRules.SPOT.x, 0.0, RaftRules.SPOT.y)
	p.global_position = land + Vector3(0.6, 0.4, 1.0)
	var cam := _free_cam(land + Vector3(5.0, 4.5, 8.0), land + Vector3(-4.0, -0.5, 0), 55.0)
	await _wait(50)
	await _shot("y1_before.png")
	for id in RiverRaft.COST:
		Game.add_item(id, int(RiverRaft.COST[id]))
	r.build(Game)
	await _wait(80)
	await _shot("y1_moored.png")
	r.boat["pos"] = Vector2(RaftRules.centre_x(0.0), 0.0)
	await _wait(2)
	p.board_raft(r)
	p.camera.make_current()
	r.add_salvage(Vector2(RaftRules.centre_x(-7.0) + 1.5, -7.0), 0.4)
	r.add_salvage(Vector2(RaftRules.centre_x(-9.0) - 2.0, -9.0), 0.95)
	Input.action_press("move_forward")
	await _wait(60)
	await _shot("y1_paddle.png")
	cam.global_position = r.seat() + Vector3(7.0, 5.0, 3.0)
	cam.look_at(r.seat())
	cam.make_current()
	await _wait(3)
	await _shot("y1_side.png")
	p.camera.make_current()
	Game.add_item(RiverRaft.SAIL_ID, 1)
	await _wait(3)
	var wind := Wind.dir_for(Game.day)
	p.leave_raft(false)
	r.boat["pos"] = Vector2(RaftRules.centre_x(-8.0), -8.0)
	r.boat["heading"] = atan2(wind.x, wind.y)
	await _wait(2)
	p.board_raft(r)
	r.toggle_sail()
	await _wait(70)
	await _shot("y1_sail.png")
	cam.global_position = r.seat() + Vector3(wind.x * 6.0 - wind.y * 3.0, 3.0, wind.y * 6.0 + wind.x * 3.0)
	cam.look_at(r.seat() + Vector3(0, 1.4, 0))
	cam.make_current()
	await _wait(3)
	await _shot("y1_quilt.png")
	p.camera.make_current()
	Game.time_of_day = 0.80
	await _wait(60)
	await _shot("y1_dusk.png")
	Input.action_release("move_forward")


## Real-input playthrough: build, board, paddle out and back, scoop, step ashore (--only=y2).
func _raft_play(p: Player) -> void:
	var r := main.get_node("RiverRaft") as RiverRaft
	for id in RiverRaft.COST:
		Game.add_item(id, int(RiverRaft.COST[id]))
	p.global_position = Vector3(RaftRules.SPOT.x + 0.2, 0.4, RaftRules.SPOT.y)
	p._model.rotation.y = -PI * 0.5
	await _wait(40)
	print("prompt: ", p.target.get_prompt(Game) if p.target else "-")
	await _tap_action("interact")
	await _wait(60)
	print("built=", r.built, " prompt: ", p.target.get_prompt(Game) if p.target else "-")
	await _tap_action("interact")
	await _wait(10)
	print("aboard=", p.raft != null)
	var at: Vector2 = r.boat["pos"]
	Input.action_press("move_forward")
	Engine.time_scale = 2.0
	await _wait(60)
	print("paddled: ", at, " -> ", r.boat["pos"], " speed=", r.speed())
	Input.action_press("move_right")
	await _wait(30)
	Input.action_release("move_right")
	print("turned, heading=", r.boat["heading"])
	Input.action_release("move_forward")
	await _wait(120)
	Engine.time_scale = 1.0
	print("drifted to ", r.boat["pos"], " salvage=", r.salvage.size(), " status: ", r.status_text())
	await _tap_action("interact")
	await _wait(5)
	print("after [E] still aboard=", p.raft != null)
	if p.raft == null:
		# Get back on from the bank, facing the raft, as a player would.
		var to_raft := Vector2(r.boat["pos"].x - p.global_position.x, r.boat["pos"].y - p.global_position.z)
		p._model.rotation.y = atan2(to_raft.x, to_raft.y)
		await _wait(20)
		print("from the bank, prompt: ", p.target.get_prompt(Game) if p.target else "-")
		await _tap_action("interact")
		await _wait(5)
		print("back aboard=", p.raft != null)
	# Steer home to the landing with the keys, as a player would.
	Engine.time_scale = 2.0
	var steps := 0
	while p.raft != null and steps < 900:
		steps += 1
		var pos: Vector2 = r.boat["pos"]
		# Aim up the channel, a few metres ahead, until the landing is close.
		var goal := RaftRules.MOOR + Vector2(1.5, 0.0)
		if goal.y - pos.y > 8.0:
			goal = Vector2(RaftRules.centre_x(pos.y + 8.0) + 3.0, pos.y + 8.0)
		var to := goal - pos
		var err := wrapf(atan2(to.x, to.y) - float(r.boat["heading"]), -PI, PI)
		Input.action_release("move_left")
		Input.action_release("move_right")
		if absf(err) > 0.25:
			Input.action_press("move_left" if err > 0.0 else "move_right")
		Input.action_press("move_forward")
		await get_tree().process_frame
		if pos.distance_to(RaftRules.MOOR) < 3.5 and r.shore_spot() != Vector3.INF:
			break
	Input.action_release("move_forward")
	Input.action_release("move_left")
	Input.action_release("move_right")
	Engine.time_scale = 1.0
	print("home after ", steps, " frames at ", r.boat["pos"])
	await _tap_action("interact")
	await _wait(60)
	print("ashore=", p.raft == null, " pos=", p.global_position, " floor=", p.is_on_floor(), " voyage best=", r.best)
	await _shot("y2_ashore.png")



## Old Whiskers' hole, the shadows, a fight and the Bragging Board (--only=y3).
func _whisker_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var r := main.get_node("RiverRaft") as RiverRaft
	var pool := RiverAngler.pool()
	var at := Vector3(pool.x, Terrain.WATER_LEVEL, pool.y)
	p.global_position = at + Vector3(10.0, 1.5, 6.0)
	var cam := _free_cam(at + Vector3(4.0, 5.5, 13.0), at + Vector3(-9.0, 0.5, -1.0), 60.0)
	await _wait(40)
	print("pool=", pool, " children=", r.fishing.get_children().filter(func(c): return c is Label3D or c.get_class() == "Node3D").map(func(c): return c.position))
	await _shot("y3_pool.png")
	cam.global_position = at + Vector3(0.5, 9.0, 4.0)
	cam.look_at(at)
	await _wait(4)
	await _shot("y3_above.png")
	r.built = true
	r._refresh()
	Game.add_item(RiverFishing.WOBBLER_ID, 1)
	r.boat = RaftRules.new_boat(pool + Vector2(0, 9.0), PI)
	r._place(0.0)
	p.global_position = r.seat()
	p.board_raft(r)
	p.camera.make_current()
	p._yaw = 0.0
	await _wait(20)
	await _now("y3_aboard.png")
	var a := r.fishing.angler
	Input.action_press("interact_click")
	await _wait(14)
	Input.action_release("interact_click")
	for i in 400:
		await get_tree().process_frame
		if a.phase == RiverAngler.Phase.WAITING:
			break
	await _now("y3_cast.png")
	for i in 600:
		await get_tree().process_frame
		if a.phase == RiverAngler.Phase.BITE:
			break
	await _now("y3_bite.png")
	Input.action_press("interact_click")
	await _wait(6)
	await _now("y3_fight.png")
	Input.action_release("interact_click")
	for i in 200:
		await get_tree().process_frame
		if a.on_line() and a.fight.surging:
			break
	await _wait(12)
	await _now("y3_run.png")
	print("phase=", a.phase, " boat=", r.boat["pos"])
	if a.on_line():
		a.fight.progress = 0.999
		a.fight.surging = false
		a.fight._phase_left = 9.0
		Input.action_press("interact_click")
		await _wait(10)
		Input.action_release("interact_click")
		await _now("y3_leap.png")
	p.leave_raft(false)
	# The board, by the farm, with a record to show off.
	var bw := get_tree().get_first_node_in_group("buildworld") as BuildWorld
	var bb := BraggingBoard.new()
	bb.game = Game
	main.add_child(bb)
	bb.global_position = Vector3(-40.0, Terrain.height_at(-40.0, 16.0), 16.0)
	p.global_position = bb.global_position + Vector3(2.0, 0.5, 4.0)
	cam.global_position = bb.global_position + Vector3(0.8, 2.0, 3.4)
	cam.look_at(bb.global_position + Vector3(0, 1.2, 0))
	cam.make_current()
	Game.fish_log["pike"] = {"n": 1, "best": 91}
	await _wait(80)
	await _shot("y3_board.png")


## Real-input playthrough: board, cast at the legend, fight him as a player would (--only=y4).
func _whisker_play(p: Player) -> void:
	var r := main.get_node("RiverRaft") as RiverRaft
	r.built = true
	r._refresh()
	Game.add_item(RiverFishing.WOBBLER_ID, 1)
	r.boat = RaftRules.new_boat(RiverAngler.pool() + Vector2(0, 9.0), PI)
	r._place(0.0)
	p.global_position = r.seat()
	p.board_raft(r)
	await _wait(10)
	var a := r.fishing.angler
	var money := Game.money
	for attempt in 4:
		p._yaw = 0.0
		Input.action_press("interact_click")
		await _wait(12)
		Input.action_release("interact_click")
		await _wait(4)
		print("attempt ", attempt, " phase=", a.phase, " lure=", a.lure, " boat=", r.boat["pos"])
		for i in 1500:
			await get_tree().process_frame
			if a.phase == RiverAngler.Phase.BITE or a.phase == RiverAngler.Phase.IDLE:
				break
		if a.phase != RiverAngler.Phase.BITE:
			print("no bite, phase=", a.phase)
			a.cancel()
			continue
		print("bite from ", a._suitor["species"])
		Input.action_press("interact_click")
		await _wait(3)
		var start: Vector2 = r.boat["pos"]
		var frames := 0
		while a.on_line() and frames < 6000:
			frames += 1
			if a.fight.surging or a.fight.tension > 0.85:
				Input.action_release("interact_click")
				Input.action_press("move_back")
			else:
				Input.action_release("move_back")
				Input.action_press("interact_click")
			await get_tree().process_frame
		Input.action_release("interact_click")
		Input.action_release("move_back")
		print("fight over after ", frames, " frames: ", a.fight.result if a.fight else "-", " towed ", start.distance_to(r.boat["pos"]), " m; money +", Game.money - money, " journal=", Game.fish_log.keys(), " shown=", p._rod_out)
		await _wait(30)
	await _shot("y4_end.png")


## A screenshot of this very moment (no settling frames; for things that move on).
func _now(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))
	print("saved ", file)


## Gran's Deep Line: her cart in the mine, the cavern from above, then the ride itself.
func _deep_shots(p: Player) -> void:
	var line := main.get_node("MineRun") as MineRun
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	for id in MineRun.COST:
		Game.add_item(id, int(MineRun.COST[id]))
	p.global_position = MineCave.ORIGIN + MineRun.CART_AT + Vector3(2.0, 0.4, 1.6)
	p._yaw = 0.5
	p._pitch = -0.4
	p._zoom = 6.0
	await _wait(60)
	await _now("i1_wreck.png")
	line.repair(Game)
	p.global_position = MineRun.ORIGIN + MineRun.station_centre() + Vector3(0, 1.0, 0)
	var cam := _free_cam(MineRun.ORIGIN + Vector3(-34, 24, -6), MineRun.ORIGIN + Vector3(8, 0, 56), 75.0)
	await _wait(30)
	await _now("i1_cavern.png")
	cam.queue_free()
	p.camera.current = true
	p.board_cart(line)
	line.wait = 0.0
	# Freeze the physics at chosen places along the line.
	for spot in [["i1_vein.png", 17.0, 6.0], ["i1_beam.png", 68.0, 9.0], ["i1_hairpin.png", 126.0, 12.0], ["i1_gap.png", 142.0, 10.0]]:
		line.run.s = spot[1]
		line.run.v = spot[2]
		p.set_physics_process(false)
		line._place(0.0)
		p.global_position = line.seat()
		p._yaw = line.heading() + PI
		p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
		p._update_camera(1.0)
		await _wait(30)
		await _now(spot[0])
	line.run.s = 19.5
	line.swing()
	await _wait(5)
	await _now("i1_strike.png")


## The ride played with real key presses: lean, duck, hop, swing, tip out, collect, lift home.
func _deep_play(p: Player) -> void:
	var line := main.get_node("MineRun") as MineRun
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	for id in MineRun.COST:
		Game.add_item(id, int(MineRun.COST[id]))
	p.global_position = MineCave.ORIGIN + MineRun.CART_AT + Vector3(1.8, 0.4, -0.9)
	await _wait(40)
	print("prompt: ", p.target.get_prompt(Game) if p.target != null else "none")
	await _tap_action("interact")
	await _wait(10)
	print("repaired: ", line.repaired)
	await _tap_action("interact")
	await _wait(5)
	print("aboard: ", p.deep != null)
	var shot_at := [40.0, 133.0]
	var frames := 0
	while p.deep != null and frames < 6000:
		var s := line.run.s
		var curve: float = CartRun.sample(s)["curve"]
		_press("move_right", curve > 0.001)
		_press("move_left", curve < -0.001)
		_press("crouch", CartRun.BEAMS.any(func(b): return b - s < 6.0 and b - s > -1.5))
		if CartRun.GAP - s < 2.5 and CartRun.GAP - s > 0.0 and line.run.hop <= 0.0:
			await _tap_action("jump")
		var i := line.run.vein_in_reach()
		if i >= 0 and absf(float(CartRun.VEINS[i][0]) - s) < 0.8 and line.run.swing_wait <= 0.0:
			await _tap_action("interact")
		if not shot_at.is_empty() and s > shot_at[0]:
			shot_at.pop_front()
			await _now("i2_ride_%d.png" % int(s))
		await _wait(1)
		frames += 1
	for a in ["move_right", "move_left", "crouch"]:
		_press(a, false)
	print("ride over after ", frames, " frames, spills ", line.run.spills, " hits ", line.run.hits, " load ", line.run.cargo)
	await _wait(25)
	await _now("i2_tipout.png")
	await _wait(150)
	print("iron in pockets: ", Game.count("iron_ore"), " gem ", Game.count("gem"), " player at ", p.global_position - MineRun.ORIGIN)
	for n in line.get_children():
		if n is WoodLog:
			print("  loose ", n.item_id, " at ", n.global_position - MineRun.ORIGIN - MineRun.station_centre())
	await _now("i2_platform.png")
	p.global_position = MineRun.ORIGIN + MineRun.station_centre() + Vector3(0, 0.4, -4.0)
	await _wait(30)
	print("prompt: ", p.target.get_prompt(Game) if p.target != null else "none")
	await _tap_action("interact")
	await _wait(30)
	print("back in the mine: ", p.global_position.distance_to(MineCave.ORIGIN) < 20.0)


## The Mayor's Strongbox: the shed, then the listening dial.
func _safe_shots(p: Player) -> void:
	var box := main.get_node("Strongbox") as Strongbox
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	p.global_position = Strongbox.SPOT + Vector3(1.5, 0.4, -0.6)
	_free_cam(Strongbox.SPOT + Vector3(-2.4, 2.4, -5.8), Strongbox.SPOT + Vector3(0, 1.5, 0), 60.0)
	await _wait(40)
	await _now("s1_shed.png")
	Game.add_item("stethoscope", 1)
	box.start_cracking()
	box.found = 1
	await _wait(6)
	box.dial = fposmod(float(box.combo[1]) + 0.01, 1.0)
	await _now("s1_dial.png")
	box.found = 0
	for i in 3:
		box.dial = float(box.combo[i])
		box.press(Game)
	p.global_position = Strongbox.SPOT + Vector3(7.0, 0.4, 1.0)
	await _wait(90)
	print("pickups=", get_tree().get_nodes_in_group("pickup").filter(func(n): return n.item_id in ["mayor_coins", "golden_dentures"]).map(func(n): return n.global_position - Strongbox.SPOT))
	await _now("s1_cracked.png")


## Chain it to a car and drive it down the verge until it bursts.
func _safe_play(p: Player) -> void:
	var box := main.get_node("Strongbox") as Strongbox
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	Game.car_owned = true
	Game.car_pos = [Strongbox.SPOT.x - 0.3, 0.0, Strongbox.SPOT.z - 5.2, -PI * 0.5]
	main._spawn_player_car()
	for tc in main.get_node("Town").get_children().filter(func(n): return n is TrafficCar):
		tc.queue_free()   # keep the scripted drive from rear-ending the traffic
	await _wait(10)
	var car := get_tree().get_first_node_in_group("car") as Car
	box.hook(car)
	box.add_dents(40.0)   # part-dented already, so it bursts in the middle of town
	p.enter_car(car)
	var cam := _free_cam(Strongbox.SPOT + Vector3(-9.0, 4.0, -11.0), Strongbox.SPOT + Vector3(-3.0, 0.5, -2.0), 62.0)
	var shot := 0
	var t := 0.0
	var money := Game.money
	Input.action_press("move_forward")
	while t < 14.0 and not box.open:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		# Head west, then weave up and down the road.
		var want := -PI * 0.5
		var x := car.global_position.x
		if x < -55.0:
			want = PI * 0.5
		var z_goal := 16.1
		if x > 30.0:
			z_goal = 17.0
		want += clampf((z_goal - car.global_position.z) * 0.4, -0.9, 0.9) * (1.0 if want < 0.0 else -1.0)
		var err := wrapf(want - car.heading, -PI, PI)
		Input.action_release("move_left")
		Input.action_release("move_right")
		if err > 0.08:
			Input.action_press("move_left")
		elif err < -0.08:
			Input.action_press("move_right")
		if int(t * 60.0) % 60 == 0:
			var sq := main.get_node("SquadCar") as PoliceCar
			print("  t=%.0f car=%s v=%.1f dents=%.0f heat=%.1f hooked=%s squad=%s %s" % [t, car.global_position, car.speed, box.dents, Game.heat, box.car != null, sq.active, sq.global_position])
		var b := box.box.global_position
		cam.global_position = b + Vector3(1.0, 6.5, -6.0)
		cam.look_at(b + Vector3(-2.5, 0.2, 0))
		if (shot == 0 and t > 0.7) or (shot == 1 and t > 2.4) or (shot == 2 and box.dents > 85.0):
			print("t=%.1f dents=%.0f car=%s box=%s speed=%.1f hooked=%s heat=%.1f" % [t, box.dents, car.global_position, b, car.speed, box.car != null, Game.heat])
			await _now("s2_drag%d.png" % shot)
			shot += 1
	Input.action_release("move_forward")
	Input.action_release("move_left")
	Input.action_release("move_right")
	print("burst=%s after %.1fs dents=%.0f box=%s heat=%.1f" % [box.open, t, box.dents, box.box.global_position, Game.heat])
	cam.global_position = box.box.global_position + Vector3(2.0, 5.5, -6.0)
	cam.look_at(box.box.global_position + Vector3(0, 0.6, 0))
	await _wait(14)
	await _now("s2_burst.png")
	await _wait(50)
	await _now("s2_coins.png")
	print("money gained so far=", Game.money - money)


func _near_tree(from: Vector3) -> ChoppableTree:
	var best: ChoppableTree = null
	for n in get_tree().get_nodes_in_group("choppable"):
		var t := n as ChoppableTree
		if t != null and not t.felled and (best == null or t.global_position.distance_to(from) < best.global_position.distance_to(from)):
			best = t
	return best


func _tap_key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(3)


## Run 97: Gran's Good Strikes. A one-off axe hammered out with real [E] presses on the beat.
func _good_strike_shots(p: Player) -> void:
	get_tree().get_first_node_in_group("hud").set_help_visible(false)
	Game.time_of_day = 0.42
	Game.add_item("copper_ingot", 2)
	Game.add_item("plank", 2)
	var wb := main.get_node("Workbench") as Station
	p.global_position = wb.global_position + Vector3(0.0, 0.2, 1.6)
	for i in 10:
		await get_tree().physics_frame
	_free_cam(wb.global_position + Vector3(1.6, 1.9, 2.0), wb.global_position + Vector3(0.1, 0.95, 0), 46.0)
	await _wait(20)
	wb.make(Game, PinCard.pinned_index("copper_axe"), 1)
	var show: CraftShow = null
	for c in wb.get_children():
		if c is CraftShow:
			show = c
	show.set_process(false)
	var per := CraftShow.FINE_STRIKE
	show.step(CraftShow.FLY + per * 0.45)
	await _now("gs_ring.png")
	show.step(per * 0.5)
	await _now("gs_close.png")
	await _tap_key(KEY_E)   # real key press, graded at the show's clock
	print("grade 1: ", show.grades)
	show.step(0.07)
	await _now("gs_perfect.png")
	for k in 2:
		show.step(CraftShow.FLY + per * (k + 2) - show.t - 0.01)
		await _tap_key(KEY_E)
		show.step(0.03)
	print("grades: ", show.grades, " struck ", show.struck)
	_free_cam(wb.global_position + Vector3(1.4, 2.1, 2.3), wb.global_position + Vector3(0.0, 1.45, 0), 46.0)
	show.step(CraftShow.duration(true) - show.t + 0.01)
	print("stars ", show.stars, " marked ", show.marked, " best ", Game.craft_stars)
	await _wait(2)
	await _now("gs_mark.png")
	for i in 25:
		await get_tree().physics_frame
	await _now("gs_saved.png")
	print("planks ", Game.count("plank"))


## Run 81: open the Pattern Book with real key presses, pin, make, watch the bench, notch a tree.
func _book_play(p: Player) -> void:
	for pair in [["wood", 14], ["plank", 8], ["stone", 6], ["copper_ingot", 1], ["hay", 7]]:
		Game.add_item(pair[0], pair[1])
	var hud := get_tree().get_first_node_in_group("hud")
	hud.set_help_visible(false)
	var book := get_tree().get_first_node_in_group("pattern_book") as PatternBook
	var wb := main.get_node("Workbench") as Station
	p._model.rotation.y = PI   # facing the bench
	await _view(p, 0.42, Vector3(3.6, 0.15, 7.15), 0.5, -0.5, 4.0, "b1_bench.png")
	for i in 10:
		await get_tree().physics_frame
	await _wait(5)
	print("prompt: ", wb.get_prompt(Game))
	await _tap_key(KEY_E)
	print("book open after [E]: ", book.is_open, " ready listed: ", BookRules.listing(Game, "All", true).size())
	await _now("b1_book.png")
	await _tap_key(KEY_D)
	await _tap_key(KEY_D)
	print("chapter: ", book.chapter, " selected ", GameState.RECIPES[book.selected]["id"])
	await _now("b1_tools.png")
	book.select(PinCard.pinned_index("copper_axe"))
	await _tap_key(KEY_Q)
	await _now("b1_holo.png")
	await _tap_key(KEY_ESCAPE)
	print("open after Esc: ", book.is_open, " pinned: ", Game.pinned_recipe)
	await _wait(10)
	await _now("b1_pin.png")
	await _tap_key(KEY_E)
	book.set_chapter("Build")
	book.select(PinCard.pinned_index("wood_chair"))
	await _wait(8)
	await _now("b1_chair.png")
	book.set_chapter("Basics")
	book.select(0)
	var before := Game.count("plank")
	book.close()
	var player_cam := get_viewport().get_camera_3d()
	_free_cam(wb.global_position + Vector3(2.6, 2.3, 3.0), wb.global_position + Vector3(0, 0.95, 0), 48.0)
	await _wait(30)
	wb.make(Game, 0, 1)
	var show: CraftShow = null
	for c in wb.get_children():
		if c is CraftShow:
			show = c
	show.set_process(false)
	show.step(CraftShow.FLY * 0.6)
	await _now("b1_fly.png")
	show.step(CraftShow.FLY * 0.4 + CraftShow.STRIKE * 0.65)
	await _now("b1_raise.png")
	show.step(CraftShow.STRIKE * 1.36)
	await _now("b1_strike.png")
	show.step(CraftShow.duration())
	for i in 8:
		await get_tree().physics_frame
	await _now("b1_pop.png")
	for i in 150:
		await get_tree().physics_frame
	print("planks before ", before, " after ", Game.count("plank"))
	player_cam.make_current()
	# Tree notch.
	Game.current_tool = GameState.Tool.AXE
	var tree := _near_tree(p.global_position)
	var at := tree.global_position
	p.global_position = at + Vector3(0, 0.2, 1.4)
	for i in 10:
		await get_tree().physics_frame
	_free_cam(at + Vector3(1.3, 1.3, 2.3), at + Vector3(0, 0.55, 0), 48.0)
	tree.interact(Game)
	await _wait(25)
	await _now("b1_notch1.png")
	tree.interact(Game)
	await _wait(25)
	await _now("b1_notch2.png")
	# A one-off tool rises off the bench instead of popping out.
	Game.add_item("copper_ingot", 3)
	p.global_position = Vector3(3.4, 0.2, 7.2)
	_free_cam(wb.global_position + Vector3(2.4, 2.2, 3.0), wb.global_position + Vector3(0, 1.3, 0), 48.0)
	wb.make(Game, PinCard.pinned_index("copper_axe"), 1)
	for c in wb.get_children():
		if c is CraftShow:
			show = c
	show.set_process(false)
	show.step(CraftShow.duration(show.fine) + 0.01)
	await _wait(3)
	await _now("b1_trophy.png")
	print("pin after making it: '", Game.pinned_recipe, "' axes ", Game.count("copper_axe"))


## Run 81: the deepening axe notch, with the farmer out of the way.
func _notch_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	Game.current_tool = GameState.Tool.AXE
	var tree := _near_tree(Vector3(4, 0, -6))
	var at := tree.global_position
	p.global_position = at + Vector3(0, 0.2, 1.4)
	for i in 10:
		await get_tree().physics_frame
	tree.interact(Game)
	p.global_position = at + Vector3(0, 0.2, 9.0)
	p.set_model_shown(false)
	_free_cam(at + Vector3(0.9, 1.35, 3.0), at + Vector3(0, 0.55, 0), 45.0)
	await _wait(40)
	await _now("b2_notch1.png")
	tree.interact(Game)
	await _wait(40)
	await _now("b2_notch2.png")
	p.global_position = at + Vector3(0, 0.2, 1.5)
	p.set_model_shown(true)
	p._model.rotation.y = PI
	p._yaw = -0.25
	p._pitch = -0.22
	p._zoom = 3.4
	p._pivot.global_position = p.global_position + Vector3(0, 1.4, 0)
	get_viewport().get_camera_3d().current = false
	p.find_children("*", "Camera3D", true, false)[0].make_current()
	await _wait(40)
	await _now("b2_play.png")
	p.global_position = at + Vector3(0, 0.2, 9.0)
	print("tree ", tree.name, " size ", tree._size, " variant ", tree._variant)
	tree.interact(Game)
	_free_cam(at + Vector3(7.0, 3.0, 3.0), at + Vector3(0, 1.4, -1.0), 55.0)
	await _wait(6)
	await _now("b2_fall.png")


## Gran's Bone-Shaker: before/after by the workbench, the rider close up, a wheelie, a ramp, night.
func _bike_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	var bike := main.get_node("Bicycle") as Bicycle
	Game.time_of_day = 0.42
	p.global_position = Vector3(-30, 0.2, 20)
	var cam := _free_cam(Vector3(6.0, 1.5, 2.2), Vector3(4.6, 0.5, 4.0), 55.0)
	await _wait(30)
	await _now("v1_before.png")
	for id in [Bicycle.ID, Bicycle.BASKET, Bicycle.CARD, Bicycle.WINGS]:
		Game.add_item(id, 1)
	await _wait(40)
	await _now("v1_parked.png")
	# riding along the open meadow
	bike.park(Vector3(4.0, 0.0, -2.0), PI * 0.5)
	p.global_position = Vector3(4.0, 0.1, -1.2)
	await _wait(10)
	p.mount_bike(bike)
	cam.current = true
	p.bike_scripted = {"pedal": 1.0}
	for i in 45:
		await get_tree().physics_frame
	var at := p.global_position
	cam.look_at_from_position(at + Vector3(0.7, 1.0, 2.1), at + Vector3(0.1, 0.65, 0))
	await _now("v1_side.png")
	Engine.time_scale = 1.0
	Engine.time_scale = 0.02
	await get_tree().process_frame
	at = p.global_position
	cam.look_at_from_position(at + Vector3(2.0, 1.4, 1.2), at + Vector3(0.0, 0.65, 0))
	await _now("v1_front.png")
	Engine.time_scale = 1.0
	p.bike_scripted = {"pedal": 0.0, "wheelie": true}
	for i in 30:
		await get_tree().physics_frame
	Engine.time_scale = 0.02
	await get_tree().process_frame
	at = p.global_position
	cam.look_at_from_position(at + Vector3(0.9, 1.0, 2.5), at + Vector3(0, 0.75, 0))
	await _now("v1_wheelie.png")
	Engine.time_scale = 1.0
	print("wheelie angle ", p.wheelie.get("angle", 0.0), " speed ", p.bike_speed, " on bike ", p.bike != null)
	p.leave_bike()
	# a kicker ramp
	var ramp := BuildPiece.new()
	ramp.piece_id = "kicker_ramp"
	ramp.position = Vector3(16.0, 0.0, -2.0)
	ramp.rot = 1
	main.add_child(ramp)
	bike.park(Vector3(4.0, 0.0, -2.0), PI * 0.5)
	p.global_position = Vector3(4.0, 0.1, -1.2)
	await _wait(60)
	p.stamina = FX.STAMINA_MAX
	p.mount_bike(bike)
	cam.current = true
	cam.look_at_from_position(Vector3(18.0, 1.5, -7.0), Vector3(18.0, 0.9, -2.0))
	p.bike_scripted = {"pedal": 1.0, "sprint": true}
	var peak := 0.0
	var shot := false
	for i in 150:
		await get_tree().physics_frame
		if p.bike == null:
			break
		peak = maxf(peak, p.global_position.y)
		if not shot and p.global_position.x > 18.0 and not p.is_on_floor():
			shot = true
			Engine.time_scale = 0.02
			await _now("v1_ramp.png")
			Engine.time_scale = 1.0
	print("ramp peak y ", peak, " end ", p.global_position, " speed ", p.bike_speed, " best air ", bike.best_air, " on bike ", p.bike != null)
	if p.bike != null:
		p.leave_bike()
	ramp.queue_free()
	# night run down the road, seen by the game camera
	Game.time_of_day = 0.92
	bike.park(Vector3(-18.0, 0.0, 15.0), PI * 0.5)
	p.global_position = Vector3(-18.0, 0.1, 15.8)
	await _wait(20)
	p.mount_bike(bike)
	p.camera.current = true
	p.stamina = FX.STAMINA_MAX
	p.bike_scripted = {"pedal": 1.0, "sprint": true}
	for i in 100:
		await get_tree().physics_frame
	await _now("v1_night.png")
	Game.time_of_day = 0.45
	p.bike_scripted = {"pedal": 1.0, "sprint": true, "steer": 0.5}
	for i in 30:
		await get_tree().physics_frame
	await _now("v1_ride.png")
	print("road speed ", p.bike_speed, " on bike ", p.bike != null)


## Draw-call budget probe: the same five views every run, so the numbers compare.
func _perf_probe(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	p.global_position = Vector3(0, 0.2, 14)
	var views := {
		"farm": [Vector3(0, 6, 22), Vector3(0, 0.5, 0)],
		"town": [Vector3(-8, 5, 20), Vector3(24, 1, 10)],
		"west": [Vector3(2, 8, 6), Vector3(-30, 0, 0)],
		"north": [Vector3(0, 8, -2), Vector3(0, 0, -40)],
		"high": [Vector3(20, 30, 30), Vector3(0, 0, -5)],
	}
	var cam := _free_cam(Vector3(0, 6, 22), Vector3.ZERO)
	for key in views:
		cam.look_at_from_position(views[key][0], views[key][1])
		await _wait(12)
		await RenderingServer.frame_post_draw
		print("PERF %s draws=%d prims=%d objects=%d" % [key,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png(out_dir.path_join("pf_%s.png" % key))


## Gran's hearth: a smoky cottage, the same room with a chimney, the plume, and the paint job.
func _hearth_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	var bw := main.get_node("BuildWorld") as BuildWorld
	var base := Vector3(main.COTTAGE.x * 2.0, 0.0, main.COTTAGE.y * 2.0)
	p.global_position = base + Vector3(1.0, 0.2, 9.0)
	var cam := _free_cam(base + Vector3(7.0, 4.5, 10.0), base + Vector3(1.0, 1.5, 1.0), 55.0)
	await _wait(20)
	await _now("h1_before.png")
	main.build_test_cottage()
	await _wait(80)
	await _now("h1_bare.png")
	var smoke := bw.get_node("HearthSmoke") as HearthSmoke
	# indoors, the game camera, smoke banking up
	p.global_position = base + Vector3(1.1, 0.3, 1.6)
	p._model.rotation.y = PI * 1.2
	p._yaw = 0.25
	p._pitch = -0.55
	p._zoom = 4.2
	cam.current = false
	p.camera.current = true
	for i in 90:
		smoke.tick(0.25, p)
	await _wait(40)
	await _now("h1_smoky.png")
	print("smoke level ", smoke.rooms.values()[0]["level"], " cells ", smoke.rooms.values()[0]["cells"].size(), " leak ", smoke.rooms.values()[0]["leak"])
	Game.add_item("chimney", 1)
	var a := BuildWorld.aim("chimney", base + Vector3(0, 0, 2.4), PI, 0, 0, BuildWorld.grid_items(Game.built))
	print("chimney aim ", a, " placed ", bw.place("chimney", a["pos"], a["r"], Game, a["level"]))
	for i in 30:
		smoke.tick(0.25, p)
	await _wait(40)
	await _now("h1_cleared.png")
	p.global_position = base + Vector3(1.0, 0.2, 9.0)
	cam.current = true
	await _wait(200)
	await _now("h1_plume.png")
	# paint: red walls, white window and door, blue roof
	for d in Game.built.duplicate():
		var id := str(d["id"])
		var paint := ""
		if id in ["wood_wall", "wood_window", "wood_door"]:
			paint = "paint_red"
		elif id == "wood_roof":
			paint = "paint_blue"
		if paint != "":
			Game.add_item(paint, 1)
			var key := BuildWorld.key_for(id, Vector3(d["x"], 0, d["z"]), int(d["r"]), int(d.get("l", BuildWorld.default_level(id))))
			bw.paint(key, paint, Game)
	await _wait(5)
	await _now("h1_brushing.png")
	print("painted ", Game.built.filter(func(d): return d.has("p")).map(func(d): return [d["id"], d["x"], d["z"], d["p"]]))
	print("roofs ", bw.pieces.values().filter(func(q): return q.piece_id == "wood_roof").map(func(q): return [q.position, q.paint_id, q.roof_shape]))
	await _wait(60)
	await _now("h1_painted.png")
	cam.look_at_from_position(base + Vector3(-5.5, 3.2, 7.0), base + Vector3(1.0, 1.7, 1.0))
	await _wait(20)
	await _now("h1_painted2.png")
	# down the chimney
	var ck: String = smoke.plumes.keys()[0]
	p.global_position = smoke.pot_of(ck) + Vector3(0, 0.1, 0)
	await _wait(30)
	p.camera.current = true
	p._yaw = 0.1
	p._pitch = -0.5
	p._zoom = 3.6
	await _wait(30)
	await _now("h1_sooty.png")
	print("sooty ", smoke.sooty)
	Game.current_tool = GameState.Tool.BUILD
	Game.add_item("paint_green", 4)
	bw.hold("paint_green")
	p.global_position = base + Vector3(2.0, 0.2, 5.5)
	p._model.rotation.y = PI
	p._yaw = 0.0
	p._pitch = -0.2
	await _wait(40)
	await _now("h1_brushmode.png")


func _cosy_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.80
	main._playtest_cosy()
	var base := Vector3(main.COTTAGE.x * 2.0, 0.0, main.COTTAGE.y * 2.0)
	var bw := main.get_node("BuildWorld") as BuildWorld
	var smoke := bw.get_node("HearthSmoke") as HearthSmoke
	p.global_position = base + Vector3(1.4, 0.3, 1.9)
	p._model.rotation.y = PI * 1.1
	p._yaw = 0.35
	p._pitch = -0.5
	p._zoom = 4.2
	for i in 12:
		smoke.tick(0.25, p)
	await _wait(60)
	await _now("c1_room.png")
	for i in 60:
		smoke.tick(0.25, p)
	await _wait(30)
	await _now("c1_cosy.png")
	print("buffs ", Game.buffs, " comfort ", smoke.cosy_comfort)
	for q in bw.pieces.values():
		if q.piece_id in ["wood_roof", "wood_wall", "wood_window", "wood_door"]:
			q.visible = false
	var cam := _free_cam(base + Vector3(2.6, 3.4, 5.2), base + Vector3(1.0, 0.3, 1.0), 60.0)
	p.camera.current = false
	cam.current = true
	await _wait(30)
	await _now("c1_cutaway.png")
	cam.look_at_from_position(base + Vector3(2.6, 1.3, 4.0), base + Vector3(1.0, 0.0, 1.2))
	await _wait(30)
	await _now("c1_rug.png")
	# Run 89: feed her a minnow, then the morning-after present on the rug.
	var cat := smoke.cats.values()[0] as HearthCat if not smoke.cats.is_empty() else null
	if cat != null:
		# Run 90: a filled Cat Bowl beside the rug; she gets up, trots over and eats on her own.
		Game.cat_fed_day = -1
		Game.cat_food = ""
		var bowl := CatBowlSpot.new()
		main.add_child(bowl)
		bowl.global_position = cat.global_position + Vector3(1.1, -0.1, 0.7)
		Game.add_item("cat_treat", 1)
		bowl.interact(Game)
		cam.look_at_from_position(bowl.global_position + Vector3(0.6, 1.5, 2.0), bowl.global_position + Vector3(-0.4, 0, 0))
		await _wait(10)
		await _now("c1_bowl.png")
		for i in 240:
			await _wait(1)
			if cat.eat_t > 0.0:
				break
		await _wait(15)
		await _now("c1_bowl_eat.png")
		print("bowl eaten: ", bowl.food == "", " fed day ", Game.cat_fed_day, " food ", Game.cat_food)
		cat.eat_t = 0.0
		Game.cat_fed_day = -1
		Game.cat_food = ""
		cam.look_at_from_position(cat.global_position + Vector3(1.2, 1.6, 1.8), cat.global_position)
		Game.add_item("minnow", 1)
		cat.interact(Game)
		await _wait(25)
		await _now("c1_eat.png")
		Game.day += 1
		cat._deliver_gift()
		cam.look_at_from_position(cat.global_position + Vector3(1.2, 1.6, 1.8), cat.global_position)
		await _wait(50)
		await _now("c1_gift.png")
		Game.day -= 1


## Run 86: the rock-break shock ring and loot tally, a few frames after the last blow.
func _ring_shots(p: Player) -> void:
	var hud: Hud = main.get_children().filter(func(n): return n is Hud)[0]
	hud.set_help_visible(false)
	Game.time_of_day = 0.42
	var rock: MineRock = main.get_node("Rocks/Rock_00")
	var at := rock.global_position
	p.global_position = at + Vector3(2.0, 0.3, 3.0)
	p.visible = false
	var cam := _free_cam(at + Vector3(0.5, 7.0, 6.5), at + Vector3(0, 0.3, 0), 60.0)
	await _wait(20)
	for i in 8:
		if rock.broken:
			break
		rock.strike(Game, Vector3(0, 0, 1), 0.5)
	await _wait(6)
	await _shot("rg_ring.png")


## Run 92: a Compost Bin with worms poking out, then dig them out and watch them crawl off.
func _worm_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.45
	var at := p.global_position + Vector3(2.5, 0, 2.5)
	at.y = Critter.ground_y(at.x, at.z)
	print("worm bin at ", at)
	var bin := CompostBinSpot.new()
	main.add_child(bin)
	bin.global_position = at
	bin.set_contents(3, 1, 4)
	p.global_position = at + Vector3(9.0, 0.3, 0)
	var cam := _free_cam(at + Vector3(-0.7, 1.75, 0.9), at + Vector3(0, 0.8, 0), 45.0)
	await _wait(20)
	await _now("wm_bin.png")
	bin.interact(Game)
	await _wait(80)
	cam.queue_free()
	cam = _free_cam(at + Vector3(0.3, 3.4, 1.4), at + Vector3(0, 0.1, 0.2), 60.0)
	await _wait(5)
	await _now("wm_crawl.png")
	var n := 0
	for w in get_tree().get_nodes_in_group("pickup"):
		if w is WoodLog and w.item_id == "worm":
			n += 1
			print("worm at ", w.global_position, " mat ", w._worm_mat != null)
	print("worms loose: ", n)
	await _wait(120)
	await _now("wm_crawl2.png")


## Run 94: Gran's Worm Fiddle humming, a robin perched on the stob, a robin making off with a worm.
func _fiddle_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	Game.ground_wet = 0.0
	var at := Vector3(-30.0, 0, -8.0)
	at.y = Critter.ground_y(at.x, at.z)
	var f := WormFiddleSpot.new()
	main.add_child(f)
	f.global_position = at
	p.global_position = at + Vector3(0.0, 0.3, 1.3)
	p._model.rotation.y = PI
	var cam := _free_cam(at + Vector3(1.6, 1.5, 2.2), at + Vector3(0, 0.6, 0), 50.0)
	await _wait(10)
	await _now("fr_idle.png")
	f.interact(Game)
	for k in 3:
		f._beat_t = WormFiddleSpot.BEAT * (k + 1)
		f.interact(Game)
	await _wait(3)
	await _now("fr_hum.png")
	cam.queue_free()
	var rw := main.get_children().filter(func(n): return n is RobinWatch)[0] as RobinWatch
	var rp := rw.send(Robin.perch_point(f), f)
	rp._t = 1.0
	rp.global_position = Robin.perch_point(f)
	rp.state = Robin.State.PERCH
	rp._flap = 0.0
	cam = _free_cam(at + Vector3(0.55, 1.05, 0.75), at + Vector3(0, 0.88, 0), 40.0)
	await _wait(20)
	await _now("fr_perch.png")
	cam.queue_free()
	rp.queue_free()
	# A robin on the grass with a worm in her beak.
	var g2 := at + Vector3(2.5, 0, 0.0)
	g2.y = Critter.ground_y(g2.x, g2.z)
	var r2 := Robin.new()
	main.add_child(r2)
	r2.global_position = g2
	r2.state = Robin.State.PERCH
	r2.set_process(false)
	r2.carrying = true
	r2._beak_worm.visible = true
	r2.rotation.y = 2.4
	r2._animate(0.016)
	var w := Boulder.spawn_ore(main, Game, "worm", g2 + Vector3(0.4, 0.05, 0.3), Vector3.ZERO)
	w.freeze = true
	cam = _free_cam(g2 + Vector3(0.2, 0.9, -1.2), g2 + Vector3(0, 0.15, 0), 40.0)
	await _wait(20)
	await _now("fr_ground.png")
	cam.queue_free()
	p.visible = true


## Run 95: Robin's Bird Table, the robin eating there with song notes, your friend robin on
## your shoulder, and bringing a worm to your boots.
func _robin_friend_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.42
	Game.robin_hearts = 3
	Game.robin_fed_day = -1
	var rw := main.get_children().filter(func(n): return n is RobinWatch)[0] as RobinWatch
	rw.set_process(false)
	var at := Vector3(-30.0, 0, -8.0)
	at.y = Critter.ground_y(at.x, at.z)
	var bt := BirdTableSpot.new()
	main.add_child(bt)
	bt.global_position = at
	bt.set_food("worm")
	p.global_position = at + Vector3(-1.6, 0.3, 0.0)
	var cam := _free_cam(at + Vector3(1.4, 1.9, 1.9), at + Vector3(0, 1.0, 0), 45.0)
	await _wait(10)
	await _now("rb_table.png")
	var rb := rw.send(bt.perch_point(), null)
	rb.table = bt
	rb._t = 1.0
	rb.global_position = bt.perch_point()
	rb.state = Robin.State.TABLE
	rb._wait = 1.0
	rb._flap = 0.0
	cam.queue_free()
	cam = _free_cam(at + Vector3(0.7, 1.55, 1.0), at + Vector3(0, 1.15, 0), 40.0)
	await _wait(8)
	await _now("rb_peck.png")
	rb._wait = 0.0
	await _wait(14)
	await _now("rb_eat.png")
	print("robin hearts ", Game.robin_hearts, " state ", rb.state, " friend ", rb.friend)
	cam.queue_free()
	# Friend robin on the farmer's shoulder.
	await _wait(60)
	p.velocity = Vector3.ZERO
	p._model.rotation.y = 0.6
	rb.global_position = p.shoulder_point()
	rb.state = Robin.State.SHOULDER
	rb._flap = 0.0
	rb._sing_cd = 0.4
	var sh := p.shoulder_point()
	cam = _free_cam(sh + Vector3(1.3, 0.35, 1.6), sh + Vector3(0, -0.15, 0), 45.0)
	await _wait(30)
	var sn := SongNotes.sing(main, rb.global_position + Vector3(0.0, 0.2, 0.0), 4)
	await _wait(4)
	await _now("rb_shoulder.png")
	print("shoulder ", sh, " robin ", rb.global_position, " player ", p.global_position, " state ", rb.state)
	cam.queue_free()
	# Bringing a worm to your boots.
	rb.state = Robin.State.BRING
	rb.carrying = true
	rb._beak_worm.visible = true
	var g2 := p.global_position + Vector3(1.6, 0, 0.6)
	g2.y = Critter.ground_y(g2.x, g2.z)
	rb.global_position = g2
	rb._t = 1.0
	rb._wait = 5.0
	rb.rotation.y = -1.3
	cam = _free_cam(g2 + Vector3(0.9, 0.8, 1.5), g2 + Vector3(-0.4, 0.3, 0), 45.0)
	await _wait(20)
	await _now("rb_bring.png")
	cam.queue_free()


## Run 93: thump wet grass to charm worms up; a deluxe bin; the worm on the hook mid-cast.
func _charm_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.45
	Game.ground_wet = 1.0
	var wc := get_tree().get_first_node_in_group("worm_charm") as WormCharm
	var at := Vector3(-40.0, 0, -6.0)
	for i in 30:
		if wc._here_ok(at):
			break
		at += Vector3(1.5, 0, -1.0)
	at.y = Critter.ground_y(at.x, at.z)
	print("charm at ", at, " ok ", wc._here_ok(at))
	p.global_position = at + Vector3(0, 0.3, 0)
	var cam := _free_cam(at + Vector3(0.5, 5.0, 5.0), at + Vector3(0, 0.0, 0.5), 55.0)
	await _wait(10)
	wc.landed(at, 6.0)
	await _wait(4)
	await _now("wc_thump.png")
	wc.since_thump = 0.5
	wc.landed(at, 6.0)
	wc.since_thump = 0.5
	p.visible = false
	wc.landed(at, 8.0)
	await _wait(10)
	await _now("wc_burst.png")
	await _wait(50)
	await _now("wc_worms.png")
	cam.queue_free()
	# Deluxe bin with six worms showing.
	var bat := at + Vector3(-4.0, 0, 0)
	bat.y = Critter.ground_y(bat.x, bat.z)
	var bin := CompostBinSpot.new()
	main.add_child(bin)
	bin.global_position = bat
	bin.set_deluxe(true)
	bin.set_contents(4, 1, 8)
	cam = _free_cam(bat + Vector3(-0.8, 1.7, 1.1), bat + Vector3(0, 0.7, 0), 45.0)
	await _wait(10)
	await _now("wc_deluxe.png")
	cam.queue_free()
	# Baited float hanging in the air so the hook and worm read.
	var fs := FishingSpot.new()
	main.add_child(fs)
	Game.add_item("worm", 1)
	fs.worm_bait = true
	fs._build_visuals()
	fs.phase = FishingSpot.Phase.LINE
	fs.bobber_pos = Vector2(bat.x + 4.0, bat.z + 4.0)
	fs._update_visuals(0.016)
	fs.set_process(false)
	fs._bobber.global_position = bat + Vector3(4.0, 1.2, 4.0)
	fs._line.visible = false
	cam = _free_cam(bat + Vector3(4.5, 1.1, 4.8), bat + Vector3(4.0, 0.95, 4.0), 40.0)
	await _wait(6)
	await _now("wc_hook.png")


## Run 89: fell a tree, then look at the leaf litter it leaves, and scuff through it.
func _litter_shots(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.45
	var tree: ChoppableTree = main.get_node("Trees/Tree_00")
	var at := tree.global_position
	var dir := Vector3(1, 0, 0)
	p.global_position = at - dir * 3.0 + Vector3(0, 0.3, 0)
	tree._fall(Game, dir)
	await _wait(150)
	var cam := _free_cam(at + Vector3(-1.5, 4.5, 5.5), at + dir * 3.5, 60.0)
	await _wait(10)
	await _now("lf_litter.png")
	p.global_position = at + dir * 4.0 + Vector3(0, 0.3, 0)
	await _wait(3)
	for i in 20:
		p.global_position += Vector3(0, 0, 0.15)
		await _wait(1)
	await _now("lf_kick.png")
	# Run 90: scoop the leaves into compost; mid-swirl, then the compost pops out.
	var lit: LeafLitter = null
	for n in get_tree().get_nodes_in_group("leaf_litter"):
		lit = n
	if lit != null:
		print("litter drift check: age ", lit._age)
		p.global_position = at + dir * 3.0 + Vector3(0, 0.3, 6.0)   # out of magnet reach of the heap
		lit.start_gather(at + dir * 3.0, true)
		await _wait(3)
		await _now("lf_scoop.png")
		await _wait(25)
		await _now("lf_compost.png")
		# Run 91: the heap is now a leaf pile. Look at it, dive in from above, fork it into a bin.
		var pile: LeafPile = null
		for n in get_tree().get_nodes_in_group("leaf_pile"):
			pile = n
		if pile != null:
			var pc := pile.global_position
			cam.queue_free()
			cam = _free_cam(pc + Vector3(0.4, 3.6, 1.6), pc + Vector3(0, 0.3, 0), 60.0)
			await _wait(10)
			await _now("lf_pile.png")
			var bin := CompostBinSpot.new()
			main.add_child(bin)
			bin.global_position = pc + Vector3(2.4, 0, -0.6)
			p.global_position = pc + Vector3(0, 3.2, 0)
			p.velocity = Vector3.ZERO
			for i in 40:
				await _wait(1)
				if p.is_on_floor():
					break
			await _wait(1)
			await _now("lf_dive.png")
			print("pile dived: ", pile.dived, " fluff ", pile.fluff)
			await _wait(40)
			p.global_position = pc + Vector3(-1.2, 0.3, 1.0)
			pile.interact(Game)
			await _wait(6)
			await _now("lf_fork.png")
			await _wait(30)
			bin.on_new_day(Game)
			print("bin after night: raw ", bin.raw, " mould ", bin.mould)
			cam.queue_free()
			cam = _free_cam(bin.global_position + Vector3(-1.6, 1.6, 1.8), bin.global_position + Vector3(0, 0.6, 0), 55.0)
			await _wait(40)
			await _now("lf_bin.png")


## Run 96: a felled trunk and a boulder on the Tow Chain behind the car, driven by script.
func _tow_play(p: Player) -> void:
	main.get_children().filter(func(n): return n is Hud)[0].set_help_visible(false)
	Game.time_of_day = 0.4
	Game.add_item("tow_chain", 1)
	var at := Sawmill.SPOT + Vector3(16.0, 0.0, 5.0)
	at.y = Terrain.height_at(at.x, at.z)
	var t := FelledTrunk.new()
	t.setup(at, Vector3(0, 0, 1), 3, Game)
	main.add_child(t)
	Game.car_owned = true
	Game.car_pos = [at.x - 4.5, 0.0, at.z + 1.5, -PI * 0.5]
	main._spawn_player_car()
	await _wait(10)
	var car := get_tree().get_first_node_in_group("car") as Car
	car.install_part("spring_hitch")
	await _wait(30)
	print("hook trunk: ", t.hook_car(car), " car=", car.global_position, " trunk=", t.body.global_position)
	var cam := _free_cam(at + Vector3(-1.0, 3.2, -6.5), at + Vector3(-2.5, 0.4, 1.0), 55.0)
	await _wait(20)
	await _now("tw_hooked.png")
	p.enter_car(car)
	Input.action_press("move_forward")
	var time := 0.0
	var shot := 0
	while time < 5.0:
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
		var c := car.global_position
		cam.global_position = c + Vector3(4.0, 7.5, -7.0)
		cam.look_at(c + Vector3(4.0, 0.3, 0))
		if (shot == 0 and time > 1.2) or (shot == 1 and time > 3.0):
			print("t=%.1f car=%s v=%.1f trunk=%s towed=%s" % [time, c, car.speed, t.body.global_position, t.tow_car != null])
			await _now("tw_drag%d.png" % shot)
			shot += 1
	Input.action_release("move_forward")
	print("after drive: car=%s trunk=%s towed=%s" % [car.global_position, t.body.global_position, t.tow_car != null])
	# A boulder next.
	t.unhook_car()
	await _wait(10)
	p.exit_car()
	await _wait(5)
	car.global_position = Vector3(at.x - 6.0, Terrain.height_at(at.x - 6.0, at.z - 8.0) + 0.1, at.z - 8.0)
	car.heading = -PI * 0.5
	car.rotation.y = car.heading
	car.speed = 0.0
	await _wait(10)
	p.enter_car(car)
	var b := Boulder.new()
	b.game = Game
	main.add_child(b)
	b.home = car.global_position
	var bp := car.global_position + Vector3(4.5, 0.0, 0.8)
	b.global_position = Vector3(bp.x, Terrain.height_at(bp.x, bp.z) + Boulder.RADIUS + 0.05, bp.z)
	await _wait(10)
	print("hook boulder: ", b.hook_car(car))
	Input.action_press("move_forward")
	time = 0.0
	while time < 2.2:
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
		var c := car.global_position
		cam.global_position = c + Vector3(5.0, 5.0, -7.0)
		cam.look_at(c + Vector3(4.0, 0.3, 0))
	await _now("tw_boulder.png")
	Input.action_release("move_forward")
	print("boulder=%s towed=%s" % [b.global_position, b.tow_car != null])
	cam.global_position = car.hitch_pos() + Vector3(1.6, 1.2, -1.8)
	cam.look_at(car.hitch_pos() + Vector3(1.2, -0.2, 0))
	await _wait(20)
	await _now("tw_hitch.png")


func _ostrich_shots(p: Player) -> void:
	get_tree().get_first_node_in_group("hud").set_help_visible(false)
	Game.time_of_day = 0.42
	var bird := get_tree().get_first_node_in_group("flock_ostrich") as Critter
	var spot := JumpCourse.SPOT
	p.global_position = spot + Vector3(-9.0, 0.5, 7.0)
	bird.global_position = spot + Vector3(-5.0, 0.0, 4.0)
	bird.home = bird.position
	bird.rotation.y = 0.9
	bird.set_process(false)
	_free_cam(bird.position + Vector3(2.6, 1.6, 2.2), bird.position + Vector3(0, 1.05, 0), 46.0)
	await _wait(30)
	await _now("os_bird.png")
	_free_cam(bird.position + Vector3(3.0, 1.3, -1.0), bird.position + Vector3(0, 1.05, 0), 46.0)
	await _wait(10)
	await _now("os_side.png")
	_free_cam(spot + Vector3(-6.0, 9.0, 16.0), spot + Vector3(12.0, 0.0, 0), 55.0)
	await _wait(10)
	await _now("os_course.png")
	bird.set_process(true)
	bird.befriend(Game)
	Game.add_item("saddle", 1)
	p.global_position = bird.position
	for i in 5:
		await get_tree().physics_frame
	p.mount_critter(bird)
	p.global_position = spot + Vector3(-11.0, 0.3, 0.0)
	p._model.rotation.y = PI * 0.5
	for i in 6:
		await get_tree().physics_frame
	_free_cam(p.global_position + Vector3(2.5, 2.0, 3.6), p.global_position + Vector3(0, 1.4, 0), 48.0)
	await _wait(8)
	await _now("os_ridden.png")
	# Gallop at the first fence with real keys held, jumping on the mark.
	var cam := get_viewport().get_camera_3d()
	p._yaw = -PI * 0.5
	Input.action_press("move_forward")
	Input.action_press("sprint")
	var jumped := false
	var shots := 0
	var h: HurdleSpot = get_tree().get_first_node_in_group("jump_course").fences[0]
	for i in 240:
		await get_tree().physics_frame
		var dist := h.global_position.x - p.global_position.x
		var ideal := JumpRules.ideal_takeoff(p.velocity.x, Critter.mount_jump(bird.kind), p.gravity)
		cam.global_position = p.global_position + Vector3(1.0, 2.2, 7.5)
		cam.look_at(p.global_position + Vector3(1.5, 1.2, 0))
		if jumped and shots >= 1 and p.velocity.y < 0.0:
			Input.action_release("jump")   # a plain leap, no flutter
		if not jumped and dist <= ideal + 3.0 and shots == 0:
			shots = 1
			cam.global_position = p.global_position + Vector3(-3.5, 4.2, 4.5)
			cam.look_at(p.global_position + Vector3(4.0, 0.0, 0))
			await _wait(2)
			await _now("os_mark.png")
		if not jumped and dist <= ideal + 0.1:
			Input.action_press("jump")
			jumped = true
			print("jump at ", dist, " ideal ", ideal, " speed ", p.velocity.x)
		elif jumped and shots == 1 and dist < 0.6:
			shots = 2
			print("over: feet ", p.global_position.y - h.global_position.y, " takeoff grade ", p.last_takeoff)
			await _now("os_leap.png")
		elif jumped and shots == 2 and p.is_on_floor():
			shots = 3
			Input.action_release("jump")
			await _now("os_land.png")
			break
	print("fence result: ", h.last_result, " combo ", p.hurdle_combo)
	Input.action_release("jump")
	# Keep going without jumping: the next fence takes the rails with it.
	var h2: HurdleSpot = get_tree().get_first_node_in_group("jump_course").fences[1]
	for i in 200:
		await get_tree().physics_frame
		cam.global_position = h2.global_position + Vector3(-1.0, 2.6, 6.5)
		cam.look_at(h2.global_position + Vector3(1.0, 0.8, 0))
		if h2.last_result != "":
			for k in 14:
				await get_tree().physics_frame
			await _now("os_clonk.png")
			break
	print("second fence: ", h2.last_result, " down ", h2.down.size())
	Input.action_release("move_forward")
	Input.action_release("sprint")


## Run 99: the log cleaving in two, and Gran's Woodpile green, seasoned and clattered.
func _water_cart_shots(p: Player) -> void:
	get_tree().get_first_node_in_group("hud").set_help_visible(false)
	Game.time_of_day = 0.45
	for c in main.find_children("*", "", true, false):
		if c is Critter:
			c.visible = false
	main._playtest_watercart()
	var cart := main.get_node("WaterCart") as WaterCart
	cart.scale = Vector3.ONE
	p.global_position = Vector3(0.0, 1.0, 8.4)
	_free_cam(Vector3(3.2, 2.6, 9.6), Vector3(0.0, 0.5, 6.4), 45.0)
	await _wait(30)
	cart.scale = Vector3.ONE
	await _now("cw_parked.png")
	p.grab_barrow(cart)
	_free_cam(Vector3(4.2, 4.6, 7.4), Vector3(-0.4, 0.2, 1.2), 50.0)
	Input.action_press("move_forward")
	p._yaw = 0.0
	await _wait(14)
	await _now("cw_spray.png")
	print("cart at ", cart.position, " water ", cart.water)
	print("cart at ", cart.position, " water ", cart.water)
	_free_cam(cart.global_position + Vector3(2.6, 1.8, -0.6), cart.global_position + Vector3(0, 0.5, -0.8), 48.0)
	await _wait(3)
	await _now("cw_spray2.png")
	Input.action_release("move_forward")
	await _wait(30)
	_free_cam(cart.global_position + Vector3(1.1, 2.1, 1.3), cart.global_position + Vector3(0, 0.6, 0), 40.0)
	await _wait(5)
	await _now("cw_tank.png")
	for i in 16:
		var plot := main.get_node("Farm/Plot_%02d" % i) as FarmPlot
		plot.crop = "turnip"
		plot.growth = plot.grow_days()
		plot.parched = false
		plot._refresh()
	_free_cam(Vector3(3.5, 3.0, 5.5), Vector3(0, 0.4, 0), 50.0)
	await _wait(20)
	await _now("cw_ribbon.png")


func _woodpile_shots(p: Player) -> void:
	get_tree().get_first_node_in_group("hud").set_help_visible(false)
	Game.time_of_day = 0.42
	var cb := main.find_child("ChoppingBlock", true, false) as ChoppingBlock
	for c in main.find_children("*", "", true, false):
		if c is Critter:
			c.visible = false       # the goat likes to stand on the lens
	p.global_position = ChoppingBlock.SPOT + Vector3(-1.6, 0.5, -1.0)
	_free_cam(cb.position + Vector3(0.6, 2.0, 3.4), cb.position + Vector3(0, 0.85, 0), 48.0)
	cb.stand_log()
	await _wait(30)
	await _now("wp_block.png")
	cb._land("clean")
	await _wait(14)
	await _now("wp_split.png")
	await _wait(25)
	await _now("wp_halves.png")
	await _wait(60)
	var bw := main.get_node("BuildWorld") as BuildWorld
	var at := ChoppingBlock.SPOT + Vector3(-2.8, 0.0, -0.8)
	at.y = Terrain.height_at(at.x, at.z)
	Game.add_item("woodpile", 1)
	bw.place("woodpile", at, 0, Game)
	var pile := get_tree().get_first_node_in_group("woodpile") as WoodpileSpot
	p.global_position = pile.global_position + Vector3(-2.5, 0.5, 1.0)
	_free_cam(pile.global_position + Vector3(0.7, 1.25, 2.6), pile.global_position + Vector3(0, 0.6, 0), 45.0)
	Game.add_item("firewood", 18)
	pile.interact(Game)
	await _wait(150)
	await _now("wp_green.png")
	pile.on_new_day(Game)
	Game.add_item("firewood", 6)
	pile.game = Game
	pile.set_contents(6, 18)
	await _wait(20)
	await _now("wp_mixed.png")
	p.global_position = pile.global_position + Vector3(-7.0, 0.5, 0.0)
	await _wait(5)
	pile.barge(8.0, Vector3(0.2, 0, 1.0))
	await _wait(9)
	await _now("wp_clatter.png")


func _back_patch_shots(p: Player) -> void:
	get_tree().get_first_node_in_group("hud").set_help_visible(false)
	Game.time_of_day = 0.42
	for c in main.find_children("*", "", true, false):
		if c is Critter or c is Bug:
			c.visible = false
	var patch := main.get_node("BackPatch") as BackPatch
	var s := patch.stumps[2]
	var hog := get_tree().get_first_node_in_group("boar") as Boar
	if hog != null:   # keep Sir Snortsalot out of the shot
		hog.process_mode = Node.PROCESS_MODE_DISABLED
		hog.visible = false
	print("boar ", hog.position, " ", hog.state, " lair ", hog.lair)
	p.global_position = s.position + Vector3(-0.3, 0.2, 1.3)
	var cam := _free_cam(Vector3(11.8, 4.6, 6.4), Vector3(7.4, 0.2, -0.6), 48.0)
	await _wait(40)
	await _now("bp_before.png")
	Game.add_item("grub_lever", 1)
	p.grab_stump(s)
	p.stump_scripted = 1
	cam.global_position = s.position + Vector3(3.2, 1.9, 1.2)
	cam.look_at(s.position + Vector3(0, 0.45, 0.5))
	cam.fov = 45.0
	await _wait(26)
	await _now("bp_heave.png")
	for i in 900:   # rock it until the first root goes
		p.stump_scripted = 0 if float(s.heave["strain"]) > 0.5 else (1 if p.stump_scripted == 1 or StumpRules.in_rock_window(s.heave["since"]) and float(s.heave["since"]) > 0.35 else 0)
		if p.stump == null and not s.out:
			p.grab_stump(s)
			p.stump_scripted = 1
		p.stamina = 1.0
		await get_tree().process_frame
		if StumpRules.living(s.roots) <= 2 and float(s.heave["tension"]) > 0.6:
			break
	print("roots ", s.roots, " momentum ", s.heave["momentum"])
	await _now("bp_snap.png")
	s.roots = [0.0, 0.0, 0.0, 0.001]
	if p.stump == null:
		p.grab_stump(s)
	p.stump_scripted = 1
	cam.global_position = s.position + Vector3(4.2, 2.8, 2.6)
	cam.look_at(s.position + Vector3(0, 0.9, 0))
	cam.look_at(s.position + Vector3(0, 1.3, 0))
	cam.fov = 68.0
	for i in 200:
		p.stamina = 1.0
		await get_tree().process_frame
		if s.out:
			break
	await _wait(3)
	await _now("bp_pop.png")
	p.stump_scripted = -1
	for i in [0, 1, 3]:
		patch.stumps[i].roots = [0.0, 0.0, 0.0, 0.0]
		patch.stumps[i].set_state([], true)
	patch._refresh()
	for i in 2:
		patch.plots[i].state = FarmPlot.State.TILLED
		patch.plots[i]._refresh()
	cam.global_position = Vector3(11.8, 4.6, 6.4)
	cam.look_at(Vector3(7.4, 0.2, -0.6))
	cam.fov = 48.0
	await _wait(420)
	await _now("bp_after.png")


func _pond_derby_shots(p: Player) -> void:
	get_tree().get_first_node_in_group("hud").set_help_visible(false)
	for c in main.find_children("*", "", true, false):
		if c is Critter or c is Bug:
			c.visible = false
	var hog := get_tree().get_first_node_in_group("boar") as Boar
	if hog != null:
		hog.process_mode = Node.PROCESS_MODE_DISABLED
		hog.visible = false
	var derby := main.get_node("PondDerby") as PondDerby
	var spot := main.get_node("FishingSpot") as FishingSpot
	var pond := main.get_node("PondLife") as PondLife
	Game.day = DerbyRules.FIRST_DAY
	Game.time_of_day = 0.42
	p.global_position = derby.global_position + Vector3(1.6, 0.2, -0.8)
	var cam := _free_cam(derby.global_position + Vector3(5.6, 2.9, 1.0), derby.global_position + Vector3(0, 1.7, -0.4), 52.0)
	await _wait(30)
	await _now("pd_station.png")
	derby.start(Game)
	Game.add_item("groundbait", 2)
	p.global_position = spot.global_position + Vector3(0.2, 0.2, 0.0)
	spot.throw_groundbait(Game, Vector2(-1, 0))
	cam.global_position = Vector3(-17.0, 7.5, 8.0)
	cam.look_at(Vector3(-26.0, -0.8, 0.5))
	cam.fov = 58.0
	await _wait(150)
	await _now("pd_chum.png")
	derby.tick(70.0, false)
	await _wait(12)
	await _now("pd_rivals.png")
	cam.global_position = derby.global_position + Vector3(4.2, 2.6, 0.6)
	cam.look_at(derby.global_position + Vector3(0, 1.8, -0.5))
	cam.fov = 50.0
	derby.weigh("golden_carp", 68, spot.global_position + Vector3(-2, 0, 0))
	for i in 600:
		await get_tree().process_frame
		if derby._fish != null and derby._fish_t > PondDerby.FLY + 0.12:
			break
	await _now("pd_weigh.png")
	await _wait(100)
	await _now("pd_settled.png")
	derby.weigh("carp", 60, spot.global_position)
	derby.weigh("carp", 58, spot.global_position)
	for i in 900:
		await get_tree().process_frame
		if derby.mine.size() >= 3:
			break
	derby.tick(DerbyRules.LENGTH, false)
	for i in 900:
		await get_tree().process_frame
		if not derby.running:
			break
	await _wait(20)
	await _now("pd_winner.png")


func _gran_tin_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.day = 3
	Game.time_of_day = 0.45
	p.global_position = Vector3(11.6, 0.2, 2.2)
	var patch := main.get_node("BackPatch") as BackPatch
	for s in patch.stumps:
		s.set_state([], true)
	patch._refresh()
	await _wait(30)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 45.0
	cam.position = PatchTin.SPOT + Vector3(0.5, 1.3, 1.6)
	cam.look_at(PatchTin.SPOT + Vector3(0, 0.2, 0))
	await _wait(10)
	await _shot_now("gt_closed.png")
	for i in 3:
		patch.tin.interact(Game)
	await _wait(14)
	await _shot_now("gt_open.png")


func _fossil_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.day = 3
	Game.time_of_day = 0.45
	p.global_position = Vector3(6.0, 0.2, -6.0)
	var patch := main.get_node("BoulderPatch") as BoulderPatch
	for b in patch.boulders:
		b.position = Vector3(30.0, 1.0, -3.0)
	patch._refresh()
	await _wait(30)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 45.0
	var at := patch.fossil.global_position
	cam.position = at + Vector3(0.6, 1.8, 1.8)
	cam.look_at(at)
	await _wait(10)
	await _shot_now("fo_dusty.png")
	for i in 3:
		patch.fossil.interact(Game)
	await _wait(40)
	await _shot_now("fo_clean.png")


func _bellows_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.time_of_day = 0.45
	var at := Vector3(9.0, 0.0, 6.0)
	p.global_position = at + Vector3(-2.5, 0.2, -1.0)
	var fs := FurnaceSpot.new()
	var body := Art.box(Vector3(1.0, 1.0, 0.9), Color(0.5, 0.5, 0.55))
	body.position.y = 0.5
	fs.add_child(body)
	main.add_child(fs)
	fs.global_position = at
	fs.bellows.visible = false
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 45.0
	cam.position = at + Vector3(-1.4, 1.5, 2.6)
	cam.look_at(at + Vector3(-0.5, 0.35, 0))
	await _wait(20)
	await _shot_now("bl_before.png")
	fs.bellows.visible = true
	fs._queue.append(60.0)
	fs._out.append("copper_ingot")
	await _wait(10)
	await _shot_now("bl_after.png")


func _torch_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.time_of_day = 0.9
	var at := Vector3(10.0, 0.0, 6.0)
	p.global_position = at + Vector3(-1.6, 0.2, -0.6)
	var bw := BuildWorld.new()
	main.add_child(bw)
	Game.add_item("garden_torch", 1)
	bw.place("garden_torch", at, 0, Game)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 45.0
	cam.position = at + Vector3(0.9, 1.9, 3.2)
	cam.look_at(at + Vector3(-0.3, 1.1, 0))
	await _wait(60)
	await _shot_now("tc_before.png")
	for piece in bw.pieces.values():
		for c in piece.get_children():
			if c is TorchSpot:
				c.set_lit(true)
	await _wait(60)
	await _shot_now("tc_after.png")


func _flame_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.time_of_day = 0.45
	var at := Vector3(9.0, 0.0, 6.0)
	p.global_position = at + Vector3(-2.5, 0.2, -1.0)
	var fire := CampfireSpot.new()
	main.add_child(fire)
	fire.global_position = at
	for k in 8:
		var a := float(k) / 8.0 * TAU
		var rock := Art.box(Vector3(0.22, 0.16, 0.2), Color(0.55, 0.53, 0.5))
		rock.position = at + Vector3(cos(a) * 0.42, 0.08, sin(a) * 0.42)
		main.add_child(rock)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 45.0
	cam.position = at + Vector3(-0.9, 1.3, 2.3)
	cam.look_at(at + Vector3(0, 0.4, 0))
	await _wait(60)
	await _shot_now("fl_day.png")
	Game.time_of_day = 0.9
	await _wait(60)
	await _shot_now("fl_night.png")


func _wish_lantern_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.day = 3
	Game.star_night = 99
	Game.time_of_day = 0.9
	p.global_position = Vector3(0, 0.2, 14)
	await _wait(30)
	Game.add_item(WishLantern.ITEM, 1)
	var l := p.set_wish_lantern()
	l.set_process(false)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 55.0
	cam.position = l.global_position + Vector3(2.6, 1.5, 2.6)
	cam.look_at(l.global_position + Vector3(0, 0.7, 0))
	l.tick(2.3, true, p.global_position)
	await _wait(20)
	await _shot_now("wl_warm.png")
	l.tick(0.3, true, p.global_position)
	l.tick(0.05, false, p.global_position)
	for i in 100:
		l.tick(0.05, false, p.global_position)
		await get_tree().process_frame
	cam.look_at(l.global_position + Vector3(0, -0.8, 0))
	await _wait(5)
	await _shot_now("wl_fly.png")


## Run 107: star lamps on two cows and a deer at night, in the rain haze.
func _eye_shine_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.day = 2
	Game.time_of_day = 0.95
	await _wait(30)
	var car := Car.new()
	main.add_child(car)
	car.setup()
	car.set_physics_process(false)
	car.install_part("star_lamps")
	car.global_position = Vector3(12, 60, 0)
	car.rotation = Vector3(0, -PI / 2.0, 0)
	p.global_position = Vector3(0, 0.2, 30)
	var i := 0
	for kind in ["cow", "deer", "cow"]:
		var rig := AnimalRig.make(kind)
		main.add_child(rig)
		rig.global_position = Vector3(2.0 - (i % 2) * 3.0, 60, -2.4 + i * 2.4)
		rig.rotation.y = PI / 2.0
		i += 1
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 55.0
	cam.position = Vector3(13, 62.4, 6)
	cam.look_at(Vector3(3, 60.6, -0.5))
	await _wait(20)
	car.set_dark(0.9)
	car.set_haze(0.6)
	await _wait(2)
	await _shot_now("es_night.png")


func _starfall_shots(p: Player) -> void:
	for c in main.get_children():
		if c is Hud:
			c.set_help_visible(false)
	Game.day = 3
	Game.star_night = 99
	Game.time_of_day = 0.93
	p.global_position = Vector3(0, 0.2, 14)
	await _wait(30)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60.0
	cam.position = Vector3(0, 3, 14)
	var elev := (Game.time_of_day - 0.25) * TAU
	var moon_dir := -Vector3(cos(elev), sin(elev), -0.35).normalized()
	cam.look_at(cam.position + moon_dir + Vector3(0.35, -0.1, 0))
	var star := main.get_node("StarFall") as StarFall
	star._wait = 0.0
	await _wait(12)
	var fwd := -cam.global_transform.basis.z
	var side := cam.global_transform.basis.x
	var up := cam.global_transform.basis.y
	star.sky_mat.set_shader_parameter("meteor_from", (fwd - side * 0.5 + up * 0.3).normalized())
	star.sky_mat.set_shader_parameter("meteor_to", (fwd - side * 0.1 + up * 0.05).normalized())
	star._streak = 0.55
	await _wait(2)
	star._streak = 0.55
	await _wait(1)
	await _shot_now("sf_sky.png")
	var at := star.pick_spot(Vector3(-30, 0, -4))
	cam.position = at + Vector3(1.5, 6.0, 4.0)
	cam.look_at(at + Vector3(0, 0.4, 0))
	star.start_fall(at)
	while star.falling >= 0.0:
		await get_tree().process_frame
	await _wait(50)
	await _shot_now("sf_crater.png")


func _shot_now(file: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(file))
	print("saved ", file)
