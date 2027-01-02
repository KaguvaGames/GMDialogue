// The self-test. datafiles/test/conformance.txt holds what Yarn Spinner's own compiler and runtime make of the same stories: tools/reference makes it.

function t_ok(_ok, _text) {
	with (obj_demo_test) {
		if (_ok) passed++;
		else {
			failed++;
			t_log("FAIL " + stage_name + ": " + _text);
		}
	}
	return _ok;
}

function t_is(_got, _want, _text) {
	var _ok = typeof(_got) == typeof(_want) || (is_numeric(_got) && is_numeric(_want) && is_bool(_got) == is_bool(_want));
	if (_ok) _ok = is_array(_want) ? array_equals(_got, _want) : _got == _want;
	return t_ok(_ok, $"{_text}: {string_replace_all(string(_got), "\n", "\\n")} instead of {string_replace_all(string(_want), "\n", "\\n")}");
}

function t_log(_text) {
	show_debug_message("[GMDialogue autotest] " + _text);
	with (obj_demo_test) lines += _text + "\n";
}

function t_post(_name, _body) {
	var _m = ds_map_create();
	_m[? "Content-Type"] = "text/plain";
	http_request("save?name=" + _name, "POST", _m, _body);
	ds_map_destroy(_m);
}

function t_read(_file) {
	var _b = buffer_load(_file), _text = buffer_read(_b, buffer_text);
	buffer_delete(_b);
	return string_split(_text, "\n");
}

/// The shaders of the demo's two scenes, and the story of the bridge with each of its endings
function t_scenes() {
	t_ok(shader_is_compiled(sh_stall), "sh_stall is compiled");
	t_ok(shader_is_compiled(sh_bridge), "sh_bridge is compiled");
	t_ok(shader_is_compiled(sh_bridge_glow), "sh_bridge_glow is compiled");
	var _s = dialogue_load("story/bridge.yarn"), _want = ["friend", "paid", "broken"], _e, i, k, _n = ["shot", "mood", "laugh", "carry", "toss", "aside", "dash", "night"];
	if (!t_ok(_s != undefined, "story/bridge.yarn is loaded")) return;
	for (i = 0; i < array_length(_n); i++) dialogue_on_command(_s, _n[i], function() { });
	for (i = 0; i < 3; i++) {
		dialogue_reset(_s);
		dialogue_start(_s, "Start");
		_e = dialogue_next(_s);
		for (k = 0; k < 40 && _e.type != DIALOGUE_OPTIONS; k++) _e = dialogue_next(_s);
		t_is(array_length(_e.options), 3, "the bridge: options");
		dialogue_choose(_s, i);
		_e = dialogue_next(_s);
		for (k = 0; k < 40 && _e.type != DIALOGUE_OPTIONS; k++) _e = dialogue_next(_s);
		t_is(dialogue_get(_s, "$ending"), _want[i], "the bridge: ending");
	}
}

// ------------------------------------------------------------------ the same as Yarn Spinner

/// The functions that the stories of the comparison call
function t_same_functions() {
	dialogue_function("assert", function(_ok) { return _ok; }, "bool", ["bool"]);
	dialogue_function("add_three_operands", function(_a, _b, _c) { return _a + _b + _c; }, "number", ["number", "number", "number"]);
	dialogue_function("set_objective_complete", function(_a) { return true; }, "bool", ["string"]);
	dialogue_function("is_objective_active", function(_a) { return true; }, "bool", ["string"]);
	dialogue_function("dummy_bool", function() { return true; }, "bool");
	dialogue_function("dummy_number", function() { return 1; }, "number");
	dialogue_function("dummy_string", function() { return "string"; }, "string");
	dialogue_function("shout", function(_a) { return string_upper(_a) + "!"; }, "string", ["string"]);
}

function t_same_start(_file) {
	var _r = { lines: t_read(_file), at: 0, count: 0, stories: 0, refused: 0, walks: 0, good: 0, bad: 0, shown: 0, compile_time: 0, play_time: 0, name: "" };
	_r.count = array_length(_r.lines);
	if (_r.lines[_r.count - 1] == "") _r.count--;
	t_same_functions();
	return _r;
}

function t_same_wrong(_r, _text) {
	_r.bad++;
	_r.shown++;
	if (_r.shown <= 6) t_log($"FAIL {_r.name}: {_text}");
}

/// The next story. True at the end
function t_same_next(_r) {
	if (_r.at >= _r.count) return true;
	var _text = "", _want = [], _notes = [], _line, _c, _first = true, _start = _r.at;
	_r.name = string_delete(_r.lines[_r.at], 1, 3);
	_r.at++;
	_r.stories++;
	_r.shown = 0;
	while (_r.at < _r.count) {
		_line = _r.lines[_r.at];
		_c = string_char_at(_line, 1);
		if (_c == "#" && string_copy(_line, 1, 3) == "## ") break;
		if (_c == "|") {
			_text += (_first ? "" : "\n") + string_replace_all(string_delete(_line, 1, 1), "\\r", "\r");
			_first = false;
		} else if (_c == "D") array_push(_notes, _line);
		else array_push(_want, _line);
		_r.at++;
	}
	try { t_same_story(_r, _text, _want, _notes); }
	catch (_e) { t_same_wrong(_r, is_struct(_e) ? string(variable_struct_exists(_e, "longMessage") ? _e.longMessage : _e) : string(_e)); }
	return _r.at >= _r.count;
}

