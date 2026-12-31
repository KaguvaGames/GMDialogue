// GMDialogue: follows the instructions of a story.
// Internal: nothing in this file is meant to be called by a game.
// Works as Yarn Spinner's virtual machine does (MIT licence): see LICENSE-THIRD-PARTY.txt.

// ------------------------------------------------------------------ the functions of every story

/// A whole number as C# makes it from a float
function __dialogue_whole(_v) {
	if (is_nan(_v) || __dialogue_endless(_v)) return -2147483648;
	_v = _v < 0 ? ceil(_v) : floor(_v);
	return (_v > 2147483647 || _v < -2147483648) ? -2147483648 : _v;
}

function __dialogue_frac_of(_v) { return __dialogue_f32(_v - __dialogue_whole(_v)); }

/// Fills {0}, {0,5} and {0,-5}; {{ and }} are one bracket
function __dialogue_format(_f, _v) {
	var _r = "", i = 1, _n = string_length(_f), _c, _in, _w, _bad = "The first text of format() isn't right: \"" + _f + "\". It should be like \"{0} gold\"";
	while (i <= _n) {
		_c = string_char_at(_f, i);
		if (_c != "{" && _c != "}") {
			_r += _c;
			i++;
			continue;
		}
		if (i < _n && string_char_at(_f, i + 1) == _c) {
			_r += _c;
			i += 2;
			continue;
		}
		_in = string_pos_ext("}", _f, i);
		if (_c == "}" || _in == 0) __dialogue_throw(_bad);
		_c = string_copy(_f, i + 1, _in - i - 1);
		i = _in + 1;
		_in = string_pos(":", _c);
		if (_in > 0) _c = string_copy(_c, 1, _in - 1);
		_in = string_split(_c, ",");
		if (string_trim(_in[0]) != "0" || array_length(_in) > 2) __dialogue_throw(_bad);
		_c = _v;
		if (array_length(_in) == 2) {
			_w = __dialogue_parse_number(_in[1]);
			if (_w == undefined || abs(_w) > 1000) __dialogue_throw(_bad);
			_in = string_repeat(" ", max(0, abs(_w) - string_length(_v)));
			_c = _w < 0 ? _v + _in : _in + _v;
		}
		_r += _c;
	}
	return _r;
}

global.__dialogue_ops = __dialogue_make_ops();

