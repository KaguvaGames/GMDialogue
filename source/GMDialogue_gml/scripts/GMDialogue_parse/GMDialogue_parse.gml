// GMDialogue: turns the tokens of a .yarn file into a tree of nodes and statements.
// Internal: nothing in this file is meant to be called by a game.
// Follows the grammar of Yarn Spinner's compiler (MIT licence): see LICENSE-THIRD-PARTY.txt.

// kinds of statement
enum __DIALOGUE_S { LINE, IF, SET, OPTIONS, COMMAND, DECLARE, ENUM, JUMP, RETURN, GROUP, ONCE, BLOCK }
// kinds of expression
enum __DIALOGUE_X { NUMBER, STRING, BOOL, VAR, CALL, MEMBER, NEG, NOT, BINARY, PARENS }

#macro __DIALOGUE_DEEP 60    // statements or brackets inside each other: more than this is refused, so that no platform runs out of stack

/// Reads one file. Gives { name, b, tags, nodes, errors, notes }. Delete the buffer b afterwards: it is the text, for the places of later errors
function __dialogue_parse(_name, _text) {
	var _lx = __dialogue_lex(_text);
	var _p = { b: _lx.b, toks: _lx.toks, i: 0, errors: _lx.errors, cursed: {}, notes: [], deep: 0, stuck: undefined, command_line: -1, command_text: "", nodes: [], tags: [], file: _name };
	var _i;
	for (_i = 0; _i < array_length(_lx.errors); _i++) _p.cursed[$ string(_lx.errors[_i].line)] = true;
	try {
		__dialogue_parse_file(_p);
	} catch (_e) {
		buffer_delete(_lx.b);
		throw _e;
	}
	return { name: _name, b: _lx.b, tags: _p.tags, nodes: _p.nodes, errors: _p.errors, notes: _p.notes };
}

function __dialogue_column(_b, _at) {
	var _n = 0, _v;
	while (_at > 0) {
		_at--;
		_v = buffer_peek(_b, _at, buffer_u8);
		if (_v == 10 || _v == 13) break;
		if (_v < 128 || _v >= 192) _n++;
	}
	return _n;
}

function __dialogue_p_kind(_p, _ahead = 0) {
	var _t = _p.toks, _n = _p.i + _ahead;
	return _n < array_length(_t) ? _t[_n].k : __DIALOGUE_TK.EOF;
}
function __dialogue_p_token(_p) { return _p.toks[min(_p.i, array_length(_p.toks) - 1)]; }
function __dialogue_p_text(_p, _t) { return __dialogue_piece(_p.b, _t.s, _t.e); }

// After an error nothing is thrown: thrown from deep inside, an error can crash the runner on Apple systems. Instead the reader is "stuck":
// it sees only the end of the file, so all functions come back by themselves, and __dialogue_p_unstick goes on from the place of the error.

/// Records an error (one a line) and leaves the statement
function __dialogue_p_fail(_p, _message, _code = "YS0005", _t = undefined) {
	if (_p.stuck != undefined) return;
	_t ??= __dialogue_p_token(_p);
	__dialogue_p_error(_p, _message, _code, _t);
	_p.stuck = { line: _t.l, i: _p.i };
	_p.i = array_length(_p.toks);
}

/// Back to the place of the error. Gives its line
function __dialogue_p_unstick(_p) {
	var _line = _p.stuck.line;
	_p.i = _p.stuck.i;
	_p.stuck = undefined;
	_p.deep = 0;
	return _line;
}

function __dialogue_p_error(_p, _message, _code, _t) {
	if (_p.stuck != undefined || _p.cursed[$ string(_t.l)] != undefined) return;
	_p.cursed[$ string(_t.l)] = true;
	array_push(_p.errors, { code: _code, line: _t.l, at: _t.s, message: (_code == "YS0005" ? "Syntax error: " : "") + _message });
}

function __dialogue_p_note(_p, _code, _line, _at, _message) { if (_p.stuck == undefined) array_push(_p.notes, { code: _code, line: _line, at: _at, message: _message }); }

function __dialogue_p_shown(_p) {
	var _t = __dialogue_p_token(_p);
	switch (_t.k) {
		case __DIALOGUE_TK.EOF: return "the end of the file";
		case __DIALOGUE_TK.NEWLINE: case __DIALOGUE_TK.COMMAND_NEWLINE: return "the end of the line";
		case __DIALOGUE_TK.INDENT: return "a deeper line";
		case __DIALOGUE_TK.DEDENT: case __DIALOGUE_TK.BLANK: return "the end of the block";
	}
	return "'" + __dialogue_p_text(_p, _t) + "'";
}

/// Does a node begin somewhere after here?
function __dialogue_p_has_body(_p) {
	for (var i = _p.i; i < array_length(_p.toks); i++) if (_p.toks[i].k == __DIALOGUE_TK.BODY_START) return true;
	return false;
}

