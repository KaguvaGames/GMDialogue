// GMDialogue: markup in lines: [wave]Hello[/wave], [select value={$who} mae="her" /], the name in front of a line.
// Internal: nothing in this file is meant to be called by a game.
// Reads markup as Yarn Spinner's LineParser does (MIT licence): see LICENSE-THIRD-PARTY.txt.

enum __DIALOGUE_M { START, END, TEXT, OPEN, CLOSE, SLASH, NAME, EQUALS, STRING, NUMBER, BOOL, FILLED, WRONG }

function __dialogue_m_letter(_c) {
	if (_c < 128) return (_c >= 97 && _c <= 122) || (_c >= 65 && _c <= 90) || (_c >= 48 && _c <= 57);
	return _c < 65536 && __dialogue_name_code(_c, false);
}

/// { text, attributes: [{ name, position, length, properties: [{ key, value }], source }], error }.
/// _markers: undefined leaves select, plural and ordinal alone; a struct (it may be empty) replaces them, and the game's own markers in it
function __dialogue_markup(_text, _language, _names, _markers) {
	var _open = string_pos("[", _text), i, _c, _n;
	if (_open == 0 && (!_names || string_pos(":", _text) == 0)) return { text: string_pos("\\", _text) == 0 ? _text : string_replace_all(string_replace_all(_text, "\\:", ":"), "\\]", "]"), attributes: [], error: "" };
	_c = __dialogue_codes(_text);
	_n = array_length(_c);
	if (_names) {
		i = 0;
		while (i < _n && __dialogue_is_space(_c[i])) i++;
		if (__dialogue_text_of(_c, i, min(_n, i + 10)) != "[character") {
			// the name is all up to the first : that has no \ in front
			for (i = 0; i < _n; i++) {
				if (_c[i] == 58) break;
				if (_c[i] == 92) {
					i++;
					if (i >= _n || _c[i] == 10) i = _n;
				}
			}
			if (i < _n) {
				var _name = __dialogue_text_of(_c, 0, i);
				i++;
				while (i < _n && __dialogue_is_space(_c[i])) i++;
				_text = "[character name=\"" + string_replace_all(_name, "\"", "\\\"") + "\"]" + __dialogue_text_of(_c, 0, i) + "[/character]" + __dialogue_text_of(_c, i, _n);
				_c = undefined;
			}
		}
	}
	if (string_pos("\\:", _text) > 0) {
		_text = string_replace_all(_text, "\\:", ":");
		_c = undefined;
	}
	if (_c == undefined) _c = __dialogue_codes(_text);
	var _m = { c: _c, toks: __dialogue_m_lex(_c), i: 0, error: "", counter: 0, open: [], missing: [], language: _language, markers: _markers, before: undefined, attributes: [], counts: 0 };
	__dialogue_m_tree(_m);
	if (_m.error != "") return { text: _text, attributes: [], error: _m.error };
	var _out = { t: "", a: [] };
	__dialogue_m_walk(_m, _m.tree, _out, 0);
	if (_m.error != "") return { text: _text, attributes: [], error: _m.error };
	return { text: _out.t, attributes: __dialogue_m_join(_out.a), error: "" };
}

