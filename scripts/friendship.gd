class_name Friendship
extends RefCounted
## Townsfolk friendship (Stardew-style): a chat a day, a gift a day, a daily favour each and
## morning parcels from good friends. Pure logic over a plain Dictionary (saved as Game.friends).

const FOLK := ["Pip", "Dame Gertrude", "Bork"]
const PER_HEART := 100
const MAX_HEARTS := 5
const CHAT_POINTS := 20
const GIFT_POINTS := {"love": 80, "like": 45, "okay": 20, "hate": -30}
const FAVOUR_POINTS := 60
const CAUGHT_POINTS := -100
const PARCEL_HEARTS := 2     ## from this many hearts, a friend leaves parcels on your doorstep
const PARCEL_EVERY := 2      ## mornings between one friend's parcels
const BLIND_HEARTS := 4      ## from this many hearts, a friend is slow to "notice" your hands

## Gifts you can make for a particular someone (also workbench recipes).
const CRAFTED_GIFTS := ["meadow_bouquet", "whittled_duck", "veggie_pie"]

const DATA := {
	"Pip": {
		"voice": 1.38,
		"love": ["meadow_bouquet", "frog", "gem"],
		"like": ["butterfly", "sunmint", "firefly", "turnip", "grasshopper", "firefly_jar"],
		"hate": ["boot", "stone"],
		"hint": "adores bouquets, frogs, shiny things and bouncy stews",
	},
	"Dame Gertrude": {
		"voice": 1.02,
		"love": ["veggie_pie", "tomato", "polished_gem"],
		"like": ["egg", "carrot", "turnip", "meadow_bouquet", "trout", "rabbit_stew"],
		"hate": ["frog", "grasshopper", "boot"],
		"hint": "adores veggie pie, a ripe tomato and hearty stamina stews",
	},
	"Bork": {
		"voice": 0.68,
		"love": ["whittled_duck", "rabbit_stew", "boot"],
		"like": ["cooked_meat", "wood", "plank", "stone", "carp", "trout", "egg"],
		"hate": ["butterfly", "sunmint", "meadow_bouquet"],
		"hint": "adores wooden ducks, truffly stews and, somehow, old boots",
	},
}

## Everyday chatter, any heart level.
const CHATTER := {
	"Pip": ["I've been training a snail. Week three. He's nearly sat down.", "If you plant a coin, do you get a money tree? Asking after the fact.", "The pond frogs know things. They just won't say."],
	"Dame Gertrude": ["Posture, dear. The turnips can tell.", "I have judged forty-one vegetable shows and been chased out of two.", "A tidy drawer is a tidy mind. Stay out of both."],
	"Bork": ["Bork think rocks are just slow potatoes.", "Today Bork carried a log nowhere. Very peaceful.", "You smell of hay. Is compliment."],
}

## One story scene per heart, 1 to 5: each townsperson's own thread of Gran's rocket.
const SCENES := {
	"Pip": [
		["Oh! You're Gran's grandkid. I used to hold her spanners.", "By 'hold' I mean 'lose'. She was very patient about it."],
		["Gran drew the rocket on a napkin first. I kept the napkin.", "...I also sneezed in the napkin. The left booster is mostly guesswork."],
		["I'm too small to reach the pedals on anything. Cars. Bikes. Life.", "Gran said a rocket has no pedals. That's when I got interested."],
		["Between us: I've got one eye shut when you're 'visiting' drawers.", "Even mine. I've counted my buttons, though. So."],
		["When you go to the Moon, wave. I'll be the very small dot waving back.", "I've been practising. Look. LOOK how big I can wave."],
	],
	"Dame Gertrude": [
		["I knew your grandmother. She cheated at the County Vegetable Show.", "Allegedly. Her marrow had a suspicious number of rivets."],
		["The 'marrow' was a fuel tank. She entered a fuel tank and won second prize.", "I won third. I have never recovered."],
		["In my youth I was to be a navigator. The only sea here is the pond.", "I have navigated it three thousand times. It is round."],
		["I find my eyesight fades terribly when a friend is up to mischief.", "Terribly. For a short while. Do not push it."],
		["I have drawn you a star chart, in ink, with corrections in red.", "The Moon is the large one. I underlined it."],
	],
	"Bork": [
		["Bork not talk much to new people. This is Bork talking much.", "Hello."],
		["Gran asked Bork to hold rocket up while paint dry.", "Bork held. Eleven hours. Good day."],
		["Bork scared of one thing. Not bear. Not dark.", "Cheese with holes. What lives in holes? Nobody say."],
		["Bork see you take spoon. Bork see nothing. Bork have two moods about this.", "Today is nothing mood."],
		["If Moon cheese has holes... you look first. Tell Bork.", "Then Bork not scared. Friend already looked."],
	],
}

