class_name EffectsClock
extends RefCounted
## Time for board effects. Hit stop lives here, so Engine.time_scale and the game's own step
## clock are never touched. Trauma (0..1) drives a smooth camera shake: shake = trauma squared.

const TRAUMA_DECAY: float = 0.5
const MAX_HIT_STOP: float = 0.09

var reduce_motion: bool = false
## 0 off, 0.5 low, 1 full.
var shake_scale: float = 1.0
var trauma: float = 0.0
## Effect time; stands still during a hit stop.
var time: float = 0.0

var _real: float = 0.0
var _stop: float = 0.0


static func shake_scale_for(setting: String) -> float:
	match setting:
		"off":
			return 0.0
		"low":
			return 0.5
	return 1.0


## Advances by real time and returns the effect delta for this frame (0 while stopped).
func advance(real_delta: float) -> float:
	_real += real_delta
	trauma = maxf(0.0, trauma - TRAUMA_DECAY * real_delta)
	if _stop > 0.0:
		var used: float = minf(_stop, real_delta)
		_stop -= used
		var rest: float = real_delta - used
		time += rest
		return rest
	time += real_delta
	return real_delta


func hit_stop(seconds: float) -> void:
	if reduce_motion:
		return
	_stop = maxf(_stop, clampf(seconds, 0.0, MAX_HIT_STOP))


func stopped() -> bool:
	return _stop > 0.0


func add_trauma(amount: float) -> void:
	if reduce_motion or shake_scale <= 0.0:
		return
	trauma = minf(1.0, trauma + amount)


## x and y offsets and roll, each in -1..1, already scaled by trauma and the Shake setting.
func shake() -> Vector3:
	var k: float = trauma * trauma * shake_scale
	if k <= 0.0 or reduce_motion:
		return Vector3.ZERO
	return Vector3(_wave(_real, 1.0), _wave(_real, 2.3), _wave(_real, 3.7)) * k


## Smooth stand-in for noise: two incommensurate sines per axis.
static func _wave(t: float, seed: float) -> float:
	return sin(t * 17.0 + seed * 13.1) * 0.6 + sin(t * 29.0 + seed * 7.3) * 0.4
