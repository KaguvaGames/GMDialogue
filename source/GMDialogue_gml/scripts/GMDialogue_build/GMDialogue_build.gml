// GMDialogue: checks the types of a story and turns it into the instructions that the runtime follows.
// Internal: nothing in this file is meant to be called by a game.
// Gives the same instructions, line names and error codes as Yarn Spinner's compiler (MIT licence): see LICENSE-THIRD-PARTY.txt.

enum __DIALOGUE_OP {
	NONE, JUMP, PEEK_JUMP, LINE, COMMAND, OPTION, SHOW, STRING, NUMBER, BOOL, JUMP_FALSE, POP, CALL, GET, SET, STOP, NODE, PEEK_NODE, DETOUR, PEEK_DETOUR, RETURN,
	CANDIDATE, CANDIDATE_NODE, SELECT
}

#macro __DIALOGUE_VISITS "$Yarn.Internal.Visiting."
#macro __DIALOGUE_ONCE "$Yarn.Internal.Once."
#macro __DIALOGUE_VIEWS "$Yarn.Internal.Content.ViewCount."
#macro __DIALOGUE_H_TRACK "$Yarn.Internal.TrackingVariable"
#macro __DIALOGUE_H_CONDITIONS "$Yarn.Internal.ContentSaliencyVariables"
#macro __DIALOGUE_H_SCORE "$Yarn.Internal.ContentSaliencyComplexity"
#macro __DIALOGUE_H_HUB "$Yarn.Internal.NodeGroupHub"
#macro __DIALOGUE_H_GROUP "$Yarn.Internal.NodeGroup"
#macro __DIALOGUE_LARGEST_NODE 200000    // instructions

global.__dialogue_type_string = { open: false, ref: undefined, name: "String", raw: undefined, cases: undefined, first: "" };
global.__dialogue_type_number = { open: false, ref: undefined, name: "Number", raw: undefined, cases: undefined, first: 0 };
global.__dialogue_type_bool = { open: false, ref: undefined, name: "Bool", raw: undefined, cases: undefined, first: bool(false) };
global.__dialogue_type_any = { open: false, ref: undefined, name: "Any", raw: undefined, cases: undefined, first: 0 };
global.__dialogue_type_error = { open: false, ref: undefined, name: "<ERROR>", raw: undefined, cases: undefined, first: 0 };
global.__dialogue_functions = __dialogue_standard_functions();
global.__dialogue_op_names = ["", "jump", "peek_jump", "line", "command", "option", "show", "string", "number", "bool", "jump_false", "pop", "call", "get", "set", "stop", "node", "peek_node",
	"detour", "peek_detour", "return", "candidate", "candidate_node", "select"];

/// The functions that every story knows, with their types. f: undefined, the runtime has them
function __dialogue_standard_functions() {
	var _r = {}, _s = global.__dialogue_type_string, _n = global.__dialogue_type_number, _b = global.__dialogue_type_bool, _a = global.__dialogue_type_any, i;
	var _list = ["random", _n, [], "random_range", _n, [_n, _n], "random_range_float", _n, [_n, _n], "dice", _n, [_n], "min", _n, [_n, _n], "max", _n, [_n, _n], "round", _n, [_n],
		"round_places", _n, [_n, _n], "floor", _n, [_n], "ceil", _n, [_n], "inc", _n, [_n], "dec", _n, [_n], "decimal", _n, [_n], "int", _n, [_n], "string", _s, [_a], "number", _n, [_a],
		"bool", _b, [_a], "format_invariant", _s, [_n], "format", _s, [_s, _a], "visited", _b, [_s], "visited_count", _n, [_s]];
	for (i = 0; i < array_length(_list); i += 3) _r[$ __DIALOGUE_KEY + _list[i]] = { f: undefined, result: _list[i + 1], args: _list[i + 2], own: false };
	return _r;
}

// ------------------------------------------------------------------ errors and warnings

function __dialogue_severity(_code) {
	switch (_code) {
		case "YS0003": case "YS0008": case "YS0012": case "YS0019": case "YS0021": case "YS0022": case "YS0033": case "YS0048": case "YS0060": case "YS0061": case "YS0063": case "YS0064": case "YS0065": return "warning";
		case "YS0010": case "YS0015": case "YS0016": return "info";
	}
	return "error";
}

function __dialogue_diag(_cx, _code, _file, _line, _at, _message) {
	var _kind = __dialogue_severity(_code), _d = { code: _code, kind: _kind, file: _file.name, line: _line, column: _at < 0 ? 0 : __dialogue_column(_file.b, _at), message: _message }, i;
	for (i = array_length(_cx.diags) - 1; i >= 0; i--) {
		var _o = _cx.diags[i];
		if (_o.line == _line && _o.code == _code && _o.message == _message && _o.file == _d.file && _o.column == _d.column) return;
	}
	if (_kind == "error") _cx.failed = true;
	array_push(_cx.diags, _d);
}

// ------------------------------------------------------------------ types

function __dialogue_new_type() { return { open: true, ref: undefined, name: "", raw: undefined, cases: undefined, first: 0 }; }

function __dialogue_type(_t) {
	while (_t.ref != undefined) _t = _t.ref;
	return _t;
}

function __dialogue_type_name(_t) {
	_t = __dialogue_type(_t);
	return _t.open ? "an unknown type" : _t.name;
}

/// Makes two types the same. false when they can't be
function __dialogue_unify(_a, _b) {
	_a = __dialogue_type(_a);
	_b = __dialogue_type(_b);
	if (_a == _b) return true;
	if (_a.open) {
		_a.ref = _b;
		return true;
	}
	if (_b.open) {
		_b.ref = _a;
		return true;
	}
	return _a.name == _b.name;
}

function __dialogue_fits(_from, _to) { return _from.name == _to.name || _to.name == "Any" || (_from.raw != undefined && _from.raw.name == _to.name); }

/// What must be true of two types: 1 it is, -1 it isn't, 0 can't be known yet
function __dialogue_try_rule(_cx, _r) {
	var _a = __dialogue_type(_r.a), _b, i, _n, _found = 0, _t;
	switch (_r.k) {
		case 1:    // a can be given where b is wanted
			_b = __dialogue_type(_r.b);
			if (_a == _b) return 1;
			if (!_a.open && !_b.open) return __dialogue_fits(_a, _b) ? 1 : -1;
			if (_a.open && !_b.open && _b.name == "Any") return 0;
			return __dialogue_unify(_r.a, _r.b) ? 1 : -1;
		case 2:    // a is an enum with the case b
			if (!_a.open) return (_a.cases != undefined && _a.cases[$ __DIALOGUE_KEY + _r.b] != undefined) ? 1 : -1;
			for (i = 0; i < array_length(_cx.enums); i++) {
				_t = _cx.enums[i];
				if (_t.cases[$ __DIALOGUE_KEY + _r.b] == undefined) continue;
				_found++;
				_n = _t;
			}
			if (_found == 0) return -1;
			if (_found > 1) return 0;
			_a.ref = _n;
			return 1;
		case 3:    // a is a number or a text
			if (_a.open) return 0;
			return (_a.name == "Number" || _a.name == "String") ? 1 : -1;
		case 4:    // a is called b
			if (!_a.open) return _a.name == _r.b ? 1 : -1;
			for (i = 0; i < array_length(_cx.enums); i++) if (_cx.enums[i].name == _r.b) {
				_a.ref = _cx.enums[i];
				return 1;
			}
			return -1;
	}
	return 1;
}

function __dialogue_rule(_cx, _k, _a, _b, _e, _code, _message, _names = 0) {
	var _r = { k: _k, a: _a, b: _b, line: _e.line, at: _e.at, file: _cx.file, code: _code, message: _message, names: _names }, _v = __dialogue_try_rule(_cx, _r);
	if (_v == 0) array_push(_cx.rules, _r);
	else if (_v < 0) __dialogue_rule_broken(_cx, _r);
}

/// _names: how many type names the message ends with
function __dialogue_rule_broken(_cx, _r) {
	var _m = _r.message;
	if (string_pos("%a", _m) > 0) _m = string_replace_all(_m, "%a", __dialogue_type_name(_r.a));
	if (string_pos("%b", _m) > 0) _m = string_replace_all(_m, "%b", __dialogue_type_name(_r.b));
	__dialogue_diag(_cx, _r.code, _r.file, _r.line, _r.at, _m);
}

/// Both must be the same type
function __dialogue_same_type(_cx, _a, _b, _e, _message, _code = "YS0050") {
	var _x = __dialogue_type_name(_a), _y = __dialogue_type_name(_b);
	if (__dialogue_unify(_a, _b)) return true;
	if (_x == "<ERROR>" || _y == "<ERROR>") {
		_cx.failed = true;    // the reason was given already
		return false;
	}
	__dialogue_diag(_cx, _code, _cx.file, _e.line, _e.at, string_replace_all(string_replace_all(_message, "%a", _x), "%b", _y));
	return false;
}

