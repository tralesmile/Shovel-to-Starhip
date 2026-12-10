class_name FX
extends RefCounted
## Small particle effects built in code (CPU particles work on every renderer).

static var _mats: Dictionary = {}


static func particle_mat(unshaded: bool = false) -> StandardMaterial3D:
	var key := "u" if unshaded else "s"
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m


static func _mesh(kind: String, size: float, unshaded: bool) -> Mesh:
	var mesh: PrimitiveMesh
	if kind == "box":
		mesh = BoxMesh.new()
		(mesh as BoxMesh).size = Vector3.ONE * size
	else:
		mesh = SphereMesh.new()
		(mesh as SphereMesh).radius = size * 0.5
		(mesh as SphereMesh).height = size
		(mesh as SphereMesh).radial_segments = 6
		(mesh as SphereMesh).rings = 3
	mesh.material = particle_mat(unshaded)
	return mesh


## One-shot burst at a world position; frees itself afterwards.
static func burst(parent: Node, pos: Vector3, color: Color, amount: int = 14, size: float = 0.12,
		speed: float = 3.0, gravity: float = -9.0, kind: String = "box", spread: float = 60.0, glow: bool = false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 1.0
	p.mesh = _mesh(kind, size, glow)   # glow = unshaded, so fire stays bright in the dark
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.angular_velocity_min = -360
	p.angular_velocity_max = 360
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.7, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.color = color
	var host: Node = parent.get_tree().current_scene
	if host == null:
		host = parent
	host.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)


## Pure (tested): leaf flutter settings for a burst of `power` (m/s): leaves fly up fast, then
## air drag takes over and they see-saw down slowly. Returns {up, drag, fall, life}.
static func flutter_params(power: float) -> Dictionary:
	var p := clampf(power, 0.5, 12.0)
	return {"up": p, "drag": 2.2 + p * 0.35, "fall": -2.4, "life": clampf(1.6 + p * 0.25, 1.6, 4.0)}


## A small white leaf cut-out (alpha), tinted per particle. Built once.
static func _leaf_tex() -> Texture2D:
	if _mats.has("leaf_tex"):
		return _mats["leaf_tex"]
	var img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
	for y in 24:
		for x in 16:
			var px := (float(x) + 0.5) / 8.0 - 1.0
			var py := (float(y) + 0.5) / 12.0 - 1.0
			var inside := absf(px) < (1.0 - py * py) * 0.95
			var vein := absf(px) < 0.12
			var v := 0.82 if vein else 1.0
			img.set_pixel(x, y, Color(v, v, v, 1.0 if inside else 0.0))
	var t := ImageTexture.create_from_image(img)
	_mats["leaf_tex"] = t
	return t


## Autumn leaves bursting out (a dive into a leaf pile, forking a pile into a bin): billboard
## leaf cut-outs in mixed greens/golds/rusts that shoot up, then flutter and spin down slowly.
## `toward` tilts the burst (e.g. at a compost bin).
static func leaf_flutter(parent: Node, pos: Vector3, amount: int = 24, power: float = 3.0, toward: Vector3 = Vector3.ZERO) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var prm := flutter_params(power)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = maxi(4, amount)
	p.lifetime = prm["life"]
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.22)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _leaf_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	q.material = m
	p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	var dir := Vector3.UP
	if toward.length() > 0.01:
		dir = (Vector3.UP + Vector3(toward.x, 0, toward.z).normalized() * 0.8).normalized()
	p.direction = dir
	p.spread = 55.0 if toward.length() > 0.01 else 75.0
	p.initial_velocity_min = float(prm["up"]) * 0.5
	p.initial_velocity_max = float(prm["up"]) * 1.2
	p.damping_min = float(prm["drag"]) * 0.7
	p.damping_max = float(prm["drag"])
	p.gravity = Vector3(0, prm["fall"], 0)
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -420   # spin like see-sawing leaves
	p.angular_velocity_max = 420
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(0.5, 0.62, 0.22))
	g.set_color(1, Color(0.55, 0.33, 0.15))
	g.add_point(0.35, Color(0.95, 0.7, 0.2))
	g.add_point(0.7, Color(0.82, 0.35, 0.12))
	p.color_initial_ramp = g
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var host: Node = parent.get_tree().current_scene
	if host == null:
		host = parent
	host.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)


