class_name SortPanel
extends VBoxContainer
## 3-р бүлгийн эцсийн шалгалт (mode "sort"): давхар for давталт = bubble sort.
## Тоглогч «компьютер» болно: харьцуулалт бүрт if (a[j] > a[j + 1]) нөхцлийг ← ХУДАЛ / ҮНЭН → гэж шийднэ.
## Үнэн бол хоёр хайрцаг солигдоно (swap). Дотор давталт дуусах бүрт хамгийн том нь төгсгөлд очиж ногоон болно —
## иймээс дотор давталтын хил «4 - i» багасна. Буруу бол зөвлөгөө; 3 дахь буруугаас зөв алхмыг харуулна.

signal solved
signal mistake
signal message(text: String, kind: int)

const N := 5
const LINES := [
	"int a[5] = {%s};",
	"for (int i = 0; i < 4; i = i + 1) {",
	"    for (int j = 0; j < 4 - i; j = j + 1) {",
	"        if (a[j] > a[j + 1]) {",
	"            swap(a[j], a[j + 1]);",
	"        }",
	"    }",
	"}",
]
const ROW_OUTER := 1
const ROW_INNER := 2
const ROW_IF := 3
const ROW_SWAP := 4

var arr: Array = []
var start_arr: Array = []
var i := 0
var j := 0
var tries := 0           # энэ харьцуулалт дээрх буруу оролдлого
var compares := 0
var swaps := 0
var busy := false
var fast := false
var done := false

var code: CodeView
var view: ArrayView
var ask_label: Label
var btn_false: Button
var btn_true: Button


## Дугаартай хайрцгууд (a[0]…a[4]) + j, j+1 заагч. Солилтыг гулсуулж харуулна.
class ArrayView extends Control:
	var values: Array = []
	var offsets: Array = [0.0, 0.0, 0.0, 0.0, 0.0]   # солилтын үеийн хэвтээ шилжилт
	var lift: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	var sorted_from := 5     # энэ индексээс хойш эрэмбэлэгдсэн (ногоон)
	var pj := -1             # j заагч (-1 = нуух)
	var i_val := 0
	var j_val := 0

	func _ready() -> void:
		custom_minimum_size = Vector2(440, 250)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _process(_d: float) -> void:
		queue_redraw()

	func slot_x(k: int) -> float:
		var w := 80.0
		var gap := 10.0
		var total := N * w + (N - 1) * gap
		return (size.x - total) / 2.0 + k * (w + gap)

	func _draw() -> void:
		var mf := UiTheme.font("mono_b")
		var top := 70.0
		for k in values.size():
			var x := slot_x(k) + float(offsets[k])
			var y := top - float(lift[k])
			var r := Rect2(x, y, 80, 70)
			var ok := k >= sorted_from
			draw_style_box(UiTheme.paper(UiTheme.TRUE_BG if ok else UiTheme.BOX, 10, 3, UiTheme.TRUE if ok else UiTheme.INK, 6), r)
			if not ok:
				draw_rect(Rect2(r.position + Vector2(5, 5), Vector2(70, 9)), UiTheme.BOX_DARK)
			var slip := Rect2(r.position + Vector2(15, 18), Vector2(50, 40))
			draw_style_box(UiTheme.paper(UiTheme.CARD, 6, 2, UiTheme.INK, 2), slip)
			UiTheme.text_in(self, slip, str(values[k]), 26, UiTheme.INK, mf)
		# Нэрийн шошго (байрандаа үлдэнэ: a[k] бол байр, утга нь солигдоно)
		for k in N:
			var nr := Rect2(slot_x(k) + 12, top - 30, 56, 24)
			draw_style_box(UiTheme.paper(UiTheme.CARD, 6, 2, UiTheme.INK, 2), nr)
			UiTheme.text_in(self, nr, "a[%d]" % k, 15, UiTheme.INK, mf)
			var tr := Rect2(slot_x(k) + 18, top + 64, 44, 20)
			draw_style_box(UiTheme.paper(UiTheme.INT_TAG, 10, 2, UiTheme.INK, 0), tr)
			UiTheme.text_in(self, tr, "int", 13, UiTheme.INK, mf)
		# j ба j+1 заагч
		if pj >= 0 and pj + 1 < N:
			for d in 2:
				var cx := slot_x(pj + d) + 40.0
				var ty := top + 100.0
				UiTheme.poly(self, PackedVector2Array([Vector2(cx, ty), Vector2(cx - 12, ty + 16), Vector2(cx + 12, ty + 16)]), UiTheme.GLOW)
				UiTheme.chip_text(self, Vector2(cx, ty + 34), "j" if d == 0 else "j + 1", 14, UiTheme.GLOW, UiTheme.INK, mf)
		# i, j утгууд
		UiTheme.chip_text(self, Vector2(size.x / 2.0 - 70, size.y - 22), "i = %d" % i_val, 16, UiTheme.LOOP_ACC, UiTheme.on_color(UiTheme.LOOP_ACC), mf)
		UiTheme.chip_text(self, Vector2(size.x / 2.0 + 70, size.y - 22), "j = %d" % j_val, 16, UiTheme.GLOW, UiTheme.INK, mf)