function __dialogue_op_text(_k) {
	switch (_k) {
		case __DIALOGUE_TK.ADD: return "+"; case __DIALOGUE_TK.SUB: return "-"; case __DIALOGUE_TK.MUL: return "*"; case __DIALOGUE_TK.DIV: return "/"; case __DIALOGUE_TK.MOD: return "%";
		case __DIALOGUE_TK.LE: return "<="; case __DIALOGUE_TK.GE: return ">="; case __DIALOGUE_TK.LT: return "<"; case __DIALOGUE_TK.GT: return ">"; case __DIALOGUE_TK.EQ: return "=="; case __DIALOGUE_TK.NE: return "!=";
		case __DIALOGUE_TK.AND: return "and"; case __DIALOGUE_TK.OR: return "or"; case __DIALOGUE_TK.XOR: return "xor";
	}
	return "?";
}

/// Works out the type of an expression and of all its parts
function __dialogue_type_expr(_cx, _e) {
	var i, _d, _t, _o;
	switch (_e.k) {
		case __DIALOGUE_X.NUMBER: _e.t = global.__dialogue_type_number; break;
		case __DIALOGUE_X.STRING: _e.t = global.__dialogue_type_string; break;
		case __DIALOGUE_X.BOOL: _e.t = global.__dialogue_type_bool; break;
		case __DIALOGUE_X.VAR:
			_e.t = __dialogue_variable_type(_cx, _e);
			_cx.used[$ __DIALOGUE_KEY + _e.v] = true;
		break;
		case __DIALOGUE_X.PARENS:
			__dialogue_type_expr(_cx, _e.a);
			_e.t = _e.a.t;
		break;
		case __DIALOGUE_X.NEG:
			__dialogue_type_expr(_cx, _e.a);
			_e.t = global.__dialogue_type_number;
			__dialogue_same_type(_cx, _e.a.t, _e.t, _e, "- operand must be Number, not %a");
		break;
		case __DIALOGUE_X.NOT:
			__dialogue_type_expr(_cx, _e.a);
			_e.t = global.__dialogue_type_bool;
			__dialogue_same_type(_cx, _e.a.t, _e.t, _e, "not operand must be Bool, not %a");
		break;
		case __DIALOGUE_X.BINARY:
			__dialogue_type_expr(_cx, _e.a);
			__dialogue_type_expr(_cx, _e.b);
			_o = __dialogue_op_text(_e.op);
			_t = _e.a.t;
			if (_e.op >= __DIALOGUE_TK.ADD) {
				_e.t = global.__dialogue_type_number;
				if (_e.op == __DIALOGUE_TK.ADD) {
					_e.t = _t;
					if (__dialogue_same_type(_cx, _t, _e.b.t, _e, "Operation '+'s values must both be the same type, not %a and %b")) __dialogue_rule(_cx, 3, _t, "", _e, "YS0050", "Operation '+' can't be used with a value of type %a");
					break;
				}
				if (!__dialogue_same_type(_cx, _t, _e.t, _e, "Operation '" + _o + "' can't be used with a value of type %a")) break;
			} else _e.t = global.__dialogue_type_bool;
			if (_e.op >= __DIALOGUE_TK.AND && _e.op <= __DIALOGUE_TK.XOR) {
				if (!__dialogue_same_type(_cx, _t, _e.t, _e, _o + " operands must be Bool, not %a")) break;
			}
			__dialogue_same_type(_cx, _t, _e.b.t, _e, "Operation '" + _o + "'s values must both be the same type, not %a and %b");
		break;
		case __DIALOGUE_X.CALL:
			for (i = 0; i < array_length(_e.args); i++) __dialogue_type_expr(_cx, _e.args[i]);
			_d = global.__dialogue_functions[$ __DIALOGUE_KEY + _e.v];
			_e.t = global.__dialogue_type_error;
			if (_d == undefined) {
				__dialogue_diag(_cx, "YS0013", _cx.file, _e.line, _e.at, "Unknown function call: no declaration found for " + _e.v);
				break;
			}
			if (array_length(_d.args) != array_length(_e.args)) {
				__dialogue_diag(_cx, "YS0014", _cx.file, _e.line, _e.at, "Invalid function call: " + _e.v + " expects " + string(array_length(_d.args)) + (array_length(_d.args) == 1 ? " parameter" : " parameters") + ", not " + string(array_length(_e.args)));
				break;
			}
			_e.t = _d.result;
			for (i = 0; i < array_length(_e.args); i++) if (__dialogue_type(_e.args[i].t).name != "<ERROR>")
				__dialogue_rule(_cx, 1, _e.args[i].t, _d.args[i], _e.args[i], "YS0050", _e.args[i].src + " (%a) is not convertible to %b");
		break;
		case __DIALOGUE_X.MEMBER:
			_e.t = __dialogue_new_type();
			if (_e.owner != "") {
				_t = undefined;
				for (i = 0; i < array_length(_cx.enums); i++) if (_cx.enums[i].name == _e.owner) _t = _cx.enums[i];
				if (_t == undefined) {
					__dialogue_diag(_cx, "YS0050", _cx.file, _e.line, _e.at, "No type called " + _e.owner + " could be found");
					_e.t = global.__dialogue_type_error;
				} else if (_t.cases[$ __DIALOGUE_KEY + _e.v] == undefined) {
					__dialogue_diag(_cx, "YS0038", _cx.file, _e.line, _e.at, _e.owner + " doesn't have a member named " + _e.v);
					_e.t = global.__dialogue_type_error;
				} else _e.t = _t;
			} else __dialogue_rule(_cx, 2, _e.t, _e.v, _e, "YS0050", "No type containing a member named " + _e.v + " could be found");
		break;
	}
}

/// The type of a variable. One that nobody declared is noted, and gets its type from how it is used
function __dialogue_variable_type(_cx, _e) {
	var _k = __DIALOGUE_KEY + _e.v, _d = _cx.decls[$ _k];
	if (_d == undefined) {
		_d = { name: _e.v, type: __dialogue_new_type(), implicit: true, def: undefined, smart: false, e: undefined, line: _e.line, at: _e.at, file: _cx.file, hidden: false, state: 0 };
		_cx.decls[$ _k] = _d;
		array_push(_cx.decl_order, _k);
	}
	return _d.type;
}

function __dialogue_hidden_variable(_cx, _name, _type, _def) {
	var _k = __DIALOGUE_KEY + _name;
	if (_cx.decls[$ _k] != undefined) return;
	_cx.decls[$ _k] = { name: _name, type: _type, implicit: true, def: _def, smart: false, e: undefined, line: 0, at: -1, file: _cx.file, hidden: true, state: 0 };
	array_push(_cx.decl_order, _k);
}

function __dialogue_type_root(_cx, _e) {
	__dialogue_type_expr(_cx, _e);
	array_push(_cx.roots, { e: _e, file: _cx.file });
}

function __dialogue_type_condition(_cx, _e, _what) {
	__dialogue_type_root(_cx, _e);
	__dialogue_same_type(_cx, _e.t, global.__dialogue_type_bool, _e, _what + " must be a Bool, not a %a");
}

function __dialogue_type_parts(_cx, _parts) {
	var i;
	for (i = 0; i < array_length(_parts); i++) if (is_struct(_parts[i])) __dialogue_type_root(_cx, _parts[i]);
}

function __dialogue_type_line(_cx, _ln) {
	__dialogue_type_parts(_cx, _ln.parts);
	if (_ln.cond != undefined) __dialogue_type_condition(_cx, _ln.cond, "line condition's expression");
	if (_ln.once) __dialogue_hidden_variable(_cx, __DIALOGUE_ONCE + _ln.id, global.__dialogue_type_bool, bool(false));
}

