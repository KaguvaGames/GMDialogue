// The small examples of the demo: one page for each part of GMDialogue. A page has start(), step(_dt), draw(_x, _y, _w, _h, _size) and again()

function demo_pages() {
	return [
		{ name: "The tea stall", about: "The showcase: a story that directs a 3D scene", make: function() { return new DemoTea(); } },
		{ name: "The troll bridge", about: "A small game scene: one choice, three endings, and the next morning", make: function() { return new DemoBridge(); } },
		{ name: "Lines and options", about: "The first steps: nodes, speakers, choices", make: function() { return new DemoFirst(); } },
		{ name: "Variables", about: "Conditions, sums, and values that the game reads and changes", make: function() { return new DemoShop(); } },
		{ name: "Commands", about: "The story moves a robot, and calls functions of the game", make: function() {
			dialogue_function("random_colour", function() { return choose("red", "blue", "gold", "pink"); }, "string");    // before the story that uses it is loaded
			return new DemoCommands();
		} },
		{ name: "Text effects", about: "Markup that the game draws: waves, colours, pauses", make: function() { return new DemoEffects(); } },
		{ name: "Languages", about: "Translations from a table, with the right plural", make: function() { return new DemoLanguages(); } },
		{ name: "The best line", about: "Node groups: the story picks what fits the moment", make: function() { return new DemoCrowd(); } },
		{ name: "Save and load", about: "Stop in the middle of a talk, go on later", make: function() { return new DemoSave(); } },
		{ name: "Mistakes", about: "What GMDialogue says about a story with errors", make: function() { return new DemoMistakes(); } },
	];
}

/// The part that all pages share
function DemoPage(_file) constructor {
	talk = undefined;
	if (_file != "") {
		var _story = dialogue_load(_file);
		if (_story == undefined) show_error(dialogue_error(), true);
		talk = new DemoTalk(_story);
	}
	static again = function() { talk.start(); };
	static step = function(_dt) { talk.step(_dt); };
	static draw = function(_x, _y, _w, _h, _size) { talk.draw(_x, _y + _h, _w, _size); };
	static finish = function() { };
}

