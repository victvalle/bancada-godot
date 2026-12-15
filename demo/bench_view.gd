class_name BenchView
extends Control
## Camada visual + input da bancada. Lê/escreve no BenchBoard apenas pela API pública;
## qualquer regra nova (PlacementRule/RotationPolicy) funciona aqui sem mudanças.
##
## Reage a board.grid_resized: recalcula o tamanho da célula (a grade sempre cabe na tela),
## reposiciona as peças e redesenha rótulos de profundidade (Frente / Meio... / Fundo).
##
## Fluxo (clique-clique):
##   - pegar peça: botão do catálogo / armazenamento, ou clique numa peça da bancada
##   - clique no grid: posiciona (se inválido, avisa e continua segurando)
##   - clique fora do grid: manda para o armazenamento
##   - R ou botão direito: gira · Esc: cancela · Del: descarta

signal status_changed(text: String)
signal storage_changed

const MAX_CELL := 96
const MIN_CELL := 36
const GRID_ORIGIN := Vector2(150, 56)
const PAD := Vector2(24, 24)
const GROW_COLOR := Color(1.0, 0.78, 0.3, 0.9)

enum Source { NEW, BENCH, STORAGE }

var board: BenchBoard
var storage: Array[PieceInstance] = []

var _cell: int = MAX_CELL
var _views: Dictionary = {} # PieceInstance -> PieceView
var _drag_piece: PieceInstance
var _drag_source: Source = Source.NEW
var _drag_prev_origin: Vector2i = Vector2i.ZERO
var _drag_prev_rotation: int = 0
var _grab_cell: Vector2i = Vector2i.ZERO
var _hover_result: PlacementResult
var _last_status: String = ""


func setup(p_board: BenchBoard) -> void:
	board = p_board
	board.piece_placed.connect(_on_piece_on_board)
	board.piece_moved.connect(_on_piece_on_board)
	board.piece_removed.connect(_on_piece_removed)
	board.locked_changed.connect(func(_is_locked: bool) -> void: queue_redraw())
	board.grid_resized.connect(func(_columns: int, _rows: int) -> void: _relayout())
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(420, 320)
	set_process(false)
	_relayout()


func is_dragging() -> bool:
	return _drag_piece != null


# --- API pública (usada pelos botões do demo) --------------------------------

func begin_spawn(definition: PieceDefinition) -> void:
	cancel_drag()
	var piece := PieceInstance.new(definition)
	var shape_size := definition.shape.size()
	_start_drag(piece, Source.NEW, Vector2i(shape_size.x >> 1, shape_size.y >> 1))


func pick_from_storage(piece: PieceInstance) -> void:
	if not storage.has(piece):
		return
	cancel_drag()
	storage.erase(piece)
	storage_changed.emit()
	var shape_size := piece.definition.shape.rotated(piece.rotation).size()
	_start_drag(piece, Source.STORAGE, Vector2i(shape_size.x >> 1, shape_size.y >> 1))


func cancel_drag() -> void:
	if _drag_piece == null:
		return
	var piece := _drag_piece
	match _drag_source:
		Source.NEW:
			_discard_dragged()
		Source.STORAGE:
			_store_dragged()
		Source.BENCH:
			var result := board.place(piece, _drag_prev_origin, _drag_prev_rotation)
			if result.ok:
				_end_drag()
				_set_status("Movimento cancelado.")
			else:
				_store_dragged()


# --- Layout (reage a resize da janela e da grade) -----------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_relayout()


## Escolhe o maior tamanho de célula que faz a grade caber, e reposiciona tudo.
func _relayout() -> void:
	if board == null:
		return
	var available := size - GRID_ORIGIN - PAD
	var fit := mini(floori(available.x / board.columns), floori(available.y / board.rows))
	_cell = clampi(fit, MIN_CELL, MAX_CELL)
	for key in _views:
		var piece: PieceInstance = key
		var view: PieceView = _views[key]
		view.cell_size = _cell
		if piece.placed and piece != _drag_piece:
			view.position = _cell_to_position(piece.origin)
		view.refresh()
	if _drag_piece != null:
		_update_drag_visual()
	queue_redraw()