function __dialogue_type_body(_cx, _body) {
	var i, j, _s, _e, _d, _t;
	for (i = 0; i < array_length(_body); i++) {
		_s = _body[i];
		switch (_s.k) {
			case __DIALOGUE_S.LINE: __dialogue_type_line(_cx, _s); break;
			case __DIALOGUE_S.IF:
				for (j = 0; j < array_length(_s.clauses); j++) {
					if (_s.clauses[j].e != undefined) __dialogue_type_condition(_cx, _s.clauses[j].e, j == 0 ? "if statement's expression" : "else if statement's expression");
					__dialogue_type_body(_cx, _s.clauses[j].body);
				}
			break;
			case __DIALOGUE_S.SET:
				_e = { k: __DIALOGUE_X.VAR, v: _s.v, line: _s.line, at: _s.at, t: undefined, src: _s.v };
				_e.t = __dialogue_variable_type(_cx, _e);
				_cx.used[$ __DIALOGUE_KEY + _s.v] = true;
				__dialogue_type_root(_cx, _s.e);
				array_push(_cx.roots, { e: _e, file: _cx.file });
				if (__dialogue_type(_s.e.t).name != "<ERROR>") __dialogue_rule(_cx, 1, _s.e.t, _e.t, _s, "YS0050", _s.v + " (%b) cannot be assigned a %a");
			break;
			case __DIALOGUE_S.OPTIONS:
			case __DIALOGUE_S.GROUP:
				for (j = 0; j < array_length(_s.items); j++) {
					__dialogue_type_line(_cx, _s.items[j].ln);
					__dialogue_type_body(_cx, _s.items[j].body);
				}
			break;
			case __DIALOGUE_S.COMMAND: __dialogue_type_parts(_cx, _s.parts); break;
			case __DIALOGUE_S.DECLARE: __dialogue_type_declare(_cx, _s); break;
			case __DIALOGUE_S.JUMP:
				if (_s.e != undefined) {
					__dialogue_type_root(_cx, _s.e);
					__dialogue_rule(_cx, 1, _s.e.t, global.__dialogue_type_string, _s, "YS0050", "jump statement's expression must be convertible to String, but %a is not");
				}
			break;
			case __DIALOGUE_S.ONCE:
				if (_s.e != undefined) __dialogue_type_condition(_cx, _s.e, "once statement's expression");
				_t = "'once' statement in file " + _cx.file.name + ", node " + _cx.node.title + ", line " + string(_s.line);
				_s.name = __DIALOGUE_ONCE + __dialogue_crc(_t);
				__dialogue_hidden_variable(_cx, _s.name, global.__dialogue_type_bool, bool(false));
				__dialogue_type_body(_cx, _s.body);
				if (_s.alt != undefined) __dialogue_type_body(_cx, _s.alt);
			break;
			case __DIALOGUE_S.BLOCK: __dialogue_type_body(_cx, _s.body); break;
		}
	}
}

function __dialogue_type_declare(_cx, _s) {
	var _k = __DIALOGUE_KEY + _s.v, _d = _cx.decls[$ _k], _t, _x;
	if (_d != undefined && !_d.implicit) {
		__dialogue_diag(_cx, "YS0039", _cx.file, _s.line, _s.at, "Redeclaration of existing variable " + _s.v);
		if (_d.line > 0) __dialogue_diag(_cx, "YS0039", _d.file, _d.line, _d.at, "Redeclaration of existing variable " + _s.v);
		return;
	}
	__dialogue_type_root(_cx, _s.e);
	_t = _s.e.t;
	if (_s.type != "") {
		_x = _s.type == "string" ? global.__dialogue_type_string : (_s.type == "number" ? global.__dialogue_type_number : (_s.type == "bool" ? global.__dialogue_type_bool : undefined));
		var _m = _s.v + " is declared to be a " + (_x == undefined ? _s.type : _x.name) + ", but its initial value '" + _s.e.src + "' is a %a";
		if (_x != undefined) __dialogue_same_type(_cx, _t, _x, _s, _m, "YS0053");
		else __dialogue_rule(_cx, 4, _t, _s.type, _s, "YS0053", _m);
	}
	if (_d != undefined) {
		__dialogue_same_type(_cx, _d.type, _t, _s, _s.v + " was declared to be a %b, but it was used elsewhere as a %a");
		_d.implicit = false;
		_d.type = _t;
		_d.e = _s.e;
		_d.line = _s.line;
		_d.at = _s.at;
		_d.file = _cx.file;
	} else {
		_cx.decls[$ _k] = { name: _s.v, type: _t, implicit: false, def: undefined, smart: false, e: _s.e, line: _s.line, at: _s.at, file: _cx.file, hidden: false, state: 0 };
		array_push(_cx.decl_order, _k);
	}
}

/// The enums of a file become types
function __dialogue_find_enums(_cx, _body) {
	var i, j, _s, _t, _c, _raw, _ok, _seen, _v, _k, _mixed;
	for (i = 0; i < array_length(_body); i++) {
		_s = _body[i];
		if (_s.k == __DIALOGUE_S.IF) for (j = 0; j < array_length(_s.clauses); j++) __dialogue_find_enums(_cx, _s.clauses[j].body);
		else if (_s.k == __DIALOGUE_S.OPTIONS || _s.k == __DIALOGUE_S.GROUP) for (j = 0; j < array_length(_s.items); j++) __dialogue_find_enums(_cx, _s.items[j].body);
		else if (_s.k == __DIALOGUE_S.BLOCK) __dialogue_find_enums(_cx, _s.body);
		else if (_s.k == __DIALOGUE_S.ONCE) {
			__dialogue_find_enums(_cx, _s.body);
			if (_s.alt != undefined) __dialogue_find_enums(_cx, _s.alt);
		}
		if (_s.k != __DIALOGUE_S.ENUM) continue;
		_ok = _s.title != "String" && _s.title != "Number" && _s.title != "Bool" && _s.title != "Any";
		for (j = 0; j < array_length(_cx.enums); j++) if (_cx.enums[j].name == _s.title) _ok = false;
		if (!_ok) {
			__dialogue_diag(_cx, "YS0040", _cx.file, _s.line, _s.at, "Redeclaration of existing type " + _s.title);
			continue;
		}
		_t = { open: false, ref: undefined, name: _s.title, raw: undefined, cases: {}, first: 0 };
		_raw = 0;    // 1 numbers, 2 texts, 3 none
		_seen = {};
		_mixed = false;
		for (j = 0; j < array_length(_s.cases); j++) {
			_c = _s.cases[j];
			_k = _c.e == undefined ? 3 : (_c.e.k == __DIALOGUE_X.NUMBER ? 1 : (_c.e.k == __DIALOGUE_X.STRING ? 2 : 4));
			if (_k == 4) {
				__dialogue_diag(_cx, "YS0035", _cx.file, _s.line, _s.at, "Enum raw values must be Number or String");
				_ok = false;
			}
			if (_raw == 0 || (_raw == 3 && _k != 3)) _raw = _raw == 0 ? _k : _k + 10;
			else if (_k == 3 && _raw != 3) _mixed = true;
			else if (_k != 3 && (_raw mod 10) != _k) {
				__dialogue_diag(_cx, "YS0035", _cx.file, _s.line, _s.at, "Enum member raw values may only be of a single type (they can't be a combination of Number and String)");
				_ok = false;
				break;
			}
		}
		if (!_ok) continue;
		if (_mixed || _raw > 10) {
			for (j = 0; j < array_length(_s.cases); j++) if (_s.cases[j].e == undefined) __dialogue_diag(_cx, "YS0035", _cx.file, _s.cases[j].line, _s.cases[j].at, "Enum case " + _s.cases[j].title + " must also have a raw value (if any cases have a value, then they all must have one)");
			continue;
		}
		for (j = 0; j < array_length(_s.cases); j++) {
			_c = _s.cases[j];
			_v = _raw == 3 ? j : _c.e.v;
			_k = __DIALOGUE_KEY + __dialogue_to_text(_v);
			if (_seen[$ _k] != undefined) {
				__dialogue_diag(_cx, "YS0035", _cx.file, _c.line, _c.at, "Enum case " + _c.title + " must have a unique raw value (" + __dialogue_to_text(_v) + " is used by another case)");
				__dialogue_diag(_cx, "YS0035", _cx.file, _seen[$ _k].line, _seen[$ _k].at, "Enum case " + _seen[$ _k].title + " must have a unique raw value (" + __dialogue_to_text(_v) + " is used by another case)");
				_ok = false;
			}
			_seen[$ _k] = _c;
			if (_raw == 1 && sign(frac(_v)) != 0) {
				__dialogue_diag(_cx, "YS0035", _cx.file, _s.line, _s.at, "Number raw values on enum cases must be integers");
				_ok = false;
			}
			if (_t.cases[$ __DIALOGUE_KEY + _c.title] != undefined) {
				__dialogue_diag(_cx, "YS0035", _cx.file, _c.line, _c.at, "Enum case " + _c.title + " must have a unique name.");
				_ok = false;
			}
			_t.cases[$ __DIALOGUE_KEY + _c.title] = [_v];
			if (j == 0) _t.first = _v;
		}
		if (!_ok) continue;
		_t.raw = _raw == 2 ? global.__dialogue_type_string : global.__dialogue_type_number;
		array_push(_cx.enums, _t);
	}
}

// ------------------------------------------------------------------ the names of lines

/// Marks the line just before options with the tag "lastline"
function __dialogue_mark_last(_body) {
	var i, j, _s;
	for (i = 0; i < array_length(_body); i++) {
		_s = _body[i];
		if (_s.k == __DIALOGUE_S.IF) for (j = 0; j < array_length(_s.clauses); j++) __dialogue_mark_last(_s.clauses[j].body);
		else if (_s.k == __DIALOGUE_S.OPTIONS) {
			for (j = 0; j < array_length(_s.items); j++) __dialogue_mark_last(_s.items[j].body);
			if (i > 0 && _body[i - 1].k == __DIALOGUE_S.LINE) _body[i - 1].last = true;
		}
	}
}

