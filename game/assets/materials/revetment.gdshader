shader_type spatial;

// Weathering follows metres rather than box UVs. Use the same pigments on
// adjoining posts, broken partition ends and the inside face of each arch.
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap;
uniform int pattern = 0;
uniform float datum = 0.;
uniform float gallery_edge = 0.;
uniform vec3 flake : source_color = vec3(.38, .36, .29);
uniform vec3 sill : source_color = vec3(.19, .23, .21);
uniform vec3 pinstripe : source_color = vec3(.39, .31, .23);
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float mark(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.113, 0.151, 0.173));
	seed += dot(seed, seed.yzx + 31.32);
	return fract((seed.x + seed.y) * seed.z);
}

float value(vec3 rgb) {
	float y = dot(rgb, vec3(.24, .69, .07));
	return OUTPUT_IS_SRGB ? y : sqrt(max(y, .0));
}

void fragment() {
	vec3 axis = abs(face.x) > .5 ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
	bool flat_top = abs(face.y) > .5;
	float deck = datum;
	if (gallery_edge > 0. && abs(world.x - gallery_edge) < .24) {
		deck *= clamp((7. - abs(world.z)) / 4.75, 0., 1.);
	}
	vec2 p = flat_top ? world.xz : vec2(dot(world, axis), world.y - deck);
	vec2 uv = p * vec2(.279, .254);
	vec3 grain = texture(plaster, uv).rgb;
	vec3 patina = texture(oxide, vec2(p.x*.62, p.y*.153) + vec2(.03,.16)).rgb;
	float chalk = value(grain);
	float rust = value(patina);
	vec2 bump = texture(relief, uv).rg * 2. - 1.;
	vec2 pores = texture(wear, p*vec2(.107,.129)+vec2(.24,-.19)).rg;
	float scrub = texture(wear, uv+vec2(.26,.35)).g;
	float wet = smoothstep(.47, .83, 1.15 - rust + (1.-pores.g)*.43 - max(p.y,0.)*.095);
	float split = 1.37 + .024*(scrub-.5);
	vec2 pixels = max(fwidth(p),vec2(.0001));
	float low = 1. - smoothstep(split-pixels.y, split+pixels.y, p.y);
	float line = 1. - smoothstep(.012,.017+pixels.y,abs(abs(p.y-1.397)-.037));
	vec3 pigment = mix(flake, sill, low);
	float seam = 0.;
	float shininess = 0.;
	vec2 lean = vec2(0.);
	if (pattern == 2) {
		// Distressed old textile paper. Printed repeats disappear where damp.
		vec2 repeat_uv = p * vec2(4.34,2.77);
		repeat_uv.x += .5 * mod(floor(repeat_uv.y), 2.);
		vec2 motif = fract(repeat_uv)-.5;
		motif.x += .09 * sin(motif.y*6.28);
		float stalk = abs(motif.x) - .105 * sin(11.9 * abs(motif.y));
		float ink = 1. - smoothstep(.012, .038 + pixels.x * 2.17, abs(stalk));
		ink *= 1. - smoothstep(.32,.425,abs(motif.y));
		pigment *= 1. - .43 * ink * (1.-low) * (1.-smoothstep(.013,.072,pixels.x));
	}
	vec2 size = vec2(.42,.85);
	if (pattern==1) {
		size = vec2(.214,.142);
		shininess = .34*low;
	} else if (pattern==2) {
		size = vec2(.143,1.4);
	} else if (pattern==3) {
		size = vec2(1.46,.92);
		shininess = .16;
	}
	if (!flat_top) {
		vec2 shift = p;
		if (pattern==1 || pattern==3) {
			shift.x += floor(p.y / size.y) * size.x * .5;
		}
		vec2 centre = fract(shift / size) - .5;
		vec2 d = (.5 - abs(centre)) * size;
		float wide = pattern==3 ? .006 : .0027;
		vec2 inset = 1. - smoothstep(vec2(wide)-pixels*.45,vec2(wide)+pixels*.55,d);
		inset *= min(vec2(1.), vec2(wide*1.72)/pixels);
		inset *= (pattern==3) ? 1. : low;
		if (pattern==0 || pattern==2) { inset.y = 0.; }
		seam = max(inset.x,inset.y);
		lean = sign(centre)*inset;
		pigment *= 1. - mark(floor(shift/size))*.15*(pattern==3 ? 1. : low);
		pigment = mix(pigment,pinstripe,line*.83);
	}
	float crust = smoothstep(.63,.82,1.03-chalk*.66+(.59-rust)*.29+(.58-scrub)*.44);
	vec3 undercoat = mix(grain, patina, .39) * (OUTPUT_IS_SRGB ? .46 : .185);
	pigment = mix(pigment,undercoat,crust*.91);
	float grime = 1.-smoothstep(.0,.68+pores.g*.51,p.y);
	float contact = flat_top ? 0. : 1.-smoothstep(0.,.26,p.y);
	float shade = (.48 + .72*chalk + (pores.g-.64)*.42) *
			(1. - .34*wet - .16*grime - .31*contact) * (1. - .61*seam);
	ALBEDO = pigment * (OUTPUT_IS_SRGB ? shade : shade*shade);
	ROUGHNESS = clamp(.58 + .28*scrub - shininess - .21*wet + .22*seam, .27, 1.);
	AO = pores.r * (1. - .49*contact - .3*seam);
	SPECULAR = .26 + .105*wet;
	vec2 slope = bump * (.39 + .55*crust) + lean*.34;
	vec3 secondary = flat_top ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(axis*slope.x + secondary*slope.y,0.)).xyz);
}
