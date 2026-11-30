extends SceneTree
## Thumb scrolling (scripts/ui/touch_scroll.gd): a finger dragged on a list scrolls it, the button it landed on is not
## pressed, a tap still presses, a sideways list moves sideways, a mouse's emulated touch leaves it alone.
## godot --headless --path . --script res://tools/test_touch_scroll.gd

var fails := 0
var pressed := 0


func ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func touch(p: Vector2, down: bool, dev := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = down
	e.position = p
	e.device = dev
	root.push_input(e)


func drag(a: Vector2, b: Vector2, steps := 8, dev := 0) -> void:
	for i in steps:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = a.lerp(b, float(i + 1) / steps)
		e.relative = (b - a) / steps
		e.device = dev
		root.push_input(e)
		await process_frame


func _init() -> void:
	await process_frame
	if root.get_node_or_null("TouchScroll") == null:
		var ts := Node.new()
		ts.set_script(load("res://scripts/ui/touch_scroll.gd"))
		ts.name = "TouchScroll"
		root.add_child(ts)
	var sc := ScrollContainer.new()
	sc.position = Vector2(50, 50)
	sc.size = Vector2(300, 300)
	root.add_child(sc)
	var vb := VBoxContainer.new()
	sc.add_child(vb)
	for i in 30:
		var b := Button.new()
		b.text = "Button %d" % i
		b.custom_minimum_size = Vector2(280, 40)
		b.pressed.connect(func() -> void: pressed += 1)
		vb.add_child(b)
	for i in 4:
		await process_frame

	# a drag up the middle of the list scrolls it, and no button is pressed
	touch(Vector2(200, 250), true)
	await process_frame
	await drag(Vector2(200, 250), Vector2(200, 100))
	touch(Vector2(200, 100), false)
	await process_frame
	ok(sc.scroll_vertical > 100, "a thumb drag scrolls the list (%d px)" % sc.scroll_vertical)
	ok(pressed == 0, "the button under the thumb is not pressed by a scroll")

	# a tap (no movement) still presses
	touch(Vector2(200, 120), true)
	await process_frame
	touch(Vector2(200, 120), false)
	await process_frame
	ok(pressed == 1, "a tap still presses the button")

	# a flick keeps gliding after the finger lifts
	var before := sc.scroll_vertical
	touch(Vector2(200, 300), true)
	await process_frame
	await drag(Vector2(200, 300), Vector2(200, 150), 3)
	touch(Vector2(200, 150), false)
	var at_lift := sc.scroll_vertical
	for i in 20:
		await process_frame
	ok(sc.scroll_vertical > at_lift and at_lift > before, "a flick glides on (%d -> %d)" % [at_lift, sc.scroll_vertical])

	# a mouse's emulated touch is left to the mouse
	var still := sc.scroll_vertical
	touch(Vector2(200, 250), true, InputEvent.DEVICE_ID_EMULATION)
	await process_frame
	await drag(Vector2(200, 250), Vector2(200, 100), 8, InputEvent.DEVICE_ID_EMULATION)
	touch(Vector2(200, 100), false, InputEvent.DEVICE_ID_EMULATION)
	await process_frame
	ok(sc.scroll_vertical == still, "the mouse's emulated touches don't drag lists")

	# a sideways list moves sideways
	var hs := ScrollContainer.new()
	hs.position = Vector2(400, 50)
	hs.size = Vector2(300, 80)
	hs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(hs)
	var hb := HBoxContainer.new()
	hs.add_child(hb)
	for i in 20:
		var b := Button.new()
		b.custom_minimum_size = Vector2(80, 60)
		hb.add_child(b)
	for i in 3:
		await process_frame
	touch(Vector2(650, 90), true)
	await process_frame
	await drag(Vector2(650, 90), Vector2(450, 95))
	touch(Vector2(450, 95), false)
	await process_frame
	ok(hs.scroll_horizontal > 100, "a sideways list moves with the thumb (%d px)" % hs.scroll_horizontal)

	print("test_touch_scroll: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
	quit(1 if fails > 0 else 0)
