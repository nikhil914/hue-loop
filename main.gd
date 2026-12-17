extends Shell

var levels: HueLevelSet = load("res://data/levels.tres")


func app_title() -> String:
	return "Hue Loop"


func tagline() -> String:
	return "Send paint rollers round the canvas and wipe the picture clean."


func accent() -> Color:
	return Color("#4f8ff0")


func level_count() -> int:
	return levels.levels.size()


func level_name(level: int) -> String:
	var lvl: HueLevel = levels.levels[level]
	return "%d · %s" % [level + 1, lvl.title]


func make_game(level: int) -> Control:
	var lvl: HueLevel = levels.levels[level]
	var view: HueView = HueView.new()
	view.setup(lvl, levels, level)
	return view


func level_preview(level: int, reveal: int) -> Control:
	var pic: HuePicture = HuePicture.new()
	pic.level = levels.levels[level]
	pic.level_set = levels
	pic.reveal = reveal
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


func help_content() -> Control:
	return HueHelp.build(levels.colors, levels.pin_color)


func star_rules() -> String:
	return HueHelp.star_rules()


func win_title() -> String:
	return "Clean canvas!"


func lose_title() -> String:
	return "Tray overflowed"


func lose_tip() -> String:
	return "Tip: send rollers whose colour is showing at the edge, and keep a slot free."
