class_name HueLevelSet
extends Resource

@export var letters: String = "roygbpwk"
@export var colors: PackedColorArray = PackedColorArray()
@export var pin_color: Color = Color(0.45, 0.47, 0.52)
## Seconds per conveyor step.
@export var step_seconds: float = 0.07
@export var levels: Array[HueLevel] = []
