shader_type spatial;
// Window glass with a room behind it that is not there: the view ray is followed into a box the width of the window, so the room shifts as you walk by.
// UV runs over the pane, UV2 is the pane in metres. Colour: r how warm the lamp inside is, g how far the curtains are drawn, b which room; a is 0 for a shop with shelves.
uniform float dark : hint_range(0.0, 1.0) = 0.0;   // 0 by day, 1 at night
uniform float late : hint_range(0.0, 1.0) = 0.0;   // how many have gone to bed
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying flat vec4 room;
void vertex() { room = COLOR; }
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 v = -VIEW; vec3 d = vec3(dot(v, TANGENT), dot(v, BINORMAL), dot(v, -NORMAL)); d = normalize(d); d.z = max(d.z, .02);
	vec2 size = max(UV2, vec2(.3)); vec3 box = vec3(size.x * .5 + .7, size.y * .5 + .5, 2.6); vec3 p = vec3((UV.x - .5) * size.x, (.5 - UV.y) * size.y, 0.0);
	vec3 inv = 1.0 / vec3(d.x >= 0.0 ? max(d.x, 1e-3) : min(d.x, -1e-3), d.y >= 0.0 ? max(d.y, 1e-3) : min(d.y, -1e-3), d.z); float tx = ((d.x > 0.0 ? box.x : -box.x) - p.x) * inv.x; float ty = ((d.y > 0.0 ? box.y : -box.y) - p.y) * inv.y; float tz = box.z * inv.z; float t = min(tx, min(ty, tz)); vec3 h = p + d * t;
	vec3 wall = mix(vec3(.50, .40, .28), vec3(.42, .44, .40), room.b); vec3 c = wall;
	if (t == ty) { c = d.y > 0.0 ? vec3(.34, .26, .18) * (.75 + .25 * step(.18, fract(h.z * 1.4))) : vec3(.24, .14, .08) * (.8 + .2 * rnd(vec2(floor(h.x * 5.0), room.b))); }
	else if (t == tz) {
		if (room.a < .5) { // shelves of goods
			vec2 g = vec2(h.x * 5.0 + room.b * 7.0, (h.y + box.y) * 2.2); vec2 id = floor(g); vec2 f = fract(g); float hgt = .35 + .5 * rnd(id); float on = step(.12, f.x) * step(f.x, .88) * step(f.y, hgt) * step(.1, f.y);
			vec3 good = mix(mix(vec3(.55, .16, .10), vec3(.12, .30, .22), rnd(id + 3.0)), mix(vec3(.62, .42, .14), vec3(.14, .22, .42), rnd(id + 9.0)), rnd(id + 5.0)); c = mix(vec3(.16, .10, .06), good, on); c = mix(c, vec3(.36, .22, .12), step(f.y, .1));
		} else { vec2 q = abs(vec2(h.x + (room.b - .5) * .8, h.y - .1)); c = mix(c, vec3(.30, .18, .10), step(max(q.x / .42, q.y / .32), 1.0)); c = mix(c, vec3(.44, .52, .46), step(max(q.x / .34, q.y / .24), 1.0)); }
	}
	float lit = .10 + .95 * room.r * exp(-length(h - vec3(0.0, box.y * .6, 1.3)) * .75); float up = step(late * .85, rnd(vec2(room.b, room.r) * 7.0)); lit = mix(lit, lit * 1.4 * up + .55 * up, dark); float day = .30 * exp(-h.z * 1.1) * (1.0 - dark); c *= lit * vec3(1.0, .82, .58) + day;
	// curtains hang just inside
	float open = 1.0 - room.g; float fold = .5 + .5 * sin(UV.x * size.x * 46.0 + sin(UV.y * 5.0) * .8); float cur = step(open, abs(UV.x * 2.0 - 1.0)); vec3 linen = mix(vec3(.62, .57, .47), vec3(.50, .34, .28), step(.7, room.b)) * (.34 + .26 * fold) * mix(1.0, mix(.12, 1.5, up), dark) * mix(vec3(1.0), vec3(1.25, .92, .58), dark); c = mix(c, linen, cur * step(.5, room.a));
	// old glass is never flat
	vec2 w = texture(noise_tex, UV * size * .35 + room.b * 5.0).rg; vec2 w2 = texture(noise_tex, UV.yx * size * .35 + room.b * 3.0).rg; NORMAL = normalize(NORMAL + TANGENT * (w.r - .5) * .05 + BINORMAL * (w2.r - .5) * .05);
	float dust = smoothstep(.42, .5, max(abs(UV.x - .5), abs(UV.y - .5))) * .25;
	ALBEDO = vec3(.45, .42, .36) * dust; EMISSION = c * .55 * (1.0 - dust); ROUGHNESS = .06 + dust; SPECULAR = .7; METALLIC = 0.0;
}
