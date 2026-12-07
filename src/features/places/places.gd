class_name Places
extends Node
## The main scene (world.md 3 and 14): the farm and the market, both kept (each keeps its camera view, its time and
## what is going on), one shown at a time. The switch: the plaques at the top (PlaceSwitch), Tab toggles, F1 the
## farm, F2 the market; a noren curtain sweeps across while the place changes (NorenCurtain).
## (The hidden place is taken out of the tree: no drawing, no processing. Nothing there needs to keep running yet;
## Milestone 2's game systems live outside the places and never pause.)

const FARM: String = "res://src/features/farm/farm_base.tscn"
const MARKET: String = "res://src/features/market/market_base.tscn"

var places: Dictionary = {}
var current: StringName = &""
var switch_ui: PlaceSwitch
var curtain: NorenCurtain
var _switching: bool = false


func _ready() -> void:
	places[&"farm"] = (load(FARM) as PackedScene).instantiate()
	places[&"market"] = (load(MARKET) as PackedScene).instantiate()
	switch_ui = PlaceSwitch.new()
	switch_ui.switch_requested.connect(switch_to)
	add_child(switch_ui)
	curtain = NorenCurtain.new()
	add_child(curtain)
	var first: StringName = &"farm" if OS.get_cmdline_user_args().has("--farm") else &"market"
	_show(first)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--places-capture="):
			var capture := PlacesCapture.new()
			add_child(capture)
			capture.run.call_deferred(self, arg.trim_prefix("--places-capture="))


## Shows a place, with the curtain (nothing happens if it is already shown or a switch is under way).
func switch_to(place: StringName) -> void:
	if place == current or _switching or not places.has(place):
		switch_ui.show_place(current)
		return
	_switching = true
	curtain.covered.connect(func() -> void: _show(place), CONNECT_ONE_SHOT)
	curtain.play()
	await curtain.finished
	_switching = false


func _show(place: StringName) -> void:
	if current != &"" and (places[current] as Node).is_inside_tree():
		remove_child(places[current])
	current = place
	add_child(places[place])
	move_child(places[place], 0)
	switch_ui.show_place(place)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_TAB:
			switch_to(&"market" if current == &"farm" else &"farm")
		KEY_F1:
			switch_to(&"farm")
		KEY_F2:
			switch_to(&"market")


func _exit_tree() -> void:
	for place: Node in places.values():  # (the hidden place is not in the tree: free it too)
		if is_instance_valid(place) and not place.is_inside_tree():
			place.free()
