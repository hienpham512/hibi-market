extends SceneTree
## Polish-02 #1: measures each build piece's visible base (the parts of its model reaching below 1.2 m: walls, legs,
## counters, trunks; not a roof's overhang high up), symmetric about the model's origin (where the grid puts it), and
## writes tools/data/piece_bases.json for build_pieces.py. Run on the test copy:
##   Godot --headless --path <copy> -s tools/data/measure_bases.gd

const LOW: float = 1.2


func _walk(n: Node, xf: Transform3D, acc: Array) -> void:
	var t: Transform3D = xf * ((n as Node3D).transform if n is Node3D else Transform3D())
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
		var b: AABB = t * (n as MeshInstance3D).mesh.get_aabb()
		if b.position.y < LOW:
			acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c: Node in n.get_children():
		_walk(c, t, acc)


func _initialize() -> void:
	var out: Dictionary = {}
	for f: String in ResourceLoader.list_directory("res://data/build"):
		var d := load("res://data/build".path_join(f)) as BuildPieceData
		if d == null or d.models.is_empty() or d.paint != -1:
			continue
		var scene := load(d.models[0]) as PackedScene
		if scene == null:
			continue
		var n: Node = scene.instantiate()
		var acc: Array = [null]
		_walk(n, Transform3D(), acc)
		n.free()
		if acc[0] == null:
			continue
		var b: AABB = acc[0]
		var w: float = 2.0 * maxf(-b.position.x, b.end.x)
		var dz: float = 2.0 * maxf(-b.position.z, b.end.z)
		out[String(d.id)] = [snappedf(w, 0.01), snappedf(dz, 0.01)]
	var file := FileAccess.open("res://tools/data/piece_bases.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "  ", true))
	print("measured %d pieces" % out.size())
	quit()