function __dialogue_p_expect(_p, _k, _what) {
	var _t = __dialogue_p_token(_p);
	if (_t.k != _k) {
		if (_t.k == __DIALOGUE_TK.EOF || (_k == __DIALOGUE_TK.DELIMITER && !__dialogue_p_has_body(_p))) __dialogue_p_fail(_p, "Missing node delimiter", "YS0004");
		if (_t.k == __DIALOGUE_TK.COMMAND_NEWLINE) __dialogue_p_fail(_p, "Unclosed command: missing >>", "YS0006");
		__dialogue_p_fail(_p, "Expected " + _what + ", not " + __dialogue_p_shown(_p));
	}
	_p.i++;
	return _t;
}

function __dialogue_p_deeper(_p) {
	_p.deep++;
	if (_p.deep > __DIALOGUE_DEEP) {
		__dialogue_p_fail(_p, "Too many blocks or brackets inside each other (the limit is " + string(__DIALOGUE_DEEP) + ")");
	}
}

// ------------------------------------------------------------------ nodes

function __dialogue_parse_file(_p) {
	while (__dialogue_p_kind(_p) == __DIALOGUE_TK.HASHTAG) {
		_p.i++;
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.HASHTAG_TEXT) {
			array_push(_p.tags, __dialogue_p_text(_p, __dialogue_p_token(_p)));
			_p.i++;
		}
	}
	if (__dialogue_p_kind(_p) == __DIALOGUE_TK.EOF) {
		__dialogue_p_error(_p, "There is no node in this file", "YS0005", __dialogue_p_token(_p));
		return;
	}
	while (__dialogue_p_kind(_p) != __DIALOGUE_TK.EOF) __dialogue_parse_node(_p);
}

function __dialogue_parse_node(_p) {
	var _first = __dialogue_p_token(_p), _nd = { line: _first.l, at: _first.s, title: "", titles: 0, title_line: 0, title_at: 0, subtitle: "", subtitle_line: 0, heads: [], whens: [], body: [],
		group: "", unique: "", file: _p.file, nr: 0, track: "" };
	var _t, _k, _w;
	while (_p.stuck == undefined && __dialogue_p_kind(_p) != __DIALOGUE_TK.BODY_START) {
		_t = __dialogue_p_token(_p);
		_k = _t.k;
		_p.i++;
		if (_k == __DIALOGUE_TK.TITLE) {
			__dialogue_p_expect(_p, __DIALOGUE_TK.DELIMITER, "':'");
			if (__dialogue_p_kind(_p) != __DIALOGUE_TK.ID) __dialogue_p_fail(_p, "Nodes must have a title", "YS0051", _t);
			_w = __dialogue_p_text(_p, __dialogue_p_token(_p));
			_p.i++;
			if (_nd.titles == 0) {
				_nd.title = _w;
				_nd.title_line = _t.l;
				_nd.title_at = _t.s;
			} else __dialogue_p_error(_p, "Nodes must have a single title header", "YS0052", _t);
			_nd.titles++;
			__dialogue_p_expect(_p, __DIALOGUE_TK.NEWLINE, "the end of the line after the title");
		} else if (_k == __DIALOGUE_TK.WHEN) {
			__dialogue_p_expect(_p, __DIALOGUE_TK.DELIMITER, "':'");
			_w = { e: undefined, always: false, once: false, line: _t.l, at: _t.s };
			_k = __dialogue_p_kind(_p);
			if (_k == __DIALOGUE_TK.ALWAYS) {
				_w.always = true;
				_p.i++;
			} else if (_k == __DIALOGUE_TK.ONCE) {
				_w.once = true;
				_p.i++;
				if (__dialogue_p_kind(_p) == __DIALOGUE_TK.IF) {
					_p.i++;
					_w.e = __dialogue_parse_expr(_p);
				}
			} else _w.e = __dialogue_parse_expr(_p);
			array_push(_nd.whens, _w);
			__dialogue_p_expect(_p, __DIALOGUE_TK.NEWLINE, "the end of the line after the condition");
		} else if (_k == __DIALOGUE_TK.ID) {
			_w = { key: __dialogue_p_text(_p, _t), value: "", line: _t.l, at: _t.s };
			__dialogue_p_expect(_p, __DIALOGUE_TK.DELIMITER, "':' after " + _w.key);
			if (__dialogue_p_kind(_p) == __DIALOGUE_TK.HEADER_TEXT) {
				_w.value = string_trim_start(__dialogue_p_text(_p, __dialogue_p_token(_p)));
				_p.i++;
				if (__dialogue_p_kind(_p) == __DIALOGUE_TK.HEADER_TEXT) __dialogue_p_fail(_p, "A header can't have a '/' in its value");
			}
			if (_w.key == "subtitle" && _nd.subtitle_line == 0) {
				_nd.subtitle = string_trim(_w.value);
				_nd.subtitle_line = _t.l;
			}
			if (_w.key == "tracking" && _nd.track == "") _nd.track = string_trim(_w.value);
			array_push(_nd.heads, _w);
		} else {
			_p.i--;
			if (_k == __DIALOGUE_TK.EOF) __dialogue_p_fail(_p, "Missing node delimiter", "YS0004");
			__dialogue_p_fail(_p, "Expected a header or '---', not " + __dialogue_p_shown(_p));
		}
	}
	if (_p.stuck == undefined) {
		_p.i++;
		if (_nd.titles == 0) __dialogue_p_error(_p, "Nodes must have a title", "YS0051", __dialogue_p_token(_p));
		__dialogue_parse_body(_p, _nd.body);
		__dialogue_p_expect(_p, __DIALOGUE_TK.BODY_END, "'==='");
	}
	if (_p.stuck != undefined) {
		__dialogue_p_unstick(_p);
		while (__dialogue_p_kind(_p) != __DIALOGUE_TK.BODY_END && __dialogue_p_kind(_p) != __DIALOGUE_TK.EOF) _p.i++;
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.BODY_END) _p.i++;
	}
	_p.deep = 0;
	_nd.nr = array_length(_p.nodes);
	array_push(_p.nodes, _nd);
}

