class_name Interp
extends RefCounted
## C++-ийн энгийн мөрүүдийг нэг нэгээр нь ажиллуулдаг жижиг интерпретатор.
## Дэмждэг мөрүүд:
##   int name;                 (зарлах, утгагүй)
##   int name = expression;    (зарлаад утга өгөх)
##   name = expression;        (зарлагдсан хувьсагчид шинэ утга өгөх)
##   if (cond) name = expression;
## Блоктой мөрүүд (2-р хэсэг: давталт). Нээх «{» ба хаах «}» мөр бүр өөрийн алхам:
##   if (cond) {        ...  }                  (худал бол «}»-ийн ард үсэрнэ)
##   while (cond) {     ...  }                  («}» нь нөхцөл рүү буцаж үсэрнэ)
##   do {               ...  } while (cond);    (эхлээд хийнэ, төгсгөлд шалгана)
##   for (init; cond; update) {  ...  }         («}» нь update хийгээд нөхцөл рүү буцна)
## for-ийн «int i» нь C++-тэй адил зөвхөн давталтын дотор амьдарна (гарахад устна).
## Хязгааргүй давталт: MAX_STEPS алхмаас хэтэрвэл зогсоож, тайлбарлана (res.infinite = true).
## Бүх тоо int, тиймээс '/' нь C++-тэй адил үлдэгдлийг хаядаг.

const KEYWORDS := ["true", "false", "int"]

var lines: Array = []
## Зарлагдсан хувьсагчид. Утга нь null бол зарлагдсан ч утга өгөөгүй.
var vars: Dictionary = {}
var pc: int = 0
var steps := 0
const MAX_STEPS := 400
var _open_to_close := {}   # «{»-оор төгссөн мөр → түүний «}» мөр
var _close_to_open := {}   # «}» мөр → нээсэн мөр
var _for_back := {}        # for мөр → «}»-оос буцаж ирсэн эсэх (init-ийг дахин хийхгүй)
var _for_var := {}         # for мөр → init-ээр зарласан хувьсагч (гарахад устна)


func load_program(program_lines: Array) -> void:
	lines = program_lines.duplicate()
	_match_blocks()
	reset()


func reset() -> void:
	vars = {}
	pc = 0
	steps = 0
	_for_back = {}
	_for_var = {}
	_settle()


func is_done() -> bool:
	return pc >= lines.size()


func _match_blocks() -> void:
	_open_to_close = {}
	_close_to_open = {}
	var stack: Array = []
	for i in lines.size():
		var t := str(lines[i]).strip_edges()
		if t.begins_with("}") and not stack.is_empty():
			var o: int = stack.pop_back()
			_open_to_close[o] = i
			_close_to_open[i] = o
		if t.ends_with("{"):
			stack.append(i)


func _text(i: int) -> String:
	return str(lines[i]).strip_edges()


## if-блокийн «}» мөр нь юу ч хийдэггүй: тусдаа алхам болгохгүй, шууд давна.
func _settle() -> void:
	while pc < lines.size() and _close_to_open.has(pc) and _text(_close_to_open[pc]).begins_with("if"):
		pc += 1


## res: ok, line, skipped, var, note, error; давталтад: cond (null/true/false), enter (биe эхэллээ),
## loop (давталтын эхлэх мөр), jump (буцаж үсэрлээ), infinite.
func step() -> Dictionary:
	var res := {"ok": true, "line": pc, "skipped": false, "var": "", "note": "", "error": "",
		"cond": null, "enter": false, "loop": -1, "jump": false, "infinite": false}
	steps += 1
	if steps > MAX_STEPS:
		res.infinite = true
		return _fail(res, "Давталт зогсохгүй байна: нөхцөл хэзээ ч худал болохгүй (хязгааргүй давталт). Жинхэнэ програм энд гацна.")
	var line := pc
	var text := _text(line)
	pc += 1
	if text.begins_with("}"):
		res = _step_close(line, text, res)
	elif text.begins_with("while"):
		res = _step_while(line, text, res)
	elif text == "do {":
		res.enter = true
		res.loop = line
		res.note = "do: эхлээд хийнэ"
	elif text.begins_with("for"):
		res = _step_for(line, text, res)
	elif text.begins_with("if") and text.ends_with("{"):
		res = _step_if_block(line, text, res)
	elif text.begins_with("if"):
		res = _step_if(text, res)
	else:
		res = _statement(text, res)
	if res.ok:
		_settle()
	return res


