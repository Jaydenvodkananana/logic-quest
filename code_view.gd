class_name CodeView
extends PanelContainer
## Харанхуй C++ самбар: дугаартай мөрүүд, одоогийн мөр (шар тууз), мөрийн баруун талд жижиг тэмдэг
## (жишээ: «↑ буцна», «×3»). Давталтын болон эрэмбэлэх түвшнүүд ашиглана (зөвхөн харуулна, засахгүй).

const ROW_BASE := Color("282B42")
const ROW_FLASH := Color("223A31")   # саяхан ажилласан (ногоовтор)

var font_size := 24
var _rows: Array = []      # PanelContainer
var _marks: Array = []     # Label (баруун талын тэмдэг)
var _nums: Array = []      # Label (мөрийн дугаар)
var _box: VBoxContainer
var current := -1


func _ready() -> void:
	add_theme_stylebox_override("panel", UiTheme.code_panel(14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var t := Label.new()
	t.text = "C++"
	t.add_theme_font_override("font", UiTheme.font("mono_b"))
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", UiTheme.CODE_DIM)
	v.add_child(t)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	v.add_child(_box)


func set_lines(lines: Array) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_rows.clear()
	_marks.clear()
	_nums.clear()
	current = -1
	var re := RegEx.create_from_string("(\\s+)|([A-Za-z_][A-Za-z0-9_]*)|(\\d+)|(.)")
	var mono := UiTheme.font("mono_b")
	for i in lines.size():
		var row := PanelContainer.new()
		var sb := UiTheme.paper(ROW_BASE, 7, 0, UiTheme.INK, 0)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		sb.border_color = UiTheme.GLOW
		row.add_theme_stylebox_override("panel", sb)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 0)
		row.add_child(h)
		var num := _label("%2d  " % (i + 1), UiTheme.CODE_DIM, mono)
		h.add_child(num)
		var line := str(lines[i])
		for m in re.search_all(line):
			var part := m.get_string()
			h.add_child(_label(part, UiTheme.token_color(part.strip_edges()), mono))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(sp)
		var mark := _label("", UiTheme.GLOW, UiTheme.font("bold"))
		mark.add_theme_font_size_override("font_size", 16)
		h.add_child(mark)
		_box.add_child(row)
		_rows.append(row)
		_marks.append(mark)
		_nums.append(num)


func _label(text: String, col: Color, f: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l


## Одоогийн мөр (-1 = байхгүй): шар зүүн тууз + тод дэвсгэр.
func highlight(i: int) -> void:
	current = i
	for k in _rows.size():
		var sb: StyleBoxFlat = (_rows[k] as Control).get_theme_stylebox("panel")
		sb.bg_color = UiTheme.CODE_HL if k == i else ROW_BASE
		sb.border_width_left = 5 if k == i else 0
		(_nums[k] as Label).add_theme_color_override("font_color", UiTheme.GLOW if k == i else UiTheme.CODE_DIM)


## Мөр саяхан ажилласныг ногоовтроор түр харуулна (одоогийн мөр биш бол).
func flash(i: int) -> void:
	if i < 0 or i >= _rows.size() or i == current:
		return
	var sb: StyleBoxFlat = (_rows[i] as Control).get_theme_stylebox("panel")
	sb.bg_color = ROW_FLASH


func set_mark(i: int, text: String, col: Color = UiTheme.GLOW) -> void:
	if i < 0 or i >= _marks.size():
		return
	(_marks[i] as Label).text = text
	(_marks[i] as Label).add_theme_color_override("font_color", col)


func clear_marks() -> void:
	for m in _marks:
		(m as Label).text = ""
