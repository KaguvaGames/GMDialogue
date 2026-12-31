// GMDialogue: reads compiled stories (.yarnc) and tables of texts (.csv), and saves where a story is.
// Internal: nothing in this file is meant to be called by a game.
// The format of .yarnc is Yarn Spinner's (MIT licence): see LICENSE-THIRD-PARTY.txt.

// ------------------------------------------------------------------ .yarnc: protocol buffers

function __dialogue_b_number(_r) {
	var _v = 0, _m = 1, _b;
	repeat (10) {
		if (_r.at >= _r.size) __dialogue_throw("The compiled story ends too early");
		_b = buffer_peek(_r.b, _r.at, buffer_u8);
		_r.at++;
		_v += (_b & 127) * _m;
		if (_b < 128) return _v;
		_m *= 128;
	}
	__dialogue_throw("The compiled story is damaged");
}

/// The next field: false at _end. Sets _r.field, _r.kind; for kind 2 _r.from and _r.to; for others _r.value
function __dialogue_b_field(_r, _end) {
	if (_r.at >= _end) return false;
	var _t = __dialogue_b_number(_r), _n;
	_r.field = _t div 8;
	_r.kind = _t mod 8;
	_r.value = 0;
	switch (_r.kind) {
		case 0: _r.value = __dialogue_b_number(_r); break;
		case 1: _r.at += 8; break;
		case 2:
			_n = __dialogue_b_number(_r);
			_r.from = _r.at;
			_r.to = _r.at + _n;
			_r.at = _r.to;
		break;
		case 5:
			if (_r.at + 4 <= _r.size) _r.value = buffer_peek(_r.b, _r.at, buffer_f32);
			_r.at += 4;
		break;
		default: __dialogue_throw("The compiled story is damaged");
	}
	if (_r.at > _end) __dialogue_throw("The compiled story is damaged");
	return true;
}

function __dialogue_b_text(_r) { return __dialogue_piece(_r.b, _r.from, _r.to); }

/// _buffer: a .yarnc file. Doesn't free it
function __dialogue_read_program(_buffer) {
	var _size = buffer_get_size(_buffer), _b = buffer_create(_size + 1, buffer_fixed, 1), _p = __dialogue_new_program(), _error = undefined;
	buffer_copy(_buffer, 0, _size, _b, 0);
	buffer_poke(_b, _size, buffer_u8, 0);
	try {
		__dialogue_read_fields({ b: _b, at: 0, size: _size, field: 0, kind: 0, value: 0, from: 0, to: 0 }, _p, _size);
	} catch (_e) { _error = _e; }
	buffer_delete(_b);
	if (_error != undefined) throw _error;
	if (array_length(_p.names) == 0) __dialogue_throw("The file has no nodes. Is it a .yarnc file?");
	return _p;
}

function __dialogue_read_fields(_r, _p, _size) {
	var _end, _name, _node, _v, _in;
	while (__dialogue_b_field(_r, _size)) {
		if (_r.kind != 2 || (_r.field != 2 && _r.field != 3)) continue;
		var _what = _r.field;
		_end = _r.to;
		_r.at = _r.from;
		_name = "";
		_node = undefined;
		_v = undefined;
		while (__dialogue_b_field(_r, _end)) {
			if (_r.kind != 2) continue;
			if (_r.field == 1) _name = __dialogue_b_text(_r);
			else if (_r.field == 2 && _what == 2) {
				_in = _r.to;
				_r.at = _r.from;
				_node = __dialogue_read_node(_r, _in);
				_r.at = _in;
			} else if (_r.field == 2) {
				_in = _r.to;
				_r.at = _r.from;
				while (__dialogue_b_field(_r, _in)) {
					if (_r.field == 1) _v = __dialogue_b_text(_r);
					else if (_r.field == 2) _v = bool(_r.value != 0);
					else if (_r.field == 3) _v = _r.value;
				}
				_r.at = _in;
			}
		}
		_r.at = _end;
		if (_what == 2 && _node != undefined) {
			_node.name = _name;
			_p.nodes[$ __DIALOGUE_KEY + _name] = _node;
			array_push(_p.names, _name);
		} else if (_what == 3 && _v != undefined) {
			_p.initial[$ __DIALOGUE_KEY + _name] = _v;
			array_push(_p.initial_names, _name);
		}
	}
}

