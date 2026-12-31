// GMDialogue: numbers, texts, conversions and small helpers.
// Internal: nothing in this file is meant to be called by a game.
// Numbers behave as Yarn Spinner's own runtime makes them (32-bit floats, C# number text): see LICENSE-THIRD-PARTY.txt.

#macro __DIALOGUE_KEY "$"    // in front of every name used as a struct key, so that a story may use any name ("x", "score", "id")

global.__dialogue_num = buffer_create(8, buffer_fixed, 1);
global.__dialogue_fmax = power(2, 128) - power(2, 103);    // from here on a number is infinite as a 32-bit float
global.__dialogue_error = "";

/// Stops the running operation: the public functions catch it
function __dialogue_throw(_message) { throw { __dialogue_message: _message }; }
function __dialogue_is_error(_e) { return is_struct(_e) && variable_struct_exists(_e, "__dialogue_message"); }
function __dialogue_error_text(_e) {
	if (__dialogue_is_error(_e)) return _e.__dialogue_message;
	return (is_struct(_e) && variable_struct_exists(_e, "message")) ? string(_e.message) : string(_e);
}

/// Calls a function of the game. script_execute_ext forgets the struct that a method belongs to
function __dialogue_run(_f, _args) { return is_method(_f) ? method_call(_f, _args) : script_execute_ext(_f, _args); }

function __dialogue_copy_array(_a) {
	var _n = array_length(_a), _r = array_create(_n);
	if (_n > 0) array_copy(_r, 0, _a, 0, _n);
	return _r;
}

/// A set of words as a struct: is a word in it?
function __dialogue_set_of(_words) {
	var _r = {}, i;
	for (i = 0; i < array_length(_words); i++) _r[$ __DIALOGUE_KEY + _words[i]] = i + 1;
	return _r;
}

// ------------------------------------------------------------------ text as bytes

/// The UTF-8 bytes of a text in a new buffer with a 0 at the end: { b, size }. Delete b afterwards.
/// A browser writes an emoji as two halves of 3 bytes each: they become the usual 4 bytes, so that every platform counts the same
function __dialogue_bytes(_text) {
	var _b = buffer_create(string_byte_length(_text) + 16, buffer_grow, 1);
	if (_text != "") buffer_write(_b, buffer_text, _text);
	var _size = buffer_tell(_b);
	buffer_write(_b, buffer_u8, 0);
	if (os_browser != browser_not_a_browser) _size = __dialogue_join_halves(_b, _size);
	return { b: _b, size: _size };
}

function __dialogue_join_halves(_b, _size) {
	var i = 0, _to = 0, _c, _hi, _lo, _code, _found = false;
	while (i < _size) {
		_c = buffer_peek(_b, i, buffer_u8);
		if (_c == 237 && i + 5 < _size && buffer_peek(_b, i + 1, buffer_u8) >= 160 && buffer_peek(_b, i + 3, buffer_u8) == 237) {
			_hi = (buffer_peek(_b, i + 1, buffer_u8) - 160) * 64 + buffer_peek(_b, i + 2, buffer_u8) - 128;
			_lo = (buffer_peek(_b, i + 4, buffer_u8) - 176) * 64 + buffer_peek(_b, i + 5, buffer_u8) - 128;
			_code = 65536 + _hi * 1024 + _lo;
			buffer_poke(_b, _to, buffer_u8, 240 + (_code div 262144));
			buffer_poke(_b, _to + 1, buffer_u8, 128 + ((_code div 4096) mod 64));
			buffer_poke(_b, _to + 2, buffer_u8, 128 + ((_code div 64) mod 64));
			buffer_poke(_b, _to + 3, buffer_u8, 128 + (_code mod 64));
			i += 6;
			_to += 4;
			_found = true;
			continue;
		}
		if (_found) buffer_poke(_b, _to, buffer_u8, _c);
		i++;
		_to++;
	}
	buffer_poke(_b, _to, buffer_u8, 0);
	return _to;
}

/// The bytes from _start up to _end as text: a 0 is put at the end for a moment
function __dialogue_piece(_b, _start, _end) {
	if (_end <= _start) return "";
	var _was = buffer_peek(_b, _end, buffer_u8);
	buffer_poke(_b, _end, buffer_u8, 0);
	buffer_seek(_b, buffer_seek_start, _start);
	var _s = buffer_read(_b, buffer_string);
	buffer_poke(_b, _end, buffer_u8, _was);
	return _s;
}

