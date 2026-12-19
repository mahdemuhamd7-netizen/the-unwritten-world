shader_type canvas_item;
// Material on hand-drawn bodies (hero, creatures, bosses, people): painterly value noise,
// fine paper grain and crosshatching that only shows in the shadows, so flat fills read as
// ink and pigment on paper instead of one flat colour. Works on sprites and on _draw shapes.

uniform float strength = 1.0;
uniform float scale = 0.045;     // noise cells per pixel of the body
uniform float hatch = 0.55;      // how much crosshatching sits in the darker tones

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 c = COLOR;
	vec2 p = local_pos * scale;
	float n = vnoise(p) * 0.5 + vnoise(p * 2.3) * 0.3 + vnoise(p * 5.1) * 0.2;
	float grain = hash(floor(local_pos * 1.5)) - 0.5;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float h1 = smoothstep(0.55, 0.9, sin((local_pos.x + local_pos.y) * 0.9) * 0.5 + 0.5);
	float h2 = smoothstep(0.6, 0.92, sin((local_pos.x - local_pos.y) * 0.9) * 0.5 + 0.5);
	float shadow = 1.0 - smoothstep(0.15, 0.55, lum);
	float hatching = (h1 + h2 * step(0.75, shadow)) * shadow * hatch;
	float shade = 1.0 + strength * (0.2 * (n - 0.5) + 0.05 * grain) - strength * 0.18 * hatching;
	c.rgb *= shade;
	// a little warmth in the lit parts and coolness in the shadows: pigment, not plastic
	c.rgb += strength * vec3(0.025, 0.012, -0.01) * (lum - 0.4);
	COLOR = c;
}
