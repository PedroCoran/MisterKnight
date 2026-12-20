class_name MenuBackground
extends Control
## Fundo procedural dos menus: noite, lua, ruínas de castelo em silhueta,
## névoa e brasas subindo. Paleta restrita de docs/04-arte-e-audio.md.
## Desenhado com retângulos (estética pixel/chunky) e animado por tempo.
## A geometria é gerada UMA vez em _ready (RNG fixo) e só a animação muda.

# Paleta do projeto
const SKY_TOP := Color("1a1c2c")
const SKY_MID := Color("333c57")
const SKY_HORIZON := Color("4a5a75")
const MOON := Color("94b0c2")
const CRATER := Color("566c86")
const FAR_SIL := Color("333c57")
const NEAR_SIL := Color("1a1c2c")
const GROUND := Color("0e0f17")
const WARM := Color("ffcd75")
const MIST := Color("94b0c2")

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _stars: Array[Dictionary] = []
var _embers: Array[Dictionary] = []
var _far_towers: Array[Dictionary] = []
var _near_towers: Array[Dictionary] = []
var _windows: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 0x4D4B4E47  # "MKBG" — fundo sempre igual entre execuções
	_build_stars()
	_build_embers()
	_build_castles()
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	var size := get_rect().size
	for ember in _embers:
		var pos: Vector2 = ember.pos
		pos.y -= ember.speed * delta
		pos.x += sin(_time * 1.5 + ember.phase) * 14.0 * delta
		if pos.y < size.y * 0.55:
			pos.y = size.y + _rng.randf_range(0.0, 80.0)
			pos.x = _rng.randf_range(0.0, size.x)
		ember.pos = pos
	queue_redraw()


func _draw() -> void:
	var size := get_rect().size
	_draw_sky(size)
	_draw_moon(size)
	_draw_stars()
	_draw_towers(_far_towers)
	_draw_mist(size, 0.78)
	_draw_towers(_near_towers)
	_draw_windows()
	_draw_mist(size, 0.955)
	_draw_ground(size)
	_draw_fog(size)
	_draw_embers()
	_draw_vignette(size)


# ---------------------------------------------------------------- camadas

func _draw_sky(size: Vector2) -> void:
	var bands := 48
	var band_h := size.y / bands
	for i in bands:
		var t := float(i) / bands
		var color: Color
		if t < 0.7:
			color = SKY_TOP.lerp(SKY_MID, t / 0.7)
		else:
			color = SKY_MID.lerp(SKY_HORIZON, (t - 0.7) / 0.3)
		draw_rect(Rect2(0, i * band_h - 1, size.x, band_h + 2), color)


func _draw_moon(size: Vector2) -> void:
	var center := Vector2(size.x * 0.72, size.y * 0.22)
	var radius := 118.0

	for i in range(3, 0, -1):
		draw_circle(center, radius + i * 36.0, Color(MIST, 0.035))

	# disco "pixelado": células quadradas dentro do círculo
	var cell := 8.0
	var r2 := radius * radius
	var y := center.y - radius
	while y < center.y + radius:
		var x := center.x - radius
		while x < center.x + radius:
			var dx := x + cell * 0.5 - center.x
			var dy := y + cell * 0.5 - center.y
			if dx * dx + dy * dy <= r2:
				draw_rect(Rect2(x, y, cell, cell), Color(MOON, 0.9))
			x += cell
		y += cell

	# crateras
	for crater: Vector2 in [Vector2(-38, -30), Vector2(30, -52), Vector2(44, 30), Vector2(-22, 48), Vector2(-58, 18)]:
		var c := center + crater
		var cr := 16.0 + fmod(absf(crater.x), 20.0)
		var cy := c.y - cr
		while cy < c.y + cr:
			var cx := c.x - cr
			while cx < c.x + cr:
				var dx := cx + 4.0 - c.x
				var dy := cy + 4.0 - c.y
				if dx * dx + dy * dy <= cr * cr:
					draw_rect(Rect2(cx, cy, 8, 8), Color(CRATER, 0.5))
				cx += 8.0
			cy += 8.0


func _draw_stars() -> void:
	for star in _stars:
		var twinkle: float = 0.65 + 0.35 * sin(_time * star.speed + star.phase)
		draw_rect(Rect2(star.pos, Vector2(star.size, star.size)), Color(MIST, star.alpha * twinkle))


