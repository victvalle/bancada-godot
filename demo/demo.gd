extends Control
## Cena de demonstração: monta a UI em código para o projeto continuar fácil de copiar.
## Para usar a bancada no jogo real, basta: BenchBoard.new(5, 4) + (opcional) BenchView.

var board := BenchBoard.new(5, 4)
var bench_view: BenchView
var storage_box: VBoxContainer
var status_label: Label
var lock_button: Button
var size_label: Label
var add_column_button: Button
var remove_column_button: Button
var add_row_button: Button
var remove_row_button: Button


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	add_child(margin)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	bench_view = BenchView.new()
	bench_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench_view.size_flags_vertical = Control.SIZE_EXPAND_FILL

	root.add_child(_build_side_panel())
	root.add_child(bench_view)

	bench_view.setup(board)
	bench_view.status_changed.connect(func(text: String) -> void: status_label.text = text)
	bench_view.storage_changed.connect(_rebuild_storage)

	# A interface escuta o board: qualquer mudança (peça ou grade) atualiza os botões.
	board.piece_placed.connect(_refresh_grid_controls.unbind(1))
	board.piece_moved.connect(_refresh_grid_controls.unbind(1))
	board.piece_removed.connect(_refresh_grid_controls.unbind(1))
	board.locked_changed.connect(_refresh_grid_controls.unbind(1))
	board.grid_resized.connect(_refresh_grid_controls.unbind(2))
	_refresh_grid_controls()


func _build_side_panel() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(290, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	box.add_child(_title("Catálogo (clique para pegar)"))
	for def in PieceCatalog.all():
		var shape_size := def.shape.size()
		var button := Button.new()
		button.text = "%s   %d×%d" % [def.display_name, shape_size.x, shape_size.y]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(bench_view.begin_spawn.bind(def))
		box.add_child(button)

	box.add_child(HSeparator.new())
	box.add_child(_title("Tamanho da bancada"))
	size_label = Label.new()
	box.add_child(size_label)
	var column_buttons := _add_stepper(box, "Colunas (cresce pela direita)", _resize.bind(board.remove_column), _resize.bind(board.add_column))
	remove_column_button = column_buttons[0]
	add_column_button = column_buttons[1]
	var row_buttons := _add_stepper(box, "Linhas (cresce pela frente, no topo)", _resize.bind(board.remove_row), _resize.bind(board.add_row))
	remove_row_button = row_buttons[0]
	add_row_button = row_buttons[1]

	box.add_child(HSeparator.new())
	lock_button = Button.new()
	lock_button.toggle_mode = true
	lock_button.text = "Iniciar combate (travar posições)"
	lock_button.focus_mode = Control.FOCUS_NONE
	lock_button.toggled.connect(_on_lock_toggled)
	box.add_child(lock_button)

	box.add_child(HSeparator.new())
	box.add_child(_title("Armazenamento (fora do combate)"))
	storage_box = VBoxContainer.new()
	box.add_child(storage_box)
	_rebuild_storage()

	box.add_child(HSeparator.new())
	var help := Label.new()
	help.text = "Clique no grid: posiciona\nClique fora do grid: armazena\nR / botão direito: girar\nEsc: cancelar · Del: descartar\nClique numa peça da bancada: pegar\nRemover linha/coluna: só com a borda vazia"
	help.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	box.add_child(help)

	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(270, 0)
	status_label.text = "Escolha uma peça no catálogo."
	box.add_child(status_label)
	return scroll


func _title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	return label


func _add_stepper(parent: Control, caption: String, on_remove: Callable, on_add: Callable) -> Array[Button]:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	parent.add_child(label)
	var row := HBoxContainer.new()
	var remove_button := Button.new()
	remove_button.text = "−  Remover"
	var add_button := Button.new()
	add_button.text = "+  Adicionar"
	for button in [remove_button, add_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		row.add_child(button)
	remove_button.pressed.connect(on_remove)
	add_button.pressed.connect(on_add)
	parent.add_child(row)
	var result: Array[Button] = [remove_button, add_button]
	return result


## Executa add/remove no board. A mão é devolvida antes, para a peça segurada não ficar
## com uma origem desatualizada quando a grade desloca as linhas.
func _resize(action: Callable) -> void:
	bench_view.cancel_drag()
	var result: PlacementResult = action.call()
	if result.ok:
		status_label.text = "Bancada: %d colunas × %d linhas." % [board.columns, board.rows]
	else:
		status_label.text = result.message


func _refresh_grid_controls() -> void:
	size_label.text = "%d colunas × %d linhas" % [board.columns, board.rows]
	_apply(add_column_button, board.can_add_column())
	_apply(remove_column_button, board.can_remove_column())
	_apply(add_row_button, board.can_add_row())
	_apply(remove_row_button, board.can_remove_row())


func _apply(button: Button, result: PlacementResult) -> void:
	button.disabled = not result.ok
	button.tooltip_text = "" if result.ok else result.message


func _on_lock_toggled(pressed: bool) -> void:
	if pressed:
		bench_view.cancel_drag() # devolve a peça da mão antes de travar
		board.lock()
		lock_button.text = "Fim do combate (destravar)"
	else:
		board.unlock()
		lock_button.text = "Iniciar combate (travar posições)"


func _rebuild_storage() -> void:
	for child in storage_box.get_children():
		storage_box.remove_child(child)
		child.queue_free()
	if bench_view == null or bench_view.storage.is_empty():
		var empty := Label.new()
		empty.text = "(vazio)"
		empty.add_theme_color_override("font_color", Color(0.55, 0.55, 0.62))
		storage_box.add_child(empty)
		return
	for piece in bench_view.storage:
		var button := Button.new()
		button.text = piece.definition.display_name
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(bench_view.pick_from_storage.bind(piece))
		storage_box.add_child(button)