function t_same_story(_r, _text, _want, _notes) {
	var _t = get_timer(), _s = dialogue_load_text(_text, _r.name), _mine = dialogue_problems(), i, j, _p, _found, _got = [], _line, _all = "";
	_r.compile_time += get_timer() - _t;
	for (i = 0; i < array_length(_mine); i++) _all += $" {_mine[i].code}:{_mine[i].line}";
	if (string_char_at(_want[0], 1) == "X") {
		_r.refused++;
		if (_s != undefined) {
			t_same_wrong(_r, "should be refused: " + (array_length(_notes) > 0 ? _notes[0] : _want[0]));
			return;
		}
		_found = array_length(_notes) == 0;
		for (i = 0; i < array_length(_notes) && !_found; i++) {
			_p = string_split(_notes[i], " ");
			if (_p[2] != "E") continue;
			for (j = 0; j < array_length(_mine); j++) if (_mine[j].kind == "error" && _mine[j].code == _p[1] && (string(_mine[j].line) == _p[3] || _p[3] == "0")) _found = true;
		}
		if (_found) _r.good++;
		else t_same_wrong(_r, $"refused for another reason:{_all} instead of {_notes[0]}");
		return;
	}
	if (_s == undefined) {
		t_same_wrong(_r, "refused: " + dialogue_error());
		return;
	}
	// the same warnings on the same lines
	for (i = 0; i < array_length(_notes); i++) {
		_p = string_split(_notes[i], " ");
		_found = false;
		for (j = 0; j < array_length(_mine); j++) if (_mine[j].code == _p[1] && string(_mine[j].line) == _p[3] && string_upper(string_char_at(_mine[j].kind, 1)) == _p[2]) _found = true;
		if (_found) _r.good++;
		else t_same_wrong(_r, $"no warning {_notes[i]}. Has{_all}");
	}
	for (j = 0; j < array_length(_mine); j++) {
		_found = false;
		for (i = 0; i < array_length(_notes); i++) if (string_pos(_mine[j].code + " ", _notes[i]) == 3 && string_split(_notes[i], " ")[3] == string(_mine[j].line)) _found = true;
		if (!_found) t_same_wrong(_r, $"a warning too many: {_mine[j].code} line {_mine[j].line} {_mine[j].message}");
	}
	_t = get_timer();
	t_same_dump(_s, _got);
	t_same_walks(_r, _s, _got, _text);
	_r.play_time += get_timer() - _t;
	t_same_compare(_r, _got, _want);
}

function t_same_compare(_r, _got, _want) {
	var i, _n = array_length(_want), _m = array_length(_got), _a, _b, _missed = 0;
	for (i = 0; i < max(_n, _m); i++) {
		_a = i < _n ? _want[i] : "(nothing)";
		_b = i < _m ? _got[i] : "(nothing)";
		if (_a == _b || t_same_enough(_a, _b)) {
			_r.good++;
			continue;
		}
		t_same_wrong(_r, $"line {i}\n   theirs {_a}\n   GMDialogue {_b}");
		_missed++;
		if (_missed > 3) {
			_r.bad += max(_n, _m) - i - 1;    // the rest is out of step
			return;
		}
	}
}

/// Positions of markup: theirs are in halves of characters outside the usual 65536, GameMaker's in whole ones. And a number that only their parser needs
function t_same_enough(_a, _b) {
	if (string_pos("\t", _a) == 0) return false;
	var _p, i;
	while (true) {
		i = string_pos(" _internalIncrementingProperty=I", _a);
		if (i == 0) break;
		_p = i + 32;
		while (_p <= string_length(_a) && string_digits(string_char_at(_a, _p)) != "") _p++;
		_a = string_delete(_a, i, _p - i);
	}
	if (_a == _b) return true;
	// the positions, counted the way of GameMaker
	var _w = string_split(_a, "\t"), _t, k, _at, _end, _o = 2, _v;
	_t = _w[1];
	for (i = _o; i < array_length(_w); i++) {
		_p = string_split(_w[i], " ");
		_at = real(_p[1]);
		_end = _at + real(_p[2]);
		_v = 0;
		for (k = 1; k <= string_length(_t); k++) {
			if (_v == _at) _p[1] = string(k - 1);
			_v += string_ord_at(_t, k) > 65535 ? 2 : 1;
			if (_v == _end) _p[2] = string(k - real(_p[1]));
		}
		_w[i] = string_join_ext(" ", _p);
	}
	return string_join_ext("\t", _w) == _b;
}

function t_same_value(_v) { return is_string(_v) ? "S" + __dialogue_escape(_v) : (is_bool(_v) ? "B" + (_v ? "1" : "0") : "N" + __dialogue_number_text(_v)); }

function t_same_sorted(_names) {
	var _r = __dialogue_copy_array(_names);
	array_sort(_r, function(_a, _b) {
		var i, _n = min(string_length(_a), string_length(_b)), _x, _y;
		for (i = 1; i <= _n; i++) {
			_x = string_ord_at(_a, i);
			_y = string_ord_at(_b, i);
			if (_x != _y) return _x - _y;
		}
		return string_length(_a) - string_length(_b);
	});
	return _r;
}

function t_same_dump(_s, _out) {
	var _p = _s.program, _n = t_same_sorted(_p.initial_names), i, j, k, _l, _i, _t, _c;
	for (i = 0; i < array_length(_n); i++) array_push(_out, "V " + _n[i] + " " + t_same_value(_p.initial[$ __DIALOGUE_KEY + _n[i]]));
	for (i = 0; i < array_length(_p.ids); i++) {
		_l = _p.strings[$ __DIALOGUE_KEY + _p.ids[i]];
		_t = "";
		for (j = 0; j < array_length(_l.tags); j++) _t += (j > 0 ? " " : "") + _l.tags[j];
		array_push(_out, "S " + _p.ids[i] + "\t" + (_l.text == undefined ? "~" : __dialogue_escape(_l.text)) + "\t" + _l.node + "\t" + string(_l.line) + "\t" + (_l.implicit ? "1" : "0") + "\t" + (_l.shadow == "" ? "~" : _l.shadow) + "\t" + _t);
	}
	_n = t_same_sorted(_p.names);
	for (i = 0; i < array_length(_n); i++) {
		_l = _p.nodes[$ __DIALOGUE_KEY + _n[i]];
		array_push(_out, "@ " + _n[i]);
		for (j = 0; j < array_length(_l.heads); j++) array_push(_out, "H " + _l.heads[j][0] + "\t" + __dialogue_escape(_l.heads[j][1]));
		for (j = 0; j < array_length(_l.code); j++) {
			_i = _l.code[j];
			_c = _i[0];
			_t = "I " + global.__dialogue_op_names[_c];
			if (_c == __DIALOGUE_OP.COMMAND) _t += " " + string(_i[2]) + " " + __dialogue_escape(_i[1]);
			else if (_c == __DIALOGUE_OP.STRING) _t += " " + __dialogue_escape(_i[1]);
			else if (_c == __DIALOGUE_OP.NUMBER) _t += " " + __dialogue_number_text(_i[1]);
			else for (k = 1; k < array_length(_i); k++) _t += " " + (is_string(_i[k]) ? _i[k] : string(real(_i[k])));
			array_push(_out, _t);
		}
	}
}

