class_name HelpView
extends Control
## «Заавар» цонх: товчлуур болон ойлголт бүрийн (хувьсагч, нөхцөл, давталт) товч тайлбар.
## Хэзээ ч өөрөө нээгдэхгүй (тоглогч өөрөө нээнэ: гарчиг / бүлгийн дэлгэц дээрх «Заавар», эсвэл F1).
## Esc, «✕» эсвэл цонхны гадна дарвал хаагдана.

const TABS := ["Товчлуур", "Хувьсагч", "Нөхцөл", "Давталт"]

## Товчлуур: [товч, үйлдэл]
const KEYS := [
	["Enter", "Эхлэх / Алхам"],
	["Space", "Бүгдийг ажиллуулах"],
	["→  D", "Дараагийнх"],
	["←  →", "Худал / Үнэн сонгох"],
	["F", "Хөдөлгөөн алгасах"],
	["W  S", "Мөр зөөх"],
	["Esc", "Буцах"],
	["F1", "Заавар"],
	["F11", "Бүтэн дэлгэц"],
	["0–6  8", "Хэдэн удаа · 8 = ∞"],
]
## Ойлголт бүрийн мөрүүд: [C++ код, тайлбар (богино)]
const VAR_LINES := [
	["int x;", "Хоосон хайрцаг үүснэ"],
	["x = 5;", "5-ыг хайрцагт хийнэ"],
	["int y = x;", "Утгыг хуулна"],
	["x = x + 1;", "Хуучныг уншаад шинэчилнэ"],
	["17 / 3", "= 5 (үлдэгдлийг хаяна)"],
	["17 % 3", "= 2 (зөвхөн үлдэгдэл)"],
]
const COND_LINES := [
	["if (temp > 30)", "Үнэн бол блок ажиллана"],
	["else", "Худал бол энэ ажиллана"],
	[">   >=", "Их / их буюу тэнцүү"],
	["==  !=", "Тэнцүү / тэнцүү биш"],
	["a && b", "Хоёулаа үнэн"],
	["a || b", "Аль нэг нь үнэн"],
]
const LOOP_LINES := [
	["while (i < 3) {", "Үнэн л бол давтана"],
	["i = i + 1;", "Үгүй бол зогсохгүй (∞)"],
	["do { } while (..);", "Дор хаяж нэг удаа"],
	["for (..; ..; ..) {", "while-ийн товч хэлбэр"],
	["for ( for ( ) )", "Давхар давталт"],
]

