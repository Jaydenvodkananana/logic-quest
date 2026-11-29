class_name LoopPanel
extends VBoxContainer
## 3-р бүлэг «Давталт»: while, do / while, for түвшнүүд (mode "loop").
## 1) Тайлбар: хоёр жишээ ижил тоотой ажиллана (if ↔ while, while ↔ do / while, while ↔ for).
##    Код мөр мөрөөр гэрэлтэж, «}» мөрөөс нөхцөл рүү буцаж үсэрнэ; «Давталт» ба «Шалгалт» тоолуур.
## 2) Мини тест: «Хэдэн удаа?» — 0…6 эсвэл ∞ сонгоно, дараа нь програм ажиллаж яагаад гэдгийг харуулна.
##    LOOP_NEED зөв хариулт = тэнцэнэ. Буруу бол богино зөвлөгөө (хариуг шууд хэлэхгүй).
## Програмын ажиллагааг Interp гүйцэтгэнэ (блок, үсрэлт, хязгааргүй давталтын хязгаар).

signal solved
signal mistake
signal message(text: String, kind: int)

const LOOP_NEED := 4
const MAX_SHOWN := 6       # ∞ давталтыг энэ удаа эргүүлж харуулаад зогсооно
const CHOICES := [0, 1, 2, 3, 4, 5, 6, -1]   # -1 = ∞

## Түвшин бүрийн тайлбарын жишээ ба тестийн асуултын төрлүүд.
const PLANS := {
	"while": {
		"explain": [["if", 0, 3, "if: нэг л удаа"], ["while", 0, 3, "while: 3 удаа · 4 шалгалт"]],
		"tests": ["if", "while", "while0", "whileinf"],
	},
	"do": {
		"explain": [["while0", 5, 3, "while: 0 удаа"], ["do0", 5, 3, "do: эхлээд нэг удаа"]],
		"tests": ["do", "do0", "while0", "do"],
	},
	"for": {
		"explain": [["while", 0, 3, "while: 3 удаа"], ["for", 0, 3, "for: мөн 3 удаа"]],
		"tests": ["for", "forle", "for2", "for"],
	},
}

var make_box: Callable          # main.gd-ийн _make_var_box (нэр, утга, хэмжээ, фонт) → {stack, panel, value}
var glow_request: Callable
var kind := "while"
var phase := "explain"          # explain → test → done
var busy := false
var fast := false               # F: хөдөлгөөнийг хурдасгана
var step_i := 0
var correct := 0
var round_i := 0
var question: Dictionary = {}

var code: CodeView
var boxes: HFlowContainer
var runs_label: Label
var checks_label: Label
var ask_label: Label
var note_label: Label
var btn_step: Button
var btn_replay: Button
var choice_row: HBoxContainer
var choice_btns: Array = []


func setup(make_box_cb: Callable, glow_cb: Callable) -> void:
	make_box = make_box_cb
	glow_request = glow_cb
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	var work := HBoxContainer.new()
	work.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work.add_theme_constant_override("separation", 18)
	add_child(work)
	code = CodeView.new()
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code.size_flags_stretch_ratio = 1.3
	work.add_child(code)
	var mem := PanelContainer.new()
	mem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mem.add_theme_stylebox_override("panel", UiTheme.paper(UiTheme.CARD, 14, 2, UiTheme.INK, 6, 14))
	work.add_child(mem)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	mem.add_child(mv)
	mv.add_child(_title("Санах ой"))
	boxes = HFlowContainer.new()
	boxes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	boxes.add_theme_constant_override("h_separation", 18)
	boxes.add_theme_constant_override("v_separation", 18)
	mv.add_child(boxes)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	mv.add_child(stats)
	runs_label = _chip(stats, UiTheme.LOOP_ACC)
	checks_label = _chip(stats, UiTheme.COND_ACC)
	ask_label = Label.new()
	ask_label.add_theme_font_override("font", UiTheme.font("xbold"))
	ask_label.add_theme_font_size_override("font_size", 24)
	add_child(ask_label)
	note_label = Label.new()
	note_label.add_theme_font_override("font", UiTheme.font("mono_b"))
	note_label.add_theme_font_size_override("font_size", 17)
	note_label.add_theme_color_override("font_color", UiTheme.INK2)
	add_child(note_label)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	btn_step = _button(bottom, "Дараагийн алхам", "Enter / →", _on_step_pressed)
	choice_row = HBoxContainer.new()
	choice_row.add_theme_constant_override("separation", 8)
	bottom.add_child(choice_row)
	for n in CHOICES:
		var b := _button(choice_row, "∞" if n < 0 else str(n), "8" if n < 0 else str(n), choose.bind(n))
		b.custom_minimum_size = Vector2(52, 44)
		b.add_theme_font_override("font", UiTheme.font("mono_b"))
		b.add_theme_font_size_override("font_size", 20)
		choice_btns.append(b)
	btn_replay = _button(bottom, "Дахин үзэх", "", func():
		if not busy:
			start(kind))


