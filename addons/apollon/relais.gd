@tool
extends SceneTree

var stream_tcp: StreamPeerTCP
var chemin: String

# Check les arguments et essaye de contacter le serveur TCP existant
func _init() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("godot:///"):
			chemin = arg.uri_decode()
			break

	if chemin.is_empty():
		quit()
		return
	
	# Connexion au serveur TCP existant
	stream_tcp = StreamPeerTCP.new()
	var error:Error = stream_tcp.connect_to_host("127.0.0.1", 2510)
	if error:
		print("une erreur est survenue")

func _process(_delta: float) -> bool:
	if not stream_tcp:
		return false

	stream_tcp.poll()
	var status = stream_tcp.get_status()

	if status == StreamPeerTCP.STATUS_CONNECTING:
		return false

	# Si le serveur est connecté on envoie un message
	if status == StreamPeerTCP.STATUS_CONNECTED:
		var message = chemin.to_utf8_buffer()
		
		stream_tcp.put_data(message)
		stream_tcp.disconnect_from_host()
		quit()
		return true
	else:
		# Sinon on instancie godot avec le projet et le chemin du fichier
		var script_dir = get_script().resource_path.get_base_dir()
		var project_path = script_dir.get_base_dir().get_base_dir()
		var target_file = chemin.replace("godot:///", "res://")
	
		OS.create_process(OS.get_executable_path(), ["--path", project_path, "-e", target_file])
		quit()
		return true
	
	return true