/// The text of a line or command with {0}, {1}... where its expressions are
function __dialogue_composed(_parts) {
	var _r = "", i, _n = 0;
	for (i = 0; i < array_length(_parts); i++) {
		if (is_struct(_parts[i])) {
			_r += "{" + string(_n) + "}";
			_n++;
		} else _r += _parts[i];
	}
	return _r;
}

function __dialogue_name_line(_cx, _ln) {
	var i, _t, _id = "", _shadow = "", _id_tag = undefined, _shadow_tag = undefined, _many = 0, _tags = [], _implicit = false;
	for (i = 0; i < array_length(_ln.tags); i++) {
		_t = _ln.tags[i].text;
		array_push(_tags, _t);
		if (__dialogue_starts(_t, "line:")) {
			if (_id_tag == undefined) _id_tag = _ln.tags[i];
			_id = _id_tag.text;
			_many++;
		} else if (__dialogue_starts(_t, "shadow:")) {
			if (_shadow_tag == undefined) _shadow_tag = _ln.tags[i];
			_shadow = "line:" + string_delete(_shadow_tag.text, 1, 7);
			_many++;
		}
	}
	if (_many > 1) {
		for (i = 0; i < array_length(_ln.tags); i++) {
			_t = _ln.tags[i];
			if (!__dialogue_starts(_t.text, "line:") && !__dialogue_starts(_t.text, "shadow:")) continue;
			if (_id != "" && _shadow != "") __dialogue_diag(_cx, "YS0017", _cx.file, _t.line, _t.at, "Lines cannot have both a '#line' tag and a '#shadow' tag.");
			else __dialogue_diag(_cx, "YS0062", _cx.file, _t.line, _t.at, "Dialogue has multiple '#line' or '#shadow' IDs.");
		}
		return;
	}
	if (_ln.last) array_push(_tags, "lastline");
	if (_id != "" && _cx.strings[$ __DIALOGUE_KEY + _id] != undefined) {
		var _o = _cx.strings[$ __DIALOGUE_KEY + _id];
		__dialogue_diag(_cx, "YS0018", _cx.file, _id_tag.line, _id_tag.at, "Duplicate line ID '" + _id + "'");
		__dialogue_diag(_cx, "YS0018", _o.from, _o.line, _o.id_at, "Duplicate line ID '" + _id + "'");
		return;
	}
	if (_id == "") {
		var _seed = _cx.file.name + _cx.node.title + string(array_length(_cx.ids));
		for (i = 0; i < 1000; i++) {
			_id = "line:" + (_shadow != "" ? "sh_" : "") + __dialogue_crc(_seed + (i > 0 ? string(i) : ""));
			if (_cx.strings[$ __DIALOGUE_KEY + _id] == undefined) break;
		}
		_implicit = true;
	}
	_ln.id = _id;
	_cx.strings[$ __DIALOGUE_KEY + _id] = { text: __dialogue_trim(__dialogue_composed(_ln.parts)), node: _cx.node.title, line: _ln.line, file: _cx.file.name, tags: _tags, implicit: _implicit, shadow: _shadow, from: _cx.file,
		at: _ln.at, id_at: _id_tag == undefined ? _ln.at : _id_tag.at, filled: array_length(_ln.parts) > 1 || is_struct(_ln.parts[0]) };
	array_push(_cx.ids, _id);
}

function __dialogue_name_lines(_cx, _body) {
	var i, j, _s;
	for (i = 0; i < array_length(_body); i++) {
		_s = _body[i];
		switch (_s.k) {
			case __DIALOGUE_S.LINE: __dialogue_name_line(_cx, _s); break;
			case __DIALOGUE_S.IF: for (j = 0; j < array_length(_s.clauses); j++) __dialogue_name_lines(_cx, _s.clauses[j].body); break;
			case __DIALOGUE_S.OPTIONS:
			case __DIALOGUE_S.GROUP:
				for (j = 0; j < array_length(_s.items); j++) {
					__dialogue_name_line(_cx, _s.items[j].ln);
					__dialogue_name_lines(_cx, _s.items[j].body);
				}
			break;
			case __DIALOGUE_S.ONCE:
				__dialogue_name_lines(_cx, _s.body);
				if (_s.alt != undefined) __dialogue_name_lines(_cx, _s.alt);
			break;
			case __DIALOGUE_S.BLOCK: __dialogue_name_lines(_cx, _s.body); break;
		}
	}
}

function __dialogue_check_shadows(_cx) {
	var i, _s, _o;
	for (i = 0; i < array_length(_cx.ids); i++) {
		_s = _cx.strings[$ __DIALOGUE_KEY + _cx.ids[i]];
		if (_s.shadow == "") continue;
		_o = _cx.strings[$ __DIALOGUE_KEY + _s.shadow];
		if (_o == undefined) {
			__dialogue_diag(_cx, "YS0042", _s.from, _s.line, _s.at, "Unknown line ID " + _s.shadow + " for shadow line");
			continue;
		}
		if (_o.filled) __dialogue_diag(_cx, "YS0043", _s.from, _s.line, _s.at, "Shadow lines must not have expressions");
		if (_o.text != _s.text) __dialogue_diag(_cx, "YS0044", _s.from, _s.line, _s.at, "Shadow lines must have the same text as their source");
	}
	for (i = 0; i < array_length(_cx.ids); i++) {
		_s = _cx.strings[$ __DIALOGUE_KEY + _cx.ids[i]];
		if (_s.shadow != "") _s.text = undefined;
	}
}

// ------------------------------------------------------------------ nodes, groups and jumps

function __dialogue_check_nodes(_cx) {
	var i, j, _nd, _same, _k, _whens, _by = {}, _titles = [], _subs, _twice, _c, _code;
	for (i = 0; i < array_length(_cx.nodes); i++) {
		_nd = _cx.nodes[i];
		if (_nd.title == "") continue;
		_k = __DIALOGUE_KEY + _nd.title;
		if (_by[$ _k] == undefined) {
			_by[$ _k] = [];
			array_push(_titles, _k);
		}
		array_push(_by[$ _k], _nd);
		// the characters that a subtitle can't have
		if (_nd.subtitle != "") for (j = 1; j <= string_length(_nd.subtitle); j++) {
			_c = string_char_at(_nd.subtitle, j);
			_code = ord(_c);
			if (string_pos(_c, ".[<>]{}|:#$") == 0 && !__dialogue_is_space(_code) && !(j == 1 && _code >= 48 && _code <= 57)) continue;
			__dialogue_diag(_cx, "YS0027", _nd.from, _nd.subtitle_line, -1, "Unexpected '" + _c + "' in node subtitle. Titles can only contain letters, numbers, and underscores.");
			break;
		}
	}
	for (i = 0; i < array_length(_titles); i++) {
		_same = _by[$ _titles[i]];
		if (array_length(_same) < 2) continue;
		_whens = 0;
		for (j = 0; j < array_length(_same); j++) if (array_length(_same[j].whens) > 0) _whens++;
		_subs = {};
		_twice = "";
		for (j = 0; j < array_length(_same); j++) {
			_nd = _same[j];
			if (_whens == 0) __dialogue_diag(_cx, "YS0011", _nd.from, _nd.title_line, _nd.title_at, "Duplicate node title: '" + _nd.title + "'");
			else if (array_length(_nd.whens) == 0) __dialogue_diag(_cx, "YS0031", _nd.from, _nd.title_line, _nd.title_at, "All nodes in the group '" + _nd.title + "' must have a 'when' clause (use 'when: always' if you want this node to not have any conditions).");
			if (_nd.subtitle == "") continue;
			if (_subs[$ __DIALOGUE_KEY + _nd.subtitle] != undefined) _twice = _nd.subtitle;
			_subs[$ __DIALOGUE_KEY + _nd.subtitle] = true;
		}
		if (_twice != "" && _whens > 0) for (j = 0; j < array_length(_same); j++) __dialogue_diag(_cx, "YS0032", _same[j].from, max(_same[j].subtitle_line, _same[j].line), -1, "More than one node in group " + _same[j].title + " has subtitle " + _twice + ".");
	}
	// the nodes of a group get names of their own
	for (i = 0; i < array_length(_cx.nodes); i++) {
		_nd = _cx.nodes[i];
		_nd.unique = _nd.title;
		if (array_length(_nd.whens) > 0 && _nd.title != "") {
			_nd.group = _nd.title;
			_nd.unique = _nd.title + "." + (_nd.subtitle != "" ? _nd.subtitle : __dialogue_crc(_nd.file + _nd.title + string(_nd.line)));
			_cx.titles[$ __DIALOGUE_KEY + _nd.group] = true;
		}
		_cx.titles[$ __DIALOGUE_KEY + _nd.unique] = true;
	}
}

