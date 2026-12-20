extends "res://tests/test_case.gd"
## D1320: the partners' imports and the island's goods go into recipes on the mainland, each worth more than its inputs.

const NEW: Dictionary = {
	"coffee_milk": "coffee_beans", "hot_cocoa": "cocoa", "spiced_chai": "spices", "coconut_mochi": "coconut",
	"pineapple_jam": "pineapple", "smoked_parrotfish": "reef_fish",
}
var game: GameState


func before_each() -> void:
	game = GameState.new()
	game.saving = false
	game.load_data()


func after_each() -> void:
	game.free()


func test_the_new_goods_are_made_from_the_imports_and_the_island() -> void:
	for id: String in NEW:
		var r := load("res://data/recipes/%s.tres" % id) as RecipeData
		assert_true(r != null and String(r.output) == id, "%s has its recipe" % id)
		assert_true(r.inputs.has(NEW[id]), "%s uses %s" % [id, NEW[id]])
		var it: ItemData = game.items.get(StringName(id)) as ItemData
		assert_true(it != null, "%s is a good" % id)
		var cost: int = 0
		for k: Variant in r.inputs:
			var input: ItemData = game.items.get(StringName(k)) as ItemData
			assert_true(input != null, "%s's input %s exists" % [id, k])
			cost += input.price * int(r.inputs[k]) if input != null else 0
		assert_true(it.price > cost, "%s is worth more than its inputs (%d > %d)" % [id, it.price, cost])
		assert_true(it.unlock_level >= 9, "%s comes with the sea or the island" % id)
		assert_true(ResourceLoader.exists("res://assets/ui/art/items/%s.png" % id), "%s has its picture" % id)