function t_same_mark(_e) {
	var _t = __dialogue_escape(_e.text), i, j, _a, _v;
	for (i = 0; i < array_length(_e.attributes); i++) {
		_a = _e.attributes[i];
		_t += "\t" + _a.name + " " + string(_a.position) + " " + string(_a.length);
		for (j = 0; j < array_length(_a.properties); j++) {
			_v = _a.properties[j].value;
			_t += " " + _a.properties[j].key + "=" + (is_string(_v) ? "S" : (is_bool(_v) ? "B" : (frac(_v) == 0 ? "I" : "F"))) + string_replace_all(__dialogue_escape(__dialogue_to_text(_v)), " ", "\\s");
		}
	}
	return _t;
}

function t_same_walks(_r, _story, _out, _text) {
	if (string_pos("random", _text) > 0 || string_pos("dice(", _text) > 0) return;
	var _rules = [["first", DIALOGUE_PICK_FIRST], ["best", DIALOGUE_PICK_BEST], ["least", DIALOGUE_PICK_FRESH]], _seen = {}, i, _nodes = t_same_sorted(dialogue_nodes(_story)), j, k, _seed, _s, _log, _names = t_same_sorted(_story.program.initial_names), _v, _body, _end, _round, _w;
	for (i = 0; i < 3; i++) for (j = 0; j < min(12, array_length(_nodes)); j++) for (_seed = 0; _seed < 5; _seed++) {
		_s = dialogue_copy(_story);
		_log = [];
		_w = { log: _log, steps: 0, turn: 0, seed: _seed };
		dialogue_set_picking(_s, _rules[i][1]);
		dialogue_on_node(_s, method(_w, function(_name) {
			array_push(log, "N " + _name);
			steps++;
			if (steps > 400) throw "enough";
		}), method(_w, function(_name) { array_push(log, "n " + _name); }));
		_end = "";
		for (_round = 0; _round < 3 && _end == ""; _round++) {
			array_push(_log, "=G " + _nodes[j]);
			try { _end = t_same_walk(_s, _nodes[j], _w); }
			catch (_e) {
				if (_e != "enough") throw _e;
				_end = "E enough";
			}
		}
		if (_end != "") array_push(_log, _end);
		for (k = 0; k < array_length(_names); k++) {
			_v = dialogue_get(_s, _names[k]);
			if (_v != undefined) array_push(_log, "v " + _names[k] + " " + t_same_value(_v));
		}
		_body = string_join_ext("\n", _log);
		_v = __DIALOGUE_KEY + md5_string_utf8(_body);
		if (_seen[$ _v] != undefined) continue;
		_seen[$ _v] = true;
		_r.walks++;
		array_push(_out, "=W " + _rules[i][0]);
		for (k = 0; k < array_length(_log); k++) array_push(_out, _log[k]);
	}
}

/// One conversation, with the options chosen by a fixed rule
function t_same_walk(_s, _node, _w) {
	var _e, _open, i, _log = _w.log;
	if (!dialogue_start(_s, _node)) return "E error";
	while (true) {
		_e = dialogue_next(_s);
		if (_e.type == DIALOGUE_ERROR) return "E error";
		if (_e.type == DIALOGUE_END) {
			array_push(_log, ".");
			return "";
		}
		_w.steps++;
		if (_e.type == DIALOGUE_OPTIONS) {
			if (_w.steps > 400) return "E enough";
			_open = [];
			for (i = 0; i < array_length(_e.options); i++) {
				array_push(_log, "O " + (_e.options[i].available ? "1" : "0") + " " + _e.options[i].id + "\t" + t_same_mark(_e.options[i]));
				if (_e.options[i].available) array_push(_open, i);
			}
			i = array_length(_open) == 0 ? -1 : _open[(_w.seed + _w.turn * (_w.seed + 1)) mod array_length(_open)];
			_w.turn++;
			array_push(_log, "=P " + string(i));
			dialogue_choose(_s, i);
			continue;
		}
		if (_e.type == DIALOGUE_LINE) array_push(_log, "L " + _e.id + "\t" + t_same_mark(_e));
		else array_push(_log, "C " + __dialogue_escape(_e.text));
		if (_w.steps > 400) return "E enough";
	}
}

// ------------------------------------------------------------------ everything else

/// A story from the lines of its only node
function t_story(_body) { return dialogue_load_text("title: Start\n---\n" + _body + "\n===\n"); }

/// All lines up to the end or the first options, one after the other with | between
function t_tell(_s) {
	var _r = "", _e;
	repeat (200) {
		_e = dialogue_next(_s);
		if (_e.type == DIALOGUE_LINE) _r += _e.text + "|";
		else if (_e.type == DIALOGUE_COMMAND) _r += "<" + _e.text + ">|";
		else return _r + (_e.type == DIALOGUE_ERROR ? "ERROR" : "");
	}
	return _r;
}

