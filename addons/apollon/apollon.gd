@tool
extends EditorPlugin

# All the plugin options
const PLUGIN_EDITOR_SETTINGS: Dictionary = {
	"apollon/use_https_redirect": {"value": false, "type": TYPE_BOOL},
	"apollon/redirect_url": {"value": "https://milant10.github.io/Apollon/?path=", "type": TYPE_STRING},
	"apollon/tcp_port": {"value": 2510, "type": TYPE_INT},
}

# File extensions
const SCRIPT_FILE_EXTENSION: Array[String] = ["gd"]
const PLAIN_TEXT_FILE_EXTENSION: Array[String] = ["txt", "md", "cfg", "ini", "log", "json", "yml", "yaml", "toml", "xml"]
const SCENE_FILE_EXTENSION: Array[String] = ["tscn", "scn", "res"]

var current_port: int = -1

# Context menus
const ApollonFileContextMenu = preload("res://addons/apollon/apollon_file_context_menu.gd")
var file_context_menu_plugin: EditorContextMenuPlugin

const ApollonCodeContextMenu = preload("res://addons/apollon/apollon_code_context_menu.gd")
var code_context_menu_plugin: EditorContextMenuPlugin

# TCP and stream management
var tcp_server: TCPServer
var stream_tcp_server: StreamPeerTCP

# Register the plugin on the filesystem dock and register the protocol
func _enter_tree() -> void:
	setup_editor_settings()
	setup_os_link()

	# Register the file context menu
	file_context_menu_plugin = ApollonFileContextMenu.new()
	add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_FILESYSTEM, file_context_menu_plugin)
	
	# Register the code context menu
	code_context_menu_plugin = ApollonCodeContextMenu.new()
	add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_SCRIPT_EDITOR_CODE, code_context_menu_plugin)

	var settings: EditorSettings = EditorInterface.get_editor_settings()
	if not settings.settings_changed.is_connected(_on_editor_settings_changed):
		settings.settings_changed.connect(_on_editor_settings_changed)

	start_tcp_server()

# Plugin cleanup
func _exit_tree() -> void:
	if file_context_menu_plugin:
		remove_context_menu_plugin(file_context_menu_plugin)
		file_context_menu_plugin = null
		
	if code_context_menu_plugin:
		remove_context_menu_plugin(code_context_menu_plugin)
		code_context_menu_plugin = null
	
	if tcp_server:
		tcp_server.stop()
		tcp_server = null

func _process(_delta: float) -> void:
	if not tcp_server:
		return
	
	# Check if the server is ready to accept a connection
	if tcp_server.is_connection_available():
		var peerTcp: StreamPeerTCP = tcp_server.take_connection()
		
		if peerTcp:
			stream_tcp_server = peerTcp
			
	if not stream_tcp_server: return
	
	# Poll server for incoming data
	stream_tcp_server.poll()
	if stream_tcp_server.get_status() == StreamPeerTCP.STATUS_CONNECTED and stream_tcp_server.get_available_bytes() > 0:
		var link: String = stream_tcp_server.get_utf8_string(stream_tcp_server.get_available_bytes())
		if link.contains("godot:///"):
			var link_type = link.get_slice("'", 1) 
			link = link.replace("godot:///", "res://").strip_edges()
			
			match link_type:
				"file":
					handle_file_type(link)
				"folder":
					navigate_to_folder(link)
					
			# Bring editor window to foreground
			DisplayServer.window_move_to_foreground()
					
			stream_tcp_server.disconnect_from_host()
			stream_tcp_server = null
			
func handle_file_type(link: String):
	var extension: String = link.get_extension().strip_edges()
	var correct_path:String = link.split("type")[0]
	if not FileAccess.file_exists(correct_path):
		print("The file you asked for seems to not exist")
		return
	# Action based on extension type
	match extension:
		_ when extension in SCENE_FILE_EXTENSION:
			open_scene_file(correct_path)
		_ when extension in SCRIPT_FILE_EXTENSION:
			open_script_file(correct_path)
		_ when extension in PLAIN_TEXT_FILE_EXTENSION:
			open_text_file_via_dock(correct_path)
		_:
			open_in_inspector(correct_path)
	
func _disable_plugin() -> void:
	cleanup_editor_settings()
	
func navigate_to_folder(link: String):
	var dock: FileSystemDock = EditorInterface.get_file_system_dock()
	var path: String = link.split("type")[0]
	dock.navigate_to_path(path)

# Handle opening scene files
func open_scene_file(link: String)-> void:
	var metadata: String = FileAccess.get_file_as_string(link)
	var type: String = metadata.get_slice('"', 5) # Get the root type directly from metadata
	
	match type:
		"Node3D":
			EditorInterface.set_main_screen_editor("3D")
		"Node2D", "Control":
			EditorInterface.set_main_screen_editor("2D")

	EditorInterface.open_scene_from_path(link)

# Handle opening script files
func open_script_file(link: String)-> void:
	if not ResourceLoader.exists(link):
		EditorInterface.get_file_system_dock().navigate_to_path(link)
		return
	EditorInterface.edit_resource(load(link))
	EditorInterface.set_main_screen_editor("Script")
	if link.contains("line"):
		var line = link.get_slice('', 2)
		var script_editor = EditorInterface.get_script_editor()
		var current_editor = script_editor.get_current_editor()
		var code_edit := current_editor.get_base_editor() as CodeEdit
		if code_edit:
			print(line)
			code_edit.set_caret_line(line)
			code_edit.center_viewport_to_caret()

