class_name HueHelp
extends RefCounted
## Help sheet content: three drawn cards, star rules and controls.

const CARDS: Array = [
	["look", "Rollers look across", "A roller rides the belt round the canvas. At each stop it looks straight in and wipes the first tile it sees, if the colours match."],
	["tray", "Mind the tray", "A roller that ends its lap with paint left waits in the tray. Tap it to send it round again. If the tray is full, the picture is lost."],
	["pin", "Pins melt", "Grey pins block the view. Wipe the tiles next to a pin and it melts away."],
]


static func build(colors: PackedColorArray, pin_color: Color) -> VBoxContainer:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	for card: Array in CARDS:
		var row: HBoxContainer = Ui.hbox(Ui.GAP)
		var d: HueHelpDiagram = HueHelpDiagram.new()
		d.kind = card[0]
		d.colors = colors
		d.pin_color = pin_color
		d.custom_minimum_size = Vector2(220, 220)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(d)
		var text: VBoxContainer = Ui.vbox(Ui.GAP_S)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(Ui.label(card[1], Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		text.add_child(Ui.label(card[2], Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(text)
		box.add_child(row)
	box.add_child(Ui.label("Stars", Ui.FONT, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(Ui.label(star_rules(), Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	if OS.has_feature("mobile"):
		return box
	box.add_child(Ui.label("Keys", Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(Ui.label("1 to 4 send a lane. Q W E R T send a tray slot. H hint. Shift+R restart. Esc back.", Ui.FONT_TINY, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	return box


static func star_rules() -> String:
	return "3 stars: the tray never holds more than one roller. 2 stars: the tray never fills. 1 star: any clean canvas. Hints never cost stars."