const REACTIONS := {
	"Pip": {"love": "FOR ME?! I'm going to name it and tell it everything!", "like": "Ooh, nice. It goes in the Good Pocket.", "okay": "A thing! I do collect things.", "hate": "Oh. It's... did I do something to you?", "again": "Two presents in one day? My heart can't. Tomorrow!"},
	"Dame Gertrude": {"love": "Oh, my. Oh, that is magnificent. Don't look at me.", "like": "Most thoughtful. You were raised by at least one wolf with manners.", "okay": "How... practical.", "hate": "I shall pretend this did not happen, for both our sakes.", "again": "One gift a day, dear. Anything more is a bribe."},
	"Bork": {"love": "BORK. BEST. DAY.", "like": "Good thing. Bork keep.", "okay": "Is object. Thank you for object.", "hate": "Bork's nose say no.", "again": "Bork's arms full. Tomorrow."},
}

## Daily favours: [item, count, line].
const FAVOURS := {
	"Pip": [["sunmint", 1, "My snail has a sniffle. One Sunmint, please!"], ["frog", 1, "I need a frog for a very small business meeting."], ["turnip", 2, "Two turnips. One to eat, one to confide in."], ["wood", 4, "I'm building a snail ramp. Four wood!"]],
	"Dame Gertrude": [["egg", 2, "My sponge cake requires two eggs and your discretion."], ["carrot", 2, "Two carrots, straight ones. I have standards."], ["turnip", 3, "Three turnips for the show practice table."], ["plank", 4, "My shelf of rosettes has collapsed. Four planks."]],
	"Bork": [["wood", 6, "Bork's chair is now firewood. Six wood make new chair."], ["stone", 5, "Five stone. For sitting near."], ["egg", 1, "One egg. Bork want hold it. Gently."], ["plank", 5, "Five planks. Bork make secret thing."]],
}

## What turns up in a parcel: [item, count at 2 hearts, extra per heart above that].
const PARCELS := {
	"Pip": [["turnip_seed", 3, 1], ["sunmint", 1, 0]],
	"Dame Gertrude": [["carrot_seed", 2, 1], ["tomato_seed", 1, 1]],
	"Bork": [["wood", 5, 2], ["stone", 4, 2]],
}


static func blank() -> Dictionary:
	return {"pts": 0, "scene": 0, "chat_day": 0, "gift_day": 0, "favour_day": 0, "parcel_day": 0, "met": false}


## The (created on demand) record for one townsperson.
static func rec(friends: Dictionary, who: String) -> Dictionary:
	if not friends.has(who):
		friends[who] = blank()
	return friends[who]


## Restore from JSON (numbers come back as floats; unknown people are dropped).
static func sanitize(data: Variant) -> Dictionary:
	var out := {}
	if typeof(data) != TYPE_DICTIONARY:
		return out
	for who in FOLK:
		if not data.has(who) or typeof(data[who]) != TYPE_DICTIONARY:
			continue
		var r := blank()
		var src: Dictionary = data[who]
		for k in ["chat_day", "gift_day", "favour_day", "parcel_day"]:
			r[k] = maxi(0, int(src.get(k, 0)))
		r["pts"] = clampi(int(src.get("pts", 0)), 0, PER_HEART * MAX_HEARTS)
		r["scene"] = clampi(int(src.get("scene", 0)), 0, MAX_HEARTS)
		r["met"] = bool(src.get("met", false))
		out[who] = r
	return out


