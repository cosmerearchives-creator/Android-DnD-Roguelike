extends Node
## Applies one Android touch-scroll policy to every ScrollContainer, including
## dynamically created creator pages, inventory lists, and future menus.
## Desktop mouse/wheel behavior is intentionally unchanged.
const TOUCH_DRAG_DEADZONE := 8
const WIDE_BAR := 44.0
const COMPACT_BAR := 32.0
const HORIZONTAL_BAR := 22.0

var force_touch_for_tests := false

func _touch_enabled() -> bool:
	return force_touch_for_tests or OS.has_feature("mobile")

func _ready() -> void:
	if not _touch_enabled(): return
	get_tree().node_added.connect(_on_node_added)
	call_deferred("_configure_existing", get_tree().root)

func _on_node_added(node: Node) -> void:
	if node is ScrollContainer:
		call_deferred("_configure_scroll", node)
	elif node is BaseButton:
		call_deferred("_configure_button", node)

func _configure_existing(node: Node) -> void:
	if node is ScrollContainer:
		_configure_scroll(node)
	elif node is BaseButton:
		_configure_button(node)
	for child in node.get_children():
		_configure_existing(child)

func _configure_scroll(scroll: ScrollContainer) -> void:
	if not _touch_enabled() or not is_instance_valid(scroll) or not scroll.is_inside_tree():
		return
	# Native ScrollContainer touch drags also work when the visible bar is missed.
	scroll.scroll_deadzone = TOUCH_DRAG_DEADZONE
	scroll.mouse_force_pass_scroll_events = true
	if scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_NEVER:
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
		_style_bar(scroll.get_v_scroll_bar(), true, COMPACT_BAR if scroll.size.x < 400.0 else WIDE_BAR)
	if scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_NEVER:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
		_style_bar(scroll.get_h_scroll_bar(), false, HORIZONTAL_BAR)

func _configure_button(button: BaseButton) -> void:
	if not _touch_enabled() or not is_instance_valid(button) or not button.is_inside_tree():
		return
	var ancestor:Node=button.get_parent()
	while ancestor!=null:
		if ancestor is ScrollContainer:
			# Keep taps working, but let native finger-drag events reach
			# ScrollContainer even when a list entry fills the entire row.
			if button.mouse_filter==Control.MOUSE_FILTER_STOP:
				button.mouse_filter=Control.MOUSE_FILTER_PASS
			return
		ancestor=ancestor.get_parent()

func _style_bar(bar: ScrollBar, vertical: bool, thickness: float) -> void:
	bar.custom_minimum_size = Vector2(thickness, 0.0) if vertical else Vector2(0.0, thickness)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("#271b12")
	groove.border_color = Color("#735333")
	groove.set_border_width_all(1)
	groove.set_corner_radius_all(5)
	var grip := StyleBoxFlat.new()
	grip.bg_color = Color("#a67b4e")
	grip.border_color = Color("#d2ab73")
	grip.set_border_width_all(2)
	grip.set_corner_radius_all(6)
	grip.content_margin_left = 4.0
	grip.content_margin_right = 4.0
	grip.content_margin_top = 4.0
	grip.content_margin_bottom = 4.0
	bar.add_theme_stylebox_override("scroll", groove)
	bar.add_theme_stylebox_override("scroll_focus", groove)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, grip)