/// The statements of a node. A broken one is left out, and reading goes on at the next line
function __dialogue_parse_body(_p, _out) {
	var _k, _r, _at, _limit = array_length(_p.toks) + 4;
	repeat (_limit) {
		_k = __dialogue_p_kind(_p);
		if (_k == __DIALOGUE_TK.BODY_END || _k == __DIALOGUE_TK.EOF) return;
		if (_k == __DIALOGUE_TK.DEDENT || _k == __DIALOGUE_TK.BLANK) {
			_p.i++;
			continue;
		}
		_r = __dialogue_parse_statement(_p);
		if (_p.stuck == undefined) {
			array_push(_out, _r);
			continue;
		}
		_at = max(__dialogue_p_unstick(_p), __dialogue_p_token(_p).l);
		while (__dialogue_p_token(_p).l <= _at && __dialogue_p_kind(_p) != __DIALOGUE_TK.BODY_END && __dialogue_p_kind(_p) != __DIALOGUE_TK.EOF) _p.i++;
	}
}

/// Statements up to a word such as <<else>> or the end of the block. That end isn't taken
function __dialogue_parse_until(_p, _out) {
	var _k, _n, _limit = array_length(_p.toks) + 4;
	repeat (_limit) {
		_k = __dialogue_p_kind(_p);
		if (_k == __DIALOGUE_TK.COMMAND_START) {
			_n = __dialogue_p_kind(_p, 1);
			if (_n == __DIALOGUE_TK.ELSE || _n == __DIALOGUE_TK.ELSEIF || _n == __DIALOGUE_TK.ENDIF || _n == __DIALOGUE_TK.ENDONCE) return;
		} else if (_k == __DIALOGUE_TK.DEDENT || _k == __DIALOGUE_TK.BODY_END || _k == __DIALOGUE_TK.EOF) return;
		array_push(_out, __dialogue_parse_statement(_p));
	}
}

// ------------------------------------------------------------------ statements

