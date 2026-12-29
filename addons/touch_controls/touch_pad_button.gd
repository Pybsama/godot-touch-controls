class_name TouchPadButton
extends RefCounted
## One round on-screen button: its place, its look and its state. It draws nothing and reads no
## input; TouchPad does both, so every rule here can be tested without a screen.
##
## * It fires on the press, not on the release. Glass gives nothing back, so a button that waits
##   for the thumb to lift feels late.
## * A thumb that lands near a button meant that button: a press within hit_scale x radius counts.
## * Any number of fingers can hold it, and it comes up when the last one lets go.
## * A tap is latched: a press that begins and ends between two frames still reads as held() for
##   one frame, with just_pressed and just_released both true.

## Sent after disabling a pressed button has cleared its hold.
signal hold_cancelled(button: TouchPadButton)

var id := ""
var label := ""
## Drawn instead of the label when set.
var icon: Texture2D = null
var color := Color.WHITE
## In the TouchPad's coordinates.
var center := Vector2.ZERO
var radius := 34.0
## How far out a press still counts, as a multiple of the radius.
var hit_scale := 1.5
## An InputMap action pressed while this button is held. "" for none. Set by TouchPad.bind_actions.
var action := ""
## False: let go immediately, draw grey and ignore new presses.
var enabled := true:
	set(v):
		enabled = v
		if not enabled and pressed:
			reset()
			hold_cancelled.emit(self)

## The fingers holding it: index -> where that finger landed.
var fingers := {}
var pressed := false
## Since the last next_frame(): it went down, it came up. After a quick tap both are true.
var just_pressed := false
var just_released := false

var _latched := false
var _lead := -1                 # the finger drag() follows
var _drag := Vector2.ZERO


func _init(p_id := "", p_label := "", p_color := Color.WHITE) -> void:
	id = p_id
	label = p_label if p_label != "" else p_id
	color = p_color


func distance(p: Vector2) -> float:
	return p.distance_to(center)


## Whether a press at `p` lands on this button, allowing `scale` x radius (hit_scale if negative).
func reaches(p: Vector2, scale := -1.0) -> bool:
	return enabled and distance(p) <= radius * (hit_scale if scale < 0.0 else scale)


func rect() -> Rect2:
	return Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0)


## A finger lands on it. True when that pressed the button (it was up before).
func down(finger: int, p: Vector2) -> bool:
	if not enabled:
		return false
	if not fingers.has(finger):
		fingers[finger] = p
	if pressed:
		return false
	pressed = true
	just_pressed = true
	_latched = true
	_lead = finger
	_drag = Vector2.ZERO
	return true


## A finger holding it moved to `p`.
func slide(finger: int, p: Vector2) -> void:
	if finger == _lead and fingers.has(finger):
		_drag = p - (fingers[finger] as Vector2)


## A finger lets go. True when that released the button (it was the last one).
func up(finger: int) -> bool:
	if not fingers.erase(finger):
		return false
	if fingers.is_empty():
		pressed = false
		just_released = true
		return true
	if finger == _lead:
		_lead = fingers.keys()[0]
		_drag = Vector2.ZERO
	return false


## How far the finger that pressed it has slid since it landed. It keeps its last value after the
## release, until the next press. If that finger lifts while another still holds the button, the
## other one is followed instead, starting from zero until it moves.
func drag() -> Vector2:
	return _drag


## Down now, or tapped since the last next_frame().
func held() -> bool:
	return pressed or _latched


## The end of a frame: forget its edges and its latched tap.
func next_frame() -> void:
	just_pressed = false
	just_released = false
	_latched = false


## Up, with no edges: as if it had never been touched.
func reset() -> void:
	fingers.clear()
	pressed = false
	_lead = -1
	_drag = Vector2.ZERO
	next_frame()