/// The characters of a text as numbers
function __dialogue_codes(_text) {
	var _r = [], _in = __dialogue_bytes(_text), _b = _in.b, _n = _in.size, i = 0, _c, k = 0;
	while (i < _n) {
		_c = buffer_peek(_b, i, buffer_u8);
		if (_c < 128) i++;
		else if (_c < 224) {
			_c = (_c - 192) * 64 + buffer_peek(_b, i + 1, buffer_u8) - 128;
			i += 2;
		} else if (_c < 240) {
			_c = (_c - 224) * 4096 + (buffer_peek(_b, i + 1, buffer_u8) - 128) * 64 + buffer_peek(_b, i + 2, buffer_u8) - 128;
			i += 3;
		} else {
			_c = (_c - 240) * 262144 + (buffer_peek(_b, i + 1, buffer_u8) - 128) * 4096 + (buffer_peek(_b, min(i + 2, _n), buffer_u8) - 128) * 64 + buffer_peek(_b, min(i + 3, _n), buffer_u8) - 128;
			i += 4;
		}
		_r[k] = _c;
		k++;
	}
	buffer_delete(_b);
	return _r;
}

/// Characters _from up to _to of an array of codes, as text
function __dialogue_text_of(_codes, _from, _to) {
	var _r = "", i;
	for (i = _from; i < _to; i++) _r += chr(_codes[i]);
	return _r;
}

/// The checksum that names lines without a #line tag: CRC32 of the UTF-8 text, lowest byte first, in hex
function __dialogue_crc(_text) {
	var _in = __dialogue_bytes(_text), _v = real(buffer_crc32(_in.b, 0, _in.size)), _r = "", i, _byte;
	buffer_delete(_in.b);
	if (_v < 0) _v += 4294967296;
	_v = 4294967295 - _v;    // buffer_crc32 leaves out the last step
	repeat (4) {
		_byte = _v mod 256;
		_v = floor(_v / 256);
		_r += string_char_at("0123456789abcdef", (_byte div 16) + 1) + string_char_at("0123456789abcdef", (_byte mod 16) + 1);
	}
	return _r;
}

function __dialogue_is_space(_c) { return (_c >= 9 && _c <= 13) || _c == 32 || _c == 160 || _c == 133 || (_c >= 8192 && _c <= 8202) || _c == 8232 || _c == 8233 || _c == 12288; }

/// Without spaces, tabs and newlines at both ends
function __dialogue_trim(_s) { return string_trim(_s); }

/// How many letters, counted as string_copy counts them: in browsers string_length says 2 for an emoji
function __dialogue_letters(_s) {
	var _n = string_length(_s), _b, _size, i, _c;
	if (string_byte_length(_s) == _n) return _n;
	// the first byte of each letter; an emoji that a browser wrote as two halves counts once
	_b = buffer_create(string_byte_length(_s) + 8, buffer_grow, 1);
	buffer_write(_b, buffer_text, _s);
	_size = buffer_tell(_b);
	_n = 0;
	for (i = 0; i < _size; i++) {
		_c = buffer_peek(_b, i, buffer_u8);
		if ((_c & 0xC0) == 0x80) continue;
		if (_c == 0xED && i + 1 < _size && buffer_peek(_b, i + 1, buffer_u8) >= 0xB0) continue;
		_n++;
	}
	buffer_delete(_b);
	return _n;
}

function __dialogue_starts(_s, _with) { return string_copy(_s, 1, string_length(_with)) == _with; }

/// Tabs, newlines and backslashes written so that a text fits on one line
function __dialogue_escape(_s) {
	if (string_pos("\\", _s) > 0) _s = string_replace_all(_s, "\\", "\\\\");
	if (string_pos("\n", _s) > 0) _s = string_replace_all(_s, "\n", "\\n");
	if (string_pos("\r", _s) > 0) _s = string_replace_all(_s, "\r", "\\r");
	if (string_pos("\t", _s) > 0) _s = string_replace_all(_s, "\t", "\\t");
	return _s;
}

function __dialogue_unescape(_s) {
	if (string_pos("\\", _s) == 0) return _s;
	var _parts = string_split(_s, "\\\\"), i, _r = "";
	for (i = 0; i < array_length(_parts); i++) {
		var _p = string_replace_all(string_replace_all(string_replace_all(_parts[i], "\\n", "\n"), "\\r", "\r"), "\\t", "\t");
		_r += (i > 0 ? "\\" : "") + _p;
	}
	return _r;
}

// ------------------------------------------------------------------ numbers

