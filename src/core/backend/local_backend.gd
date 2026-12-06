class_name LocalBackend
extends BackendService
## The offline authority (Milestone 2 and offline play): runs the same
## validation the server will, on this device. Features register a handler
## per action; a handler takes the request and returns a BackendResult.
## Each request id is applied once: sending it again replays the stored
## answer instead of applying it twice (as the server will).

## How many answers are kept for replay (oldest dropped first).
const REPLAY_LIMIT: int = 256

var _handlers: Dictionary[StringName, Callable] = {}
var _answers: Dictionary[String, BackendResult] = {}
var _order: Array[String] = []


## Registers the rule that validates and applies one action.
func register(action: StringName, handler: Callable) -> void:
	_handlers[action] = handler


func has_action(action: StringName) -> bool:
	return _handlers.has(action)


func submit(request: BackendRequest) -> BackendResult:
	if request.request_id.is_empty():
		return BackendResult.refuse("", &"missing_request_id")
	if _answers.has(request.request_id):
		return _answers[request.request_id]
	var result: BackendResult
	if not _handlers.has(request.action):
		result = BackendResult.refuse(request.request_id, &"unknown_action")
	else:
		result = _handlers[request.action].call(request) as BackendResult
		if result == null:
			result = BackendResult.refuse(request.request_id, &"handler_failed")
		result.request_id = request.request_id
	_remember(result)
	return result


func _remember(result: BackendResult) -> void:
	_answers[result.request_id] = result
	_order.append(result.request_id)
	while _order.size() > REPLAY_LIMIT:
		_answers.erase(_order.pop_front())
