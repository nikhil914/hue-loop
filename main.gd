extends Shell

var levels: HueLevelSet = load("res://data/levels.tres")


func app_title() -> String:
	return "Hue Loop"


func tagline() -> String:
	return "Send paint rollers round the loop and wipe the picture clean."


func accent() -> Color:
	return Color("#4f8ff0")


func level_count() -> int:
	return levels.levels.size()


func level_name(level: int) -> String:
	var lvl: HueLevel = levels.levels[level]
	return "%d. %s" % [level + 1, lvl.title]


func make_game(level: int) -> Control:
	var lvl: HueLevel = levels.levels[level]
	var view: HueView = HueView.new()
	view.setup(lvl, levels)
	return view
