class_name BackendService
extends RefCounted
## The interface every authority implements: the local one now
## (LocalBackend), a server RPC later (Nakama, pending the owner's yes;
## docs/decisions.md). Gameplay and UI only ever talk to this interface,
## through the Backend autoload, so switching never touches them.
##
## Callers always `await` submit(): a server answer takes time, a local one
## comes at once, and the calling code is the same for both.


func submit(request: BackendRequest) -> BackendResult:
	return BackendResult.refuse(request.request_id, &"not_implemented")


## Whether this authority is a server (false: the local implementation).
func is_online() -> bool:
	return false
