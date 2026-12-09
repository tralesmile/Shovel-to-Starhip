class_name PaintRules
extends RefCounted
## Gran's paint pots (all tested): mixed from things you grow and dig, brushed onto anything you
## built out of timber or stone with the Builder tool. One pot is eight pieces' worth.

const DABS := 8
const SCRAPER := "paint_scrape"
const ORDER := ["paint_red", "paint_gold", "paint_green", "paint_blue", "paint_plum", "paint_white", "paint_black"]
const PAINTS := {
	"paint_red": {"name": "Barn Red Paint", "color": Color(0.74, 0.17, 0.13), "in": {"tomato": 2, "stone": 1}},
	"paint_gold": {"name": "Marigold Paint", "color": Color(0.96, 0.66, 0.1), "in": {"carrot": 2, "stone": 1}},
	"paint_green": {"name": "Sunmint Paint", "color": Color(0.3, 0.66, 0.46), "in": {"sunmint": 2, "stone": 1}},
	"paint_blue": {"name": "Gemstone Blue Paint", "color": Color(0.22, 0.45, 0.82), "in": {"gem": 1, "stone": 2}},
	"paint_plum": {"name": "Toadstool Plum Paint", "color": Color(0.56, 0.24, 0.55), "in": {"sporecap": 2, "stone": 1}},
	"paint_white": {"name": "Chalk Whitewash", "color": Color(0.95, 0.93, 0.85), "in": {"stone": 4}},
	"paint_black": {"name": "Soot Black Paint", "color": Color(0.14, 0.13, 0.15), "in": {"charcoal": 2, "stone": 1}},
}


static func is_paint(id: String) -> bool:
	return PAINTS.has(id)


static func color_of(id: String) -> Color:
	return PAINTS[id]["color"] if PAINTS.has(id) else Color(0.8, 0.8, 0.8)


static func name_of(id: String) -> String:
	if id == SCRAPER:
		return "Paint Scraper"
	return PAINTS[id]["name"] if PAINTS.has(id) else id


## Timber and stone building parts take paint.
static func paintable(style: String) -> bool:
	return style in BuildKit.STYLES


## Everything the Builder tool can hold, in F order: the pieces you own, then the pots you own,
## then the scraper (once you own paint or have painted something).
static func choices(inv: Dictionary, anything_painted: bool) -> Array:
	var out: Array = []
	for id in BuildWorld.PIECE_ORDER:
		if int(inv.get(id, 0)) > 0:
			out.append(id)
	var pots := false
	for p in ORDER:
		if int(inv.get(p, 0)) > 0:
			out.append(p)
			pots = true
	if pots or anything_painted:
		out.append(SCRAPER)
	return out


static func next_choice(current: String, inv: Dictionary, anything_painted: bool) -> String:
	var list := choices(inv, anything_painted)
	if list.is_empty():
		return BuildWorld.next_piece(current, 1, inv)
	return list[posmod(list.find(current) + 1, list.size())]


## Which built part a brush held at `player`, facing `yaw`, would touch: its slot key or "".
## `want` is the storey you mean (where you stand, plus T).
static func target(items: Dictionary, player: Vector3, yaw: float, want: int) -> String:
	var tip := Vector2(player.x + sin(yaw) * 1.4, player.z + cos(yaw) * 1.4)
	var best := ""
	var best_score := 2.6
	for key in items:
		var it: Dictionary = items[key]
		if not paintable(str(it["style"])):
			continue
		var score := tip.distance_to(Vector2(it["x"], it["z"])) + 1.1 * absi(int(it["l"]) - want)
		if it["kind"] == "floor":
			score += 0.8   # you usually mean the wall, not the boards underfoot
		if score < best_score:
			best_score = score
			best = key
	return best


static func prompt_for(id: String, owned: int, key: String, current: String) -> String:
	if key == "":
		return "%s: face something you built   {build_level} storey   {build_cycle} switch" % name_of(id)
	if id == SCRAPER:
		var what := "Scrape it back to bare" if current != "" else "Nothing to scrape here"
		return "[E] %s   {build_level} storey   {build_cycle} switch" % what
	if owned <= 0:
		return "Out of %s - mix more at the workbench   {build_cycle} switch" % name_of(id)
	if current == id:
		return "Already %s   {build_level} storey   {build_cycle} switch" % name_of(id)
	return "[E] Brush on %s (%d dabs)   {build_level} storey   {build_cycle} switch" % [name_of(id), owned]
