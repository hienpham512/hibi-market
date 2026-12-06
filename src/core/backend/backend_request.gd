class_name BackendRequest
extends RefCounted
## Something the player asks for that grants or spends currency, items or
## unlocks (CLAUDE.md, rule 6). It carries a request id, so the authority
## applies it once and replays the same answer if it is sent again (a retry
## on a weak connection).

var action: StringName
var payload: Dictionary
var request_id: String


func _init(p_action: StringName, p_payload: Dictionary = {}, p_request_id: String = "") -> void:
	action = p_action
	payload = p_payload
	request_id = p_request_id if not p_request_id.is_empty() else BackendRequest.new_id()


static var _rng: RandomNumberGenerator


## A new random request id (128 bits as 32 hex characters).
static func new_id() -> String:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	return "%08x%08x%08x%08x" % [_rng.randi(), _rng.randi(), _rng.randi(), _rng.randi()]
