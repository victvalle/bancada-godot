class_name PieceView
extends Node2D
## Desenho de uma PieceInstance. Só visual: não decide nada sobre regras.

var piece: PieceInstance
var cell_size: int = 96


func setup(p_piece: PieceInstance, p_cell_size: int) -> void:
	piece = p_piece
	cell_size = p_cell_size
	refresh()


func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	if piece == null:
		return
	var s := float(cell_size)
	var cells := piece.local_cells()
	var occupied := {}
	for c in cells:
		occupied[c] = true

	var fill := piece.definition.color
	var edge := fill.darkened(0.55)

	for c in cells:
		var rect := Rect2(Vector2(c) * s, Vector2(s, s))
		draw_rect(rect.grow(-1.0), fill)
		draw_rect(rect.grow(-1.0), Color(1, 1, 1, 0.18), false, 1.0)

	# Contorno externo do formato (só onde não há célula vizinha).
	for c in cells:
		var p := Vector2(c) * s
		if not occupied.has(c + Vector2i.UP):
			draw_line(p, p + Vector2(s, 0), edge, 4.0)
		if not occupied.has(c + Vector2i.DOWN):
			draw_line(p + Vector2(0, s), p + Vector2(s, s), edge, 4.0)
		if not occupied.has(c + Vector2i.LEFT):
			draw_line(p, p + Vector2(0, s), edge, 4.0)
		if not occupied.has(c + Vector2i.RIGHT):
			draw_line(p + Vector2(s, 0), p + Vector2(s, s), edge, 4.0)

	# Rótulo na célula mais ao topo/esquerda.
	var top_left := cells[0]
	for c in cells:
		if c.y < top_left.y or (c.y == top_left.y and c.x < top_left.x):
			top_left = c
	var font := ThemeDB.fallback_font
	var text_color := Color(0.08, 0.08, 0.1) if fill.get_luminance() > 0.55 else Color.WHITE
	var origin := Vector2(top_left) * s
	var shape_size := piece.definition.shape.rotated(piece.rotation).size()
	var max_width := shape_size.x * s - 12.0
	# Texto acompanha o tamanho da célula (a grade pode encolher para caber na tela).
	var name_size := maxi(9, roundi(s * 0.17))
	var shape_text_size := maxi(8, roundi(s * 0.125))
	draw_string(font, origin + Vector2(8, name_size + 6), piece.definition.display_name, HORIZONTAL_ALIGNMENT_LEFT, max_width, name_size, text_color)
	draw_string(font, origin + Vector2(8, name_size + shape_text_size + 10), "%d×%d" % [shape_size.x, shape_size.y], HORIZONTAL_ALIGNMENT_LEFT, max_width, shape_text_size, text_color.darkened(0.1))