function t_texts() {
	t_is(__dialogue_crc("123456789"), "2639f4cb", "checksum");
	t_is(__dialogue_crc(""), "00000000", "checksum of nothing");
	t_ok(is_bool(bool(1)), "bool() gives a bool");
	t_ok(!is_bool(1), "a number is no bool");
	var _n = [0, "0", 1, "1", -1.5, "-1.5", 0.1, "0.1", 1 / 3, "0.33333334", 1000000000000, "1E+12", 123456789, "123456790", 0.00001, "1E-05", 16777217, "16777216", 0.0001, "0.0001", 99999.9, "99999.9", 3.4 * power(10, 38), "3.4E+38", power(10, -40), "1E-40"], i;
	for (i = 0; i < array_length(_n); i += 2) t_is(__dialogue_number_text(__dialogue_f32(_n[i])), _n[i + 1], "number");
	t_is(__dialogue_number_text(infinity), "Infinity", "infinite");
	t_is(__dialogue_number_text(NaN), "NaN", "no number");
	t_is(__dialogue_parse_number(" 12.5 "), 12.5, "read a number");
	t_is(__dialogue_parse_number("1e3"), 1000, "read 1e3");
	t_is(__dialogue_parse_number("-0.25"), -0.25, "read a negative number");
	t_is(__dialogue_parse_number("abc"), undefined, "read no number");
	t_is(__dialogue_parse_number(""), undefined, "read nothing");
	t_is(__dialogue_parse_number("1e"), undefined, "read half a number");
	t_is(__dialogue_unescape(__dialogue_escape("a\\n\n\tb\\")), "a\\n\n\tb\\", "escape and back");
	var _c = __dialogue_codes("aé日😀");
	t_is(_c, [97, 233, 26085, 128512], "characters");
	var _b = __dialogue_bytes("aé日😀");
	t_is(_b.size, 10, "bytes");
	t_is(__dialogue_piece(_b.b, 1, 3), "é", "a piece");
	buffer_delete(_b.b);
}

function t_markups() {
	var _l = t_read("test/markup.txt"), i, _in, _want, _m, _got;
	for (i = 0; i + 1 < array_length(_l); i += 2) {
		_in = string_replace_all(string_split(_l[i], "\t", false, 1)[1], "\\n", "\n");
		_want = string_delete(_l[i + 1], 1, 1);
		_m = dialogue_markup(_in);
		_got = t_same_mark(_m);
		if (string_char_at(_want, 1) == "X") t_ok(_m.error != "", "should be wrong: " + _in);
		else if (string_char_at(_want, 1) == "!") {
			_want = string_split(_want, "\t", false, 1)[1];
			t_ok(_m.error != "" && _got == _want, $"should be wrong: {_in}: {_got} instead of {_want}");
		} else t_ok(_m.error == "" && (_got == _want || t_same_enough(_want, _got)), $"{_in}: {_got} instead of {_want} {_m.error}");
	}
	_m = dialogue_markup("[a x=1 Big=\"yes\"]hey[/a] 😀 [b]you[/b]");
	t_is(dialogue_property(_m.attributes[0], "x"), 1, "property");
	t_is(dialogue_property(_m.attributes[0], "big"), "yes", "property in other letters");
	t_is(dialogue_property(_m.attributes[0], "nothing", 7), 7, "property that isn't there");
	// letter by letter: in browsers GameMaker's string_copy skips a letter when an emoji comes before it
	_got = "";
	for (var _i = 1; _i <= _m.attributes[1].length; _i++) _got += string_char_at(_m.text, _m.attributes[1].position + _i);
	t_is(_got, "you", "the text of an attribute after an emoji");
	t_is(array_length(dialogue_attributes_at(_m, 1)), 1, "attributes at 1");
	t_is(array_length(dialogue_attributes_at(_m, 4)), 0, "attributes at 4");
}

function t_plurals() {
	var _l = t_read("test/plurals.txt"), _n = string_split(_l[0], " "), i, j, _p, _got, _forms = { Z: "ZERO" }, _t;
	for (i = 1; i < array_length(_l); i++) {
		if (_l[i] == "") continue;
		_p = string_split(_l[i], " ");
		_got = "";
		for (j = 0; j < array_length(_n); j++) {
			_t = __dialogue_plural(_p[0], __dialogue_f32(real(_n[j])), _p[1] == "o");
			_got += _t == "OTHER" ? "R" : string_char_at(_t, 1);
		}
		t_is(_got, _p[2], "plurals of " + _p[0] + " " + _p[1]);
	}
	t_is(dialogue_markup("[plural value=3 one=\"% chat\" other=\"% chats\" /]", "fr").text, "3 chats", "French has a form that nobody writes: other is taken");
}

/// The same story from its .yarn file and from what Yarn Spinner's compiler made of it
function t_compiled() {
	var _a = dialogue_load("test/all.yarn"), _b = dialogue_load("test/all.yarnc"), _x = [], _y = [], i, _csv;
	if (!t_ok(_a != undefined, "all.yarn " + dialogue_error()) || !t_ok(_b != undefined, "all.yarnc " + dialogue_error())) return;
	t_is(dialogue_add_texts(_b, __dialogue_file_text("test/all_lines.csv")), array_length(_a.program.ids), "texts");
	t_ok(dialogue_add_texts(_b, __dialogue_file_text("test/all_metadata.csv")) > 0, "tags");
	t_same_dump(_a, _x);
	t_same_dump(_b, _y);
	t_is(array_length(_x), array_length(_y), "as long");
	for (i = 0; i < min(array_length(_x), array_length(_y)); i++) {
		if (string_char_at(_x[i], 1) == "S") {    // the table says nothing about how a line got its name
			var _p = string_split(_x[i], "\t"), _q = string_split(_y[i], "\t");
			t_is(_q[0] + _q[1] + _q[2] + _q[3] + _q[6], _p[0] + _p[1] + _p[2] + _p[3] + _p[6], "line " + string(i));
		} else t_is(_y[i], _x[i], "line " + string(i));
	}
	t_is(string_replace_all(dialogue_texts_csv(_a), "\r", ""), string_replace_all(__dialogue_file_text("test/all_lines.csv"), "\r", ""), "the table for translators");
	t_is(dialogue_nodes(_a), ["Start", "Side", dialogue_nodes(_a)[2], "Group.gold", "End", "Group"], "nodes");
	t_is(dialogue_header(_a, "Start", "mood"), "calm", "header");
	t_is(dialogue_header(_a, "Start", "other"), "", "no header");
	t_ok(dialogue_has_node(_a, "Group") && !dialogue_has_node(_a, "$rich") && !dialogue_has_node(_a, "x"), "has a node");
	i = dialogue_where(_a, "line:l2");
	t_is([i.file, i.line, i.node], ["all.yarn", 17, "Start"], "where a line is");
	t_is(dialogue_where(_a, "line:x"), undefined, "where no line is");
	t_is(array_length(dialogue_lines_of(_a, "Start")), array_length(_a.program.ids) - 4, "lines of a node");
	_csv = buffer_create(10, buffer_fixed, 1);
	t_is(dialogue_load_buffer(_csv), undefined, "an empty buffer");
	buffer_delete(_csv);
}

