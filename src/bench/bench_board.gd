class_name BenchBoard
extends RefCounted
## Modelo puro da bancada (sem Node, sem UI): grid de colunas × linhas, 1 peça por célula.
## Linha 0 = frente ... última linha = fundo (profundidade real).
## Toda validação passa pela lista de PlacementRule (strategy); o board só guarda estado.

signal piece_placed(piece: PieceInstance)
signal piece_moved(piece: PieceInstance)
signal piece_removed(piece: PieceInstance)
signal locked_changed(is_locked: bool)
## Emitido depois que colunas/linhas mudam (e que as peças já foram reposicionadas).
signal grid_resized(columns: int, rows: int)

var columns: int
var rows: int
var min_columns: int = 1
var min_rows: int = 1
var max_columns: int = 10
var max_rows: int = 8
var rules: Array[PlacementRule] = []
var pieces: Array[PieceInstance] = []
## Posição travada (combate em andamento).
var locked: bool = false:
	set = set_locked

var _occupancy: Dictionary = {} # Vector2i -> PieceInstance


func _init(p_columns: int = 5, p_rows: int = 4, p_rules: Array[PlacementRule] = []) -> void:
	columns = p_columns
	rows = p_rows
	rules = p_rules if not p_rules.is_empty() else BenchBoard.default_rules()


static func default_rules() -> Array[PlacementRule]:
	var result: Array[PlacementRule] = []
	result.append(LockedRule.new())
	result.append(RotationAllowedRule.new())
	result.append(BoundsRule.new())
	result.append(OverlapRule.new())
	return result


func set_locked(value: bool) -> void:
	if locked == value:
		return
	locked = value
	locked_changed.emit(locked)


func lock() -> void:
	locked = true


func unlock() -> void:
	locked = false


# --- Consultas ---------------------------------------------------------------

func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < columns and cell.y < rows


func piece_at(cell: Vector2i) -> PieceInstance:
	return _occupancy.get(cell, null)


func is_cell_free(cell: Vector2i) -> bool:
	return is_inside(cell) and not _occupancy.has(cell)


## Simula (sem alterar nada) pôr `piece` em `origin` com `rotation_value`.
func evaluate(piece: PieceInstance, origin: Vector2i, rotation_value: int) -> PlacementResult:
	var ctx := PlacementContext.new(self, piece, origin, rotation_value)
	for rule in rules:
		var result := rule.validate(ctx)
		if not result.ok:
			return result
	for rule in piece.definition.placement_rules:
		var result := rule.validate(ctx)
		if not result.ok:
			return result
	return PlacementResult.success()


func can_place(piece: PieceInstance, origin: Vector2i, rotation_value: int) -> bool:
	return evaluate(piece, origin, rotation_value).ok


# --- Comandos (atômicos: ou aplicam tudo, ou nada) ----------------------------

## Posiciona uma peça nova ou move uma já posicionada.
func place(piece: PieceInstance, origin: Vector2i, rotation_value: int) -> PlacementResult:
	var result := evaluate(piece, origin, rotation_value)
	if not result.ok:
		return result
	var was_placed := piece.placed
	if was_placed:
		_unoccupy(piece)
	piece.origin = origin
	piece.rotation = rotation_value
	piece.placed = true
	_occupy(piece)
	if was_placed:
		piece_moved.emit(piece)
	else:
		pieces.append(piece)
		piece_placed.emit(piece)
	return result


## Tira da bancada (vai para armazenamento). Bloqueado durante o combate.
func remove(piece: PieceInstance) -> PlacementResult:
	if locked:
		return PlacementResult.fail(PlacementResult.Reason.LOCKED, "Posições bloqueadas: o combate começou.")
	if not piece.placed:
		return PlacementResult.success()
	_unoccupy(piece)
	piece.placed = false
	pieces.erase(piece)
	piece_removed.emit(piece)
	return PlacementResult.success()


# --- Interno -----------------------------------------------------------------

func _occupy(piece: PieceInstance) -> void:
	for cell in piece.occupied_cells():
		_occupancy[cell] = piece


