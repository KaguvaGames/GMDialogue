// The light of the page "The troll bridge": a morning in the mountains
precision highp float;
varying vec3 v_pos;
varying vec3 v_ray;
varying vec3 v_normal;
varying vec4 v_color;
varying vec3 v_sun;
uniform sampler2D u_map;            // the shadows
uniform vec4 u_job;                 // 0 model, 1 rock and grass, 2 sky, 3 river; time; 1 = depth for the shadows; size of a shadow point
uniform vec4 u_tint;                // the colour it wears, how much it glows
uniform vec4 u_sun;                 // where the sun is, how strong
uniform vec4 u_sun_color;
uniform vec4 u_low;                 // light from below, and how glossy things are
uniform vec4 u_high;                // light from above
uniform vec4 u_far;                 // the colour far away, and how thick the air is

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float depth(vec2 u) { vec4 c = texture2D(u_map, u); return dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)); }
float shadow() {
    vec2 u = vec2(v_sun.x, -v_sun.y) * 0.5 + 0.5;
    float z = v_sun.z + 0.5 - 0.0022;
    float sum = 0.0;
    for (int i = 0; i < 16; i++) {
        float k = float(i);
        float y = floor(k / 4.0);
        vec2 e = vec2(k - y * 4.0, y) - 1.5;
        sum += step(z, depth(u + e * u_job.w * 1.1));
    }
    sum /= 16.0;
    vec2 a = abs(v_sun.xy);
    return mix(sum, 1.0, smoothstep(0.90, 0.99, max(a.x, a.y)));
}
vec3 light(vec3 col, vec3 n, float gloss, float sh) {
    vec3 to = -normalize(v_ray);
    vec3 c = col * (u_sun_color.rgb * max(dot(n, u_sun.xyz), 0.0) * sh * u_sun.w + mix(u_low.rgb, u_high.rgb, n.y * 0.5 + 0.5));
    vec3 h = normalize(u_sun.xyz + to);
    float f = pow(1.0 - max(dot(n, to), 0.0), 4.0);
    c += u_sun_color.rgb * (pow(max(dot(n, h), 0.0), 60.0) * 0.6 * sh + pow(max(dot(n, h), 0.0), 9.0) * 0.06) * gloss;
    c += u_high.rgb * (0.02 + 0.5 * f) * gloss;
    return c;
}
vec3 sky(vec3 d) {
    float y = d.y;
    vec3 c = mix(vec3(1.00, 0.72, 0.46), vec3(0.42, 0.66, 0.86), smoothstep(-0.02, 0.26, y));
    c = mix(c, vec3(0.08, 0.28, 0.62), smoothstep(0.18, 0.80, y));
    float s = max(dot(d, u_sun.xyz), 0.0);
    c += vec3(1.0, 0.72, 0.38) * (0.5 * pow(s, 24.0) + 0.2 * pow(s, 5.0));
    vec2 q = d.xz / (abs(y) + 0.12);
    float cl = noise(q * 0.9 + u_job.y * 0.02) * 0.55 + noise(q * 2.3 + 4.0) * 0.30 + noise(q * 5.1) * 0.15;
    c = mix(c, vec3(1.15, 0.98, 0.86), smoothstep(0.50, 0.72, cl) * smoothstep(0.02, 0.16, y) * 0.85);
    return c;
}
void main()
{
    vec3 col = mix(v_color.rgb * u_tint.rgb, v_color.rgb, v_color.a);
    col *= col;
    vec3 n = normalize(v_normal);
    vec3 c = vec3(0.0);
    float a = 1.0;
    float gloss = u_low.a;
    vec3 own = vec3(0.0);       // its own light
    // the shadow is looked up here and nowhere else: Direct3D works out every branch below, whatever u_job says
    float sh = shadow();
    if (u_job.x < 0.5) {
        own = col * u_tint.a;
    }
    else if (u_job.x < 1.5) {
        float g = noise(v_pos.xz * 1.3) * 0.55 + noise(v_pos.xz * 5.0) * 0.45;
        float strata = noise(vec2(v_pos.y * 2.6 + noise(v_pos.xz * 0.7) * 1.6, v_pos.z * 0.35));
        vec3 rock = mix(vec3(0.20, 0.13, 0.11), vec3(0.50, 0.33, 0.23), strata) * (0.75 + 0.5 * noise(vec2(v_pos.z * 2.2, v_pos.y * 3.4)));
        vec3 grass = mix(vec3(0.07, 0.20, 0.04), vec3(0.26, 0.40, 0.07), g);
        float flatness = smoothstep(0.62, 0.80, n.y + (g - 0.5) * 0.25) * smoothstep(-1.4, -0.6, v_pos.y);
        col = mix(rock, grass, flatness);
        // snow on the far mountains
        col = mix(col, vec3(0.85, 0.88, 0.95), smoothstep(6.0, 7.5, v_pos.y + g * 2.0) * smoothstep(0.35, 0.60, n.y));
        n = normalize(n + vec3(noise(v_pos.yz * 4.0) - 0.5, 0.0, noise(v_pos.yx * 4.0 + 7.0) - 0.5) * 0.5 * (1.0 - flatness));
        gloss = 0.06;
    }
    else if (u_job.x < 2.5) {
        c = sky(normalize(v_ray));
    }
    else {
        float t = u_job.y;
        vec2 p = v_pos.xz;
        vec2 q = mat2(0.92, 0.38, -0.38, 0.92) * vec2(p.x * 2.2 + 0.5 * sin(p.y * 0.9), p.y * 0.55 - t * 1.9);
        mat2 turn = mat2(1.9, 1.5, -1.5, 1.9);
        float h = noise(q) + 0.5 * noise(turn * q + 3.0);
        float hx = noise(q + vec2(0.15, 0.0)) + 0.5 * noise(turn * (q + vec2(0.15, 0.0)) + 3.0);
        float hz = noise(q + vec2(0.0, 0.15)) + 0.5 * noise(turn * (q + vec2(0.0, 0.15)) + 3.0);
        vec3 m = normalize(vec3(h - hx, 0.8, h - hz));
        vec3 d = normalize(v_ray);
        vec3 r = reflect(d, m);
        r.y = abs(r.y);
        float f = 0.08 + 0.92 * pow(1.0 - max(dot(m, -d), 0.0), 4.0);
        c = mix(vec3(0.02, 0.24, 0.30) * (0.45 + 0.55 * sh), mix(vec3(0.95, 0.80, 0.62), vec3(0.30, 0.55, 0.82), smoothstep(0.0, 0.5, r.y)), f);
        float bank = smoothstep(1.7, 2.5, abs(p.x) + noise(vec2(p.y * 1.2 - t, 1.0)) * 0.5);
        float foam = smoothstep(1.06, 1.22, h + bank * 0.42) * (0.55 + 0.45 * noise(vec2(p.x * 11.0, p.y * 5.0 - t * 7.0)));
        c = mix(c, vec3(0.85, 0.95, 1.0) * (0.5 + 0.5 * sh), foam * 0.8);
    }
    if (u_job.x < 1.5) c = light(col, n, gloss, sh) + own;
    if (u_job.z > 0.5) {
        float z = clamp(v_sun.z + 0.5, 0.0, 0.9999);
        vec3 e = fract(z * vec3(1.0, 255.0, 65025.0));
        gl_FragColor = vec4(e - vec3(e.yz, 0.0) * vec3(1.0 / 255.0, 1.0 / 255.0, 0.0), 1.0);
        return;
    }
    if (u_job.x < 1.5 || u_job.x > 2.5) {
        float far = length(v_ray);
        // mist over the river
        float mist = smoothstep(-0.5, -5.0, v_pos.y) * 0.10;
        c = mix(u_far.rgb, c, exp(-far * far * u_far.a) * (1.0 - mist));
    }
    c = c / (1.0 + max(max(c.r, c.g), c.b) * 0.28);
    gl_FragColor = vec4(pow(max(c, 0.0), vec3(0.48)), a);
}