/// Jumps to nodes that don't exist, assignments to smart variables, and the nodes that visited() asks for
function __dialogue_check_body(_cx, _body) {
	var i, j, _s;
	for (i = 0; i < array_length(_body); i++) {
		_s = _body[i];
		switch (_s.k) {
			case __DIALOGUE_S.LINE: __dialogue_track_line(_cx, _s); break;
			case __DIALOGUE_S.IF:
				for (j = 0; j < array_length(_s.clauses); j++) {
					if (_s.clauses[j].e != undefined) __dialogue_track(_cx, _s.clauses[j].e);
					__dialogue_check_body(_cx, _s.clauses[j].body);
				}
			break;
			case __DIALOGUE_S.SET:
				__dialogue_track(_cx, _s.e);
				var _d = _cx.decls[$ __DIALOGUE_KEY + _s.v];
				if (_d != undefined && _d.smart) __dialogue_diag(_cx, "YS0030", _cx.file, _s.line, _s.at, _s.v + " cannot be modified (it's a smart variable and is always equal to " + _d.e.src + ")");
			break;
			case __DIALOGUE_S.OPTIONS:
			case __DIALOGUE_S.GROUP:
				for (j = 0; j < array_length(_s.items); j++) {
					__dialogue_track_line(_cx, _s.items[j].ln);
					__dialogue_check_body(_cx, _s.items[j].body);
				}
			break;
			case __DIALOGUE_S.COMMAND: for (j = 0; j < array_length(_s.parts); j++) if (is_struct(_s.parts[j])) __dialogue_track(_cx, _s.parts[j]); break;
			case __DIALOGUE_S.DECLARE: __dialogue_track(_cx, _s.e); break;
			case __DIALOGUE_S.JUMP:
				if (_s.e != undefined) __dialogue_track(_cx, _s.e);
				else if (_cx.titles[$ __DIALOGUE_KEY + _s.to] == undefined) __dialogue_diag(_cx, "YS0012", _cx.file, _s.line, _s.to_at, "Jump to undefined node: '" + _s.to + "'");
			break;
			case __DIALOGUE_S.ONCE:
				if (_s.e != undefined) __dialogue_track(_cx, _s.e);
				__dialogue_check_body(_cx, _s.body);
				if (_s.alt != undefined) __dialogue_check_body(_cx, _s.alt);
			break;
			case __DIALOGUE_S.BLOCK: __dialogue_check_body(_cx, _s.body); break;
		}
	}
}

function __dialogue_track_line(_cx, _ln) {
	var i;
	for (i = 0; i < array_length(_ln.parts); i++) if (is_struct(_ln.parts[i])) __dialogue_track(_cx, _ln.parts[i]);
	if (_ln.cond != undefined) __dialogue_track(_cx, _ln.cond);
}

/// Gives the text that the expression is or ends with, for visited("Node")
function __dialogue_track(_cx, _e) {
	var i, _t;
	switch (_e.k) {
		case __DIALOGUE_X.STRING: return _e.v;
		case __DIALOGUE_X.NEG: case __DIALOGUE_X.NOT: return __dialogue_track(_cx, _e.a);
		case __DIALOGUE_X.PARENS: __dialogue_track(_cx, _e.a); break;
		case __DIALOGUE_X.BINARY:
			__dialogue_track(_cx, _e.a);
			return __dialogue_track(_cx, _e.b);
		case __DIALOGUE_X.CALL:
			for (i = 0; i < array_length(_e.args); i++) {
				_t = __dialogue_track(_cx, _e.args[i]);
				if (i > 0 || _t == undefined || (_e.v != "visited" && _e.v != "visited_count")) continue;
				_cx.tracked[$ __DIALOGUE_KEY + _t] = true;
				if (_cx.node.group != "" && !_cx.heading) _cx.tracked[$ __DIALOGUE_KEY + _cx.node.group] = true;
			}
		break;
	}
	return undefined;
}

/// What a declared variable starts with, or that it is worked out each time
function __dialogue_first_values(_cx) {
	var i, _d, _e, _t;
	for (i = 0; i < array_length(_cx.decl_order); i++) {
		_d = _cx.decls[$ _cx.decl_order[i]];
		_t = __dialogue_type(_d.type);
		if (_d.e == undefined) {
			if (_d.def == undefined) _d.def = _t.first;
			continue;
		}
		_e = _d.e;
		if (_e.k == __DIALOGUE_X.NUMBER || _e.k == __DIALOGUE_X.STRING || _e.k == __DIALOGUE_X.BOOL) _d.def = _e.v;
		else if (_e.k == __DIALOGUE_X.NEG && _e.a.k == __DIALOGUE_X.NUMBER) _d.def = -_e.a.v;
		else if (_e.k == __DIALOGUE_X.MEMBER) _d.def = _t.cases == undefined ? 0 : _t.cases[$ __DIALOGUE_KEY + _e.v][0];
		else _d.smart = true;
	}
	for (i = 0; i < array_length(_cx.decl_order); i++) {
		_d = _cx.decls[$ _cx.decl_order[i]];
		if (!_d.smart || _d.state != 0) continue;
		__dialogue_find_loop(_cx, _d, _d.e);
	}
}

/// Smart variables that need themselves. state: 0 not looked at, 1 being looked at, 2 fine or reported
function __dialogue_find_loop(_cx, _d, _e) {
	var i;
	_d.state = 1;
	switch (_e.k) {
		case __DIALOGUE_X.VAR:
			var _o = _cx.decls[$ __DIALOGUE_KEY + _e.v];
			if (_o == undefined || !_o.smart) break;
			if (_o.state == 1) __dialogue_diag(_cx, "YS0045", _d.file, _e.line, _e.at, "Smart variables cannot contain reference loops (referencing " + _e.v + " here creates a loop for the smart variable " + _d.name + ").");
			else if (_o.state == 0) __dialogue_find_loop(_cx, _o, _o.e);
		break;
		case __DIALOGUE_X.PARENS: case __DIALOGUE_X.NEG: case __DIALOGUE_X.NOT: __dialogue_find_loop(_cx, _d, _e.a); break;
		case __DIALOGUE_X.BINARY:
			__dialogue_find_loop(_cx, _d, _e.a);
			_d.state = 1;
			__dialogue_find_loop(_cx, _d, _e.b);
		break;
		case __DIALOGUE_X.CALL: for (i = 0; i < array_length(_e.args); i++) {
			_d.state = 1;
			__dialogue_find_loop(_cx, _d, _e.args[i]);
		}
		break;
	}
	_d.state = 2;
}

/// Expressions whose type nothing tells
function __dialogue_check_known(_cx, _e) {
	var i;
	if (__dialogue_type(_e.t).open) {
		__dialogue_diag(_cx, "YS0029", _cx.file, _e.line, _e.at, "Can't determine the type of the expression " + _e.src + ".");
		return;
	}
	switch (_e.k) {
		case __DIALOGUE_X.PARENS: case __DIALOGUE_X.NEG: case __DIALOGUE_X.NOT: __dialogue_check_known(_cx, _e.a); break;
		case __DIALOGUE_X.BINARY:
			__dialogue_check_known(_cx, _e.a);
			__dialogue_check_known(_cx, _e.b);
			// what the runtime has no function for
			var _t = __dialogue_type(_e.a.t);
			if (_e.op >= __DIALOGUE_TK.LE && _e.op <= __DIALOGUE_TK.GT && _e.op != __DIALOGUE_TK.EQ && _t.name != "Number" && _t.name != "<ERROR>")
				__dialogue_diag(_cx, "YS0050", _cx.file, _e.line, _e.at, "Operation '" + __dialogue_op_text(_e.op) + "' can't be used with a value of type " + _t.name);
		break;
		case __DIALOGUE_X.CALL: for (i = 0; i < array_length(_e.args); i++) __dialogue_check_known(_cx, _e.args[i]); break;
	}
}

// ------------------------------------------------------------------ instructions

function __dialogue_emit(_cx, _i) {
	array_push(_cx.code, _i);
	if (array_length(_cx.code) > __DIALOGUE_LARGEST_NODE) __dialogue_throw("A node needs more than " + string(__DIALOGUE_LARGEST_NODE) + " instructions. Do its smart variables use each other many times?");
	return _i;
}

