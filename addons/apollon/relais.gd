@tool
extends SceneTree

var stream_tcp: StreamPeerTCP
var chemin: String

# Check arguments and try to reach the existing TCP server
func _init() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("godot:///"):
			chemin = arg.uri_decode()
			break

	if chemin.is_empty():
		quit()
		return
	
	# Connect to the existing TCP server
	stream_tcp = StreamPeerTCP.new()
	
	# Check port in the saved file
	var port: int = 2510
	var port_file_path: String = get_script().resource_path.get_base_dir().path_join(".port")
	if FileAccess.file_exists(port_file_path):
		var saved_port: int = FileAccess.get_file_as_string(port_file_path).strip_edges().to_int()
		if saved_port > 0:
			port = saved_port

	var error: Error = stream_tcp.connect_to_host("127.0.0.1", port)
	
	if error:
		print("une erreur est survenue")

func _process(_delta: float) -> bool:
	if not stream_tcp:
		return false

	stream_tcp.poll()
	var status = stream_tcp.get_status()

	if status == StreamPeerTCP.STATUS_CONNECTING:
		return false

	# Send a message if the server is connected
	if status == StreamPeerTCP.STATUS_CONNECTED:
		var message = chemin.to_utf8_buffer()
		
		stream_tcp.put_data(message)
		stream_tcp.disconnect_from_host()
		quit()
		return true
	else:
		# Otherwise launch Godot with the project and file path
		var script_dir = get_script().resource_path.get_base_dir()
		var project_path = script_dir.get_base_dir().get_base_dir()
		var target_file = chemin.replace("godot:///", "res://")
	
		OS.create_process(OS.get_executable_path(), ["--path", project_path, "-e", target_file])
		quit()
		return true
	
	return true
