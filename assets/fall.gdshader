shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix, skip_vertex_transform;
// Rain and snow in one draw: a box of flecks that follows the camera and wraps round, never inside a building.
uniform float amount : hint_range(0, 1) = 0.0;
uniform float is_snow : hint_range(0, 1) = 0.0;
uniform float bright = 1.0;
uniform vec4 room[12];
uniform vec4 turn[12];
uniform int rooms = 0;
const vec3 BOX = vec3(26.0, 14.0, 26.0);
varying float a;
void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz; float r = INSTANCE_CUSTOM.w; vec3 cam = CAMERA_POSITION_WORLD;
	vec3 v = mix(vec3(1.6, -17.0 - r * 4.0, .8), vec3(.7, -1.25 - r * .7, .4), is_snow);
	vec3 p = seed * BOX + v * TIME; p.xz += is_snow * vec2(sin(TIME * .9 + r * 40.0), cos(TIME * .7 + r * 31.0)) * .5;
	p = mod(p - cam + BOX * .5, BOX) - BOX * .5 + cam;
	vec3 dir = mix(normalize(v), vec3(0.0, 1.0, 0.0), is_snow); vec3 side = normalize(cross(dir, p - cam));
	vec2 size = mix(vec2(.007, .34 + r * .2), vec2(.022 + r * .018), is_snow); vec3 vup = mix(dir, normalize(cross(side, p - cam)), is_snow);
	float on = step(r, amount);
	for (int i = 0; i < rooms; i++) { vec2 d = p.xz - room[i].xy; vec2 q = vec2(d.x * turn[i].y - d.y * turn[i].x, d.x * turn[i].x + d.y * turn[i].y); if (abs(q.x) < room[i].z && abs(q.y) < room[i].w && p.y < turn[i].z + 3.0) on = 0.0; }
	float far = length(p - cam); a = on * smoothstep(.5, 2.0, far) * (1.0 - smoothstep(9.0, 13.0, far)) * step(0.02, p.y);
	p += (side * VERTEX.x * size.x + vup * VERTEX.y * size.y) * on; VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float soft = mix(1.0 - abs(UV.y * 2.0 - 1.0), 1.0 - smoothstep(.25, .5, length(UV - .5)), is_snow);
	ALBEDO = mix(vec3(.72, .82, .95), vec3(1.0), is_snow) * bright; ALPHA = a * soft * mix(.34, .9, is_snow);
}