function __dialogue_read_node(_r, _end) {
	var _n = { name: "", heads: [], code: [], lines: undefined }, _to, _k, _v;
	while (__dialogue_b_field(_r, _end)) {
		_to = _r.to;
		if (_r.field == 6 && _r.kind == 2) {
			_k = "";
			_v = "";
			_r.at = _r.from;
			while (__dialogue_b_field(_r, _to)) {
				if (_r.field == 1) _k = __dialogue_b_text(_r);
				else if (_r.field == 2) _v = __dialogue_b_text(_r);
			}
			_r.at = _to;
			array_push(_n.heads, [_k, _v]);
		} else if (_r.field == 7 && _r.kind == 2) {
			_r.at = _r.from;
			array_push(_n.code, __dialogue_read_instruction(_r, _to));
			_r.at = _to;
		}
	}
	return _n;
}

function __dialogue_read_instruction(_r, _end) {
	if (!__dialogue_b_field(_r, _end)) __dialogue_throw("The compiled story has an empty instruction");
	var _what = _r.field, _to = _r.to, _t1 = "", _n1 = 0, _n2 = 0, _n3 = 0, _n4 = 0, _f = 0;
	if (_r.kind != 2) __dialogue_throw("The compiled story is damaged");
	_r.at = _r.from;
	while (__dialogue_b_field(_r, _to)) {
		if (_r.kind == 2) _t1 = __dialogue_b_text(_r);
		else if (_r.kind == 5) _f = _r.value;
		else if (_r.field == 1) _n1 = _r.value;
		else if (_r.field == 2) _n2 = _r.value;
		else if (_r.field == 3) _n3 = _r.value;
		else if (_r.field == 4) _n4 = _r.value;
	}
	switch (_what) {
		case 1: return [__DIALOGUE_OP.JUMP, _n1];
		case 2: return [__DIALOGUE_OP.PEEK_JUMP];
		case 3: return [__DIALOGUE_OP.LINE, _t1, _n2];
		case 4: return [__DIALOGUE_OP.COMMAND, _t1, _n2];
		case 5: return [__DIALOGUE_OP.OPTION, _t1, _n2, _n3, bool(_n4 != 0)];
		case 6: return [__DIALOGUE_OP.SHOW];
		case 7: return [__DIALOGUE_OP.STRING, _t1];
		case 8: return [__DIALOGUE_OP.NUMBER, _f];
		case 9: return [__DIALOGUE_OP.BOOL, bool(_n1 != 0)];
		case 10: return [__DIALOGUE_OP.JUMP_FALSE, _n1];
		case 11: return [__DIALOGUE_OP.POP];
		case 12: return [__DIALOGUE_OP.CALL, _t1];
		case 13: return [__DIALOGUE_OP.GET, _t1];
		case 14: return [__DIALOGUE_OP.SET, _t1];
		case 15: return [__DIALOGUE_OP.STOP];
		case 16: return [__DIALOGUE_OP.NODE, _t1];
		case 17: return [__DIALOGUE_OP.PEEK_NODE];
		case 18: return [__DIALOGUE_OP.DETOUR, _t1];
		case 19: return [__DIALOGUE_OP.PEEK_DETOUR];
		case 20: return [__DIALOGUE_OP.RETURN];
		case 21: return [__DIALOGUE_OP.CANDIDATE, _t1, _n2, _n3];
		case 22: return [__DIALOGUE_OP.CANDIDATE_NODE, _t1, _n2];
		case 23: return [__DIALOGUE_OP.SELECT];
	}
	return [__DIALOGUE_OP.NONE];
}

// ------------------------------------------------------------------ .csv