function __dialogue_parse_statement(_p) {
	var _t = __dialogue_p_token(_p), _k = _t.k, _r;
	if (_k == __DIALOGUE_TK.TEXT || _k == __DIALOGUE_TK.EXPR_START) return __dialogue_parse_line(_p);
	if (_k == __DIALOGUE_TK.ARROW || _k == __DIALOGUE_TK.GROUP_ARROW) return __dialogue_parse_items(_p, _k);
	if (_k == __DIALOGUE_TK.INDENT) {
		_p.i++;
		__dialogue_p_deeper(_p);
		_r = { k: __DIALOGUE_S.BLOCK, line: _t.l, body: [] };
		__dialogue_parse_until(_p, _r.body);
		if (__dialogue_p_kind(_p) != __DIALOGUE_TK.DEDENT) __dialogue_p_scope(_p, _t);
		_p.i++;
		_p.deep--;
		return _r;
	}
	if (_k == __DIALOGUE_TK.EOF) __dialogue_p_fail(_p, "Missing node delimiter", "YS0004");
	if (_k != __DIALOGUE_TK.COMMAND_START) __dialogue_p_fail(_p, "Unexpected " + __dialogue_p_shown(_p));
	var _end = -1;
	_p.i++;
	_k = __dialogue_p_kind(_p);
	switch (_k) {
		case __DIALOGUE_TK.IF: return __dialogue_parse_if(_p, _t);
		case __DIALOGUE_TK.ONCE: return __dialogue_parse_once(_p, _t);
		case __DIALOGUE_TK.ENUM: return __dialogue_parse_enum(_p, _t);
		case __DIALOGUE_TK.SET:
			_p.i++;
			_r = { k: __DIALOGUE_S.SET, line: _t.l, at: _t.s, v: __dialogue_p_variable(_p), op: 0, e: undefined };
			_r.op = __dialogue_p_kind(_p);
			if (_r.op != __DIALOGUE_TK.ASSIGN && (_r.op < __DIALOGUE_TK.ADD_SET || _r.op > __DIALOGUE_TK.DIV_SET)) __dialogue_p_fail(_p, "Expected '=' or 'to' after " + _r.v + ", not " + __dialogue_p_shown(_p));
			_p.i++;
			_r.e = __dialogue_parse_expr(_p);
		break;
		case __DIALOGUE_TK.DECLARE:
			_p.i++;
			_r = { k: __DIALOGUE_S.DECLARE, line: _t.l, at: _t.s, v: "", v_at: __dialogue_p_token(_p).s, e: undefined, type: "" };
			_r.v = __dialogue_p_variable(_p);
			if (__dialogue_p_kind(_p) == __DIALOGUE_TK.COMMAND_END) __dialogue_p_fail(_p, "The declared variable " + _r.v + " needs a first value: <<declare " + _r.v + " = 0>>", "YS0006");
			__dialogue_p_expect(_p, __DIALOGUE_TK.ASSIGN, "'=' after " + _r.v);
			_r.e = __dialogue_parse_expr(_p);
			if (__dialogue_p_kind(_p) == __DIALOGUE_TK.AS) {
				_p.i++;
				_r.type = __dialogue_p_text(_p, __dialogue_p_expect(_p, __DIALOGUE_TK.FUNC_ID, "a type after 'as'"));
			}
		break;
		case __DIALOGUE_TK.JUMP:
		case __DIALOGUE_TK.DETOUR:
			_p.i++;
			_r = { k: __DIALOGUE_S.JUMP, line: _t.l, at: _t.s, detour: _k == __DIALOGUE_TK.DETOUR, to: "", to_at: __dialogue_p_token(_p).s, e: undefined };
			if (__dialogue_p_kind(_p) == __DIALOGUE_TK.EXPR_START) {
				_p.i++;
				_r.e = __dialogue_parse_expr(_p);
				__dialogue_p_expect(_p, __DIALOGUE_TK.EXPR_END, "'}'");
			} else _r.to = __dialogue_p_text(_p, __dialogue_p_expect(_p, __DIALOGUE_TK.ID, "the name of a node"));
		break;
		case __DIALOGUE_TK.RETURN:
			_p.i++;
			_r = { k: __DIALOGUE_S.RETURN, line: _t.l };
		break;
		case __DIALOGUE_TK.COMMAND_TEXT:
		case __DIALOGUE_TK.EXPR_START:
			_r = { k: __DIALOGUE_S.COMMAND, line: _t.l, at: _t.s, parts: [], tags: [] };
			var _from = __dialogue_p_token(_p).s;
			__dialogue_parse_parts(_p, _r.parts, __DIALOGUE_TK.COMMAND_TEXT);
			_p.command_line = _t.l;
			_end = _p.toks[min(_p.i, array_length(_p.toks)) - 1].e;
			_p.command_text = __dialogue_trim(__dialogue_piece(_p.b, _from, _end));
			if (__dialogue_starts(_p.command_text, "<")) __dialogue_p_note(_p, "YS0064", _t.l, _t.s, "Command \"<<" + string_replace_all(_p.command_text, "<", "") + ">>\" has extra chevrons on the same line as it.");
		break;
		case __DIALOGUE_TK.COMMAND_END: __dialogue_p_fail(_p, "Command text expected"); break;
		case __DIALOGUE_TK.ELSE: case __DIALOGUE_TK.ELSEIF: __dialogue_p_fail(_p, "Unexpected <<" + __dialogue_p_text(_p, __dialogue_p_token(_p)) + ">>: it needs an <<if>> before it, and only one <<else>> is allowed"); break;
		default: __dialogue_p_fail(_p, "Unexpected " + __dialogue_p_shown(_p) + " in a command", _k == __DIALOGUE_TK.COMMAND_NEWLINE ? "YS0006" : "YS0005"); break;
	}
	if (_p.stuck != undefined) return undefined;
	__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
	if (_r.k == __DIALOGUE_S.COMMAND) __dialogue_parse_tags(_p, _r.tags);
	return _r;
}

function __dialogue_p_variable(_p) {
	if (__dialogue_p_kind(_p) == __DIALOGUE_TK.FUNC_ID) __dialogue_p_fail(_p, "Variable names need to start with a $");
	return __dialogue_p_text(_p, __dialogue_p_expect(_p, __DIALOGUE_TK.VAR_ID, "a variable"));
}

