@tool
extends EditorPlugin

const ApollonContextMenu = preload("res://addons/apollon/apollon_context_menu.gd")
var context_menu_plugin: EditorContextMenuPlugin
var tcp_server: TCPServer

func _enter_tree() -> void:
	context_menu_plugin = ApollonContextMenu.new()
	# Enrengistre le plugin pour fonctionne sur le dock système
	add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_FILESYSTEM, context_menu_plugin)
	
	tcp_server = TCPServer.new()
	
	tcp_server.listen(2510, "127.0.0.1")

func _exit_tree() -> void:
	# Nettoyage du plugin
	if context_menu_plugin:
		remove_context_menu_plugin(context_menu_plugin)
		context_menu_plugin = null
	
	if tcp_server:
		tcp_server = null

func _enable_plugin() -> void:
	# Add autoloads here.
	pass


func _disable_plugin() -> void:
	# Remove autoloads here.
	pass