function __dialogue_op_name(_op, _type) {
	var _t = __dialogue_type(_type), _n = _t.cases != undefined ? "Enum" : _t.name;
	switch (_op) {
		case __DIALOGUE_TK.ADD: case __DIALOGUE_TK.ADD_SET: return _n + ".Add";
		case __DIALOGUE_TK.SUB: case __DIALOGUE_TK.SUB_SET: return _n + ".Minus";
		case __DIALOGUE_TK.MUL: case __DIALOGUE_TK.MUL_SET: return _n + ".Multiply";
		case __DIALOGUE_TK.DIV: case __DIALOGUE_TK.DIV_SET: return _n + ".Divide";
		case __DIALOGUE_TK.MOD: case __DIALOGUE_TK.MOD_SET: return _n + ".Modulo";
		case __DIALOGUE_TK.LE: return _n + ".LessThanOrEqualTo";
		case __DIALOGUE_TK.GE: return _n + ".GreaterThanOrEqualTo";
		case __DIALOGUE_TK.LT: return _n + ".LessThan";
		case __DIALOGUE_TK.GT: return _n + ".GreaterThan";
		case __DIALOGUE_TK.EQ: return _n + ".EqualTo";
		case __DIALOGUE_TK.NE: return _n + ".NotEqualTo";
		case __DIALOGUE_TK.AND: return _n + ".And";
		case __DIALOGUE_TK.OR: return _n + ".Or";
		case __DIALOGUE_TK.XOR: return _n + ".Xor";
	}
	return "";
}

function __dialogue_emit_call(_cx, _count, _name) {
	__dialogue_emit(_cx, [__DIALOGUE_OP.NUMBER, _count]);
	__dialogue_emit(_cx, [__DIALOGUE_OP.CALL, _name]);
}

function __dialogue_emit_expr(_cx, _e) {
	var i, _d;
	switch (_e.k) {
		case __DIALOGUE_X.NUMBER: __dialogue_emit(_cx, [__DIALOGUE_OP.NUMBER, _e.v]); break;
		case __DIALOGUE_X.STRING: __dialogue_emit(_cx, [__DIALOGUE_OP.STRING, _e.v]); break;
		case __DIALOGUE_X.BOOL: __dialogue_emit(_cx, [__DIALOGUE_OP.BOOL, _e.v]); break;
		case __DIALOGUE_X.VAR:
			_d = _cx.decls[$ __DIALOGUE_KEY + _e.v];
			if (_d.smart) __dialogue_emit_expr(_cx, _d.e);
			else __dialogue_emit(_cx, [__DIALOGUE_OP.GET, _e.v]);
		break;
		case __DIALOGUE_X.MEMBER:
			_d = __dialogue_type(_e.t).cases[$ __DIALOGUE_KEY + _e.v][0];
			__dialogue_emit(_cx, [is_string(_d) ? __DIALOGUE_OP.STRING : __DIALOGUE_OP.NUMBER, _d]);
		break;
		case __DIALOGUE_X.PARENS: __dialogue_emit_expr(_cx, _e.a); break;
		case __DIALOGUE_X.NEG:
			__dialogue_emit_expr(_cx, _e.a);
			__dialogue_emit_call(_cx, 1, "Number.UnaryMinus");
		break;
		case __DIALOGUE_X.NOT:
			__dialogue_emit_expr(_cx, _e.a);
			__dialogue_emit_call(_cx, 1, "Bool.Not");
		break;
		case __DIALOGUE_X.BINARY:
			__dialogue_emit_expr(_cx, _e.a);
			__dialogue_emit_expr(_cx, _e.b);
			__dialogue_emit_call(_cx, 2, __dialogue_op_name(_e.op, _e.a.t));
		break;
		case __DIALOGUE_X.CALL:
			for (i = 0; i < array_length(_e.args); i++) __dialogue_emit_expr(_cx, _e.args[i]);
			__dialogue_emit_call(_cx, array_length(_e.args), _e.v);
		break;
	}
}

function __dialogue_emit_parts(_cx, _parts) {
	var i, _n = 0;
	for (i = 0; i < array_length(_parts); i++) if (is_struct(_parts[i])) {
		__dialogue_emit_expr(_cx, _parts[i]);
		_n++;
	}
	return _n;
}

function __dialogue_emit_once(_cx, _name, _e) {
	__dialogue_emit(_cx, [__DIALOGUE_OP.GET, _name]);
	__dialogue_emit_call(_cx, 1, "Bool.Not");
	if (_e == undefined) return;
	__dialogue_emit_expr(_cx, _e);
	__dialogue_emit_call(_cx, 2, "Bool.And");
}

function __dialogue_emit_seen(_cx, _name) {
	__dialogue_emit(_cx, [__DIALOGUE_OP.BOOL, bool(true)]);
	__dialogue_emit(_cx, [__DIALOGUE_OP.SET, _name]);
	__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
}

function __dialogue_emit_condition(_cx, _ln) {
	if (_ln.once) __dialogue_emit_once(_cx, __DIALOGUE_ONCE + _ln.id, _ln.cond);
	else if (_ln.cond != undefined) __dialogue_emit_expr(_cx, _ln.cond);
}

/// How much a condition asks: the best content is the one with the most
function __dialogue_weight(_e) {
	switch (_e.k) {
		case __DIALOGUE_X.PARENS: case __DIALOGUE_X.NEG: case __DIALOGUE_X.NOT: return __dialogue_weight(_e.a);
		case __DIALOGUE_X.BINARY: return __dialogue_weight(_e.a) + __dialogue_weight(_e.b) + ((_e.op >= __DIALOGUE_TK.AND && _e.op <= __DIALOGUE_TK.XOR) ? 1 : 0);
		case __DIALOGUE_X.CALL:
			var i, _n = 0;
			for (i = 0; i < array_length(_e.args); i++) _n += __dialogue_weight(_e.args[i]);
			return _n;
	}
	return 0;
}