## A pour of water arcing from the can to the soil, ending in a splash.
static func pour(parent: Node, from: Vector3, to: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var flight := 0.38
	var g := 9.0
	var v := (to - from) / flight + Vector3(0, 0.5 * g * flight, 0)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.25
	p.amount = 44
	p.lifetime = flight
	p.mesh = _mesh("sphere", 0.085, true)
	p.direction = v.normalized()
	p.spread = 5.0
	p.initial_velocity_min = v.length() * 0.92
	p.initial_velocity_max = v.length() * 1.06
	p.gravity = Vector3(0, -g, 0)
	p.color = Color(0.55, 0.82, 1.0)
	var host: Node = parent.get_tree().current_scene
	if host == null:
		host = parent
	host.add_child(p)
	p.global_position = from
	p.emitting = true
	var tree := parent.get_tree()
	tree.create_timer(flight * 1.2).timeout.connect(func():
		if is_instance_valid(parent) and parent.is_inside_tree():
			burst(parent, to, Color(0.6, 0.85, 1.0), 14, 0.06, 2.0, -9.0, "sphere", 70.0))
	tree.create_timer(1.6).timeout.connect(p.queue_free)


## Continuous emitter (dust, leaves, fireflies). Caller toggles .emitting.
static func emitter(parent: Node, color: Color, amount: int, lifetime: float, size: float,
		box: Vector3, gravity: Vector3, unshaded: bool = false, kind: String = "box") -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.mesh = _mesh(kind, size, unshaded)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.gravity = gravity
	p.direction = Vector3.UP
	p.spread = 180
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.angular_velocity_min = -90
	p.angular_velocity_max = 90
	p.color = color
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.15, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	parent.add_child(p)
	return p


## Hit-stop (pure helper, tested): time scale to use `t` seconds after an impact of `strength` 0..1.
## Pure (tested): wood chips per chop; later hits spit more, capped.
static func chip_count(hit: int, need: int) -> int:
	return clampi(4 + hit * 2 + (6 if hit >= need else 0), 4, 20)


## Directional flat wood chips flung back toward the chopper + a sawdust puff (Valheim-style hit debris).
static func chips(parent: Node, pos: Vector3, toward: Vector3, hit: int, need: int) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var n := chip_count(hit, need)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = 0.9
	p.mesh = _mesh("box", 0.07, false)
	p.direction = (toward + Vector3.UP * 0.6).normalized()
	p.spread = 35.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -12, 0)
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.color = Art.WOOD.lightened(0.35)
	var host: Node = parent.get_tree().current_scene
	if host == null:
		host = parent
	host.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(1.4).timeout.connect(p.queue_free)
	burst(parent, pos, Color(0.9, 0.8, 0.6, 0.8), 6, 0.14, 1.2, -0.5, "sphere", 80.0)


## Pure (tested): Pelt Glider fall speed. Holding jump while falling caps the descent (Zelda/Valheim-style glide).
const GLIDE_FALL := -2.4
static func glide_vy(vy: float, has_glider: bool, holding: bool, airborne: bool) -> float:
	if has_glider and holding and airborne and vy < GLIDE_FALL:
		return GLIDE_FALL
	return vy


## Pure (tested): extra horizontal speed multiplier while gliding.
static func glide_speed_mult(gliding: bool) -> float:
	return 1.45 if gliding else 1.0


## Pure (tested): stone chips per pickaxe hit; the breaking hit sprays more.
static func stone_chip_count(hit: int, need: int) -> int:
	return clampi(5 + hit * 2 + (8 if hit >= need else 0), 5, 22)


