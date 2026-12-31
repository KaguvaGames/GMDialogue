// GMDialogue: cuts the text of a .yarn file into tokens.
// Internal: nothing in this file is meant to be called by a game.
// Follows the token rules and the indentation rules of Yarn Spinner's compiler (MIT licence): see LICENSE-THIRD-PARTY.txt.

enum __DIALOGUE_TK {
	EOF, NEWLINE, INDENT, DEDENT, BLANK, ID, WHEN, TITLE, BODY_START, BODY_END, DELIMITER, HEADER_TEXT, HASHTAG, HASHTAG_TEXT,
	TEXT, ARROW, GROUP_ARROW, COMMAND_START, COMMAND_END, COMMAND_TEXT, COMMAND_NEWLINE, EXPR_START, EXPR_END, BAD,
	IF, ELSEIF, ELSE, SET, ENDIF, DECLARE, JUMP, DETOUR, RETURN, ENUM, CASE, ENDENUM, ONCE, ENDONCE, LOCAL,
	ALWAYS, TRUE, FALSE, NIL, NUMBER, STRING, FUNC_ID, VAR_ID, DOT, LPAREN, RPAREN, COMMA, AS,
	ASSIGN, LE, GE, EQ, LT, GT, NE, AND, OR, XOR, NOT, ADD_SET, SUB_SET, MUL_SET, MOD_SET, DIV_SET, ADD, SUB, MUL, DIV, MOD
}

enum __DIALOGUE_MODE { HEADERS, WHEN, TITLE, HEADER, BODY, TEXT, ESCAPED, AFTER, HASHTAG, EXPR, COMMAND, COMMAND_TEXT, NAME, NAME_OR_EXPR }

global.__dialogue_words = __dialogue_make_words();
global.__dialogue_commands = __dialogue_make_commands();
global.__dialogue_id_ranges = [
	0xA8, 0xA8, 0xAA, 0xAA, 0xAD, 0xAD, 0xAF, 0xAF, 0xB2, 0xB5, 0xB7, 0xBA, 0xBC, 0xBE, 0xC0, 0xD6, 0xD8, 0xF6, 0xF8, 0xFF, 0x100, 0x2FF, 0x370, 0x167F,
	0x1681, 0x180D, 0x180F, 0x1DBF, 0x1E00, 0x1FFF, 0x200B, 0x200D, 0x202A, 0x202E, 0x203F, 0x2040, 0x2054, 0x2054, 0x2060, 0x206F, 0x2070, 0x20CF,
	0x2100, 0x218F, 0x2460, 0x24FF, 0x2776, 0x2793, 0x2C00, 0x2DFF, 0x2E80, 0x2FFF, 0x3004, 0x3007, 0x3021, 0x302F, 0x3031, 0x303F, 0x3040, 0xD7FF,
	0xF900, 0xFD3D, 0xFD40, 0xFDCF, 0xFDF0, 0xFE1F, 0xFE30, 0xFE44, 0xFE47, 0xFFFD
];

function __dialogue_make_words() {
	var _w = {}, i, _k = __DIALOGUE_KEY;
	var _list = ["true", __DIALOGUE_TK.TRUE, "false", __DIALOGUE_TK.FALSE, "null", __DIALOGUE_TK.NIL, "to", __DIALOGUE_TK.ASSIGN, "lte", __DIALOGUE_TK.LE, "gte", __DIALOGUE_TK.GE,
		"is", __DIALOGUE_TK.EQ, "eq", __DIALOGUE_TK.EQ, "lt", __DIALOGUE_TK.LT, "gt", __DIALOGUE_TK.GT, "neq", __DIALOGUE_TK.NE, "and", __DIALOGUE_TK.AND, "or", __DIALOGUE_TK.OR,
		"xor", __DIALOGUE_TK.XOR, "not", __DIALOGUE_TK.NOT, "as", __DIALOGUE_TK.AS];
	for (i = 0; i < array_length(_list); i += 2) _w[$ _k + _list[i]] = _list[i + 1];
	return _w;
}

