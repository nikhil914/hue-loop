class_name BackGate
extends RefCounted
## Lets one Back press through once. With button navigation Godot reports a press twice on Android:
## when the key goes down and again from the system's back callback. A back swipe reports it once.

const SAME_PRESS_MS: int = 250
const LONGEST_PRESS_MS: int = 3000

var _acted: bool = false
var _acted_ms: int = -LONGEST_PRESS_MS
var _down: bool = false
var _down_ms: int = -LONGEST_PRESS_MS
var _up_ms: int = -LONGEST_PRESS_MS


## Feed every Back key event, pressed and released. It may come before or after the request.
func key(pressed: bool, now: int) -> void:
	if pressed:
		if now - _acted_ms > SAME_PRESS_MS:
			_acted = false
		_down_ms = now
	else:
		_up_ms = now
	_down = pressed


## Call on every back request. True when the app should go back.
func request(now: int) -> bool:
	var held: bool = _down and now - _down_ms < LONGEST_PRESS_MS
	if _acted and (held or now - _up_ms < SAME_PRESS_MS or now - _acted_ms < SAME_PRESS_MS):
		_acted = false
		return false
	_acted = true
	_acted_ms = now
	return true