function t_functions() {
	var _s, _e, _said = { log: "" };
	t_ok(dialogue_function("double", function(_x) { return _x * 2; }, "number", ["number"]), "a function " + dialogue_error());
	t_ok(dialogue_function("has", function(_x) { return _x == "rope"; }, "bool", ["string"]), "another");
	t_ok(dialogue_function("any", function(_x) { return string(_x); }, "string", ["any"]), "one for all");
	t_ok(!dialogue_function("dice", function(_x) { return 1; }, "number", ["number"]), "a name that is taken");
	t_ok(!dialogue_function("bad", function(_x) { return 1; }, "real", ["number"]), "a type that isn't one");
	t_ok(!dialogue_function("bad", function(_x) { return 1; }, "number", ["real"]), "an argument that isn't one");
	t_ok(!dialogue_function("bad", "x", "number"), "no function");
	_s = t_story("{double(4)} {has(\"rope\")} {has(\"x\")} {any(5)}\n<<shake 5 \"a b\">>\n<<wait 2>>\n<<fade>>\nend");
	dialogue_start(_s);
	dialogue_on_command(_s, "shake", method(_said, function(_a, _b) { log += _a + "," + _b; }));
	dialogue_on_command(_s, "wait", method(_said, function(_a) {
		log += "w" + _a;
		return DIALOGUE_WAIT;
	}));
	t_is(dialogue_next(_s).text, "8 True False 5", "functions");
	_e = dialogue_next(_s);
	t_is(_said.log, "5,a bw2", "commands");
	t_is(_e.type + _e.name + _e.args[0], "commandwait2", "a command that waits");
	_e = dialogue_next(_s);
	t_is(_e.name, "fade", "a command without a function");
	t_is(dialogue_next(_s).text, "end", "on");
	t_is(dialogue_next(_s).type, DIALOGUE_END, "over");
	t_is(dialogue_next(_s).type, DIALOGUE_END, "still over");
	t_ok(!dialogue_is_running(_s), "not running");
	// a function that gives nothing
	dialogue_function("nothing", function() { }, "number");
	_s = t_story("{nothing()}");
	dialogue_start(_s);
	_e = dialogue_next(_s);
	t_is(_e.type, DIALOGUE_ERROR, "a function that gives nothing");
	t_ok(string_pos("nothing()", _e.text) > 0, _e.text);
	// markers of the game
	_s = t_story("a [shout]hey[/shout] [b]x[/b]");
	dialogue_on_marker(_s, "shout", function(_a, _text, _language) { return string_upper(_text) + "!!"; });
	dialogue_start(_s);
	_e = dialogue_next(_s);
	t_is(_e.text, "a HEY!! x", "a marker of the game");
	t_is(_e.attributes[0].position, 8, "what comes after it");
	// a character
	_s = t_story("Mae: Hello [b]you[/b]");
	dialogue_start(_s);
	_e = dialogue_next(_s);
	t_is(_e.character, "Mae", "character");
	t_is(_e.words, "Hello you", "words");
	// events of nodes
	_s = t_story("a\n<<jump Two>>\n===\ntitle: Two\n---\nb");
	_said.log = "";
	dialogue_on_node(_s, method(_said, function(_n) { log += "+" + _n; }), method(_said, function(_n) { log += "-" + _n; }));
	dialogue_start(_s);
	t_is(dialogue_current_node(_s), "Start", "node");
	t_is(t_tell(_s), "a|b|", "both nodes");
	t_is(_said.log, "+Start-Start+Two-Two", "events of nodes");
	// a mistake in the game's function isn't hidden
	_s = t_story("<<boom>>");
	dialogue_on_command(_s, "boom", function() { throw "mine"; });
	dialogue_start(_s);
	var _got = "";
	try { dialogue_next(_s); } catch (_x) { _got = _x; }
	t_is(_got, "mine", "a mistake of the game");
}

function t_variables() {
	var _s = t_story("<<declare $n = 5>>\n<<declare $t = \"a\">>\n<<declare $b = false>>\n<<declare $more = $n + 1>>\n{$n} {$t} {$b} {$more}\n<<set $n = 9>>\n-> x\n-> y"), _said = { log: "" }, _e;
	t_is(dialogue_get(_s, "$n"), 5, "first value");
	t_is(dialogue_get(_s, "$b"), bool(false), "a bool");
	t_is(dialogue_get(_s, "$more"), 6, "a smart one");
	t_is(dialogue_get(_s, "$x"), undefined, "none");
	t_is(dialogue_get(_s, "$x", 3), 3, "none, with another value");
	t_ok(dialogue_set(_s, "$n", 7), "set");
	t_ok(dialogue_set(_s, "$b", 1), "set a bool with 1");
	t_is(dialogue_get(_s, "$b"), bool(true), "it is a bool");
	t_ok(!dialogue_set(_s, "$n", "x"), "the wrong type");
	t_ok(!dialogue_set(_s, "$more", 1), "a smart one can't be set");
	t_ok(!dialogue_set(_s, "n", 1), "no $");
	t_ok(!dialogue_set(_s, "$n", undefined), "undefined");
	t_ok(!dialogue_set(_s, "$n", [1]), "an array");
	dialogue_on_variable(_s, "$n", method(_said, function(_n, _v) { log += _n + string(_v); }));
	dialogue_start(_s);
	t_is(dialogue_next(_s).text, "7 a True 8", "in the story");
	_e = dialogue_next(_s);
	t_is(_said.log, "$n9", "watched");
	t_is(array_length(_e.options), 2, "options");
	t_is(dialogue_next(_s).options[1].text, "y", "the same options again");
	t_ok(!dialogue_choose(_s, 2) && !dialogue_choose(_s, -2) && !dialogue_choose(_s, 0.5) && !dialogue_choose(_s, "a") && !dialogue_choose(_s, undefined), "no such option");
	t_ok(dialogue_choose(_s, 1), "choose");
	t_ok(!dialogue_choose(_s, 1), "choose twice");
	t_is(dialogue_variables(_s), ["$b", "$more", "$n", "$t"], "names");
	dialogue_reset(_s);
	t_is(dialogue_get(_s, "$n"), 5, "reset");
	var _a = dialogue_copy(_s);
	dialogue_set(_a, "$n", 1);
	t_is(dialogue_get(_s, "$n"), 5, "a copy has its own variables");
}