func _cell_to_position(cell: Vector2i) -> Vector2:
	return GRID_ORIGIN + Vector2(cell) * _cell


# --- Input -------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed:
		match mouse.button_index:
			MOUSE_BUTTON_LEFT:
				if is_dragging():
					_try_drop()
				else:
					_try_pick()
			MOUSE_BUTTON_RIGHT:
				if is_dragging():
					_rotate(1)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not is_dragging() or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_R:
			_rotate(1)
		KEY_ESCAPE:
			cancel_drag()
		KEY_DELETE, KEY_BACKSPACE:
			_set_status("%s descartado." % _drag_piece.definition.display_name)
			_discard_dragged()


func _try_pick() -> void:
	var cell := _mouse_cell()
	var piece := board.piece_at(cell)
	if piece == null:
		return
	if board.locked:
		_set_status("Posições bloqueadas: o combate começou.")
		return
	var prev_origin := piece.origin
	var prev_rotation := piece.rotation
	var result := board.remove(piece)
	if not result.ok:
		_set_status(result.message)
		return
	_drag_prev_origin = prev_origin
	_drag_prev_rotation = prev_rotation
	_start_drag(piece, Source.BENCH, cell - prev_origin)


func _try_drop() -> void:
	var cell := _mouse_cell()
	var piece := _drag_piece
	if not board.is_inside(cell):
		_set_status("%s enviado ao armazenamento." % piece.definition.display_name)
		_store_dragged()
		return
	var result := board.place(piece, cell - _grab_cell, piece.rotation)
	if result.ok:
		_end_drag()
		_set_status("%s posicionado." % piece.definition.display_name)
	else:
		_set_status(result.message)


func _rotate(step: int) -> void:
	var piece := _drag_piece
	var def := piece.definition
	var next := def.policy().next_rotation(def.shape, piece.rotation, step)
	if next == piece.rotation:
		_set_status("%s não pode ser rotacionada." % def.display_name)
		return
	# Mantém a mesma célula sob o mouse depois de girar.
	var current_shape := def.shape.rotated(piece.rotation)
	_grab_cell = current_shape.rotate_cell(_grab_cell, posmod(next - piece.rotation, 4))
	piece.rotation = next
	_views[piece].refresh()
	_update_drag_visual()


# --- Estado de arraste --------------------------------------------------------

func _start_drag(piece: PieceInstance, source: Source, grab_cell: Vector2i) -> void:
	_drag_piece = piece
	_drag_source = source
	_grab_cell = grab_cell
	var view := _view_for(piece)
	view.visible = true
	view.z_index = 10
	view.modulate.a = 0.8
	view.refresh()
	set_process(true)
	_update_drag_visual()
	_set_status("Segurando %s. Clique no grid para posicionar · R gira · Esc cancela · Del descarta." % piece.definition.display_name)


func _end_drag() -> void:
	if _drag_piece != null and _views.has(_drag_piece):
		var view: PieceView = _views[_drag_piece]
		view.z_index = 0
		view.modulate.a = 1.0
	_drag_piece = null
	_hover_result = null
	set_process(false)
	queue_redraw()


func _store_dragged() -> void:
	var piece := _drag_piece
	if not storage.has(piece):
		storage.append(piece)
	_views[piece].visible = false
	_end_drag()
	storage_changed.emit()


func _discard_dragged() -> void:
	var piece := _drag_piece
	var view: PieceView = _views.get(piece)
	_end_drag()
	_views.erase(piece)
	if view != null:
		view.queue_free()


func _process(_delta: float) -> void:
	if _drag_piece == null:
		return
	_update_drag_visual()


func _update_drag_visual() -> void:
	var view: PieceView = _views[_drag_piece]
	view.position = get_local_mouse_position() - (Vector2(_grab_cell) + Vector2(0.5, 0.5)) * _cell
	var cell := _mouse_cell()
	if board.is_inside(cell):
		_hover_result = board.evaluate(_drag_piece, cell - _grab_cell, _drag_piece.rotation)
		if _hover_result.ok:
			_set_status("Encaixa aqui: clique para posicionar · R gira.")
		else:
			_set_status(_hover_result.message)
	else:
		_hover_result = null
	queue_redraw()