function __dialogue_m_lex(_c) {
	var _n = array_length(_c), _toks = [{ k: __DIALOGUE_M.START, s: 0, e: 0 }], i = 0, _v, _last = _toks[0], _mode = 0, _t, j, _q;
	for (i = 0; i < _n; i++) {
		_v = _c[i];
		if (_mode == 0) {
			if (_v == 91 && !(_last.k == __DIALOGUE_M.TEXT && _c[_last.e] == 92)) {
				_last = { k: __DIALOGUE_M.OPEN, s: i, e: i };
				array_push(_toks, _last);
				_mode = 1;
			} else if (_last.k == __DIALOGUE_M.TEXT) _last.e = i;
			else {
				_last = { k: __DIALOGUE_M.TEXT, s: i, e: i };
				array_push(_toks, _last);
			}
			continue;
		}
		if (__dialogue_is_space(_v)) continue;
		_t = { k: __DIALOGUE_M.WRONG, s: i, e: i };
		if (_mode == 1) {
			if (_v == 93) {
				_t.k = __DIALOGUE_M.CLOSE;
				_mode = 0;
			} else if (_v == 47) _t.k = __DIALOGUE_M.SLASH;
			else if (_v == 61) {
				_t.k = __DIALOGUE_M.EQUALS;
				_mode = 2;
			} else if (__dialogue_m_letter(_v)) {
				_t.k = __DIALOGUE_M.NAME;
				while (i + 1 < _n && (__dialogue_m_letter(_c[i + 1]) || _c[i + 1] == 95 || _c[i + 1] == 124)) i++;
			} else _mode = 0;
		} else {
			_mode = 1;
			if ((_v >= 48 && _v <= 57) || _v == 45) {
				while (i + 1 < _n && ((_c[i + 1] >= 48 && _c[i + 1] <= 57) || _c[i + 1] == 46)) i++;
				if (i + 1 < _n || i == _t.s) _t.k = __dialogue_parse_number(__dialogue_text_of(_c, _t.s, i + 1)) == undefined ? __DIALOGUE_M.WRONG : __DIALOGUE_M.NUMBER;
			} else if (_v == 34) {
				_q = -1;
				for (j = i + 1; j < _n; j++) if (_c[j] == 34 && (j == i + 1 || _c[j - 1] != 92)) {
					_q = j;
					break;
				}
				if (_q < 0) for (j = i + 1; j < _n; j++) if (_c[j] == 34) {
					_q = j;
					break;
				}
				if (_q >= 0) {
					_t.k = __DIALOGUE_M.STRING;
					i = _q;
				}
			} else if (_v == 123) {
				while (i + 1 < _n) {
					i++;
					if (_c[i] == 125) {
						_t.k = __DIALOGUE_M.FILLED;
						break;
					}
				}
			} else {
				_t.k = __DIALOGUE_M.STRING;
				while (i + 1 < _n && __dialogue_m_letter(_c[i + 1])) i++;
				_q = __dialogue_text_of(_c, _t.s, i + 1);
				if (_q == "true" || _q == "True" || _q == "false" || _q == "False") _t.k = __DIALOGUE_M.BOOL;
			}
		}
		_t.e = i;
		_last = _t;
		array_push(_toks, _t);
	}
	array_push(_toks, { k: __DIALOGUE_M.END, s: i, e: _n - 1 });
	return _toks;
}

function __dialogue_m_wrong(_m, _text) { if (_m.error == "") _m.error = _text; }
function __dialogue_m_kind(_m, _ahead) { return _m.toks[clamp(_m.i + _ahead, 0, array_length(_m.toks) - 1)].k; }
function __dialogue_m_text(_m, _ahead) {
	var _t = _m.toks[clamp(_m.i + _ahead, 0, array_length(_m.toks) - 1)];
	return __dialogue_text_of(_m.c, _t.s, min(_t.e + 1, array_length(_m.c)));
}
function __dialogue_m_node(_name, _source) { return { name: _name, text: undefined, kids: [], props: [], source: _source, nr: 0 }; }
function __dialogue_m_top(_m) { return _m.open[array_length(_m.open) - 1]; }

function __dialogue_m_forget(_list, _name) {
	var i;
	for (i = 0; i < array_length(_list); i++) if (_list[i] == _name) {
		array_delete(_list, i, 1);
		return true;
	}
	return false;
}

