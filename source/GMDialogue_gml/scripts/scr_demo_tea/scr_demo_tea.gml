// The showcase: the story in story/tea.yarn directs a 3D scene. Its commands are the only thing that moves the camera, the kettle and the sky

function DemoTea() : DemoPage("story/tea.yarn") constructor {
	source = demo_file("story/tea.yarn");
	line = 1;
	script = demo_switch("script") != "0" && display_get_gui_width() > display_get_gui_height();     // is the source shown beside the picture?
	shots = {
		// where the camera stands, where it looks, how close, and how far it moves in a second
		wide: [0.6, 1.75, 5.6, 0.1, 1.5, 0, 1.45, 0.030],
		keeper: [0.36, 1.90, 0.92, -0.2, 1.78, -0.9, 1.22, 0.012],
		guest: [0.02, 1.72, 0.0, 0.88, 1.45, 1.2, 1.35, 0.010],
		cup: [0.22, 1.78, 1.40, 0.24, 1.29, 0.05, 1.6, 0.012],
		sky: [-1.6, 1.0, 5.2, 0.5, 2.5, -2.0, 1.1, 0.035],
	};
	picture = -1;
	sharp = demo_switch("show") != "" ? 2 : 1;        // the film is drawn at twice the size
	uniforms = {};
	var i, _n = ["u_size", "u_clock", "u_from", "u_at", "u_zoom", "u_keeper", "u_guest", "u_pot", "u_tea", "u_air"];
	for (i = 0; i < array_length(_n); i++) uniforms[$ _n[i]] = shader_get_uniform(sh_stall, _n[i]);

	static again = function() {
		shot = shots.wide;
		shot_time = 0;
		snow_clock = 20;
		snow_speed = 1;
		snow_goal = 1;
		sky = 0;
		sky_goal = 0;
		lamps = 1;
		lamps_goal = 1;
		flies = 0;
		flies_goal = 0;
		coins = 0;
		cup = 0;
		tea = [0.75, 0.35, 0.06];
		pouring = -1;
		moods = { Bruno: 0.3, Pip: 0.2 };
		feel = { Bruno: 0.3, Pip: 0.2 };
		mouths = { Bruno: 0, Pip: 0 };
		talk.start();
	};

	var _s = talk.story;
	dialogue_on_command(_s, "shot", method(self, function(_name) {
		if (shots[$ _name] == undefined) return;
		shot = shots[$ _name];
		shot_time = 0;
	}));
	dialogue_on_command(_s, "mood", method(self, function(_who, _value) { moods[$ _who] = real(_value); }));
	dialogue_on_command(_s, "sky", method(self, function(_value) { sky_goal = real(_value); }));
	dialogue_on_command(_s, "lamps", method(self, function(_value) { lamps_goal = real(_value); }));
	dialogue_on_command(_s, "fireflies", method(self, function(_value) { flies_goal = real(_value); }));
	dialogue_on_command(_s, "snow", method(self, function(_value) { snow_goal = real(_value); }));
	dialogue_on_command(_s, "coins", method(self, function(_value) { coins = real(_value); }));
	dialogue_on_command(_s, "pour", method(self, function(_r, _g, _b) {
		tea = [real(_r), real(_g), real(_b)];
		pouring = 0;
		cup = 0;
		shot = shots.cup;
		shot_time = 0;
		talk.wait = 3.1;
		return DIALOGUE_WAIT;      // the story waits for the tea
	}));

	static step = function(_dt) {
		var _e = talk.now, _slow = 1 - exp(-_dt * 1.6), _who, i, _p, _names = ["Bruno", "Pip"];
		talk.step(_dt);
		shot_time += _dt;
		snow_speed += (snow_goal - snow_speed) * _slow;
		snow_clock += _dt * snow_speed;
		sky += (sky_goal - sky) * _slow;
		lamps += (lamps_goal - lamps) * _slow;
		flies += (flies_goal - flies) * _slow;
		if (pouring >= 0) {
			pouring += _dt;
			cup = clamp((pouring - 0.95) / 1.3, 0, 1);
			if (pouring > 3.2) pouring = -1;
		}
		_e = talk.now;
		for (i = 0; i < 2; i++) {
			_who = _names[i];
			_p = _e.type == DIALOGUE_LINE && _e.character == _who && talk.talking() ? 0.35 + 0.65 * abs(dsin(obj_demo.clock * 690 + 70 * dsin(obj_demo.clock * 410))) : 0;
			mouths[$ _who] += (_p - mouths[$ _who]) * (1 - exp(-_dt * 22));
			feel[$ _who] += (moods[$ _who] - feel[$ _who]) * (1 - exp(-_dt * 4));
		}
	};

	/// Draws the scene to the surface "picture"
	static paint = function(_w, _h) {
		var _t = obj_demo.clock, _f = shot, _g = shot_time * _f[7], _d, _a = _w / _h, _side = script ? 0.17 : 0, _rx, _rz, _l, _zoom, _b = _t * 0.9;
		if (!surface_exists(picture) || surface_get_width(picture) != _w || surface_get_height(picture) != _h) {
			if (surface_exists(picture)) surface_free(picture);
			picture = surface_create(_w, _h);
		}
		// a slow step forward, and to the side to make room for the source
		_d = point_distance_3d(_f[0], _f[1], _f[2], _f[3], _f[4], _f[5]);
		_zoom = _f[6] * min(1, 0.35 + 0.65 * _a / 1.6) * (script ? 0.88 : 1);
		_l = point_distance(_f[0], _f[2], _f[3], _f[5]);
		_rx = -(_f[5] - _f[2]) / _l * _side * _d * _a / _zoom;
		_rz = (_f[3] - _f[0]) / _l * _side * _d * _a / _zoom;
		// the kettle: up, over the cup, tip, and back
		var _x = 0, _tip = 0;
		if (pouring >= 0) {
			_x = clamp(pouring / 0.7, 0, 1) - clamp((pouring - 2.5) / 0.7, 0, 1);
			_tip = clamp((pouring - 0.55) / 0.4, 0, 1) - clamp((pouring - 2.15) / 0.4, 0, 1);
			_x = _x * _x * (3 - 2 * _x);
			_tip = _tip * _tip * (3 - 2 * _tip);
		}
		surface_set_target(picture);
		shader_set(sh_stall);
		shader_set_uniform_f(uniforms.u_size, _w, _h);
		shader_set_uniform_f(uniforms.u_clock, _t, snow_clock, 1 - max(0, 1 - abs(frac(_t * 0.27) - 0.5) * 34), 1 - max(0, 1 - abs(frac(_t * 0.23 + 0.3) - 0.5) * 38));
		shader_set_uniform_f(uniforms.u_from, _f[0] + _rx + (_f[3] - _f[0]) * _g, _f[1] + (_f[4] - _f[1]) * _g, _f[2] + _rz + (_f[5] - _f[2]) * _g);
		shader_set_uniform_f(uniforms.u_at, _f[3] + _rx, _f[4], _f[5] + _rz);
		shader_set_uniform_f(uniforms.u_zoom, _zoom);
		shader_set_uniform_f(uniforms.u_keeper, feel.Bruno, mouths.Bruno, 0.42 + 0.10 * dsin(_b * 57) - _x * 0.12, 0.15 + 0.08 * dsin(_b * 41) + _x * 0.5);
		shader_set_uniform_f(uniforms.u_guest, feel.Pip, mouths.Pip, 0.10 + 0.10 * dsin(_b * 49 + 80), 0.05 * dsin(_b * 77) - 0.12 * sky * (shot == shots.sky ? 1 : 0.3));
		shader_set_uniform_f(uniforms.u_pot, lerp(-0.55, 0.215, _x), 1.27 + 0.25 * _x, 0.16 * _x, 0.72 * _tip);
		shader_set_uniform_f(uniforms.u_tea, tea[0], tea[1], tea[2], cup);
		shader_set_uniform_f(uniforms.u_air, sky, lamps, flies, coins);
		// the film is so large that one draw could take seconds, and then the system resets the graphics card: it is drawn in strips
		var _n = sharp > 1 ? 24 : 1;
		for (var i = 0; i < _n; i++) {
			draw_primitive_begin_texture(pr_trianglestrip, -1);
			draw_vertex_texture(0, _h * i / _n, 0, i / _n);
			draw_vertex_texture(_w, _h * i / _n, 1, i / _n);
			draw_vertex_texture(0, _h * (i + 1) / _n, 0, (i + 1) / _n);
			draw_vertex_texture(_w, _h * (i + 1) / _n, 1, (i + 1) / _n);
			draw_primitive_end();
			if (_n > 1) draw_flush();
		}
		shader_reset();
		surface_reset_target();
	};

	static draw = function(_x, _y, _w, _h, _size) {
		var _gw = display_get_gui_width(), _gh = display_get_gui_height(), _k = sharp * (os_browser != browser_not_a_browser ? 0.5 : (os_type == os_android || os_type == os_ios ? (shot == shots.cup ? 0.34 : 0.38) : 0.75)), _e = talk.now, _p, _sw = script ? _w * 0.36 : 0;
		if (sharp > 1) _k = sharp;
		paint(max(16, round(_gw * _k)), max(16, round(_gh * _k)));
		gpu_set_texfilter(true);
		gpu_set_blendenable(false);
		draw_surface_stretched(picture, 0, 0, _gw, _gh);
		gpu_set_blendenable(true);
		_p = dialogue_where(talk.story, _e.type == DIALOGUE_LINE ? _e.id : (_e.type == DIALOGUE_OPTIONS ? _e.options[talk.marked].id : ""));
		if (_p != undefined) line = _p.line;
		if (script) demo_source(source, line, _x + _w - _sw, _y, _sw, _h, _size);
		if (_gw > _gh && sharp == 1 && demo_button(_x + _w - _size * 11, _y - _size * 2.6, _size * 11, _size * 2.1, script ? "Hide the source" : "Show the source", _size)) script = !script;
		var _box = min(_w - _sw - (script ? _size : 0), _size * 38);
		talk.draw(_x + (_w - _sw - (script ? _size : 0) - _box) / 2, _y + _h, _box, _size);
	};

	static finish = function() { if (surface_exists(picture)) surface_free(picture); };
	again();
}

