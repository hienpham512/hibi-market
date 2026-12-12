class_name CoinsTag
extends HBoxContainer
## The owner, 12 Dec ("the Place modal and build mode should show the currency, so the player knows how many coins
## they have left"): the player's coins as the coin picture and the amount, kept up to date while shown. A view only.

var game: GameState
var _label: Label
var _shown: int = -1


static func make(state: GameState, size: int = 13) -> CoinsTag:
	var tag := CoinsTag.new()
	tag.name = "Coins"
	tag.game = state
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag._label = UiStyle.label("", size, Color("ffd27a"))
	tag._label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tag._label.add_theme_constant_override(&"outline_size", 5)
	tag._label.add_theme_color_override(&"font_outline_color", UiStyle.OUTLINE)
	tag.add_child(tag._label)
	tag._sync()
	return tag


func _process(_delta: float) -> void:
	_sync()  # (one number compared a frame)


func _sync() -> void:
	var coins: int = game.coins if game != null and is_instance_valid(game) else 0
	if coins == _shown:
		return
	_shown = coins
	_label.text = Money.t("%d銭") % coins


## The amount shown (tests).
func shown() -> int:
	return _shown