function __dialogue_emit_body(_cx, _body) {
	var i, j, _s, _n, _jump, _ends, _it, _adds, _c = _cx.code, _t;
	for (i = 0; i < array_length(_body); i++) {
		_s = _body[i];
		switch (_s.k) {
			case __DIALOGUE_S.LINE:
				__dialogue_emit_condition(_cx, _s);
				if (_s.is_cond) _jump = __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP_FALSE, 0]);
				if (_s.once) __dialogue_emit_seen(_cx, __DIALOGUE_ONCE + _s.id);
				_n = __dialogue_emit_parts(_cx, _s.parts);
				__dialogue_emit(_cx, [__DIALOGUE_OP.LINE, _s.id, _n]);
				if (_s.is_cond) {
					_jump[@ 1] = array_length(_c);
					__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
				}
			break;
			case __DIALOGUE_S.IF:
				_ends = [];
				for (j = 0; j < array_length(_s.clauses); j++) {
					_it = _s.clauses[j];
					if (_it.e != undefined) {
						__dialogue_emit_expr(_cx, _it.e);
						_jump = __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP_FALSE, 0]);
					}
					__dialogue_emit_body(_cx, _it.body);
					array_push(_ends, __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP, 0]));
					if (_it.e != undefined) {
						_jump[@ 1] = array_length(_c);
						__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
					}
				}
				for (j = 0; j < array_length(_ends); j++) {
					_t = _ends[j];
					_t[@ 1] = array_length(_c);
				}
			break;
			case __DIALOGUE_S.SET:
				if (_s.op != __DIALOGUE_TK.ASSIGN) {
					_t = _cx.decls[$ __DIALOGUE_KEY + _s.v];
					if (_t.smart) __dialogue_emit_expr(_cx, _t.e);
					else __dialogue_emit(_cx, [__DIALOGUE_OP.GET, _s.v]);
				}
				__dialogue_emit_expr(_cx, _s.e);
				if (_s.op != __DIALOGUE_TK.ASSIGN) __dialogue_emit_call(_cx, 2, __dialogue_op_name(_s.op, _s.e.t));
				__dialogue_emit(_cx, [__DIALOGUE_OP.SET, _s.v]);
				__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
			break;
			case __DIALOGUE_S.OPTIONS:
				_adds = [];
				_ends = [];
				for (j = 0; j < array_length(_s.items); j++) {
					_it = _s.items[j].ln;
					__dialogue_emit_condition(_cx, _it);
					_n = __dialogue_emit_parts(_cx, _it.parts);
					array_push(_adds, __dialogue_emit(_cx, [__DIALOGUE_OP.OPTION, _it.id, 0, _n, _it.is_cond]));
				}
				__dialogue_emit(_cx, [__DIALOGUE_OP.SHOW]);
				array_push(_ends, __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP_FALSE, 0]));
				__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
				__dialogue_emit(_cx, [__DIALOGUE_OP.PEEK_JUMP]);
				for (j = 0; j < array_length(_s.items); j++) {
					_it = _s.items[j];
					_t = _adds[j];
					_t[@ 2] = array_length(_c);
					__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
					if (_it.ln.once) __dialogue_emit_seen(_cx, __DIALOGUE_ONCE + _it.ln.id);
					__dialogue_emit_body(_cx, _it.body);
					array_push(_ends, __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP, 0]));
				}
				for (j = 0; j < array_length(_ends); j++) {
					_t = _ends[j];
					_t[@ 1] = array_length(_c);
				}
			break;
			case __DIALOGUE_S.GROUP:
				_adds = [];
				_ends = [];
				for (j = 0; j < array_length(_s.items); j++) {
					_it = _s.items[j].ln;
					_n = 0;
					if (_it.is_cond) {
						__dialogue_emit_condition(_cx, _it);
						_n = (_it.once ? 1 : 0) + (_it.cond != undefined ? __dialogue_weight(_it.cond) + 1 : 0);
					} else __dialogue_emit(_cx, [__DIALOGUE_OP.BOOL, bool(true)]);
					array_push(_adds, __dialogue_emit(_cx, [__DIALOGUE_OP.CANDIDATE, _it.id, _n, 0]));
				}
				__dialogue_emit(_cx, [__DIALOGUE_OP.SELECT]);
				array_push(_ends, __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP_FALSE, 0]));
				__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
				__dialogue_emit(_cx, [__DIALOGUE_OP.PEEK_JUMP]);
				for (j = 0; j < array_length(_s.items); j++) {
					_it = _s.items[j];
					_t = _adds[j];
					_t[@ 3] = array_length(_c);
					__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
					if (_it.ln.once) __dialogue_emit_seen(_cx, __DIALOGUE_ONCE + _it.ln.id);
					_n = __dialogue_emit_parts(_cx, _it.ln.parts);
					__dialogue_emit(_cx, [__DIALOGUE_OP.LINE, _it.ln.id, _n]);
					__dialogue_emit_body(_cx, _it.body);
					array_push(_ends, __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP, 0]));
				}
				for (j = 0; j < array_length(_ends); j++) {
					_t = _ends[j];
					_t[@ 1] = array_length(_c);
				}
			break;
			case __DIALOGUE_S.COMMAND:
				_n = __dialogue_emit_parts(_cx, _s.parts);
				_t = __dialogue_composed(_s.parts);
				if (_t == "stop") __dialogue_emit(_cx, [__DIALOGUE_OP.STOP]);
				else __dialogue_emit(_cx, [__DIALOGUE_OP.COMMAND, _t, _n]);
			break;
			case __DIALOGUE_S.JUMP:
				if (_s.e != undefined) {
					__dialogue_emit_expr(_cx, _s.e);
					__dialogue_emit(_cx, [_s.detour ? __DIALOGUE_OP.PEEK_DETOUR : __DIALOGUE_OP.PEEK_NODE]);
				} else __dialogue_emit(_cx, [_s.detour ? __DIALOGUE_OP.DETOUR : __DIALOGUE_OP.NODE, _s.to]);
			break;
			case __DIALOGUE_S.ENUM:
				for (j = 0; j < array_length(_s.cases); j++) if (_s.cases[j].e != undefined) __dialogue_emit_expr(_cx, _s.cases[j].e);    // of no use, but Yarn Spinner's compiler does it too
			break;
			case __DIALOGUE_S.RETURN: __dialogue_emit(_cx, [__DIALOGUE_OP.RETURN]); break;
			case __DIALOGUE_S.ONCE:
				__dialogue_emit_once(_cx, _s.name, _s.e);
				_jump = __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP_FALSE, 0]);
				__dialogue_emit_seen(_cx, _s.name);
				__dialogue_emit_body(_cx, _s.body);
				if (_s.alt != undefined) {
					_t = __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP, 0]);
					_jump[@ 1] = array_length(_c);
					__dialogue_emit_body(_cx, _s.alt);
					_t[@ 1] = array_length(_c);
				} else _jump[@ 1] = array_length(_c);
				__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
			break;
			case __DIALOGUE_S.BLOCK: __dialogue_emit_body(_cx, _s.body); break;
		}
	}
}

/// A finished node goes into the program
function __dialogue_add_node(_cx, _name, _heads, _code) {
	var _n = { name: _name, heads: _heads, code: _code, lines: undefined };
	_cx.program.nodes[$ __DIALOGUE_KEY + _name] = _n;
	array_push(_cx.program.names, _name);
	return _n;
}

function __dialogue_emit_nodes(_cx) {
	var i, j, _nd, _h, _d, _n, _k, _groups = {}, _order = [], _names, _score, _var, _w, _g, _adds, _t;
	for (i = 0; i < array_length(_cx.nodes); i++) {
		_nd = _cx.nodes[i];
		_cx.node = _nd;
		if (_nd.group != "") {
			_k = __DIALOGUE_KEY + _nd.group;
			if (_groups[$ _k] == undefined) {
				_groups[$ _k] = [];
				array_push(_order, _k);
			}
			array_push(_groups[$ _k], _nd);
		}
		if (_cx.skip[$ __DIALOGUE_KEY + _nd.unique] != undefined) continue;
		_h = [["title", _nd.unique]];
		if (_nd.group != "") array_push(_h, [__DIALOGUE_H_GROUP, _nd.group]);
		for (j = 0; j < array_length(_nd.heads); j++) array_push(_h, [_nd.heads[j].key, _nd.heads[j].value]);
		if (_cx.tracked[$ __DIALOGUE_KEY + _nd.unique] == true) array_push(_h, [__DIALOGUE_H_TRACK, __DIALOGUE_VISITS + _nd.unique]);
		_cx.code = [];
		__dialogue_emit_body(_cx, _nd.body);
		__dialogue_emit(_cx, [__DIALOGUE_OP.RETURN]);
		__dialogue_add_node(_cx, _nd.unique, _h, _cx.code);
	}
	for (i = 0; i < array_length(_cx.decl_order); i++) {
		_d = _cx.decls[$ _cx.decl_order[i]];
		if (!_d.smart) continue;
		_cx.code = [];
		__dialogue_emit_expr(_cx, _d.e);
		__dialogue_add_node(_cx, _d.name, [["tags", "Yarn.SmartVariable"]], _cx.code);
	}
	for (i = 0; i < array_length(_order); i++) {
		_g = _groups[$ _order[i]];
		for (j = 0; j < array_length(_g); j++) {
			_nd = _g[j];
			_n = _cx.program.nodes[$ __DIALOGUE_KEY + _nd.unique];
			if (_n == undefined) continue;
			_names = "";
			_score = 0;
			for (_k = 0; _k < array_length(_nd.whens); _k++) {
				_w = _nd.whens[_k];
				_var = "$Yarn.Internal." + _nd.group + "." + _nd.unique + ".Condition." + string(_k);
				_names += (_k > 0 ? ";" : "") + _var;
				_score += (_w.once ? 1 : 0) + (_w.e != undefined ? __dialogue_weight(_w.e) + 1 : 0);
				_cx.code = [];
				if (_w.e != undefined) __dialogue_emit_expr(_cx, _w.e);
				if (_w.always) __dialogue_emit(_cx, [__DIALOGUE_OP.BOOL, bool(true)]);
				if (_w.once) __dialogue_emit_once(_cx, __DIALOGUE_ONCE + _nd.unique, undefined);
				if (_w.once && _w.e != undefined) __dialogue_emit_call(_cx, 2, "Bool.And");
				__dialogue_add_node(_cx, _var, [["tags", "Yarn.SmartVariable"]], _cx.code);
			}
			array_push(_n.heads, [__DIALOGUE_H_CONDITIONS, _names], [__DIALOGUE_H_SCORE, string(_score)]);
		}
		_nd = _g[0];
		_h = [[__DIALOGUE_H_HUB, "1"]];
		if (_cx.tracked[$ __DIALOGUE_KEY + _nd.group] == true) {
			_var = false;
			for (j = 0; j < array_length(_g); j++) if (_g[j].track != "never") _var = true;
			if (_var) array_push(_h, [__DIALOGUE_H_TRACK, __DIALOGUE_VISITS + _nd.group]);
		}
		_cx.code = [];
		_adds = [];
		for (j = 0; j < array_length(_g); j++) array_push(_adds, __dialogue_emit(_cx, [__DIALOGUE_OP.CANDIDATE_NODE, _g[j].unique, 0]));
		__dialogue_emit(_cx, [__DIALOGUE_OP.SELECT]);
		_t = __dialogue_emit(_cx, [__DIALOGUE_OP.JUMP_FALSE, 0]);
		__dialogue_emit(_cx, [__DIALOGUE_OP.POP]);
		__dialogue_emit(_cx, [__DIALOGUE_OP.PEEK_JUMP]);
		_t[@ 1] = array_length(_cx.code);
		__dialogue_emit(_cx, [__DIALOGUE_OP.RETURN]);
		for (j = 0; j < array_length(_g); j++) {
			_t = _adds[j];
			_t[@ 2] = array_length(_cx.code);
			_var = false;
			for (_k = 0; _k < array_length(_g[j].whens); _k++) if (_g[j].whens[_k].once) _var = true;
			if (_var) __dialogue_emit_seen(_cx, __DIALOGUE_ONCE + _g[j].unique);
			__dialogue_emit(_cx, [__DIALOGUE_OP.DETOUR, _g[j].unique]);
			__dialogue_emit(_cx, [__DIALOGUE_OP.RETURN]);
		}
		__dialogue_add_node(_cx, _nd.group, _h, _cx.code);
	}
}

