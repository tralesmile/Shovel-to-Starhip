class_name HearthSmoke
extends Node3D
## What your fires do to your house (rules in HearthRules). Under a roof with no chimney the smoke
## banks up under the ceiling and creeps downwards until you cough: crouch under it, knock a wall
## out, or build a Stone Chimney. With a chimney it puffs out of the pot and drifts off downwind.
## And if you ever stand on that pot, you are going down it.

const SHEETS := 3
const PUFF := preload("res://scripts/shaders/smoke_puff.gdshader")
const SHEET := preload("res://scripts/shaders/room_smoke.gdshader")
const SOOT := preload("res://scripts/shaders/soot.gdshader")
const SOOT_TIME := 30.0

var world: BuildWorld
var game: GameState
var rooms := {}     ## fire slot key -> {piece, spot, level, cells, leak, flued, y, sheets, rev}
var plumes := {}    ## chimney slot key -> CPUParticles3D
var sooty := 0.0    ## seconds of soot left on the farmer
var _cough_t := 0.6
var _soot_mat: ShaderMaterial
var _soot_on: Array = []
var _puff_t := 0.0
var _warned := false
var cosy_meter := 0.0   ## 0..1, fills beside a lit smoke-free hearth; full = the Cosy buff
var cosy_comfort := 0   ## comfort of the room you are warming up in
var _cosy_pulse := 0.0
var cats := {}          ## fire slot key -> HearthCat curled on the rug by that fire


