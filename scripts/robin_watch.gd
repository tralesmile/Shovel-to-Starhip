class_name RobinWatch
extends Node
## Run 94: sends robins in. By day, a Wriggly Worm left lying in the open (a few seconds,
## not right under your feet) may bring a robin swooping down to pinch it, and anyone
## playing Gran's Worm Fiddle soon has a robin sitting on the stob, waiting for her share.
## At most two robins at once, with a breather between arrivals. Not at night, not in
## the mine, not on the Moon.

const MAX_ROBINS := 2
const SCAN := 2.0
const GAP := 18.0              ## seconds between robins arriving
const GAP_FIDDLE := 8.0        ## ... shorter while someone is fiddling
const WORM_REST := 3.0         ## a worm must lie this long before a robin notices

var _scan := 1.0
var _gap := 6.0


func _ready() -> void:
	add_to_group("robin_watch")


## Somebody's digging: a garden robin is soon along to see what turns up. Run 95: if the
## robin trusts you (2+ hearts) your friend comes straight away and stays to help.
func dig_noticed() -> void:
	_gap = minf(_gap, 1.5)
	_scan = minf(_scan, 0.5)
	var g := get_node_or_null("/root/Game") as GameState
	if g == null or not RobinFriend.follows(g.robin_hearts):
		return
	var f := friend_robin()
	if f != null:
		f._bored = 0.0
		return
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or Police.is_night(g.time_of_day) or p.global_position.x >= 300.0 or Moon.inside(p.global_position):
		return
	var to := RobinFriend.follow_point(p.global_position, p.global_position + Vector3(randf() - 0.5, 0, randf() - 0.5), 2.2)
	to.y = Critter.ground_y(to.x, to.z)
	var r := send(to, null)
	r.befriend()
	if randf() < 0.5:
		g.say("Your robin flits down to see what you're digging up.")


func friend_robin() -> Robin:
	for r in get_tree().get_nodes_in_group("robin"):
		var rb := r as Robin
		if rb != null and rb.friend and rb.state != Robin.State.FLY_OFF:
			return rb
	return null


## Pure (tested): may a robin come now?
static func can_send(tod: float, robins: int, gap_left: float, place_ok: bool) -> bool:
	return place_ok and not Police.is_night(tod) and robins < MAX_ROBINS and gap_left <= 0.0


func _process(delta: float) -> void:
	_gap -= delta
	_scan -= delta
	if _scan > 0.0:
		return
	_scan = SCAN
	var g := get_node_or_null("/root/Game") as GameState
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if g == null or p == null:
		return
	var pp := p.global_position
	var place_ok := pp.x < 300.0 and not Moon.inside(pp)
	if not can_send(g.time_of_day, get_tree().get_nodes_in_group("robin").size(), _gap, place_ok):
		return
	# Run 95: a stocked Bird Table she has not eaten from today.
	for t in get_tree().get_nodes_in_group("bird_table"):
		var bt := t as BirdTableSpot
		if bt == null or not BirdTableSpot.robin_visits(bt.food, g.robin_fed_day, g.day, g.time_of_day) or _heading_to(bt):
			continue
		if bt.global_position.distance_to(pp) > 60.0:
			continue
		var r := send(bt.perch_point(), null)
		r.table = bt
		_gap = GAP_FIDDLE
		return
	# A humming fiddle with no robin on it yet.
	for f in get_tree().get_nodes_in_group("worm_fiddle"):
		var fs := f as WormFiddleSpot
		if fs == null or not fs.fiddling() or fs.hum < 0.3 or _perched_on(fs) or fs.global_position.distance_to(pp) > 30.0:
			continue
		if randf() < 0.5:
			send(Robin.perch_point(fs), fs)
			_gap = GAP_FIDDLE
			return
	# A worm left lying about.
	for n in get_tree().get_nodes_in_group("pickup"):
		var w := n as WoodLog
		if w == null or w.item_id != "worm" or w.carried or w.is_queued_for_deletion() or w._worm_sink >= 0.0:
			continue
		if w._worm_rest < WORM_REST or w.global_position.distance_to(pp) < 2.6 or w.global_position.distance_to(pp) > 40.0:
			continue
		if randf() < 0.35:
			var r := send(_land_near(w.global_position, pp), null)
			r.target = w
			_gap = GAP
			return


func _heading_to(t: BirdTableSpot) -> bool:
	for r in get_tree().get_nodes_in_group("robin"):
		if (r as Robin).table == t:
			return true
	return false


func _perched_on(f: WormFiddleSpot) -> bool:
	for r in get_tree().get_nodes_in_group("robin"):
		if (r as Robin).perch == f:
			return true
	return false


## A landing spot 0.6 m from the worm on the side away from the farmer.
func _land_near(at: Vector3, player_pos: Vector3) -> Vector3:
	var d := Vector3(at.x - player_pos.x, 0, at.z - player_pos.z)
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	var l := at + d * 0.6
	l.y = Critter.ground_y(l.x, l.z)
	return l


## Launch a robin from the sky toward `land`.
func send(land: Vector3, onto: WormFiddleSpot) -> Robin:
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	var r := Robin.new()
	host.add_child(r)
	var a := randf() * TAU
	r.fly_in(land + Vector3(cos(a) * 14.0, 8.0, sin(a) * 14.0), land, onto)
	return r