## Directional flat grey stone chips (+ pale dust) flung back at the miner. Counterpart to chips().
static func stone_chips(parent: Node, pos: Vector3, toward: Vector3, hit: int, need: int, tint: Color = Color(0.6, 0.6, 0.64)) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = stone_chip_count(hit, need)
	p.lifetime = 1.0
	p.mesh = _mesh("box", 0.06, false)
	p.direction = (toward + Vector3.UP * 0.7).normalized()
	p.spread = 40.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -14, 0)
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.color = tint
	var host: Node = parent.get_tree().current_scene
	if host == null:
		host = parent
	host.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(1.5).timeout.connect(p.queue_free)
	burst(parent, pos, Color(0.78, 0.76, 0.72, 0.7), 5, 0.16, 1.0, -0.4, "sphere", 80.0)


## Smooth camera shake (pure, tested): sums of sines instead of per-frame random, so a hit
## sways the view rather than jittering it. Returns x, y offsets (m) and z = roll (radians).
## Idea from the Godot game-feel checklist (trauma squared, noise-driven, with rotation).
static func shake_offset(trauma: float, t: float) -> Vector3:
	var k := clampf(trauma, 0.0, 1.0)
	k *= k
	var x := sin(t * 37.0) * 0.6 + sin(t * 61.0 + 1.3) * 0.4
	var y := sin(t * 43.0 + 2.1) * 0.6 + sin(t * 71.0 + 0.4) * 0.4
	var r := sin(t * 29.0 + 4.2) * 0.7 + sin(t * 53.0 + 3.1) * 0.3
	return Vector3(x * 0.25 * k, y * 0.25 * k, r * 0.035 * k)


## Pure (tested): how far away the idle sparkle on loose goods can be seen.
static func glint_range(has_lens: bool) -> float:
	return 40.0 if has_lens else 16.0


## Pure (tested): seconds until the next idle glint; every pick-up gets its own rhythm so the
## meadow twinkles instead of pulsing in unison.
static func glint_wait(seed_val: int) -> float:
	return 2.5 + float(posmod(seed_val * 7919, 1000)) / 1000.0 * 3.5


## Pure (tested): rarity tier from sell value. 0 common, 1 uncommon, 2 rare, 3 epic (Diablo/Minecraft loot-beam style).
static func rarity_tier(sell: int) -> int:
	if sell >= 200:
		return 3
	if sell >= 80:
		return 2
	if sell >= 30:
		return 1
	return 0


const RARITY_COLORS := [Color(1.0, 0.95, 0.6), Color(0.55, 1.0, 0.55), Color(0.45, 0.75, 1.0), Color(1.0, 0.6, 1.0)]


static func rarity_color(tier: int) -> Color:
	return RARITY_COLORS[clampi(tier, 0, 3)]


## Pure (tested): does a settled drop of this tier show a tall light beam? Rare+ always; the Prism Lens adds uncommon.
static func beam_shown(tier: int, has_prism: bool) -> bool:
	return tier >= 2 or (has_prism and tier >= 1)


## Pure (tested): beam height grows with tier.
## Pure (tested): pitch multiplier of the pick-up chime per rarity tier (rare+ rings a third/fifth higher; Stardew/Core Keeper style reward ladder).
static func tier_pitch(tier: int) -> float:
	return [1.0, 1.0, 1.26, 1.5][clampi(tier, 0, 3)]


## Pure (tested): does this pick-up fire the shimmer ring + coin ding? Rare+ always; the Chime Charm adds uncommon.
static func pickup_flash_shown(tier: int, has_charm: bool) -> bool:
	return tier >= 2 or (has_charm and tier >= 1)