/// Text with {expressions} in it: an array of texts and expressions, one after another
function __dialogue_parse_parts(_p, _parts, _text_kind) {
	var _k = __dialogue_p_kind(_p), _was = false, _s;
	while (_k == _text_kind || _k == __DIALOGUE_TK.EXPR_START) {
		if (_k == _text_kind) {
			_s = __dialogue_p_text(_p, __dialogue_p_token(_p));
			_p.i++;
			if (_was) _parts[array_length(_parts) - 1] += _s;
			else array_push(_parts, _s);
			_was = true;
		} else {
			_p.i++;
			array_push(_parts, __dialogue_parse_expr(_p));
			__dialogue_p_expect(_p, __DIALOGUE_TK.EXPR_END, "'}'");
			_was = false;
		}
		_k = __dialogue_p_kind(_p);
	}
}

function __dialogue_parse_tags(_p, _tags) {
	while (__dialogue_p_kind(_p) == __DIALOGUE_TK.HASHTAG) {
		_p.i++;
		var _t = __dialogue_p_expect(_p, __DIALOGUE_TK.HASHTAG_TEXT, "the text of a tag");
		array_push(_tags, { text: __dialogue_p_text(_p, _t), at: _t.s, line: _t.l });
	}
}

function __dialogue_parse_line(_p) {
	var _t = __dialogue_p_token(_p), _r = { k: __DIALOGUE_S.LINE, line: _t.l, at: _t.s, parts: [], cond: undefined, once: false, is_cond: false, tags: [], id: "", last: false, count: 0, crc: "" }, _end;
	__dialogue_parse_parts(_p, _r.parts, __DIALOGUE_TK.TEXT);
	_end = _p.toks[min(_p.i, array_length(_p.toks)) - 1].e;
	if (__dialogue_p_kind(_p) == __DIALOGUE_TK.COMMAND_START) {
		var _start = __dialogue_p_token(_p), _k = __dialogue_p_kind(_p, 1);
		if (_k != __DIALOGUE_TK.IF && _k != __DIALOGUE_TK.ONCE) {
			var _from = _start.s;
			while (__dialogue_p_kind(_p) != __DIALOGUE_TK.COMMAND_END && __dialogue_p_kind(_p) != __DIALOGUE_TK.NEWLINE && __dialogue_p_kind(_p) != __DIALOGUE_TK.COMMAND_NEWLINE && __dialogue_p_kind(_p) != __DIALOGUE_TK.EOF) _p.i++;
			__dialogue_p_fail(_p, "Command \"" + __dialogue_piece(_p.b, _from, __dialogue_p_kind(_p) == __DIALOGUE_TK.COMMAND_END ? __dialogue_p_token(_p).e : __dialogue_p_token(_p).s) + "\" found following a line of dialogue. Commands should start on a new line.", "YS0020", _start);
		}
		_p.i += 2;
		_r.is_cond = true;
		_r.once = _k == __DIALOGUE_TK.ONCE;
		if (_r.once) {
			if (__dialogue_p_kind(_p) == __DIALOGUE_TK.IF) {
				_p.i++;
				_r.cond = __dialogue_parse_expr(_p);
			}
		} else _r.cond = __dialogue_parse_expr(_p);
		__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
	}
	__dialogue_parse_tags(_p, _r.tags);
	__dialogue_p_expect(_p, __DIALOGUE_TK.NEWLINE, "the end of the line");
	if (_p.stuck == undefined) __dialogue_p_check_line(_p, _t, __dialogue_trim(__dialogue_piece(_p.b, _t.s, _end)));
	return _r;
}

/// Lines that look like a command with a mistake in it
function __dialogue_p_check_line(_p, _t, _text) {
	var _n = string_length(_text), _open = 0, _close = 0, i;
	if (_n == 0) return;
	if (_p.command_line == _t.l) {
		if (string_replace_all(_text, ">", "") == "") __dialogue_p_note(_p, "YS0064", _t.l, _t.s, "Command \"<<" + _p.command_text + ">>\" has extra chevrons on the same line as it.");
		else __dialogue_p_note(_p, "YS0019", _t.l, _t.s, "Dialogue \"" + _text + "\" content found following a command. Commands should be on their own line.");
		return;
	}
	while (_open < _n && string_char_at(_text, _open + 1) == "<") _open++;
	while (_close < _n - 2 && string_char_at(_text, _n - _close) == ">") _close++;
	if (_open == 1 && _close == 1) __dialogue_p_note(_p, "YS0048", _t.l, _t.s, "Line " + _text + " has single '<' and '>' wrapping it. Did you mean to make this a command?");
	else if (_open <= 1 && _close == 2) __dialogue_p_note(_p, "YS0021", _t.l, _t.s, "Stray '>>' without matching '<<'. Did you forget to open the command?");
	else if (_open + _close == 0) {
		i = string_pos(" ", _text);
		if (i == 0) return;
		var _w = string_copy(_text, 1, i - 1);
		if (_w != "set" && _w != "declare" && _w != "jump" && _w != "detour") return;
		// is it a whole command when << and >> are put around it?
		var _try = __dialogue_parse("", "title: x\n---\n<<" + _text + ">>\n===\n");
		buffer_delete(_try.b);
		if (array_length(_try.errors) > 0 || array_length(_try.nodes) != 1 || array_length(_try.nodes[0].body) != 1) return;
		__dialogue_p_note(_p, "YS0022", _t.l, _t.s, "'" + _w + "' command must be enclosed in '<<' and '>>'. Did you mean '<<" + _w + " ...'?");
	}
}

