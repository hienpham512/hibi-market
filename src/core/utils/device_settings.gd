class_name DeviceSettings
extends RefCounted
## Settings saved on this device only (volumes, language, Reduce motion,
## large text), in one ConfigFile. Writing one value keeps all the others.
## Tests point every user of this file at their own path.

const DEFAULT_PATH: String = "user://settings.cfg"


static func get_value(path: String, section: String, key: String, default: Variant = null) -> Variant:
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section_key(section, key):
		return default
	return file.get_value(section, key)


static func set_value(path: String, section: String, key: String, value: Variant) -> Error:
	var file := ConfigFile.new()
	file.load(path)  # keep the other settings (a missing file is fine)
	file.set_value(section, key, value)
	return file.save(path)


static func erase_value(path: String, section: String, key: String) -> Error:
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section_key(section, key):
		return OK
	file.erase_section_key(section, key)
	return file.save(path)
