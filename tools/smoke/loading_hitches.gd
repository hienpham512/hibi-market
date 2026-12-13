extends SceneTree
## D462: the loading screen must keep moving: every frame over 50 ms while the game starts (a COPY of the owner's save
## in user://perf_saves/), and the longest. --quiet prints only the summary.
var last: int = 0
var long: Array = []
var frames: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	var now: int = Time.get_ticks_usec()
	var d: float = (now - last) / 1000.0 if last > 0 else 0.0
	last = now
	frames += 1
	var pl = current_scene
	if pl != null and "loaded" in pl:
		if d > 50.0:
			long.append(d)
			if not OS.get_cmdline_user_args().has("--quiet"):
				print("HITCH %.0f ms at %.1f s" % [d, now / 1000000.0])
		if pl.loaded:
			long.sort()
			print("HITCHES start %.1f s, frames %d, over 50 ms: %d, over 100 ms: %d, worst %.0f ms" % [now / 1000000.0, frames,
				long.size(), long.filter(func(x): return x > 100.0).size(), long[-1] if not long.is_empty() else 0.0])
			return true
	return false