/// Options (->) or a line group (=>)
function __dialogue_parse_items(_p, _arrow) {
	var _r = { k: _arrow == __DIALOGUE_TK.ARROW ? __DIALOGUE_S.OPTIONS : __DIALOGUE_S.GROUP, line: __dialogue_p_token(_p).l, items: [] }, _it, _t;
	while (__dialogue_p_kind(_p) == _arrow) {
		_p.i++;
		if (__dialogue_p_kind(_p) != __DIALOGUE_TK.TEXT && __dialogue_p_kind(_p) != __DIALOGUE_TK.EXPR_START) __dialogue_p_fail(_p, "Expected text after '" + (_arrow == __DIALOGUE_TK.ARROW ? "->" : "=>") + "', not " + __dialogue_p_shown(_p));
		_it = { ln: __dialogue_parse_line(_p), body: [] };
		array_push(_r.items, _it);
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.INDENT) {
			_t = __dialogue_p_token(_p);
			_p.i++;
			__dialogue_p_deeper(_p);
			__dialogue_parse_until(_p, _it.body);
			if (__dialogue_p_kind(_p) != __DIALOGUE_TK.DEDENT) __dialogue_p_scope(_p, _t);
			_p.i++;
			_p.deep--;
		}
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.BLANK) {
			_p.i++;
			break;
		}
	}
	return _r;
}

/// A block that ends in the wrong place
function __dialogue_p_scope(_p, _t) {
	if (__dialogue_p_kind(_p) == __DIALOGUE_TK.EOF) __dialogue_p_fail(_p, "Missing node delimiter", "YS0004");
	__dialogue_p_fail(_p, "Unexpected " + (__dialogue_p_kind(_p) == __DIALOGUE_TK.COMMAND_START ? "<<" + __dialogue_p_text(_p, _p.toks[_p.i + 1]) + ">>" : __dialogue_p_shown(_p)) + " inside the block that starts on line " + string(_t.l));
}

function __dialogue_parse_if(_p, _t) {
	var _r = { k: __DIALOGUE_S.IF, line: _t.l, at: _t.s, clauses: [] }, _k = __DIALOGUE_TK.IF, _c, _done = false;
	__dialogue_p_deeper(_p);
	while (_p.stuck == undefined && _k != __DIALOGUE_TK.ENDIF) {
		if (_done) __dialogue_p_fail(_p, "More than one <<else>> statement in an <<if>> statement isn't allowed");
		_c = { e: undefined, body: [], line: __dialogue_p_token(_p).l };
		_p.i++;
		if (_k == __DIALOGUE_TK.ELSE) _done = true;
		else _c.e = __dialogue_parse_expr(_p);
		__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
		array_push(_r.clauses, _c);
		__dialogue_parse_until(_p, _c.body);
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.EOF) __dialogue_p_fail(_p, "Missing node delimiter", "YS0004");
		_k = __dialogue_p_kind(_p) == __DIALOGUE_TK.COMMAND_START ? __dialogue_p_kind(_p, 1) : -1;
		if (_k == -1 || _k == __DIALOGUE_TK.ENDONCE) __dialogue_p_fail(_p, "Unclosed scope: expected an <<endif>> to match the <<if>> statement on line " + string(_t.l), "YS0007");
		_p.i++;
	}
	_p.i++;
	__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
	_p.deep--;
	return _r;
}