## A quick rising ring of light plus a beam that shoots up and fades where a rare drop was scooped up.
static func pickup_flash(parent: Node, pos: Vector3, tier: int, item_name: String = "") -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var host: Node = parent.get_tree().current_scene
	if host == null:
		return
	var c := rarity_color(tier)
	if item_name != "":
		name_tag(host, pos, rarity_label(tier, item_name), c)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c.r, c.g, c.b, 0.7)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.26
	tm.material = m
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(ring)
	ring.global_position = pos + Vector3(0, 0.15, 0)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.18
	cm.height = beam_height(tier)
	cm.radial_segments = 8
	cm.rings = 1
	cm.material = m
	shaft.mesh = cm
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(shaft)
	shaft.global_position = pos + Vector3(0, cm.height * 0.5, 0)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(5, 1, 5), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.tween_property(shaft, "scale", Vector3(0.1, 1.5, 0.1), 0.45)
	tw.chain().tween_callback(ring.queue_free)
	tw.tween_callback(shaft.queue_free)


const STACK_WINDOW := 1.4
static var _stack_pops: Dictionary = {}   ## item id -> {label, total, t, tween}


## Pure (tested): running total of a stacking "+N" pop: grabbing more of the same thing inside the window adds up.
static func stack_total(prev_total: int, since_last: float, add: int) -> int:
	return prev_total + add if prev_total > 0 and since_last <= STACK_WINDOW else add


## Pure (tested): sideways swing for a magnetised pick-up so goods arc in instead of flying straight.
## Biggest far out, gone as it arrives; `side` is +1 or -1 so neighbours curl opposite ways.
static func magnet_swirl(to: Vector3, range_m: float, side: float) -> Vector3:
	var flat := Vector3(to.x, 0.0, to.z)
	var d := flat.length()
	if d < 0.05:
		return Vector3.ZERO
	var k := clampf(d / maxf(range_m, 0.1), 0.0, 1.0)
	var perp := Vector3(-flat.z, 0.0, flat.x) / d
	return perp * side * 2.6 * k * (1.0 - k * 0.3)


