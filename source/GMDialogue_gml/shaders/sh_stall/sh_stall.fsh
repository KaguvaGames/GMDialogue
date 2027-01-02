// The tea stall of the showcase: everything in the picture is worked out here, there are no models or pictures.
#ifdef GL_ES
precision highp float; // phones start with half precision, which ends at 65504
#endif
// phones and browsers take the cheaper way. Windows defines GL_ES too, so it is left out by name
#if defined(GL_ES) && !defined(_YY_HLSL11_)
#define PHONE
#endif
varying vec2 v_uv;
uniform vec2 u_size;      // of the picture
uniform vec4 u_clock;     // time, snow's own clock, eyes of the keeper, eyes of the guest (1 open)
uniform vec3 u_from;      // camera
uniform vec3 u_at;
uniform float u_zoom;
uniform vec4 u_keeper;    // mood -1..1, mouth 0..1, head turn, lean
uniform vec4 u_guest;     // mood, mouth, head turn, nod
uniform vec4 u_pot;       // where the kettle is, and how far it is tipped
uniform vec4 u_tea;       // colour, how full the cup is
uniform vec4 u_air;       // northern lights, warmth of the lanterns, fireflies, coins on the counter

const float PI = 3.14159265;

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float grain2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return grain2(p) * 0.55 + grain2(p * 2.1 + 7.3) * 0.28 + grain2(p * 4.3 + 1.7) * 0.17; }
vec2 turn(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
float box3(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}
float egg(vec3 p, vec3 r) {
	float k = length(p / r);
	float m = length(p / (r * r));
	return k * (k - 1.0) / max(m, 0.0001);
}
float stick(vec3 p, vec3 a, vec3 b, float r) {
	vec3 q = p - a;
	vec3 d = b - a;
	return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r;
}
float can(vec3 p, float h, float r, float e) {
	vec2 q = vec2(length(p.xz) - r + e, abs(p.y) - h + e);
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - e;
}
float melt(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}
vec2 near2(vec2 a, vec2 b) { return a.x < b.x ? a : b; }

float ground(vec2 p) { return 0.10 * sin(p.x * 0.9 + 1.0) * cos(p.y * 0.8) + 0.05 * sin(p.x * 2.3 + p.y * 1.7) + 0.16 * smoothstep(2.5, 7.0, length(p)); }

// what is at a point: how far to the nearest thing, and which. 1 snow 2 wood 3 dark wood 4 lantern glass 5 metal 6 jars 7 cup 8 tea 9 tree
// 10 bear 11 bear's snout 12 eyes 13 nose 14 scarf 15 apron 16 fox 17 fox white 18 cloak 19 coin 20 cloth 21 mouth 22 brow
vec2 keeper(vec3 p) {
	p -= vec3(-0.25, 0.0, -0.95);
	float bound = length(p - vec3(0.0, 1.45, 0.1)) - 1.25;
	if (bound > 0.35) return vec2(bound, 10.0);
	float lean = u_keeper.w * smoothstep(0.6, 2.0, p.y);
	p.z -= lean * 0.35;
	float breath = 0.012 * sin(u_clock.x * 1.7);
	vec2 r = vec2(egg(p - vec3(0.0, 1.12, 0.0), vec3(0.60 + breath, 0.74, 0.50 + breath)), 10.0);
	// arms: the right one holds the kettle, the left one rests on the counter
	vec3 hold = u_pot.xyz - vec3(-0.25, 0.0, -0.95) + vec3(-0.02, 0.27, -0.10);
	hold.z -= lean * 0.3;
	vec3 elbow = mix(vec3(-0.50, 1.45, 0.05), hold, 0.5) + vec3(-0.17, -0.12, 0.0);
#ifdef PHONE
	if (p.y > 1.95) r.x = min(r.x, p.y - 1.70);
	else {
#endif
	float arm = min(stick(p, vec3(-0.44, 1.52, 0.02), elbow, 0.155), stick(p, elbow, hold, 0.135));
	arm = min(arm, length(p - hold) - 0.155);
	arm = min(arm, min(stick(p, vec3(0.44, 1.50, 0.02), vec3(0.66, 1.22, 0.25), 0.155), stick(p, vec3(0.66, 1.22, 0.25), vec3(0.42, 1.17, 0.68), 0.13)));
	arm = min(arm, length(p - vec3(0.40, 1.18, 0.72)) - 0.15);
	r.x = melt(r.x, arm, 0.10);
	float apron = max(egg(p - vec3(0.0, 1.06, 0.03), vec3(0.62, 0.70, 0.52)), max(p.y - 1.42, 0.06 - p.z));
	r = near2(r, vec2(apron, 15.0));
#ifdef PHONE
	}
#endif
	// head
	vec3 h = p - vec3(0.0, 2.02, 0.10);
#ifdef PHONE
	float near = length(h) - 0.66;
	if (near > 0.22) r = near2(r, vec2(near, 10.0));
	else {
#endif
	h.xz = turn(h.xz, u_keeper.z);
	h.yz = turn(h.yz, -0.10 * u_keeper.w - 0.05 * u_keeper.x);
	float head = egg(h, vec3(0.47, 0.42, 0.42));
	vec3 e = vec3(abs(h.x) - 0.33, h.y - 0.33, h.z + 0.04);
	float ear = max(length(e) - 0.155, -(length(e - vec3(0.0, 0.02, 0.13)) - 0.10));
	head = melt(head, ear, 0.06);
	r = near2(r, vec2(head, 10.0));
	float snout = egg(h - vec3(0.0, -0.11, 0.36), vec3(0.205, 0.155, 0.17));
	r = near2(r, vec2(snout, 11.0));
	float open = u_keeper.y;
	vec3 m = h - vec3(0.0, -0.185 + 0.10 * h.x * h.x * 20.0 * u_keeper.x * 0.35, 0.49);
	r = near2(r, vec2(egg(m, vec3(0.085, 0.012 + 0.05 * open, 0.05)), 21.0));
	r = near2(r, vec2(egg(h - vec3(0.0, -0.035, 0.53), vec3(0.075, 0.05, 0.045)), 13.0));
	vec3 i = vec3(abs(h.x) - 0.17, h.y - 0.065, h.z - 0.375);
	r = near2(r, vec2(egg(i, vec3(0.055, 0.006 + 0.060 * u_clock.z, 0.04)), 12.0));
	vec3 b = vec3(abs(h.x) - 0.175, h.y - 0.185 - 0.03 * max(u_keeper.x, 0.0), h.z - 0.37);
	b.xy = turn(b.xy, 0.15 + 0.45 * min(u_keeper.x, 0.0) * -1.0 - 0.35 * max(u_keeper.x, 0.0));
	r = near2(r, vec2(box3(b, vec3(0.075, 0.017, 0.03), 0.015), 22.0));
#ifdef PHONE
	}
#endif
	// scarf
	vec3 s = p - vec3(0.0, 1.66, 0.06);
	s.y += 0.10 * s.z;
	float ring = length(vec2(length(s.xz * vec2(1.0, 1.1)) - 0.34, s.y * 0.8)) - 0.105;
	ring = min(ring, box3(turn(s.xy, 0.15).xyx * vec3(1.0, 1.0, 0.0) + vec3(-0.20, 0.27, s.z - 0.43), vec3(0.085, 0.24, 0.035), 0.03));
	r = near2(r, vec2(ring, 14.0));
	return r;
}

vec2 guest(vec3 p) {
	p -= vec3(0.95, 0.0, 1.20);
	float bound = length(p - vec3(0.0, 1.0, 0.0)) - 1.15;
	if (bound > 0.35) return vec2(bound, 18.0);
	p.xz = turn(p.xz, PI + 0.55);      // looks at the stall, a little to the camera
	float w = length(p.xz);
	float cloak = max((w - 0.52 + 0.30 * p.y - 0.018 * sin(atan(p.x, p.z) * 9.0)) * 0.90, max(p.y - 1.28, 0.02 - p.y));
	cloak = melt(cloak, egg(p - vec3(0.0, 1.20, 0.0), vec3(0.24, 0.17, 0.21)), 0.12);
	vec2 r = vec2(cloak, 18.0);
	vec3 t = p - vec3(0.10, 0.34, -0.50);
	t.yz = turn(t.yz, 0.7);
	r = near2(r, vec2(egg(t, vec3(0.13, 0.13, 0.40)), t.z < -0.20 ? 17.0 : 16.0));
	vec3 h = p - vec3(0.0, 1.52, 0.04);
#ifdef PHONE
	float near = length(h) - 0.50;
	if (near > 0.2) r = near2(r, vec2(near, 16.0));
	else {
#endif
	h.xz = turn(h.xz, u_guest.z);
	h.yz = turn(h.yz, u_guest.w);
	float head = egg(h, vec3(0.285, 0.255, 0.255));
	head = melt(head, stick(h, vec3(0.0, -0.05, 0.10), vec3(0.0, -0.09, 0.34), 0.075), 0.16);
	vec3 e = vec3(abs(h.x) - 0.17, h.y - 0.17, h.z + 0.02);
	e.xy = turn(e.xy, 0.22);
	float ear = max(length(vec2(e.x, e.z * 1.5)) - 0.115 * (1.0 - e.y / 0.30), max(-e.y - 0.05, e.y - 0.29)) * 0.75;
	head = min(head, ear);
	float inner = ear < 0.01 && e.z > 0.005 && length(vec2(e.x * 1.6, 0.0)) < 0.085 * (1.0 - e.y / 0.30) && e.y > 0.0 ? 1.0 : 0.0;
	float white = inner > 0.5 ? 22.0 : (h.y < -0.055 + 0.25 * abs(h.x) || (abs(h.x) > 0.16 && h.y < 0.0)) ? 17.0 : 16.0;
	r = near2(r, vec2(head, white));
	r = near2(r, vec2(length(h - vec3(0.0, -0.065, 0.415)) - 0.038, 13.0));
	vec3 i = vec3(abs(h.x) - 0.120, h.y - 0.030, h.z - 0.215);
	r = near2(r, vec2(egg(i, vec3(0.046, 0.005 + 0.052 * u_clock.w, 0.036)), 12.0));
	vec3 b = vec3(abs(h.x) - 0.125, h.y - 0.125 - 0.02 * max(u_guest.x, 0.0), h.z - 0.205);
	b.xy = turn(b.xy, 0.25 - 0.45 * min(u_guest.x, 0.0) - 0.35 * max(u_guest.x, 0.0));
	r = near2(r, vec2(box3(b, vec3(0.042, 0.010, 0.02), 0.009), 22.0));
	r = near2(r, vec2(egg(h - vec3(0.0, -0.150, 0.31), vec3(0.045, 0.008 + 0.035 * u_guest.y, 0.06)), 21.0));
#ifdef PHONE
	}
#endif
	vec3 s = p - vec3(0.0, 1.27, 0.02);
	r = near2(r, vec2(length(vec2(length(s.xz) - 0.185, s.y * 0.9)) - 0.068, 20.0));
	return r;
}

vec2 stall(vec3 p) {
	vec2 r = vec2(box3(p - vec3(0.0, 0.52, 0.0), vec3(1.72, 0.52, 0.30), 0.02), 2.0);
	r = near2(r, vec2(box3(p - vec3(0.0, 1.06, 0.04), vec3(1.88, 0.045, 0.44), 0.02), 3.0));
	vec3 q = vec3(abs(p.x), p.y, p.z);
	r = near2(r, vec2(min(box3(q - vec3(1.80, 1.45, 0.05), vec3(0.065, 1.45, 0.065), 0.015), box3(q - vec3(1.80, 1.35, -1.95), vec3(0.065, 1.35, 0.065), 0.015)), 3.0));
#ifdef PHONE
	if (p.z > -1.30) r = near2(r, vec2(p.z + 1.66, 3.0));
	else {
#endif
	// the back wall with shelves and jars
	r = near2(r, vec2(box3(p - vec3(0.0, 1.35, -2.02), vec3(1.80, 1.35, 0.04), 0.01), 2.0));
	float shelf = box3(vec3(p.x, abs(p.y - 1.85) - 0.32, p.z + 1.86), vec3(1.55, 0.022, 0.15), 0.01);
	r = near2(r, vec2(shelf, 3.0));
	vec3 j = p - vec3(0.0, 1.85, -1.84);
	float up = step(0.0, j.y);
	float cell = clamp(floor(j.x / 0.30 + 0.5), -4.0, 4.0);
	j.x -= cell * 0.30;
	j.y = j.y - (up > 0.5 ? 0.32 : -0.32) - 0.022;
	float size = 0.085 + 0.03 * fract(sin(cell * 12.9 + up * 4.7) * 43.7);
	r = near2(r, vec2(can(j - vec3(0.0, size * 1.25, 0.0), size * 1.25, size, 0.025), 6.0));
#ifdef PHONE
	}
#endif
#ifdef PHONE
	if (p.y < 2.0) return near2(r, vec2(2.28 - p.y, 3.0));
#endif
	// the roof and the snow on it
	vec3 f = p - vec3(0.0, 2.98, -0.88);
	f.yz = turn(f.yz, -0.16);
	r = near2(r, vec2(box3(f, vec3(2.12, 0.05, 1.55), 0.02), 3.0));
	float lumps = 0.035 * sin(f.x * 3.1 + 1.0) * sin(f.z * 2.7);
	r = near2(r, vec2((box3(f - vec3(0.0, 0.17 + lumps, 0.0), vec3(2.14, 0.13, 1.57), 0.12)) * 0.9, 1.0));
	// a cloth in front, under the edge of the roof
	vec3 c = p - vec3(0.0, 2.52, 0.70);
	float wave = 0.03 * sin(c.x * 5.0 + u_clock.x * 1.3) * (0.3 - c.y);
	float hem = -0.17 - 0.05 * abs(sin(c.x * 3.7));
	r = near2(r, vec2(max(box3(c - vec3(0.0, 0.0, wave), vec3(1.95, 0.22, 0.012), 0.01), hem - c.y) * 0.85, 20.0));
	return r;
}

vec2 things(vec3 p) {
	// lanterns
	vec3 l = vec3(abs(p.x) - 1.28, p.y - 2.02, p.z - 0.72);
#ifdef PHONE
	float by = length(l - vec3(0.0, 0.12, 0.0)) - 0.36;
	vec2 r = vec2(by, 5.0);
	if (by < 0.2) {
#endif
	l.xy = turn(l.xy, 0.05 * sin(u_clock.x * 1.1 + sign(p.x)));
#ifdef PHONE
	r = vec2(can(l, 0.15, 0.115, 0.05), 4.0);
#else
	vec2 r = vec2(can(l, 0.15, 0.115, 0.05), 4.0);
#endif
	r = near2(r, vec2(min(can(vec3(l.x, abs(l.y) - 0.17, l.z), 0.022, 0.10, 0.01), stick(l, vec3(0.0, 0.17, 0.0), vec3(0.0, 0.42, 0.0), 0.008)), 5.0));
#ifdef PHONE
	}
	float on = box3(p - vec3(0.35, 1.36, 0.1), vec3(1.25, 0.42, 0.45), 0.0);
	if (on > 0.2) return near2(r, vec2(on, 5.0));
#endif
	// the kettle
	vec3 k = p - u_pot.xyz;
#ifdef PHONE
	by = length(k) - 0.36;
	if (by > 0.2) r = near2(r, vec2(by, 5.0));
	else {
#endif
	k.xy = turn(k.xy, u_pot.w);
	float kettle = egg(k, vec3(0.185, 0.145, 0.185));
	kettle = max(kettle, -k.y - 0.11);
	kettle = min(kettle, stick(k, vec3(0.14, -0.01, 0.0), vec3(0.29, 0.10, 0.0), 0.028));
	kettle = min(kettle, max(abs(length(k.xy - vec2(0.0, 0.10)) - 0.155) - 0.012, max(abs(k.z) - 0.014, -k.y + 0.08)));
	kettle = min(kettle, length(k - vec3(0.0, 0.155, 0.0)) - 0.03);
	r = near2(r, vec2(kettle, 5.0));
#ifdef PHONE
	}
#endif
	// the cup
	vec3 c = p - vec3(0.52, 1.105, 0.16);
	float w = length(c.xz);
	float cup = max(abs(w - 0.075 - 0.18 * c.y) - 0.009, abs(c.y - 0.065) - 0.065);
	cup = min(cup, max(w - 0.07, abs(c.y - 0.006) - 0.008));
	r = near2(r, vec2(cup * 0.9, 7.0));
	r = near2(r, vec2(max(w - 0.068 - 0.18 * c.y, abs(c.y - 0.012 - 0.045 * u_tea.w) - 0.045 * u_tea.w - 0.001), 8.0));
	// the tea on its way down
	if (u_pot.w > 0.55) {
		vec2 spout = u_pot.xy + turn(vec2(0.29, 0.10), -u_pot.w);
		r = near2(r, vec2(stick(p, vec3(spout, u_pot.z), vec3(0.52, 1.14, 0.16), 0.010), 8.0));
	}
	// coins
	vec3 o = p - vec3(0.86, 1.113, 0.22);
	float n = u_air.w;
	if (n > 0.5) {
		float pile = can(o - vec3(0.0, 0.009 * n, 0.0), 0.009 * n, 0.045, 0.004);
		if (n > 2.5) pile = min(pile, can(o - vec3(0.11, 0.009, 0.05), 0.009, 0.045, 0.004));
		r = near2(r, vec2(pile, 19.0));
	}
	return r;
}

float tree(vec3 p, float s) {
	p /= s;
#ifdef PHONE
	// phones: from some way off, the can around it will do
	float off = max(length(p.xz) - 1.25, p.y - 3.8);
	if (off > 0.35) return off * s;
#endif
	float layer = clamp(floor(p.y / 0.75), 0.0, 3.0);
	float y = p.y - layer * 0.75;
	float w = (1.15 - layer * 0.24) * (1.0 - y * 0.85);
	float d = (length(p.xz) - w + 0.05 * sin(atan(p.x, p.z) * 7.0 + layer * 2.0)) * 0.60;
	d = max(d, p.y - 3.75);
	d = max(d, 0.25 - p.y);
	return min(d, max(length(p.xz) - 0.13, p.y - 0.5)) * s;
}

vec2 map(vec3 p) {
#ifdef PHONE
	vec2 r = vec2((p.y - (p.y > 0.95 ? 0.31 : ground(p.xz))) * 0.9, 1.0);
#else
	vec2 r = vec2((p.y - ground(p.xz)) * 0.9, 1.0);
#endif
	float far = box3(p - vec3(0.0, 1.6, -0.75), vec3(2.2, 1.75, 1.75), 0.0);
	if (far > 0.3) r = near2(r, vec2(far, 3.0));
	else {
		r = near2(r, stall(p));
		r = near2(r, things(p));
		r = near2(r, keeper(p));
	}
	r = near2(r, guest(p));
	vec3 t = vec3(abs(p.x + 0.4), p.y, p.z);
#ifdef PHONE
	// nothing but the nearest tree can matter in the stall
	float off = length(t.xz - vec2(4.0, -3.2)) - 1.3;
	if (far < 0.3 && off > 0.3) return near2(r, vec2(min(off, 1.5), 9.0));
#endif
	float trees = min(tree(t - vec3(4.0, 0.0, -3.2), 1.0), tree(t - vec3(6.2, 0.1, -5.6), 1.35));
	trees = min(trees, tree(t - vec3(2.5, 0.1, -6.6), 1.2));
	trees = min(trees, tree(t - vec3(7.6, 0.1, -1.6), 1.1));
	r = near2(r, vec2(trees, 9.0));
	return r;
}

vec3 sky(vec3 d) {
	vec3 c = mix(vec3(0.030, 0.050, 0.115), vec3(0.004, 0.008, 0.030), clamp(d.y * 1.6, 0.0, 1.0));
	vec2 q = vec2(atan(d.x, -d.z), d.y);
	// stars
	vec2 s = q * 46.0;
	float star = hash1(floor(s));
	vec2 o = fract(s) - 0.5 - (vec2(hash1(floor(s) + 3.0), hash1(floor(s) + 9.0)) - 0.5) * 0.7;
	c += vec3(0.8, 0.9, 1.0) * smoothstep(0.09, 0.0, length(o)) * step(0.80, star) * (0.5 + 0.5 * sin(u_clock.x * 2.0 + star * 90.0)) * smoothstep(0.05, 0.3, d.y);
	// the moon
	vec3 moon = normalize(vec3(0.42, 0.46, -0.78));
	float m = dot(d, moon);
	c += vec3(0.95, 0.93, 0.82) * smoothstep(0.9983, 0.9987, m) * (0.80 + 0.2 * grain2(q * 40.0));
	c += vec3(0.20, 0.26, 0.40) * pow(max(m, 0.0), 60.0) * 0.55;
	// northern lights
	if (u_air.x > 0.01) {
		float bend = 0.30 + 0.10 * sin(q.x * 2.3 + u_clock.x * 0.12) + 0.05 * sin(q.x * 5.1 - u_clock.x * 0.21);
		float h = q.y - bend;
		float rays = 0.45 + 0.55 * grain2(vec2(q.x * 22.0 + u_clock.x * 0.35, u_clock.x * 0.18));
		float band = smoothstep(-0.025, 0.02, h) * exp(-max(h, 0.0) * 6.5) * rays;
		float bend2 = bend + 0.20 + 0.05 * sin(q.x * 3.7 + 2.0);
		float h2 = q.y - bend2;
		float band2 = smoothstep(-0.02, 0.02, h2) * exp(-max(h2, 0.0) * 8.0) * (0.4 + 0.6 * grain2(vec2(q.x * 17.0 - u_clock.x * 0.3, 4.0)));
		c += u_air.x * (mix(vec3(0.10, 0.95, 0.50), vec3(0.45, 0.25, 0.95), clamp(h * 3.2, 0.0, 1.0)) * band * 0.75 + vec3(0.12, 0.65, 0.80) * band2 * 0.45);
	}
	// mountains
	float ridge = 0.10 + 0.13 * fbm(vec2(q.x * 2.6 + 3.0, 0.0)) + 0.03 * grain2(vec2(q.x * 17.0, 2.0));
	float low = 0.02 + 0.13 * fbm(vec2(q.x * 3.3 + 11.0, 5.0));
	float slope = grain2(vec2(q.x * 30.0 + q.y * 46.0, q.y * 9.0)) * 0.6 + grain2(vec2(q.x * 38.0 - q.y * 52.0, 4.0 + q.y * 13.0)) * 0.4;
	float snowy = smoothstep(0.42, 0.60, slope + (d.y - ridge) * 3.0 + 0.16);
	if (d.y < ridge) c = mix(vec3(0.022, 0.036, 0.080), vec3(0.115, 0.155, 0.255), snowy) + u_air.x * vec3(0.0, 0.035, 0.03);
	if (d.y < low) c = mix(vec3(0.012, 0.022, 0.052), vec3(0.050, 0.075, 0.140), snowy * 0.6);
	return c;
}

vec3 paint(float id, vec3 p, vec3 n) {
	if (id < 1.5) return vec3(0.80, 0.86, 0.96);
	if (id < 3.5) {
		vec2 g = abs(n.y) > 0.6 ? p.xz : (abs(n.x) > 0.6 ? p.zy : vec2(p.x, p.y));
		float plank = floor(g.y / 0.17);
		float line = smoothstep(0.0, 0.06, abs(fract(g.y / 0.17) - 0.5) * -1.0 + 0.5);
		float grain = fbm(vec2(g.x * 2.2 + plank * 5.0, g.y * 34.0));
		vec3 w = mix(vec3(0.27, 0.135, 0.062), vec3(0.42, 0.235, 0.115), grain) * (0.8 + 0.35 * hash1(vec2(plank, 3.0)));
		return (id < 2.5 ? w : w * vec3(0.72, 0.66, 0.62)) * (0.45 + 0.55 * line);
	}
	if (id < 4.5) return vec3(1.0, 0.75, 0.40);
	if (id < 5.5) return vec3(0.42, 0.30, 0.17);
	if (id < 6.5) {
		float c = floor(p.x / 0.30 + 0.5) + (p.y > 1.85 ? 5.0 : 0.0);
		vec3 j = 0.5 + 0.5 * cos(c * 2.4 + vec3(0.0, 2.1, 4.2));
		return mix(vec3(0.38, 0.30, 0.22), j, 0.45) * 0.55;
	}
	if (id < 7.5) return mix(vec3(0.86, 0.84, 0.78), vec3(0.15, 0.30, 0.55), smoothstep(0.012, 0.006, abs(p.y - 1.195)));
	if (id < 8.5) return u_tea.rgb;
	if (id < 9.5) return mix(vec3(0.030, 0.085, 0.070), vec3(0.72, 0.80, 0.92), smoothstep(0.10, 0.42, n.y + 0.35 * (grain2(p.xz * 5.0 + p.y * 3.0) - 0.5)));
	if (id < 10.5) return vec3(0.33, 0.185, 0.095) * (0.82 + 0.3 * grain2(p.xy * 34.0));
	if (id < 11.5) return vec3(0.68, 0.50, 0.33);
	if (id < 12.5) return vec3(0.012, 0.010, 0.012);
	if (id < 13.5) return vec3(0.025, 0.018, 0.018);
	if (id < 14.5) return mix(vec3(0.62, 0.07, 0.05), vec3(0.80, 0.68, 0.50), step(0.72, fract(atan(p.x + 0.25, p.z + 0.90) * 2.6 + p.y * 1.2)));
	if (id < 15.5) return vec3(0.60, 0.53, 0.40) * (0.93 + 0.12 * step(0.5, fract(p.x * 9.0)));
	if (id < 16.5) return vec3(0.80, 0.29, 0.065) * (0.88 + 0.22 * grain2(p.xy * 40.0));
	if (id < 17.5) return vec3(0.88, 0.81, 0.70);
	if (id < 18.5) return mix(vec3(0.055, 0.18, 0.22), vec3(0.55, 0.42, 0.16), smoothstep(0.035, 0.02, abs(p.y - 0.15)));
	if (id < 19.5) return vec3(0.95, 0.66, 0.18);
	if (id < 20.5) return p.z > 0.85 ? vec3(0.72, 0.50, 0.12) : mix(vec3(0.50, 0.055, 0.045), vec3(0.78, 0.64, 0.45), step(0.5, fract(p.x * 1.28 + 0.25)));
	if (id < 21.5) return vec3(0.16, 0.03, 0.03);
	return vec3(0.10, 0.05, 0.025);
}

void main() {
	vec2 uv = (v_uv * u_size - 0.5 * u_size) / u_size.y;
	uv.y = -uv.y;
	vec3 fw = normalize(u_at - u_from);
	vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(rt, fw);
	vec3 rd = normalize(uv.x * rt + uv.y * up + u_zoom * fw);
	vec3 l1 = vec3(-1.28, 2.02, 0.78);
	vec3 l2 = vec3(1.28, 2.02, 0.78);
	vec3 moon = normalize(vec3(0.42, 0.62, 0.30));

#ifdef PHONE
	const float FINE = 0.0016, MOST = 76.0, SHADE = 8.0, LEAP = 0.05, ROUGH = 0.02; // phones: fewer and longer steps
#else
	const float FINE = 0.0008, MOST = 118.0, SHADE = 20.0, LEAP = 0.035, ROUGH = 0.0;
#endif
	// one loop asks for the distance once a round. job: 0 along the view, 1-4 the slope, 5 6 7 shadows of the lanterns and the moon, 8 corners
	float t = 0.0;
	float id = 0.0;
	float job = 0.0;
	float s = 0.0;
	float far = 0.0;
	vec3 p = u_from;
	vec3 hit = vec3(0.0);
	vec3 n = vec3(0.0);
	vec3 start = vec3(0.0);
	vec3 way = rd;
	float sh1 = 1.0;
	float sh2 = 1.0;
	float sh3 = 1.0;
	float ao = 0.0;
	float glow = 0.0;
	float steps = 0.0;
	for (int i = 0; i < 190; i++) {
		vec2 d = map(p);
		if (job < 0.5) {
			if (d.x < FINE * (1.0 + t) || (steps > MOST - 13.0 && d.x < 0.02 + ROUGH * t)) {
				hit = p;
				id = d.y;
				job = 1.0;
				p = hit + vec3(1.0, -1.0, -1.0) * 0.0009;
			} else {
				t += d.x;
				steps += 1.0;
				if (t > 26.0 || steps > MOST) break;
				p = u_from + rd * t;
			}
		} else if (job < 4.5) {
			vec3 e = job < 1.5 ? vec3(1.0, -1.0, -1.0) : (job < 2.5 ? vec3(-1.0, -1.0, 1.0) : (job < 3.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0)));
			n += e * d.x;
			job += 1.0;
			e = job < 2.5 ? vec3(-1.0, -1.0, 1.0) : (job < 3.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0));
			p = hit + e * 0.0009;
			if (job > 4.5) {
				n = normalize(n);
				start = hit + n * 0.012;
				way = l1 - start;
				far = length(way) - 0.42;
				way = normalize(way);
				s = 0.03;
				steps = 0.0;
#ifdef PHONE
				// phones: no shadow is looked for where the light doesn't reach anyway
				if (dot(n, way) < -0.26) {
					job = 6.0;
					way = l2 - start;
					far = length(way) - 0.42;
					way = normalize(way);
				}
#endif
				p = start + way * s;
			}
		} else if (job < 7.5) {
			float k = job < 6.5 ? 9.0 : 14.0;
			float v = clamp(0.5 + 0.5 * k * d.x / s, 0.0, 1.0);
			if (job < 5.5) sh1 = min(sh1, v);
			else if (job < 6.5) sh2 = min(sh2, v);
			else sh3 = min(sh3, v);
#ifdef PHONE
			s += clamp(d.x, LEAP + 0.16 * s, 0.6);
#else
			s += clamp(d.x, LEAP, 0.6);
#endif
			steps += 1.0;
			if (s > far || v < 0.01 || steps > SHADE) {
				job += 1.0;
				steps = 0.0;
				s = 0.03;
				if (job < 6.5) {
					way = l2 - start;
					far = length(way) - 0.42;
					way = normalize(way);
				}
#ifdef PHONE
				if (job < 6.5 && dot(n, way) < -0.26) job = 7.0;
				if (job > 6.5 && job < 7.5 && dot(n, moon) < 0.0) job = 8.0;
				if (job > 6.5 && job < 7.5 && abs(hit.x) < 1.6 && abs(hit.y - 1.9) < 0.75 && abs(hit.z + 1.0) < 1.0) { job = 8.0; sh3 = 0.0; } // under the roof
#endif
				if (job < 6.5) {
				} else if (job < 7.5) {
					way = moon;
					far = 7.0;
				} else {
					way = n;
					s = 0.05;
				}
			}
			p = start + way * s;
		} else {
			ao += clamp(d.x / s, 0.0, 1.0) * 0.34;
			steps += 1.0;
			if (steps > 2.5) break;
			s *= 2.3;
			p = hit + n * s;
		}
	}

	vec3 col = sky(rd);
	float warm = u_air.y;
	vec3 lamp = mix(vec3(1.0, 0.56, 0.22), vec3(1.0, 0.36, 0.10), clamp(warm - 1.0, 0.0, 1.0)) * (2.2 * warm) * (0.96 + 0.04 * sin(u_clock.x * 9.0) * sin(u_clock.x * 5.3));
	if (job > 0.5) {
		vec3 base = paint(id, hit, n);
		sh1 = smoothstep(0.35, 1.0, sh1);
		sh2 = smoothstep(0.35, 1.0, sh2);
		sh3 = smoothstep(0.35, 1.0, sh3);
		vec3 a = l1 - hit;
		vec3 b = l2 - hit;
		float da = dot(a, a);
		float db = dot(b, b);
		a /= sqrt(da);
		b /= sqrt(db);
		float fur = (id > 9.5 && id < 11.5) || (id > 15.5 && id < 18.5) ? 0.25 : 0.0;
		vec3 light = lamp * (sh1 * max(dot(n, a) + fur, 0.0) / (0.5 + da) + sh2 * max(dot(n, b) + fur, 0.0) / (0.5 + db));
		light += lamp * 0.10 * ao * exp(-0.35 * dot(hit - vec3(0.0, 1.5, 0.2), hit - vec3(0.0, 1.5, 0.2)));
		// inside the stall light bounces from the wood
		if (hit.z < 0.2 && abs(hit.x) < 1.8 && hit.y < 2.9) light += lamp * vec3(0.20, 0.15, 0.11) * ao * (0.6 + 0.4 * n.z);
		light += vec3(0.17, 0.25, 0.44) * 1.15 * sh3 * max(dot(n, moon), 0.0);
		vec3 above = vec3(0.045, 0.065, 0.125) + u_air.x * vec3(0.01, 0.13, 0.085);
		light += above * ao * (0.65 + 0.35 * n.y);
		col = base * light;
		// shine
		float hard = id < 1.5 ? 0.0 : ((id > 4.5 && id < 5.5) || (id > 18.5 && id < 19.5) ? 1.0 : (id > 11.5 && id < 13.5 ? 0.9 : (id > 5.5 && id < 8.5 ? 0.6 : 0.04)));
		float tight = id > 11.5 && id < 12.5 ? 160.0 : 42.0;
		col += lamp * hard * (sh1 * pow(max(dot(n, normalize(a - rd)), 0.0), tight) / (0.4 + da) + sh2 * pow(max(dot(n, normalize(b - rd)), 0.0), tight) / (0.4 + db)) * (id > 11.5 && id < 12.5 ? 3.5 : 1.5);
		float edge = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);
		col += edge * above * (id < 9.5 ? 0.6 : 2.6) * ao;
		if (hard > 0.5) col += edge * base * 0.25;
		if (id > 3.5 && id < 4.5) col = mix(vec3(1.0, 0.45, 0.12), vec3(1.0, 0.86, 0.55), pow(max(dot(n, -rd), 0.0), 1.5)) * (1.0 + 1.1 * warm);
		if (id > 7.5 && id < 8.5) col += u_tea.rgb * 0.45;
		if (id < 1.5) col += vec3(0.7, 0.85, 1.0) * step(0.985, hash1(floor(hit.xz * 70.0))) * pow(max(dot(reflect(rd, n), moon), 0.0), 3.0) * sh3 * 0.8;
		float fog = 1.0 - exp(-max(t - 5.0, 0.0) * 0.055);
		col = mix(col, vec3(0.040, 0.062, 0.125) + u_air.x * vec3(0.0, 0.03, 0.025), fog);
	}
	// the lanterns light up the cold air around them
	for (int k = 0; k < 2; k++) {
		vec3 c = (k == 0 ? l1 : l2) - u_from;
		float along = dot(c, rd);
		float off = length(c - rd * along);
		if (along < t + 0.3 || job < 0.5) glow += 0.020 / (0.035 + off * off * 1.6);
	}
	col += lamp * glow * 0.16;

	// snow in three depths, and fireflies
	for (int k = 0; k < 3; k++) {
		float deep = 2.0 + float(k) * 1.7;
		if (deep > t && job > 0.5) break;
		vec2 q = uv * (3.2 + float(k) * 2.6) + vec2(0.25 * sin(u_clock.y * 0.5 + float(k)) + float(k) * 3.7, u_clock.y * (0.55 + 0.12 * float(k)));
		vec2 cell = floor(q);
		vec2 o = fract(q) - 0.5 - 0.32 * vec2(sin(hash1(cell) * 40.0 + u_clock.y), cos(hash1(cell + 5.0) * 40.0));
		float flake = smoothstep(0.055, 0.02, length(o)) * step(0.45, hash1(cell + 11.0));
		col += flake * (vec3(0.30, 0.36, 0.48) + lamp * 0.10) * (0.75 - 0.15 * float(k));
		if (u_air.z > 0.01) {
			vec2 g = uv * (2.2 + float(k)) + vec2(sin(u_clock.x * 0.20 + float(k) * 2.0), cos(u_clock.x * 0.16 + float(k)) - u_clock.x * 0.10) * 0.8;
			vec2 u = fract(g) - 0.5 - 0.25 * vec2(sin(u_clock.x * 0.7 + hash1(floor(g)) * 30.0), cos(u_clock.x * 0.9 + hash1(floor(g) + 2.0) * 30.0));
			vec2 rim = abs(fract(g) - 0.5);
			col += u_air.z * smoothstep(0.5, 0.25, max(rim.x, rim.y)) * vec3(1.0, 0.62, 0.16) * (0.0016 / (0.0012 + dot(u, u))) * step(0.55, hash1(floor(g) + 7.0)) * (0.5 + 0.5 * sin(u_clock.x * 2.0 + hash1(floor(g)) * 20.0)) * 0.7;
		}
	}
	// steam over the cup
	vec3 c = vec3(0.52, 1.24, 0.16) - u_from;
	float depth = dot(c, fw);
	if (u_tea.w > 0.02 && depth > 0.2) {
		vec2 q = (uv - u_zoom * vec2(dot(c, rt), dot(c, up)) / depth) * depth / u_zoom;
		float y = q.y * 1.6;
		float x = q.x + (fbm(vec2(y * 3.0 - u_clock.x * 0.55, 3.0)) - 0.5) * 0.35 * clamp(y * 1.5, 0.0, 1.0);
		float puff = exp(-x * x / (0.0022 + 0.018 * max(y, 0.0))) * smoothstep(0.0, 0.12, y) * smoothstep(0.95, 0.15, y);
		puff *= 0.35 + 0.65 * fbm(vec2(q.x * 9.0, q.y * 5.0 - u_clock.x * 0.7));
		if (depth < t + 0.25 || job < 0.5) col += puff * u_tea.w * (u_tea.rgb * 0.55 + 0.13);
	}
	col = col * (2.51 * col + 0.03) / (col * (2.43 * col + 0.59) + 0.14);
	col = pow(clamp(col, 0.0, 1.0), vec3(0.4545));
	vec2 v = v_uv - 0.5;
	col *= 1.0 - 0.75 * dot(v, v);
	col += (hash1(gl_FragCoord.xy) - 0.5) / 160.0;
	gl_FragColor = vec4(col, 1.0);
}
