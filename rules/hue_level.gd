class_name HueLevel
extends Resource
## One picture and its tuning. Rows use HueLevelSet.letters for colours, "#" for pins and "." for empty.

@export var title: String = ""
@export var rows: PackedStringArray = PackedStringArray()
@export var lanes: int = 2
@export var tray: int = 5
@export var belt: int = 5
@export var charge: int = 8
@export var seed: int = 1
