extends "res://tests/test_case.gd"
## TouchPadStick and TouchPadButton by themselves: shaping, anchoring, trailing, latched taps, a
## button held by several fingers.


func run() -> void:
	_shaping()
	_stick()
	_button()
	finished = true


func _shaping() -> void:
	section("the stick's shaping")
	eq(TouchPadStick.shape(Vector2(10, 0), 44, 12), Vector2.ZERO, "inside the dead zone")
	near(TouchPadStick.shape(Vector2(13, 0), 44, 12).length(), 1.0 / 32.0, "just past it, the output starts near zero")
	near(TouchPadStick.shape(Vector2(0, 100), 44, 12).length(), 1.0, "past the rim, full")
	check(TouchPadStick.shape(Vector2(3, -4), 5, 0).is_equal_approx(Vector2(0.6, -0.8)), "the direction is kept")
	near(TouchPadStick.shape(Vector2(28, 0), 44, 12, 2.0).length(), 0.25, "a curve of 2 makes a half lean a quarter")
	near(TouchPadStick.shape(Vector2(44, 0), 44, 12, 2.0).length(), 1.0, "...and leaves a full lean full")

	section("eight and four ways")
	for want: Vector2i in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0),
			Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
		eq(TouchPadStick.sector8(Vector2(want) * 20.0, 12), want, "towards %s" % want)
	eq(TouchPadStick.sector8(Vector2(5, 5), 12), Vector2i.ZERO, "inside the dead zone")
	eq(TouchPadStick.sector8(Vector2.ZERO, 0), Vector2i.ZERO, "no lean and no dead zone")
	var s := TouchPadStick.new()
	s.begin(0, Vector2.ZERO)
	s.move(Vector2(20, -25))
	eq(s.direction8(), Vector2i(1, -1), "a diagonal in eight ways")
	eq(s.direction4(), Vector2i(0, -1), "...is its stronger axis in four")


func _stick() -> void:
	section("a floating stick")
	var s := TouchPadStick.new()
	s.radius = 40
	s.margin = 10
	s.clamp_rect = Rect2(0, 200, 300, 160)
	s.begin(1, Vector2(150, 280))
	eq(s.centre, Vector2(150, 280), "centres under the thumb")
	eq(s.vector(), Vector2.ZERO, "and reads nothing yet")
	s.end()
	s.begin(1, Vector2(5, 355))
	eq(s.centre, Vector2(50, 310), "in a corner, the centre is pulled in to leave room for a full lean")
	s.end()
	s.begin(1, Vector2(100, 280))
	s.move(Vector2(250, 280))
	near(s.at.distance_to(s.centre), s.radius * s.follow, "a thumb far past the rim drags the centre after it")
	check(s.knob().is_equal_approx(s.centre + Vector2(40, 0)), "the knob stays inside the ring")
	s.move(Vector2(160, 280))
	check(s.vector().x < 0.0, "so turning back reads at once")
	s.move(Vector2(250, 280))
	check(s.beyond(1.15), "beyond the rim")
	s.locked = true
	eq(s.vector(), Vector2.ZERO, "locked: no output")
	eq(s.direction8(), Vector2i.ZERO, "...in eight ways")
	check(not s.beyond(1.15), "...nor beyond")
	s.locked = false
	s.end()
	check(not s.active() and s.vector() == Vector2.ZERO, "let go: idle")

	section("a fixed stick")
	s = TouchPadStick.new()
	s.fixed = true
	s.home = Vector2(100, 100)
	s.begin(2, Vector2(130, 90))
	s.move(Vector2(400, 90))
	eq(s.centre, Vector2(100, 100), "never leaves home")


func _button() -> void:
	section("a button")
	var b := TouchPadButton.new("A")
	b.center = Vector2(100, 100)
	b.radius = 20
	eq(b.label, "A", "labelled with its id by default")
	check(b.reaches(Vector2(129, 100)) and not b.reaches(Vector2(131, 100)), "takes a press within 1.5 x its radius")
	b.enabled = false
	check(not b.reaches(b.center), "takes none when disabled")
	check(not b.down(1, b.center) and b.fingers.is_empty(), "cannot be pressed while disabled")

	section("a latched tap")
	b.enabled = true
	b.down(1, b.center)
	check(b.pressed and b.just_pressed, "it fires on the press")
	b.up(1)
	check(not b.pressed and b.held() and b.just_pressed and b.just_released,
			"pressed and let go between two frames: held for this frame, with both edges")
	b.next_frame()
	check(not b.held() and not b.just_pressed and not b.just_released, "gone in the next")
	b.down(1, b.center)
	b.next_frame()
	b.next_frame()
	check(b.held() and not b.just_pressed, "a long press stays held, its edge is one frame")
	b.up(1)
	check(not b.held() and b.just_released, "and stops being held as soon as it is let go")
	b.next_frame()

	section("several fingers on one button")
	b.down(1, Vector2(100, 100))
	check(not b.down(2, Vector2(105, 100)), "the second finger is not a second press")
	b.slide(1, Vector2(120, 90))
	b.slide(2, Vector2(300, 300))
	eq(b.drag(), Vector2(20, -10), "drag() follows the finger that pressed it, not the other")
	check(not b.up(1) and b.pressed, "held while any finger holds it")
	b.slide(2, Vector2(110, 100))
	eq(b.drag(), Vector2(5, 0), "then drag() follows the finger that is left")
	check(not b.up(7), "a finger that never held it changes nothing")
	check(b.up(2) and not b.pressed, "up with the last finger")
