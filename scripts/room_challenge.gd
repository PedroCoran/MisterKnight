class_name RoomChallenge
extends Area2D
## Armadilha ambiental reutilizável para salas de travessia e combate.
## O dano usa a mesma convenção do Player e a arte é desenhada em tempo real,
## mantendo o desafio legível mesmo quando a sala usa sprites diferentes.

@export var challenge_size := Vector2(180.0, 52.0)
@export var damage := 0.5
@export var accent := Color("b13e53")
@export var label := "PERIGO"

var _time := 0.0
var _cooldown := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = challenge_size
	shape.shape = rectangle
	shape.position = Vector2(0.0, -challenge_size.y * 0.45)
	add_child(shape)
	# Aviso textual visivel acima das laminas (o export "label" antes nao era desenhado).
	var warning_label := Label.new()
	warning_label.text = label
	warning_label.position = Vector2(-challenge_size.x * 0.5, -challenge_size.y - 46.0)
	warning_label.size = Vector2(challenge_size.x, 30.0)
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_label.add_theme_font_size_override("font_size", 20)
	warning_label.add_theme_color_override("font_color", Color("f7d27c"))
	warning_label.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	warning_label.add_theme_constant_override("outline_size", 6)
	add_child(warning_label)
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	queue_redraw()


func _draw() -> void:
	var pulse := 0.65 + 0.25 * sin(_time * 5.0)
	var half_width := challenge_size.x * 0.5
	var base_y := 0.0
	var spike_height := challenge_size.y * 0.72
	draw_rect(Rect2(-half_width, -challenge_size.y * 0.18, challenge_size.x, 8.0), Color(accent, 0.25 * pulse))
	draw_line(Vector2(-half_width, 4.0), Vector2(half_width, 4.0), Color(accent, 0.9), 5.0)
	var spike_count := maxi(2, int(challenge_size.x / 36.0))
	var step := challenge_size.x / float(spike_count)
	for i in spike_count:
		var left := -half_width + i * step
		var points := PackedVector2Array([
			Vector2(left + 4.0, base_y),
			Vector2(left + step * 0.5, -spike_height),
			Vector2(left + step - 4.0, base_y),
		])
		draw_colored_polygon(points, Color(accent, 0.72 + 0.12 * pulse))
		draw_polyline(points, Color("f7d27c", 0.85), 3.0)
	# Pequeno brilho pulsante para comunicar timing e distância.
	draw_circle(Vector2(0.0, -spike_height - 14.0), 3.0 + pulse * 3.0, Color("f7d27c", 0.7))


func _on_body_entered(body: Node2D) -> void:
	if _cooldown > 0.0 or not body is Player:
		return
	_cooldown = 0.8
	var player := body as Player
	player.take_damage(damage, self)
	var fx := get_tree().get_first_node_in_group("fx_particles")
	if fx != null:
		fx.burst(global_position + Vector2(0.0, -challenge_size.y * 0.4), accent, 8, 90.0, 0.35, 5.0)
