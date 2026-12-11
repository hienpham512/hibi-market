extends "res://tests/test_case.gd"
## Polish-01 item 21: placing is refused where footprints overlap; touching or apart is fine; floor never counts.


func _thing(at: Vector3, size: Vector3, part: String = "Body") -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = part
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = Vector3(0, size.y / 2.0, 0)
	n.add_child(mi)
	(Engine.get_main_loop() as SceneTree).root.add_child(n)
	n.global_position = at
	return n


func test_footprints_refuse_overlaps() -> void:
	var house := _thing(Vector3(0, 0, 0), Vector3(4, 3, 3))
	var bush := _thing(Vector3(10, 0, 0), Vector3(1, 1, 1))
	var shade := _thing(Vector3(20, 0, 0), Vector3(3, 0.01, 3), "Contact")
	var all: Array = [house, bush, shade]
	assert_true(Overlap.rect_hits(Rect2(1.0, -0.5, 1.0, 1.0), all), "a plot on the house: refused")
	assert_false(Overlap.rect_hits(Rect2(2.0, -0.5, 1.0, 1.0), all), "right against the wall: allowed (touching)")
	assert_true(Overlap.rect_hits(Rect2(10.2, 0.2, 1.0, 1.0), all), "half on the bush: refused")
	assert_false(Overlap.rect_hits(Rect2(11.6, 0.0, 1.0, 1.0), all), "beside the bush: allowed")
	assert_false(Overlap.rect_hits(Rect2(19.5, -0.5, 1.0, 1.0), all), "a ground shade is floor: allowed")
	assert_false(Overlap.rect_hits(Rect2(1.0, -0.5, 1.0, 1.0), all, [house]), "the thing being moved never blocks itself")
	for n: Node3D in all:
		n.free()


func test_a_footprint_follows_its_move() -> void:
	var box := _thing(Vector3(0, 0, 0), Vector3(1, 1, 1))
	var first: Rect2 = Overlap.footprint(box)
	box.global_position = Vector3(5, 0, 0)
	assert_true(Overlap.footprint(box).position.x > first.position.x + 4.0, "measured again where it now stands")
	box.free()


func test_only_the_ground_contact_counts() -> void:  # (the owner: "the footprint is too large")
	var tree := _thing(Vector3(0, 0, 0), Vector3(0.4, 3.0, 0.4), "Trunk")
	var crown := MeshInstance3D.new()
	crown.name = "Crown"
	var b := BoxMesh.new()
	b.size = Vector3(4, 2, 4)
	crown.mesh = b
	crown.position = Vector3(0, 2.5, 0)
	tree.add_child(crown)
	tree.remove_meta(&"foot_key")
	var foot: Rect2 = Overlap.footprint(tree)
	assert_true(foot.size.x < 0.6 and foot.size.y < 0.6, "the trunk's ground, not the crown's shade")
	assert_false(Overlap.rect_hits(Rect2(0.5, -0.5, 1.0, 1.0), [tree]), "a bench under the crown, beside the trunk")
	var bench := _thing(Vector3(5, 0, 0), Vector3(2.0, 0.5, 1.0))
	bench.rotation_degrees.y = 90.0
	bench.remove_meta(&"foot_key")
	var turned: Rect2 = Overlap.footprint(bench)
	assert_true(turned.size.x < 1.0 and turned.size.y > 1.4, "a turned bench turns its footprint, no bigger")
	tree.free()
	bench.free()
