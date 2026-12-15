class_name PieceShape
extends Resource
## Formato de uma peça: conjunto de células relativas à origem (0,0 = canto superior esquerdo).
## Convenção: rect(colunas, linhas). Ex.: rect(1, 2) ocupa 1 coluna e 2 linhas (vertical).
## O formato é o espaço físico, não a força da peça.

@export var cells: Array[Vector2i] = []


static func rect(columns: int, rows: int) -> PieceShape:
	var shape := PieceShape.new()
	for y in rows:
		for x in columns:
			shape.cells.append(Vector2i(x, y))
	return shape


## Tamanho da caixa envolvente (colunas, linhas).
func size() -> Vector2i:
	var result := Vector2i.ZERO
	for c in cells:
		result = Vector2i(maxi(result.x, c.x + 1), maxi(result.y, c.y + 1))
	return result


## Novo formato girado N quartos de volta no sentido horário (normalizado para 0,0).
func rotated(quarter_turns: int) -> PieceShape:
	var shape: PieceShape = self
	for i in posmod(quarter_turns, 4):
		shape = shape._rotated_once()
	return shape


## Acompanha uma célula (em coordenadas deste formato) através de N quartos de volta.
## Usado para manter a célula "agarrada" sob o mouse ao girar durante o arraste.
func rotate_cell(cell: Vector2i, quarter_turns: int) -> Vector2i:
	var shape: PieceShape = self
	var result := cell
	for i in posmod(quarter_turns, 4):
		result = Vector2i(shape.size().y - 1 - result.y, result.x)
		shape = shape._rotated_once()
	return result


func has_cell(cell: Vector2i) -> bool:
	return cells.has(cell)


func _rotated_once() -> PieceShape:
	var height := size().y
	var shape := PieceShape.new()
	for c in cells:
		shape.cells.append(Vector2i(height - 1 - c.y, c.x))
	return shape
