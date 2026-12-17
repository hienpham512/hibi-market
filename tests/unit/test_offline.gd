extends "res://tests/test_case.gd"
## D1095 (the owner: "make sure the game is offline"): nothing in the game's code opens a connection, and the authority
## is the local one. A networking class or call appearing in src/ fails this test (the look-dev studio's Blender
## process is local and allowed).

const NETWORK_WORDS: Array[String] = ["HTTPRequest", "HTTPClient", "StreamPeerTCP", "StreamPeerTLS", "PacketPeerUDP",
	"WebSocketPeer", "ENetMultiplayerPeer", "ENetConnection", "WebRTC", "TCPServer", "UDPServer", "MultiplayerPeer",
	"OS.shell_open", "IP.resolve_hostname"]


func _scripts(dir: String, out: Array[String]) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		_scripts(dir.path_join(d), out)


func test_no_network_code() -> void:
	var files: Array[String] = []
	_scripts("res://src", files)
	assert_true(files.size() > 50, "the game's scripts found")
	var found: Array[String] = []
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		for w: String in NETWORK_WORDS:
			if text.contains(w):
				found.append("%s: %s" % [path, w])
	assert_true(found.is_empty(), "no networking in the game: %s" % ", ".join(found))


func test_backend_is_local() -> void:
	assert_false(LocalBackend.new().is_online(), "the authority is the local one")
