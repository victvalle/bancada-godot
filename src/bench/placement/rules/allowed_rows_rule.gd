class_name AllowedRowsRule
extends PlacementRule
## Exemplo de regra POR PEÇA: só pode ocupar certas linhas, contadas a partir do FUNDO
## (0 = Fundo, 1 = a anterior...). Como a grade cresce pela frente, o fundo é a única
## referência estável: a regra continua correta quando linhas são adicionadas/removidas.

@export var rows_from_back: Array[int] = []


func validate(ctx: PlacementContext) -> PlacementResult:
	var board := ctx.board
	for cell in ctx.cells:
		if not rows_from_back.has(board.rows - 1 - cell.y):
			return PlacementResult.fail(PlacementResult.Reason.CUSTOM, "%s só pode ficar em: %s." % [ctx.piece.definition.display_name, _allowed_names(board)])
	return PlacementResult.success()


func _allowed_names(board: BenchBoard) -> String:
	var names := PackedStringArray()
	for y in board.rows: # da frente para o fundo
		if rows_from_back.has(board.rows - 1 - y):
			names.append(board.row_name(y))
	return ", ".join(names)
