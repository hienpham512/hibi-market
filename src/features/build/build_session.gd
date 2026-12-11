class_name BuildSession
extends RefCounted
## Polish-03 #4–11 (the owner: "same build mode for farm, market and farmhouse; match Hibi Town's flow"): one build
## session, whichever place: what the shop put in the cart (bought only on Done, in one request), what was placed from
## each kind of thing (so the ghost knows whether one is left: green or red), and the steps to undo and redo. A place's
## build mode keeps one while building; the shared bar (BuildBar) shows its Undo, Redo, Discard and Done.

signal changed

## key -> {name, icon, price, qty}: bought in the shop this session, paid for on Done.
var cart: Dictionary = {}
## key -> how many of it were placed this session (from what the player had, then from the cart).
var used: Dictionary = {}
var _undo: Array = []  # [{undo: Callable, redo: Callable}], newest last
var _redo: Array = []
var _busy: bool = false


func add_to_cart(key: String, item_name: String, icon: String, price: int, qty: int) -> void:
	if qty <= 0:
		return
	if not cart.has(key):
		cart[key] = {"name": item_name, "icon": icon, "price": price, "qty": 0}
	cart[key].qty = int(cart[key].qty) + qty
	changed.emit()


func in_cart(key: String) -> int:
	return int((cart.get(key, {}) as Dictionary).get("qty", 0))


## How many of `key` are left to place: what the player had at the start, plus the cart, less what was placed.
func left(key: String, owned: int) -> int:
	return owned + in_cart(key) - int(used.get(key, 0))


## One more of `key` placed (true if it came from the cart: the player did not have enough of their own).
func take(key: String, owned: int) -> bool:
	used[key] = int(used.get(key, 0)) + 1
	changed.emit()
	return int(used[key]) > owned


func give_back(key: String) -> void:
	used[key] = maxi(0, int(used.get(key, 0)) - 1)
	changed.emit()


## How many of `key` placed this session came out of the cart (not the player's own).
func from_cart(key: String, owned: int) -> int:
	return clampi(int(used.get(key, 0)) - owned, 0, in_cart(key))


func total() -> int:
	var t: int = 0
	for key: String in cart:
		t += int(cart[key].price) * int(cart[key].qty)
	return t


## The cart for the pay request: [{key, qty}].
func cart_items() -> Array:
	var out: Array = []
	for key: String in cart:
		out.append({"key": key, "qty": int(cart[key].qty)})
	return out


## The cart for the confirmation's list: [[icon, name, qty, price each]].
func cart_lines() -> Array:
	var out: Array = []
	for key: String in cart:
		var c: Dictionary = cart[key]
		out.append([String(c.icon), String(c.name), int(c.qty), int(c.price)])
	return out


## A step done: how to take it back, and how to do it again (either may be a coroutine).
func push(undo_step: Callable, redo_step: Callable) -> void:
	_undo.append({"undo": undo_step, "redo": redo_step})
	_redo.clear()
	changed.emit()


func can_undo() -> bool:
	return not _undo.is_empty() and not _busy


func can_redo() -> bool:
	return not _redo.is_empty() and not _busy


func undo() -> void:
	if not can_undo():
		return
	_busy = true
	var step: Dictionary = _undo.pop_back()
	await (step.undo as Callable).call()
	_redo.append(step)
	_busy = false
	changed.emit()


func redo() -> void:
	if not can_redo():
		return
	_busy = true
	var step: Dictionary = _redo.pop_back()
	await (step.redo as Callable).call()
	_undo.append(step)
	_busy = false
	changed.emit()


## Discard: every step taken back, newest first; the cart emptied.
func undo_all() -> void:
	while not _undo.is_empty():
		_busy = false
		await undo()
	_redo.clear()
	cart.clear()
	used.clear()
	changed.emit()


func clear() -> void:
	_undo.clear()
	_redo.clear()
	cart.clear()
	used.clear()
	changed.emit()
