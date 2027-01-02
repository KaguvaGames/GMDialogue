// The demo's own helpers: buttons, text, the switches of the self-test. Not part of GMDialogue.

/// A switch from an environment variable, the command line (-autotest), the page's address (?autotest=1) or the file demo_switches.txt
function demo_switch(_name) {
	static _file = undefined;
	var i, _p, _v;
	if (_file == undefined) {
		_file = {};
		if (file_exists("demo_switches.txt")) {
			var _f = file_text_open_read("demo_switches.txt"), _w = string_split(file_text_read_string(_f), ";", true);
			file_text_close(_f);
			for (i = 0; i < array_length(_w); i++) {
				_p = string_split(_w[i], "=");
				if (array_length(_p) == 2) variable_struct_set(_file, _p[0], _p[1]);
			}
		}
	}
	if (variable_struct_exists(_file, _name)) return variable_struct_get(_file, _name);
	_v = environment_get_variable("GMDIALOGUE_" + string_upper(_name));
	if (is_string(_v) && _v != "") return _v;
	for (i = 0; i <= parameter_count(); i++) {
		_p = parameter_string(i);
		if (_p == "-" + _name) return "1";
		if (string_pos(_name + "=", _p) == 1) return string_delete(_p, 1, string_length(_name) + 1);
	}
	return "";
}


/// One unit of the screen: a pixel on a small phone, more on bigger screens
function demo_unit() {
	var _w = display_get_gui_width(), _h = display_get_gui_height(), _tall = _h > _w;
	return clamp(min(_w / (_tall ? 430 : 1120), _h / (_tall ? 780 : 640)), 0.5, 5);
}

/// Text in a column. Returns its height; draws only when _alpha is above 0
function demo_text(_left, _top, _text, _width, _size, _colour = c_white, _alpha = 1) {
	var _s = _size / 44;    // the font is 44 pixels high
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	if (_alpha > 0) draw_text_ext_transformed_colour(_left, _top, _text, 56, _width / _s, _s, _s, 0, _colour, _colour, _colour, _colour, _alpha);
	return string_height_ext(_text, 56, _width / _s) * _s;
}

/// A dark, round plate
function demo_plate(_left, _top, _width, _height, _colour = #0b141d, _alpha = 0.8, _round = 16) {
	draw_set_alpha(_alpha);
	draw_set_colour(_colour);
	draw_roundrect_ext(_left, _top, _left + _width, _top + _height, _round, _round, false);
	draw_set_alpha(1);
	draw_set_colour(c_white);
}