// ------------------------------------------------------------------ the whole compiler

function __dialogue_new_program() { return { nodes: {}, names: [], initial: {}, initial_names: [], strings: {}, ids: [], types: {}, tags: [] }; }

/// Compiles files: [{ name, text }, ...]. Gives { program (undefined when there are errors), diags }
function __dialogue_compile(_sources) {
	var _cx = { files: [], nodes: [], diags: [], failed: false, strings: {}, ids: [], decls: {}, decl_order: [], enums: [], rules: [], roots: [], used: {}, titles: {}, tracked: {}, skip: {},
		file: undefined, node: undefined, code: [], program: undefined, heading: false };
	try {
		__dialogue_compile_steps(_cx, _sources);
	} catch (_e) {
		__dialogue_free_files(_cx);
		throw _e;
	}
	__dialogue_free_files(_cx);
	return { program: _cx.failed ? undefined : _cx.program, diags: _cx.diags };
}

function __dialogue_free_files(_cx) {
	var i;
	for (i = 0; i < array_length(_cx.files); i++) buffer_delete(_cx.files[i].b);
	_cx.files = [];
}

function __dialogue_compile_steps(_cx, _sources) {
	var i, j, _f, _nd, _d, _k, _v, _r, _left, _progress;
	for (i = 0; i < array_length(_sources); i++) {
		_f = __dialogue_parse(_sources[i].name, _sources[i].text);
		array_push(_cx.files, _f);
		for (j = 0; j < array_length(_f.errors); j++) __dialogue_diag(_cx, _f.errors[j].code, _f, _f.errors[j].line, _f.errors[j].at, _f.errors[j].message);
		for (j = 0; j < array_length(_f.notes); j++) __dialogue_diag(_cx, _f.notes[j].code, _f, _f.notes[j].line, _f.notes[j].at, _f.notes[j].message);
		for (j = 0; j < array_length(_f.nodes); j++) {
			_f.nodes[j].from = _f;
			array_push(_cx.nodes, _f.nodes[j]);
		}
	}
	var _syntax = _cx.failed;    // with broken syntax, later steps would report what isn't wrong
	for (i = 0; i < array_length(_cx.nodes); i++) {
		_nd = _cx.nodes[i];
		_cx.file = _nd.from;
		_cx.node = _nd;
		__dialogue_mark_last(_nd.body);
		__dialogue_name_lines(_cx, _nd.body);
	}
	__dialogue_check_shadows(_cx);
	__dialogue_check_nodes(_cx);
	if (_syntax) return;
	for (i = 0; i < array_length(_cx.ids); i++) {
		_v = _cx.strings[$ __DIALOGUE_KEY + _cx.ids[i]];
		if (_v.text == undefined || string_pos("[", _v.text) == 0) continue;
		_r = __dialogue_markup(_v.text, "en", true, undefined);
		if (_r.error != "") __dialogue_diag(_cx, "YS0063", _v.from, _v.line, _v.at, "Dialogue has malformed or invalid markup. " + _r.error);
	}
	for (i = 0; i < array_length(_cx.nodes); i++) {
		_cx.file = _cx.nodes[i].from;
		__dialogue_find_enums(_cx, _cx.nodes[i].body);
	}
	for (i = 0; i < array_length(_cx.nodes); i++) {
		_nd = _cx.nodes[i];
		_cx.file = _nd.from;
		_cx.node = _nd;
		for (j = 0; j < array_length(_nd.whens); j++) {
			if (_nd.whens[j].e != undefined) {
				__dialogue_type_root(_cx, _nd.whens[j].e);
				__dialogue_same_type(_cx, _nd.whens[j].e.t, global.__dialogue_type_bool, _nd.whens[j].e, "'when' header expressions must be a Bool or 'always', not a %a");
			}
			if (_nd.whens[j].once) __dialogue_hidden_variable(_cx, __DIALOGUE_ONCE + _nd.unique, global.__dialogue_type_bool, bool(false));
		}
		__dialogue_type_body(_cx, _nd.body);
	}
	// what couldn't be known at once may be known now
	_progress = true;
	while (_progress && array_length(_cx.rules) > 0) {
		_progress = false;
		_left = [];
		for (i = 0; i < array_length(_cx.rules); i++) {
			_v = __dialogue_try_rule(_cx, _cx.rules[i]);
			if (_v == 0) array_push(_left, _cx.rules[i]);
			else {
				_progress = true;
				if (_v < 0) __dialogue_rule_broken(_cx, _cx.rules[i]);
			}
		}
		_cx.rules = _left;
	}
	for (i = 0; i < array_length(_cx.rules); i++) {
		_r = _cx.rules[i];
		__dialogue_diag(_cx, "YS0028", _r.file, _r.line, _r.at, "Can't determine the type of this expression: it is ambiguous. Give its variables a type with a declare statement.");
	}
	for (i = 0; i < array_length(_cx.decl_order); i++) {
		_d = _cx.decls[$ _cx.decl_order[i]];
		if (_d.implicit && !_d.hidden) __dialogue_diag(_cx, "YS0003", _d.file, _d.line, _d.at, "Variable '" + _d.name + "' is used but not declared. Declare it with: <<declare " + _d.name + " = value>>");
	}
	for (i = 0; i < array_length(_cx.roots); i++) {
		_cx.file = _cx.roots[i].file;
		__dialogue_check_known(_cx, _cx.roots[i].e);
	}
	__dialogue_first_values(_cx);
	for (i = 0; i < array_length(_cx.nodes); i++) {
		_nd = _cx.nodes[i];
		_cx.file = _nd.from;
		_cx.node = _nd;
		if (_nd.track == "always") {
			_cx.tracked[$ __DIALOGUE_KEY + _nd.unique] = true;
			if (_nd.group != "") _cx.tracked[$ __DIALOGUE_KEY + _nd.group] = true;
		}
		_cx.heading = true;
		for (j = 0; j < array_length(_nd.whens); j++) if (_nd.whens[j].e != undefined) __dialogue_track(_cx, _nd.whens[j].e);
		_cx.heading = false;
		__dialogue_check_body(_cx, _nd.body);
		if (array_length(_nd.body) == 0) {
			__dialogue_diag(_cx, "YS0033", _cx.file, _nd.line, _nd.at, "Node \"" + _nd.unique + "\" is empty and will not be included in the compiled output.");
			_cx.skip[$ __DIALOGUE_KEY + _nd.unique] = true;
		}
	}
	for (i = 0; i < array_length(_cx.nodes); i++) if (_cx.nodes[i].track == "never") _cx.tracked[$ __DIALOGUE_KEY + _cx.nodes[i].unique] = false;
	for (i = 0; i < array_length(_cx.decl_order); i++) {
		_d = _cx.decls[$ _cx.decl_order[i]];
		if (!_d.implicit && _cx.used[$ _cx.decl_order[i]] == undefined) __dialogue_diag(_cx, "YS0010", _d.file, _d.line, _d.at, "Variable '" + _d.name + "' is declared but never used");
	}
	if (_cx.failed) return;
	var _p = __dialogue_new_program();
	_cx.program = _p;
	_p.strings = _cx.strings;
	_p.ids = _cx.ids;
	__dialogue_emit_nodes(_cx);
	for (i = 0; i < array_length(_cx.ids); i++) {
		_v = _cx.strings[$ __DIALOGUE_KEY + _cx.ids[i]];
		variable_struct_remove(_v, "from");
	}
	for (i = 0; i < array_length(_cx.decl_order); i++) {
		_d = _cx.decls[$ _cx.decl_order[i]];
		_k = __dialogue_type(_d.type);
		if (!_d.hidden) _p.types[$ _cx.decl_order[i]] = _k.name;
		if (_d.smart) continue;
		_p.initial[$ _cx.decl_order[i]] = _k.name == "Bool" ? bool(_d.def) : _d.def;
		array_push(_p.initial_names, _d.name);
	}
	_r = struct_get_names(_cx.tracked);
	array_sort(_r, true);
	for (i = 0; i < array_length(_r); i++) if (_cx.tracked[$ _r[i]] == true) {
		_k = __DIALOGUE_VISITS + string_delete(_r[i], 1, 1);
		_p.initial[$ __DIALOGUE_KEY + _k] = 0;
		array_push(_p.initial_names, _k);
	}
	for (i = 0; i < array_length(_cx.files); i++) for (j = 0; j < array_length(_cx.files[i].tags); j++) array_push(_p.tags, _cx.files[i].tags[j]);
}
