class_name UnitCard
extends PanelContainer
## Карточка боевой единицы: имя, ОЗ, статусы; используется и для союзников, и для врагов.

signal clicked(card: UnitCard)

var unit: BattleUnit = null
var is_active: bool = false
var is_targetable: bool = false
var is_hovered: bool = false

var _built: bool = false
var _name_label: Label
var _meta_label: Label
var _hp_bar: ProgressBar
var _hp_label: Label
var _status_label: Label


func _ready() -> void:
	_build_ui()
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	if not gui_input.is_connected(_on_gui_input):
		gui_input.connect(_on_gui_input)
	refresh()


func _build_ui() -> void:
	if _built:
		return
	_built = true
	custom_minimum_size = Vector2(316, 100)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)
	_name_label = Label.new()
	_name_label.theme_type_variation = &"CardNameLabel"
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.clip_text = true
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_name_label)
	_meta_label = Label.new()
	_meta_label.theme_type_variation = &"CardMetaLabel"
	_meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_meta_label)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(hp_row)
	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(0, 14)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(_hp_bar)
	_hp_label = Label.new()
	_hp_label.theme_type_variation = &"HpLabel"
	_hp_label.custom_minimum_size = Vector2(94, 0)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(_hp_label)

	_status_label = Label.new()
	_status_label.theme_type_variation = &"StatusLabel"
	_status_label.clip_text = true
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_status_label)
	refresh()


func setup(p_unit: BattleUnit) -> void:
	unit = p_unit
	if not _built:
		_build_ui()
	refresh()


func refresh() -> void:
	if unit == null or not _built:
		return
	_name_label.text = unit.name
	_meta_label.text = "ОИ %d" % unit.effective_initiative()
	_hp_bar.max_value = max(1, unit.max_hp)
	_hp_bar.value = unit.hp
	_hp_label.text = "ОЗ %d/%d" % [unit.hp, unit.max_hp]
	if not unit.is_alive():
		_status_label.text = "Повержен"
		_status_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.62))
		modulate = Color(0.55, 0.55, 0.62, 0.6)
		is_targetable = false
		is_hovered = false
	else:
		modulate = Color(1, 1, 1, 1)
		var parts: Array[String] = []
		var has_bleed := false
		for status in unit.statuses:
			var status_type := str(status.get("type", ""))
			if status_type == "shield":
				parts.append("Щит %d" % int(status.get("value", 0)))
			elif status_type == "bleed":
				parts.append("Кровотечение -%d (%d)" % [int(status.get("value", 0)), int(status.get("turns", 0))])
				has_bleed = true
			elif status_type == "initiative_buff":
				parts.append("+%d ОИ" % int(status.get("value", 0)))
		if parts.is_empty():
			_status_label.text = unit.role
			_status_label.add_theme_color_override("font_color", UITheme.COL_MUTED)
		else:
			_status_label.text = " · ".join(parts)
			_status_label.add_theme_color_override("font_color", Color(0.9, 0.55, 0.55) if has_bleed else UITheme.COL_SHIELD)
	_refresh_style()


func _refresh_style() -> void:
	if not _built:
		return
	var ally := unit != null and unit.side == "ally"
	var border := Color(0.45, 0.6, 0.85, 0.5) if ally else Color(0.85, 0.42, 0.42, 0.5)
	var border_width := 1
	var bg := Color(0.06, 0.08, 0.15, 0.93)
	if is_active:
		border = UITheme.COL_GOLD
		border_width = 2
		bg = Color(0.11, 0.12, 0.21, 0.97)
	if is_targetable:
		border = Color(1.0, 0.9, 0.6) if is_hovered else Color(1.0, 0.75, 0.45)
		border_width = 2
		bg = Color(0.16, 0.13, 0.12, 0.98) if is_hovered else Color(0.11, 0.10, 0.14, 0.96)
	if unit != null and not unit.is_alive():
		bg = Color(0.05, 0.06, 0.1, 0.7)
		border = Color(0.3, 0.3, 0.35, 0.35)
		border_width = 1
	add_theme_stylebox_override("panel", UITheme.box(bg, border, border_width, 10, Vector4(12, 8, 12, 8)))
	var fill_col := UITheme.COL_HP_ALLY if ally else UITheme.COL_HP_ENEMY
	_hp_bar.add_theme_stylebox_override("background", UITheme.box(Color(0.03, 0.04, 0.08, 0.95), Color(0.3, 0.3, 0.4, 0.4), 1, 4, Vector4(0, 0, 0, 0)))
	_hp_bar.add_theme_stylebox_override("fill", UITheme.box(fill_col, Color(0, 0, 0, 0), 0, 4, Vector4(0, 0, 0, 0)))
	var can_click := is_targetable and unit != null and unit.is_alive()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_click else Control.CURSOR_ARROW


func set_active(value: bool) -> void:
	if is_active == value:
		return
	is_active = value
	_refresh_style()


func set_targetable(value: bool) -> void:
	if is_targetable == value:
		return
	is_targetable = value
	if not value:
		is_hovered = false
	_refresh_style()


func pulse(color: Color = Color(1.0, 0.85, 0.6, 1.0)) -> void:
	if not _built or unit == null or not unit.is_alive():
		return
	var tween := create_tween()
	modulate = color
	tween.tween_property(self, "modulate", Color(1, 1, 1, 1), 0.45)


func _on_mouse_entered() -> void:
	if is_targetable and unit != null and unit.is_alive():
		is_hovered = true
		_refresh_style()


func _on_mouse_exited() -> void:
	if is_hovered:
		is_hovered = false
		_refresh_style()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if is_targetable and unit != null and unit.is_alive():
				accept_event()
				clicked.emit(self)