function __dialogue_make_ops() {
	var _r = {}, i, _l = [
		"Number.EqualTo", function(_a) { return bool(__dialogue_same(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1]))); },
		"Number.NotEqualTo", function(_a) { return bool(!__dialogue_same(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1]))); },
		"Number.Add", function(_a) { return __dialogue_f32(__dialogue_to_number(_a[0]) + __dialogue_to_number(_a[1])); },
		"Number.Minus", function(_a) { return __dialogue_f32(__dialogue_to_number(_a[0]) - __dialogue_to_number(_a[1])); },
		"Number.Multiply", function(_a) { return __dialogue_f32(__dialogue_to_number(_a[0]) * __dialogue_to_number(_a[1])); },
		"Number.Divide", function(_a) { return __dialogue_fdiv(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1])); },
		"Number.Modulo", function(_a) { return __dialogue_fmod(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1])); },
		"Number.UnaryMinus", function(_a) { return -__dialogue_to_number(_a[0]); },
		"Number.GreaterThan", function(_a) { return bool(__dialogue_less(__dialogue_to_number(_a[1]), __dialogue_to_number(_a[0]))); },
		"Number.GreaterThanOrEqualTo", function(_a) { return bool(__dialogue_less(__dialogue_to_number(_a[1]), __dialogue_to_number(_a[0])) || __dialogue_same(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1]))); },
		"Number.LessThan", function(_a) { return bool(__dialogue_less(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1]))); },
		"Number.LessThanOrEqualTo", function(_a) { return bool(__dialogue_less(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1])) || __dialogue_same(__dialogue_to_number(_a[0]), __dialogue_to_number(_a[1]))); },
		"String.EqualTo", function(_a) { return bool(__dialogue_to_text(_a[0]) == __dialogue_to_text(_a[1])); },
		"String.NotEqualTo", function(_a) { return bool(__dialogue_to_text(_a[0]) != __dialogue_to_text(_a[1])); },
		"String.Add", function(_a) { return __dialogue_to_text(_a[0]) + __dialogue_to_text(_a[1]); },
		"Bool.EqualTo", function(_a) { return bool(__dialogue_to_bool(_a[0]) == __dialogue_to_bool(_a[1])); },
		"Bool.NotEqualTo", function(_a) { return bool(__dialogue_to_bool(_a[0]) != __dialogue_to_bool(_a[1])); },
		"Bool.And", function(_a) { return bool(__dialogue_to_bool(_a[0]) && __dialogue_to_bool(_a[1])); },
		"Bool.Or", function(_a) { return bool(__dialogue_to_bool(_a[0]) || __dialogue_to_bool(_a[1])); },
		"Bool.Xor", function(_a) { return bool(__dialogue_to_bool(_a[0]) != __dialogue_to_bool(_a[1])); },
		"Bool.Not", function(_a) { return bool(!__dialogue_to_bool(_a[0])); },
		"Enum.EqualTo", function(_a) { return bool(is_string(_a[0]) ? _a[0] == __dialogue_to_text(_a[1]) : __dialogue_to_int(_a[0]) == __dialogue_to_int(_a[1])); },
		"Enum.NotEqualTo", function(_a) { return bool(is_string(_a[0]) ? _a[0] != __dialogue_to_text(_a[1]) : __dialogue_to_int(_a[0]) != __dialogue_to_int(_a[1])); },
		"random", function(_a) { return __dialogue_f32(random(0.99999994)); },
		"random_range", function(_a) {
			var _from = __dialogue_to_int(_a[0]), _to = __dialogue_to_int(_a[1]);
			if (_to < _from) __dialogue_throw("random_range() needs the smaller number first");
			return irandom_range(_from, _to);
		},
		"dice", function(_a) {
			var _n = __dialogue_to_int(_a[0]);
			if (_n < 0) __dialogue_throw("dice() needs a number of sides");
			return irandom(max(0, _n - 1)) + 1;
		},
		"min", function(_a) {
			var _x = __dialogue_to_number(_a[0]), _y = __dialogue_to_number(_a[1]);
			return (is_nan(_x) || __dialogue_less(_x, _y)) ? _x : _y;
		},
		"max", function(_a) {
			var _x = __dialogue_to_number(_a[0]), _y = __dialogue_to_number(_a[1]);
			return (is_nan(_x) || __dialogue_less(_y, _x)) ? _x : _y;
		},
		"round", function(_a) { return __dialogue_f32(__dialogue_whole(__dialogue_round(__dialogue_to_number(_a[0])))); },
		"round_places", function(_a) {
			var _n = __dialogue_to_int(_a[1]), _v = __dialogue_to_number(_a[0]);
			if (_n < 0 || _n > 15) __dialogue_throw("round_places() can round to 0 to 15 places");
			if (is_nan(_v) || __dialogue_endless(_v) || abs(_v) > 10000000000000000) return _v;
			return __dialogue_f32(__dialogue_round(_v * __dialogue_ten(_n)) / __dialogue_ten(_n));
		},
		"floor", function(_a) { return __dialogue_f32(__dialogue_whole(floor(__dialogue_to_number(_a[0])))); },
		"ceil", function(_a) { return __dialogue_f32(__dialogue_whole(ceil(__dialogue_to_number(_a[0])))); },
		"inc", function(_a) {
			var _v = __dialogue_to_number(_a[0]);
			return __dialogue_f32(__dialogue_whole(sign(__dialogue_frac_of(_v)) == 0 ? _v + 1 : ceil(_v)));
		},
		"dec", function(_a) {
			var _v = __dialogue_to_number(_a[0]);
			return __dialogue_f32(sign(__dialogue_frac_of(_v)) == 0 ? __dialogue_whole(_v) - 1 : __dialogue_whole(floor(_v)));
		},
		"decimal", function(_a) { return __dialogue_frac_of(__dialogue_to_number(_a[0])); },
		"int", function(_a) { return __dialogue_f32(__dialogue_whole(__dialogue_to_number(_a[0]))); },
		"string", function(_a) { return __dialogue_to_text(_a[0]); },
		"number", function(_a) { return __dialogue_to_number(_a[0]); },
		"bool", function(_a) { return __dialogue_to_bool(_a[0]); },
		"format_invariant", function(_a) { return __dialogue_to_text(_a[0]); },
		"format", function(_a) { return __dialogue_format(__dialogue_to_text(_a[0]), __dialogue_to_text(_a[1])); }
	];
	for (i = 0; i < array_length(_l); i += 2) _r[$ __DIALOGUE_KEY + _l[i]] = _l[i + 1];
	_r[$ __DIALOGUE_KEY + "random_range_float"] = _r[$ __DIALOGUE_KEY + "random_range"];
	return _r;
}

