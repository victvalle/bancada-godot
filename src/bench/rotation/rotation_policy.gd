class_name RotationPolicy
extends Resource
## STRATEGY: define quais rotações uma peça aceita (0..3 = quartos de volta horários).
## Cada peça aponta para uma política; novas regras de rotação = nova subclasse.

## Rotações permitidas para o formato. Padrão: nenhuma (só 0).
func allowed_rotations(_shape: PieceShape) -> Array[int]:
	var result: Array[int] = [0]
	return result


func is_allowed(shape: PieceShape, rotation_value: int) -> bool:
	return allowed_rotations(shape).has(rotation_value)


## Próxima rotação ciclando pelas permitidas. Se não puder girar, devolve `current`.
func next_rotation(shape: PieceShape, current: int, step: int = 1) -> int:
	var allowed := allowed_rotations(shape)
	if allowed.size() <= 1:
		return current
	var index := allowed.find(current)
	if index == -1:
		return allowed[0]
	return allowed[posmod(index + step, allowed.size())]