func _process(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	tick(delta, pl)


## One frame of smoke (tests call this directly).
func tick(delta: float, pl: Node3D) -> void:
	if world == null or game == null:
		return
	if _stale():
		_survey(BuildWorld.grid_items(game.built))   # an empty world must be surveyed too
	var worst := 0.0
	for key in rooms:
		var r: Dictionary = rooms[key]
		if not is_instance_valid(r["spot"]):
			continue
		var spot: CampfireSpot = r["spot"]
		var target := HearthRules.settles_at(spot.is_lit(), r["flued"], r["leak"], r["cells"].size())
		r["level"] = HearthRules.smoke_step(r["level"], target, r["leak"], r["flued"], r["cells"].size(), delta)
		_draw_room(r, pl)
		if pl != null and _inside(r, pl.global_position) and pl.get("vehicle") == null:
			var head: float = pl.global_position.y - float(r["y"]) + (HearthRules.CROUCH_HEAD if pl.get("crouching") == true else HearthRules.STAND_HEAD)
			if HearthRules.chokes(r["level"], head):
				worst = maxf(worst, r["level"])
	_cough(delta, pl, worst)
	_house_cats()
	_cosy(delta, pl)
	_warm_rugs(delta)
	_update_plumes()
	if pl != null:
		_chimney_drop(pl)
	_wear_soot(delta, pl)


var _seen := -1


func _stale() -> bool:
	if world.revision == _seen:
		return false
	_seen = world.revision
	return true


## Re-read which fires stand where, how leaky their rooms are and which have chimneys.
func _survey(items: Dictionary) -> void:
	var keep := {}
	for key in items:
		var it: Dictionary = items[key]
		if not str(it["style"]) in HearthRules.FIRE_STYLES or not world.pieces.has(key):
			continue
		var piece: BuildPiece = world.pieces[key]
		if not is_instance_valid(piece):
			continue
		var spot: CampfireSpot = null
		for c in piece.get_children():
			if c is CampfireSpot:
				spot = c
		if spot == null:
			continue
		var room := HearthRules.room_of(items, it["x"], it["z"], it["l"])
		var old: Dictionary = rooms.get(key, {})
		var entry := {"piece": piece, "spot": spot, "level": float(old.get("level", 0.0)), "cells": room["cells"], "leak": room["leak"],
			"flued": HearthRules.flued(items, it["x"], it["z"], it["l"]), "y": piece.position.y, "l": int(it["l"]), "sheets": old.get("sheets", []),
			"comfort": CosyRules.comfort(_styles_near(items, it)), "rug": _rug_near(items, it)}
		if old.get("cells", []) != entry["cells"]:
			_free_sheets(entry)
		spot.flue_draws = entry["flued"]
		keep[key] = entry
	for key2 in rooms:
		if not keep.has(key2):
			_free_sheets(rooms[key2])
	rooms = keep
	_survey_plumes(items)


func _free_sheets(r: Dictionary) -> void:
	for s in r.get("sheets", []):
		if is_instance_valid(s):
			s.queue_free()
	r["sheets"] = []


func _inside(r: Dictionary, p: Vector3) -> bool:
	var up: float = p.y - float(r["y"])
	return up > -0.6 and up < BuildGrid.STOREY - 0.2 and (r["cells"] as Array).has(BuildGrid.cell_of(p.x, p.z))


func _draw_room(r: Dictionary, pl: Node3D) -> void:
	var level: float = r["level"]
	if level < 0.03:
		if not r["sheets"].is_empty():
			_free_sheets(r)
		return
	if r["sheets"].is_empty():
		for k in SHEETS:
			var mat := ShaderMaterial.new()
			mat.shader = SHEET
			mat.set_shader_parameter("seed", float(k) * 1.7)
			for cell in r["cells"]:
				var mi := MeshInstance3D.new()
				var q := PlaneMesh.new()
				q.size = Vector2(BuildGrid.GRID, BuildGrid.GRID)
				mi.mesh = q
				mi.material_override = mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.set_meta("sheet", k)
				mi.position = Vector3(cell.x * BuildGrid.GRID, 0, cell.y * BuildGrid.GRID)
				add_child(mi)
				r["sheets"].append(mi)
	var bottom := HearthRules.layer_height(level)
	for mi2 in r["sheets"]:
		var k2: int = mi2.get_meta("sheet")
		mi2.position.y = float(r["y"]) + lerpf(bottom, HearthRules.CEILING - 0.05, float(k2) / SHEETS)
		var mat2 := mi2.material_override as ShaderMaterial
		mat2.set_shader_parameter("density", clampf(level * 1.05, 0.0, 0.82))
		if pl != null:
			mat2.set_shader_parameter("hole", pl.global_position)


func _cough(delta: float, pl: Node3D, level: float) -> void:
	if level <= 0.0 or pl == null:
		_cough_t = 0.6
		return
	_cough_t -= delta
	if _cough_t > 0.0:
		return
	_cough_t = HearthRules.cough_gap(level)
	Sfx.play_on(self, "cough", randf_range(0.85, 1.15))
	if pl.has_method("cough"):
		pl.cough(level)
	game.shake.emit(0.1)
	FX.burst(self, pl.global_position + Vector3(0, 1.4, 0), Color(0.7, 0.68, 0.66, 0.7), 6, 0.11, 1.2, 0.5, "sphere", 60.0)
	if not _warned:
		_warned = true
		game.say("*COUGH* The smoke has nowhere to go! Duck under it (crouch) or build a Stone Chimney over the fire.")


func _survey_plumes(items: Dictionary) -> void:
	var keep := {}
	for key in items:
		if items[key]["kind"] != "flue" or not world.pieces.has(key):
			continue
		var p: CPUParticles3D = plumes.get(key)
		if p == null or not is_instance_valid(p):
			p = _make_plume()
		keep[key] = p
	for key2 in plumes:
		if not keep.has(key2) and is_instance_valid(plumes[key2]):
			plumes[key2].queue_free()
	plumes = keep


func _make_plume() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75, 0.75)
	var mat := ShaderMaterial.new()
	mat.shader = PUFF
	quad.material = mat
	p.mesh = quad
	p.amount = 22
	p.lifetime = 4.5
	p.preprocess = 4.5
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.0
	p.damping_min = 0.12
	p.damping_max = 0.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(0.5, 1.0))
	grow.add_point(Vector2(1, 1.7))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.78, 0.76, 0.76, 1.0))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


## The mouth of the pot of the chimney in slot `key`.
func pot_of(key: String) -> Vector3:
	var piece: BuildPiece = world.pieces[key]
	return piece.global_position + Vector3(0, HearthModel.pot_top(piece.flue_shape[1]), 0) + piece.global_basis * Vector3(0, 0, HearthModel.BACK - 0.06)


## The hearth or fire under a chimney slot, as one of `rooms` ({} = none).
func fire_under(key: String) -> Dictionary:
	var piece: BuildPiece = world.pieces.get(key)
	if piece == null:
		return {}
	for r in rooms.values():
		if not is_instance_valid(r["piece"]):
			continue
		var f: BuildPiece = r["piece"]
		if f.level < piece.level and BuildGrid.cell_of(f.position.x, f.position.z) == BuildGrid.cell_of(piece.position.x, piece.position.z):
			return r
	return {}


