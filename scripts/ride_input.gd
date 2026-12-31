class_name RideInput
extends RefCounted
## One frame of rider intent. Filled by the controller, an AI rider or a test.

var steer := 0.0      # left stick x, right positive
var lean := 0.0       # left stick y, forward positive
var trick := Vector2.ZERO  # right stick, x right positive, y forward positive
var pedal := false
var sprint := false
var brake_rear := 0.0
var brake_front := 0.0
var spin := 0.0       # R1 minus L1
var both_spin := false
var mod_l := false
var mod_r := false

static var deadzone := 0.14
static var sensitivity := 1.0

func clear() -> void:
	steer = 0.0; lean = 0.0; trick = Vector2.ZERO
	pedal = false; sprint = false; brake_rear = 0.0; brake_front = 0.0
	spin = 0.0; both_spin = false; mod_l = false; mod_r = false

static func _stick(neg: StringName, pos: StringName, up: StringName, down: StringName) -> Vector2:
	var v := Vector2(Input.get_action_raw_strength(pos) - Input.get_action_raw_strength(neg),
		Input.get_action_raw_strength(up) - Input.get_action_raw_strength(down))
	var l := v.length()
	if l < deadzone:
		return Vector2.ZERO
	return v / l * minf((l - deadzone) / (0.97 - deadzone), 1.0)

func read_player() -> void:
	var l := _stick(&"steer_left", &"steer_right", &"lean_fwd", &"lean_back")
	steer = clampf(signf(l.x) * pow(absf(l.x), 1.35) * sensitivity, -1.0, 1.0)
	lean = l.y
	trick = _stick(&"trick_left", &"trick_right", &"trick_up", &"trick_down")
	pedal = Input.is_action_pressed(&"pedal")
	sprint = Input.is_action_pressed(&"sprint")
	brake_rear = Input.get_action_strength(&"brake_rear")
	brake_front = Input.get_action_strength(&"brake_front")
	var a := Input.is_action_pressed(&"spin_left")
	var b := Input.is_action_pressed(&"spin_right")
	both_spin = a and b
	spin = (1.0 if b else 0.0) - (1.0 if a else 0.0)
	mod_l = Input.is_action_pressed(&"mod_left")
	mod_r = Input.is_action_pressed(&"mod_right")

## Default bindings: DualSense first, keyboard as fallback.
const BINDS := {
	"steer_left": ["a-0", "k:A"], "steer_right": ["a+0", "k:D"],
	"lean_fwd": ["a-1", "k:W"], "lean_back": ["a+1", "k:S"],
	"trick_left": ["a-2", "k:Left"], "trick_right": ["a+2", "k:Right"],
	"trick_up": ["a-3", "k:Up"], "trick_down": ["a+3", "k:Down"],
	"pedal": ["b0", "k:W"], "brake_front": ["b1", "k:F"], "brake_rear": ["b2", "k:Space"],
	"mount": ["b3", "k:T"], "mod_left": ["a+4", "k:Shift"], "mod_right": ["a+5", "k:Alt"],
	"spin_left": ["b9", "k:Q"], "spin_right": ["b10", "k:E"],
	"sprint": ["b7", "k:Ctrl"], "camera": ["b8", "k:C"],
	"marker_set": ["b11", "k:1"], "marker_go": ["b12", "k:R"],
	"challenge_prev": ["b13", "k:BracketLeft"], "challenge_next": ["b14", "k:BracketRight"],
	"map": ["b20", "k:M"], "pause": ["b6", "k:Escape"], "replay": ["b4", "k:V"],
	"hud_toggle": ["k:H"], "photo": ["k:P"], "weather_next": ["k:N"],
}
const SAVE := "user://controls.cfg"

static func setup_actions() -> void:
	for a: String in BINDS:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.1)
		InputMap.action_erase_events(a)
		for b: String in BINDS[a]:
			InputMap.action_add_event(a, _event(b))
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		for a in cfg.get_section_keys("pad") if cfg.has_section("pad") else PackedStringArray():
			rebind_button(a, cfg.get_value("pad", a), false)
		deadzone = cfg.get_value("stick", "deadzone", deadzone)
		sensitivity = cfg.get_value("stick", "sensitivity", sensitivity)

static func save_sticks() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("stick", "deadzone", deadzone)
	cfg.set_value("stick", "sensitivity", sensitivity)
	cfg.save(SAVE)

static func rebind_button(action: String, button: int, save := true) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			InputMap.action_erase_event(action, e)
	InputMap.action_add_event(action, _event("b%d" % button))
	if save:
		var cfg := ConfigFile.new()
		cfg.load(SAVE)
		cfg.set_value("pad", action, button)
		cfg.save(SAVE)

static func _event(s: String) -> InputEvent:
	if s.begins_with("k:"):
		var k := InputEventKey.new()
		k.physical_keycode = OS.find_keycode_from_string(s.substr(2)) if s != "k:Alt" else KEY_ALT
		return k
	if s.begins_with("b"):
		var b := InputEventJoypadButton.new()
		b.button_index = int(s.substr(1)) as JoyButton
		b.device = -1
		return b
	var m := InputEventJoypadMotion.new()
	m.axis = int(s.substr(2)) as JoyAxis
	m.axis_value = -1.0 if s[1] == "-" else 1.0
	m.device = -1
	return m