/// Infinity or minus infinity? GameMaker's is_infinity() misses the second one on Linux
function __dialogue_endless(_v) { return abs(_v) > global.__dialogue_fmax; }

/// The nearest 32-bit float
function __dialogue_f32(_v) {
	if (is_nan(_v)) return _v;
	if (abs(_v) >= global.__dialogue_fmax) return _v > 0 ? infinity : -infinity;
	buffer_poke(global.__dialogue_num, 0, buffer_f32, _v);
	return buffer_peek(global.__dialogue_num, 0, buffer_f32);
}

function __dialogue_fdiv(_a, _b) {
	if (is_nan(_a) || is_nan(_b)) return NaN;
	if (sign(_b) == 0) {
		if (sign(_a) == 0) return NaN;
		return (sign(_a) > 0) == (!__dialogue_negative_zero(_b)) ? infinity : -infinity;
	}
	if (__dialogue_endless(_b)) return __dialogue_endless(_a) ? NaN : 0;
	return __dialogue_f32(_a / _b);
}

function __dialogue_fmod(_a, _b) {
	if (is_nan(_a) || is_nan(_b) || __dialogue_endless(_a) || sign(_b) == 0) return NaN;
	if (__dialogue_endless(_b)) return _a;
	return __dialogue_f32(_a mod _b);
}

function __dialogue_negative_zero(_v) {
	buffer_poke(global.__dialogue_num, 0, buffer_f32, _v);
	return buffer_peek(global.__dialogue_num, 0, buffer_u32) == 2147483648;
}

/// Exactly the same number? GameMaker's == takes numbers less than 0.00001 apart as equal
function __dialogue_same(_a, _b) {
	if (is_nan(_a) || is_nan(_b)) return false;
	if (__dialogue_endless(_a) || __dialogue_endless(_b)) return __dialogue_endless(_a) && __dialogue_endless(_b) && (_a > 0) == (_b > 0);
	return sign(_a - _b) == 0;
}

function __dialogue_less(_a, _b) {
	if (is_nan(_a) || is_nan(_b)) return false;
	if (__dialogue_endless(_a)) return _a < 0 && !(__dialogue_endless(_b) && _b < 0);
	if (__dialogue_endless(_b)) return _b > 0;
	return sign(_a - _b) < 0;
}

/// To the nearest whole number, halves to the even one, as C# rounds
function __dialogue_round(_v) {
	if (is_nan(_v)) return _v;
	var _f = floor(_v), _d = _v - _f;
	if (sign(_d - 0.5) > 0) return _f + 1;
	if (sign(_d - 0.5) < 0) return _f;
	return (_f mod 2 == 0) ? _f : _f + 1;
}

/// 10 to a whole power, by multiplying: exact up to 22 on every platform
function __dialogue_ten(_n) {
	var _r = 1;
	repeat (_n) _r *= 10;
	return _r;
}

/// A 32-bit float as C# writes it: the shortest text that reads back as the same number
function __dialogue_number_text(_v) {
	if (is_nan(_v)) return "NaN";
	if (__dialogue_endless(_v)) return _v > 0 ? "Infinity" : "-Infinity";
	if (sign(_v) == 0) return __dialogue_negative_zero(_v) ? "-0" : "0";
	var _minus = sign(_v) < 0 ? "-" : "", _a = abs(_v), _n = 0, _p, _k, _back;
	if (_a < 1000000 && sign(frac(_a)) == 0) return _minus + string_format(_a, 0, 0);
	// the power of ten of the first digit
	var _e = floor(log10(_a));
	repeat (3) {
		_k = 8 - _e;
		_n = round(_k >= 0 ? _a * __dialogue_ten(_k) : _a / __dialogue_ten(-_k));
		if (_n >= 1000000000) _e++;
		else if (_n < 100000000) _e--;
		else break;
	}
	for (_p = 1; _p <= 9; _p++) {
		_k = _p - 1 - _e;
		_n = round(_k >= 0 ? _a * __dialogue_ten(_k) : _a / __dialogue_ten(-_k));
		_back = __dialogue_f32(_k >= 0 ? _n / __dialogue_ten(_k) : _n * __dialogue_ten(-_k));
		if (sign(_back - _a) == 0) break;
	}
	var _digits = string_format(_n, 0, 0), _point = _e + 1;
	if (string_length(_digits) > min(_p, 9)) _point++;
	while (string_length(_digits) > 1 && string_char_at(_digits, string_length(_digits)) == "0") _digits = string_delete(_digits, string_length(_digits), 1);
	var _count = string_length(_digits);
	if (_point > 9 || _point < -4 + 1) {
		var _up = _point - 1;
		return _minus + string_char_at(_digits, 1) + (_count > 1 ? "." + string_delete(_digits, 1, 1) : "")
			+ (_up < 0 ? "E-" : "E+") + (abs(_up) < 10 ? "0" : "") + string_format(abs(_up), 0, 0);
	}
	if (_point <= 0) return _minus + "0." + string_repeat("0", -_point) + _digits;
	if (_count <= _point) return _minus + _digits + string_repeat("0", _point - _count);
	return _minus + string_copy(_digits, 1, _point) + "." + string_delete(_digits, 1, _point);
}