/// The words of the language that may follow <<, with the token and the mode that comes after them (-1: none)
function __dialogue_make_commands() {
	var _w = {}, i, _k = __DIALOGUE_KEY, _x = __DIALOGUE_MODE.EXPR;
	var _list = ["if", __DIALOGUE_TK.IF, _x, "elseif", __DIALOGUE_TK.ELSEIF, _x, "else", __DIALOGUE_TK.ELSE, -1, "set", __DIALOGUE_TK.SET, _x, "endif", __DIALOGUE_TK.ENDIF, -1,
		"declare", __DIALOGUE_TK.DECLARE, _x, "jump", __DIALOGUE_TK.JUMP, __DIALOGUE_MODE.NAME_OR_EXPR, "detour", __DIALOGUE_TK.DETOUR, __DIALOGUE_MODE.NAME_OR_EXPR,
		"return", __DIALOGUE_TK.RETURN, -1, "enum", __DIALOGUE_TK.ENUM, __DIALOGUE_MODE.NAME, "case", __DIALOGUE_TK.CASE, _x, "endenum", __DIALOGUE_TK.ENDENUM, -1,
		"once", __DIALOGUE_TK.ONCE, -1, "endonce", __DIALOGUE_TK.ENDONCE, -1, "local", __DIALOGUE_TK.LOCAL, -1];
	for (i = 0; i < array_length(_list); i += 3) _w[$ _k + _list[i]] = [_list[i + 1], _list[i + 2]];
	return _w;
}

/// The end of the name that starts at i (i itself when none does). _c: the bytes
function __dialogue_name_end(_c, i, _anywhere = false) {
	var _start = i, _v = _c[i], _code, _n;
	while (true) {
		if ((_v >= 97 && _v <= 122) || (_v >= 65 && _v <= 90) || _v == 95) i++;
		else if (_v >= 48 && _v <= 57 && (i > _start || _anywhere)) i++;
		else if (_v >= 192) {
			if (_v < 224) {
				_code = (_v - 192) * 64 + _c[i + 1] - 128;
				_n = 2;
			} else if (_v < 240) {
				_code = (_v - 224) * 4096 + (_c[i + 1] - 128) * 64 + _c[i + 2] - 128;
				_n = 3;
			} else {
				_code = 65536;
				_n = 4;
			}
			if (!__dialogue_name_code(_code, i > _start || _anywhere)) break;
			i += _n;
		} else break;
		_v = _c[i];
	}
	return i;
}

function __dialogue_name_code(_code, _inside) {
	if (_code >= 65536) return true;
	if (_inside && ((_code >= 0x300 && _code <= 0x36F) || (_code >= 0x1DC0 && _code <= 0x1DFF) || (_code >= 0x20D0 && _code <= 0x20FF) || (_code >= 0xFE20 && _code <= 0xFE2F))) return true;
	var _r = global.__dialogue_id_ranges, i, _n = array_length(_r);
	for (i = 0; i < _n; i += 2) if (_code <= _r[i + 1]) return _code >= _r[i];
	return false;
}