/// A picture of the source file, with the line that is being told
function demo_source(_text, _line, _x, _y, _w, _h, _size) {
	var _rows = string_split(string_replace_all(string_replace_all(_text, "\r", ""), "\t", "    "), "\n"), _s = _size * 0.74, _row = _s * 1.42, _n = floor((_h - _size) / _row), _from = clamp(_line - _n div 2, 1, max(1, array_length(_rows) - _n + 1)), i, _t, _c, _max;
	demo_plate(_x, _y, _w, _h, #0b141d, 0.82);
	_max = (_w - _size * 1.2) / (_s / 44);
	for (i = 0; i < _n && _from + i <= array_length(_rows); i++) {
		_t = _rows[_from + i - 1];
		if (_from + i == _line) {
			draw_set_alpha(0.9);
			draw_rectangle_colour(_x + 2, _y + _size * 0.5 + i * _row, _x + _w - 3, _y + _size * 0.5 + (i + 1) * _row, #7c4413, #7c4413, #7c4413, #7c4413, false);
			draw_set_alpha(1);
		}
		_c = string_trim(_t);
		_c = string_pos("<<", _c) == 1 ? #8ecbff : (string_pos("->", _c) == 1 || string_pos("=>", _c) == 1 ? #ffd479 : (string_pos("//", _c) == 1 ? #6f8291 : (string_pos("title:", _c) == 1 || string_pos("when:", _c) == 1 || _c == "---" || _c == "===" ? #9be28a : #e6edf3)));
		while (string_length(_t) > 4 && string_width(_t) > _max) _t = string_copy(_t, 1, string_length(_t) - 4) + "...";
		demo_text(_x + _size * 0.6, _y + _size * 0.5 + i * _row, _t, _w * 9, _s, _c);
	}
}

/// The whole text of an included file
function demo_file(_name) {
	var _b = buffer_load(_name), _t;
	if (_b < 0) return "";
	_t = buffer_read(_b, buffer_text);
	buffer_delete(_b);
	return _t;
}

/// Lines and options, beside their source
function DemoFirst() : DemoPage("story/first.yarn") constructor {
	source = demo_file("story/first.yarn");
	line = 1;
	static draw = function(_x, _y, _w, _h, _size) {
		var _e = talk.now, _id = _e.type == DIALOGUE_LINE ? _e.id : (_e.type == DIALOGUE_OPTIONS ? _e.options[talk.marked].id : ""), _wide = _w > _h, _p = dialogue_where(talk.story, _id);
		if (_p != undefined) line = _p.line;
		if (_wide) {
			demo_source(source, line, _x, _y, _w * 0.48, _h, _size);
			talk.draw(_x + _w * 0.5, _y + _h, _w * 0.5, _size);
		} else {
			demo_source(source, line, _x, _y, _w, _h * 0.48, _size);
			talk.draw(_x, _y + _h, _w, _size);
		}
	};
	again();
}

/// Variables of the story, read and changed by the game
function DemoShop() : DemoPage("story/shop.yarn") constructor {
	flash = 0;
	dialogue_on_variable(talk.story, "$gold", method(self, function(_name, _value) { flash = 1; }));
	static draw = function(_x, _y, _w, _h, _size) {
		var _names = dialogue_variables(talk.story), i, _r = _size * 1.7, _pw = min(_w, _size * 19);
		flash = max(0, flash - obj_demo.dt);
		demo_plate(_x, _y, _pw, _r * (array_length(_names) + 1.2));
		demo_text(_x + _size, _y + _r * 0.35, "What the game sees with dialogue_get:", _pw, _size * 0.8, #8fa3b3);
		for (i = 0; i < array_length(_names); i++) {
			demo_text(_x + _size, _y + _r * (i + 1.2), _names[i], _pw, _size, #8ecbff);
			demo_text(_x + _pw * 0.55, _y + _r * (i + 1.2), demo_value(dialogue_get(talk.story, _names[i])), _pw, _size, _names[i] == "$gold" ? merge_colour(c_white, #ffb020, flash) : c_white);
		}
		if (demo_button(_x, _y + _r * (array_length(_names) + 1.5), _pw, _size * 2.1, "The game gives 10 gold", _size)) dialogue_set(talk.story, "$gold", dialogue_get(talk.story, "$gold") + 10);
		talk.draw(_x, _y + _h, _w, _size);
	};
	again();
}

/// Commands and functions
function DemoCommands() : DemoPage("story/commands.yarn") constructor {
	place = 0.5;
	goal = 0.5;
	hops = 0;
	tint = #d8e3ec;
	dialogue_on_command(talk.story, "walk", method(self, function(_where) {
		goal = _where == "left" ? 0.2 : (_where == "right" ? 0.8 : 0.5);
		talk.wait = abs(goal - place) / 0.45;
		return DIALOGUE_WAIT;          // the story stands still until talk.wait is over
	}));
	dialogue_on_command(talk.story, "jump_up", method(self, function(_times) {
		hops = real(_times);
		talk.wait = hops * 0.5;
		return DIALOGUE_WAIT;
	}));
	dialogue_on_command(talk.story, "colour", method(self, function(_name) {
		var _c = { green: #7bd88f, red: #ff7b6b, blue: #6bb2ff, gold: #ffd05c, pink: #ff9ddb };
		tint = _c[$ _name] ?? c_white;
	}));
	static step = function(_dt) {
		place += clamp(goal - place, -_dt * 0.45, _dt * 0.45);
		hops = max(0, hops - _dt * 2);
		talk.step(_dt);
	};
	static draw = function(_x, _y, _w, _h, _size) {
		var _u = _size * 1.6, _floor = _y + _h * 0.52, _px = _x + _w * place, _walk = abs(goal - place) > 0.001, _t = obj_demo.clock, _up = abs(dsin(hops * 180)) * _u * 1.6, _k;
		draw_set_colour(#22384c);
		draw_roundrect_ext(_x, _floor, _x + _w, _floor + _u * 0.35, 10, 10, false);
		draw_set_alpha(0.35);
		draw_ellipse_colour(_px - _u, _floor - _u * 0.12, _px + _u, _floor + _u * 0.14, c_black, c_black, false);
		draw_set_alpha(1);
		for (_k = -1; _k <= 1; _k += 2) {
			var _lift = _walk ? max(0, dsin(_t * 720 + _k * 90)) * _u * 0.3 : 0;
			draw_set_colour(#40586c);
			draw_roundrect_ext(_px + _k * _u * 0.38 - _u * 0.22, _floor - _u * 0.6 - _lift - _up, _px + _k * _u * 0.38 + _u * 0.22, _floor - _lift - _up, 8, 8, false);
		}
		var _by = _floor - _u * 0.5 - _up - (_walk ? abs(dsin(_t * 720)) * _u * 0.08 : 0);
		draw_set_colour(merge_colour(tint, c_black, 0.18));
		draw_roundrect_ext(_px - _u * 0.8, _by - _u * 1.3, _px + _u * 0.8, _by, 16, 16, false);
		draw_set_colour(tint);
		draw_roundrect_ext(_px - _u * 0.95, _by - _u * 2.7, _px + _u * 0.95, _by - _u * 1.4, 20, 20, false);
		draw_set_colour(#12202c);
		draw_roundrect_ext(_px - _u * 0.75, _by - _u * 2.5, _px + _u * 0.75, _by - _u * 1.6, 14, 14, false);
		draw_set_colour(#8ff0ff);
		var _look = clamp((goal - place) * 9, -1, 1) * _u * 0.12, _mouth = talk.talking() ? abs(dsin(_t * 900)) * _u * 0.14 : _u * 0.02, _blink = frac(_t * 0.31) < 0.04 ? 0.1 : 1;
		for (_k = -1; _k <= 1; _k += 2) draw_ellipse(_px + _k * _u * 0.33 + _look - _u * 0.12, _by - _u * 2.18 - _u * 0.14 * _blink, _px + _k * _u * 0.33 + _look + _u * 0.12, _by - _u * 2.18 + _u * 0.14 * _blink, false);
		draw_rectangle(_px - _u * 0.22 + _look, _by - _u * 1.80 - _mouth, _px + _u * 0.22 + _look, _by - _u * 1.76, false);
		draw_rectangle(_px - _u * 0.03, _by - _u * 3.0, _px + _u * 0.03, _by - _u * 2.7, false);
		draw_circle(_px, _by - _u * 3.05, _u * 0.11, false);
		draw_set_colour(c_white);
		talk.draw(_x, _y + _h, _w, _size);
	};
	again();
}

function DemoEffects() : DemoPage("story/effects.yarn") constructor {
	static draw = function(_x, _y, _w, _h, _size) {
		var _e = talk.now, _r = "What the game gets for this line:\n\n", i;
		if (_e.type == DIALOGUE_LINE) for (i = 0; i < array_length(_e.attributes); i++) _r += $"{_e.attributes[i].name}: from letter {_e.attributes[i].position}, {_e.attributes[i].length} long\n";
		demo_text(_x + _size, _y + _size, _r, _w - _size * 2, _size, #a9bccb);
		talk.draw(_x, _y + _h, _w, _size * 1.25);
	};
	again();
}

function DemoLanguages() : DemoPage("story/fish.yarn") constructor {
	names = ["English", "Español", "Deutsch", "Polski"];
	codes = ["en", "es", "de", "pl"];
	chosen = 0;
	static draw = function(_x, _y, _w, _h, _size) {
		var i, _bw = (_w - _size * 1.5) / 4;
		for (i = 0; i < 4; i++) if (demo_button(_x + i * (_bw + _size * 0.5), _y, _bw, _size * 2.1, names[i], _size, i == chosen)) {
			chosen = i;
			dialogue_set_texts(talk.story, codes[i], i == 0 ? undefined : demo_file($"story/fish_{codes[i]}.csv"));
			talk.now = dialogue_current(talk.story);      // the same line again, in the new language
			talk.shown = talk.letters();
		}
		var _t = "Each language has its own forms: Polish says ryb" + chr(0x119) + ", ryby or ryb, as the number asks. The tables are plain CSV files, and dialogue_texts_csv writes the first one for your translators.";
		demo_text(_x + _size * 0.5, _y + _size * 3.2, _t, _w - _size, _size, #a9bccb);
		var _n = min(24, dialogue_get(talk.story, "$fish", 0)), _fx, _fy, _s = _size * 1.1;
		for (i = 0; i < _n; i++) {
			_fx = _x + _w * 0.5 + (i mod 8 - 3.5) * _s * 2.6;
			_fy = _y + _h * 0.40 + (i div 8) * _s * 1.7 + dsin(obj_demo.clock * 200 + i * 50) * _s * 0.15;
			draw_ellipse_colour(_fx - _s * 0.7, _fy - _s * 0.36, _fx + _s * 0.6, _fy + _s * 0.36, #9fd0ff, #3f7fc0, false);
			draw_triangle_colour(_fx + _s * 0.5, _fy, _fx + _s, _fy - _s * 0.38, _fx + _s, _fy + _s * 0.38, #6aa8e0, #3f7fc0, #3f7fc0, false);
			draw_circle_colour(_fx - _s * 0.4, _fy - _s * 0.08, _s * 0.07, #0b141d, #0b141d, false);
		}
		talk.draw(_x, _y + _h, _w, _size);
	};
	again();
}

/// The story picks the node that fits best: saliency
function DemoCrowd() : DemoPage("story/crowd.yarn") constructor {
	list = [];
	static again = function() {
		list = dialogue_candidates(talk.story, "Crowd");      // before the pick, to show why
		dialogue_start(talk.story, "Crowd");
		talk.start("Crowd");
	};
	static draw = function(_x, _y, _w, _h, _size) {
		var i, _c, _r = _size * 1.7, _bw = (_w - _size * 1) / 3, _names = ["$night", "$hero"], _says = ["It is night", "You are a hero"];
		for (i = 0; i < 2; i++) if (demo_button(_x + i * (_bw + _size * 0.5), _y, _bw, _size * 2.1, _says[i] + (dialogue_get(talk.story, _names[i]) ? ": yes" : ": no"), _size, dialogue_get(talk.story, _names[i]))) dialogue_set(talk.story, _names[i], !dialogue_get(talk.story, _names[i]));
		if (demo_button(_x + 2 * (_bw + _size * 0.5), _y, _bw, _size * 2.1, "Talk to the guard", _size)) again();
		_y += _size * 3;
		_h -= _size * 3;
		demo_plate(_x, _y, _w, _r * (array_length(list) + 1.6));
		demo_text(_x + _size, _y + _size * 0.5, "Before the last pick", _w, _size * 0.85, #8fa3b3);
		for (i = 0; i < array_length(list); i++) {
			_c = list[i];
			demo_text(_x + _size, _y + _r * (i + 1.1), _c.id, _w * 0.5, _size * min(1, _w / _size / 24), _c.failed > 0 ? #71808e : #9be28a);
			demo_text(_x + _w * 0.5, _y + _r * (i + 1.1), _c.failed > 0 ? "a condition failed" : $"fits, complexity {_c.complexity}", _w * 0.5, _size * min(1, _w / _size / 24), _c.failed > 0 ? #71808e : c_white);
		}
		if (talk.over) demo_text(_x + _size, _y + _h - _size * 3, "Change the moment, and talk to the guard again.", _w, _size, #a9bccb);
		else talk.draw(_x, _y + _h, _w, _size);
	};
	again();
}

function DemoSave() : DemoPage("story/first.yarn") constructor {
	saved = "";
	note = "Save here, go on with the talk, then load: the story comes back to the same line.";
	static draw = function(_x, _y, _w, _h, _size) {
		var _bw = _w / 2 - _size * 0.25;
		if (demo_button(_x, _y, _bw, _size * 2.1, "Save", _size)) {
			saved = dialogue_save(talk.story);
			note = $"{string_length(saved)} letters. Write them to a file, as you save the rest of your game:\n\n{saved}";
		}
		if (demo_button(_x + _bw + _size * 0.5, _y, _bw, _size * 2.1, "Load", _size, undefined, saved != "")) {
			if (dialogue_restore(talk.story, saved)) {
				talk.now = dialogue_current(talk.story);
				talk.shown = talk.letters();
				talk.over = false;
				note = "Back at the place where you saved.";
			} else note = dialogue_error();
		}
		demo_text(_x + _size * 0.5, _y + _size * 3, note, _w - _size, _size * 0.9, #a9bccb);
		talk.draw(_x, _y + _h, _w, _size);
	};
	again();
}

/// Stories with errors, and what dialogue_problems says about them
function DemoMistakes() : DemoPage("") constructor {
	texts = [
		"title: Start\n---\nMae: The door is locked.\n<<if $key>>\n    Mae: But I have a key!\n===\n",
		"title: Start\n---\n<<declare $gold = 5>>\n<<set $gold = \"a lot\">>\nMae: I am rich!\n===\n",
		"title: Start\n---\nMae: Off we go.\n<<jump Forest>>\n===\ntitle: Forrest\n---\nMae: So many trees.\n===\n",
		"title: Start\n---\n<<declare $name = \"Mae\">>\nMae: My name is {$name + 1.\n===\n",
	];
	names = ["No endif", "Wrong type", "No such node", "No }"];
	chosen = 0;
	list = [];
	static again = function() {
		dialogue_load_text(texts[chosen], "example.yarn");
		list = dialogue_problems();
	};
	static step = function(_dt) { };
	static draw = function(_x, _y, _w, _h, _size) {
		var i, _bw = (_w - _size * 1.5) / 4, _t = "";
		for (i = 0; i < 4; i++) if (demo_button(_x + i * (_bw + _size * 0.5), _y, _bw, _size * 2.1, names[i], _size, i == chosen)) {
			chosen = i;
			again();
		}
		demo_source(texts[chosen], array_length(list) > 0 ? list[0].line : 0, _x, _y + _size * 2.8, _w, _size * 14, _size * 1.2);
		for (i = 0; i < min(4, array_length(list)); i++) _t += $"{list[i].file}, line {list[i].line}: {list[i].message} ({list[i].code})\n";
		demo_text(_x + _size * 0.5, _y + _size * 17.8, _t, _w - _size, _size, #ffb39e);
	};
	again();
}

function demo_value(_v) { return is_bool(_v) ? (_v ? "true" : "false") : string(_v); }
