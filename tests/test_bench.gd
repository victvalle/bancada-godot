extends SceneTree
## Testes headless do núcleo (sem UI):
##   godot --headless --import            (1ª vez, registra os class_name)
##   godot --headless -s tests/test_bench.gd

var failures := 0


func _initialize() -> void:
	var catalog := {}
	for def in PieceCatalog.all():
		catalog[def.id] = def

	# Formato / rotação
	var azeite_shape: PieceShape = catalog[&"azeite"].shape
	_check(azeite_shape.size() == Vector2i(1, 2), "azeite é 1 coluna × 2 linhas")
	_check(azeite_shape.rotated(1).size() == Vector2i(2, 1), "azeite girado é 2×1")
	_check(azeite_shape.rotated(4).size() == Vector2i(1, 2), "4 quartos de volta = original")
	_check(azeite_shape.rotate_cell(Vector2i(0, 1), 1) == Vector2i(0, 0), "rotate_cell acompanha a célula")

	var board := BenchBoard.new(5, 4)

	# Posicionamento básico
	var sal := PieceInstance.new(catalog[&"sal_grosso"])
	_check(board.place(sal, Vector2i(0, 0), 0).ok, "1×1 em (0,0)")
	_check(board.piece_at(Vector2i(0, 0)) == sal, "célula ocupada pela peça")
	var sal2 := PieceInstance.new(catalog[&"pimenta"])
	_check(board.evaluate(sal2, Vector2i(0, 0), 0).reason == PlacementResult.Reason.OCCUPIED, "sobreposição recusada")
	_check(board.evaluate(sal2, Vector2i(5, 0), 0).reason == PlacementResult.Reason.OUT_OF_BOUNDS, "fora do grid recusado")

	# 1×2 e rotação
	var azeite := PieceInstance.new(catalog[&"azeite"])
	_check(board.place(azeite, Vector2i(4, 2), 0).ok, "1×2 vertical em (4,2)")
	_check(not board.can_place(azeite, Vector2i(4, 3), 0), "1×2 vertical em (4,3) sai do grid")
	_check(board.place(azeite, Vector2i(3, 3), 1).ok, "mover+girar atômico")
	_check(board.piece_at(Vector2i(4, 2)) == null, "células antigas liberadas após mover")
	_check(board.piece_at(Vector2i(4, 3)) == azeite, "células novas ocupadas")
	_check(board.evaluate(azeite, Vector2i(3, 3), 2).reason == PlacementResult.Reason.ROTATION_NOT_ALLOWED, "rotação 180 não permitida (AxisSwap)")

	# Rotação por peça: prato 2×2 fixo
	var ensopado := PieceInstance.new(catalog[&"ensopado"])
	_check(board.evaluate(ensopado, Vector2i(1, 0), 1).reason == PlacementResult.Reason.ROTATION_NOT_ALLOWED, "prato NoRotation não gira")

	# Regra por peça
	var caldeirao := PieceInstance.new(catalog[&"caldeirao"])
	_check(board.evaluate(caldeirao, Vector2i(2, 0), 0).reason == PlacementResult.Reason.CUSTOM, "Caldeirão recusado na frente")
	_check(board.place(caldeirao, Vector2i(1, 2), 0).ok, "Caldeirão aceito no fundo")

	# 2×3 cabe no grid 5×4 (3 colunas × 2 linhas quando girado)
	var feijoada := PieceInstance.new(catalog[&"feijoada"])
	_check(board.place(feijoada, Vector2i(2, 0), 1).ok, "2×3 girado em (2,0)")

	# Remover e armazenamento
	_check(board.remove(sal).ok and not sal.placed, "remover libera a peça")
	_check(board.piece_at(Vector2i(0, 0)) == null, "célula liberada")

	# Bloqueio
	board.lock()
	_check(board.evaluate(sal, Vector2i(0, 0), 0).reason == PlacementResult.Reason.LOCKED, "place bloqueado no combate")
	_check(board.remove(azeite).reason == PlacementResult.Reason.LOCKED, "remove bloqueado no combate")
	board.unlock()
	_check(board.place(sal, Vector2i(0, 0), 0).ok, "volta a funcionar ao destravar")

	# Componentes
	_check(catalog[&"queijo"].get_component(TagsComponent).has_tag(&"laticinio"), "componente de tags")
	_check(catalog[&"ensopado"].get_component(TagsComponent) == null, "prato sem componente de tags")

	_test_resize(catalog)

	print("\n%s" % ("TODOS OS TESTES PASSARAM" if failures == 0 else "%d FALHA(S)" % failures))
	quit(1 if failures > 0 else 0)


