@tool
extends EditorContextMenuPlugin

func _popup_menu(paths: PackedStringArray) -> void:
	# Ne s'affiche que si au moins un fichier/dossier est sélectionné
	if paths.is_empty():
		return
	
	# Ajoute l'entrée dans le menu clic droit
	add_context_menu_item("Copier le lien Apollon", _on_copy_link_pressed)

func _on_copy_link_pressed(paths: PackedStringArray) -> void:
	var target_path:String = paths[0] # Le chemin res://... du fichier cliqué
	DisplayServer.clipboard_set("godot://open?path=" + target_path)
	print("Lien copié : ", target_path)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
