class_name Hud
extends CanvasLayer
## Riding display, messages and menus. Every menu works with the controller only.
static var UI: Font = load("res://assets/fonts/Oswald.ttf")
static var TAG: Font = load("res://assets/fonts/PermanentMarker.ttf")
const INK := Color(0.95, 0.93, 0.88)
const HOT := Color(0.97, 0.73, 0.20)
var game: Node
var root := Control.new()
var ride := Control.new()
var speed: Label
var unit_: Label
var trick: Label
var chain: Label
var points: Label
var goal: Label
var goal_top: Label
var clock: Label
var note: Label
var note_sub: Label
var help: Label
var arrow: Label
var mini := MapView.new()
var big := MapView.new()
var menu := Control.new()
var rows := VBoxContainer.new()
var title: Label
var hint: Label
var hidden := false
var minimap := true
var _trick_t := 0.0
var _note_t := 0.0
var _items: Array = []
var _sel := 0
var _stack: Array = []
var _rep := 0.0
var _held := Vector2i.ZERO
var waiting := ""            # action that waits for a new button
var open := false
var front := Control.new()    # title screen
var prompt: Label
var black := ColorRect.new()
var _front_t := 0.0

func _label(parent: Node, px: int, font := UI, col := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.38))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 8)
	l.horizontal_alignment = align
	parent.add_child(l)
	return l

func _pin(c: Control, ax: float, ay: float, x: float, y: float, w: float, h: float) -> void:
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay
	c.offset_left = x; c.offset_top = y; c.offset_right = x + w; c.offset_bottom = y + h