/// All tokens of a text. Gives { b, size, c, toks, errors }; delete b when the file is done
function __dialogue_lex(_text) {
	var _in = __dialogue_bytes(_text), _b = _in.b, _size = _in.size, _c = array_create(_size + 4, 0), i;
	buffer_seek(_b, buffer_seek_start, 0);
	for (i = 0; i < _size; i++) _c[i] = buffer_read(_b, buffer_u8);
	i = (_size >= 3 && _c[0] == 239 && _c[1] == 187 && _c[2] == 191) ? 3 : 0;
	var _lx = { b: _b, size: _size, c: _c, toks: [], errors: [], indents: [], last_indent: 0, tracking: false, seen: -1, cursed: -1 };
	var _toks = _lx.toks, _words = global.__dialogue_words, _commands = global.__dialogue_commands;
	var _modes = [__DIALOGUE_MODE.HEADERS], _mode = __DIALOGUE_MODE.HEADERS, _line = 1, _start, _v, _w, _k, _when = false, _last = -1, _hidden, _next, _e;
	while (i < _size) {
		_start = i;
		_v = _c[i];
		_k = -1;           // the token, -1: nothing for the parser
		_hidden = -2;      // what the indentation rules saw last
		_next = _c[i + 1];
		// what most modes share
		if (_v == 32 || _v == 9) {
			if (_mode != __DIALOGUE_MODE.TEXT && _mode != __DIALOGUE_MODE.HEADER && _mode != __DIALOGUE_MODE.COMMAND_TEXT && _mode != __DIALOGUE_MODE.ESCAPED) {
				do i++; until (_c[i] != 32 && _c[i] != 9);
				if (_c[i] == 58 && (_mode == __DIALOGUE_MODE.HEADERS || _mode == __DIALOGUE_MODE.WHEN || _mode == __DIALOGUE_MODE.TITLE)) {
					_v = 58;
					_next = _c[i + 1];
				} else {
					_last = -1;
					continue;
				}
			}
		}
		if (_v == 47 && _next == 47 && ((_mode <= __DIALOGUE_MODE.AFTER && _mode != __DIALOGUE_MODE.WHEN && _mode != __DIALOGUE_MODE.ESCAPED) || (_mode == __DIALOGUE_MODE.EXPR && _when))) {
			while (_c[i] != 10 && _c[i] != 13 && i < _size) i++;
			_last = -1;
			continue;
		}
		switch (_mode) {
			case __DIALOGUE_MODE.HEADERS:
				if (_v == 10 || _v == 13) {
					i = __dialogue_lex_newline(_lx, _c, i, _line, _last, false);
					_line = _lx.at;
					_last = __DIALOGUE_TK.NEWLINE;
					continue;
				}
				if (_v == 58) {
					i++;
					while (_c[i] == 32 || _c[i] == 9) i++;
					_k = __DIALOGUE_TK.DELIMITER;
					_mode = __DIALOGUE_MODE.HEADER;
					array_push(_modes, _mode);
				} else if (_v == 35) {
					i++;
					_k = __DIALOGUE_TK.HASHTAG;
					_mode = __DIALOGUE_MODE.HASHTAG;
					array_push(_modes, _mode);
				} else if (_v == 45 && _next == 45 && _c[i + 2] == 45) {
					i += 3;
					_k = __DIALOGUE_TK.BODY_START;
					_mode = __DIALOGUE_MODE.BODY;
					array_push(_modes, _mode);
				} else {
					i = __dialogue_name_end(_c, i);
					if (i > _start) {
						_w = __dialogue_piece(_b, _start, i);
						_k = __DIALOGUE_TK.ID;
						if (_w == "when") {
							_k = __DIALOGUE_TK.WHEN;
							_mode = __DIALOGUE_MODE.WHEN;
							array_push(_modes, _mode);
						} else if (_w == "title") {
							_k = __DIALOGUE_TK.TITLE;
							_mode = __DIALOGUE_MODE.TITLE;
							array_push(_modes, _mode);
						}
					}
				}
			break;
			case __DIALOGUE_MODE.WHEN:
				if (_v == 58) {
					i++;
					while (_c[i] == 32 || _c[i] == 9) i++;
					_k = __DIALOGUE_TK.DELIMITER;
					_when = true;
					_mode = __DIALOGUE_MODE.EXPR;
					_modes[array_length(_modes) - 1] = _mode;
				} else {
					i++;
					_k = __DIALOGUE_TK.BAD;
					array_pop(_modes);
					_mode = array_last(_modes);
				}
			break;
			case __DIALOGUE_MODE.TITLE:
				if (_v == 58) {
					i++;
					while (_c[i] == 32 || _c[i] == 9) i++;
					_k = __DIALOGUE_TK.DELIMITER;
				} else if (_v == 10 || _v == 13) {
					i = __dialogue_lex_newline(_lx, _c, i, _line, _last, true);
					_line = _lx.at;
					_last = __DIALOGUE_TK.NEWLINE;
					array_pop(_modes);
					_mode = array_last(_modes);
					continue;
				} else {
					i = __dialogue_name_end(_c, i);
					if (i > _start) _k = __DIALOGUE_TK.ID;
				}
			break;
			case __DIALOGUE_MODE.HEADER:
				if (_v == 10 || _v == 13) {
					i = __dialogue_lex_newline(_lx, _c, i, _line, _last, false);
					_line = _lx.at;
					_last = __DIALOGUE_TK.NEWLINE;
					array_pop(_modes);
					_mode = array_last(_modes);
					continue;
				}
				_k = __DIALOGUE_TK.HEADER_TEXT;
				if (_v == 47) i++;
				else while (_c[i] != 10 && _c[i] != 13 && _c[i] != 47 && i < _size) i++;
			break;
			case __DIALOGUE_MODE.BODY:
				if (_v == 10 || _v == 13) {
					i = __dialogue_lex_newline(_lx, _c, i, _line, _last, false);
					_line = _lx.at;
					_last = __DIALOGUE_TK.NEWLINE;
					continue;
				}
				_k = __DIALOGUE_TK.TEXT;
				_w = __DIALOGUE_MODE.TEXT;
				if (_v == 61 && _next == 61 && _c[i + 2] == 61) {
					i += 3;
					_lx.tracking = false;
					_lx.last_indent = 0;
					_lx.indents = [];
					_lx.seen = -1;
					_k = __DIALOGUE_TK.BODY_END;
					array_pop(_modes);
					_mode = array_last(_modes);
					_w = -1;
				} else if (_v == 45 && _next == 62) {
					i += 2;
					_lx.tracking = true;
					_k = __DIALOGUE_TK.ARROW;
					_w = -1;
				} else if (_v == 61 && _next == 62) {
					i += 2;
					_lx.tracking = true;
					_k = __DIALOGUE_TK.GROUP_ARROW;
					_w = -1;
				} else if (_v == 60 && _next == 60) {
					i += 2;
					_k = __DIALOGUE_TK.COMMAND_START;
					_w = __DIALOGUE_MODE.COMMAND;
				} else if (_v == 35) {
					i++;
					_k = __DIALOGUE_TK.HASHTAG;
					array_push(_modes, __DIALOGUE_MODE.AFTER);
					_w = __DIALOGUE_MODE.HASHTAG;
				} else if (_v == 123) {
					i++;
					_k = __DIALOGUE_TK.EXPR_START;
					array_push(_modes, __DIALOGUE_MODE.TEXT);
					_w = __DIALOGUE_MODE.EXPR;
				} else if (_v == 92) {
					if (_next == 91 || _next == 58) i += 2;
					else {
						i++;
						_k = -1;
						_hidden = -1;
						array_push(_modes, __DIALOGUE_MODE.TEXT);
						_w = __DIALOGUE_MODE.ESCAPED;
					}
				} else i = __dialogue_lex_text(_c, i, _size);
				if (_w >= 0) {
					_mode = _w;
					array_push(_modes, _mode);
				}
			break;
			case __DIALOGUE_MODE.TEXT:
				if (_v == 10 || _v == 13) {
					i = __dialogue_lex_newline(_lx, _c, i, _line, _last, true);
					_line = _lx.at;
					_last = __DIALOGUE_TK.NEWLINE;
					array_pop(_modes);
					_mode = array_last(_modes);
					continue;
				}
				_k = __DIALOGUE_TK.TEXT;
				if (_v == 92) {
					if (_next == 91 || _next == 93 || _next == 58) i += 2;
					else {
						i++;
						_k = -1;
						_hidden = -1;
						_mode = __DIALOGUE_MODE.ESCAPED;
						array_push(_modes, _mode);
					}
				} else if (_v == 35) {
					i++;
					_k = __DIALOGUE_TK.HASHTAG;
					_modes[array_length(_modes) - 1] = __DIALOGUE_MODE.AFTER;
					_mode = __DIALOGUE_MODE.HASHTAG;
					array_push(_modes, _mode);
				} else if (_v == 123) {
					i++;
					_k = __DIALOGUE_TK.EXPR_START;
					_mode = __DIALOGUE_MODE.EXPR;
					array_push(_modes, _mode);
				} else if (_v == 60 && _next == 60) {
					i += 2;
					_k = __DIALOGUE_TK.COMMAND_START;
					_modes[array_length(_modes) - 1] = __DIALOGUE_MODE.AFTER;
					_mode = __DIALOGUE_MODE.COMMAND;
					array_push(_modes, _mode);
				} else i = __dialogue_lex_text(_c, i, _size);
			break;
			case __DIALOGUE_MODE.ESCAPED:
				_k = (_v == 92 || _v == 60 || _v == 62 || _v == 123 || _v == 125 || _v == 35 || _v == 47) ? __DIALOGUE_TK.TEXT : __DIALOGUE_TK.BAD;
				i++;
				if (_k == __DIALOGUE_TK.BAD && (_v == 10 || _v == 13)) i--;    // the official one eats the newline; the line is wrong either way
				array_pop(_modes);
				_mode = array_last(_modes);
			break;
			case __DIALOGUE_MODE.AFTER:
				if (_v == 10 || _v == 13) {
					i = __dialogue_lex_newline(_lx, _c, i, _line, _last, true);
					_line = _lx.at;
					_last = __DIALOGUE_TK.NEWLINE;
					array_pop(_modes);
					_mode = array_last(_modes);
					continue;
				}
				if (_v == 60 && _next == 60) {
					i += 2;
					_k = __DIALOGUE_TK.COMMAND_START;
					_mode = __DIALOGUE_MODE.COMMAND;
					array_push(_modes, _mode);
				} else if (_v == 35) {
					i++;
					_k = __DIALOGUE_TK.HASHTAG;
					_mode = __DIALOGUE_MODE.HASHTAG;
					array_push(_modes, _mode);
				} else {
					i++;
					_k = __DIALOGUE_TK.BAD;
				}
			break;
			case __DIALOGUE_MODE.HASHTAG:
				if (_v == 35) {
					i++;
					_k = __DIALOGUE_TK.HASHTAG;
				} else {
					while (_c[i] != 32 && _c[i] != 9 && _c[i] != 13 && _c[i] != 10 && _c[i] != 35 && _c[i] != 36 && _c[i] != 60 && i < _size) i++;
					if (i > _start) {
						_k = __DIALOGUE_TK.HASHTAG_TEXT;
						array_pop(_modes);
						_mode = array_last(_modes);
					} else if (_v == 10 || _v == 13) {
						__dialogue_lex_error(_lx, _line, _start, "a tag needs a name after the #");
						array_pop(_modes);
						_mode = array_last(_modes);
						continue;
					}
				}
			break;
			case __DIALOGUE_MODE.EXPR:
				if (_v == 10 || _v == 13) {
					if (_when) {
						i = __dialogue_lex_newline(_lx, _c, i, _line, _last, true);
						_line = _lx.at;
						_last = __DIALOGUE_TK.NEWLINE;
						_when = false;
					} else {
						_e = array_length(_modes);
						__dialogue_lex_error(_lx, _line, _start, "the line ends inside an expression", (_e > 1 && _modes[_e - 2] == __DIALOGUE_MODE.COMMAND) ? "YS0006" : "YS0005");
						if (_e > 1 && (_modes[_e - 2] == __DIALOGUE_MODE.COMMAND || _modes[_e - 2] == __DIALOGUE_MODE.COMMAND_TEXT)) array_pop(_modes);
					}
					array_pop(_modes);
					_mode = array_last(_modes);
					continue;
				}
				i++;
				if (_v >= 48 && _v <= 57) {
					while (_c[i] >= 48 && _c[i] <= 57) i++;
					if (_c[i] == 46 && _c[i + 1] >= 48 && _c[i + 1] <= 57) {
						i++;
						while (_c[i] >= 48 && _c[i] <= 57) i++;
					}
					_k = __DIALOGUE_TK.NUMBER;
				} else if (_v == 36) {
					i = __dialogue_name_end(_c, i);
					if (i > _start + 1) _k = __DIALOGUE_TK.VAR_ID;
				} else if (_v == 34) {
					while (_c[i] != 34 && _c[i] != 10 && _c[i] != 13 && i < _size) {
						if (_c[i] == 92) {
							if (_c[i + 1] != 34 && _c[i + 1] != 92) break;
							i++;
						}
						i++;
					}
					if (_c[i] == 34) {
						i++;
						_k = __DIALOGUE_TK.STRING;
					}
				} else if (_v == 125) {
					_k = __DIALOGUE_TK.EXPR_END;
					array_pop(_modes);
					_mode = array_last(_modes);
				} else if (_v == 62) {
					_k = __DIALOGUE_TK.GT;
					if (_next == 62) {
						i++;
						_k = __DIALOGUE_TK.COMMAND_END;
						repeat (2) if (array_length(_modes) > 1) array_pop(_modes);
						_mode = array_last(_modes);
					} else if (_next == 61) {
						i++;
						_k = __DIALOGUE_TK.GE;
					}
				} else if (_v == 60) {
					_k = __DIALOGUE_TK.LT;
					if (_next == 61) {
						i++;
						_k = __DIALOGUE_TK.LE;
					}
				} else if (_v == 61) {
					_k = __DIALOGUE_TK.ASSIGN;
					if (_next == 61) {
						i++;
						_k = __DIALOGUE_TK.EQ;
					}
				} else if (_v == 33) {
					_k = __DIALOGUE_TK.NOT;
					if (_next == 61) {
						i++;
						_k = __DIALOGUE_TK.NE;
					}
				} else if (_v == 38) {
					if (_next == 38) {
						i++;
						_k = __DIALOGUE_TK.AND;
					}
				} else if (_v == 124) {
					if (_next == 124) {
						i++;
						_k = __DIALOGUE_TK.OR;
					}
				} else if (_v == 94) _k = __DIALOGUE_TK.XOR;
				else if (_v == 40) _k = __DIALOGUE_TK.LPAREN;
				else if (_v == 41) _k = __DIALOGUE_TK.RPAREN;
				else if (_v == 44) _k = __DIALOGUE_TK.COMMA;
				else if (_v == 46) _k = __DIALOGUE_TK.DOT;
				else if (_v == 43 || _v == 45 || _v == 42 || _v == 47 || _v == 37) {
					_k = _v == 43 ? 0 : (_v == 45 ? 1 : (_v == 42 ? 2 : (_v == 47 ? 3 : 4)));
					if (_next == 61) {
						i++;
						_k = _k == 0 ? __DIALOGUE_TK.ADD_SET : (_k == 1 ? __DIALOGUE_TK.SUB_SET : (_k == 2 ? __DIALOGUE_TK.MUL_SET : (_k == 3 ? __DIALOGUE_TK.DIV_SET : __DIALOGUE_TK.MOD_SET)));
					} else _k += __DIALOGUE_TK.ADD;
				} else {
					i = __dialogue_name_end(_c, _start);
					if (i > _start) {
						_w = __dialogue_piece(_b, _start, i);
						_k = _words[$ __DIALOGUE_KEY + _w] ?? __DIALOGUE_TK.FUNC_ID;
						if (_when && _k == __DIALOGUE_TK.FUNC_ID) {
							if (_w == "always") _k = __DIALOGUE_TK.ALWAYS;
							else if (_w == "once") _k = __DIALOGUE_TK.ONCE;
							else if (_w == "if") _k = __DIALOGUE_TK.IF;
						}
					}
				}
			break;
			case __DIALOGUE_MODE.COMMAND:
			case __DIALOGUE_MODE.COMMAND_TEXT:
				if (_v == 10 || _v == 13) {
					__dialogue_lex_error(_lx, _line, _start, "Unclosed command: missing >>", "YS0006");
					array_push(_toks, { k: __DIALOGUE_TK.COMMAND_NEWLINE, s: i, e: i, l: _line });
					array_pop(_modes);
					_mode = array_last(_modes);
					continue;
				}
				if (_v == 62) {
					i++;
					if (_next == 62) {
						i++;
						_k = __DIALOGUE_TK.COMMAND_END;
						array_pop(_modes);
						_mode = array_last(_modes);
					} else {
						__dialogue_lex_error(_lx, _line, _start, "Unclosed command: missing >>", "YS0006");
						_k = __DIALOGUE_TK.COMMAND_TEXT;
						_mode = __DIALOGUE_MODE.COMMAND_TEXT;
						_modes[array_length(_modes) - 1] = _mode;
					}
				} else if (_v == 123) {
					i++;
					_k = __DIALOGUE_TK.EXPR_START;
					_modes[array_length(_modes) - 1] = __DIALOGUE_MODE.COMMAND_TEXT;
					_mode = __DIALOGUE_MODE.EXPR;
					array_push(_modes, _mode);
				} else {
					if (_mode == __DIALOGUE_MODE.COMMAND) {
						_e = i;
						while (_c[_e] >= 97 && _c[_e] <= 122) _e++;
						if (_e > i && _e - i <= 8 && (_c[_e] == 62 || _c[_e] == 32 || (_c[_e] >= 9 && _c[_e] <= 13))) {
							_w = _commands[$ __DIALOGUE_KEY + __dialogue_piece(_b, i, _e)];
							if (_w != undefined) {
								i = _e;
								_k = _w[0];
								if (_w[1] >= 0) {
									_mode = _w[1];
									array_push(_modes, _mode);
								}
							}
						}
					}
					if (_k == -1) {
						while (_c[i] != 62 && _c[i] != 123 && _c[i] != 10 && _c[i] != 13 && i < _size) i++;
						_k = __DIALOGUE_TK.COMMAND_TEXT;
						_mode = __DIALOGUE_MODE.COMMAND_TEXT;
						_modes[array_length(_modes) - 1] = _mode;
					}
				}
			break;
			default:    // the name of a node or enum, or an expression
				if (_v == 62 && _next == 62) {
					i += 2;
					_k = __DIALOGUE_TK.COMMAND_END;
					repeat (2) if (array_length(_modes) > 1) array_pop(_modes);
				} else if (_v == 123 && _mode == __DIALOGUE_MODE.NAME_OR_EXPR) {
					i++;
					_k = __DIALOGUE_TK.EXPR_START;
					_modes[array_length(_modes) - 1] = __DIALOGUE_MODE.EXPR;
				} else if (_v == 10 || _v == 13) {
					__dialogue_lex_error(_lx, _line, _start, "Unclosed command: missing >>", "YS0006");
					repeat (2) if (array_length(_modes) > 1) array_pop(_modes);
					_mode = array_last(_modes);
					continue;
				} else {
					i = __dialogue_name_end(_c, i);
					if (i > _start) {
						_k = __DIALOGUE_TK.ID;
						array_pop(_modes);
					}
				}
				_mode = array_last(_modes);
			break;
		}
		if (_k >= 0) {
			array_push(_toks, { k: _k, s: _start, e: i, l: _line });
			_last = _k;
		} else if (_hidden == -1) _last = -1;
		else {
			// nothing fits here
			if (i <= _start) i = _start + 1;
			while (_c[i] >= 128 && _c[i] < 192) i++;
			_w = __dialogue_piece(_b, _start, i);
			if (_mode == __DIALOGUE_MODE.TITLE) __dialogue_lex_error(_lx, _line, _start, "Unexpected '" + _w + "' in node title. Titles can only contain letters, numbers, and underscores.", "YS0027");
			else __dialogue_lex_error(_lx, _line, _start, "Unexpected '" + _w + "'", (_mode == __DIALOGUE_MODE.COMMAND || _mode == __DIALOGUE_MODE.COMMAND_TEXT) ? "YS0006" : "YS0005");
			_last = -1;
		}
	}
	repeat (array_length(_lx.indents)) array_push(_toks, { k: __DIALOGUE_TK.DEDENT, s: i, e: i, l: _line });
	array_push(_toks, { k: __DIALOGUE_TK.EOF, s: i, e: i, l: _line });
	return _lx;
}