/// A button. True when it was clicked. _chosen: is it the marked one? Leave it out, and it lights up under the mouse
function demo_button(_left, _top, _width, _height, _text, _size, _chosen = undefined, _enabled = true) {
	var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0), _over = _mx >= _left && _my >= _top && _mx < _left + _width && _my < _top + _height;
	var _lit = _enabled && (_chosen == undefined ? _over : _chosen);
	demo_plate(_left, _top, _width, _height, _lit ? #b8651b : #1a2a3b, _lit ? 0.95 : 0.85);
	// one line: long words get smaller letters
	_size = min(_size, (_width - _size * 0.9) * 44 / max(1, string_width(_text)));
	demo_text(_left + min(_size * 0.7, (_width - string_width(_text) * _size / 44) / 2), _top + (_height - _size * 56 / 44) / 2, _text, _width * 2, _size, _enabled ? c_white : #71808e);
	if (!_over || !obj_demo.clicked) return false;
	obj_demo.clicked = false;    // nobody else gets this click
	return _enabled;
}

/// _paper: is it dark on light? Then the colours are darker too
/// Draws the words of a line, the first _shown letters of them, with the effects of its markup. Returns the height
function demo_rich(_line, _left, _top, _width, _size, _shown, _colour = c_white, _paper = false) {
	var _skip = max(0, string_pos(_line.words, _line.text) - 1), _all = string_length(_line.words), _x = 0, _y = 0, _row = _size * 1.32, i, j, k, _c, _w, _s, _at, _col, _dx, _dy, _word, _big;
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	i = 1;
	while (i <= _all) {
		// a word, to see if it still fits in the row
		j = i;
		while (j < _all && string_char_at(_line.words, j) != " ") j++;
		_word = string_width(string_copy(_line.words, i, j - i + 1)) * _size / 44;
		if (_x > 0 && _x + _word > _width) {
			_x = 0;
			_y += _row;
		}
		for (k = i; k <= j; k++) {
			_c = string_char_at(_line.words, k);
			_at = dialogue_attributes_at(_line, k + _skip);
			_s = _size / 44;
			_col = _colour;
			_dx = 0;
			_dy = 0;
			_big = 0;
			for (var a = 0; a < array_length(_at); a++) switch (_at[a].name) {
				case "wave": _dy += dsin(obj_demo.clock * 330 - k * 28) * _size * 0.11; break;
				case "shake":
					_dx += random_range(-1, 1) * _size * 0.045;
					_dy += random_range(-1, 1) * _size * 0.045;
				break;
				case "b": _col = _paper ? #c4531a : #ffd479; break;
				case "i": _col = _paper ? #2f6fa8 : #a9d8ff; break;
				case "big": _big = 0.35; break;
				case "colour": _col = demo_colour(dialogue_property(_at[a], "value", "#ffffff")); break;
			}
			_s *= 1 + _big;
			_w = string_width(_c) * _s;
			if (k <= _shown) draw_text_transformed_colour(_left + _x + _dx, _top + _y + _dy - _big * _size * 0.6, _c, _s, _s, 0, _col, _col, _col, _col, clamp((_shown - k) / 2 + 0.4, 0, 1));
			_x += _w;
		}
		i = j + 1;
	}
	return _y + _row;
}

/// A colour from "#rrggbb"
function demo_colour(_text) {
	var _d = "0123456789abcdef", _v = [], i;
	_text = "#" + string_replace(string_lower(string(_text)), "#", "");
	for (i = 0; i < 3; i++) _v[i] = (max(1, string_pos(string_char_at(_text, 2 + i * 2), _d)) - 1) * 16 + max(1, string_pos(string_char_at(_text, 3 + i * 2), _d)) - 1;
	return make_colour_rgb(_v[0], _v[1], _v[2]);
}

/// Everything between a story and the screen: this is what a game writes. It shows one line at a time, letter by letter, and the options as buttons
function DemoTalk(_story) constructor {
	story = _story;
	now = undefined;        // the event on the screen
	shown = 0;              // letters of it so far
	hold = 0;               // seconds that the letters stand still
	marked = 0;             // the option that the arrow keys or the mouse are on
	wait = 0;               // seconds until the story may go on after a command
	over = false;
	auto = -1;              // for the film: goes on by itself after this many seconds
	idle = 0;
	log = [];               // the last events, for the examples

	static start = function(_node = "Start") {
		over = false;
		dialogue_start(story, _node);
		next();
	};

	/// To the next line, options or command. Commands that a function took care of never arrive here
	static next = function() {
		now = dialogue_next(story);
		shown = 0;
		hold = 0;
		idle = 0;
		marked = 0;
		if (now.type == DIALOGUE_OPTIONS) while (marked < array_length(now.options) - 1 && !now.options[marked].available) marked++;
		over = now.type == DIALOGUE_END || now.type == DIALOGUE_ERROR;
	};

	static pick = function(_index) {
		if (dialogue_choose(story, _index)) next();
	};

	static letters = function() { return now.type == DIALOGUE_LINE ? string_length(now.words) : 0; };

	static talking = function() { return now.type == DIALOGUE_LINE && shown < letters() && hold <= 0; };

	/// A click or a key: first all letters, then the next line
	static push = function() {
		if (now.type == DIALOGUE_LINE) {
			if (shown < letters()) shown = letters();
			else next();
		} else if (now.type == DIALOGUE_OPTIONS) pick(marked);
	};

	static step = function(_dt) {
		var i, _a, _was, _skip, _n;
		if (now.type == DIALOGUE_COMMAND) {
			wait -= _dt;
			if (wait <= 0) next();
			return;
		}
		if (now.type == DIALOGUE_LINE) {
			if (hold > 0) hold -= _dt;
			else if (shown < letters()) {
				_was = shown;
				shown = min(letters(), shown + _dt * 42);
				_skip = max(0, string_pos(now.words, now.text) - 1);
				for (i = 0; i < array_length(now.attributes); i++) {
					_a = now.attributes[i];
					if (_a.name == "pause" && _a.position - _skip >= _was && _a.position - _skip < shown) {
						shown = _a.position - _skip + 0.01;
						hold = 0.6;
					}
				}
			} else idle += _dt;
			if (auto >= 0 && idle > auto) next();
		}
		if (now.type == DIALOGUE_OPTIONS) {
			_n = array_length(now.options);
			if (keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))) marked = (marked + 1) mod _n;
			if (keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))) marked = (marked + _n - 1) mod _n;
		}
		if (keyboard_check_pressed(vk_space) || keyboard_check_pressed(vk_enter)) push();
	};

	/// The box with the line or the options, at the bottom of an area. Returns its top
	static draw = function(_left, _bottom, _width, _size) {
		var _pad = _size * 0.9, _h, _y, i, _n, _e, _hs = [], _picked = -1, _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
		if (now.type == DIALOGUE_LINE) {
			_h = max(_size * 2.7, demo_rich(now, 0, 0, _width - _pad * 2, _size, -9)) + _pad * 1.5;
			_y = _bottom - _h;
			demo_plate(_left, _y, _width, _h);
			if (now.character != "") {
				_n = string_width(now.character) * _size / 44 + _pad * 1.4;
				demo_plate(_left + _pad * 0.7, _y - _size * 0.95, _n, _size * 1.55, #b8651b, 1, 12);
				demo_text(_left + _pad * 1.4, _y - _size * 0.82, now.character, _width, _size);
			}
			demo_rich(now, _left + _pad, _y + _pad, _width - _pad * 2, _size, shown);
			if (shown >= letters() && auto < 0) draw_triangle_colour(_left + _width - _pad * 1.5, _bottom - _pad * 1.2, _left + _width - _pad * 0.7, _bottom - _pad * 1.2, _left + _width - _pad * 1.1, _bottom - _pad * (0.7 - 0.15 * dsin(obj_demo.clock * 300)), #ffd479, #ffd479, #ffd479, false);
			return _y - _size;
		}
		if (now.type == DIALOGUE_OPTIONS) {
			_n = array_length(now.options);
			_h = 0;
			for (i = 0; i < _n; i++) {
				_hs[i] = max(_size * 2.1, demo_text(0, 0, now.options[i].words, _width - _size * 1.4, _size, 0, 0) + _size * 0.8);
				_h += _hs[i] + _size * 0.4;
			}
			_y = _bottom - _h + _size * 0.4;
			for (i = 0; i < _n; i++) {
				_e = now.options[i];
				if (obj_demo.mouse_moved && _mx >= _left && _mx < _left + _width && _my >= _y && _my < _y + _hs[i]) marked = i;    // a resting mouse leaves the arrow keys alone
				if (demo_button(_left, _y, _width, _hs[i], _e.words, _size, i == marked, _e.available)) _picked = i;
				_y += _hs[i] + _size * 0.4;
			}
			if (_picked >= 0) pick(_picked);
			return _bottom - _h;
		}
		if (over) {
			_h = _size * 2.3;
			if (demo_button(_left, _bottom - _h, _width, _h, now.type == DIALOGUE_ERROR ? now.text : "The end. Tell it again", _size, true)) {
				dialogue_reset(story);
				obj_demo.page.again();
			}
			return _bottom - _h;
		}
		return _bottom;
	};
}