// ------------------------------------------------------------------ variables

function __dialogue_put(_s, _name, _v) {
	var _k = __DIALOGUE_KEY + _name, _was = _s.vars[$ _k];
	if (_was == undefined) array_push(_s.var_names, _name);
	_s.vars[$ _k] = _v;
	if (_s.watched == 0) return;
	var _f = _s.watchers[$ _k];
	if (_f != undefined) __dialogue_run(_f, [_name, _v]);
}

/// The value of a variable: stored, or its first value, or worked out. undefined when the story has no such variable
function __dialogue_value_of(_s, _name) {
	var _k = __DIALOGUE_KEY + _name, _v = _s.vars[$ _k];
	if (_v != undefined) return _v;
	_v = _s.program.initial[$ _k];
	if (_v != undefined) return _v;
	_v = _s.program.nodes[$ _k];
	if (_v == undefined || !__dialogue_is_smart(_v)) return undefined;
	return __dialogue_work_out(_s, _v);
}

function __dialogue_is_smart(_node) {
	var i;
	for (i = 0; i < array_length(_node.heads); i++) if (_node.heads[i][0] == "tags") return string_pos("Yarn.SmartVariable", _node.heads[i][1]) > 0;
	return false;
}

function __dialogue_count_of(_s, _name) {
	var _v = __dialogue_value_of(_s, _name);
	return _v == undefined ? 0 : __dialogue_to_number(_v);
}

/// The value of a smart variable. They can need each other 60 deep, and an error thrown through so many functions crashes GameMaker's
/// runner on Android, macOS and iOS. So each level catches its own error, keeps it in "broken" and returns; only the first one throws it
function __dialogue_work_out(_s, _node) {
	var _outer = _s.depth, _v = 0, _broken;
	if (_outer >= 60) {
		if (_s.broken == undefined) _s.broken = { __dialogue_message: "Smart variables need each other without end (" + _node.name + ")" };
		return 0;
	}
	if (_outer <= 0) _s.broken = undefined;
	_s.depth = _outer + 1;
	try { _v = __dialogue_work_through(_s, _node); } catch (_e) {
		if (_s.broken == undefined) _s.broken = _e;
	}
	_s.depth = _outer;
	if (_outer <= 0 && _s.broken != undefined) {
		_broken = _s.broken;
		_s.broken = undefined;
		throw _broken;
	}
	return _v;
}

/// Follows the instructions of a smart variable on a stack of its own
function __dialogue_work_through(_s, _node) {
	var _stack = [], _pc = 0, _c = _node.code, _n = array_length(_c), _i, _v, _steps = 0;
	while (_pc < _n) {
		if (_s.broken != undefined) return 0;
		_i = _c[_pc];
		_pc++;
		_steps++;
		if (_steps > DIALOGUE_STEP_LIMIT) __dialogue_throw("The smart variable " + _node.name + " never ends");
		switch (_i[0]) {
			case __DIALOGUE_OP.STRING: case __DIALOGUE_OP.NUMBER: case __DIALOGUE_OP.BOOL: array_push(_stack, _i[1]); break;
			case __DIALOGUE_OP.POP: __dialogue_pull(_stack); break;
			case __DIALOGUE_OP.CALL: __dialogue_do_call(_s, _stack, _i[1]); break;
			case __DIALOGUE_OP.GET:
				_v = __dialogue_value_of(_s, _i[1]);
				if (_v == undefined) __dialogue_throw("The variable " + _i[1] + " has no value");
				array_push(_stack, _v);
			break;
			case __DIALOGUE_OP.JUMP_FALSE: if (!__dialogue_to_bool(__dialogue_top(_stack))) _pc = _i[1]; break;
			case __DIALOGUE_OP.JUMP: _pc = _i[1]; break;
			default: _pc = _n; break;
		}
	}
	if (_s.broken != undefined) return 0;
	if (array_length(_stack) == 0) __dialogue_throw("The smart variable " + _node.name + " gives no value");
	return __dialogue_top(_stack);
}