func _update_plumes() -> void:
	var wind := Wind.dir_for(game.day)
	for key in plumes:
		if not world.pieces.has(key) or not is_instance_valid(plumes[key]):
			continue
		var p: CPUParticles3D = plumes[key]
		var r := fire_under(key)
		var lit: bool = not r.is_empty() and is_instance_valid(r["spot"]) and r["spot"].is_lit()
		if p.emitting != lit:
			p.emitting = lit
		p.global_position = pot_of(key)
		p.gravity = Vector3(wind.x * 0.32, 0.12, wind.y * 0.32)


## Stand on the pot and you drop straight down onto the hearthstone, black as a boot.
func _chimney_drop(pl: Node3D) -> void:
	if sooty > SOOT_TIME - 1.0 or pl.get("vehicle") != null or pl.get("mount") != null or pl.get("bike") != null:
		return
	for key in plumes:
		if not world.pieces.has(key) or not HearthRules.over_the_pot(pl.global_position, pot_of(key)):
			continue
		var r := fire_under(key)
		if r.is_empty():
			continue
		drop_down(pl, r, pot_of(key))
		return


func drop_down(pl: Node3D, r: Dictionary, pot: Vector3) -> void:
	var fire: BuildPiece = r["piece"]
	FX.burst(self, pot, Color(0.08, 0.07, 0.07), 24, 0.14, 3.0, -3.0, "sphere", 60.0)
	var out := fire.global_position + fire.global_basis.z * 0.55 + Vector3(0, 0.55, 0)
	pl.global_position = out
	pl.set("velocity", fire.global_basis.z * 1.5 + Vector3(0, -2.0, 0))
	sooty = SOOT_TIME
	FX.burst(self, out, Color(0.1, 0.09, 0.08), 40, 0.16, 3.6, -2.0, "sphere", 120.0)
	Sfx.play_on(self, "thud", 0.8)
	Sfx.play_on(self, "cough", 1.1)
	game.shake.emit(0.35)
	game.say("DOWN THE CHIMNEY! You arrive looking like a lump of coal.")


func _wear_soot(delta: float, pl: Node3D) -> void:
	if sooty <= 0.0 or pl == null:
		return
	if _soot_on.is_empty():
		_soot_mat = ShaderMaterial.new()
		_soot_mat.shader = SOOT
		var model = pl.get("_model")
		if model != null:
			for m in (model as Node).find_children("*", "MeshInstance3D", true, false):
				if (m as MeshInstance3D).material_overlay == null:
					(m as MeshInstance3D).material_overlay = _soot_mat
					_soot_on.append(m)
	# Rain and the pond wash it off in a hurry.
	var washing: bool = pl.global_position.y < Terrain.WATER_LEVEL + 0.2 or (Weather.is_wet(game.weather()) and not world.is_covered(pl.global_position))
	sooty = maxf(0.0, sooty - delta * (6.0 if washing else 1.0))
	if _soot_mat != null:
		_soot_mat.set_shader_parameter("amount", clampf(sooty / (SOOT_TIME * 0.6), 0.0, 0.8))
	_puff_t -= delta
	var v = pl.get("velocity")
	if _puff_t <= 0.0 and v != null and (v as Vector3).length() > 1.5:
		_puff_t = 0.3
		FX.burst(self, pl.global_position + Vector3(0, 0.15, 0), Color(0.12, 0.1, 0.09, 0.8), 4, 0.1, 1.0, -0.5, "sphere", 70.0)
	if sooty <= 0.0:
		for m2 in _soot_on:
			if is_instance_valid(m2):
				(m2 as MeshInstance3D).material_overlay = null
		_soot_on.clear()


## The styles of everything within reach of a fire on the same storey (rug, chairs, lanterns...).
func _styles_near(items: Dictionary, fire: Dictionary) -> Array:
	var out: Array = []
	for it in items.values():
		if int(it["l"]) != int(fire["l"]) or not it.has("style"):
			continue
		if Vector2(it["x"] - fire["x"], it["z"] - fire["z"]).length() <= CosyRules.REACH:
			out.append(str(it["style"]))
	return out


