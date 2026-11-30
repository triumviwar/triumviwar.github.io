extends SceneTree
## Godot's mouse-only widgets on a phone (scripts/ui/touch_widgets.gd): a drop-down's list takes a tap on a choice, a
## tap outside closes it, a SpinBox's arrow steps on a tap, a text box gets UiStyle.touch_text by itself.
## xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --path . --script res://tools/test_touch_widgets.gd

var fails := 0


func ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = down
	e.position = p
	root.push_input(e)


func tap(p: Vector2) -> void:
	touch(p, true)
	await process_frame
	touch(p, false)
	await create_timer(0.6).timeout


func _init() -> void:
	await process_frame
	ok(root.get_node_or_null("TouchWidgets") != null, "the TouchWidgets autoload is running")
	var ob := OptionButton.new()
	ob.position = Vector2(100, 100)
	ob.size = Vector2(200, 40)
	for s in ["One", "Two", "Three"]:
		ob.add_item(s)
	root.add_child(ob)
	var sp := SpinBox.new()
	sp.position = Vector2(400, 100)
	sp.size = Vector2(120, 40)
	sp.max_value = 10
	root.add_child(sp)
	var le := LineEdit.new()
	le.placeholder_text = "NAME"
	le.position = Vector2(600, 100)
	le.size = Vector2(200, 40)
	root.add_child(le)
	for i in 3:
		await process_frame

	await tap(Vector2(200, 120))
	var pm := ob.get_popup()
	ok(pm.visible, "a tap opens the drop-down's list")
	await tap(Vector2(pm.position) + Vector2(40, pm.size.y * 0.5 + 6))
	ok(ob.selected == 1, "a tap on a choice picks it (selected %d)" % ob.selected)
	ok(not pm.visible, "picking closes the list")
	await tap(Vector2(200, 120))
	ok(pm.visible, "the list opens again")
	await tap(Vector2(900, 500))
	ok(not pm.visible, "a tap outside the list closes it")
	ok(ob.selected == 1, "a tap outside changes nothing")

	var r := sp.get_global_rect()
	await tap(Vector2(r.end.x - 6, r.position.y + 8))
	ok(sp.value == 1.0, "a tap on a SpinBox's up arrow steps it (%s)" % sp.value)
	await tap(Vector2(r.end.x - 6, r.end.y - 8))
	ok(sp.value == 0.0, "a tap on its down arrow steps it back (%s)" % sp.value)

	ok(le.has_meta("_touch_text"), "a text box gets touch_text by itself")
	print("test_touch_widgets: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
	quit(1 if fails > 0 else 0)