/// Calls a function: its arguments are on the stack, with their number on top
/// The last value of a stack, and the same but taken away. Only the stack of a damaged file can be empty here
function __dialogue_top(_stack) {
	if (array_length(_stack) == 0) __dialogue_throw("The compiled story is damaged: a value is missing");
	return array_last(_stack);
}

function __dialogue_pull(_stack) {
	if (array_length(_stack) == 0) __dialogue_throw("The compiled story is damaged: a value is missing");
	return array_pop(_stack);
}

function __dialogue_enough(_stack, _count) {
	if (!is_numeric(_count) || is_bool(_count) || is_nan(_count) || _count < 0 || _count > array_length(_stack) || sign(frac(_count)) != 0) __dialogue_throw("The compiled story is damaged: a value is missing");
	return _count;
}

function __dialogue_do_call(_s, _stack, _name) {
	var _count = __dialogue_enough(_stack, __dialogue_pull(_stack)), _args, i, _f = global.__dialogue_ops[$ __DIALOGUE_KEY + _name], _d, _v, _t;
	_args = array_create(_count, 0);
	for (i = _count - 1; i >= 0; i--) _args[i] = array_pop(_stack);
	if (_f != undefined) {
		while (array_length(_args) < 2) array_push(_args, 0);      // only a damaged file gives too few
		array_push(_stack, _f(_args));
		return;
	}
	if (_name == "visited" || _name == "visited_count") {
		if (_count < 1) array_push(_args, "");
		_v = __dialogue_count_of(_s, __DIALOGUE_VISITS + __dialogue_to_text(_args[0]));
		array_push(_stack, _name == "visited" ? bool(_v > 0) : _v);
		return;
	}
	_d = global.__dialogue_functions[$ __DIALOGUE_KEY + _name];
	if (_d == undefined || _d.f == undefined) __dialogue_throw("The story calls the function " + _name + "(), and the game has none: use dialogue_function");
	if (_count != array_length(_d.args)) __dialogue_throw("The story gives " + _name + "() " + string(_count) + " values, and it takes " + string(array_length(_d.args)));
	for (i = 0; i < _count; i++) {
		_t = _d.args[i].name;
		if (_t == "String") _args[i] = __dialogue_to_text(_args[i]);
		else if (_t == "Number") _args[i] = __dialogue_to_number(_args[i]);
		else if (_t == "Bool") _args[i] = __dialogue_to_bool(_args[i]);
	}
	_v = __dialogue_from_gml(__dialogue_run(_d.f, _args));
	if (_v == undefined) __dialogue_throw("The game's function " + _name + "() gave no text, number or bool");
	_t = _d.result.name;
	array_push(_stack, _t == "String" ? __dialogue_to_text(_v) : (_t == "Number" ? __dialogue_to_number(_v) : (_t == "Bool" ? __dialogue_to_bool(_v) : _v)));
}

// ------------------------------------------------------------------ nodes

function __dialogue_enter(_s, _name, _clear) {
	var _n = _s.program.nodes[$ __DIALOGUE_KEY + _name];
	if (_n == undefined || (array_length(_n.name) > 0 && __dialogue_is_smart(_n))) __dialogue_throw("There is no node named \"" + _name + "\"");
	if (_clear) {
		_s.stack = [];
		_s.calls = [];
		_s.options = [];
	}
	_s.node = _n;
	_s.pc = 0;
	if (_s.on_start != undefined) __dialogue_run(_s.on_start, [_name]);
}

function __dialogue_leave(_s, _node) {
	var i;
	if (_s.on_end != undefined) __dialogue_run(_s.on_end, [_node.name]);
	for (i = 0; i < array_length(_node.heads); i++) if (_node.heads[i][0] == __DIALOGUE_H_TRACK) {
		__dialogue_put(_s, _node.heads[i][1], __dialogue_count_of(_s, _node.heads[i][1]) + 1);
		break;
	}
}

function __dialogue_go(_s, _name, _detour) {
	if (_detour) array_push(_s.calls, [_s.node.name, _s.pc]);
	else {
		__dialogue_leave(_s, _s.node);
		while (array_length(_s.calls) > 0) __dialogue_leave(_s, _s.program.nodes[$ __DIALOGUE_KEY + array_pop(_s.calls)[0]]);
	}
	__dialogue_enter(_s, _name, !_detour);
}

