extends SceneTree
## Windowed probe of the Animal Studio: lists the models, shows one, plays its actions, turns a bone, saves the
## tweaks to a scratch id and checks AnimalFix and AnimalMotion read them back; a screenshot per step (SHOT_OUT).

var fails: int = 0


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i: int in 20:
		await process_frame
	var out: String = OS.get_environment("SHOT_OUT")
	if out != "":
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.85)


func _run() -> void:
	var studio: AnimalStudio = (load("res://src/features/lookdev/animal_studio.tscn") as PackedScene).instantiate()
	root.add_child(studio)
	await process_frame
	check(studio.ids.size() >= 24, "lists the animals and bugs (%d)" % studio.ids.size())
	check(studio.ids.has("hare_a") and studio.ids.has("serow_a") and studio.ids.has("bug_firefly_a"), "the world's hare and serow, and the bugs")
	studio.show_animal("a02_cow")
	await _shot("studio_cow")
	check(studio.player != null and studio.player.current_animation == "idle", "the cow plays idle")
	studio.play(&"eat")
	await process_frame
	check(studio.player.current_animation == "eat", "Eat plays eat")
	var skel: Skeleton3D = studio.model.find_children("*", "Skeleton3D", true, false)[0]
	var head: int = skel.find_bone("Head")
	studio._pause.button_pressed = true
	await process_frame
	await process_frame
	studio._bone_pick.select(head)
	studio._sync_turn_sliders()
	await process_frame
	await process_frame
	var before: Image = root.get_viewport().get_texture().get_image()
	studio._turn_sliders[1].value = 40.0
	for i: int in 4:
		await process_frame
	var after: Image = root.get_viewport().get_texture().get_image()
	var changed: int = 0
	for y: int in range(0, before.get_height(), 6):
		for x: int in range(0, before.get_width(), 6):
			var d: Color = before.get_pixel(x, y) - after.get_pixel(x, y)
			if absf(d.r) + absf(d.g) + absf(d.b) > 0.15:
				changed += 1
	check(changed > 200, "turning the Head bone 40 degrees turns the head on screen, paused too (%d samples changed)" % changed)
	check(studio.fix.bone_turns.has("eat/Head"), "the turn is kept for eat")
	studio._size_slider.value = 1.3
	check(is_equal_approx(studio.model.scale.x, 1.3), "size 1.3 scales it")
	await _shot("studio_cow_tweaked")
	studio.selected = "zz_probe"
	studio._save()
	var back: AnimalFix = AnimalFix.of("zz_probe")
	check(back != null and is_equal_approx(back.size, 1.3) and back.bone_turns.has("eat/Head"), "saved and read back")
	var cow: Node3D = (load("res://assets/models/animals/a02_cow.glb") as PackedScene).instantiate()
	root.add_child(cow)
	AnimalFix._cache["a02_cow"] = back  # (as if saved for the cow: the game's motion uses it)
	var m := AnimalMotion.new()
	root.add_child(m)
	m.setup(cow)
	check(is_equal_approx(cow.scale.x, 1.3), "the game's AnimalMotion sizes it by the tweak")
	check(not cow.find_children("*", "AnimalBoneTurns", true, false).is_empty(), "the game's AnimalMotion adds the bone turns")
	AnimalFix._cache.erase("a02_cow")
	cow.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AnimalFix.DIR + "zz_probe.tres"))
	studio.show_animal("bug_butterfly_a")
	await _shot("studio_butterfly")
	check(studio.player != null and studio.player.has_animation(&"walk"), "the butterfly has its own skeleton and actions (bugs_rig.py)")
	studio.show_animal("tanuki_a")
	studio.play(&"walk")
	studio._pause.button_pressed = false
	await _shot("studio_tanuki")
	print("PROBE done, %d failed" % fails)
	quit(1 if fails > 0 else 0)
