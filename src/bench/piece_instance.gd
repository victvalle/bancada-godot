class_name PieceInstance
extends RefCounted
## Instância de uma peça do jogador. `placed` = está na bancada (senão, armazenamento/mão).

static var _next_uid: int = 1

var uid: int
var definition: PieceDefinition
var origin: Vector2i = Vector2i.ZERO
var rotation: int = 0 # quartos de volta horários, 0..3
var placed: bool = false


func _init(p_definition: PieceDefinition) -> void:
	definition = p_definition
	uid = PieceInstance._next_uid
	PieceInstance._next_uid += 1


## Células locais (já giradas) da rotação indicada (padrão: a atual).
func local_cells(rotation_value: int = -1) -> Array[Vector2i]:
	var r := rotation if rotation_value < 0 else rotation_value
	return definition.shape.rotated(r).cells


## Células absolutas se a peça estivesse em `at_origin` com `rotation_value`.
func cells_at(at_origin: Vector2i, rotation_value: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for c in definition.shape.rotated(rotation_value).cells:
		result.append(c + at_origin)
	return result


func occupied_cells() -> Array[Vector2i]:
	return cells_at(origin, rotation)