/// How well a node of a group fits now: { id, score, pass, fail, to, node }
function __dialogue_node_candidate(_s, _node, _to) {
	var _r = { id: _node.name, score: 0, pass: 0, fail: 0, to: _to, node: true }, i, j, _w, _v;
	for (i = 0; i < array_length(_node.heads); i++) {
		if (_node.heads[i][0] == __DIALOGUE_H_SCORE) _r.score = real(_node.heads[i][1]);
		else if (_node.heads[i][0] == __DIALOGUE_H_CONDITIONS && _node.heads[i][1] != "") {
			_w = string_split(_node.heads[i][1], ";");
			for (j = 0; j < array_length(_w); j++) {
				_v = __dialogue_value_of(_s, _w[j]);
				if (_v != undefined && __dialogue_to_bool(_v)) _r.pass++;
				else _r.fail++;
			}
		}
	}
	return _r;
}

/// Which of the candidates comes now. undefined: none can
function __dialogue_pick(_s, _list) {
	var _can = [], i, _c, _best, _v, _same, _by;
	if (!is_numeric(_s.picking)) {    // the game's own rule
		_v = [];
		for (i = 0; i < array_length(_list); i++) {
			_c = _list[i];
			array_push(_v, { index: i, id: _c.id, complexity: _c.score, passed: _c.pass, failed: _c.fail, views: __dialogue_count_of(_s, __DIALOGUE_VIEWS + _c.id), is_node: bool(_c.node) });
		}
		i = __dialogue_run(_s.picking, [_v]);
		if (!is_numeric(i) || i < 0) return undefined;
		if (i >= array_length(_list)) __dialogue_throw("The game's rule for dialogue_set_picking gave " + string(i) + ", and there are " + string(array_length(_list)) + " to pick from");
		return _list[floor(i)];
	}
	for (i = 0; i < array_length(_list); i++) if (_list[i].fail == 0) array_push(_can, _list[i]);
	if (array_length(_can) == 0) return undefined;
	_best = _can[0];
	if (_s.picking == DIALOGUE_PICK_FIRST) return _best;
	_by = _s.picking != DIALOGUE_PICK_BEST;
	_best.views = _by ? floor(__dialogue_count_of(_s, __DIALOGUE_VIEWS + _best.id)) : 0;
	_same = [_best];
	for (i = 1; i < array_length(_can); i++) {
		_c = _can[i];
		_c.views = _by ? floor(__dialogue_count_of(_s, __DIALOGUE_VIEWS + _c.id)) : 0;
		if (_c.views < _best.views || (_c.views == _best.views && _c.score > _best.score)) {
			_best = _c;
			_same = [_c];
		} else if (_c.views == _best.views && _c.score == _best.score) array_push(_same, _c);
	}
	if (_s.picking == DIALOGUE_PICK_FRESH_RANDOM) _best = _same[irandom(array_length(_same) - 1)];
	if (_by) __dialogue_put(_s, __DIALOGUE_VIEWS + _best.id, _best.views + 1);
	return _best;
}

// ------------------------------------------------------------------ what the game gets

/// The text of a line in the language of the story, before anything is filled in
function __dialogue_raw_text(_s, _id) {
	var _k = __DIALOGUE_KEY + _id, _l = _s.program.strings[$ _k], _t;
	if (_s.table != undefined) {
		_t = _s.table[$ _k];
		if (_t == undefined && _l != undefined && _l.shadow != "") _t = _s.table[$ __DIALOGUE_KEY + _l.shadow];
		if (_t != undefined) return _t;
	}
	if (_l == undefined) return _id;
	if (_l.text == undefined) _l = _s.program.strings[$ __DIALOGUE_KEY + _l.shadow];
	return (_l == undefined || _l.text == undefined) ? _id : _l.text;
}

function __dialogue_fill(_text, _with) {
	var i;
	for (i = 0; i < array_length(_with); i++) _text = string_replace_all(_text, "{" + string(i) + "}", _with[i]);
	return _text;
}

function __dialogue_make_line(_s, _type, _id, _with) {
	var _raw = __dialogue_fill(__dialogue_raw_text(_s, _id), _with), _m = __dialogue_markup(_raw, _s.language, true, _s.markers), _l = _s.program.strings[$ __DIALOGUE_KEY + _id], _who = "", _said = _m.text, i, _a;
	for (i = 0; i < array_length(_m.attributes); i++) {
		_a = _m.attributes[i];
		if (_a.name != "character") continue;
		_who = __dialogue_m_prop(_a.properties, "name");
		_who = _who == undefined ? "" : __dialogue_to_text(_who);
		_said = string_delete(_said, _a.position + 1, _a.length);
		break;
	}
	return { type: _type, id: _id, text: _m.text, character: _who, words: _said, attributes: _m.attributes, tags: _l == undefined ? [] : _l.tags, source: _raw, problem: _m.error };
}