# Open plain text files by simulating activation in the FileSystem dock
func open_text_file_via_dock(link: String) -> void:
	var dock: FileSystemDock = EditorInterface.get_file_system_dock()
	dock.navigate_to_path(link)
	await get_tree().process_frame

	var trees: Array[Node] = dock.find_children("*", "Tree", true, false)
	for node in trees:
		var tree := node as Tree
		if not tree:
			continue
		var selected: TreeItem = tree.get_selected()
		if selected and String(selected.get_metadata(0)) == link:
			tree.item_activated.emit()
			return

# Open file in the Inspector dock
func open_in_inspector(link: String):
	if not ResourceLoader.exists(link):
		EditorInterface.get_file_system_dock().navigate_to_path(link)
		return
	EditorInterface.edit_resource(load(link))
	
# Register the protocol inside the user's os
func setup_os_link() -> void:
	var godot_path: String = OS.get_executable_path()
	var relay_path: String = ProjectSettings.globalize_path("res://addons/apollon/relais.gd")
	var user_os: String = OS.get_name()

	# Windows protocol registration
	if user_os == "Windows":
		var command_value: String = '"%s" --headless -s "%s" "%%1"' % [godot_path, relay_path]
		var result: Array = []
		var exit_code := OS.execute(
			"reg.exe",
			["query", "HKCU\\Software\\Classes\\godot\\shell\\open\\command", "/ve"],
			result
		)

		var needs_update: bool = exit_code != 0 or result.is_empty() or not String(result[0]).contains(relay_path)
		if needs_update:
			OS.execute("reg.exe", ["add", "HKCU\\Software\\Classes\\godot", "/ve", "/d", "URL:Godot Apollon Protocol", "/f"])
			OS.execute("reg.exe", ["add", "HKCU\\Software\\Classes\\godot", "/v", "URL Protocol", "/d", "", "/f"])
			OS.execute("reg.exe", ["add", "HKCU\\Software\\Classes\\godot\\shell\\open\\command", "/ve", "/d", command_value, "/f"])

	# Linux protocol registration 
	elif user_os == "Linux":
		var apps_dir: String = OS.get_environment("HOME") + "/.local/share/applications"
		var desktop_file_name: String = "godot-apollon.desktop"
		var desktop_file_path: String = apps_dir + "/" + desktop_file_name

		var expected_exec: String = 'Exec="%s" --headless -s "%s" %%u' % [godot_path, relay_path]
		var desktop_content := "\n".join([
			"[Desktop Entry]",
			"Name=Godot Apollon",
			"Type=Application",
			expected_exec,
			"MimeType=x-scheme-handler/godot;",
			"NoDisplay=true",
			""
		])

		# Check Linux protocol registration
		var result: Array = []
		OS.execute("xdg-mime", ["query", "default", "x-scheme-handler/godot"], result)
		var is_default := not result.is_empty() and String(result[0]).strip_edges() == desktop_file_name

		# Check if the .desktop file already exists and is up to date
		var file_is_up_to_date := false
		if FileAccess.file_exists(desktop_file_path):
			var existing:String = FileAccess.get_file_as_string(desktop_file_path)
			file_is_up_to_date = existing.contains(expected_exec)

		if not is_default or not file_is_up_to_date:
			DirAccess.make_dir_recursive_absolute(apps_dir)

			var file: FileAccess = FileAccess.open(desktop_file_path, FileAccess.WRITE)
			if file == null:
				push_error("Impossible de créer " + desktop_file_path)
				return
			file.store_string(desktop_content)
			file.close()

			OS.execute("xdg-mime", ["default", desktop_file_name, "x-scheme-handler/godot"])
			OS.execute("update-desktop-database", [apps_dir])
			
# Setup plugin editor settings
func setup_editor_settings() -> void:
	var settings:EditorSettings = EditorInterface.get_editor_settings()
	
	# Add all the plugin options
	for setting_name in PLUGIN_EDITOR_SETTINGS:
		var setting: Dictionary = PLUGIN_EDITOR_SETTINGS[setting_name]
		if not settings.has_setting(setting_name):
			settings.set_setting(setting_name, setting["value"])
		settings.set_initial_value(setting_name, setting["value"], false)
		settings.add_property_info({
			"name": setting_name,
			"type": setting["type"]
		})
		
# Cleanup plugin editor settings
func cleanup_editor_settings() -> void:
	var settings:EditorSettings = EditorInterface.get_editor_settings()
	
	for setting_name in PLUGIN_EDITOR_SETTINGS:
		if settings.has_setting(setting_name):
			settings.erase(setting_name)
			
func start_tcp_server() -> void:
	if tcp_server:
		tcp_server.stop()
		stream_tcp_server = null

	tcp_server = TCPServer.new()
	current_port = EditorInterface.get_editor_settings().get_setting("apollon/tcp_port")
	var port_file := FileAccess.open("res://addons/apollon/.port", FileAccess.WRITE)
	if port_file:
		port_file.store_string(str(current_port))
		port_file.close()

	var tcpError: Error = tcp_server.listen(current_port, "127.0.0.1")
	if tcpError:
		print("Apollon: erreur d'écoute sur le port ", current_port)
	else:
		print("Apollon écoute bien sur le port ", current_port)
			
func _on_editor_settings_changed() -> void:
	var new_port: int = EditorInterface.get_editor_settings().get_setting("apollon/tcp_port")
	if new_port != current_port:
		start_tcp_server()
