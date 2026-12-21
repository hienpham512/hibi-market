extends SceneTree
## D1260: runs the balance bot headless (tools/playtest/run_bot.sh): -- --style=farm|market|decorator --hours=40
## --out=<json>. The bot's script is loaded at run time (the game's autoloads exist by then).


func _initialize() -> void:
	var style: String = "farm"
	var hours: float = 40.0
	var out: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--style="):
			style = a.trim_prefix("--style=")
		elif a.begins_with("--hours="):
			hours = float(a.trim_prefix("--hours="))
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var Bot: GDScript = load("res://tools/playtest/balance_bot.gd")
	var bot: RefCounted = Bot.new()
	bot.call(&"setup", style)
	var r: Dictionary = bot.call(&"run", hours)
	for line: String in r.log:
		print("BOT ", line)
	print("BOT xp by source: ", r.xp_by)
	print("BOT customers turned away: ", r.sell_fail)
	print("BOT refused: ", r.refused)
	print("BOT done: level %d chapter %d after %s; idle steps %d; forced %d" % [r.level, r.chapter, Bot.call(&"_hm", int(r.played)),
		int(r.idle_steps), (r.forced as Array).size()])
	if not out.is_empty():
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(r, "  "))
	quit()