/// Splits a command into words: "a b" is one word, \" is a quote
function __dialogue_words_of(_text) {
	var _r = [], _w = "", _has = false, _quoted = false, i, _n = string_length(_text), _c, _next;
	for (i = 1; i <= _n; i++) {
		_c = string_char_at(_text, i);
		if (_quoted && _c == "\\" && i < _n) {
			_next = string_char_at(_text, i + 1);
			if (_next == "\\" || _next == "\"") {
				_w += _next;
				i++;
				continue;
			}
		}
		if (_c == "\"") {
			_quoted = !_quoted;
			_has = true;
		} else if (!_quoted && __dialogue_is_space(ord(_c))) {
			if (_has) array_push(_r, _w);
			_w = "";
			_has = false;
		} else {
			_w += _c;
			_has = true;
		}
	}
	if (_has) array_push(_r, _w);
	return _r;
}

function __dialogue_make_command(_text) {
	var _w = __dialogue_words_of(_text), _name = array_length(_w) > 0 ? _w[0] : "";
	if (array_length(_w) > 0) array_delete(_w, 0, 1);
	return { type: DIALOGUE_COMMAND, text: _text, name: _name, args: _w };
}

/// The event that a story is at, made again from what is kept of it
function __dialogue_make_event(_s) {
	var _k = _s.at, i, _o;
	switch (_k[0]) {
		case DIALOGUE_LINE: return __dialogue_make_line(_s, DIALOGUE_LINE, _k[1], _k[2]);
		case DIALOGUE_COMMAND: return __dialogue_make_command(_k[1]);
		case DIALOGUE_ERROR: return { type: DIALOGUE_ERROR, text: _k[1] };
		case DIALOGUE_OPTIONS:
			var _r = { type: DIALOGUE_OPTIONS, options: [] };
			for (i = 0; i < array_length(_s.options); i++) {
				_o = __dialogue_make_line(_s, "option", _s.options[i][0], _s.options[i][1]);
				_o.index = i;
				_o.available = _s.options[i][3];
				array_push(_r.options, _o);
			}
			return _r;
	}
	return { type: DIALOGUE_END };
}

function __dialogue_pop_texts(_s, _count) {
	__dialogue_enough(_s.stack, _count);
	var _r = array_create(_count, ""), i;
	for (i = _count - 1; i >= 0; i--) _r[i] = __dialogue_to_text(__dialogue_pull(_s.stack));
	return _r;
}

function __dialogue_finish(_s) {
	_s.running = false;
	_s.node = undefined;
	_s.stack = [];
	_s.calls = [];
	_s.options = [];
	_s.at = [DIALOGUE_END];
}