## «(...)» доторх бичиг. Буцаах: {ok, inner, rest} эсвэл {ok: false, error}.
func _paren(text: String, word: String) -> Dictionary:
	var open := text.find("(")
	if open == -1:
		return {"ok": false, "error": "C++-д нөхцөл хаалтанд бичигдэнэ:  %s (нөхцөл)" % word}
	var close := _matching_paren(text, open)
	if close == -1:
		return {"ok": false, "error": "'%s' мөрийн хаалт ')' хаагдаагүй байна." % word}
	return {"ok": true, "inner": text.substr(open + 1, close - open - 1).strip_edges(), "rest": text.substr(close + 1).strip_edges()}


## Нөхцлийг бодно (C++: 0 бол худал, бусад тоо үнэн). Буцаах: {ok, truth} эсвэл {ok: false, error}.
func _truth(cond_text: String) -> Dictionary:
	var c := _eval(cond_text)
	if not c.ok:
		return c
	if typeof(c.value) == TYPE_BOOL:
		return {"ok": true, "truth": c.value}
	if typeof(c.value) == TYPE_INT:
		return {"ok": true, "truth": c.value != 0}
	return {"ok": false, "error": "'%s' нь үнэн/худал асуулт биш. a > 3 гэх мэт харьцуулалт ашигла." % cond_text}


func _block_end(line: int, res: Dictionary) -> int:
	if not _open_to_close.has(line):
		_fail(res, "Энэ блокийн хаах '}' олдсонгүй.")
		return -1
	return _open_to_close[line]


func _step_if_block(line: int, text: String, res: Dictionary) -> Dictionary:
	var p := _paren(text, "if")
	if not p.ok:
		return _fail(res, p.error)
	var t := _truth(p.inner)
	if not t.ok:
		return _fail(res, t.error)
	res.cond = t.truth
	if t.truth:
		res.enter = true   # блок (бие) нэг удаа ажиллана
		res.note = "(%s) үнэн → блок ажиллана" % p.inner
	else:
		var end := _block_end(line, res)
		if end < 0:
			return res
		pc = end + 1
		res.skipped = true
		res.note = "(%s) худал → блокийг алгасна" % p.inner
	return res


func _step_while(line: int, text: String, res: Dictionary) -> Dictionary:
	var p := _paren(text, "while")
	if not p.ok:
		return _fail(res, p.error)
	if p.rest != "{":
		return _fail(res, "while-ийн ард блок нээх '{' хэрэгтэй:  while (нөхцөл) {")
	var t := _truth(p.inner)
	if not t.ok:
		return _fail(res, t.error)
	res.cond = t.truth
	res.loop = line
	if t.truth:
		res.enter = true
		res.note = "(%s) үнэн → давтана" % p.inner
	else:
		var end := _block_end(line, res)
		if end < 0:
			return res
		pc = end + 1
		res.note = "(%s) худал → давталт дуусна" % p.inner
	return res


func _step_for(line: int, text: String, res: Dictionary) -> Dictionary:
	var p := _paren(text, "for")
	if not p.ok:
		return _fail(res, p.error)
	var parts: PackedStringArray = str(p.inner).split(";")
	if parts.size() != 3 or p.rest != "{":
		return _fail(res, "for-ийг ингэж бичнэ:  for (эхлэл; нөхцөл; алхам) {")
	var note := ""
	res.loop = line
	if not _for_back.get(line, false):
		# Анх орж ирэхэд: эхлэл (init) нэг л удаа.
		var init := parts[0].strip_edges()
		if init != "":
			res = _statement(init + ";", res)
			if not res.ok:
				return res
			note = res.note + ";  "
			if init.begins_with("int"):
				_for_var[line] = res.var
	_for_back[line] = false
	var cond := parts[1].strip_edges()
	var t := _truth(cond)
	if not t.ok:
		return _fail(res, t.error)
	res.cond = t.truth
	if t.truth:
		res.enter = true
		res.note = note + "(%s) үнэн → давтана" % cond
	else:
		var end := _block_end(line, res)
		if end < 0:
			return res
		pc = end + 1
		res.note = note + "(%s) худал → давталт дуусна" % cond
		# C++: for-ийн «int i» зөвхөн давталтын дотор амьдарна.
		if _for_var.has(line):
			vars.erase(_for_var[line])
			_for_var.erase(line)
	return res