## A floating "+N Name" that counts up while you keep scooping the same item, popping bigger with each grab.
static func stack_pop(host_node: Node, pos: Vector3, id: String, item_name: String, amount: int, color: Color) -> void:
	if host_node == null or not host_node.is_inside_tree():
		return
	var host: Node = host_node.get_tree().current_scene
	if host == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var e: Dictionary = _stack_pops.get(id, {})
	var lab: Label3D = e.get("label") if e.has("label") and is_instance_valid(e.get("label")) else null
	var total := stack_total(int(e.get("total", 0)) if lab != null else 0, now - float(e.get("t", -99.0)), amount)
	if lab == null or total == amount:
		lab = Art.label("", 48, color.lightened(0.25))
		lab.outline_size = 12
		lab.no_depth_test = true
		host.add_child(lab)
		lab.global_position = pos + Vector3(0, 0.9, 0)
	lab.text = "+%d %s" % [total, item_name]
	var old: Tween = e.get("tween") if e.has("tween") else null
	if old != null and old.is_valid():
		old.kill()
	lab.modulate.a = 1.0
	lab.outline_modulate.a = 1.0
	var pop := 1.0 + minf(float(total - 1) * 0.06, 0.6)
	lab.scale = Vector3.ONE * 0.34 * pop
	var tw := lab.create_tween()
	tw.tween_property(lab, "scale", Vector3.ONE * 0.52 * pop, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lab, "position:y", lab.position.y + 0.25, 0.5)
	tw.tween_interval(0.7)
	tw.tween_property(lab, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(lab, "outline_modulate:a", 0.0, 0.3)
	tw.tween_callback(lab.queue_free)
	_stack_pops[id] = {"label": lab, "total": total, "t": now, "tween": tw}


static func beam_height(tier: int) -> float:
	return 1.6 + 1.2 * float(clampi(tier, 0, 3))


static func hit_stop_scale(t: float, strength: float) -> float:
	var dur := 0.04 + 0.06 * clampf(strength, 0.0, 1.0)
	return 0.05 if t < dur else 1.0


## Freeze the game for a few frames on impact (real-time timer so it always recovers).
static func hit_stop(tree: SceneTree, strength: float = 0.5) -> void:
	if tree == null or DisplayServer.get_name() == "headless":
		return
	var dur := 0.04 + 0.06 * clampf(strength, 0.0, 1.0)
	Engine.time_scale = 0.05
	tree.create_timer(dur, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


## Colour grading per time of day (pure, tested): warm punchy sunset, cool muted night.
static func grade_for(day: float, sunset: float, night: float) -> Dictionary:
	var total: float = maxf(day + sunset + night, 0.001)
	var d := day / total
	var s := sunset / total
	var n := night / total
	return {
		"saturation": 1.08 * d + 1.2 * s + 0.82 * n,
		"contrast": 1.04 * d + 1.1 * s + 1.0 * n,
		"brightness": 1.0 * d + 1.0 * s + 1.04 * n,
	}


const COMBO_WINDOW := 1.2   ## seconds between pickups that keep a combo going


## Pickup combo (pure, tested): grabbing items in quick succession raises the blip a semitone each time (cap 8).
static func pickup_combo(combo: int, since_last: float) -> int:
	return mini(combo + 1, 8) if since_last <= COMBO_WINDOW and combo > 0 else 1


static func combo_pitch(combo: int) -> float:
	return pow(2.0, float(maxi(combo - 1, 0)) / 12.0)


const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12


## Coyote time + jump buffering (pure, tested). Returns new timers and whether to jump now.
static func jump_step(on_floor: bool, pressed: bool, coyote: float, buf: float, delta: float) -> Dictionary:
	coyote = COYOTE_TIME if on_floor else maxf(0.0, coyote - delta)
	buf = JUMP_BUFFER if pressed else maxf(0.0, buf - delta)
	if buf > 0.0 and coyote > 0.0:
		return {"jump": true, "coyote": 0.0, "buffer": 0.0}
	return {"jump": false, "coyote": coyote, "buffer": buf}


const STAMINA_MAX := 100.0
const SPRINT_DRAIN := 22.0      ## per second while sprinting
const STAMINA_REGEN := 30.0     ## per second otherwise
const STAMINA_RESUME := 25.0    ## after running dry you must recover this much to sprint again


## Sprint stamina (pure, tested). Running dry forces a breather until STAMINA_RESUME is regained.
static func stamina_step(stamina: float, want_sprint: bool, moving: bool, winded: bool, delta: float) -> Dictionary:
	var sprinting := want_sprint and moving and not winded and stamina > 0.0
	if sprinting:
		stamina = maxf(0.0, stamina - SPRINT_DRAIN * delta)
		if stamina <= 0.0:
			winded = true
			sprinting = false
	else:
		stamina = minf(STAMINA_MAX, stamina + STAMINA_REGEN * delta)
		if winded and stamina >= STAMINA_RESUME:
			winded = false
	return {"stamina": stamina, "sprinting": sprinting, "winded": winded}


## Encumbrance (pure, tested): speed multiplier for a carried weight over the free capacity. Never below 0.55.
static func carry_speed_mult(weight: float, free: float) -> float:
	if weight <= free:
		return 1.0
	return clampf(1.0 - (weight - free) * 0.006, 0.55, 1.0)


## Pure (tested): should a landing at `fall_speed` kick up dust / thud (a hard ground hit)?
static func is_hard_landing(prev_vy: float, vy: float) -> bool:
	return prev_vy < -3.0 and vy > prev_vy + 2.0


## Landing squash (pure, tested): vertical scale dips with the fall speed, clamped.
static func landing_squash(fall_speed: float) -> float:
	return clampf(1.0 - maxf(0.0, fall_speed - 3.0) * 0.06, 0.7, 1.0)


## Horizontal unit direction a tree should topple: away from the chopper (Valheim-style).
## Falls back to +X when the player stands on the trunk.
static func fall_dir(tree_pos: Vector3, player_pos: Vector3) -> Vector3:
	var d := Vector3(tree_pos.x - player_pos.x, 0.0, tree_pos.z - player_pos.z)
	if d.length() < 0.05:
		return Vector3.RIGHT
	return d.normalized()


## Rotation axis that tips an upright trunk over towards horizontal direction `dir`.
static func fall_axis(dir: Vector3) -> Vector3:
	return Vector3.UP.cross(dir).normalized()


## Screen-shake strength for a landing tree: stronger the closer you stand.
static func fall_shake(dist: float) -> float:
	return clampf(0.7 - dist * 0.06, 0.15, 0.7)


## Pure (tested): is `p` under a tree that topples from `tree_pos` along `dir`? (Valheim: trees hit back.)
## The zone is a strip: `length` along the fall line (starting just past the stump), `half_w` either side.
static func in_fall_zone(tree_pos: Vector3, dir: Vector3, p: Vector3, length: float = 5.0, half_w: float = 1.1) -> bool:
	var rel := Vector3(p.x - tree_pos.x, 0.0, p.z - tree_pos.z)
	var along := rel.dot(dir)
	var side := absf(rel.dot(dir.cross(Vector3.UP)))
	return along > -0.3 and along < length and side < half_w


## Movement momentum (Player): different ramps for starting, stopping, turning on a dime and air control.
const ACCEL_GROUND := 30.0
const BRAKE_GROUND := 34.0
const ACCEL_SKID := 20.0     ## reversing at speed slides a little
const ACCEL_AIR := 18.0
const SKID_SPEED := 6.0      ## only a run (or gallop) can skid; walking turns stay snappy


## Pure (tested): true when `wish` points against a fast current velocity.
static func is_skid(cur: Vector2, wish: Vector2) -> bool:
	return cur.length() > SKID_SPEED and wish.length() > 0.1 and cur.normalized().dot(wish.normalized()) < -0.35


## Pure (tested): m/s^2 to apply this frame.
static func move_accel(cur: Vector2, wish: Vector2, on_floor: bool) -> float:
	if not on_floor:
		return ACCEL_AIR
	if wish.length() <= 0.1:
		return BRAKE_GROUND
	return ACCEL_SKID if is_skid(cur, wish) else ACCEL_GROUND


## Pure (tested): body roll into a turn. `turn` is yaw change in rad/s (+ = turning left).
static func lean_roll(turn: float, speed: float) -> float:
	return clampf(-turn * speed * 0.004, -0.2, 0.2)


## Pure (tested): forward lean when running; thrown back while skidding.
static func lean_pitch(speed: float, skidding: bool) -> float:
	if skidding:
		return -0.26
	return clampf((speed - 4.0) / 5.0, 0.0, 1.0) * 0.16


## Hay bale trampoline.
const BOUNCE_MIN_FALL := 2.0
const BOUNCE_MAX := 11.5


## Pure (tested): upward speed after landing on a hay bale at `fall` m/s (0 = no bounce). Holding jump
## pumps it higher each time, like a trampoline.
static func bounce_vy(fall: float, holding_jump: bool) -> float:
	if fall < BOUNCE_MIN_FALL:
		return 0.0
	if holding_jump:
		return minf(maxf(fall * 1.12 + 2.4, 8.0), BOUNCE_MAX)
	return minf(fall * 0.62, 7.0)


## Well rested (a cosy bed of your own): stamina drains slower; refilling is unchanged.
static func rested_stamina(before: float, after: float, comfort: int) -> float:
	return before - (before - after) * BuildGrid.rested_drain_mult(comfort) if after < before else after


## Pure (tested): what floats up over a good find.
static func rarity_label(tier: int, item_name: String) -> String:
	var word: String = ["", "NICE! ", "RARE! ", "EPIC! "][clampi(tier, 0, 3)]
	return word + item_name


## The item's name pops out of the flash in its rarity colour, bounces, floats up and fades.
static func name_tag(host: Node, pos: Vector3, text: String, color: Color) -> Label3D:
	var l := Art.label(text, 56, color.lightened(0.2))
	l.outline_size = 14
	l.no_depth_test = true
	host.add_child(l)
	l.global_position = pos + Vector3(0, 1.0, 0)
	l.scale = Vector3.ONE * 0.2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", l.position.y + 0.9, 1.1)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)
	return l

## Pure (tested): merge a list of {item, amount} drops into one summed list in first-seen order.
static func merge_drops(drops: Array) -> Array:
	var order: Array = []
	var sums: Dictionary = {}
	for d in drops:
		var id: String = d["item"]
		if not sums.has(id):
			order.append(id)
			sums[id] = 0
		sums[id] += int(d["amount"])
	var out: Array = []
	for id in order:
		out.append({"item": id, "amount": sums[id]})
	return out


## Pure (tested): the one-line "+2 Stone  +1 Copper Ore" tally shown when a rock or tree gives up its goods.
static func drop_tally(drops: Array, names: Dictionary) -> String:
	var parts: PackedStringArray = []
	for d in merge_drops(drops):
		parts.append("+%d %s" % [d["amount"], names.get(d["item"], d["item"])])
	return "  ".join(parts)


## Pure (tested): the word that pops when a whole tree hits the ground: how many logs it will give.
static func fell_tally(logs: int, wood_name: String = "Log") -> String:
	if logs <= 0:
		return "TIMBER!"
	return "TIMBER!  %d %s%s to cut" % [logs, wood_name, "" if logs == 1 else "s"]


## Pure (tested): splinters thrown when the last fibres crack, more for a fatter tree. Returns count.
static func crack_splinters(size: float) -> int:
	return clampi(int(round(6.0 + size * 3.0)), 6, 24)


## Pure (tested): pitch for the bounce sound of a falling pick-up: hard stuff rings (ore, gems),
## soft stuff thuds, and each smaller bounce is a little higher and quieter. Returns pitch and volume scale.
static func bounce_voice(item_id: String, impact: float) -> Dictionary:
	var ringing := item_id in ["copper_ore", "iron_ore", "gem", "glow_crystal", "copper_ingot", "iron_ingot"]
	var base := 1.5 if ringing else 0.95
	return {"ring": ringing, "pitch": base + clampf(impact, 0.0, 12.0) * 0.015, "gain": clampf(impact / 6.0, 0.25, 1.0)}


## Pure (tested): how far along (0..1) a ring is, for the shader's `t`.
static func ring_progress(age: float, life: float) -> float:
	return clampf(age / maxf(life, 0.01), 0.0, 1.0)


## A word that pops over a spot and floats off (loot tallies for rocks and trees).
static func float_text(parent: Node, pos: Vector3, text: String, color: Color = Color(1.0, 0.85, 0.3)) -> void:
	if parent == null or not parent.is_inside_tree() or text == "":
		return
	var host: Node = parent.get_tree().current_scene
	if host == null:
		return
	var l := Art.label(text, 70, color)
	l.no_depth_test = true
	host.add_child(l)
	l.global_position = pos
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "global_position", pos + Vector3(0, 0.8, 0), 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


const SHOCK_SHADER := preload("res://scripts/shaders/shock_ring.gdshader")


## A flat ring that spreads along the ground from an impact (rock break, tree thud): a refracting
## shader band (the ground behind it ripples like heat haze) over a faint dust tint.
static func shock_ring(parent: Node, pos: Vector3, color: Color, radius: float = 3.0, life: float = 0.5) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var host: Node = parent.get_tree().current_scene
	if host == null:
		return
	var m := ShaderMaterial.new()
	m.shader = SHOCK_SHADER
	m.set_shader_parameter("tint", color)
	var ring := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	q.orientation = PlaneMesh.FACE_Y
	q.material = m
	ring.mesh = q
	ring.scale = Vector3(radius, 1.0, radius)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(ring)
	ring.global_position = Vector3(pos.x, pos.y + 0.08, pos.z)
	var tw := ring.create_tween()
	tw.tween_method(func(a: float): m.set_shader_parameter("t", a), 0.0, 1.0, life)
	tw.tween_callback(ring.queue_free)