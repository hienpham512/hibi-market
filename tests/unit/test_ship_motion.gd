extends "res://tests/test_case.gd"
## D1266: the mothership's motion: each lantern swings from its cord (its body and caps together), the sail hangs from
## its yard and unfurls, the static parts merge, and nothing drifts away from the ship.

func test_lanterns_and_sail_pivot_on_the_ship() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var ship: Node3D = (load("res://assets/models/world/ship_mothership.glb") as PackedScene).instantiate()
	tree.root.add_child(ship)
	var meshes_before: int = ship.find_children("*", "MeshInstance3D", true, false).size()
	var motion := ShipMotion.new()
	ship.add_child(motion)
	assert_eq(motion._lanterns.size(), 11, "ten chochin on the rails and the stern lantern, each its own pivot")
	assert_true(motion._sail != null, "the sail under a pivot at its yard")
	var lantern: Node3D = motion._lanterns[0]
	var before: Vector3 = (lantern.get_child(0) as Node3D).global_position
	MeshMerge.merge(ship)
	var after_merge: int = ship.find_children("*", "MeshInstance3D", true, false).size()
	assert_true(after_merge < meshes_before / 4, "static parts merged (%d → %d meshes)" % [meshes_before, after_merge])
	assert_true(is_instance_valid(lantern) and lantern.get_child_count() >= 3, "the lanterns kept out of the merge, whole")
	motion._process(1.3)
	var moved: float = (lantern.get_child(0) as Node3D).global_position.distance_to(before)
	assert_true(moved > 0.0 and moved < 0.3, "a lantern swings a little from its cord (%.3f m), never flies off" % moved)
	assert_true(motion._sail.global_position.y > 10.0, "the sail's pivot up at the yard (%.1f m)" % motion._sail.global_position.y)
	ship.queue_free()


func test_worn_ship_has_no_lanterns_lit_and_a_furled_sail() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var ship: Node3D = (load("res://assets/models/world/ship_mothership_worn.glb") as PackedScene).instantiate()
	tree.root.add_child(ship)
	var motion := ShipMotion.new()
	ship.add_child(motion)
	assert_eq(motion._lanterns.size(), 1, "one old lantern left")
	assert_true(motion._sail == null, "the sail furled: nothing to unfurl on the worn ship")
	ship.queue_free()