/// Runs until there is something for the game. _s.at says what
function __dialogue_step(_s) {
	var _i, _steps = 0, _v, _t, i, _n, _can = [], _at, _list;
	while (true) {
		_steps++;
		if (_steps > DIALOGUE_STEP_LIMIT) __dialogue_throw("The story did " + string(DIALOGUE_STEP_LIMIT) + " steps without a line in the node \"" + _s.node.name + "\": it goes round in circles");
		_i = _s.pc < array_length(_s.node.code) ? _s.node.code[_s.pc] : [__DIALOGUE_OP.RETURN];
		_s.pc++;
		switch (_i[0]) {
			case __DIALOGUE_OP.LINE:
				_s.at = [DIALOGUE_LINE, _i[1], __dialogue_pop_texts(_s, _i[2])];
			return;
			case __DIALOGUE_OP.COMMAND:
				_t = _i[1];
				_v = __dialogue_pop_texts(_s, _i[2]);
				_list = array_create(_i[2], 0);
				for (i = 0; i < _i[2]; i++) _list[i] = string_last_pos("{" + string(i) + "}", _t);
				for (i = _i[2] - 1; i >= 0; i--) {
					_at = _list[i];
					if (_at > 0) _t = string_copy(_t, 1, _at - 1) + _v[i] + string_delete(_t, 1, _at + string_length(string(i)) + 1);
				}
				_n = __dialogue_make_command(_t);
				_v = _s.commands[$ __DIALOGUE_KEY + _n.name];
				if (_v != undefined) {
					if (__dialogue_run(_v, _n.args) != DIALOGUE_WAIT) {
						if (!_s.running) return;
						break;
					}
				}
				_s.at = [DIALOGUE_COMMAND, _t];
			return;
			case __DIALOGUE_OP.OPTION:
				_v = __dialogue_pop_texts(_s, _i[3]);
				_t = _i[4] ? __dialogue_to_bool(__dialogue_pull(_s.stack)) : bool(true);
				array_push(_s.options, [_i[1], _v, _i[2], _t]);
			break;
			case __DIALOGUE_OP.SHOW:
				if (array_length(_s.options) == 0) {
					__dialogue_finish(_s);
					return;
				}
				_s.at = [DIALOGUE_OPTIONS];
				_s.choosing = true;
			return;
			case __DIALOGUE_OP.STRING: case __DIALOGUE_OP.NUMBER: case __DIALOGUE_OP.BOOL: array_push(_s.stack, _i[1]); break;
			case __DIALOGUE_OP.JUMP_FALSE: if (!__dialogue_to_bool(__dialogue_top(_s.stack))) _s.pc = _i[1]; break;
			case __DIALOGUE_OP.JUMP: _s.pc = _i[1]; break;
			case __DIALOGUE_OP.PEEK_JUMP: _s.pc = max(0, __dialogue_to_int(__dialogue_top(_s.stack))); break;
			case __DIALOGUE_OP.POP: __dialogue_pull(_s.stack); break;
			case __DIALOGUE_OP.CALL: __dialogue_do_call(_s, _s.stack, _i[1]); break;
			case __DIALOGUE_OP.GET:
				_v = __dialogue_value_of(_s, _i[1]);
				if (_v == undefined) __dialogue_throw("The variable " + _i[1] + " has no value");
				array_push(_s.stack, _v);
			break;
			case __DIALOGUE_OP.SET: __dialogue_put(_s, _i[1], __dialogue_top(_s.stack)); break;
			case __DIALOGUE_OP.STOP:
				__dialogue_leave(_s, _s.node);
				while (array_length(_s.calls) > 0) __dialogue_leave(_s, _s.program.nodes[$ __DIALOGUE_KEY + array_pop(_s.calls)[0]]);
				__dialogue_finish(_s);
			return;
			case __DIALOGUE_OP.NODE: __dialogue_go(_s, _i[1], false); break;
			case __DIALOGUE_OP.PEEK_NODE: __dialogue_go(_s, __dialogue_to_text(__dialogue_top(_s.stack)), false); break;
			case __DIALOGUE_OP.DETOUR: __dialogue_go(_s, _i[1], true); break;
			case __DIALOGUE_OP.PEEK_DETOUR: __dialogue_go(_s, __dialogue_to_text(__dialogue_top(_s.stack)), true); break;
			case __DIALOGUE_OP.RETURN:
				__dialogue_leave(_s, _s.node);
				if (array_length(_s.calls) == 0) {
					__dialogue_finish(_s);
					return;
				}
				_v = array_pop(_s.calls);
				__dialogue_enter(_s, _v[0], false);
				_s.pc = _v[1];
			break;
			case __DIALOGUE_OP.CANDIDATE:
				_v = __dialogue_to_bool(__dialogue_pull(_s.stack));
				array_push(_can, { id: _i[1], score: _i[2], pass: _v ? 1 : 0, fail: _v ? 0 : 1, to: _i[3], node: false });
			break;
			case __DIALOGUE_OP.CANDIDATE_NODE:
				_n = _s.program.nodes[$ __DIALOGUE_KEY + _i[1]];
				if (_n == undefined) __dialogue_throw("There is no node named \"" + _i[1] + "\"");
				array_push(_can, __dialogue_node_candidate(_s, _n, _i[2]));
			break;
			case __DIALOGUE_OP.SELECT:
				_v = __dialogue_pick(_s, _can);
				_can = [];
				if (_v != undefined) array_push(_s.stack, _v.to);
				array_push(_s.stack, bool(_v != undefined));
			break;
			default: __dialogue_throw("The compiled story has an instruction that this version doesn't know");
		}
	}
}