function __dialogue_parse_once(_p, _t) {
	var _r = { k: __DIALOGUE_S.ONCE, line: _t.l, at: _t.s, e: undefined, body: [], alt: undefined }, _k;
	__dialogue_p_deeper(_p);
	_p.i++;
	if (__dialogue_p_kind(_p) == __DIALOGUE_TK.IF) {
		_p.i++;
		_r.e = __dialogue_parse_expr(_p);
	}
	__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
	__dialogue_parse_until(_p, _r.body);
	if (__dialogue_p_kind(_p) == __DIALOGUE_TK.COMMAND_START && __dialogue_p_kind(_p, 1) == __DIALOGUE_TK.ELSE) {
		_p.i += 2;
		__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
		_r.alt = [];
		__dialogue_parse_until(_p, _r.alt);
	}
	if (__dialogue_p_kind(_p) == __DIALOGUE_TK.EOF) __dialogue_p_fail(_p, "Missing node delimiter", "YS0004");
	_k = __dialogue_p_kind(_p) == __DIALOGUE_TK.COMMAND_START ? __dialogue_p_kind(_p, 1) : -1;
	if (_k != __DIALOGUE_TK.ENDONCE) __dialogue_p_fail(_p, "Unclosed scope: expected an <<endonce>> to match the <<once>> statement on line " + string(_t.l), "YS0007");
	_p.i += 2;
	__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
	_p.deep--;
	return _r;
}

function __dialogue_parse_enum(_p, _t) {
	_p.i++;
	var _r = { k: __DIALOGUE_S.ENUM, line: _t.l, at: _t.s, title: __dialogue_p_text(_p, __dialogue_p_expect(_p, __DIALOGUE_TK.ID, "the name of the enum")), cases: [] }, _c;
	__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
	repeat (array_length(_p.toks)) {
		if (_p.stuck != undefined) return _r;
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.INDENT || __dialogue_p_kind(_p) == __DIALOGUE_TK.DEDENT) {
			_p.i++;
			continue;
		}
		_c = __dialogue_p_token(_p);
		__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_START, "<<case>> or <<endenum>>");
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.ENDENUM && array_length(_r.cases) > 0) {
			_p.i++;
			__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
			return _r;
		}
		if (array_length(_r.cases) == 0 && __dialogue_p_kind(_p) != __DIALOGUE_TK.CASE) __dialogue_p_fail(_p, "An enum needs at least one <<case>>", "YS0006");
		__dialogue_p_expect(_p, __DIALOGUE_TK.CASE, "<<case>>");
		_c = { title: __dialogue_p_text(_p, __dialogue_p_expect(_p, __DIALOGUE_TK.FUNC_ID, "the name of the case")), line: _c.l, at: _c.s, e: undefined };
		if (__dialogue_p_kind(_p) == __DIALOGUE_TK.ASSIGN) {
			_p.i++;
			_c.e = __dialogue_parse_value(_p);
		}
		array_push(_r.cases, _c);
		__dialogue_p_expect(_p, __DIALOGUE_TK.COMMAND_END, "'>>'");
	}
	return _r;
}

// ------------------------------------------------------------------ expressions

/// How tightly an operator binds, 0 when the token isn't one
function __dialogue_binds(_k) {
	if (_k >= __DIALOGUE_TK.MUL && _k <= __DIALOGUE_TK.MOD) return 5;
	if (_k == __DIALOGUE_TK.ADD || _k == __DIALOGUE_TK.SUB) return 4;
	if (_k == __DIALOGUE_TK.LE || _k == __DIALOGUE_TK.GE || _k == __DIALOGUE_TK.LT || _k == __DIALOGUE_TK.GT) return 3;
	if (_k == __DIALOGUE_TK.EQ || _k == __DIALOGUE_TK.NE) return 2;
	if (_k == __DIALOGUE_TK.AND || _k == __DIALOGUE_TK.OR || _k == __DIALOGUE_TK.XOR) return 1;
	return 0;
}

function __dialogue_parse_expr(_p, _least = 1) {
	__dialogue_p_deeper(_p);
	var _a = __dialogue_parse_unary(_p), _k = __dialogue_p_kind(_p), _b = __dialogue_binds(_k), _right, _start = _a.at, _line = _a.line, _depth = 1;
	while (_b >= _least && _b > 0) {
		_p.i++;
		_right = __dialogue_parse_expr(_p, _b + 1);
		_a = { k: __DIALOGUE_X.BINARY, op: _k, a: _a, b: _right, line: _line, at: _start, e: _right.e, t: undefined, src: "", deep: max(_a.deep, _right.deep) + 1 };
		if (_a.deep > 250) __dialogue_p_fail(_p, "This expression is too long");
		_k = __dialogue_p_kind(_p);
		_b = __dialogue_binds(_k);
	}
	if (_least == 1) _a.src = __dialogue_piece(_p.b, _a.at, _a.e);
	_p.deep--;
	return _a;
}