static func hearts_for(points: int) -> int:
	return clampi(points / PER_HEART, 0, MAX_HEARTS)


static func hearts(friends: Dictionary, who: String) -> int:
	return hearts_for(int(rec(friends, who)["pts"]))


## Hearts as a fraction, for the half-filled heart in the talk box.
static func heart_fill(points: int, index: int) -> float:
	return clampf(float(points - index * PER_HEART) / PER_HEART, 0.0, 1.0)


static func add_points(friends: Dictionary, who: String, amount: int) -> int:
	var r := rec(friends, who)
	r["pts"] = clampi(int(r["pts"]) + amount, 0, PER_HEART * MAX_HEARTS)
	return int(r["pts"])


## Pages for pressing [E] on someone. The first chat of a day earns points, and each newly reached
## heart plays its story scene once. Returns {"pages", "gained", "scene"}.
static func chat(friends: Dictionary, who: String, day: int, bark: String = "") -> Dictionary:
	var r := rec(friends, who)
	var gained := 0
	var pages: Array = []
	if not bool(r["met"]):
		r["met"] = true
	if int(r["chat_day"]) != day:
		r["chat_day"] = day
		var before := int(r["pts"])
		gained = add_points(friends, who, CHAT_POINTS) - before
	var h := hearts_for(int(r["pts"]))
	var scene := int(r["scene"])
	if scene < h:
		pages.append_array(SCENES[who][scene])
		r["scene"] = scene + 1
		return {"pages": pages, "gained": gained, "scene": scene + 1}
	if gained == 0 and bark != "":
		pages.append(bark)
	else:
		var pool: Array = CHATTER[who]
		pages.append(pool[posmod(day + FOLK.find(who), pool.size())])
		if scene == 0:
			pages.append("(Psst: %s %s. A gift a day goes a long way.)" % [who, DATA[who]["hint"]])
	return {"pages": pages, "gained": gained, "scene": 0}


## Stews are judged by flavour (see StewPot): each person has a weight per flavour kind, a stew
## scores the sum of its two kinds. 3+ loves it, 1-2 likes it, -2 or less hates it.
const STEW_FLAVOUR := {
	"Pip": {"spring": 2, "nose": 1, "stamina": -1},
	"Dame Gertrude": {"stamina": 2, "speed": 1, "spring": -1},
	"Bork": {"nose": 2, "stamina": 1, "speed": -1},
}


## Score of a stew for one person, or -99 for Scorched Sludge. Not a stew: 0.
static func stew_score(who: String, item_id: String) -> int:
	if item_id == "stew_sludge":
		return -99
	if not item_id.begins_with("stew_"):
		return 0
	var w: Dictionary = STEW_FLAVOUR.get(who, {})
	var total := 0
	for k in item_id.substr(5).split("_"):
		total += int(w.get(k, 0))
	return total


## "love", "like", "okay", "hate", or "" for things that cannot be given away.
static func taste(who: String, item_id: String) -> String:
	if not giftable(item_id):
		return ""
	if item_id.begins_with("stew_"):
		var sc := stew_score(who, item_id)
		return "love" if sc >= 3 else ("like" if sc >= 1 else ("hate" if sc <= -2 else "okay"))
	var d: Dictionary = DATA[who]
	for t in ["love", "like", "hate"]:
		if (d[t] as Array).has(item_id):
			return t
	return "okay"


## Things you can hand over: anything that sells (no tools, seeds or stolen goods), plus crafted gifts.
static func giftable(item_id: String) -> bool:
	if not GameState.ITEMS.has(item_id):
		return false
	var it: Dictionary = GameState.ITEMS[item_id]
	return not it.get("loot", false) and int(it.get("sell", 0)) > 0


