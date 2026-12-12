extends "res://tests/test_case.gd"
## D403 (the owner: "in the farm, when trees and flowers stand next to each other, it detects the wrong one"): a tree,
## an animal or a helper is hit by its own shape, not its box: the mouse on the empty corner of a round crown's box
## (where a flower beside it is seen) does not pick the tree.


func test_shape_hit_uses_the_shape_not_the_box() -> void:
	var crown := Node3D.new()
	tree.root.add_child(crown)
	var mi := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	mi.mesh = ball
	crown.add_child(mi)
	var dir := Vector3(0, 0, -1)
	assert_true(GamePlay.shape_hit(crown, Vector3(0, 0, 10), dir) < INF, "the middle of the crown: hit")
	assert_near(GamePlay.shape_hit(crown, Vector3(0, 0, 10), dir), 9.0, 0.05, "at its front surface")
	assert_true(GamePlay.shape_hit(crown, Vector3(0.93, 0.93, 10), dir) == INF, "the empty corner of its box: no hit")
	crown.free()
