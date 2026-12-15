class_name PieceCatalog
extends RefCounted
## Catálogo em código (troque por .tres/JSON quando quiser). Convenção do formato: colunas × linhas.
## Limão, Manteiga e Açúcar ainda não têm formato definido: acrescente quando decidir.

static func all() -> Array[PieceDefinition]:
	var list: Array[PieceDefinition] = []

	# Ingredientes definidos
	list.append(_make(&"sal_grosso", "Sal Grosso", &"ingredient", 1, 1, Color("#7f8fa6"), NoRotation.new(), [&"tempero"]))
	list.append(_make(&"pimenta", "Pimenta", &"ingredient", 1, 1, Color("#c0392b"), NoRotation.new(), [&"tempero"]))
	list.append(_make(&"azeite", "Azeite", &"ingredient", 1, 2, Color("#7d8a1f"), AxisSwapRotation.new(), [&"liquido"]))
	list.append(_make(&"queijo", "Queijo", &"ingredient", 1, 2, Color("#d68910"), AxisSwapRotation.new(), [&"laticinio"]))
	list.append(_make(&"shoyu", "Shoyu", &"ingredient", 1, 2, Color("#4a2c2a"), AxisSwapRotation.new(), [&"liquido"]))

	# Pratos de exemplo (cobrem 1×3, 2×2 e 2×3; rotação própria de cada prato)
	list.append(_make(&"espeto", "Espeto", &"dish", 1, 3, Color("#8e5a2b"), AxisSwapRotation.new()))
	list.append(_make(&"ensopado", "Ensopado", &"dish", 2, 2, Color("#2874a6"), NoRotation.new()))
	list.append(_make(&"feijoada", "Feijoada", &"dish", 2, 3, Color("#5b2c6f"), AxisSwapRotation.new()))

	# Regra por peça: Caldeirão só pode ficar nas duas linhas do fundo.
	# (Conta a partir do fundo: 0 = Fundo, 1 = a anterior. Continua certo quando a grade cresce pela frente.)
	var caldeirao := _make(&"caldeirao", "Caldeirão", &"dish", 2, 2, Color("#1e8449"), NoRotation.new())
	var back_only := AllowedRowsRule.new()
	back_only.rows_from_back = [0, 1]
	caldeirao.placement_rules.append(back_only)
	list.append(caldeirao)

	return list


static func _make(
	id: StringName,
	display_name: String,
	kind: StringName,
	columns: int,
	rows: int,
	color: Color,
	rotation_policy: RotationPolicy,
	tags: Array[StringName] = [],
) -> PieceDefinition:
	var def := PieceDefinition.new()
	def.id = id
	def.display_name = display_name
	def.kind = kind
	def.color = color
	def.shape = PieceShape.rect(columns, rows)
	def.rotation_policy = rotation_policy
	if not tags.is_empty():
		var tags_component := TagsComponent.new()
		tags_component.tags = tags
		def.components.append(tags_component)
	return def