function t_groups() {
	var _s = dialogue_load_text("title: G\nsubtitle: a\nwhen: $x > 1\nwhen: once\n---\nA\n===\ntitle: G\nsubtitle: b\nwhen: always\n---\nB\n===\ntitle: P\nwhen: $x > 1\n---\nP\n===\ntitle: V\ntracking: always\n---\n<<declare $x = 0>>\nV\n===\n"), _c, _seen = {}, i;
	t_ok(_s != undefined, dialogue_error());
	t_ok(dialogue_has_content(_s, "G"), "G has something");
	t_ok(!dialogue_has_content(_s, "P"), "P has nothing");
	t_ok(dialogue_has_content(_s, "V") && !dialogue_has_content(_s, "nobody"), "a node, and none");
	_c = dialogue_candidates(_s, "G");
	t_is([array_length(_c), _c[0].id, _c[0].failed, _c[0].complexity, _c[1].failed], [2, "G.a", 1, 2, 0], "candidates");
	dialogue_start(_s, "G");
	t_is(t_tell(_s), "B|", "only B can");
	dialogue_set(_s, "$x", 2);
	t_ok(dialogue_has_content(_s, "P"), "P has something now");
	dialogue_set_picking(_s, DIALOGUE_PICK_BEST);
	dialogue_start(_s, "G");
	t_is(t_tell(_s), "A|", "A is better");
	dialogue_start(_s, "G");
	t_is(t_tell(_s), "B|", "A only once");
	dialogue_set_picking(_s, function(_list) { return array_length(_list) - 1; });
	dialogue_start(_s, "G");
	t_is(t_tell(_s), "B|", "a rule of the game");
	dialogue_set_picking(_s, function(_list) { return -1; });
	dialogue_start(_s, "G");
	t_is(t_tell(_s), "", "none");
	t_ok(!dialogue_set_picking(_s, 9) && !dialogue_set_picking(_s, "x"), "no rule");
	t_is(dialogue_visits(_s, "V"), 0, "never");
	dialogue_start(_s, "V");
	t_tell(_s);
	t_is(dialogue_visits(_s, "V"), 1, "once");
	// by chance: every line comes before one comes again
	_s = t_story("=> a\n=> b\n=> c\n=> d");
	for (i = 0; i < 40; i++) {
		dialogue_start(_s);
		_c = t_tell(_s);
		_seen[$ _c] = (_seen[$ _c] ?? 0) + 1;
	}
	t_is([_seen[$ "a|"], _seen[$ "b|"], _seen[$ "c|"], _seen[$ "d|"]], [10, 10, 10, 10], "fair");
}

function t_languages() {
	var _s = t_story("Mae: Hello {5} #line:h\n-> Yes #line:y\n-> No #line:n"), _e;
	dialogue_start(_s);
	t_is(dialogue_next(_s).words, "Hello 5", "English");
	t_is(dialogue_set_texts(_s, "de", "id,text\nline:h,\"Mae: Hallo, {0} [plural value={0} one=Taler other=\"\"Taler, viele\"\" /]\"\r\nline:y,Ja\n"), 2, "two texts");
	_e = dialogue_current(_s);
	t_is(_e.words, "Hallo, 5 Taler, viele", "German, the same line");
	_e = dialogue_next(_s);
	t_is(_e.options[0].text + _e.options[1].text, "JaNo", "what isn't there stays");
	t_is(dialogue_text(_s, "line:y"), "Ja", "a text by its id");
	t_is(dialogue_text(_s, "line:x"), "", "no such text");
	dialogue_set_texts(_s, "en");
	t_is(dialogue_current(_s).options[0].text, "Yes", "back");
	var _r = __dialogue_csv("a,b\n\"x\"\"y\n,z\",\n1,2,3\n");
	t_is(_r[0][$ "$a"], "x\"y\n,z", "a quoted field");
	t_is(_r[0][$ "$b"], "", "an empty field");
	t_is(_r[1][$ "$b"], "2", "more fields than names");
	t_is(array_length(__dialogue_csv("")), 0, "nothing");
}

function t_saves() {
	var _text = "title: Start\n---\n<<declare $n = 0.1>>\n<<declare $s = \"\\\"x\\\"\">>\n<<set $n += 0.2>>\nStart {$n}\n<<detour Side>>\nafter {$n}\n-> a {1 + 1}\n    A\n-> b <<if false>>\n    B\n-> c\n    C\nend\n===\ntitle: Side\n---\nside one\nside two\n===\n";
	var _s = dialogue_load_text(_text), _t = dialogue_load_text(_text), _at, i, _mine, _theirs, _saved;
	// at every place: the same as without saving
	for (_at = 0; _at < 7; _at++) {
		dialogue_reset(_s);
		dialogue_start(_s);
		repeat (_at) if (dialogue_next(_s).type == DIALOGUE_OPTIONS) dialogue_choose(_s, 2);
		_saved = dialogue_save(_s);
		if (!t_ok(dialogue_restore(_t, _saved), "restore " + dialogue_error())) continue;
		t_is(json_stringify(dialogue_current(_t)), json_stringify(dialogue_current(_s)), "the same thing at " + string(_at));
		t_ok(!dialogue_has_moved(_t), "not moved");
		_mine = t_tell(_s);
		_theirs = t_tell(_t);
		t_is(_theirs, _mine, "goes on at " + string(_at));
		if (dialogue_is_choosing(_s)) {
			t_ok(dialogue_is_choosing(_t), "choosing");
			dialogue_choose(_s, 0);
			dialogue_choose(_t, 0);
			t_is(t_tell(_t), t_tell(_s), "after the options");
		}
		t_is(dialogue_get(_t, "$n"), dialogue_get(_s, "$n"), "a number");
	}
	// the writer changed the node
	dialogue_reset(_s);
	dialogue_start(_s);
	dialogue_next(_s);
	_saved = dialogue_save(_s);
	_t = dialogue_load_text(string_replace(_text, "Start {$n}", "Start\nNew {$n}"));
	t_ok(dialogue_restore(_t, _saved), "restore in a changed story");
	t_ok(dialogue_has_moved(_t), "moved");
	t_is(string_copy(t_tell(_t), 1, 10), "Start|New ", "the node begins again");
	_t = dialogue_load_text("title: Other\n---\nx\n===\n");
	t_ok(!dialogue_restore(_t, _saved), "the node is gone");
	t_ok(string_pos("Start", dialogue_error()) > 0, dialogue_error());
	var _bad = ["", "x", "{}", "[]", "{\"gmdialogue\":2}", "{\"gmdialogue\":1}", string_copy(_saved, 1, 40)];
	for (i = 0; i < array_length(_bad); i++) t_ok(!dialogue_restore(_s, _bad[i]) && dialogue_error() != "", "a bad save " + _bad[i]);
	t_ok(!dialogue_restore(_s, undefined), "no save");
	t_is(dialogue_current(_s).text, "Start 0.3", "a bad save changes nothing");
}