# --- Views --------------------------------------------------------------------

func _view_for(piece: PieceInstance) -> PieceView:
	if _views.has(piece):
		return _views[piece]
	var view := PieceView.new()
	add_child(view)
	view.setup(piece, _cell)
	_views[piece] = view
	return view


func _on_piece_on_board(piece: PieceInstance) -> void:
	var view := _view_for(piece)
	view.visible = true
	view.position = _cell_to_position(piece.origin)
	view.refresh()


func _on_piece_removed(piece: PieceInstance) -> void:
	if piece != _drag_piece and _views.has(piece):
		_views[piece].visible = false
	queue_redraw()


func _mouse_cell() -> Vector2i:
	var p := get_local_mouse_position() - GRID_ORIGIN
	return Vector2i(floori(p.x / _cell), floori(p.y / _cell))


func _set_status(text: String) -> void:
	if text == _last_status:
		return
	_last_status = text
	status_changed.emit(text)


# --- Desenho do grid ----------------------------------------------------------

func _draw() -> void:
	if board == null:
		return
	var font := get_theme_default_font()
	var font_size := get_theme_default_font_size()
	var grid_size := Vector2(board.columns, board.rows) * _cell

	for y in board.rows:
		# Quanto mais ao fundo, mais escura a linha (dá noção de profundidade).
		var shade := maxf(0.20 - 0.025 * y, 0.08)
		for x in board.columns:
			var rect := Rect2(_cell_to_position(Vector2i(x, y)), Vector2(_cell, _cell))
			var checker := 0.02 if (x + y) % 2 == 0 else 0.0
			draw_rect(rect, Color(shade + checker, shade + checker, shade + checker + 0.04))
			draw_rect(rect, Color(1, 1, 1, 0.12), false, 1.0)
		# Rótulos vêm do board: mudam sozinhos quando linhas são adicionadas/removidas.
		var row_y := GRID_ORIGIN.y + y * _cell
		draw_string(font, Vector2(12, row_y + _cell * 0.5 - 2), board.row_name(y), HORIZONTAL_ALIGNMENT_LEFT, GRID_ORIGIN.x - 20, font_size, Color(0.85, 0.85, 0.9))
		draw_string(font, Vector2(12, row_y + _cell * 0.5 + 16), "linha %d" % (y + 1), HORIZONTAL_ALIGNMENT_LEFT, GRID_ORIGIN.x - 20, font_size - 3, Color(0.6, 0.6, 0.68))

	for x in board.columns:
		draw_string(font, GRID_ORIGIN + Vector2(x * _cell + _cell * 0.5 - 4, -10), str(x + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 2, Color(0.6, 0.6, 0.68))

	draw_rect(Rect2(GRID_ORIGIN, grid_size), Color(0.75, 0.75, 0.85, 0.7), false, 2.0)
	# Bordas por onde a grade cresce: topo (frente) e direita.
	draw_line(GRID_ORIGIN - Vector2(1, 0), GRID_ORIGIN + Vector2(grid_size.x + 1, 0), GROW_COLOR, 3.0)
	draw_line(GRID_ORIGIN + Vector2(grid_size.x, 0), GRID_ORIGIN + grid_size, GROW_COLOR, 3.0)

	if board.locked:
		draw_rect(Rect2(GRID_ORIGIN, grid_size), Color(0.85, 0.2, 0.2, 0.14))
		draw_string(font, GRID_ORIGIN + Vector2(0, -28), "COMBATE: posições bloqueadas", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.45, 0.45))

	# Prévia (ghost) do encaixe: verde = válido, vermelho = inválido.
	if _drag_piece != null and _hover_result != null:
		var at := _mouse_cell() - _grab_cell
		var tint := Color(0.2, 0.85, 0.35, 0.38) if _hover_result.ok else Color(0.95, 0.2, 0.2, 0.38)
		for c in _drag_piece.cells_at(at, _drag_piece.rotation):
			if board.is_inside(c):
				draw_rect(Rect2(_cell_to_position(c), Vector2(_cell, _cell)).grow(-2.0), tint)