## Warm up beside a lit, smoke-free hearth indoors; when the meter fills you are Cosy.
func _cosy(delta: float, pl: Node3D) -> void:
	if pl == null:
		return
	var best: Dictionary = {}
	var bd := 999.0
	for key in rooms:
		var r: Dictionary = rooms[key]
		if not is_instance_valid(r["spot"]) or not is_instance_valid(r["piece"]):
			continue
		var d: float = (r["piece"] as Node3D).global_position.distance_to(pl.global_position)
		var warm := CosyRules.warm_here(r["spot"].is_lit(), r["level"], d, _inside(r, pl.global_position))
		if warm and d < bd:
			bd = d
			best = r
	var warm_now := not best.is_empty() and pl.get("vehicle") == null
	if warm_now:
		var key_of = rooms.find_key(best)
		cosy_comfort = HearthCat.comfort_with_cat(int(best["comfort"]), cats.has(key_of) and is_instance_valid(cats[key_of]))
	var raining := Weather.is_wet(game.weather())
	var rate := CosyRules.fill_rate(cosy_comfort, raining, pl.get("crouching") == true)
	var before := cosy_meter
	cosy_meter = CosyRules.meter_step(cosy_meter, warm_now, rate, delta)
	if cosy_meter >= 1.0 and before < 1.0:
		game.buffs = FoodBuffs.add_buff(game.buffs, "cosy", CosyRules.buff_secs(cosy_comfort))
		cosy_meter = 0.0
		game.say(CosyRules.line(cosy_comfort, raining))
		Sfx.play_on(self, "chime", 0.8)
		for k in 6:
			FX.burst(self, pl.global_position + Vector3(randf_range(-0.4, 0.4), 1.6 + 0.12 * k, randf_range(-0.4, 0.4)), Color(1.0, 0.55, 0.62), 1, 0.12, 0.8, 1.2, "sphere", 20.0)
	elif warm_now:
		_cosy_pulse -= delta
		if _cosy_pulse <= 0.0 and cosy_meter > 0.2:
			_cosy_pulse = lerpf(1.6, 0.6, cosy_meter)
			FX.burst(self, pl.global_position + Vector3(0, 1.8, 0), Color(1.0, 0.7, 0.4, 0.8), 1, 0.07, 0.5, 0.8, "sphere", 20.0)


var _rug_t := 0.0


## Firelight creeps over any rug near a lit fire and flickers with it.
func _warm_rugs(delta: float) -> void:
	_rug_t -= delta
	if _rug_t > 0.0:
		return
	_rug_t = 0.15
	var t := Time.get_ticks_msec() * 0.001
	var flick := CampfireSpot.flicker(t, 1.0)
	for piece in world.pieces.values():
		if not is_instance_valid(piece) or str(BuildWorld.PIECES.get(piece.piece_id, {}).get("style", "")) != "rug":
			continue
		var best := 0.0
		for r in rooms.values():
			if is_instance_valid(r["spot"]) and is_instance_valid(r["piece"]):
				best = maxf(best, CosyRules.rug_glow(r["spot"].is_lit(), (r["piece"] as Node3D).global_position.distance_to(piece.global_position), flick))
		var top := piece.find_child("RugTop", true, false) as MeshInstance3D
		if top != null and top.material_override is ShaderMaterial:
			(top.material_override as ShaderMaterial).set_shader_parameter("warmth", best)


## The nearest rug on the fire's storey within reach of it (a Node3D) or null.
func _rug_near(items: Dictionary, fire: Dictionary) -> Node3D:
	var best: Node3D = null
	var bd := CosyRules.REACH
	for key in items:
		var it: Dictionary = items[key]
		if int(it["l"]) != int(fire["l"]) or str(it.get("style", "")) != "rug" or not world.pieces.has(key):
			continue
		var d := Vector2(it["x"] - fire["x"], it["z"] - fire["z"]).length()
		if d <= bd and is_instance_valid(world.pieces[key]):
			bd = d
			best = world.pieces[key]
	return best


## Gran's tabby moves onto the rug of any lit hearth and leaves when the fire dies or the rug goes.
func _house_cats() -> void:
	for key in rooms:
		var r: Dictionary = rooms[key]
		var rug = r.get("rug")
		var want: bool = is_instance_valid(r["spot"]) and rug != null and is_instance_valid(rug) and HearthCat.lives_here(r["spot"].is_lit(), true)
		var cat = cats.get(key)
		if want and (cat == null or not is_instance_valid(cat)):
			cat = HearthCat.new()
			cat.name = "HearthCat"
			add_child(cat)
			cat.global_position = (rug as Node3D).global_position + Vector3(0.15, 0.12, 0.0)
			cat.rotation.y = 0.6
			cat.set_home(cat.global_position)   # she was added before being moved onto the rug
			cats[key] = cat
		elif not want and cat != null:
			if is_instance_valid(cat):
				cat.queue_free()
			cats.erase(key)
	for key2 in cats.keys():
		if not rooms.has(key2):
			if is_instance_valid(cats[key2]):
				cats[key2].queue_free()
			cats.erase(key2)
