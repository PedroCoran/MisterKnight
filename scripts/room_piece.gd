@tool
class_name RoomPiece
extends Node2D
## Marcador do editor de salas crafted (plugin @tool).
## desenhar na cena scenes/world/room_edit.tscn: cada nó RoomPiece é um
## elemento da sala e é desenhado como preview no editor (godot nativo:
## grid, snap, zoom, inspector). O "Exportar" do RoomEdit converte os
## marcadores em data/crafted_rooms.json.
## Convenção de coordenadas (igual ao jogo):
##   PLATFORM/BREAKABLE/DOOR = centro; ENEMY/CHEST/PROP/SPAWN/HAZARD = base.

enum Kind { PLATFORM, BREAKABLE, HAZARD, ENEMY, CHEST, PROP, SPAWN, DOOR }

const STYLE_COLORS := {
	"stone": Color("6b7691"),
	"warm": Color("c9a86a"),
	"root": Color("7da87a"),
	"crystal": Color("79c8e8"),
	"wall": Color("8b93b8"),
}
const ENEMY_COLORS := {
	"grunt": Color("b13e53"),
	"sentinela": Color("8f2f43"),
	"dummy": Color("696a86"),
}

@export var kind: Kind = Kind.PLATFORM:
	set(value):
		kind = value
		queue_redraw()
@export var size := Vector2(160, 48):
	set(value):
		size = value
		queue_redraw()
@export var style := "stone":
	set(value):
		style = value
		queue_redraw()
@export var width := 180.0:
	set(value):
		width = value
		queue_redraw()
@export var hits := 3:
	set(value):
		hits = value
		queue_redraw()
@export var enemy_id := "grunt":
	set(value):
		enemy_id = value
		queue_redraw()
@export var prop_type := "crystal":
	set(value):
		prop_type = value
		queue_redraw()
@export var prop_scale := 1.0:
	set(value):
		prop_scale = value
		queue_redraw()
@export var coins := 6:
	set(value):
		coins = value
		queue_redraw()
@export var dest := "":
	set(value):
		dest = value
		queue_redraw()


func _draw() -> void:
	match kind:
		Kind.PLATFORM:
			_draw_box(size, STYLE_COLORS.get(style, Color("6b7691")), "")
		Kind.BREAKABLE:
			_draw_box(size, Color("7883a0"), str(hits) + " golpes")
			# trincas sugeridas
			var hw := size.x * 0.5
			var hh := size.y * 0.5
			draw_line(Vector2(-hw * 0.4, -hh), Vector2(-hw * 0.2, 0.0), Color("2a2f45"), 2.0)
			draw_line(Vector2(hw * 0.5, -hh * 0.6), Vector2(hw * 0.3, hh * 0.4), Color("2a2f45"), 2.0)
		Kind.HAZARD:
			_draw_hazard()
		Kind.ENEMY:
			var col: Color = ENEMY_COLORS.get(enemy_id, Color("b13e53"))
			draw_rect(Rect2(-36, -96, 72, 96), col)
			draw_rect(Rect2(-36, -96, 72, 96), Color(0, 0, 0, 0.45), false, 2.0)
			_draw_label(enemy_id.to_upper(), Vector2(-34, -104), 14, Color.WHITE)
		Kind.CHEST:
			draw_rect(Rect2(-40, -52, 80, 52), Color("6e4a2f"))
			draw_rect(Rect2(-40, -52, 80, 20), Color("8a5f3c"))
			draw_rect(Rect2(-6, -40, 12, 20), Color("ffcd75"))
			_draw_label(str(coins) + " moedas", Vector2(-36, -60), 13, Color("f7d27c"))
		Kind.PROP:
			_draw_prop()
		Kind.SPAWN:
			draw_line(Vector2.ZERO, Vector2(0, -64), Color("38b764"), 4.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -64), Vector2(34, -52), Vector2(0, -40),
			]), Color("38b764"))
			_draw_label("SPAWN", Vector2(-24, -74), 14, Color("38b764"))
		Kind.DOOR:
			_draw_door()


func _draw_box(sz: Vector2, col: Color, label: String) -> void:
	draw_rect(Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), col)
	draw_rect(Rect2(-sz.x * 0.5, -sz.y * 0.5, sz.x, sz.y), Color(0, 0, 0, 0.4), false, 2.0)
	if label != "":
		_draw_label(label, Vector2(-sz.x * 0.5 + 4, -sz.y * 0.5 - 8), 14, Color("f4f4f4"))


func _draw_hazard() -> void:
	var hw := width * 0.5
	var n := maxi(2, int(width / 36.0))
	var step := width / float(n)
	for i in n:
		var x0 := -hw + i * step
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 4.0, 0.0), Vector2(x0 + step * 0.5, -38.0), Vector2(x0 + step - 4.0, 0.0),
		]), Color("d9774f"))
	_draw_label("PERIGO", Vector2(-30, -48), 16, Color("f7d27c"))


func _draw_door() -> void:
	var col := Color("ffcd75") if dest != "" else Color("e8a87c")
	draw_rect(Rect2(-45, -120, 90, 240), Color(col, 0.16))
	draw_rect(Rect2(-45, -120, 90, 240), col, false, 3.0)
	var label := ("→ " + dest) if dest != "" else "→ (sem destino)"
	_draw_label(label, Vector2(-42, -130), 15, col)


func _draw_prop() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * prop_scale)
	match prop_type:
		"bell":
			draw_line(Vector2.ZERO, Vector2(0, 26), Color("6e5a40"), 4.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-20, 52), Vector2(-16, 34), Vector2(-7, 26),
				Vector2(7, 26), Vector2(16, 34), Vector2(20, 52),
			]), Color("cd8c52"))
		"crystal":
			draw_colored_polygon(PackedVector2Array([
				Vector2(-11, 0), Vector2(-5, -46), Vector2(1, -58), Vector2(7, -44), Vector2(11, 0),
			]), Color("73eff7"))
		"lamp":
			draw_rect(Rect2(-3, -92, 6, 88), Color("333c57"))
			draw_circle(Vector2(0, -100), 9.0, Color("ffcd75"))
		"fountain":
			draw_rect(Rect2(-90, -26, 180, 26), Color("566c86"))
			draw_rect(Rect2(-42, -78, 84, 12), Color("333c57"))
			draw_circle(Vector2(0, -98), 7.0, Color("ffcd75"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_label(prop_type, Vector2(12, -10), 13, Color(1, 1, 1, 0.7))


func _draw_label(text: String, pos: Vector2, font_size: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)