func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiTheme.font("bold"))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UiTheme.INK2)
	return l


func _chip(parent: Control, acc: Color) -> Label:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.chip(acc))
	var l := Label.new()
	l.add_theme_font_override("font", UiTheme.font("xbold"))
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", UiTheme.on_color(acc))
	p.add_child(l)
	parent.add_child(p)
	return l


func _button(parent: Control, text: String, hint: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = hint
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ---------------------------------------------------------------- асуулт үүсгэх

## Асуултын програм. s/l < 0 бол санамсаргүй. Буцаах: {type, lines, runs (-1 = ∞)}.
static func make_question(type: String, s: int = -1, l: int = -1) -> Dictionary:
	var rs := s
	var rl := l
	match type:
		"while", "do", "for", "if":
			if rs < 0:
				rs = randi_range(0, 2)
				rl = rs + randi_range(2, 5)
		"while0", "do0":
			if rs < 0:
				rl = randi_range(2, 5)
				rs = rl + randi_range(0, 2)   # 0 бол яг хил (i == L) — хамгийн чухал тохиолдол
		"whileinf":
			if rs < 0:
				rs = randi_range(0, 1)
				rl = rs + randi_range(2, 3)
		"forle":
			if rs < 0:
				rs = randi_range(1, 2)
				rl = rs + randi_range(1, 4)
		"for2":
			if rs < 0:
				rs = 0
				rl = randi_range(4, 9)
	var lines: Array = []
	match type:
		"if", "while", "while0":
			var w := "if" if type == "if" else "while"
			lines = ["int i = %d;" % rs, "int box = 0;", "%s (i < %d) {" % [w, rl], "    box = box + 1;", "    i = i + 1;", "}"]
		"whileinf":
			lines = ["int i = %d;" % rs, "int box = 0;", "while (i < %d) {" % rl, "    box = box + 1;", "}"]
		"do", "do0":
			lines = ["int i = %d;" % rs, "int box = 0;", "do {", "    box = box + 1;", "    i = i + 1;", "} while (i < %d);" % rl]
		"for":
			lines = ["int box = 0;", "for (int i = %d; i < %d; i = i + 1) {" % [rs, rl], "    box = box + 1;", "}"]
		"forle":
			lines = ["int box = 0;", "for (int i = %d; i <= %d; i = i + 1) {" % [rs, rl], "    box = box + 1;", "}"]
		"for2":
			lines = ["int box = 0;", "for (int i = %d; i < %d; i = i + 2) {" % [rs, rl], "    box = box + 1;", "}"]
	return {"type": type, "lines": lines, "runs": count_runs(lines)}


## Биe хэдэн удаа ажиллахыг Interp-ээр тоолно (-1 = хязгааргүй).
static func count_runs(lines: Array) -> int:
	var ip := Interp.new()
	ip.load_program(lines)
	var runs := 0
	while not ip.is_done():
		var r := ip.step()
		if r.infinite:
			return -1
		if r.enter:
			runs += 1
	return runs


## Буруу хариултын богино зөвлөгөө (хариуг хэлэхгүй).
static func hint_for(type: String, answer: int, runs: int) -> String:
	if runs < 0:
		return "i өөрчлөгдөж байна уу?"
	if answer < 0:
		return "i өсөж байгаа: хэзээ нэгэн цагт худал"
	match type:
		"if":
			return "if нэг л удаа"
		"while":
			return "while дахин шалгана" if answer <= 1 else "i-г тоол: эхлэл, хил"
		"while0":
			return "Эхний шалгалт худал"
		"do0":
			return "do эхлээд хийнэ"
		"do":
			return "Хийгээд, дараа нь шалгана"
		"forle":
			return "<= бол хил орно"
		"for2":
			return "i 2-оор өснө"
	return "i-г тоол: эхлэл, хил"


# ---------------------------------------------------------------- урсгал

func start(level_kind: String) -> void:
	kind = level_kind
	phase = "explain"
	step_i = 0
	correct = 0
	round_i = 0
	busy = false
	fast = false
	var first: Array = PLANS[kind].explain[0]
	question = make_question(first[0], first[1], first[2])
	_show_program(question.lines)
	ask_label.text = ""
	note_label.text = ""
	message.emit("", 0)
	_refresh_ui()


func _refresh_ui() -> void:
	btn_step.visible = phase == "explain"
	btn_step.disabled = busy
	btn_replay.visible = phase != "explain"
	choice_row.visible = phase == "test"
	for b in choice_btns:
		(b as Button).disabled = busy
	if glow_request.is_valid():
		glow_request.call()


func glow_target() -> Control:
	if phase == "explain" and not busy:
		return btn_step
	return null


func key_next() -> void:
	if phase == "explain":
		_on_step_pressed()


func _on_step_pressed() -> void:
	if busy or phase != "explain":
		return
	fast = false
	var plan: Array = PLANS[kind].explain
	if step_i >= plan.size():
		_start_test()
		return
	busy = true
	_refresh_ui()
	var ex: Array = plan[step_i]
	question = make_question(ex[0], ex[1], ex[2])
	ask_label.text = "Жишээ %d / %d" % [step_i + 1, plan.size()]
	await _animate(question)
	ask_label.text = ex[3]
	step_i += 1
	busy = false
	_refresh_ui()


func _start_test() -> void:
	phase = "test"
	_new_round()


func _new_round() -> void:
	var queue: Array = PLANS[kind].tests
	var type: String = queue[round_i] if round_i < queue.size() else queue[randi() % queue.size()]
	round_i += 1
	question = make_question(type)
	_show_program(question.lines)
	ask_label.text = "Хэдэн удаа давтах вэ?   " + _dots()
	note_label.text = ""
	_refresh_ui()


func _dots() -> String:
	return "●".repeat(correct) + "○".repeat(LOOP_NEED - correct)


## Тест: тоглогчийн хариулт (n = -1 бол ∞).
func choose(n: int) -> void:
	if phase != "test" or busy:
		return
	fast = false
	busy = true
	_refresh_ui()
	var runs: int = question.runs
	var ok := n == runs
	ask_label.text = "Таны хариулт: %s" % ("∞" if n < 0 else str(n))
	await _animate(question)
	if ok:
		correct += 1
		message.emit("✓   " + _dots(), 1)
	else:
		mistake.emit()
		message.emit("✗   %s   ·   %s" % [hint_for(question.type, n, runs), _dots()], -1)
	if correct >= LOOP_NEED:
		phase = "done"
		busy = false
		ask_label.text = "ЗӨВ ✓"
		_refresh_ui()
		solved.emit()
		return
	await _wait(1.2 if ok else 2.6)
	busy = false
	if phase == "test" and is_visible_in_tree():
		_new_round()
	else:
		_refresh_ui()


# ---------------------------------------------------------------- програм ажиллуулах (хөдөлгөөн)

func _show_program(lines: Array) -> void:
	code.set_lines(lines)
	_set_boxes({}, "")
	_set_counts(0, 0)


func _set_counts(runs: int, checks: int, inf: bool = false) -> void:
	runs_label.text = "Давталт: %s" % ("∞" if inf else str(runs))
	checks_label.text = "Шалгалт: %d" % checks


func _set_boxes(vars: Dictionary, changed: String) -> void:
	for c in boxes.get_children():
		boxes.remove_child(c)
		c.queue_free()
	if not make_box.is_valid():
		return
	for k in vars:
		var vb: Dictionary = make_box.call(str(k), "" if vars[k] == null else str(vars[k]), Vector2(110, 70), 34)
		if str(k) == changed:
			(vb.value as Label).add_theme_color_override("font_color", UiTheme.HILITE)
		boxes.add_child(vb.stack)


## Програмыг мөр мөрөөр ажиллуулж харуулна. ∞ бол MAX_SHOWN давталтын дараа зогсоно.
func _animate(q: Dictionary) -> void:
	_show_program(q.lines)
	var ip := Interp.new()
	ip.load_program(q.lines)
	var runs := 0
	var checks := 0
	var header := -1
	while not ip.is_done():
		var r := ip.step()
		if not r.ok:
			note_label.text = r.error
			break
		if r.enter:
			runs += 1
		if r.cond != null:
			checks += 1
		code.highlight(r.line)
		code.clear_marks()
		if r.loop >= 0:
			header = r.loop
		if header >= 0:
			code.set_mark(header, "×%d" % runs)
		if r.jump and r.line != header:
			code.set_mark(r.line, "↑ буцна")
		_set_boxes(ip.vars, str(r.var))
		_set_counts(runs, checks)
		note_label.text = str(r.note)
		await _wait(0.55)
		if q.runs < 0 and runs > MAX_SHOWN:
			_set_counts(runs, checks, true)
			note_label.text = "i өөрчлөгдөхгүй → нөхцөл үргэлж үнэн → ∞"
			break
	code.highlight(-1)


func _wait(secs: float) -> void:
	var tw := create_tween()
	tw.tween_interval(secs / (40.0 if fast else 1.0))
	await tw.finished