/// Closing markers that don't match the last one opened: what is in between is closed too, and opened again
function __dialogue_m_settle(_m) {
	var _again = [], _t, i, _new;
	while (array_length(_m.missing) > 0 && array_length(_m.open) > 1) {
		_t = array_pop(_m.open);
		if (_t.nr == 0) {
			_m.counts++;
			_t.nr = _m.counts;
		}
		if (!__dialogue_m_forget(_m.missing, _t.name)) array_push(_again, _t);
	}
	if (array_length(_m.missing) > 0) {
		__dialogue_m_wrong(_m, "[/" + _m.missing[0] + "] closes a marker that isn't open.");
		_m.missing = [];
		return;
	}
	for (i = array_length(_again) - 1; i >= 0; i--) {
		_new = __dialogue_m_node(_again[i].name, _again[i].source);
		_new.props = _again[i].props;
		_new.nr = _again[i].nr;
		array_push(__dialogue_m_top(_m).kids, _new);
		array_push(_m.open, _new);
	}
}

function __dialogue_m_tree(_m) {
	var _count = array_length(_m.toks), _k, _k1, _k2, _k3, _t, _id, _v, _from, _done, i;
	_m.tree = __dialogue_m_node("", -1);
	_m.open = [_m.tree];
	for (; _m.i < _count && _m.error == ""; _m.i++) {
		_k = _m.toks[_m.i].k;
		if (_k == __DIALOGUE_M.END) break;
		_k1 = __dialogue_m_kind(_m, 1);
		_k2 = __dialogue_m_kind(_m, 2);
		_k3 = __dialogue_m_kind(_m, 3);
		switch (_k) {
			case __DIALOGUE_M.TEXT:
				if (array_length(_m.missing) > 0) __dialogue_m_settle(_m);
				_t = __dialogue_m_node("", _m.toks[_m.i].s);
				_t.text = __dialogue_m_text(_m, 0);
				array_push(__dialogue_m_top(_m).kids, _t);
			break;
			case __DIALOGUE_M.OPEN:
				if (_k1 == __DIALOGUE_M.SLASH && _k2 == __DIALOGUE_M.CLOSE) {
					_m.i += 2;
					while (array_length(_m.open) > 1) __dialogue_m_forget(_m.missing, array_pop(_m.open).name);
					if (array_length(_m.missing) > 0) __dialogue_m_wrong(_m, "[/" + _m.missing[0] + "] closes a marker that isn't open.");
					_m.missing = [];
					break;
				}
				if (_k1 == __DIALOGUE_M.SLASH && _k2 == __DIALOGUE_M.NAME && _k3 == __DIALOGUE_M.CLOSE) {
					_id = __dialogue_m_text(_m, 2);
					_m.i += 3;
					if (array_length(_m.open) == 1) __dialogue_m_wrong(_m, "[/" + _id + "] closes a marker that isn't open.");
					else if (__dialogue_m_top(_m).name == _id) array_pop(_m.open);
					else array_push(_m.missing, _id);
					break;
				}
				if (_k1 == __DIALOGUE_M.SLASH || _k1 != __DIALOGUE_M.NAME) {
					__dialogue_m_wrong(_m, "A marker is a name between [ and ]. To write a [ in a text, put \\ in front of it.");
					break;
				}
				if (array_length(_m.missing) > 0) __dialogue_m_settle(_m);
				_id = __dialogue_m_text(_m, 1);
				_from = _m.toks[_m.i].s;
				if (_k2 == __DIALOGUE_M.CLOSE && _id == "nomarkup") {
					_v = _m.toks[min(_m.i + 3, _count - 1)].s;
					_done = false;
					for (; _m.i < _count; _m.i++) {
						if (_m.toks[_m.i].k == __DIALOGUE_M.END) break;
						if (_m.toks[_m.i].k != __DIALOGUE_M.OPEN || __dialogue_m_kind(_m, 1) != __DIALOGUE_M.SLASH || __dialogue_m_kind(_m, 2) != __DIALOGUE_M.NAME || __dialogue_m_kind(_m, 3) != __DIALOGUE_M.CLOSE || __dialogue_m_text(_m, 2) != "nomarkup") continue;
						_t = __dialogue_m_node("nomarkup", _from);
						array_push(_t.kids, __dialogue_m_node("", _v));
						_t.kids[0].text = __dialogue_text_of(_m.c, _v, _m.toks[_m.i].s);
						array_push(__dialogue_m_top(_m).kids, _t);
						_m.i += 3;
						_done = true;
						break;
					}
					if (!_done) __dialogue_m_wrong(_m, "[nomarkup] has no [/nomarkup].");
					break;
				}
				if (_k2 == __DIALOGUE_M.WRONG) {
					__dialogue_m_wrong(_m, "\"" + _id + "\" is followed by a character that a marker can't have.");
					break;
				}
				_t = __dialogue_m_node(_id, _from);
				array_push(__dialogue_m_top(_m).kids, _t);
				array_push(_m.open, _t);
				if (_k2 == __DIALOGUE_M.CLOSE) _m.i += 2;
				else if (_k2 != __DIALOGUE_M.EQUALS) _m.i++;
			break;
			case __DIALOGUE_M.NAME:
				_id = __dialogue_m_text(_m, 0);
				if (_k1 != __DIALOGUE_M.EQUALS || (_k2 != __DIALOGUE_M.NUMBER && _k2 != __DIALOGUE_M.BOOL && _k2 != __DIALOGUE_M.STRING && _k2 != __DIALOGUE_M.FILLED)) {
					__dialogue_m_wrong(_m, "After \"" + _id + "\" there should be = and a value.");
					break;
				}
				_v = __dialogue_m_text(_m, 2);
				if (_k2 == __DIALOGUE_M.NUMBER) _v = __dialogue_parse_number(_v);
				else if (_k2 == __DIALOGUE_M.BOOL) _v = bool(string_lower(_v) == "true");
				else if (_k2 == __DIALOGUE_M.STRING && string_length(_v) > 1 && string_char_at(_v, 1) == "\"") {
					_v = string_replace_all(_v, "\\", "");
					_v = string_copy(_v, 2, string_length(_v) - 2);
				} else if (_k2 == __DIALOGUE_M.FILLED) _v = string_copy(_v, 2, string_length(_v) - 2);
				_t = __dialogue_m_top(_m);
				for (i = 0; i < array_length(_t.props); i++) if (_t.props[i].key == _id) __dialogue_m_wrong(_m, "The property \"" + _id + "\" is given twice.");
				array_push(_t.props, { key: _id, value: _v });
				_m.i += 2;
			break;
			case __DIALOGUE_M.SLASH:
				if (_k1 != __DIALOGUE_M.CLOSE) {
					__dialogue_m_wrong(_m, "A / should be at the end or the start of a marker.");
					break;
				}
				_t = array_length(_m.open) > 1 ? array_pop(_m.open) : _m.tree;
				if (__dialogue_m_prop(_t.props, "trimwhitespace") == undefined) array_push(_t.props, { key: "trimwhitespace", value: bool(true) });
				_m.i++;
			break;
		}
	}
	if (_m.error != "") return;
	if (array_length(_m.missing) > 1) __dialogue_m_settle(_m);
	if (array_length(_m.open) > 1) __dialogue_m_wrong(_m, "[" + __dialogue_m_top(_m).name + "] is never closed.");
}

