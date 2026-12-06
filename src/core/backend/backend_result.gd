class_name BackendResult
extends RefCounted
## The authority's answer to a BackendRequest: accepted (with the new
## state in `data`) or refused (with an `error` id the UI can explain).
## Success sounds and animations play only on an accepted result (rule 7).

var request_id: String
var accepted: bool
## Refusal reason id (e.g. &"not_enough_coins"), empty when accepted.
var error: StringName
var data: Dictionary


static func accept(p_request_id: String, p_data: Dictionary = {}) -> BackendResult:
	var result := BackendResult.new()
	result.request_id = p_request_id
	result.accepted = true
	result.data = p_data
	return result


static func refuse(p_request_id: String, p_error: StringName) -> BackendResult:
	var result := BackendResult.new()
	result.request_id = p_request_id
	result.accepted = false
	result.error = p_error
	return result