/// The rows of a table, each a struct with the first row's names in lower case as keys
function __dialogue_csv(_text) {
	var _in = __dialogue_bytes(_text), _b = _in.b, _n = _in.size, i = 0, _rows = [], _row = [], _start, _v, _field, _q, _names, _r = [], j, _o, _more = true;
	if (_n >= 3 && buffer_peek(_b, 0, buffer_u8) == 239 && buffer_peek(_b, 1, buffer_u8) == 187) i = 3;
	while (i < _n) {
		_field = "";
		if (buffer_peek(_b, i, buffer_u8) == 34) {
			i++;
			_start = i;
			_q = false;
			while (i < _n) {
				if (buffer_peek(_b, i, buffer_u8) != 34) {
					i++;
					continue;
				}
				if (i + 1 < _n && buffer_peek(_b, i + 1, buffer_u8) == 34) {
					_q = true;
					i += 2;
					continue;
				}
				break;
			}
			_field = __dialogue_piece(_b, _start, i);
			if (_q) _field = string_replace_all(_field, "\"\"", "\"");
			i++;
		}
		_start = i;
		while (i < _n) {
			_v = buffer_peek(_b, i, buffer_u8);
			if (_v == 44 || _v == 10 || _v == 13) break;
			i++;
		}
		array_push(_row, _field + __dialogue_piece(_b, _start, i));
		if (i >= _n || _v != 44) {
			if (_v == 13 && i + 1 < _n && buffer_peek(_b, i + 1, buffer_u8) == 10) i++;
			if (array_length(_row) > 1 || _row[0] != "") array_push(_rows, _row);
			_row = [];
		} else if (i + 1 >= _n) array_push(_row, "");
		i++;
	}
	if (array_length(_row) > 0) array_push(_rows, _row);
	buffer_delete(_b);
	if (array_length(_rows) == 0) return _r;
	_names = _rows[0];
	for (i = 1; i < array_length(_rows); i++) {
		_o = {};
		for (j = 0; j < min(array_length(_names), array_length(_rows[i])); j++) _o[$ __DIALOGUE_KEY + string_lower(string_trim(_names[j]))] = _rows[i][j];
		array_push(_r, _o);
	}
	return _r;
}

function __dialogue_csv_field(_s) {
	if (string_pos(",", _s) == 0 && string_pos("\"", _s) == 0 && string_pos("\n", _s) == 0 && string_pos("\r", _s) == 0 && string_trim(_s) == _s) return _s;
	return "\"" + string_replace_all(_s, "\"", "\"\"") + "\"";
}

/// Puts the texts of a table into a program: the columns are id, text, file, node, lineNumber; or id and tags
function __dialogue_read_table(_p, _text) {
	var _rows = __dialogue_csv(_text), i, _r, _id, _l, _v, _count = 0;
	for (i = 0; i < array_length(_rows); i++) {
		_r = _rows[i];
		_id = _r[$ __DIALOGUE_KEY + "id"];
		if (_id == undefined || _id == "") continue;
		_l = _p.strings[$ __DIALOGUE_KEY + _id];
		if (_l == undefined) {
			_l = { text: undefined, node: "", line: 0, file: "", tags: [], implicit: false, shadow: "", at: 0, id_at: 0, filled: false };
			_p.strings[$ __DIALOGUE_KEY + _id] = _l;
			array_push(_p.ids, _id);
		}
		_v = _r[$ __DIALOGUE_KEY + "text"];
		if (_v != undefined) _l.text = _v;
		_v = _r[$ __DIALOGUE_KEY + "node"];
		if (_v != undefined) _l.node = _v;
		_v = _r[$ __DIALOGUE_KEY + "file"];
		if (_v != undefined) _l.file = _v;
		_v = __dialogue_parse_number(string(_r[$ __DIALOGUE_KEY + "linenumber"]));
		if (_v != undefined) _l.line = _v;
		_v = _r[$ __DIALOGUE_KEY + "tags"];
		if (_v == undefined) _v = _r[$ __DIALOGUE_KEY + "metadata"];
		if (_v != undefined && _v != "") _l.tags = string_split(_v, " ", true);
		_count++;
	}
	return _count;
}

