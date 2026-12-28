shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

// Thin turbulent sheets along the slotted vents. 'pulse' is simulation
// time within this activation, so the fire does not drift through a pause.
uniform float pulse = 0.0;
uniform float height = 1.0;
varying vec3 source;
void vertex() {
	source = VERTEX;
	VERTEX.y = .21 + (VERTEX.y-.21)*height;
}

float ash(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx)*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.z)*v.y);
}

float smoke(vec2 p) {
	vec2 cell = floor(p);
	vec2 w = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(ash(cell),ash(cell+vec2(1.,0.)),w.x),
		mix(ash(cell+vec2(0.,1.)),ash(cell+vec2(1.,1.)),w.x),w.y);
}

void fragment() {
	vec2 v = vec2(source.z*4.3+source.x*11.,UV.y*2.7-pulse*4.1);
	float base = smoke(v);
	float wisp = smoke(v*2.71+base*2.);
	float fuel = (.46*base+.31*wisp+.2*smoke(v*7.9))-.93*UV.y+.12*(1.-abs(source.x)*2.1);
	float head = smoothstep(.075,.48,fuel);
	vec3 ember = mix(vec3(.33,.041,.002),vec3(.96,.28,.036),head);
	ember = mix(ember,vec3(1.,.72,.38),smoothstep(.42,.89,fuel));
	ALBEDO = ember*1.52;
	ALPHA = (.21+.66*head)*smoothstep(-.05,.14,fuel)*(1.-smoothstep(1.48,1.67,abs(source.z)));
}
