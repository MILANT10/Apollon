@tool
extends EditorPlugin

# Plugin editor settings
const SETTING_USE_REDIRECT: String = "apollon/use_https_redirect"
const SETTING_REDIRECT_URL: String = "apollon/redirect_url"
const DEFAULT_REDIRECT_URL: String = "https://milant10.github.io/Apollon/?path="

const SCRIPT_FILE_EXTENSION: Array[String] = ["gd", "tres", "gdshader"]
const PLAIN_TEXT_FILE_EXTENSION: Array[String] = ["txt", "md", "cfg", "ini", "log", "json", "yml", "yaml", "toml", "xml"]
const SCENE_FILE_EXTENSION: Array[String] = ["tscn", "scn", "res"]

# Context menu
const ApollonContextMenu = preload("res://addons/apollon/apollon_context_menu.gd")
var context_menu_plugin: EditorContextMenuPlugin

# TCP and stream management
var tcp_server: TCPServer
var stream_tcp_server: StreamPeerTCP

# Register the plugin on the filesystem dock and register the protocol
func _enter_tree() -> void:
	setup_editor_settings()
	setup_os_link()
	
	context_menu_plugin = ApollonContextMenu.new()
	add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_FILESYSTEM, context_menu_plugin)
	
	# Create TCP server
	tcp_server = TCPServer.new()
	
	# Listen on server and handle error
	var tcpError: Error = tcp_server.listen(2510, "127.0.0.1")
	if tcpError:
		print("une erreur est survenue")
		

# Plugin cleanup
func _exit_tree() -> void:
	if context_menu_plugin:
		remove_context_menu_plugin(context_menu_plugin)
		context_menu_plugin = null
	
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
			var extension: String = link.get_extension().strip_edges()
			link = link.replace("godot:///", "res://").strip_edges()
					
			if not FileAccess.file_exists(link):
				return
						
			# Action based on extension type
			match extension:
				_ when extension in SCENE_FILE_EXTENSION:
					open_scene_file(link)
				_ when extension in SCRIPT_FILE_EXTENSION:
					open_script_file(link)
				_ when extension in PLAIN_TEXT_FILE_EXTENSION:
					open_text_file_via_dock(link)
				_:
					EditorInterface.get_file_system_dock().navigate_to_path(link)
					
			# Bring editor window to foreground
			DisplayServer.window_move_to_foreground()
					
			stream_tcp_server.disconnect_from_host()
			stream_tcp_server = null

func _enable_plugin() -> void:
	# Add autoloads here.
	pass

func _disable_plugin() -> void:
	# Remove autoloads here.
	pass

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
	
func setup_os_link() -> void:
	var godot_path: String = OS.get_executable_path()
	var relay_path: String = ProjectSettings.globalize_path("res://addons/apollon/relais.gd")
	var user_os: String = OS.get_name()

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

	# Option to enable/disable HTTPS redirection
	if not settings.has_setting(SETTING_USE_REDIRECT):
		settings.set_setting(SETTING_USE_REDIRECT, false)
	settings.set_initial_value(SETTING_USE_REDIRECT, false, false)
	settings.add_property_info({
		"name": SETTING_USE_REDIRECT,
		"type": TYPE_BOOL,
	})

	# Option to set the redirect page URL
	if not settings.has_setting(SETTING_REDIRECT_URL):
		settings.set_setting(SETTING_REDIRECT_URL, DEFAULT_REDIRECT_URL)
	settings.set_initial_value(SETTING_REDIRECT_URL, DEFAULT_REDIRECT_URL, false)
	settings.add_property_info({
		"name": SETTING_REDIRECT_URL,
		"type": TYPE_STRING,
	})
