class_name TreeLineup
extends Playtest
## The trees side by side in the market's light (run with -- --tree-lineup=<dir> --new-game): a row of every tree,
## a closer look, and dusk. For judging the art; then quits.

const TREES: Array[String] = ["res://assets/models/world/tree_sakura_a.glb", "res://assets/models/world/tree_pine_a.glb",
	"res://assets/models/world/tree_maple_a.glb", "res://assets/models/world/tree_persimmon_a.glb",
	"res://assets/models/world/tree_ginkgo_a.glb", "res://assets/models/world/tree_plum_a.glb",
	"res://assets/models/world/tree_small_round_a.glb", "res://assets/models/tree_keyaki_a.glb", "res://assets/models/nature_willow_a.glb",
	"res://assets/models/world/tree_mikan_a.glb", "res://assets/models/world/bush_yusura_a.glb", "res://assets/models/world/bush_kuwa_a.glb"]


func run(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	await _wait(1.0)
	for scene: Node in places.play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	places.hud.visible = false
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.5)
	var at := Vector3(-30, 0, -4)
	for i: int in TREES.size():
		var t := (load(TREES[i]) as PackedScene).instantiate() as Node3D
		t.position = at + Vector3((i % 5) * 6.5, 0, (i / 5) * 7.0)  # (D163: canopies twice the size)
		market.add_child(t)
		ToonMaterials.apply(t)
	await _view(market, at + Vector3(13.0, 0, 7.0), 0.6, 0)
	await _wait(1.0)
	await _shot("trees_day")
	await _view(market, at + Vector3(3.2, 0, 0.4), 0.2, 0)
	await _wait(0.6)
	await _shot("trees_close")
	for i: int in TREES.size():  # (each tree close: D164 the fruit trees' fruit)
		var tag := TREES[i].get_file().get_basename()
		if not (tag.contains("persimmon") or tag.contains("mikan") or tag.contains("bush_")):
			continue
		await _view(market, at + Vector3((i % 5) * 6.5, 0, (i / 5) * 7.0), 0.15, 0)
		await _wait(0.6)
		await _shot("close_" + tag)
	market.set_hour(18.6)
	await _view(market, at + Vector3(13.0, 0, 7.0), 0.6, 0)
	await _wait(1.2)
	await _shot("trees_dusk")
	get_tree().quit()


## The buildings' signboards (run with -- --emblem-lineup=<dir> --new-game): stalls, shops and businesses built by
## the gate, then the farm's workshops.
func run_emblems(on: Places, to_folder: String) -> void:
	places = on
	folder = to_folder
	DirAccess.make_dir_recursive_absolute(folder)
	var game: GameState = places.game
	game.coins = 30000
	game.level = 12
	await _wait(1.0)
	for scene: Node in places.play.get_children():
		if scene is StoryScene:
			scene.queue_free()
	var market := places.places[&"market"] as MarketBase
	market.set_hour(10.5)
	for entry: Array in [["vegetable_stall", Vector2i(18, 34)], ["sweets_stall", Vector2i(18, 31)], ["tea_stall", Vector2i(23, 33)],
			["noodle_house", Vector2i(16, 24)], ["tofu_stall", Vector2i(18, 28)], ["takoyaki_stall", Vector2i(23, 42)]]:
		await _place_near(String(entry[0]), entry[1], 7)
	market.world.sync()
	places.hud.visible = false
	await _view(market, Vector3(-24, 0, -30), 0.34, 0)
	await _wait(1.0)
	await _shot("emblems_market")
	await _view(market, Vector3(-25, 0, -33), 0.2, 0)
	await _wait(0.6)
	await _shot("emblems_market_close")
	places.switch_to(&"farm")
	await places.curtain.finished
	var farm := places.places[&"farm"] as FarmBase
	farm.set_hour(10.5)
	await _view(farm, Vector3(-19, 0, 13), 0.3, 0)
	await _wait(0.8)
	await _shot("emblems_farm_workshops")
	get_tree().quit()