/// What a game can do wrong
function t_wrong() {
	var _s, _e, _p;
	t_is(dialogue_load("nowhere.yarn"), undefined, "no file");
	t_ok(string_pos("nowhere.yarn", dialogue_error()) > 0, dialogue_error());
	t_is(dialogue_load("nowhere.yarnc"), undefined, "no compiled file");
	t_is(dialogue_load([]), undefined, "no files");
	_s = t_story("<<if $a>>\nx");
	t_is(_s, undefined, "a story with a mistake");
	_p = dialogue_problems();
	t_ok(array_length(_p) > 0 && _p[0].line > 0 && _p[0].file == "story.yarn" && _p[0].kind == "error", "problems");
	t_ok(!dialogue_start(undefined) && dialogue_next(undefined).type == DIALOGUE_ERROR && !dialogue_choose(undefined, 0) && dialogue_save(undefined) == "" && !dialogue_restore(undefined, "") && dialogue_get(undefined, "$a") == undefined
		&& !dialogue_set(undefined, "$a", 1) && array_length(dialogue_nodes(undefined)) == 0 && dialogue_visits(undefined, "a") == 0 && !dialogue_has_content(undefined, "a"), "no story");
	dialogue_stop(undefined);
	dialogue_reset(undefined);
	dialogue_on_node(undefined, undefined);
	dialogue_on_command(undefined, "a", undefined);
	_s = t_story("a\nb");
	t_ok(!dialogue_start(_s, "Nobody"), "no node");
	t_ok(string_pos("Nobody", dialogue_error()) > 0, dialogue_error());
	t_is(dialogue_next(_s).type, DIALOGUE_END, "nothing began");
	t_ok(!dialogue_choose(_s, 0), "nothing to choose");
	dialogue_start(_s);
	dialogue_next(_s);
	dialogue_stop(_s);
	t_is(dialogue_next(_s).type, DIALOGUE_END, "stopped");
	_s = t_story("a\n<<jump {\"No\" + \"body\"}>>");
	dialogue_start(_s);
	t_is(t_tell(_s), "a|ERROR", "a jump to nowhere");
	_s = t_story("<<jump Start>>");
	dialogue_start(_s);
	_e = dialogue_next(_s);
	t_is(_e.type, DIALOGUE_ERROR, "round and round");
	t_ok(string_pos("circles", _e.text) > 0, _e.text);
	_s = t_story("<<declare $a = $b + 1>>\n<<declare $b = $a + 1>>\n{$a}");
	t_is(_s, undefined, "smart variables in a circle");
	t_ok(string_pos("YS0045", dialogue_error()) > 0, dialogue_error());
	t_deep();
	_s = t_story("<<call>>");
	dialogue_on_command(_s, "call", method({ s: _s }, function() {
		t_is(dialogue_next(s).type, DIALOGUE_ERROR, "dialogue_next inside a command");
		t_ok(!dialogue_start(s), "dialogue_start inside a command");
	}));
	dialogue_start(_s);
	t_is(dialogue_next(_s).type, DIALOGUE_END, "and it goes on");
}

/// A story whose smart variables read each other, 58 deep. Our compiler copies them into each other, but a compiled file may hold them so
function t_deep_story(_first) {
	var _more = $"<<declare $a0 = {_first} + 1>>\n", i, _s, _n;
	for (i = 1; i < 58; i++) _more += $"<<declare $a{i} = $a{i - 1} + 1>>\n";
	_s = t_story(_more + "{$a57}");
	_n = _s.program.nodes;
	for (i = 1; i < 58; i++) _n[$ __DIALOGUE_KEY + $"$a{i}"].code = [[__DIALOGUE_OP.GET, $"$a{i - 1}"]];
	_n[$ __DIALOGUE_KEY + "Start"].code = [[__DIALOGUE_OP.GET, "$a57"], [__DIALOGUE_OP.POP]];
	return _s;
}

/// Errors from many smart variables deep: thrown through all of them, they end the game on Android and Apple
function t_deep() {
	var _s, _e;
	dialogue_function("nothing", function() { }, "number");
	_s = t_deep_story("1");
	t_is(dialogue_get(_s, "$a57"), 2, "58 smart variables, one inside the other " + dialogue_error());
	repeat (3) {
		_s = t_deep_story("nothing()");
		dialogue_start(_s);
		_e = dialogue_next(_s);
		t_is(_e.type, DIALOGUE_ERROR, "an error from 58 deep");
		t_ok(string_pos("nothing", _e[$ "text"]) > 0, "its reason: " + string(_e[$ "text"]));
		t_is(dialogue_get(_s, "$a57", "none"), "none", "the same, read by the game");
		t_ok(string_pos("nothing", dialogue_error()) > 0, "its reason: " + dialogue_error());
	}
	// only a damaged file has them in a circle
	_s = t_deep_story("1");
	_s.program.nodes[$ __DIALOGUE_KEY + "$a1"].code = [[__DIALOGUE_OP.GET, "$a57"]];
	repeat (3) {
		t_is(dialogue_get(_s, "$a57", "none"), "none", "a circle");
		t_ok(string_pos("without end", dialogue_error()) > 0, "its reason: " + dialogue_error());
	}
	t_is(_s.depth, 0, "back at the top");
}