/// A run of plain text. One < or / alone belongs to it, << and // don't
function __dialogue_lex_text(_c, i, _size) {
	var _v = _c[i];
	do {
		i++;
		_v = _c[i];
	} until (_v == 10 || _v == 13 || _v == 35 || _v == 123 || _v == 92 || (_v == 60 && _c[i + 1] == 60) || (_v == 47 && _c[i + 1] == 47) || i >= _size);
	return i;
}

/// A newline with the spaces after it, and the indentation that it changes. _lx.at gets the line after it. Gives the place after it
function __dialogue_lex_newline(_lx, _c, i, _line, _last, _visible) {
	var _start = i, _toks = _lx.toks, _indent = 0;
	if (_c[i] == 13) i++;
	if (_c[i] == 10) i++;
	while (_c[i] == 32 || _c[i] == 9) {
		_indent += _c[i] == 32 ? 1 : 8;
		i++;
	}
	if (_visible) array_push(_toks, { k: __DIALOGUE_TK.NEWLINE, s: _start, e: i, l: _line });
	_line++;
	_lx.at = _line;
	if (_lx.seen != -1 && _last == __DIALOGUE_TK.NEWLINE) {
		if (_line - _lx.seen == 1) array_push(_toks, { k: __DIALOGUE_TK.BLANK, s: i, e: i, l: _line });
		_lx.seen = -1;
	}
	var _stack = _lx.indents;
	if (_lx.tracking) {
		if (_indent > _lx.last_indent) {
			array_push(_stack, _indent);
			array_push(_toks, { k: __DIALOGUE_TK.INDENT, s: i, e: i, l: _line });
		}
		_lx.tracking = false;
		_lx.seen = _line;
	}
	while (array_length(_stack) > 0 && _indent < array_last(_stack)) {
		array_push(_toks, { k: __DIALOGUE_TK.DEDENT, s: i, e: i, l: _line });
		array_pop(_stack);
		if (array_length(_stack) == 0) _lx.seen = _line;
	}
	_lx.last_indent = _indent;
	return i;
}

/// One error a line is enough
function __dialogue_lex_error(_lx, _line, _at, _message, _code = "YS0005") {
	if (_lx.cursed == _line) return;
	_lx.cursed = _line;
	array_push(_lx.errors, { code: _code, line: _line, at: _at, message: (_code == "YS0005" ? "Syntax error: " : "") + _message });
}
