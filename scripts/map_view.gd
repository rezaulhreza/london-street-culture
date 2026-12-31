class_name MapView
extends Control
## Draws the district from the road and pavement data. Small in the corner, or full screen.
var game: Node
var full := false
var zoom := 1.5
const INK := Color(0.93, 0.91, 0.86)
const NAMES := [[Vector3(-118, 0, 2), "Thames Path"], [Vector3(56, 0, 24), "The Undercroft"], [Vector3(-28, 0, 36), "Festival Stairs"], [Vector3(-80, 0, 104), "Column Square"], [Vector3(70, 0, 168), "Market Street"], [Vector3(110, 0, 118), "The Yard"], [Vector3(-200, 0, -60), "Westminster Bridge"], [Vector3(-226, 0, -150), "Clock Tower"]]

func _process(_dt: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	var u: RiderUnit = game.player
	var me: Vector3 = game.focus()
	var c := size / 2
	var o := Vector2(me.x, me.z)
	var z := zoom
	if full:
		z = size.y / 420.0
		o = Vector2(-10, 40)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.14, 0.145, 0.97))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.11, 0.115, 0.72))
	var f := func(p: Vector3) -> Vector2: return c + (Vector2(p.x, p.z) - o) * z
	var river: Rect2 = Rect2(f.call(Vector3(-420, 0, -150)), Vector2(840, 146) * z)
	draw_rect(river.intersection(Rect2(Vector2.ZERO, size)), Color(0.10, 0.19, 0.24, 0.9))
	for b: Array in game.world.data.occluders:
		var r := Rect2(f.call(Vector3(b[0], 0, b[2])), Vector2.ZERO).expand(f.call(Vector3(b[3], 0, b[5])))
		r = r.intersection(Rect2(Vector2.ZERO, size))
		if r.has_area(): draw_rect(r, Color(0.23, 0.215, 0.20))
	for l: Dictionary in game.traffic.lanes:
		if l.conn: continue
		_line(f.call(l.p[0]), f.call(l.p[-1]), Color(0.46, 0.475, 0.48), 3.4 * z)
	for e: Array in game.crowd.edges:
		_line(f.call(game.crowd.nodes[int(e[0])]), f.call(game.crowd.nodes[int(e[1])]), Color(0.30, 0.315, 0.32), 1.6 * z)
	_line(f.call(Vector3(-193, 0, -190)), f.call(Vector3(-193, 0, 60)), Color(0.46, 0.475, 0.48), 9.0 * z)
	for car: Traffic.Car in game.traffic.cars:
		if car.kind == "bus": _dot(f.call(car.pos), Color(0.80, 0.10, 0.08), 3.0 if not full else 4.0)
	var used := {}
	for i in Challenges.LIST.size():
		var p: Vector2 = f.call(Challenges.LIST[i].place)
		if _in(p):
			_dot(p, Color(0.95, 0.72, 0.18), 3.0 if not full else 6.0)
			if full:
				var k := Vector2i(p / 24.0)
				used[k] = used.get(k, 0) + 1
				_text(p + Vector2(11, 5 - 19 * (used[k] - 1)), Challenges.LIST[i].name, 17, Color(0.95, 0.72, 0.18))
	if full:
		for n: Array in NAMES:
			_text(f.call(n[0]), n[1], 15, Color(INK, 0.62))
		_text(Vector2(48, size.y - 40), "Yellow: challenge start.  Red: bus.  Touchpad or M closes the map.", 16, Color(INK, 0.7))
	for r: RiderUnit in game.riders:
		_dot(f.call(r.bmx.global_position), Color(0.55, 0.80, 0.85), 2.5 if not full else 4.0)
	if u.marker != null:
		_dot(f.call(u.marker.origin), INK, 3.0)
	var t: Variant = game.challenges.target()
	if t != null:
		var p: Vector2 = f.call(t)
		if not full: p = p.clamp(Vector2(6, 6), size - Vector2(6, 6))
		draw_arc(p, 7.0, 0, TAU, 20, Color(0.95, 0.72, 0.18), 2.0, true)
	var q: Vector2 = f.call(me)
	var a: float = game.cam.yaw
	var fw := Vector2(-sin(a), -cos(a))
	var sd := Vector2(-fw.y, fw.x)
	draw_colored_polygon(PackedVector2Array([q + fw * 9, q - fw * 6 + sd * 5.5, q - fw * 3, q - fw * 6 - sd * 5.5]), INK)

func _in(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(p)
func _dot(p: Vector2, col: Color, r: float) -> void:
	if _in(p): draw_circle(p, r, col, true, -1, true)
func _text(p: Vector2, s: String, px: int, col: Color) -> void:
	if _in(p): draw_string(Hud.UI, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
func _line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var d := b - a      # clip to the frame
	var t0 := 0.0
	var t1 := 1.0
	for e: Array in [[-d.x, a.x], [d.x, size.x - a.x], [-d.y, a.y], [d.y, size.y - a.y]]:
		if absf(e[0]) < 0.0001:
			if e[1] < 0.0: return
			continue
		var r: float = e[1] / e[0]
		if e[0] < 0.0: t0 = maxf(t0, r)
		else: t1 = minf(t1, r)
	if t0 < t1:
		draw_line(a + d * t0, a + d * t1, col, maxf(w, 1.0), true)