func setup() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	var work := HBoxContainer.new()
	work.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work.add_theme_constant_override("separation", 18)
	add_child(work)
	code = CodeView.new()
	code.font_size = 15
	work.add_child(code)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.paper(UiTheme.CARD, 14, 2, UiTheme.INK, 6, 12))
	work.add_child(card)
	view = ArrayView.new()
	card.add_child(view)
	ask_label = Label.new()
	ask_label.add_theme_font_override("font", UiTheme.font("xbold"))
	ask_label.add_theme_font_size_override("font_size", 24)
	add_child(ask_label)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	btn_false = _choice(bottom, "←  ХУДАЛ", UiTheme.FALSE, 0)
	btn_true = _choice(bottom, "ҮНЭН  →", UiTheme.TRUE, 1)


func _choice(parent: Control, text: String, col: Color, side: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "←" if side == 0 else "→"
	b.custom_minimum_size = Vector2(170, 46)
	b.add_theme_font_size_override("font_size", 20)
	var sb := UiTheme.paper(col, 12, 2, UiTheme.INK, 4, 8)
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.pressed.connect(choose.bind(side))
	parent.add_child(b)
	return b


## Шинэ санамсаргүй массив (давхардалгүй, эрэмбэлэгдээгүй, дор хаяж 4 солилт шаардлагатай).
static func make_array() -> Array:
	while true:
		var pool := [1, 2, 3, 4, 5, 6, 7, 8, 9]
		pool.shuffle()
		var a: Array = pool.slice(0, N)
		var inv := 0
		for x in N:
			for y in range(x + 1, N):
				if a[x] > a[y]:
					inv += 1
		if inv >= 4:
			return a
	return []


func start() -> void:
	arr = make_array()
	start_arr = arr.duplicate()
	i = 0
	j = 0
	tries = 0
	compares = 0
	swaps = 0
	busy = false
	fast = false
	done = false
	var lines := LINES.duplicate()
	lines[0] = LINES[0] % ", ".join(PackedStringArray(arr.map(func(v): return str(v))))
	code.set_lines(lines)
	view.values = arr.duplicate()
	view.sorted_from = N
	view.offsets = [0.0, 0.0, 0.0, 0.0, 0.0]
	view.lift = [0.0, 0.0, 0.0, 0.0, 0.0]
	message.emit("", 0)
	_ask()


## Одоогийн харьцуулалтыг асууна.
func _ask() -> void:
	view.pj = j
	view.i_val = i
	view.j_val = j
	code.highlight(ROW_IF)
	ask_label.text = "a[%d] > a[%d]   →   %d > %d ?" % [j, j + 1, arr[j], arr[j + 1]]
	btn_false.disabled = false
	btn_true.disabled = false


func choose(side: int) -> void:
	if busy or done:
		return
	fast = false
	var expect: bool = arr[j] > arr[j + 1]
	if (side == 1) == expect:
		tries = 0
		await _apply(expect)
		return
	mistake.emit()
	tries += 1
	if tries >= 3:
		# 3 дахь буруугаас зөв алхмыг өөрөө хийж харуулна.
		message.emit("Зөв нь: %d > %d бол %s" % [arr[j], arr[j + 1], "ҮНЭН → солино" if expect else "ХУДАЛ → хэвээр"], -1)
		tries = 0
		await _apply(expect)
		return
	var hints := ["Хоёр тоог харьцуул", "Зүүн нь том уу?"]
	message.emit("✗   " + hints[tries - 1], -1)


## Шийдвэрийг хэрэгжүүлнэ: үнэн бол солино, дараа нь j (ба i) урагшилна.
func _apply(do_swap: bool) -> void:
	busy = true
	btn_false.disabled = true
	btn_true.disabled = true
	compares += 1
	if do_swap:
		swaps += 1
		code.highlight(ROW_SWAP)
		await _swap_anim(j)
	else:
		message.emit("✓   %d > %d худал → хэвээр" % [arr[j], arr[j + 1]], 1)
		await _wait(0.5)
	j += 1
	if j >= 4 - i:
		# Дотор давталт дууслаа: хамгийн том нь a[4 - i] байрандаа очлоо.
		view.sorted_from = 4 - i
		code.highlight(ROW_OUTER)
		i += 1
		j = 0
		await _wait(0.6)
	if i >= 4:
		view.sorted_from = 0
		view.pj = -1
		code.highlight(-1)
		done = true
		busy = false
		ask_label.text = "Эрэмбэлэгдлээ ✓   %d харьцуулалт · %d солилт" % [compares, swaps]
		message.emit("ЗӨВ ✓   Давхар for: гадна давталт бүрт хамгийн том нь төгсгөлд очно.", 1)
		solved.emit()
		return
	busy = false
	_ask()


func _swap_anim(k: int) -> void:
	var d := view.slot_x(k + 1) - view.slot_x(k)
	var tw := create_tween().set_parallel(true)
	var secs := 0.45 / (40.0 if fast else 1.0)
	tw.tween_method(func(t: float):
		view.offsets[k] = d * t
		view.offsets[k + 1] = -d * t
		view.lift[k] = sin(t * PI) * 26.0
		view.lift[k + 1] = -sin(t * PI) * 12.0, 0.0, 1.0, secs)
	await tw.finished
	var tmp = arr[k]
	arr[k] = arr[k + 1]
	arr[k + 1] = tmp
	view.values = arr.duplicate()
	view.offsets = [0.0, 0.0, 0.0, 0.0, 0.0]
	view.lift = [0.0, 0.0, 0.0, 0.0, 0.0]
	message.emit("✓   %d > %d үнэн → солилоо" % [arr[k + 1], arr[k]], 1)


func _wait(secs: float) -> void:
	var tw := create_tween()
	tw.tween_interval(secs / (40.0 if fast else 1.0))
	await tw.finished