function __dialogue_m_prop(_props, _name) {
	var i;
	_name = string_lower(_name);
	for (i = 0; i < array_length(_props); i++) if (string_lower(_props[i].key) == _name) return _props[i].value;
	return undefined;
}

function __dialogue_m_walk(_m, _node, _out, _offset) {
	var i, _v;
	if (_node.text != undefined) {
		_v = _node.text;
		if (_m.before != undefined && __dialogue_m_prop(_m.before.props, "trimwhitespace") == true && _v != "" && __dialogue_is_space(string_ord_at(_v, 1))) _v = string_delete(_v, 1, 1);
		_out.t += string_replace_all(string_replace_all(_v, "\\[", "["), "\\]", "]");
		_m.before = _node;
		return;
	}
	var _in = { t: "", a: [] }, _at = __dialogue_letters(_out.t) + _offset;
	for (i = 0; i < array_length(_node.kids); i++) __dialogue_m_walk(_m, _node.kids[i], _in, _at);
	if (_node.name != "") {
		if (_m.markers != undefined && (_node.name == "select" || _node.name == "plural" || _node.name == "ordinal" || _m.markers[$ __DIALOGUE_KEY + _node.name] != undefined)) __dialogue_m_replace(_m, _node, _in);
		else {
			array_push(_out.a, { name: _node.name, position: _at, length: __dialogue_letters(_in.t), properties: _node.props, source: _node.source, nr: _node.nr });
			_m.before = _node;
		}
	}
	_out.t += _in.t;
	for (i = 0; i < array_length(_in.a); i++) array_push(_out.a, _in.a[i]);
}

