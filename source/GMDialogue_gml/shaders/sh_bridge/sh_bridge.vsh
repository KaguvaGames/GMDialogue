// Small models, with a camera of their own (scr_demo_stage)
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;           // alpha 0: takes the colour of the one who wears it
uniform vec4 u_eye;                 // the camera; 1 = looks straight, without getting smaller (for the shadows)
uniform vec3 u_right;
uniform vec3 u_up;
uniform vec3 u_ahead;
uniform vec4 u_lens;                // across, up, near, far
uniform vec4 u_mirror;              // 1, or -1 for the picture in the water; time
uniform vec3 u_sun_at;
uniform vec3 u_sun_right;
uniform vec3 u_sun_up;
uniform vec3 u_sun_ahead;
uniform vec3 u_sun_lens;
varying vec3 v_pos;
varying vec3 v_ray;
varying vec3 v_normal;
varying vec4 v_color;
varying vec3 v_sun;
void main()
{
    vec3 p = in_Position;
    vec3 n = in_Normal;
    vec3 w = (gm_Matrices[MATRIX_WORLD] * vec4(p, 1.0)).xyz;
    v_normal = (gm_Matrices[MATRIX_WORLD] * vec4(n, 0.0)).xyz;
    v_pos = w;
    v_color = in_Colour;
    vec3 s3 = w - u_sun_at;
    v_sun = vec3(dot(s3, u_sun_right) * u_sun_lens.x, dot(s3, u_sun_up) * u_sun_lens.y, dot(s3, u_sun_ahead) * u_sun_lens.z);
    w.y *= u_mirror.x;
    vec3 q = w - u_eye.xyz;
    v_ray = q;
    vec3 e = vec3(dot(q, u_right), dot(q, u_up), dot(q, u_ahead));
    if (u_eye.w > 0.5) gl_Position = vec4(e.x * u_lens.x, e.y * u_lens.y, e.z * u_lens.z + 0.5, 1.0);
    else gl_Position = vec4(e.x * u_lens.x, e.y * u_lens.y, (e.z - u_lens.z) * u_lens.w / (u_lens.w - u_lens.z), e.z);
}
