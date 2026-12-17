class_name Controls
extends RefCounted
## D615 (the owner: "add control options in Settings so the player can set the shortcuts themselves; show every key
## shortcut on its button"): every shortcut of the game is a named action (Godot's InputMap) with its default keys;
## the player's own key for an action is kept in the device's settings (section "controls") and put in the InputMap at
## the start and whenever it changes. Code asks `event.is_action_pressed(action)` or `Input.is_action_pressed`, never a
## key; buttons say their key with `Controls.key_text(action)`. Esc stays Esc (it always closes).

const SECTION: String = "controls"
## [action, words (translated where shown), group, default keys]. The first key is the one the player can change; the
## others (arrows beside WASD, the keypad's + and -) always work too.
const ACTIONS: Array = [
	[&"camera_forward", "Move the view forward", "View", [KEY_W, KEY_UP]],
	[&"camera_back", "Move the view back", "View", [KEY_S, KEY_DOWN]],
	[&"camera_left", "Move the view left", "View", [KEY_A, KEY_LEFT]],
	[&"camera_right", "Move the view right", "View", [KEY_D, KEY_RIGHT]],
	[&"camera_turn_left", "Turn the view left", "View", [KEY_Q]],
	[&"camera_turn_right", "Turn the view right", "View", [KEY_E]],
	[&"hibi_map", "Map", "Game", [KEY_M]],
	[&"hibi_toolkit", "Toolkit", "Game", [KEY_TAB]],
	[&"hibi_build", "Build", "Game", [KEY_G]],
	[&"hibi_walk", "Walk", "Game", [KEY_V]],
	[&"hibi_skills", "Skill tree", "Game", [KEY_K]],
	[&"hibi_photo", "Photo mode", "Game", [KEY_P]],
	[&"hibi_hide_ui", "Hide the interface", "Game", [KEY_H]],
	[&"hibi_go_farm", "Go to the farm", "Game", [KEY_F1]],
	[&"hibi_go_market", "Go to the market", "Game", [KEY_F2]],
	[&"hibi_go_forest", "Go to the forest", "Game", [KEY_F3]],
	[&"hibi_turn", "Turn it", "Building", [KEY_R]],
	[&"hibi_bigger", "Bigger", "Building", [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]],
	[&"hibi_smaller", "Smaller", "Building", [KEY_MINUS, KEY_KP_SUBTRACT]],
	[&"hibi_put_back", "Put back", "Building", [KEY_X]],
	[&"hibi_sell", "Sell", "Building", [KEY_DELETE, KEY_BACKSPACE]],
	[&"hibi_undo", "Undo", "Building", [KEY_Z]],
	[&"hibi_redo", "Redo", "Building", [KEY_Y]],
	[&"hibi_walk_forward", "Walk forward", "Walking", [KEY_W, KEY_UP]],
	[&"hibi_walk_back", "Walk back", "Walking", [KEY_S, KEY_DOWN]],
	[&"hibi_walk_left", "Walk left", "Walking", [KEY_A, KEY_LEFT]],
	[&"hibi_walk_right", "Walk right", "Walking", [KEY_D, KEY_RIGHT]],
	[&"hibi_use", "Use what is in front", "Walking", [KEY_E]],
]
const _WORDS: Array = ["Move the view forward", "Move the view back", "Move the view left", "Move the view right",  # i18n
	"Turn the view left", "Turn the view right", "Map", "Toolkit", "Build", "Walk", "Skill tree", "Photo mode",  # i18n
	"Hide the interface", "Go to the farm", "Go to the market", "Go to the forest", "Turn it", "Bigger", "Smaller",  # i18n
	"Put back", "Sell", "Undo", "Redo", "Walk forward", "Walk back", "Walk left", "Walk right", "Use what is in front",  # i18n
	"View", "Game", "Building", "Walking", "Controls", "Press a key…", "Reset to the default keys"]  # i18n

## The settings file (tests point it elsewhere).
static var path: String = DeviceSettings.DEFAULT_PATH


## Every action in the InputMap with the player's key first, then its other defaults.
static func apply() -> void:
	for a: Array in ACTIONS:
		var action: StringName = a[0]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var defaults: Array = a[3]
		var keys: Array = defaults.duplicate()
		var own: int = int(DeviceSettings.get_value(path, SECTION, String(action), -1))
		if own > 0:  # (the player's key in place of the first default; the others stay)
			keys = [own]
			for k: Variant in defaults.slice(1):
				if int(k) != own:
					keys.append(k)
		for key: Variant in keys:
			var e := InputEventKey.new()
			e.keycode = int(key) as Key  # (the key's name: a real press and a simulated one both match it)
			InputMap.action_add_event(action, e)


## The key now set for `action` (its first one).
static func key_of(action: StringName) -> Key:
	var own: int = int(DeviceSettings.get_value(path, SECTION, String(action), -1))
	if own > 0:
		return own as Key
	for a: Array in ACTIONS:
		if a[0] == action:
			return int((a[3] as Array)[0]) as Key
	return KEY_NONE


## The key's name for a button or a hint ("M", "Tab", "F1").
static func key_text(action: StringName) -> String:
	var k: Key = key_of(action)
	return OS.get_keycode_string(k) if k != KEY_NONE else ""


## "Map (M)": a button's words with its key.
static func with_key(words: String, action: StringName) -> String:
	var k: String = key_text(action)
	return words if k.is_empty() else "%s (%s)" % [words, k]


static func set_key(action: StringName, key: Key) -> void:
	DeviceSettings.set_value(path, SECTION, String(action), int(key))
	apply()


static func reset() -> void:
	for a: Array in ACTIONS:
		DeviceSettings.erase_value(path, SECTION, String(a[0]))
	apply()


## Whether `event` is a fresh press of `action` (not a held key's repeat).
static func pressed(event: InputEvent, action: StringName) -> bool:
	var k := event as InputEventKey
	return k != null and k.pressed and not k.echo and event.is_action_pressed(action) and not typing()


## D768 (the owner: "a search box; make sure typing in it works"): whether a text field has the keyboard (the game's
## keys wait while the player types).
static func typing() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var focus: Control = tree.root.gui_get_focus_owner() if tree != null and tree.root != null else null
	return focus != null and (focus is LineEdit or focus is TextEdit) and focus.is_visible_in_tree()