var tab := 0
var _card := Rect2()
var _tab_rects: Array = []
var _close_rect := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(page: int = 0) -> void:
	tab = page
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if _close_rect.has_point(p) or not _card.has_point(p):
			close()
		for k in _tab_rects.size():
			if (_tab_rects[k] as Rect2).has_point(p):
				tab = k
				queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion:
		var hand := _close_rect.has_point(event.position)
		for r in _tab_rects:
			hand = hand or (r as Rect2).has_point(event.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hand else Control.CURSOR_ARROW


## ← / → таб солих (main.gd дамжуулна).
func move_tab(dir: int) -> void:
	tab = posmod(tab + dir, TABS.size())
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiTheme.INK, 0.45))
	var w := minf(860.0, size.x - 80.0)
	var h := minf(520.0, size.y - 60.0)
	_card = Rect2((size - Vector2(w, h)) / 2.0, Vector2(w, h))
	draw_style_box(UiTheme.paper(UiTheme.CREAM, 18, 3, UiTheme.INK, 14), _card)
	var p := _card.position
	draw_string(UiTheme.font("xbold"), p + Vector2(28, 48), "Заавар", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UiTheme.INK)
	# Табууд
	_tab_rects.clear()
	var x := p.x + 170.0
	var bf := UiTheme.font("bold")
	for k in TABS.size():
		var tw := bf.get_string_size(TABS[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 30.0
		var r := Rect2(x, p.y + 20, tw, 38)
		var on := k == tab
		draw_style_box(UiTheme.paper(UiTheme.GLOW if on else UiTheme.CARD, 12, 2, UiTheme.INK, 0 if on else 3), r)
		UiTheme.text_in(self, r, TABS[k], 16, UiTheme.INK, bf)
		_tab_rects.append(r)
		x += tw + 8.0
	_close_rect = Rect2(_card.end.x - 58, p.y + 20, 38, 38)
	draw_style_box(UiTheme.paper(UiTheme.CARD, 19, 2, UiTheme.INK, 3), _close_rect)
	UiTheme.text_in(self, _close_rect, "✕", 18, UiTheme.INK, bf)
	draw_line(p + Vector2(20, 74), Vector2(_card.end.x - 20, p.y + 74), UiTheme.LINE, 2.0)
	var body := Rect2(p + Vector2(28, 92), Vector2(w - 56, h - 112))
	match tab:
		0: _page_keys(body)
		1: _page_concept(body, VAR_LINES, UiTheme.VAR_ACC, "Хувьсагч = нэртэй хайрцаг")
		2: _page_concept(body, COND_LINES, UiTheme.COND_ACC, "Нөхцөл = үнэн эсвэл худал")
		3: _page_concept(body, LOOP_LINES, UiTheme.LOOP_ACC, "Давталт = дахин дахин")


func _page_keys(b: Rect2) -> void:
	var mf := UiTheme.font("mono_b")
	var bf := UiTheme.font("bold")
	var col_w := b.size.x / 2.0
	for k in KEYS.size():
		var cx := b.position.x + (k / 6) * col_w
		var y := b.position.y + (k % 6) * 58.0
		var key: String = KEYS[k][0]
		var kw := maxf(64.0, mf.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26.0)
		var kr := Rect2(cx, y, kw, 44)
		# Гарын товч: доод талдаа зузаан хүрээтэй цаасан товч.
		draw_style_box(UiTheme.paper(UiTheme.CARD, 9, 2, UiTheme.INK, 0), Rect2(kr.position + Vector2(0, 4), kr.size))
		draw_style_box(UiTheme.paper(UiTheme.CARD, 9, 2, UiTheme.INK, 0), kr)
		UiTheme.text_in(self, kr, key, 17, UiTheme.INK, mf)
		draw_string(bf, Vector2(cx + kw + 16, y + 29), KEYS[k][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiTheme.INK)


## Зүүн: ойлголтын зураг; баруун: C++ мөр (харанхуй) + богино тайлбар.
func _page_concept(b: Rect2, lines: Array, acc: Color, head: String) -> void:
	var pic := Rect2(b.position, Vector2(250, b.size.y))
	draw_style_box(UiTheme.paper(acc.lerp(Color.WHITE, 0.75), 14, 2, UiTheme.INK, 4), pic)
	UiTheme.text_in(self, Rect2(pic.position + Vector2(0, 14), Vector2(pic.size.x, 30)), head, 16, UiTheme.INK, UiTheme.font("xbold"))
	var c := pic.get_center() + Vector2(0, 20)
	match tab:
		1: _pic_box(c)
		2: _pic_diamond(c)
		3: _pic_loop(c)
	var mf := UiTheme.font("mono_b")
	var bf := UiTheme.font("bold")
	var x := pic.end.x + 24.0
	var cw := 270.0
	var y := b.position.y
	var step := minf(58.0, b.size.y / lines.size())
	for l in lines:
		var r := Rect2(x, y, cw, step - 12.0)
		draw_style_box(UiTheme.paper(UiTheme.CODE_BG, 8, 0, UiTheme.INK, 3), r)
		draw_string(mf, Vector2(r.position.x + 14, r.get_center().y + 7), l[0], HORIZONTAL_ALIGNMENT_LEFT, cw - 20, 18, UiTheme.CODE_TXT)
		draw_string(bf, Vector2(r.end.x + 18, r.get_center().y + 7), l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiTheme.INK)
		y += step


func _pic_box(c: Vector2) -> void:
	var r := Rect2(c - Vector2(70, 40), Vector2(140, 80))
	draw_style_box(UiTheme.paper(UiTheme.BOX, 10, 3, UiTheme.INK, 6), r)
	draw_rect(Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, 10)), UiTheme.BOX_DARK)
	var mf := UiTheme.font("mono_b")
	var slip := Rect2(c + Vector2(-28, -12), Vector2(56, 40))
	draw_style_box(UiTheme.paper(UiTheme.CARD, 6, 2, UiTheme.INK, 2), slip)
	UiTheme.text_in(self, slip, "5", 26, UiTheme.INK, mf)
	var nr := Rect2(c + Vector2(-24, -70), Vector2(48, 28))
	draw_style_box(UiTheme.paper(UiTheme.CARD, 7, 2, UiTheme.INK, 2), nr)
	UiTheme.text_in(self, nr, "x", 18, UiTheme.INK, mf)
	var tr := Rect2(c + Vector2(-26, 32), Vector2(52, 22))
	draw_style_box(UiTheme.paper(UiTheme.INT_TAG, 11, 2, UiTheme.INK, 0), tr)
	UiTheme.text_in(self, tr, "int", 14, UiTheme.INK, mf)
	UiTheme.chip_text(self, c + Vector2(0, 86), "нэр · утга · төрөл", 13, UiTheme.CARD, UiTheme.INK2, null, 0)


func _pic_diamond(c: Vector2) -> void:
	var top := c + Vector2(0, -40)
	var pts := PackedVector2Array([top + Vector2(0, -30), top + Vector2(80, 0), top + Vector2(0, 30), top + Vector2(-80, 0)])
	UiTheme.poly(self, pts, UiTheme.CARD, true, true, 2.5)
	UiTheme.text_in(self, Rect2(top - Vector2(80, 30), Vector2(160, 60)), "temp > 30", 16, UiTheme.INK, UiTheme.font("mono_b"))
	for side in [-1, 1]:
		var a := top + Vector2(80 * side, 0)
		var d := Vector2(a.x, c.y + 30)
		draw_polyline(PackedVector2Array([a, Vector2(a.x, a.y), d]), UiTheme.TRUE if side == 1 else UiTheme.FALSE, 4.0, true)
		var br := Rect2(d + Vector2(-40, 0), Vector2(80, 32))
		draw_style_box(UiTheme.paper(UiTheme.CARD, 6, 2, UiTheme.INK, 3), br)
		UiTheme.text_in(self, br, "fan = 1" if side == 1 else "алгас", 14, UiTheme.INK, UiTheme.font("mono_b"))
		UiTheme.chip_text(self, a + Vector2(18 * side, -20), "T" if side == 1 else "F", 12,
			UiTheme.TRUE if side == 1 else UiTheme.FALSE, Color.WHITE, null, 0)


func _pic_loop(c: Vector2) -> void:
	var d := c + Vector2(0, -50)
	var pts := PackedVector2Array([d + Vector2(0, -26), d + Vector2(70, 0), d + Vector2(0, 26), d + Vector2(-70, 0)])
	UiTheme.poly(self, pts, UiTheme.CARD, true, true, 2.5)
	UiTheme.text_in(self, Rect2(d - Vector2(70, 26), Vector2(140, 52)), "i < 3", 16, UiTheme.INK, UiTheme.font("mono_b"))
	var br := Rect2(c + Vector2(-50, 10), Vector2(100, 32))
	draw_style_box(UiTheme.paper(UiTheme.CARD, 6, 2, UiTheme.INK, 3), br)
	UiTheme.text_in(self, br, "i = i + 1", 14, UiTheme.INK, UiTheme.font("mono_b"))
	draw_line(d + Vector2(0, 26), br.position + Vector2(50, 0), UiTheme.TRUE, 4.0, true)
	# Буцах сум: блокоос нөхцөл рүү дахин (давталт).
	var back := PackedVector2Array([br.position + Vector2(100, 16), br.position + Vector2(124, 16), Vector2(br.position.x + 124, d.y), d + Vector2(70, 0)])
	draw_polyline(back, UiTheme.LOOP_ACC, 4.0, true)
	UiTheme.chip_text(self, c + Vector2(0, 80), "дахин шалгана", 13, UiTheme.CARD, UiTheme.INK2, null, 0)