## «}» мөр: while/for бол нөхцөл рүү буцна, do бол «} while (нөхцөл);» шалгана.
func _step_close(line: int, text: String, res: Dictionary) -> Dictionary:
	if not _close_to_open.has(line):
		return _fail(res, "Илүү '}' байна: нээгээгүй блокийг хааж болохгүй.")
	var o: int = _close_to_open[line]
	var ot := _text(o)
	res.loop = o
	if ot.begins_with("while"):
		pc = o
		res.jump = true
		res.note = "↑ буцаж дахин шалгана"
	elif ot.begins_with("for"):
		var p := _paren(ot, "for")
		var parts: PackedStringArray = str(p.inner).split(";")
		var upd := parts[2].strip_edges()
		if upd != "":
			res = _statement(upd + ";", res)
			if not res.ok:
				return res
		pc = o
		_for_back[o] = true
		res.jump = true
		res.note = res.note + ",  ↑ буцаж дахин шалгана"
	elif ot == "do {":
		var p := _paren(text, "while")
		if not text.begins_with("} while") or not p.ok or p.rest != ";":
			return _fail(res, "do-г ингэж хаана:  } while (нөхцөл);")
		var t := _truth(p.inner)
		if not t.ok:
			return _fail(res, t.error)
		res.cond = t.truth
		if t.truth:
			pc = o + 1
			res.enter = true
			res.jump = true
			res.note = "(%s) үнэн → дахин хийнэ" % p.inner
		else:
			res.note = "(%s) худал → давталт дуусна" % p.inner
	return res


func _step_if(text: String, res: Dictionary) -> Dictionary:
	var open := text.find("(")
	if open == -1 or text.substr(2, open - 2).strip_edges() != "":
		return _fail(res, "C++-д нөхцөл хаалтанд бичигдэнэ:  if (нөхцөл) ...")
	var close := _matching_paren(text, open)
	if close == -1:
		return _fail(res, "'if' мөрийн хаалт ')' хаагдаагүй байна.")
	var cond_text := text.substr(open + 1, close - open - 1).strip_edges()
	var stmt := text.substr(close + 1).strip_edges()
	var c := _eval(cond_text)
	if not c.ok:
		return _fail(res, c.error)
	var truth: bool
	if typeof(c.value) == TYPE_BOOL:
		truth = c.value
	elif typeof(c.value) == TYPE_INT:
		truth = c.value != 0   # C++: 0 бол худал, бусад тоо үнэн.
	else:
		return _fail(res, "'%s' нь үнэн/худал асуулт биш. a > 3 гэх мэт харьцуулалт ашигла." % cond_text)
	if not truth:
		res.skipped = true
		res.note = "(%s) худал → алгасна" % cond_text
		return res
	res = _statement(stmt, res)
	if res.ok:
		res.note = "(%s) үнэн → %s" % [cond_text, res.note]
	return res


func _matching_paren(text: String, open: int) -> int:
	var depth := 0
	for i in range(open, text.length()):
		if text[i] == "(":
			depth += 1
		elif text[i] == ")":
			depth -= 1
			if depth == 0:
				return i
	return -1