## What you could give `who` from your pockets, with their favourites first.
static func gift_options(inv: Dictionary, who: String) -> Array:
	var rank := {"love": 0, "like": 1, "okay": 2, "hate": 3}
	var out: Array = []
	for id in inv.keys():
		if int(inv[id]) > 0 and giftable(id):
			out.append(id)
	out.sort_custom(func(a, b):
		var ra: int = rank[taste(who, a)]
		var rb: int = rank[taste(who, b)]
		return ra < rb if ra != rb else str(a) < str(b))
	return out


static func can_gift(friends: Dictionary, who: String, day: int) -> bool:
	return int(rec(friends, who)["gift_day"]) != day


## Hand over one item (the caller removes it from the pockets when "ok").
## Returns {"ok", "taste", "points", "line"}.
static func give(friends: Dictionary, who: String, item_id: String, day: int) -> Dictionary:
	var t := taste(who, item_id)
	if t == "":
		return {"ok": false, "taste": "", "points": 0, "line": ""}
	if not can_gift(friends, who, day):
		return {"ok": false, "taste": "", "points": 0, "line": REACTIONS[who]["again"]}
	var r := rec(friends, who)
	r["gift_day"] = day
	var before := int(r["pts"])
	var gained: int = add_points(friends, who, GIFT_POINTS[t]) - before
	return {"ok": true, "taste": t, "points": gained, "line": REACTIONS[who][t]}


## Today's favour for one person: the same all day, different from day to day.
static func favour(who: String, day: int) -> Dictionary:
	var pool: Array = FAVOURS[who]
	var f: Array = pool[posmod(day * 3 + FOLK.find(who), pool.size())]
	var sell := int(GameState.ITEMS[f[0]]["sell"])
	return {"item": f[0], "n": f[1], "line": f[2], "pay": favour_pay(sell, f[1])}


## A favour always pays clearly better than the sell bin.
static func favour_pay(sell: int, n: int) -> int:
	return int(ceil(sell * n * 1.5)) + 20


static func favour_open(friends: Dictionary, who: String, day: int) -> bool:
	return int(rec(friends, who)["favour_day"]) != day


static func favour_ready(friends: Dictionary, inv: Dictionary, who: String, day: int) -> bool:
	if not favour_open(friends, who, day):
		return false
	var f := favour(who, day)
	return int(inv.get(f["item"], 0)) >= int(f["n"])


## Hand in today's favour. Returns the favour (the caller takes items and pays) or {}.
static func complete_favour(friends: Dictionary, inv: Dictionary, who: String, day: int) -> Dictionary:
	if not favour_ready(friends, inv, who, day):
		return {}
	rec(friends, who)["favour_day"] = day
	add_points(friends, who, FAVOUR_POINTS)
	return favour(who, day)


## Being caught red-handed by someone hurts.
static func caught(friends: Dictionary, who: String) -> int:
	if not FOLK.has(who):
		return 0
	var before := int(rec(friends, who)["pts"])
	return before - add_points(friends, who, CAUGHT_POINTS)


## How fast this person's suspicion fills: good friends are conveniently slow.
static func suspicion_mult(friends: Dictionary, who: String) -> float:
	if not friends.has(who):
		return 1.0
	return 0.4 if hearts_for(int(friends[who]["pts"])) >= BLIND_HEARTS else 1.0


## Contents of the parcels due this morning: [{"from", "items": {id: n}}]. Marks them sent.
static func morning_parcels(friends: Dictionary, day: int) -> Array:
	var out: Array = []
	for who in FOLK:
		if not friends.has(who):
			continue
		var r: Dictionary = friends[who]
		var h := hearts_for(int(r["pts"]))
		if h < PARCEL_HEARTS or day - int(r["parcel_day"]) < PARCEL_EVERY:
			continue
		r["parcel_day"] = day
		var items := {}
		for e in PARCELS[who]:
			items[e[0]] = int(e[1]) + int(e[2]) * (h - PARCEL_HEARTS)
		out.append({"from": who, "items": items})
	return out