/// A file of the game as text
function __dialogue_file_text(_file) {
	var _b = file_exists(_file) ? buffer_load(_file) : -1, _s, _n;
	if (_b < 0) __dialogue_throw("There is no file \"" + _file + "\"");
	_n = buffer_get_size(_b);
	var _c = buffer_create(_n + 1, buffer_fixed, 1);
	buffer_copy(_b, 0, _n, _c, 0);
	buffer_poke(_c, _n, buffer_u8, 0);
	_s = __dialogue_piece(_c, (_n >= 3 && buffer_peek(_c, 0, buffer_u8) == 239 && buffer_peek(_c, 1, buffer_u8) == 187) ? 3 : 0, _n);
	buffer_delete(_b);
	buffer_delete(_c);
	return _s;
}

// ------------------------------------------------------------------ saving

function __dialogue_pack(_v) {
	if (is_string(_v)) return "s" + _v;
	if (is_bool(_v)) return _v ? "b1" : "b0";
	return "n" + __dialogue_number_text(_v);
}

function __dialogue_unpack(_t) {
	var _k = string_char_at(_t, 1), _v = string_delete(_t, 1, 1);
	if (_k == "s") return _v;
	if (_k == "b") return bool(_v == "1");
	_v = __dialogue_parse_number(_v);
	return _v == undefined ? 0 : _v;
}

/// Tells whether a node is still the same as when a game was saved
function __dialogue_node_mark(_node) {
	var i, j, _t = "", _i;
	if (variable_struct_exists(_node, "mark")) return _node.mark;
	for (i = 0; i < array_length(_node.code); i++) {
		_i = _node.code[i];
		for (j = 0; j < array_length(_i); j++) _t += (is_string(_i[j]) ? _i[j] : __dialogue_number_text(real(_i[j]))) + ",";
	}
	_node.mark = __dialogue_crc(_t);
	return _node.mark;
}

function __dialogue_save_story(_s) {
	var _o = { gmdialogue: 1, running: _s.running ? 1 : 0, choosing: _s.choosing ? 1 : 0, node: "", mark: "", pc: _s.pc, calls: [], stack: [], options: [], at: _s.at, vars: [], language: _s.language }, i, _c;
	if (_s.running) {
		_o.node = _s.node.name;
		_o.mark = __dialogue_node_mark(_s.node);
	}
	for (i = 0; i < array_length(_s.calls); i++) {
		_c = _s.calls[i];
		array_push(_o.calls, [_c[0], _c[1], __dialogue_node_mark(_s.program.nodes[$ __DIALOGUE_KEY + _c[0]])]);
	}
	for (i = 0; i < array_length(_s.stack); i++) array_push(_o.stack, __dialogue_pack(_s.stack[i]));
	for (i = 0; i < array_length(_s.options); i++) {
		_c = _s.options[i];
		array_push(_o.options, [_c[0], _c[1], _c[2], _c[3] ? 1 : 0]);
	}
	for (i = 0; i < array_length(_s.var_names); i++) array_push(_o.vars, [_s.var_names[i], __dialogue_pack(_s.vars[$ __DIALOGUE_KEY + _s.var_names[i]])]);
	return json_stringify(_o);
}

/// Are the rows of a save what they should be? "s" text, "n" number, "a" array of texts
function __dialogue_check_rows(_rows, _kinds) {
	var i, j, k, _v, _good;
	for (i = 0; i < array_length(_rows); i++) {
		_good = is_array(_rows[i]) && array_length(_rows[i]) >= array_length(_kinds);
		if (_good) for (j = 0; j < array_length(_kinds); j++) {
			_v = _rows[i][j];
			if (_kinds[j] == "s") _good = _good && is_string(_v);
			else if (_kinds[j] == "n") _good = _good && is_numeric(_v);
			else if (!is_array(_v)) _good = false;
			else for (k = 0; k < array_length(_v); k++) _good = _good && is_string(_v[k]);
		}
		if (!_good) return false;
	}
	return true;
}

