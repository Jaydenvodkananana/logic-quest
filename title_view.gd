class_name TitleView
extends Control
## Гарчгийн дэлгэц: «Logic Quest», гурван ойлголтын тэмдэг (хайрцаг, ромб, давталт), Эхлэх / Заавар / Гарах.
## Гар: Enter / Space = Эхлэх, F1 = Заавар (main.gd дамжуулна).

signal start_pressed
signal help_pressed

var btn_start: Button
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	btn_start = _button(col, "Эхлэх", "Enter", func(): start_pressed.emit())
	var glow := UiTheme.paper(UiTheme.GLOW, 12, 2, UiTheme.INK, 4)
	glow.content_margin_top = 5
	glow.content_margin_bottom = 5
	for st in ["normal", "hover"]:
		btn_start.add_theme_stylebox_override(st, glow)
	_button(col, "Заавар", "F1", func(): help_pressed.emit())
	_button(col, "Гарах", "", func(): get_tree().quit())
	resized.connect(func():
		col.size = Vector2(240, 0)
		col.position = Vector2((size.x - 240.0) / 2.0, size.y * 0.64))


func _button(parent: Control, text: String, hint: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = hint
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(240, 48)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.CREAM)
	var cx := size.x / 2.0
	var xb := UiTheme.font("xbold")
	draw_string(xb, Vector2(0, size.y * 0.2), "Logic Quest", HORIZONTAL_ALIGNMENT_CENTER, size.x, 64, UiTheme.INK)
	draw_string(UiTheme.font("bold"), Vector2(0, size.y * 0.2 + 42), "Програмчлалыг тоглож сур", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, UiTheme.INK2)
	# Гурван ойлголт: Хувьсагч (хайрцаг), Нөхцөл (ромб), Давталт (сум).
	var y := size.y * 0.44
	var bob := sin(_time * 2.0) * 3.0
	_symbol_box(Vector2(cx - 220, y + bob))
	_symbol_diamond(Vector2(cx, y - bob))
	_symbol_loop(Vector2(cx + 220, y + bob))
	var names := ["Хувьсагч", "Нөхцөл", "Давталт"]
	var accs := [UiTheme.VAR_ACC, UiTheme.COND_ACC, UiTheme.LOOP_ACC]
	for k in 3:
		var c := Vector2(cx + (k - 1) * 220, y + 72)
		UiTheme.chip_text(self, c, names[k], 15, accs[k], UiTheme.on_color(accs[k]), null, 0)


func _symbol_box(c: Vector2) -> void:
	var r := Rect2(c - Vector2(50, 30), Vector2(100, 60))
	draw_style_box(UiTheme.paper(UiTheme.BOX, 10, 2.5, UiTheme.INK, 6), r)
	draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, 9)), UiTheme.BOX_DARK)
	var slip := Rect2(c + Vector2(-22, -10), Vector2(44, 32))
	draw_style_box(UiTheme.paper(UiTheme.CARD, 5, 2, UiTheme.INK, 2), slip)
	var mf := UiTheme.font("mono_b")
	UiTheme.text_in(self, slip, "5", 22, UiTheme.INK, mf)
	var nr := Rect2(c + Vector2(-18, -54), Vector2(36, 24))
	draw_style_box(UiTheme.paper(UiTheme.CARD, 6, 2, UiTheme.INK, 2), nr)
	UiTheme.text_in(self, nr, "x", 16, UiTheme.INK, mf)
	var tr := Rect2(c + Vector2(-22, 24), Vector2(44, 20))
	draw_style_box(UiTheme.paper(UiTheme.INT_TAG, 10, 2, UiTheme.INK, 0), tr)
	UiTheme.text_in(self, tr, "int", 13, UiTheme.INK, mf)


func _symbol_diamond(c: Vector2) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -40), c + Vector2(70, 0), c + Vector2(0, 40), c + Vector2(-70, 0)])
	UiTheme.poly(self, pts, UiTheme.COND_ACC.lerp(Color.WHITE, 0.8), true, true, 2.5)
	UiTheme.text_in(self, Rect2(c - Vector2(70, 40), Vector2(140, 80)), "if", 22, UiTheme.INK, UiTheme.font("mono_b"))
	UiTheme.chip_text(self, c + Vector2(-86, -26), "F", 12, UiTheme.FALSE, Color.WHITE, null, 0)
	UiTheme.chip_text(self, c + Vector2(86, -26), "T", 12, UiTheme.TRUE, Color.WHITE, null, 0)


func _symbol_loop(c: Vector2) -> void:
	var r := 46.0
	draw_arc(c + Vector2(0, 3), r, 0.4, TAU - 0.2, 48, UiTheme.SHADOW, 12, true)
	draw_arc(c, r, 0.4, TAU - 0.2, 48, UiTheme.INK, 12, true)
	draw_arc(c, r, 0.4, TAU - 0.2, 48, UiTheme.LOOP_ACC.lerp(Color.WHITE, 0.3), 7, true)
	var tip := c + Vector2(cos(0.4), sin(0.4)) * r
	UiTheme.poly(self, PackedVector2Array([tip + Vector2(10, -12), tip + Vector2(-14, -8), tip + Vector2(4, 14)]), UiTheme.LOOP_ACC.lerp(Color.WHITE, 0.3))
	UiTheme.text_in(self, Rect2(c - Vector2(r, r), Vector2(r * 2, r * 2)), "while", 14, UiTheme.INK, UiTheme.font("mono_b"))
