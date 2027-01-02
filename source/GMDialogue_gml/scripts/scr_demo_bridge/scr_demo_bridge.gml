// A small game scene: a troll, a fox and three ways over a bridge. The story in story/bridge.yarn says what happens; its commands start the
// moves below and wait for them, and a variable of the story remembers the ending.

#macro BRIDGE_PLANKS 15
#macro BRIDGE_RIVER -4.6

/// _choose: for the film, the option that is picked when the story asks. _side: 0 whole picture, 1 left half, 2 right half
function DemoBridge(_choose = -1, _side = 0) : DemoPage("story/bridge.yarn") constructor {
	stage = new DemoStage();
	wanted = _choose;
	side = _side;
	asked = 0;
	clock = 0;
	shots = {
		// where the camera stands, where it looks, how close
		wide: [0.0, 1.25, 8.4, 0.05, 0.62, 0, 1.95],
		near: [0.0, 1.35, 6.3, -0.2, 1.05, 0, 2.0],
		pip: [-1.0, 1.15, 3.9, -2.05, 0.78, 0, 2.0],
		troll: [0.2, 1.00, 4.6, 1.40, 1.12, 0, 1.85],
		river: [0.3, -2.9, 7.0, 0, -4.0, 0, 1.9],
	};

	static again = function() {
		shot = shots.wide;
		shot_time = 0;
		act = "";
		act_time = 0;
		stomped = false;
		blooms = 0;
		blooms_goal = 0;
		moods = { Gurk: 0, Pip: 0.3 };
		feel = { Gurk: 0, Pip: 0.3 };
		mouths = { Gurk: 0, Pip: 0 };
		coin = 0;             // 0 with Pip, 1 in the air, 2 with Gurk
		mended = false;
		dark = 0;
		drops = [];
		asked = 0;
		stand();
		talk.start();
	};

	/// Everybody at the place where the talk begins
	static stand = function() {
		pip = { x: -2.0, y: 0, z: 0.05, face: 66, walk: 0, hop: 0, lean: 0 };
		gurk = { x: 1.35, y: 0, z: 0, face: -50, walk: 0, back: 0, arms: 0, flat: 1, lean: 0 };
		planks = [];
		for (var i = 0; i < BRIDGE_PLANKS; i++) array_push(planks, { y: 0, v: 0, a: 0, va: 0, x: 0, vx: 0, fallen: false });
		broken = false;
	};

	var _s = talk.story;
	dialogue_on_command(_s, "shot", method(self, function(_name) {
		if (shots[$ _name] == undefined || shot == shots[$ _name]) return;
		shot = shots[$ _name];
		shot_time = 0;
	}));
	dialogue_on_command(_s, "mood", method(self, function(_who, _value) { moods[$ _who] = real(_value); }));
	dialogue_on_command(_s, "laugh", method(self, function() { return move("laugh", 2.0); }));
	dialogue_on_command(_s, "carry", method(self, function() { return move("carry", 3.3); }));
	dialogue_on_command(_s, "toss", method(self, function() { return move("toss", 1.15); }));
	dialogue_on_command(_s, "aside", method(self, function() { return move("aside", 3.4); }));
	dialogue_on_command(_s, "dash", method(self, function() { return move("dash", 3.0); }));
	dialogue_on_command(_s, "night", method(self, function() { return move("night", 1.8); }));

	/// Starts a move; the story waits until it is over
	static move = function(_name, _seconds) {
		act = _name;
		act_time = 0;
		stomped = false;
		talk.wait = _seconds;
		return DIALOGUE_WAIT;
	};

	// ------------------------------------------------------------------ models
	static make_models = function() {
		var _m, i, _k, _dark = #231b2b;
		// Gurk: a stone with moss, a large nose and two teeth
		_m = new DemoModel();
		_m.ball(0, 0.72, 0, 0.78, 0.74, 0.62, #7f8c74, 26).ball(0, 0.58, 0.16, 0.60, 0.52, 0.52, #a9b08c, 22);
		_m.ball(-0.34, 0.09, 0.12, 0.26, 0.15, 0.34, #6d7a66, 16).ball(0.34, 0.09, 0.12, 0.26, 0.15, 0.34, #6d7a66, 16);
		_m.ball(-0.45, 1.16, -0.16, 0.36, 0.20, 0.34, #5d8f35, 14).ball(0.42, 1.18, -0.14, 0.38, 0.19, 0.36, #6aa03a, 14).ball(0.0, 1.05, -0.38, 0.52, 0.34, 0.30, #568630, 14);
		model_body = _m.build();
		_m = new DemoModel();
		_m.ball(0, 0.26, 0, 0.50, 0.42, 0.44, #87947b, 24).ball(0, 0.56, -0.05, 0.44, 0.18, 0.40, #6aa03a, 16).ball(-0.25, 0.55, 0.08, 0.22, 0.13, 0.22, #5d8f35, 12).ball(0.22, 0.57, 0.05, 0.24, 0.13, 0.24, #76ad42, 12);
		_m.ball(-0.50, 0.28, -0.02, 0.17, 0.11, 0.09, #87947b, 12).ball(0.50, 0.28, -0.02, 0.17, 0.11, 0.09, #87947b, 12).ball(0, 0.20, 0.46, 0.17, 0.15, 0.17, #9a7f72, 16);
		_m.ball(-0.20, 0.34, 0.36, 0.115, 0.115, 0.08, #fff6cf, 14).ball(0.20, 0.34, 0.36, 0.115, 0.115, 0.08, #fff6cf, 14).ball(-0.185, 0.335, 0.43, 0.050, 0.058, 0.025, _dark, 10).ball(0.185, 0.335, 0.43, 0.050, 0.058, 0.025, _dark, 10);
		model_head = _m.build();
		_m = new DemoModel();
		_m.ball(0, -0.02, 0.10, 0.36, 0.13, 0.33, #7c8970, 18).ball(0, 0.025, 0.14, 0.27, 0.055, 0.27, #6b2233, 14).rod([-0.20, 0.02, 0.36], [-0.21, 0.17, 0.39], 0.045, 0.012, #fff6dc, 9).rod([0.20, 0.02, 0.36], [0.21, 0.17, 0.39], 0.045, 0.012, #fff6dc, 9);
		model_jaw = _m.build();
		model_brow = new DemoModel().ball(0, 0, 0, 0.15, 0.045, 0.06, #4f7d2c, 12).build();
		model_arm = new DemoModel().ball(0, -0.30, 0, 0.17, 0.36, 0.17, #7f8c74, 14).ball(0, -0.66, 0.05, 0.21, 0.19, 0.21, #8b987e, 14).ball(0, -0.02, 0, 0.21, 0.19, 0.20, #5d8f35, 12).build();
		// a flower for the moss
		_m = new DemoModel();
		_m.rod([0, 0, 0], [0, 0.16, 0], 0.014, 0.010, #4f8a2c, 6);
		for (i = 0; i < 5; i++) _m.ball(0.065 * dcos(i * 72), 0.17, 0.065 * dsin(i * 72), 0.055, 0.022, 0.055, -1, 8);
		_m.ball(0, 0.185, 0, 0.040, 0.030, 0.040, #ffd84a, 8);
		model_flower = _m.build();
		flowers = [];
		for (i = 0; i < 56; i++) {
			// on the head (0) or on the back (1), from its middle, and how much it leans
			_k = i mod 3 == 0 ? 1 : 0;
			var _a = i * 137.5, _r = sqrt(frac(i * 0.618)) * 0.92;
			array_push(flowers, _k == 0
				? { on: 0, x: 0.42 * _r * dcos(_a), y: 0.56 + 0.16 * sqrt(1 - _r * _r), z: -0.05 + 0.36 * _r * dsin(_a), ax: -42 * _r * dsin(_a), az: 48 * _r * dcos(_a), color: choose(#ff6f91, #ffffff, #ff9a3c, #c58bff, #ffe066), size: random_range(1.1, 1.9), late: random(0.6) }
				: { on: 1, x: 0.66 * _r * dcos(_a), y: 1.20 + 0.12 * (1 - _r), z: -0.22 + 0.24 * _r * dsin(_a), ax: -30 * _r * dsin(_a) + 15, az: 45 * _r * dcos(_a), color: choose(#ff6f91, #ffffff, #ff9a3c, #c58bff, #ffe066), size: random_range(1.1, 1.9), late: random(0.6) });
		}
		// Pip: a fox with a blue cape
		_m = new DemoModel();
		_m.rod([0, 0.10, 0], [0, 0.52, 0], 0.23, 0.115, #2f78b8, 18).ball(0, 0.10, 0, 0.23, 0.03, 0.23, #235f96, 16).ball(0, 0.53, 0, 0.15, 0.065, 0.15, #f2c14a, 16).ball(0, 0.47, 0.13, 0.035, 0.035, 0.02, #fff0b0, 8);
		model_cape = _m.build();
		_m = new DemoModel();
		_m.ball(0, 0.20, 0, 0.235, 0.205, 0.205, #f08a34, 22).ball(0, 0.13, 0.10, 0.165, 0.110, 0.140, #fff4e2, 18).ball(0, 0.15, 0.235, 0.075, 0.055, 0.075, #fff4e2, 12).ball(0, 0.175, 0.305, 0.030, 0.025, 0.022, _dark, 10);
		_m.rod([-0.14, 0.32, 0], [-0.20, 0.56, 0], 0.085, 0.008, #f08a34, 12).rod([0.14, 0.32, 0], [0.20, 0.56, 0], 0.085, 0.008, #f08a34, 12).rod([-0.14, 0.33, 0.035], [-0.19, 0.50, 0.025], 0.050, 0.006, #5a2c20, 9).rod([0.14, 0.33, 0.035], [0.19, 0.50, 0.025], 0.050, 0.006, #5a2c20, 9);
		_m.ball(-0.095, 0.235, 0.172, 0.034, 0.044, 0.024, _dark, 10).ball(0.095, 0.235, 0.172, 0.034, 0.044, 0.024, _dark, 10).ball(-0.085, 0.250, 0.192, 0.011, 0.013, 0.008, c_white, 6).ball(0.105, 0.250, 0.192, 0.011, 0.013, 0.008, c_white, 6);
		model_fox = _m.build();
		model_chin = new DemoModel().ball(0, 0, 0, 0.050, 0.022, 0.050, #7a2436, 10).build();
		model_tail = new DemoModel().ball(0, 0.02, -0.12, 0.060, 0.065, 0.14, #e87d2a, 12).ball(0, 0.10, -0.28, 0.105, 0.120, 0.15, #f08a34, 14).ball(0, 0.20, -0.38, 0.075, 0.100, 0.085, #fff4e2, 12).build();
		model_leg = new DemoModel().rod([0, 0.14, 0], [0, 0.02, 0], 0.045, 0.040, #5a2c20, 9).ball(0, 0.025, 0.025, 0.055, 0.032, 0.080, #4a2018, 10).build();
		model_coin = new DemoModel().rod([0, 0, -0.016], [0, 0, 0.016], 0.10, 0.10, #ffc42e, 20).ball(0, 0, -0.016, 0.10, 0.10, 0.006, #ffd95a, 20).ball(0, 0, 0.016, 0.10, 0.10, 0.006, #ffd95a, 20).ball(0, 0, 0.020, 0.055, 0.055, 0.008, #f0a81c, 14).build();
		// the bridge
		_m = new DemoModel();
		_m.flat([[-0.19, 0.03, -0.62], [0.19, 0.03, -0.62], [-0.19, 0.03, 0.62], [0.19, 0.03, 0.62]], [0, 1, 0], #b07a48).flat([[-0.19, 0.03, 0.62], [0.19, 0.03, 0.62], [-0.19, -0.04, 0.62], [0.19, -0.04, 0.62]], [0, 0, 1], #8a5a34);
		_m.flat([[-0.19, 0.03, -0.62], [-0.19, 0.03, 0.62], [-0.19, -0.04, -0.62], [-0.19, -0.04, 0.62]], [-1, 0, 0], #94623a).flat([[0.19, 0.03, -0.62], [0.19, 0.03, 0.62], [0.19, -0.04, -0.62], [0.19, -0.04, 0.62]], [1, 0, 0], #94623a).flat([[-0.19, -0.04, -0.62], [0.19, -0.04, -0.62], [-0.19, -0.04, 0.62], [0.19, -0.04, 0.62]], [0, -1, 0], #6a4428);
		model_plank = _m.build();
		model_rope = new DemoModel().rod([0, 0, 0], [1, 0, 0], 0.028, 0.028, #d8b888, 7).build();
		model_post = new DemoModel().rod([0, -0.3, 0], [0, 1.02, 0], 0.095, 0.075, #7a4e2e, 10).ball(0, 1.02, 0, 0.085, 0.05, 0.085, #8d5d38, 10).ball(0, 0.74, 0, 0.10, 0.05, 0.10, #d8b888, 10).build();
		model_bead = new DemoModel().ball(0, 0, 0, 1, 1, 1, -1, 8).build();
		model_pine = new DemoModel().rod([0, -0.2, 0], [0, 0.5, 0], 0.12, 0.10, #6a4028).rod([0, 0.35, 0], [0, 1.25, 0], 0.62, 0.08, -1, 12, 205).rod([0, 0.90, 0], [0, 1.75, 0], 0.50, 0.05, -1, 12, 228).rod([0, 1.45, 0], [0, 2.30, 0], 0.34, 0, -1, 12).build();
		model_bush = new DemoModel().ball(0, 0.16, 0, 0.34, 0.27, 0.30, -1, 12).ball(0.26, 0.12, 0.06, 0.22, 0.19, 0.20, -1, 10, 235).ball(-0.24, 0.11, 0.03, 0.22, 0.17, 0.20, -1, 10, 220).build();
		// the land: two banks with the river between them, and mountains at the back
		_m = new DemoModel();
		var _xs = [-60, -42, -30, -22, -16, -12, -9, -7, -5.6, -4.6, -3.9, -3.45, -3.2, -3.05, -2.92, -2.75, -2.55, -2.3, -2.0, -1.0], _zs = [], _n, j;
		_n = array_length(_xs);
		for (i = _n - 1; i >= 0; i--) array_push(_xs, -_xs[i]);
		for (i = 0; i <= 58; i++) array_push(_zs, 9.5 - i * 0.36 - max(0, i - 24) * max(0, i - 24) * 0.062);
		for (j = 0; j < array_length(_zs) - 1; j++) for (i = 0; i < array_length(_xs) - 1; i++) {
			var _q = [], _nx, _nz, _l, _order = [0, 1, 2, 2, 1, 3];
			for (_k = 0; _k < 4; _k++) {
				var _px = _xs[i + (_k & 1)], _pz = _zs[j + (_k >> 1)];
				_nx = (land(_px - 0.08, _pz) - land(_px + 0.08, _pz)) / 0.16;
				_nz = (land(_px, _pz - 0.08) - land(_px, _pz + 0.08)) / 0.16;
				_l = sqrt(_nx * _nx + 1 + _nz * _nz);
				array_push(_q, [_px, land(_px, _pz), _pz, _nx / _l, 1 / _l, _nz / _l]);
			}
			for (_k = 0; _k < 6; _k++) _m.point(_q[_order[_k]][0], _q[_order[_k]][1], _q[_order[_k]][2], _q[_order[_k]][3], _q[_order[_k]][4], _q[_order[_k]][5], c_white, 1);
		}
		model_land = _m.build();
		model_river = new DemoModel().flat([[-7, BRIDGE_RIVER, -60], [7, BRIDGE_RIVER, -60], [-7, BRIDGE_RIVER, 12], [7, BRIDGE_RIVER, 12]], [0, 1, 0]).build();
		model_sky = new DemoModel().ball(0, 0, 0, 200, 200, 200, c_white, 20).build();
		plants = [];
		for (i = 0; i < 120; i++) {
			var _px = (i mod 2 == 0 ? -1 : 1) * random_range(4.2, 15), _pz = random_range(-20, 3.0), _pine = i mod 3 != 0;
			if (abs(_pz) < 1.5 && abs(_px) < 8) continue;      // the way to the bridge stays free
			if (_pine && abs(_px) < 5 && _pz > -2) continue;
			array_push(plants, { x: _px, y: land(_px, _pz) - 0.05, z: _pz, pine: _pine, size: random_range(0.7, 1.35), turn: random(360), color: _pine ? choose(#2f7a45, #3f8f46, #286a4c, #c98a2e) : choose(#5f9f3a, #7ab040, #d9a03a, #c95f4a) });
		}
	};
	/// How high the land is
	static land = function(_x, _z) {
		var _bend = _z < -4 ? 2.4 * dsin((_z + 4) * 9) * min(1, (-4 - _z) / 6) : 0, _a = abs(_x - _bend), _edge = 3.02 + 0.22 * dsin(_z * 75) * min(1, abs(_z) / 1.5) + 0.10 * dsin(_z * 190 + 40) * min(1, abs(_z) / 1.5);
		var _in = clamp((_edge - _a) / 0.75, 0, 1), _top = max(0, _a - 4) * 0.045 + 0.16 * dsin(_x * 60) * dcos(_z * 47) * clamp((_a - 3.6) / 1.5, 0, 1);
		// the mountains
		var _far = clamp((-_z - 14) / 16, 0, 1);
		_top += _far * _far * (4.5 + 3.5 * dsin(_x * 17 + 30) + 2.2 * dsin(_x * 41 + _z * 13)) + clamp((_a - 14) / 20, 0, 1) * 6;
		return lerp(_top, -5.4 + 0.12 * dsin(_z * 120), power(_in, 0.55) * (1 - _far));
	};
	/// How high a plank hangs, without what shakes it
	static sag = function(_x) { return -0.30 * (1 - sqr(clamp(_x / 3.0, -1, 1))); };
	static floor_at = function(_x) {
		if (abs(_x) >= 3) return 0.02;
		var _k = clamp(round((_x / 3 + 1) / 2 * (BRIDGE_PLANKS - 1)), 0, BRIDGE_PLANKS - 1);
		return sag(_x) + planks[_k].y + 0.03;
	};
	static shake = function(_x, _strong) {
		for (var i = 0; i < BRIDGE_PLANKS; i++) planks[i].v -= _strong * exp(-sqr((i / (BRIDGE_PLANKS - 1) * 2 - 1) * 3 - _x) * 0.7);
	};
	static splash = function(_x, _n) {
		repeat (_n) array_push(drops, { x: _x + random_range(-0.4, 0.4), y: BRIDGE_RIVER, z: random_range(-0.5, 0.6), vx: random_range(-2.2, 2.2), vy: random_range(2.5, 6.5), vz: random_range(-1.5, 2.2), r: random_range(0.02, 0.065), color: #e6f6ff, left: 1.6 });
	};

	// ------------------------------------------------------------------ what happens
	static play = function(_dt) {
		var _t = act_time, _was = act_time, i, _p, _e;
		if (act == "") return;
		act_time += _dt;
		_t = act_time;
		switch (act) {
			case "laugh":
				blooms_goal = 1;
				gurk.back = demo_ease(_t * 4) * (1 - demo_ease((_t - 1.7) * 3));
				gurk.arms = gurk.back * (0.8 + 0.2 * dsin(_t * 1100));
				gurk.y = 0.16 * abs(dsin(_t * 620)) * gurk.back;
				gurk.flat = 1 + 0.06 * dsin(_t * 1240) * gurk.back;
				pip.hop = 0.24 * abs(dsin(_t * 620 + 40)) * gurk.back;
				if (floor(_t * 620 / 180) != floor(_was * 620 / 180)) shake(gurk.x, 1.3);
				break;
			case "carry":
				// Pip comes near and hops on Gurk's head; Gurk walks off the bridge
				_p = demo_ease(_t / 0.55);
				if (_t < 0.95) {
					pip.x = lerp(-2.0, 0.35, _p);
					pip.walk += _dt * 900 * (_p < 1);
				}
				_e = clamp((_t - 0.60) / 0.45, 0, 1);
				if (_t >= 0.60) {
					pip.x = lerp(0.35, gurk.x + 0.02, _e);
					pip.y = lerp(0, 1.86, _e) + 0.55 * dsin(_e * 180);
					pip.face = 90;
				}
				if (_was < 1.05 && _t >= 1.05) shake(gurk.x, 1.0);
				gurk.flat = 1 - 0.14 * max(0, 1 - abs(_t - 1.12) / 0.14);
				_p = clamp((_t - 1.35) / 1.9, 0, 1);
				if (_p > 0) {
					gurk.face = lerp(-50, 74, demo_ease(_p * 5));
					gurk.x = 1.35 + 4.2 * _p;
					gurk.walk += _dt * 560;
					if (floor(gurk.walk / 180) != floor((gurk.walk - _dt * 560) / 180)) shake(gurk.x, 0.9);
				}
				break;
			case "toss":
				coin = _t < 0.18 ? 0 : (_t < 0.95 ? 1 : 2);
				pip.lean = 14 * dsin(clamp(_t / 0.35, 0, 1) * 180);
				gurk.arms = 0.62 * demo_ease((_t - 0.3) * 3);
				if (_was < 0.95 && _t >= 0.95) gurk.back = 0.25;
				break;
			case "aside":
				gurk.back *= exp(-_dt * 4);
				gurk.arms *= exp(-_dt * 3);
				_p = clamp(_t / 1.35, 0, 1);
				gurk.face = lerp(-50, 80, demo_ease(_t * 2.6)) - 105 * demo_ease((_t - 1.35) * 2.5);
				gurk.x = lerp(1.35, 3.95, _p);
				gurk.z = -0.95 * demo_ease((_p - 0.6) / 0.4);
				if (_p < 1) {
					gurk.walk += _dt * 560;
					if (floor(gurk.walk / 180) != floor((gurk.walk - _dt * 560) / 180)) shake(gurk.x, 0.9);
				}
				_p = clamp((_t - 1.0) / 2.3, 0, 1);
				pip.x = lerp(-2.0, 5.2, _p);
				pip.z = 0.05 + 0.5 * demo_ease((_p - 0.5) * 3);
				if (_p > 0 && _p < 1) { pip.walk += _dt * 900; pip.hop = 0.10 * abs(dsin(pip.walk * 0.5)); }
				break;
			case "dash":
				_p = clamp(_t / 0.75, 0, 1);
				if (!broken) {
					pip.x = lerp(-2.0, 0.15, _p);
					pip.walk += _dt * 1500;
					pip.face = 84;
					pip.lean = 16;
					_e = clamp((_t - 0.20) / 0.62, 0, 1);
					gurk.arms = demo_ease(_e * 2.5);
					gurk.y = 1.15 * dsin(_e * 180);
					gurk.flat = 1 + 0.10 * dsin(_e * 180);
					if (_e >= 1) {
						// the stomp
						broken = true;
						stomped = true;
						for (i = 0; i < BRIDGE_PLANKS; i++) {
							_e = planks[i];
							_e.fallen = true;
							_e.v = random_range(0.2, 2.6) - 2.0 * exp(-sqr((i / (BRIDGE_PLANKS - 1) * 2 - 1) * 3 - 1.35));
							_e.va = random_range(-260, 260);
							_e.vx = random_range(-0.5, 0.5);
						}
						pip.v = 3.1;
						gurk.v = 1.2;
						shot = shots.river;
						shot_time = -0.28;       // the camera stays for a moment before it follows
					}
				}
				break;
			case "night":
				dark = demo_ease(_t / 0.7) * (1 - demo_ease((_t - 1.0) / 0.8));
				if (_was < 0.8 && _t >= 0.8) {
					mended = broken;
					stand();
					gurk.face = -42;
					shot = shots.troll;
					shot_time = 0;
				}
				break;
		}
	};
	/// Falling, and then swimming
	static fall = function(_who, _deep, _dt, _n) {
		if (_who[$ "v"] == undefined) return;
		if (_who[$ "swim"] == undefined && (_who.y > BRIDGE_RIVER + _deep || _who.v > 0)) {
			_who.v -= 11 * _dt;
			_who.y += _who.v * _dt;
			if (_who.y <= BRIDGE_RIVER + _deep && _who.v < 0) { _who.v = -0.001; _who.y = BRIDGE_RIVER + _deep; splash(_who.x, _n); _who.swim = clock; }
		}
		if (_who[$ "swim"] != undefined) {
			var _s = clock - _who.swim;
			_who.y = BRIDGE_RIVER + _deep - 0.45 * exp(-_s * 2.2) * dsin(min(_s, 2) * 300) + 0.05 * dsin(clock * 150 + _deep * 90);
			_who.v = -0.001;
		}
	};
	static step = function(_dt) {
		var _e, i, _names = ["Gurk", "Pip"], _who, _p, _tap;
		clock += _dt;
		stage.time = clock;
		talk.step(_dt);
		if (wanted >= 0 && talk.now.type == DIALOGUE_OPTIONS) {
			asked += _dt;
			if (asked > 0.45) talk.marked = wanted;
			if (asked > 0.95) { talk.pick(wanted); asked = 0; }
		}
		shot_time += _dt;
		play(_dt);
		if (broken) {
			fall(pip, 0.02, _dt, 30);
			fall(gurk, -0.42, _dt, 60);
			if (pip[$ "swim"] != undefined) { pip.lean *= exp(-_dt * 5); pip.x = lerp(pip.x, -0.95, min(1, _dt * 1.2)); gurk.arms *= exp(-_dt * 2); gurk.flat = lerp(gurk.flat, 1, min(1, _dt * 5)); gurk.face = lerp(gurk.face, -35, min(1, _dt * 2)); pip.face = lerp(pip.face, 55, min(1, _dt * 2)); gurk.x = lerp(gurk.x, 1.05, min(1, _dt)); }
			else pip.hop = 0;
		}
		for (i = 0; i < BRIDGE_PLANKS; i++) {
			_p = planks[i];
			if (_p.fallen) {
				var _x = (i / (BRIDGE_PLANKS - 1) * 2 - 1) * 3, _deep = BRIDGE_RIVER - sag(_x);
				if (_p.y > _deep || _p.v > 0) {
					_p.v -= 11 * _dt;
					_p.y += _p.v * _dt;
					_p.a += _p.va * _dt;
					_p.x += _p.vx * _dt;
					if (_p.y <= _deep && _p.v < 0) splash(_x + _p.x, 5);
				} else {
					_p.v = 0;
					_p.y = _deep + 0.04 * dsin(clock * 170 + i * 50);
					_p.a = lerp(_p.a, round(_p.a / 180) * 180, min(1, _dt * 3)) + dsin(clock * 120 + i * 77) * 0.15;
				}
			} else {
				_p.v += (-_p.y * 190 - _p.v * 7) * _dt;
				_p.y += _p.v * _dt;
			}
		}
		for (i = array_length(drops) - 1; i >= 0; i--) {
			_p = drops[i];
			_p.left -= _dt;
			_p.vy -= 11 * _dt;
			_p.x += _p.vx * _dt;
			_p.y += _p.vy * _dt;
			_p.z += _p.vz * _dt;
			if (_p.left <= 0 || (_p.y < BRIDGE_RIVER - 0.1 && _p.vy < 0)) array_delete(drops, i, 1);
		}
		blooms += (blooms_goal - blooms) * (1 - exp(-_dt * 1.5));
		_e = talk.now;
		for (i = 0; i < 2; i++) {
			_who = _names[i];
			_p = _e.type == DIALOGUE_LINE && _e.character == _who && talk.talking() ? 0.35 + 0.65 * abs(dsin(clock * 690 + 70 * dsin(clock * 410))) : 0;
			if (_who == "Gurk" && act == "laugh" && act_time < 2) _p = 0.6 + 0.4 * abs(dsin(clock * 620));
			mouths[$ _who] += (_p - mouths[$ _who]) * (1 - exp(-_dt * 22));
			feel[$ _who] += (moods[$ _who] - feel[$ _who]) * (1 - exp(-_dt * 5));
		}
	};

	// ------------------------------------------------------------------ the picture. matrix_build's angles: + leans back, to the left, and with the clock
	/// Draws a model that belongs to somebody: _m is where he is
	static part = function(_model, _m, _x, _y, _z, _ax = 0, _ay = 0, _az = 0, _s = 1) {
		matrix_set(matrix_world, matrix_multiply(matrix_build(_x, _y, _z, _ax, _ay, _az, _s, _s, _s), _m));
		stage.draw(_model);
	};
	static things = function() {
		var i, _m, _h, _p, _q, _x, _y, _t = clock, _f = feel.Gurk, _r;
		stage.set("u_low", 0.20, 0.15, 0.13, 0.25);
		stage.set("u_tint", 1, 1, 1, 0);
		// the bridge
		for (i = 0; i < BRIDGE_PLANKS; i++) {
			_p = planks[i];
			_x = (i / (BRIDGE_PLANKS - 1) * 2 - 1) * 2.94;
			_r = mended ? 9 * dsin(i * 137) : 1.6 * dsin(i * 137);
			stage.place(_x + _p.x, sag(_x) + _p.y, mended ? 0.05 * dsin(i * 99) : 0, _p.fallen ? _p.a * 0.3 : 0, _r, _p.a - 5.7 * _x / 3, 1, 1, 1);
			stage.draw(model_plank);
		}
		for (i = -1; i < 2; i += 2) for (var k = -1; k < 2; k += 2) {
			stage.place(i * 3.12, 0, k * 0.66, 0, 0, i * 4, 1, 1, 1);
			stage.draw(model_post);
		}
		for (var k = -1; k < 2; k += 2) {
			var _n = 12, _lx = -3.12, _ly = 0.74;
			for (i = 1; i <= _n; i++) {
				_x = (i / _n * 2 - 1) * 3.12;
				_y = 0.74 + (sag(_x) + 0.0) * 0.9 + (broken ? 0 : floor_at(_x) - sag(_x) - 0.03) * 0.6;
				if (broken) {
					// torn in the middle: each half hangs down from its post
					var _down = demo_ease((act == "dash" ? act_time - 0.8 : 9) * 1.1), _a = (i <= _n / 2 ? i : _n - i) * 0.52;
					_y = lerp(_y, 0.74 - _a, _down);
					_x = lerp(_x, (i <= _n / 2 ? -3.12 : 3.12) * (1 - 0.012 * _a), _down);
				}
				if (!broken || i != _n / 2 + 1) {
					stage.place(_lx, _ly, k * 0.66, 0, 0, -point_direction(0, 0, _x - _lx, -(_y - _ly)), point_distance(_lx, _ly, _x, _y), 1, 1);
					stage.draw(model_rope);
					if (!broken && i < _n && i mod 2 == 0) {
						stage.place(_x, _y, k * 0.66, 0, 0, 90, _y - floor_at(_x) + 0.02, 0.7, 0.7);
						stage.draw(model_rope);
					}
				}
				_lx = _x;
				_ly = _y;
			}
		}
		// Gurk
		stage.set("u_tint", 1, 1, 1, 0);
		var _ground = broken ? 0 : floor_at(gurk.x), _step = dsin(gurk.walk), _wide = 1 / sqrt(gurk.flat), _breath = 1 + 0.012 * dsin(_t * 130);
		_m = matrix_multiply(matrix_build(0, 0, 0, 10 * gurk.back, 0, 4 * _step, _wide, gurk.flat * _breath, _wide), matrix_build(gurk.x, gurk.y + _ground, gurk.z, 0, -gurk.face, 0, 1, 1, 1));
		part(model_body, _m, 0, 0, 0);
		_h = matrix_multiply(matrix_build(0, 1.18, 0.20, 20 * gurk.back + 5 * dsin(_t * 75) - 3 * _f, 6 * dsin(_t * 47), 4 * dsin(_t * 61) + 3 * _step, 1, 1, 1), _m);
		part(model_head, _h, 0, 0, 0);
		part(model_jaw, _h, 0, 0.02 - 0.12 * mouths.Gurk, 0.06, -14 * mouths.Gurk, 0, 0);
		part(model_brow, _h, -0.20, 0.475 + 0.05 * max(0, _f), 0.39, 0, 0, -24 * min(0, _f) - 8 * max(0, _f));
		part(model_brow, _h, 0.20, 0.475 + 0.05 * max(0, _f), 0.39, 0, 0, 24 * min(0, _f) + 8 * max(0, _f));
		for (i = -1; i < 2; i += 2) {
			_r = gurk.arms * (i < 0 && coin > 0 && act == "toss" ? 1 : (coin > 0 && act == "toss" ? 0.15 : 1));
			part(model_arm, _m, i * 0.74, 1.02, 0.06, 28 * _step * i + 30 * _r, 0, -i * (14 + 128 * _r + 3 * dsin(_t * 95)));
		}
		if (coin == 2) part(model_coin, _m, 0, 0.66, 0.70, -6, 0, 0, 1.25);
		if (blooms > 0.02) for (i = 0; i < array_length(flowers); i++) {
			_p = flowers[i];
			_r = demo_spring((blooms - _p.late) * 2.6) * _p.size;
			if (blooms <= _p.late || _r < 0.02) continue;
			stage.color("u_tint", _p.color, 0.04);
			part(model_flower, _p.on == 0 ? _h : _m, _p.x, _p.y, _p.z, _p.ax, 0, _p.az, _r);
		}
		// Pip
		stage.set("u_tint", 1, 1, 1, 0);
		_ground = broken || pip.y > 0.01 ? 0 : floor_at(pip.x);
		if (act == "carry" && act_time > 1.05) _ground = floor_at(gurk.x);
		if (act == "carry" && act_time > 0.6 && act_time <= 1.05) _ground = floor_at(pip.x);
		_x = act == "carry" && act_time > 1.05 ? gurk.x : pip.x;
		_step = dsin(pip.walk);
		_m = matrix_multiply(matrix_build(0, 0, 0, -pip.lean, 0, 0, 1.12, 1.12, 1.12), matrix_build(_x, pip.y + pip.hop + _ground + (act == "carry" && act_time > 1.05 ? 0.04 * abs(dsin(gurk.walk)) : 0), pip.z, 0, -pip.face, 0, 1, 1, 1));
		part(model_cape, _m, 0, 0, 0, 0, 0, 2 * _step, 1);
		part(model_leg, _m, -0.085, max(0, _step) * 0.05, 0.10 * _step, 25 * _step);
		part(model_leg, _m, 0.085, max(0, -_step) * 0.05, -0.10 * _step, -25 * _step);
		part(model_tail, _m, 0, 0.16, -0.14, -10 + 6 * dsin(_t * 110), 16 * dsin(_t * 210), 0);
		_h = matrix_multiply(matrix_build(0, 0.54, 0.02, 3 * dsin(_t * 83) - 3 - 10 * (gurk.y > 0.5), 5 * dsin(_t * 53), 3 * dsin(_t * 67), 1, 1, 1), _m);
		part(model_fox, _h, 0, 0, 0);
		if (mouths.Pip > 0.05) part(model_chin, _h, 0, 0.088 - 0.012 * mouths.Pip, 0.225, 0, 0, 0, 0.6 + 0.9 * mouths.Pip);
		if (coin == 1) {
			_p = clamp((act_time - 0.18) / 0.77, 0, 1);
			stage.set("u_tint", 1, 1, 1, 0.15);
			stage.place(lerp(-1.75, 0.85, _p), lerp(0.35, 1.15, _p) + 1.05 * dsin(_p * 180), lerp(0.25, 0.45, _p), _t * 900, 20, 0, 1.25, 1.25, 1.25);
			stage.draw(model_coin);
		}
		for (i = 0; i < array_length(drops); i++) {
			_p = drops[i];
			stage.color("u_tint", _p.color, 0.25);
			stage.place(_p.x, _p.y, _p.z, 0, 0, 0, _p.r, _p.r, _p.r);
			stage.draw(model_bead);
		}
		for (i = 0; i < array_length(plants); i++) {
			_p = plants[i];
			stage.color("u_tint", _p.color, 0);
			stage.place(_p.x, _p.y, _p.z, 0, _p.turn, 1.5 * dsin(_t * 70 + i * 40), _p.size, _p.size, _p.size);
			stage.draw(_p.pine ? model_pine : model_bush);
		}
		stage.set("u_tint", 1, 1, 1, 0);
		stage.place(0, 0, 0, 0, 0, 0, 1, 1, 1);
		stage.job(1);
		stage.draw(model_land);
	};
	static paint = function(_w, _h) {
		static _wide_side = 1.6;
		var _sun = { at: [0, -0.4, -1], to: [-0.50, 0.62, 0.52], size: 9, deep: 34, strong: 1.55, color: #ffe2b0 }, _a = _w / _h, _f = shot, _g = max(0, shot_time), _eye, _look, _zoom, _last = shots.wide;
		stage.begin_shadows(_sun);
		stage.job(0);
		things();
		stage.end_shadows();
		_eye = [_f[0] + 0.10 * dsin(clock * 22), _f[1] + 0.05 * dsin(clock * 31), _f[2] - 0.05 * min(_g, 8)];
		_look = [_f[3], _f[4], _f[5]];
		if (_f == shots.river) {
			// the camera falls after them
			_g = demo_ease(shot_time / 0.95);
			for (var i = 0; i < 3; i++) {
				_eye[i] = lerp(_last[i], _f[i], _g);
				_look[i] = lerp(_last[3 + i], _f[3 + i], _g);
			}
		}
		if (act == "carry" && act_time > 1.2) _look[0] += 1.3 * demo_ease((act_time - 1.2) / 1.9);
		if (act == "aside") _look[0] += 1.0 * demo_ease((act_time - 1.0) / 2);
		if (broken && shot_time < 0.9 && stomped) _eye[1] += 0.07 * dsin(clock * 2600) * exp(-max(0, shot_time + 0.28) * 6);
		_zoom = _f[6] * min(1, 0.42 + 0.58 * _a / _wide_side);
		if (_a < 1 && _f != shots.wide) _zoom *= 1.25;
		stage.begin_picture(_sun, _eye, _look, _zoom, 0.3, 400, _w, _h);
		if (_f == shots.river) stage.set("u_high", 0.42, 0.50, 0.60);
		else stage.set("u_high", 0.27, 0.35, 0.47);
		stage.set("u_far", 0.74, 0.76, 0.78, 0.00035);
		stage.job(2);
		gpu_set_zwriteenable(false);
		stage.place(0, 0, 0, 0, 0, 0, 1, 1, 1);
		stage.draw(model_sky);
		gpu_set_zwriteenable(true);
		stage.job(3);
		stage.draw(model_river);
		stage.job(0);
		things();
		stage.end_picture(0.80, 0.40);
		seen = { eye: _eye, look: _look, zoom: _zoom, w: _w, h: _h };
	};
	/// Where a place of the scene is on the picture
	static spot = function(_p) {
		var _f = stage.unit([seen.look[0] - seen.eye[0], seen.look[1] - seen.eye[1], seen.look[2] - seen.eye[2]]), _r = stage.unit(stage.cross(_f, [0, 1, 0])), _u = stage.cross(_r, _f), _q = [_p[0] - seen.eye[0], _p[1] - seen.eye[1], _p[2] - seen.eye[2]];
		var _deep = max(0.1, dot_product_3d(_q[0], _q[1], _q[2], _f[0], _f[1], _f[2]));
		return [seen.w / 2 + dot_product_3d(_q[0], _q[1], _q[2], _r[0], _r[1], _r[2]) / _deep * seen.zoom * seen.h / 2, seen.h / 2 - dot_product_3d(_q[0], _q[1], _q[2], _u[0], _u[1], _u[2]) / _deep * seen.zoom * seen.h / 2];
	};
	/// The words: a bubble over the one who speaks, and the options as cards below. All sizes are in pixels of the picture
	static words = function(_w, _h, _size, _buttons) {
		var _e = talk.now, i, _n, _pad = _size * 0.8, _x, _y, _bw, _bh, _at, _one, _full, _hs = [], _picked = -1, _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
		if (dark > 0) {
			draw_set_alpha(dark);
			draw_rectangle_colour(0, 0, _w, _h, #060a18, #060a18, #060a18, #060a18, false);
			draw_set_alpha(1);
		}
		if (_e.type == DIALOGUE_LINE) {
			_full = string_width(_e.words) * _size / 44 + _size * 0.5;
			_bw = min(_full, _w * 0.80 - _pad * 2, _size * 21);
			_bh = demo_rich(_e, 0, 0, _bw, _size, -9) + _pad * 1.3;
			_bw += _pad * 2;
			_at = _e.character == "Gurk" ? spot([gurk.x, gurk.y + (broken ? 0 : floor_at(gurk.x)) + 2.02, gurk.z]) : spot([pip.x, pip.y + pip.hop + (broken ? 0 : floor_at(pip.x)) + 1.26, pip.z]);
			_x = clamp(_at[0] - _bw * 0.5, _size, _w - _bw - _size);
			_y = clamp(_at[1] - _bh - _size * 1.1, _size * 0.6, _h * 0.8);
			_at[0] = clamp(_at[0], _x + _size * 2, _x + _bw - _size * 2);
			_one = _e.character == "Gurk" ? #5d8f35 : #e87d2a;
			demo_plate(_x - _size * 0.14, _y - _size * 0.14, _bw + _size * 0.28, _bh + _size * 0.28, _one, 1, _size * 1.7);
			draw_triangle_colour(_at[0] - _size * 0.62, _y + _bh, _at[0] + _size * 0.62, _y + _bh, _at[0], _y + _bh + _size * 1.05, _one, _one, _one, false);
			demo_plate(_x, _y, _bw, _bh, #fffaf0, 1, _size * 1.5);
			draw_triangle_colour(_at[0] - _size * 0.40, _y + _bh - 1, _at[0] + _size * 0.40, _y + _bh - 1, _at[0], _y + _bh + _size * 0.72, #fffaf0, #fffaf0, #fffaf0, false);
			demo_rich(_e, _x + _pad, _y + _pad * 0.62, _bw - _pad * 2, _size, talk.shown, #2a2430, true);
			return;
		}
		if (_e.type == DIALOGUE_OPTIONS) {
			_n = array_length(_e.options);
			var _tall = _w < _h * 0.95, _gap = _size * 0.7;
			_bw = _tall ? _w - _size * 3 : min((_w - _size * 4 - _gap * (_n - 1)) / _n, _size * 13);
			_bh = _size * 2.5;
			for (i = 0; i < _n; i++) {
				_x = _tall ? _size * 1.5 : _w / 2 + (i - _n / 2) * (_bw + _gap) + _gap / 2;
				_y = _tall ? _h - _size * 1.5 - (_n - i) * (_bh + _gap * 0.6) : _h - _bh - _size * 2.2;
				_one = i == talk.marked;
				if (_one) { _y -= _size * 0.25; demo_plate(_x - _size * 0.18, _y - _size * 0.18, _bw + _size * 0.36, _bh + _size * 0.36, #ffd479, 1, _size * 1.3); }
				if (_buttons && _mx >= _x && _mx < _x + _bw && _my >= _y && _my < _y + _bh) {
					if (obj_demo.mouse_moved) talk.marked = i;
					if (obj_demo.clicked && _e.options[i].available) { obj_demo.clicked = false; _picked = i; }
				}
				demo_plate(_x, _y, _bw, _bh, _one ? #b8651b : #1a2a3b, 0.96, _size * 1.1);
				_full = min(_size, (_bw - _size) * 44 / max(1, string_width(_e.options[i].words)));
				demo_text(_x + (_bw - string_width(_e.options[i].words) * _full / 44) / 2, _y + (_bh - _full * 56 / 44) / 2, _e.options[i].words, _w * 2, _full, _e.options[i].available ? c_white : #71808e);
			}
			if (_picked >= 0) talk.pick(_picked);
			return;
		}
		if (talk.over) talk.draw(_w / 2 - _size * 10, _h - _size, _size * 20, _size);
	};
	/// The picture with the words on it, for the film
	static film_picture = function(_w, _h) {
		paint(_w, _h);
		surface_set_target(stage.picture);
		gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_one);
		words(_w, _h, _h * 0.042, false);
		gpu_set_blendmode(bm_normal);
		surface_reset_target();
		return stage.picture;
	};
	static draw = function(_x, _y, _w, _h, _size) {
		var _gw = display_get_gui_width(), _gh = display_get_gui_height(), _k = os_type == os_android || os_type == os_ios || os_browser != browser_not_a_browser ? 0.75 : 1.5;
		paint(max(16, round(_gw * _k)), max(16, round(_gh * _k)));
		gpu_set_texfilter(true);
		gpu_set_blendenable(false);
		draw_surface_stretched(stage.picture, 0, 0, _gw, _gh);
		gpu_set_blendenable(true);
		seen.w = _gw;
		seen.h = _gh;
		words(_gw, _gh, _size * 1.15, true);
	};
	static finish = function() {
		var _all = [model_body, model_head, model_jaw, model_brow, model_arm, model_flower, model_cape, model_fox, model_chin, model_tail, model_leg, model_coin, model_plank, model_rope, model_post, model_bead, model_pine, model_bush, model_land, model_river, model_sky];
		for (var i = 0; i < array_length(_all); i++) vertex_delete_buffer(_all[i]);
		stage.free();
	};
	seen = undefined;
	var _seed = random_get_seed();
	random_set_seed(4);
	make_models();
	random_set_seed(_seed);
	again();
}

// ------------------------------------------------------------------ film clips: GMDIALOGUE_SHOW=joke, coin, run, two, aurora, ember or hush

function demo_reel_start() {
	with (obj_demo) {
		window_set_size(1280, 720);
		display_set_gui_size(1280, 720);
		film = -1;
		reel_pages = [];
		var _n = reel.name, _p, i;
		if (_n == "two") reel_pages = [new DemoBridge(0, 1), new DemoBridge(2, 2)];
		else if (_n == "joke" || _n == "coin" || _n == "run") reel_pages = [new DemoBridge(_n == "joke" ? 0 : (_n == "coin" ? 1 : 2))];
		else reel_pages = [new DemoTea()];
		for (i = 0; i < array_length(reel_pages); i++) {
			_p = reel_pages[i];
			if (_n == "aurora" || _n == "ember" || _n == "hush") {
				_p.script = false;
				dialogue_set(_p.talk.story, "$cups", 1);
				_p.talk.start(_n == "aurora" ? "Aurora" : (_n == "ember" ? "Ember" : "Hush"));
			} else {
				_p.talk.start("Choice");
				_p.talk.next();
			}
			_p.talk.auto = 0.55;
		}
		var _lengths = { joke: 720, coin: 660, run: 660, two: 660, aurora: 660, ember: 600, hush: 600 };
		reel_length = _lengths[$ _n];
		page = reel_pages[0];
	}
}

/// The film's picture: one page, or two beside each other
function demo_reel_draw() {
	with (obj_demo) {
		var _w = 3840, _h = 2160, i;
		if (!surface_exists(reel_canvas)) reel_canvas = surface_create(_w, _h);
		if (reel.name == "two") {
			for (i = 0; i < 2; i++) {
				var _s = reel_pages[i].film_picture(_w / 2 - 12, _h);
				surface_set_target(reel_canvas);
				if (i == 0) draw_clear(#fffaf0);
				gpu_set_blendenable(false);
				draw_surface(_s, i * (_w / 2 + 12), 0);
				gpu_set_blendenable(true);
				surface_reset_target();
			}
			reel.keep(reel_canvas);
		} else if (is_instanceof(page, DemoBridge)) reel.keep(page.film_picture(_w, _h));
		else {
			// the tea stall is one large shader: half as many pixels are enough for it
			_w = 2880;
			_h = 1620;
			page.sharp = 2;
			page.paint(_w, _h);
			surface_set_target(page.picture);
			gpu_set_blendmode_ext_sepalpha(bm_src_alpha, bm_inv_src_alpha, bm_one, bm_one);
			page.talk.draw(_w * 0.2, _h * 0.96, _w * 0.6, _h * 0.036);
			gpu_set_blendmode(bm_normal);
			surface_reset_target();
			reel.keep(page.picture);
		}
		if (reel.nr >= reel_length) reel.finish();
	}
}
