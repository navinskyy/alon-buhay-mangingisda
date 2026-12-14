class_name UIAnim
extends RefCounted
## Small UI motions: panels pop in with a gentle overshoot, labels slide in.
## Tweens run while the game is paused (menus pause it).

const POP_TIME: float = 0.18


## Scales a panel up from 92% and fades it in. Closing stays instant, so the
## game never waits on an animation to accept input.
static func pop_in(control: Control) -> void:
	if control == null:
		return
	control.pivot_offset = control.size / 2.0
	control.scale = Vector2(0.92, 0.92)
	control.modulate.a = 0.0
	var tween: Tween = control.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(control, ^"scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"modulate:a", 1.0, POP_TIME * 0.7)


## Slides a control up by `distance` pixels into place while fading in.
static func slide_in(control: Control, distance: float = 8.0, time: float = 0.22) -> Tween:
	var home: float = control.get_meta(&"home_y", control.position.y)
	control.set_meta(&"home_y", home)
	control.position.y = home + distance
	var tween: Tween = control.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(control, ^"position:y", home, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"modulate:a", 1.0, time * 0.8)
	return tween
