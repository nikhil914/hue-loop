extends SceneTree
## Writes res://data/levels.tres. Run: godot --headless --path apps/hue_loop -s res://tools/make_levels.gd

const PICTURES: Array = [
	["Heart", 2, 5, 8, [
		".rr..rr.",
		"rwrrrrrr",
		"rrrrrrrr",
		"rrrrrrrr",
		".rrrrrr.",
		"..rrrr..",
		"...rr...",
	]],
	["Leaf", 2, 5, 8, [
		"....ggg.",
		"..ggggg.",
		".gggyggg",
		".ggyggg.",
		".gygggg.",
		"..ggg...",
		".k......",
		"k.......",
	]],
	["Fish", 2, 5, 9, [
		"..........",
		"...oooo...",
		".ooooooo.y",
		"oowkoooyyy",
		"ooooooooyy",
		".ooooooo.y",
		"...oooo...",
	]],
	["Mushroom", 3, 5, 9, [
		"...rrrr...",
		"..rrwwrr..",
		".rrrrrrrr.",
		"rwwrrrrwwr",
		"rrrrrrrrrr",
		"...wwww...",
		"...wwww...",
		"...wwww...",
		"..kkkkkk..",
	]],
	["Rocket", 3, 5, 10, [
		"....ww....",
		"...wwww...",
		"...wbbw...",
		"..wwbbww..",
		"..wwwwww..",
		"..wwrrww..",
		"..wwwwww..",
		".rwwwwwwr.",
		"rrwwwwwwrr",
		"rr.#oo#.rr",
		"....oo....",
		"....yy....",
	]],
	["Cup", 3, 5, 10, [
		".w.w.w....",
		"..w.w.....",
		"bbbbbbbb..",
		"bwwwwwwbbb",
		"bwwkkwwb.b",
		"bwwwwwwbbb",
		"bbbbbbbb..",
		".bbbbbb...",
		"pppppppppp",
	]],
	["Sun", 3, 5, 10, [
		".....y.....",
		".y...y...y.",
		"..y.ooo.y..",
		"...ooooo...",
		"..ooyyyoo..",
		"yyoyy#yyoyy",
		"..ooyyyoo..",
		"...ooooo...",
		"..y.ooo.y..",
		".y...y...y.",
		".....y.....",
	]],
	["House", 3, 4, 10, [
		".....r.....",
		"....rrr....",
		"...rrrrr...",
		"..rrrrrrr..",
		".rrrrrrrrr.",
		"..wwwwwww..",
		"..wbbwkkw..",
		"..wbbwkkw..",
		"..ww#wkkw..",
		"..wwwwkkw..",
		"ggggggggggg",
	]],
	["Cat", 4, 4, 10, [
		".o........o.",
		".oo......oo.",
		".oooooooooo.",
		"oooooooooooo",
		"oogoooooogoo",
		"oogoooooogoo",
		"ooooopoooooo",
		".oowooooowo.",
		"..ooowwooo..",
		"...oooooo...",
	]],
	["Boat", 4, 4, 10, [
		".....w......",
		".....ww.....",
		".....www....",
		".....wwww...",
		".....wwwww..",
		".....k......",
		"kkkkkkkkkkkk",
		".kk#kk#kk#k.",
		"..kkkkkkkk..",
		"bbbbbbbbbbbb",
	]],
	["Flower", 4, 4, 10, [
		"....pppp....",
		"...pppppp...",
		".pp.pppp.pp.",
		"pppp.pp.pppp",
		"pppppyyppppp",
		".pppyyyyppp.",
		".pppyyyyppp.",
		"pppppyyppppp",
		"pppp.gg.pppp",
		".pp..gg..pp.",
		".....gg.....",
		"...gggggg...",
	]],
	["Key", 4, 4, 8, [
		"...yyyy.....",
		"..yy##yy....",
		"..y#..#y....",
		"..yy##yy....",
		"...ywyy.....",
		"....yy......",
		"....yy......",
		"....yyoo....",
		"....yy......",
		"....yyo.....",
		"....yy......",
	]],
]


func _init() -> void:
	var set: HueLevelSet = HueLevelSet.new()
	set.letters = "roygbpwk"
	set.colors = PackedColorArray([
		Color("#ef5350"), Color("#ffa040"), Color("#ffd84d"), Color("#5cc56b"),
		Color("#4f8ff0"), Color("#ad6fe8"), Color("#f2f2f5"), Color("#9a6a44"),
	])
	for i: int in PICTURES.size():
		var p: Array = PICTURES[i]
		var lvl: HueLevel = HueLevel.new()
		lvl.title = p[0]
		lvl.lanes = p[1]
		lvl.tray = p[2]
		lvl.charge = p[3]
		lvl.belt = 5
		lvl.seed = 1000 + i * 37
		lvl.rows = PackedStringArray(p[4])
		set.levels.append(lvl)
	var err: Error = ResourceSaver.save(set, "res://data/levels.tres")
	print("saved levels: %d (err %d)" % [set.levels.size(), err])
	quit()