func _unoccupy(piece: PieceInstance) -> void:
	for cell in piece.occupied_cells():
		if _occupancy.get(cell) == piece:
			_occupancy.erase(cell)


# --- Redimensionamento -------------------------------------------------------
# A grade cresce pelo TOPO (nova linha na frente) e pela DIREITA (nova coluna):
#
#   ______
#         |
#
# Adicionar linha empurra as peças 1 linha para baixo (o fundo não se mexe).
# Remover só funciona se a borda (linha da frente / coluna da direita) estiver vazia,
# então nenhuma peça é perdida nem fica inválida. Bloqueado durante o combate.

## Nome da linha conforme a profundidade, para qualquer quantidade de linhas.
static func depth_name(y: int, count: int) -> String:
	if y == 0:
		return "Frente"
	if y == count - 1:
		return "Fundo"
	var middle := count - 2
	if middle == 1:
		return "Meio"
	if middle == 2:
		return "Meio-frente" if y == 1 else "Meio-fundo"
	return "Meio %d" % y


func row_name(y: int) -> String:
	return BenchBoard.depth_name(y, rows)


func can_add_column() -> PlacementResult:
	if locked:
		return _locked_failure()
	if columns >= max_columns:
		return PlacementResult.fail(PlacementResult.Reason.GRID_LIMIT, "Largura máxima: %d colunas." % max_columns)
	return PlacementResult.success()


func can_remove_column() -> PlacementResult:
	if locked:
		return _locked_failure()
	if columns <= min_columns:
		return PlacementResult.fail(PlacementResult.Reason.GRID_LIMIT, "Largura mínima: %d coluna(s)." % min_columns)
	if not _is_column_empty(columns - 1):
		return PlacementResult.fail(PlacementResult.Reason.EDGE_NOT_EMPTY, "A coluna da direita tem peças: esvazie-a antes.")
	return PlacementResult.success()


func can_add_row() -> PlacementResult:
	if locked:
		return _locked_failure()
	if rows >= max_rows:
		return PlacementResult.fail(PlacementResult.Reason.GRID_LIMIT, "Profundidade máxima: %d linhas." % max_rows)
	return PlacementResult.success()


func can_remove_row() -> PlacementResult:
	if locked:
		return _locked_failure()
	if rows <= min_rows:
		return PlacementResult.fail(PlacementResult.Reason.GRID_LIMIT, "Profundidade mínima: %d linha(s)." % min_rows)
	if not _is_row_empty(0):
		return PlacementResult.fail(PlacementResult.Reason.EDGE_NOT_EMPTY, "A linha da frente (topo) tem peças: esvazie-a antes.")
	return PlacementResult.success()


func add_column() -> PlacementResult:
	var result := can_add_column()
	if result.ok:
		columns += 1
		grid_resized.emit(columns, rows)
	return result


func remove_column() -> PlacementResult:
	var result := can_remove_column()
	if result.ok:
		columns -= 1
		grid_resized.emit(columns, rows)
	return result


## Nova linha entra na frente (índice 0); todas as peças descem 1 linha.
func add_row() -> PlacementResult:
	var result := can_add_row()
	if result.ok:
		rows += 1
		_shift_pieces(1)
		grid_resized.emit(columns, rows)
	return result


## Remove a linha da frente (precisa estar vazia); todas as peças sobem 1 linha.
func remove_row() -> PlacementResult:
	var result := can_remove_row()
	if result.ok:
		rows -= 1
		_shift_pieces(-1)
		grid_resized.emit(columns, rows)
	return result


func _is_column_empty(x: int) -> bool:
	for y in rows:
		if _occupancy.has(Vector2i(x, y)):
			return false
	return true


func _is_row_empty(y: int) -> bool:
	for x in columns:
		if _occupancy.has(Vector2i(x, y)):
			return false
	return true


func _shift_pieces(delta_rows: int) -> void:
	_occupancy.clear()
	for piece in pieces:
		piece.origin += Vector2i(0, delta_rows)
		_occupy(piece)
	for piece in pieces:
		piece_moved.emit(piece)


func _locked_failure() -> PlacementResult:
	return PlacementResult.fail(PlacementResult.Reason.LOCKED, "Posições bloqueadas: o combate começou.")