/// Goes back to a save, or changes nothing and says why it can't. Nothing is thrown here: a damaged save must never end the game
function __dialogue_restore_story(_s, _text) {
	var _o = undefined, i, _n, _same, _vars = {}, _names = [], _calls = [], _stack = [], _options = [];
	try { _o = json_parse(_text); } catch (_e) { _o = undefined; }
	if (!is_struct(_o) || !variable_struct_exists(_o, "gmdialogue")) return "That isn't a saved story";
	if (_o.gmdialogue != 1) return "The story was saved by a newer version of GMDialogue";
	if (!is_array(_o[$ "vars"]) || !is_array(_o[$ "calls"]) || !is_array(_o[$ "stack"]) || !is_array(_o[$ "options"]) || !is_array(_o[$ "at"]) || !is_numeric(_o[$ "running"]) || !is_numeric(_o[$ "choosing"])
		|| !is_numeric(_o[$ "pc"]) || array_length(_o.at) == 0 || (_o.running && !is_string(_o[$ "node"]))) return "The saved story is damaged";
	if (!__dialogue_check_rows(_o.vars, ["s", "s"])) return "The saved story is damaged";
	if (!__dialogue_check_rows(_o.calls, ["s", "n", "s"])) return "The saved story is damaged";
	if (!__dialogue_check_rows(_o.options, ["s", "a", "n", "n"])) return "The saved story is damaged";
	for (i = 0; i < array_length(_o.stack); i++) if (!is_string(_o.stack[i])) return "The saved story is damaged";
	if (_o.at[0] == DIALOGUE_LINE) { if (!__dialogue_check_rows([_o.at], ["s", "s", "a"])) return "The saved story is damaged"; }
	else if (_o.at[0] == DIALOGUE_COMMAND || _o.at[0] == DIALOGUE_ERROR) { if (!__dialogue_check_rows([_o.at], ["s", "s"])) return "The saved story is damaged"; }
	else if (_o.at[0] != DIALOGUE_END && (_o.at[0] != DIALOGUE_OPTIONS || !_o.running)) return "The saved story is damaged";
	for (i = 0; i < array_length(_o.vars); i++) {
		_vars[$ __DIALOGUE_KEY + _o.vars[i][0]] = __dialogue_unpack(_o.vars[i][1]);
		array_push(_names, _o.vars[i][0]);
	}
	_n = undefined;
	_same = true;
	if (_o.running) {
		_n = _s.program.nodes[$ __DIALOGUE_KEY + _o.node];
		if (_n == undefined) return "The story was saved in the node \"" + _o.node + "\", and there is no such node any more";
		_same = __dialogue_node_mark(_n) == _o[$ "mark"];
	}
	for (i = 0; i < array_length(_o.calls); i++) {
		var _c = _s.program.nodes[$ __DIALOGUE_KEY + _o.calls[i][0]];
		if (_c == undefined || __dialogue_node_mark(_c) != _o.calls[i][2]) _same = false;
		array_push(_calls, [_o.calls[i][0], _o.calls[i][1]]);
	}
	for (i = 0; i < array_length(_o.stack); i++) array_push(_stack, __dialogue_unpack(_o.stack[i]));
	for (i = 0; i < array_length(_o.options); i++) array_push(_options, [_o.options[i][0], _o.options[i][1], _o.options[i][2], bool(_o.options[i][3])]);
	_s.vars = _vars;
	_s.var_names = _names;
	_s.running = bool(_o.running);
	_s.choosing = bool(_o.choosing);
	_s.node = _n;
	_s.pc = _o.pc;
	_s.calls = _calls;
	_s.stack = _stack;
	_s.options = _options;
	_s.at = _o.at;
	_s.moved = !_same;
	if (_same) return "";
	// the writer changed the node since: it begins again, with the variables as they were
	_s.choosing = false;
	_s.at = [DIALOGUE_END];
	_s.calls = [];
	_s.stack = [];
	_s.options = [];
	_s.pc = 0;
	return "";
}
