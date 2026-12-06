extends "res://tests/test_case.gd"
## Backend: requests with ids, validated results, each id applied once.

var local: LocalBackend


func before_each() -> void:
	local = LocalBackend.new()


func test_request_gets_a_unique_id() -> void:
	var a := BackendRequest.new(&"sell")
	var b := BackendRequest.new(&"sell")
	assert_eq(a.request_id.length(), 32)
	assert_true(a.request_id != b.request_id)


func test_unknown_action_is_refused() -> void:
	var result: BackendResult = local.submit(BackendRequest.new(&"nothing"))
	assert_false(result.accepted)
	assert_eq(result.error, &"unknown_action")


func test_handler_validates_and_answers() -> void:
	local.register(&"add", func(request: BackendRequest) -> BackendResult:
		var amount: int = int(request.payload.get("amount", 0))
		if amount <= 0:
			return BackendResult.refuse(request.request_id, &"bad_amount")
		return BackendResult.accept(request.request_id, {"amount": amount}))
	var good: BackendResult = local.submit(BackendRequest.new(&"add", {"amount": 3}))
	assert_true(good.accepted)
	assert_eq(good.data["amount"], 3)
	var bad: BackendResult = local.submit(BackendRequest.new(&"add", {"amount": -1}))
	assert_false(bad.accepted)
	assert_eq(bad.error, &"bad_amount")


func test_same_request_id_is_applied_once_and_replayed() -> void:
	var counter: Array[int] = [0]
	local.register(&"grant", func(request: BackendRequest) -> BackendResult:
		counter[0] += 1
		return BackendResult.accept(request.request_id, {"total": counter[0]}))
	var request := BackendRequest.new(&"grant")
	var first: BackendResult = local.submit(request)
	var retry: BackendResult = local.submit(BackendRequest.new(&"grant", {}, request.request_id))
	assert_eq(counter[0], 1, "applied once")
	assert_eq(retry.data["total"], first.data["total"], "same answer replayed")
	assert_eq(retry.request_id, request.request_id)


func test_request_without_id_is_refused() -> void:
	var request := BackendRequest.new(&"grant")
	request.request_id = ""
	assert_eq(local.submit(request).error, &"missing_request_id")


func test_handler_returning_nothing_is_refused() -> void:
	local.register(&"broken", func(_request: BackendRequest) -> BackendResult: return null)
	assert_eq(local.submit(BackendRequest.new(&"broken")).error, &"handler_failed")


func test_replay_memory_is_bounded() -> void:
	local.register(&"ok", func(request: BackendRequest) -> BackendResult: return BackendResult.accept(request.request_id))
	for i: int in LocalBackend.REPLAY_LIMIT + 10:
		local.submit(BackendRequest.new(&"ok"))
	assert_eq(local._answers.size(), LocalBackend.REPLAY_LIMIT)


func test_autoload_starts_local_and_emits_answers() -> void:
	var backend: Node = tree.root.get_node(^"Backend")
	assert_false(backend.is_online())
	assert_true(backend.local() != null)
	var seen: Array[BackendResult] = []
	var listener: Callable = func(result: BackendResult) -> void: seen.append(result)
	backend.request_answered.connect(listener)
	var result: BackendResult = await backend.submit(BackendRequest.new(&"not_registered"))
	backend.request_answered.disconnect(listener)
	assert_false(result.accepted)
	assert_eq(seen.size(), 1)