// ------------------------------------------------------------------ the film for the README, and the pictures of all pages

function demo_film_start() {
	with (obj_demo) {
		window_set_size(1280, 720);
		display_set_gui_size(1280, 720);
		film_times = [];
		open(0);
		page.talk.auto = 0.75;
		film_choice = 0;
		film_wait = 0;
		film_end = -1;
	}
}

function demo_film_step() {
	with (obj_demo) {
		var _t = page.talk;
		if (_t.now.type == DIALOGUE_OPTIONS) {
			film_wait += dt;
			var _want = [0, 1, 3, 1][min(film_choice, 3)];
			if (film_wait > 0.55) _t.marked = _want;
			if (film_wait > 1.25) {
				_t.pick(_want);
				film_choice++;
				film_wait = 0;
			}
		}
		if (_t.over && film_end < 0) film_end = 0;
		if (film_end >= 0) film_end += dt;
		if (film_end > 2.6 || film > 1500) game_end();
	}
}

function demo_film_draw() {
	with (obj_demo) {
		if (film_end >= 0) {
			draw_set_alpha(clamp(film_end * 2, 0, 0.72));
			draw_rectangle_colour(0, 0, 1280, 720, c_black, c_black, c_black, c_black, false);
			draw_set_alpha(1);
			var _a = clamp(film_end * 2 - 0.3, 0, 1);
			draw_set_halign(fa_center);
			draw_text_transformed_colour(640, 250, "GMDialogue", 2.6, 2.6, 0, #ffd479, #ffd479, #ffd479, #ffd479, _a);
			draw_text_transformed_colour(640, 400, "Branching dialogue for GameMaker, in pure GML", 0.8, 0.8, 0, c_white, c_white, c_white, c_white, _a);
			draw_text_transformed_colour(640, 448, "Compatible with Yarn Spinner", 0.6, 0.6, 0, #a9bccb, #a9bccb, #a9bccb, #a9bccb, _a);
			draw_set_halign(fa_left);
		}
		if (film > 0) screen_save("gmdialogue_show/" + string_replace_all(string_format(film, 5, 0), " ", "0") + ".png");
		film++;
	}
}

function demo_shots_step() {
	with (obj_demo) {
		var _p = shot_at div 90, _k = shot_at mod 90, _n = array_length(pages), i;
		if (_p > _n * 2 + 1) {
			show_debug_message("shots done");
			game_end();
			return;
		}
		if (_p == _n + 1 && _k == 0) window_set_size(430, 860);      // as on a phone held upright
		_p = _p mod (_n + 1);
		if (_k == 1 && _p > 0) {
			open(_p - 1);
			if (page.talk != undefined) for (i = 0; i < 6 && page.talk.now.type != DIALOGUE_OPTIONS; i++) page.talk.next();
		}
		if (_k == 20) shot_began = get_timer();
		if (_k == 80) show_debug_message($"page {shot_at div 90}: {round(60000000 / (get_timer() - shot_began))} frames a second at {window_get_width()} x {window_get_height()}");
		if (_k == 88) screen_save($"gmdialogue_shot_{shot_at div 90}.png");
		if (_k == 89) close();
		shot_at++;
	}
}