func setup(g: Node) -> void:
	game = g
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	ride.set_anchors_preset(Control.PRESET_FULL_RECT)
	ride.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ride)
	speed = _label(ride, 62)
	_pin(speed, 0, 1, 44, -118, 100, 80)
	speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	unit_ = _label(ride, 20, UI, Color(INK, 0.75))
	unit_.text = "km/h"
	_pin(unit_, 0, 1, 152, -72, 60, 30)
	trick = _label(ride, 50, TAG, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(trick, 0.5, 1, -500, -196, 1000, 70)
	chain = _label(ride, 19, UI, Color(INK, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_pin(chain, 0.5, 1, -500, -124, 1000, 30)
	points = _label(ride, 30, UI, HOT, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(points, 0.5, 1, -300, -98, 600, 44)
	goal_top = _label(ride, 19, UI, HOT)
	_pin(goal_top, 0, 0, 44, 34, 600, 28)
	goal = _label(ride, 26)
	_pin(goal, 0, 0, 44, 58, 760, 40)
	clock = _label(ride, 40, UI, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(clock, 0.5, 0, -100, 30, 200, 60)
	note = _label(ride, 46, TAG, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(note, 0.5, 0.25, -600, -40, 1200, 60)
	note_sub = _label(ride, 24, UI, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_pin(note_sub, 0.5, 0.25, -600, 26, 1200, 40)
	help = _label(root, 18, UI, Color(INK, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_pin(help, 0.5, 1, -700, -46, 1400, 30)
	arrow = _label(ride, 17, UI, HOT, HORIZONTAL_ALIGNMENT_CENTER)
	arrow.size = Vector2(160, 26)
	mini.game = g
	mini.clip_contents = true
	ride.add_child(mini)
	_pin(mini, 1, 1, -224, -204, 180, 160)
	big.game = g
	big.full = true
	big.visible = false
	big.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(big)
	_front()
	_menu()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.modulate.a = 0.0
	root.add_child(black)

func _shade(width: float) -> TextureRect:
	var bg := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.colors = PackedColorArray([Color(0.03, 0.04, 0.05, 0.92), Color(0.03, 0.04, 0.05, 0.80), Color(0.03, 0.04, 0.05, 0.0)])
	gt.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	bg.texture = gt
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.anchor_right = width
	bg.anchor_bottom = 1.0
	return bg

func _front() -> void:
	front.set_anchors_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.visible = false
	root.add_child(front)
	var sh := _shade(0.72)
	sh.modulate.a = 0.74
	front.add_child(sh)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/brand/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.add_child(logo)
	_pin(logo, 0, 0.5, 84, -290, 600, 342)
	prompt = _label(front, 32)
	_pin(prompt, 0, 0.5, 90, 108, 600, 48)
	var more := _label(front, 20, UI, Color(INK, 0.72))
	_pin(more, 0, 0.5, 90, 158, 600, 32)
	more.name = "more"

## Shows or hides the title screen. The picture comes up from black both times.
func show_front(on: bool) -> void:
	front.visible = on
	black.modulate.a = 1.0
	_front_t = 0.0

static func has_pad() -> bool:
	return not Input.get_connected_joypads().is_empty()

func _menu() -> void:
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	root.add_child(menu)
	menu.add_child(_shade(0.62))
	title = _label(menu, 52, TAG)
	_pin(title, 0, 0, 72, 56, 700, 80)
	_pin(rows, 0, 0, 72, 158, 620, 600)
	rows.add_theme_constant_override("separation", 3)
	menu.add_child(rows)
	hint = _label(menu, 18, UI, Color(INK, 0.72))
	_pin(hint, 0, 1, 72, -58, 800, 30)

# ---------------------------------------------------------------- riding display

func say(big_: String, small := "", secs := 3.2) -> void:
	note.text = big_
	note_sub.text = small
	_note_t = secs

func show_trick(n: String, pts: int, mult: int, total: int) -> void:
	trick.text = n
	trick.add_theme_color_override("font_color", INK)
	points.text = "%s  x %d" % [_num(pts), mult] if mult > 1 else _num(total)
	_trick_t = 2.4

func end_combo(names: PackedStringArray, score: int, ok: bool) -> void:
	if names.is_empty():
		return
	chain.text = "  +  ".join(names.slice(maxi(names.size() - 6, 0)))
	points.text = _num(score) if ok else "Lost %s" % _num(score)
	if not ok: trick.text = "Bail"
	_trick_t = 2.8

static func _num(n: int) -> String:
	var s := str(n)
	var o := ""
	for i in s.length():
		if i and (s.length() - i) % 3 == 0: o += ","
		o += s[i]
	return o

func _process(dt: float) -> void:
	if game == null:
		return
	black.modulate.a = move_toward(black.modulate.a, 0.0, minf(dt, 0.05) * 1.3)
	if front.visible:
		_front_t += dt
		prompt.text = "Press Cross to ride" if has_pad() else "Press Enter to ride"
		prompt.modulate.a = 0.78 + 0.22 * cos(_front_t * 2.4)
		(front.get_node("more") as Label).text = "Options: menu" if has_pad() else "Esc: menu"
	var u: RiderUnit = game.player
	ride.visible = not hidden and not open and not game.at_title and not game.replay.active and not game.photo and not big.visible
	mini.visible = minimap
	speed.text = str(int(round(u.bmx.speed * 3.6)) if u.crash_time <= 0.0 else 0) if not u.on_foot else ""
	unit_.visible = not u.on_foot
	if u.tricks.live != "":
		trick.text = u.tricks.live
		points.text = "%s  x %d" % [_num(int(u.tricks.score + u.tricks.live_points)), maxi(u.tricks.mult, 1)]
		_trick_t = 1.6
	if u.tricks.names.size() > 0:
		chain.text = "  +  ".join(u.tricks.names.slice(maxi(u.tricks.names.size() - 6, 0)))
	_trick_t -= dt
	for l: Label in [trick, chain, points]:
		l.modulate.a = clampf(_trick_t * 2.5, 0.0, 1.0)
		if _trick_t <= 0.0: l.text = ""
	_note_t -= dt
	note.modulate.a = clampf(_note_t * 2.0, 0.0, 1.0)
	note_sub.modulate.a = note.modulate.a
	var c: Challenges = game.challenges
	goal.text = c.goal()
	goal_top.text = "" if c.current < 0 else "%s   %d of %d" % [Challenges.LIST[c.current].name, c.step + 1, Challenges.LIST[c.current].steps.size()]
	var left := c.left()
	clock.text = "" if left < 0.0 else "%.1f" % left
	clock.add_theme_color_override("font_color", HOT if left < 15.0 else INK)
	var t: Variant = c.target()
	arrow.visible = t != null
	if t != null:
		var cam: CameraRig = game.cam
		var p: Vector3 = t + Vector3.UP * 2.2
		var vs := root.size
		var q := cam.unproject_position(p) if not cam.is_position_behind(p) else Vector2(vs.x - cam.unproject_position(p).x, vs.y)
		q = q.clamp(Vector2(90, 110), vs - Vector2(90, 220))
		arrow.text = "%d m" % int(u.bmx.global_position.distance_to(t))
		arrow.position = q - Vector2(80, 0)
		arrow.queue_redraw()
	if open:
		_menu_input(dt)

# ---------------------------------------------------------------- menus
## item: [text, value callable or null, change callable(dir) or null, accept callable or null]

func show_menu(name_: String, items: Array, keep := false) -> void:
	if not keep:
		_stack.append([name_, items, 0])
	open = true
	menu.visible = true
	title.text = name_
	_items = items
	_sel = _stack[-1][2]
	for c in rows.get_children():
		c.queue_free()
	for i in items.size():
		var h := HBoxContainer.new()
		rows.add_child(h)
		var a := _label(h, 25)
		a.text = items[i][0]
		a.custom_minimum_size = Vector2(300, 0)
		var b := _label(h, 25, UI, Color(INK, 0.8))
		b.custom_minimum_size = Vector2(300, 0)
	_paint()

func close_menu() -> void:
	_stack.clear()
	open = false
	menu.visible = false

func back() -> void:
	game.sound.ui("tick")
	_stack.pop_back()
	if _stack.is_empty():
		game.resume()
	else:
		show_menu(_stack[-1][0], _stack[-1][1], true)

func _paint() -> void:
	for i in _items.size():
		var h := rows.get_child(rows.get_child_count() - _items.size() + i)
		var on := i == _sel
		(h.get_child(0) as Label).add_theme_color_override("font_color", HOT if on else INK)
		var v: Variant = _items[i][1]
		var s := String(v.call()) if v is Callable else ""
		(h.get_child(1) as Label).text = ("‹  %s  ›" % s) if on and _items[i][2] is Callable else s
	var it: Array = _items[_sel]
	hint.text = "Press the new button" if waiting != "" else ("Left and right: change      Circle: back" if it[2] is Callable else "Cross: select      Circle: back")

func _menu_input(dt: float) -> void:
	if waiting != "":
		return
	var d := Vector2i.ZERO
	var pads := Input.get_connected_joypads()      # a controller that reconnects can get another number
	if not pads.has(0): pads.append(0)
	var st := Vector2.ZERO
	for i in pads:
		var a := Vector2(Input.get_joy_axis(i, JOY_AXIS_LEFT_X), Input.get_joy_axis(i, JOY_AXIS_LEFT_Y))
		if a.length() > st.length(): st = a
	var pad := func(b: JoyButton) -> bool: return pads.any(func(i: int) -> bool: return Input.is_joy_button_pressed(i, b))
	if pad.call(JOY_BUTTON_DPAD_UP) or Input.is_physical_key_pressed(KEY_UP) or st.y < -0.6: d.y = -1
	elif pad.call(JOY_BUTTON_DPAD_DOWN) or Input.is_physical_key_pressed(KEY_DOWN) or st.y > 0.6: d.y = 1
	elif pad.call(JOY_BUTTON_DPAD_LEFT) or Input.is_physical_key_pressed(KEY_LEFT) or st.x < -0.6: d.x = -1
	elif pad.call(JOY_BUTTON_DPAD_RIGHT) or Input.is_physical_key_pressed(KEY_RIGHT) or st.x > 0.6: d.x = 1
	_rep -= dt
	if d != _held:
		_held = d
		_rep = 0.38
	elif d == Vector2i.ZERO or _rep > 0.0:
		return
	else:
		_rep = 0.09
	if d.y:
		_sel = wrapi(_sel + d.y, 0, _items.size())
		_stack[-1][2] = _sel
		game.sound.ui("tick")
	elif d.x and _items[_sel][2] is Callable:
		_items[_sel][2].call(d.x)
		game.sound.ui("tick")
	_paint()

func _input(e: InputEvent) -> void:
	if not open:
		return
	if waiting != "":
		if e is InputEventJoypadButton and e.pressed:
			RideInput.rebind_button(waiting, e.button_index)
			waiting = ""
			_paint()
			get_viewport().set_input_as_handled()
		elif e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
			waiting = ""
			_paint()
			get_viewport().set_input_as_handled()
		return
	var yes: bool = (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A) or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ENTER, KEY_SPACE])
	var no: bool = (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]) or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_BACKSPACE])
	if yes:
		get_viewport().set_input_as_handled()
		if _items[_sel][3] is Callable:
			game.sound.ui("select")
			_items[_sel][3].call()
	elif no:
		get_viewport().set_input_as_handled()
		back()