/// Damaged files: an answer, never a crash or a hang
function t_broken() {
	var _text = __dialogue_file_text("test/all.yarn"), i, _s, _b = buffer_load("test/all.yarnc"), _n = buffer_get_size(_b), _c, _bad = 0, _t = "", _signs = "<>{}[]#$\"\\/=-:\n\t ", _at, k;
	var _many = demo_switch("fuzz") == "" ? 60 : real(demo_switch("fuzz"));    // GMDIALOGUE_FUZZ=5000: a long search for what could still crash
	random_set_seed(7);
	for (i = 0; i < _many; i++) {
		_t = _text;
		repeat (3) {
			_at = irandom_range(1, string_length(_t));
			_t = irandom(1) == 0 ? string_delete(_t, _at, irandom(6)) : string_insert(string_char_at(_signs, irandom_range(1, string_length(_signs))), _t, _at);
		}
		try {
			_s = dialogue_load_text(_t);
			if (_s == undefined) {
				_bad++;
				t_ok(dialogue_error() != "" && array_length(dialogue_problems()) > 0, "no reason given");
			} else {
				dialogue_start(_s);
				t_tell(_s);
			}
		} catch (_e) { t_ok(false, "a damaged text: " + (is_struct(_e) ? string(_e.longMessage) : string(_e))); }
	}
	t_ok(_bad > _many / 3, $"{_bad} of {_many} damaged texts refused");
	_bad = 0;
	for (i = 0; i < _many; i++) {
		_c = buffer_create(_n, buffer_fixed, 1);
		buffer_copy(_b, 0, _n, _c, 0);
		repeat (4) buffer_poke(_c, irandom(_n - 1), buffer_u8, irandom(255));
		if (i mod 3 == 0) buffer_resize(_c, irandom_range(1, _n - 1));
		_s = undefined;
		try {
			_s = dialogue_load_buffer(_c);
			if (_s != undefined && dialogue_start(_s)) t_tell(_s);
			else _bad++;
		} catch (_e) { t_ok(false, "a damaged compiled story: " + (is_struct(_e) ? string(_e.longMessage) : string(_e))); }
		buffer_delete(_c);
	}
	buffer_delete(_b);
	t_ok(_bad > _many / 6, $"{_bad} of {_many} damaged compiled stories refused");
	// damaged saves
	var _saves = [], _good, _from = dialogue_load_text(_text), _to = dialogue_load_text(_text);
	dialogue_start(_from);
	repeat (6) {
		array_push(_saves, dialogue_save(_from));
		if (dialogue_next(_from).type == DIALOGUE_OPTIONS) dialogue_choose(_from, 1);
	}
	for (i = 0; i < _many; i++) {
		_t = _saves[i mod 6];
		repeat (1 + i mod 3) {
			_at = irandom_range(1, string_length(_t));
			_good = string_char_at("0123456789[]{}\",:-snb", irandom_range(1, 22));
			_t = i mod 2 == 0 ? string_insert(_good, string_delete(_t, _at, 1), _at) : string_delete(_t, _at, irandom_range(1, 9));
		}
		try {
			if (dialogue_restore(_to, _t)) {
				dialogue_current(_to);
				if (dialogue_is_choosing(_to)) dialogue_choose(_to, 0);
				t_tell(_to);
			}
		} catch (_e) { t_ok(false, "a damaged save: " + (is_struct(_e) ? string(_e.longMessage) : string(_e)) + " " + _t); }
	}
	_t = string_repeat("(", 500);
	t_is(t_story("{" + _t + "1}"), undefined, "500 brackets");
	t_is(t_story(string_repeat("<<if true>>\n", 59)), undefined, "59 open ifs");
	t_is(t_story("{" + string_repeat("(", 58) + "1}"), undefined, "58 open brackets");
	t_is(t_story("{1" + string_repeat(" + 1", 50) + "}") == undefined, false, "a long sum " + dialogue_error());
	_t = "";
	for (i = 0; i < 100; i++) _t += string_repeat(" ", i) + "-> x\n";
	_s = t_story(_t);
	t_ok(_s != undefined || dialogue_error() != "", "options in options");
	randomise();
}

function t_speed() {
	var _t = "title: Start\n---\n<<declare $n = 0>>\n", i, _a, _s, _n = 0, _e, _took;
	for (i = 0; i < 2000; i++) _t += $"Mae: This is line {i} of a long story, with [b]bold[/b] words and \{$n + {i}\}.\n<<set $n += 1>>\n";
	_t += "===\n";
	_a = get_timer();
	_s = dialogue_load_text(_t);
	_took = (get_timer() - _a) / 1000;
	t_ok(_s != undefined, dialogue_error());
	_a = get_timer();
	i = __dialogue_lex(_t);
	buffer_delete(i.b);
	_e = get_timer();
	i = __dialogue_parse("x", _t);
	buffer_delete(i.b);
	t_log($"speed: tokens {(_e - _a) div 1000} ms, tokens and syntax {(get_timer() - _e) div 1000} ms");
	t_log($"speed: a story of {string_byte_length(_t) div 1024} KB and 4000 lines compiled in {round(_took)} ms");
	dialogue_start(_s);
	_a = get_timer();
	while (dialogue_next(_s).type == DIALOGUE_LINE) _n++;
	_took = (get_timer() - _a) / _n;
	t_is(_n, 2000, "all lines");
	t_log($"speed: {string_format(_took / 1000, 0, 3)} ms for a line with a name, a marker and a number");
	_a = get_timer();
	repeat (20) dialogue_load("test/all.yarn");
	_e = get_timer();
	repeat (20) dialogue_load("test/all.yarnc");
	t_log($"speed: the story all.yarn: {string_format((_e - _a) / 20000, 0, 2)} ms from its text, {string_format((get_timer() - _e) / 20000, 0, 2)} ms compiled before");
	_a = get_timer();
	repeat (100) i = dialogue_save(_s);
	t_log($"speed: a save of {string_byte_length(i)} bytes in {string_format((get_timer() - _a) / 100000, 0, 3)} ms");
}
