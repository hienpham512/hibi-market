extends Node
## Autoload "Backend": the one door to the authority that grants currency,
## items and unlocks (CLAUDE.md, rule 6; docs/tech-architecture.md,
## "Authority"). Holds a BackendService: LocalBackend until the online
## backend is decided and built (Milestone 4).
##
##   var result: BackendResult = await Backend.submit(BackendRequest.new(&"sell", {...}))
##   if result.accepted: play the success sound and animation (rule 7).

## An answer arrived (accepted or refused).
signal request_answered(result: BackendResult)

var service: BackendService = LocalBackend.new()


func submit(request: BackendRequest) -> BackendResult:
	@warning_ignore("redundant_await")  # (the local service answers at once; a server one will not)
	var result: BackendResult = await service.submit(request)
	request_answered.emit(result)
	return result


## The local authority, for features to register their rules on (null when online).
func local() -> LocalBackend:
	return service as LocalBackend


func is_online() -> bool:
	return service.is_online()