function __dialogue_m_percent(_text, _with) {
	var _r = "", i, _n = string_length(_text), _c, _before = "";
	for (i = 1; i <= _n; i++) {
		_c = string_char_at(_text, i);
		_r += (_c == "%" && _before != "\\") ? _with : _c;
		_before = _c;
	}
	return _r;
}

function __dialogue_m_replace(_m, _node, _in) {
	var _f = _m.markers[$ __DIALOGUE_KEY + _node.name], _v, _t, _key;
	if (_f != undefined) {
		_v = __dialogue_run(_f, [{ name: _node.name, position: 0, length: __dialogue_letters(_in.t), properties: _node.props }, _in.t, _m.language]);
		if (is_string(_v)) _in.t = _v;
		else __dialogue_m_wrong(_m, "The game's function for [" + _node.name + "] gave no text.");
		return;
	}
	if (_in.t != "" || array_length(_in.a) > 0) {
		__dialogue_m_wrong(_m, "[" + _node.name + "] must end with /].");
		return;
	}
	_v = __dialogue_m_prop(_node.props, "value");
	if (_v == undefined) {
		__dialogue_m_wrong(_m, "[" + _node.name + "] needs a value.");
		return;
	}
	if (_node.name == "select") {
		_v = __dialogue_to_text(_v);
		_t = __dialogue_m_prop(_node.props, _v);
		if (_t == undefined) __dialogue_m_wrong(_m, "[select] has no text for \"" + _v + "\".");
		else _in.t = __dialogue_m_percent(__dialogue_to_text(_t), _v);
		return;
	}
	if (is_string(_v) || is_bool(_v)) {
		__dialogue_m_wrong(_m, "[" + _node.name + "] needs a number, not \"" + __dialogue_to_text(_v) + "\".");
		return;
	}
	_key = __dialogue_plural(_m.language, _v, _node.name == "ordinal");
	_t = __dialogue_m_prop(_node.props, _key);
	if (_t == undefined) _t = __dialogue_m_prop(_node.props, "other");
	if (!is_string(_t)) __dialogue_m_wrong(_m, "[" + _node.name + "] has no text for the form \"" + string_lower(_key) + "\".");
	else _in.t = __dialogue_m_percent(_t, __dialogue_number_text(_v));
}

/// The pieces of a marker that was closed in between become one again; then all in the order of the source
function __dialogue_m_join(_a) {
	var _r = [], _pieces = [], i, j, _found, _t;
	for (i = 0; i < array_length(_a); i++) {
		_t = _a[i];
		if (_t.nr == 0) {
			array_push(_r, _t);
			continue;
		}
		_found = false;
		for (j = 0; j < array_length(_pieces); j++) if (_pieces[j].nr == _t.nr) {
			_pieces[j].position = min(_pieces[j].position, _t.position);
			_pieces[j].length += _t.length;
			_found = true;
			break;
		}
		if (!_found) array_push(_pieces, _t);
	}
	for (i = 0; i < array_length(_pieces); i++) array_push(_r, _pieces[i]);
	for (i = 1; i < array_length(_r); i++) {
		_t = _r[i];
		for (j = i - 1; j >= 0; j--) {
			if (_r[j].source <= _t.source) break;
			_r[j + 1] = _r[j];
		}
		_r[j + 1] = _t;
	}
	for (i = 0; i < array_length(_r); i++) variable_struct_remove(_r[i], "nr");
	return _r;
}