function __dialogue_parse_unary(_p) {
	var _t = __dialogue_p_token(_p), _k = _t.k, _a;
	if (_k == __DIALOGUE_TK.SUB || _k == __DIALOGUE_TK.NOT) {
		_p.i++;
		__dialogue_p_deeper(_p);
		_a = __dialogue_parse_unary(_p);
		_p.deep--;
		return { k: _k == __DIALOGUE_TK.SUB ? __DIALOGUE_X.NEG : __DIALOGUE_X.NOT, a: _a, line: _t.l, at: _t.s, e: _a.e, t: undefined, src: "", deep: _a.deep + 1 };
	}
	if (_k == __DIALOGUE_TK.LPAREN) {
		_p.i++;
		_a = __dialogue_parse_expr(_p);
		var _end = __dialogue_p_expect(_p, __DIALOGUE_TK.RPAREN, "')'");
		return { k: __DIALOGUE_X.PARENS, a: _a, line: _t.l, at: _t.s, e: _end.e, t: undefined, src: "", deep: _a.deep + 1 };
	}
	return __dialogue_parse_value(_p);
}

function __dialogue_parse_value(_p) {
	var _t = __dialogue_p_token(_p), _k = _t.k, _r = { k: __DIALOGUE_X.NUMBER, v: 0, line: _t.l, at: _t.s, e: _t.e, t: undefined, src: "", deep: 1 }, _n;
	switch (_k) {
		case __DIALOGUE_TK.NUMBER: _r.v = __dialogue_parse_number(__dialogue_p_text(_p, _t)); break;
		case __DIALOGUE_TK.TRUE: case __DIALOGUE_TK.FALSE:
			_r.k = __DIALOGUE_X.BOOL;
			_r.v = bool(_k == __DIALOGUE_TK.TRUE);
		break;
		case __DIALOGUE_TK.VAR_ID:
			_r.k = __DIALOGUE_X.VAR;
			_r.v = __dialogue_p_text(_p, _t);
		break;
		case __DIALOGUE_TK.STRING:
			_r.k = __DIALOGUE_X.STRING;
			_r.v = __dialogue_piece(_p.b, _t.s + 1, _t.e - 1);
			// the official compiler takes every quote off the ends, the escaped ones too, and leaves the backslashes in
			_n = string_length(_r.v);
			while (_n > 0 && string_char_at(_r.v, _n) == "\"") _n--;
			_r.v = string_copy(_r.v, 1, _n);
			while (string_char_at(_r.v, 1) == "\"") _r.v = string_delete(_r.v, 1, 1);
		break;
		case __DIALOGUE_TK.FUNC_ID:
			if (__dialogue_p_kind(_p, 1) == __DIALOGUE_TK.DOT) {
				_p.i += 2;
				_n = __dialogue_p_expect(_p, __DIALOGUE_TK.FUNC_ID, "the name of a case");
				_r.k = __DIALOGUE_X.MEMBER;
				_r.owner = __dialogue_p_text(_p, _t);
				_r.v = __dialogue_p_text(_p, _n);
				_r.e = _n.e;
				_r.src = __dialogue_piece(_p.b, _r.at, _r.e);
				return _r;
			}
			_p.i++;
			_r.k = __DIALOGUE_X.CALL;
			_r.v = __dialogue_p_text(_p, _t);
			_r.args = [];
			if (__dialogue_p_kind(_p) != __DIALOGUE_TK.LPAREN) __dialogue_p_fail(_p, "Unexpected \"" + _r.v + "\" while reading an expression. Variables start with a $, texts are in quotes", "YS0005", _t);
			_p.i++;
			if (__dialogue_p_kind(_p) != __DIALOGUE_TK.RPAREN) {
				array_push(_r.args, __dialogue_parse_expr(_p));
				while (__dialogue_p_kind(_p) == __DIALOGUE_TK.COMMA) {
					_p.i++;
					array_push(_r.args, __dialogue_parse_expr(_p));
				}
			}
			_n = __dialogue_p_expect(_p, __DIALOGUE_TK.RPAREN, "')'");
			_r.e = _n.e;
			_r.src = __dialogue_piece(_p.b, _r.at, _r.e);
			var i;
			for (i = 0; i < array_length(_r.args); i++) _r.deep = max(_r.deep, _r.args[i].deep + 1);
			return _r;
		case __DIALOGUE_TK.DOT:
			_p.i++;
			_n = __dialogue_p_expect(_p, __DIALOGUE_TK.FUNC_ID, "the name of a case");
			_r.k = __DIALOGUE_X.MEMBER;
			_r.owner = "";
			_r.v = __dialogue_p_text(_p, _n);
			_r.e = _n.e;
			_r.src = __dialogue_piece(_p.b, _r.at, _r.e);
			return _r;
		case __DIALOGUE_TK.EOF: __dialogue_p_fail(_p, "Missing node delimiter", "YS0004"); break;
		case __DIALOGUE_TK.COMMAND_NEWLINE: __dialogue_p_fail(_p, "Unclosed command: missing >>", "YS0006"); break;
		default: __dialogue_p_fail(_p, "Unexpected " + __dialogue_p_shown(_p) + " while reading an expression"); break;
	}
	_p.i++;
	_r.src = __dialogue_piece(_p.b, _r.at, _r.e);
	return _r;
}