func _statement(stmt: String, res: Dictionary) -> Dictionary:
	if not stmt.ends_with(";"):
		return _fail(res, "C++-д мөр бүр ';' тэмдгээр төгсөнө. Энэ мөрөнд ';' дутуу байна.")
	stmt = stmt.trim_suffix(";").strip_edges()

	var decl_only := RegEx.create_from_string("^int\\s+([A-Za-z_][A-Za-z0-9_]*)$")
	var m := decl_only.search(stmt)
	if m != null:
		var dname := m.get_string(1)
		if vars.has(dname):
			return _fail(res, "'%s' аль хэдийн зарлагдсан. C++-д нэг хувьсагчийг хоёр удаа зарлаж болохгүй." % dname)
		vars[dname] = null
		res.var = dname
		res.note = "шинэ хайрцаг %s  (утга өгөөгүй)" % dname
		return res

	var assign := RegEx.create_from_string("^(int\\s+)?([A-Za-z_][A-Za-z0-9_]*)\\s*=\\s*([^=].*)$")
	m = assign.search(stmt)
	if m == null:
		return _fail(res, "Энэ мөрийг уншиж чадсангүй. Ингэж бич:  int нэр = утга;  эсвэл  нэр = утга;")
	var is_decl := m.get_string(1) != ""
	var var_name := m.get_string(2)
	var expr_text := m.get_string(3).strip_edges()
	if is_decl and vars.has(var_name):
		return _fail(res, "'%s' аль хэдийн зарлагдсан. C++-д нэг хувьсагчийг хоёр удаа зарлаж болохгүй." % var_name)
	if not is_decl and not vars.has(var_name):
		return _fail(res, "'%s' хувьсагч зарлагдаагүй байна. C++-д хувьсагчийг эхлээд 'int %s = ...;' гэж зарлах ёстой.\n(Жинхэнэ C++ хөрвүүлэгч ийм програмыг огт ажиллуулахгүй.)" % [var_name, var_name])
	var r := _eval(expr_text)
	if not r.ok:
		return _fail(res, r.error)
	if typeof(r.value) != TYPE_INT:
		return _fail(res, "'%s' хайрцаг зөвхөн бүхэл тоо (int) хадгална, гэтэл '%s' нь бүхэл тоо биш." % [var_name, expr_text])
	var old = vars.get(var_name, null)
	vars[var_name] = r.value
	res.var = var_name
	if is_decl:
		# Богино математик мөр: "шинэ: y = x / 4 = 7" эсвэл "шинэ: x = 29"
		if expr_text == str(r.value):
			res.note = "шинэ: %s = %d" % [var_name, r.value]
		else:
			res.note = "шинэ: %s = %s = %d" % [var_name, expr_text, r.value]
	else:
		# "a: 7 → 10"
		var old_text := "?" if old == null else str(old)
		res.note = "%s: %s → %d" % [var_name, old_text, r.value]
	return res


func _eval(expr_text: String) -> Dictionary:
	# C++ хөрвүүлэгч шиг: ашиглахаасаа өмнө хувьсагч бүр зарлагдсан, утгатай байх ёстой.
	var ident := RegEx.create_from_string("[A-Za-z_][A-Za-z0-9_]*")
	for m in ident.search_all(expr_text):
		var w := m.get_string()
		if w in KEYWORDS:
			continue
		if not vars.has(w):
			return {"ok": false, "error": "'%s' хувьсагч зарлагдаагүй байна. C++-д хувьсагчийг ашиглахаасаа өмнө зарлах ёстой.\n(Жинхэнэ C++ хөрвүүлэгч ийм програмыг огт ажиллуулахгүй.)" % w}
		if vars[w] == null:
			return {"ok": false, "error": "'%s' зарлагдсан ч утга өгөөгүй байна. C++-д ийм хувьсагчийг уншвал санамсаргүй «хог» утга гарч болно. Эхлээд утга өг." % w}
	var e := Expression.new()
	var names := PackedStringArray()
	var values: Array = []
	for k in vars:
		names.append(str(k))
		values.append(vars[k])
	if e.parse(expr_text, names) != OK:
		return {"ok": false, "error": "Уншиж чадсангүй: " + expr_text}
	var value = e.execute(values, null, false)
	if e.has_execute_failed():
		return {"ok": false, "error": "Энэ бодолт боломжгүй (тэг рүү хуваасан уу?)."}
	return {"ok": true, "value": value}


func _fail(res: Dictionary, msg: String) -> Dictionary:
	res.ok = false
	res.error = msg
	pc = lines.size()
	return res
