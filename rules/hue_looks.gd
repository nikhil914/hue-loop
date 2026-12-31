class_name HueLooks
extends RefCounted
## Cosmetic looks for the 3D board. Every look is earned by play with a stated condition;
## none is bought or random, and none changes the rules or what a colour means.

const SLOTS: PackedStringArray = ["belt", "sleeve", "finish", "backdrop"]
const SLOT_NAMES: Dictionary = {"belt": "Belt", "sleeve": "Roller sleeves", "finish": "Tile finish", "backdrop": "Backdrop"}

## id: [slot, name, need kind, need amount]. Kind "" means owned from the start.
const ITEMS: Dictionary = {
	"belt_rubber": ["belt", "Black rubber", "", 0],
	"belt_navy": ["belt", "Night blue", "stars", 9],
	"belt_plum": ["belt", "Deep plum", "gallery", 12],
	"belt_ember": ["belt", "Ember", "best_run", 5],
	"sleeve_wool": ["sleeve", "Wool", "", 0],
	"sleeve_sponge": ["sleeve", "Sponge", "points", 2],
	"sleeve_brush": ["sleeve", "Bristle brush", "points", 8],
	"finish_matte": ["finish", "Matte", "", 0],
	"finish_gloss": ["finish", "Gloss", "stars", 20],
	"finish_chalk": ["finish", "Chalk", "points", 5],
	"back_warm": ["backdrop", "Workshop", "", 0],
	"back_dusk": ["backdrop", "Dusk", "gallery", 6],
	"back_mint": ["backdrop", "Mint", "best_streak", 7],
	"back_sunset": ["backdrop", "Sunset", "best_run", 10],
}

## Board slab under the tiles: every tile colour must stand out against it.
const BASE: Color = Color("#1d1838")

const STYLE: Dictionary = {
	"belt_rubber": {"belt": Color("#1f2229"), "belt_edge": Color("#3a3f4c")},
	"belt_navy": {"belt": Color("#151b30"), "belt_edge": Color("#33406b")},
	"belt_plum": {"belt": Color("#21142a"), "belt_edge": Color("#5a3a6e")},
	"belt_ember": {"belt": Color("#2a120e"), "belt_edge": Color("#a8532f")},
	"sleeve_wool": {"sleeve_rough": 0.92, "sleeve_rim": 0.35, "sleeve_bands": 0},
	"sleeve_sponge": {"sleeve_rough": 0.72, "sleeve_rim": 0.15, "sleeve_bands": 1},
	"sleeve_brush": {"sleeve_rough": 0.85, "sleeve_rim": 0.5, "sleeve_bands": 2},
	"finish_matte": {"tile_rough": 0.7, "tile_spec": 0.35, "tile_lift": 0.04},
	"finish_gloss": {"tile_rough": 0.3, "tile_spec": 0.6, "tile_lift": 0.04},
	"finish_chalk": {"tile_rough": 0.95, "tile_spec": 0.2, "tile_lift": 0.15},
	"back_warm": {"back_top": Color("#4f3bc4"), "back_bottom": Color("#1c1450"), "bench": Color("#c08347")},
	"back_dusk": {"back_top": Color("#9a3a92"), "back_bottom": Color("#24124f"), "bench": Color("#8a6bc4")},
	"back_mint": {"back_top": Color("#128f80"), "back_bottom": Color("#0c2f4a"), "bench": Color("#7fae62")},
	"back_sunset": {"back_top": Color("#e8703f"), "back_bottom": Color("#5a1a55"), "bench": Color("#d08a4a")},
}


static func defaults() -> Dictionary:
	return {"belt": "belt_rubber", "sleeve": "sleeve_wool", "finish": "finish_matte", "backdrop": "back_warm"}


static func ids_in(slot: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: String in ITEMS:
		if String(ITEMS[id][0]) == slot:
			out.append(id)
	return out


static func name_of(id: String) -> String:
	return String(ITEMS[id][1]) if ITEMS.has(id) else id


## progress: {"stars", "gallery", "points", "best_streak", "best_run"} as ints.
static func unlocked(id: String, progress: Dictionary) -> bool:
	if not ITEMS.has(id):
		return false
	var kind: String = ITEMS[id][2]
	return kind == "" or int(progress.get(kind, 0)) >= int(ITEMS[id][3])


static func need_text(id: String) -> String:
	var kind: String = ITEMS[id][2]
	var n: int = ITEMS[id][3]
	match kind:
		"stars":
			return "Earn %d stars" % n
		"gallery":
			return "Clean %d different pictures" % n
		"points":
			return "All daily goals done on %d days" % n if n > 1 else "All daily goals done once"
		"best_streak":
			return "Reach a %d-day streak" % n
		"best_run":
			return "Win %d pictures in a row" % n
	return "Owned"


static func progress_of(id: String, progress: Dictionary) -> Vector2i:
	var kind: String = ITEMS[id][2]
	return Vector2i(mini(int(progress.get(kind, 0)), int(ITEMS[id][3])), int(ITEMS[id][3]))


static func newly_unlocked(before: Dictionary, after: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: String in ITEMS:
		if not unlocked(id, before) and unlocked(id, after):
			out.append(id)
	return out


## Locked look closest to done, as {"id", "have", "need"}, or empty when all are owned.
static func next_unlock(progress: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_frac: float = -1.0
	for id: String in ITEMS:
		if unlocked(id, progress):
			continue
		var p: Vector2i = progress_of(id, progress)
		var f: float = float(p.x) / float(maxi(p.y, 1))
		if f > best_frac:
			best_frac = f
			best = {"id": id, "have": p.x, "need": p.y}
	return best


## Equipped looks, falling back to defaults for anything unknown or locked.
static func equipped(saved: Dictionary, progress: Dictionary) -> Dictionary:
	var out: Dictionary = defaults()
	for slot: String in SLOTS:
		var id: String = str(saved.get(slot, ""))
		if ITEMS.has(id) and String(ITEMS[id][0]) == slot and unlocked(id, progress):
			out[slot] = id
	return out


## Merged style values for the equipped looks.
static func style(equipped_looks: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for slot: String in SLOTS:
		var id: String = str(equipped_looks.get(slot, defaults()[slot]))
		if not STYLE.has(id):
			id = defaults()[slot]
		out.merge(STYLE[id], true)
	return out


## Tile colour as shown with a finish: lifted towards white because shading darkens it.
static func lifted(c: Color, lift: float) -> Color:
	return c.lerp(Color.WHITE, lift)


## WCAG contrast ratio of two colours.
static func contrast(a: Color, b: Color) -> float:
	var la: float = a.srgb_to_linear().get_luminance()
	var lb: float = b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
