@tool
extends EditorPlugin
## Plugin do editor de salas crafted: adiciona o item de menu
## Projeto > Ferramentas > "Editor de salas crafted", que abre a cena
## template scenes/world/room_edit.tscn (scripts @tool).

const MENU_ITEM := "Editor de salas crafted"
const EDIT_SCENE := "res://scenes/world/room_edit.tscn"


func _enter_tree() -> void:
	add_tool_menu_item(MENU_ITEM, _open_editor_scene)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU_ITEM)


func _open_editor_scene() -> void:
	get_editor_interface().open_scene_from_path(EDIT_SCENE)