func _draw_towers(towers: Array[Dictionary]) -> void:
	for tower in towers:
		var x: float = tower.x
		var w: float = tower.w
		var h: float = tower.h
		var base_y: float = tower.base_y
		var color: Color = tower.color
		draw_rect(Rect2(x, base_y - h, w, h), color)
		# ameias (merlons)
		var merlon := 18.0
		var gap := 14.0
		var count := int(w / (merlon + gap))
		for i in count:
			draw_rect(Rect2(x + i * (merlon + gap), base_y - h - 18, merlon, 18), color)
		# telhado em degraus nas torres altas
		if h > 260.0:
			var roof_y := base_y - h - 18
			var roof_w := w * 0.8
			for i in 4:
				draw_rect(Rect2(x + (w - roof_w) * 0.5, roof_y - (i + 1) * 14.0, roof_w, 14.0), color)
				roof_w *= 0.72


func _draw_windows() -> void:
	for window in _windows:
		var flicker: float = 0.55 + 0.45 * sin(_time * window.speed + window.phase)
		draw_rect(window.rect, Color(WARM, 0.5 * flicker))
		draw_rect(Rect2(window.rect.position + Vector2(2, 2), window.rect.size - Vector2(4, 4)), Color(WARM, 0.9 * flicker))


func _draw_ground(size: Vector2) -> void:
	draw_rect(Rect2(0, size.y - 60, size.x, 60), GROUND)
	draw_rect(Rect2(0, size.y - 60, size.x, 6), Color(SKY_MID, 0.8))


func _draw_mist(size: Vector2, y_ratio: float) -> void:
	var y := size.y * y_ratio
	for i in 3:
		draw_rect(Rect2(0, y + i * 26, size.x, 26), Color(MIST, 0.05 - i * 0.012))


func _draw_fog(size: Vector2) -> void:
	for i in 3:
		var offset := sin(_time * (0.05 + i * 0.03) + i * 1.7) * 50.0
		var y := size.y * (0.84 + i * 0.04)
		draw_rect(Rect2(offset - 120, y, size.x + 240, 34), Color(MIST, 0.03 + i * 0.012))


func _draw_embers() -> void:
	for ember in _embers:
		var flicker: float = 0.5 + 0.5 * sin(_time * 3.0 + ember.phase)
		draw_rect(Rect2(ember.pos, Vector2(ember.size, ember.size)), Color(WARM, ember.alpha * flicker))


func _draw_vignette(size: Vector2) -> void:
	for i in 18:
		var a := 0.014 * (18 - i)
		draw_rect(Rect2(i * 10, i * 10, size.x - i * 20, size.y - i * 20), Color(0, 0, 0, a), false, 10.0)


# ---------------------------------------------------------------- geração (uma vez)

func _build_stars() -> void:
	for i in 90:
		_stars.append({
			"pos": Vector2(_rng.randf_range(0, 1920), _rng.randf_range(0, 700)),
			"size": _rng.randf_range(2.0, 5.0),
			"alpha": _rng.randf_range(0.15, 0.8),
			"speed": _rng.randf_range(0.4, 1.6),
			"phase": _rng.randf_range(0.0, TAU),
		})


func _build_embers() -> void:
	for i in 36:
		_embers.append({
			"pos": Vector2(_rng.randf_range(0, 1920), _rng.randf_range(0, 1080)),
			"speed": _rng.randf_range(6.0, 22.0),
			"phase": _rng.randf_range(0.0, TAU),
			"size": _rng.randf_range(2.0, 5.0),
			"alpha": _rng.randf_range(0.15, 0.5),
		})


func _build_castles() -> void:
	# longe
	var far_base := 1080.0 * 0.86
	var x := -30.0
	while x < 1950.0:
		var w := _rng.randf_range(90.0, 150.0)
		var h := _rng.randf_range(170.0, 300.0)
		_far_towers.append({"x": x, "w": w, "h": h, "base_y": far_base, "color": FAR_SIL})
		x += _rng.randf_range(230.0, 330.0)

	# perto
	var near_base := 1080.0 * 0.97
	x = -80.0
	while x < 2020.0:
		var w := _rng.randf_range(140.0, 220.0)
		var h := _rng.randf_range(240.0, 420.0)
		_near_towers.append({"x": x, "w": w, "h": h, "base_y": near_base, "color": NEAR_SIL})

		# janelas acesas da torre
		var win_y := near_base - h + 60.0
		while win_y < near_base - 80.0:
			if _rng.randf() < 0.6:
				_windows.append({
					"rect": Rect2(x + _rng.randf_range(16.0, w - 26.0), win_y, 10.0, 18.0),
					"phase": _rng.randf_range(0.0, TAU),
					"speed": _rng.randf_range(1.5, 4.0),
				})
			win_y += _rng.randf_range(44.0, 80.0)
		x += _rng.randf_range(340.0, 520.0)