func _test_resize(catalog: Dictionary) -> void:
	print("-- redimensionamento")
	_check(BenchBoard.depth_name(0, 4) == "Frente" and BenchBoard.depth_name(3, 4) == "Fundo", "4 linhas: frente e fundo")
	_check(BenchBoard.depth_name(1, 4) == "Meio-frente" and BenchBoard.depth_name(2, 4) == "Meio-fundo", "4 linhas: meios")
	_check(BenchBoard.depth_name(2, 5) == "Meio 2", "5 linhas: meio numerado")
	_check(BenchBoard.depth_name(1, 3) == "Meio", "3 linhas: um meio")

	var board := BenchBoard.new(5, 4)
	var resized_events: Array = []
	board.grid_resized.connect(func(c: int, r: int) -> void: resized_events.append(Vector2i(c, r)))

	var sal := PieceInstance.new(catalog[&"sal_grosso"])
	board.place(sal, Vector2i(0, 0), 0)
	_check(board.add_column().ok and board.columns == 6, "add_column cresce para a direita")
	_check(sal.origin == Vector2i(0, 0), "add_column não move peças")
	_check(board.add_row().ok and board.rows == 5, "add_row cresce pela frente")
	_check(sal.origin == Vector2i(0, 1) and board.piece_at(Vector2i(0, 1)) == sal, "add_row empurra peças para baixo")
	_check(board.piece_at(Vector2i(0, 0)) == null, "linha nova (frente) está vazia")
	_check(resized_events == [Vector2i(6, 4), Vector2i(6, 5)], "grid_resized emitido a cada mudança")

	var caldeirao := PieceInstance.new(catalog[&"caldeirao"])
	_check(board.place(caldeirao, Vector2i(2, 3), 0).ok, "Caldeirão no fundo após crescer")
	_check(board.evaluate(caldeirao, Vector2i(2, 1), 0).reason == PlacementResult.Reason.CUSTOM, "regra do fundo continua valendo")

	var bottom_right := PieceInstance.new(catalog[&"pimenta"])
	board.place(bottom_right, Vector2i(5, 4), 0)
	_check(board.remove_column().reason == PlacementResult.Reason.EDGE_NOT_EMPTY, "não remove coluna com peça")
	board.remove(bottom_right)
	_check(board.remove_column().ok and board.columns == 5, "remove coluna vazia")

	_check(board.remove_row().ok and board.rows == 4, "remove linha da frente vazia")
	_check(sal.origin == Vector2i(0, 0), "remove_row traz peças de volta")
	_check(board.remove_row().reason == PlacementResult.Reason.EDGE_NOT_EMPTY, "não remove linha da frente com peça")

	board.lock()
	_check(board.add_row().reason == PlacementResult.Reason.LOCKED, "resize bloqueado no combate")
	board.unlock()

	var small := BenchBoard.new(1, 1)
	_check(small.remove_column().reason == PlacementResult.Reason.GRID_LIMIT, "mínimo de colunas")
	_check(small.remove_row().reason == PlacementResult.Reason.GRID_LIMIT, "mínimo de linhas")
	var big := BenchBoard.new(10, 8)
	_check(big.add_column().reason == PlacementResult.Reason.GRID_LIMIT, "máximo de colunas")
	_check(big.add_row().reason == PlacementResult.Reason.GRID_LIMIT, "máximo de linhas")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		failures += 1
		printerr("  FAIL ", label)