/// Reads a number as C# does ("12.5", " -3 ", "1e3", "1,000", "Infinity"). undefined when it isn't one
function __dialogue_parse_number(_s) {
	_s = string_trim(_s);
	if (_s == "NaN") return NaN;
	if (_s == "Infinity") return infinity;
	if (_s == "-Infinity") return -infinity;
	var _n = string_length(_s), i = 1, _c, _neg = false, _v = 0, _digits = 0, _point = false, _down = 0, _e = 0, _eneg = false, _ed = 0;
	if (_n == 0) return undefined;
	_c = string_ord_at(_s, 1);
	if (_c == 45 || _c == 43) {
		_neg = _c == 45;
		i++;
	}
	for (; i <= _n; i++) {
		_c = string_ord_at(_s, i);
		if (_c >= 48 && _c <= 57) {
			_digits++;
			if (_digits - _down > 40) continue;
			_v = _v * 10 + _c - 48;
			if (_point) _down++;
		} else if (_c == 46 && !_point) _point = true;
		else if (_c == 44 && !_point && _digits > 0) continue;
		else break;
	}
	if (_digits == 0) return undefined;
	if (i <= _n) {
		if (_c != 101 && _c != 69) return undefined;
		i++;
		if (i <= _n) {
			_c = string_ord_at(_s, i);
			if (_c == 45 || _c == 43) {
				_eneg = _c == 45;
				i++;
			}
		}
		for (; i <= _n; i++) {
			_c = string_ord_at(_s, i);
			if (_c < 48 || _c > 57) return undefined;
			_e = min(_e * 10 + _c - 48, 400);
			_ed++;
		}
		if (_ed == 0) return undefined;
	}
	_e = (_eneg ? -_e : _e) - _down;
	if (_e < 0) _v /= __dialogue_ten(min(-_e, 300));
	else if (_e > 0) _v *= __dialogue_ten(min(_e, 300));
	return __dialogue_f32(_neg ? -_v : _v);
}

// ------------------------------------------------------------------ values: a text, a number or a bool, as GameMaker has them

function __dialogue_to_text(_v) {
	if (is_string(_v)) return _v;
	if (is_bool(_v)) return _v ? "True" : "False";
	return __dialogue_number_text(_v);
}

function __dialogue_to_number(_v) {
	if (is_bool(_v)) return _v ? 1 : 0;
	if (is_string(_v)) {
		var _n = __dialogue_parse_number(_v);
		if (_n == undefined) __dialogue_throw("\"" + _v + "\" can't be read as a number");
		return _n;
	}
	return _v;
}

function __dialogue_to_bool(_v) {
	if (is_bool(_v)) return _v;
	if (is_string(_v)) {
		var _s = string_lower(string_trim(_v));
		if (_s == "true") return bool(true);
		if (_s == "false") return bool(false);
		__dialogue_throw("\"" + _v + "\" can't be read as true or false");
	}
	return bool(is_nan(_v) || sign(_v) != 0);
}

function __dialogue_to_int(_v) {
	if (is_string(_v)) {
		var _n = __dialogue_parse_number(_v);
		if (_n == undefined || sign(frac(_n)) != 0) __dialogue_throw("\"" + _v + "\" can't be read as a whole number");
		return _n;
	}
	_v = __dialogue_round(__dialogue_to_number(_v));
	if (is_nan(_v) || _v > 2147483647 || _v < -2147483648) __dialogue_throw("a number is too large for a whole number");
	return _v;
}

/// What a game gives, as a value of the story: 32-bit numbers, and nothing else than text, number and bool
function __dialogue_from_gml(_v) {
	if (is_string(_v) || is_bool(_v)) return _v;
	if (is_numeric(_v)) return __dialogue_f32(real(_v));
	return undefined;
}
