class_name PlacementContext
extends RefCounted
## Tudo que uma PlacementRule precisa saber para julgar uma tentativa de posicionamento.

var board: BenchBoard
var piece: PieceInstance
var origin: Vector2i
var rotation: int
var cells: Array[Vector2i] = []


func _init(p_board: BenchBoard, p_piece: PieceInstance, p_origin: Vector2i, p_rotation: int) -> void:
	board = p_board
	piece = p_piece
	origin = p_origin
	rotation = p_rotation
	cells = p_piece.cells_at(p_origin, p_rotation)
