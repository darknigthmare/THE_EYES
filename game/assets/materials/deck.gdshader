shader_type spatial;

// One physical layout per hall, projected across the hall, ramps and landings.
// 0 stage boards, 1 glazed tile, 2 basketweave parquet, 3 fractured flagstone.
uniform int pattern = 0;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;

varying vec2 position_m;

void vertex() {
	position_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float entropy(vec2 cell) {
	vec3 v = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec2 p = position_m;
	vec2 footprint = max(fwidth(p), vec2(0.0001));
	vec2 uv = p * 0.294;
	vec3 ground = texture(patina, uv).rgb;
	vec3 mask = texture(wear, uv).rgb;
	vec2 bump = texture(relief, uv).rg * 2.0 - 1.0;
	bool wood = pattern == 0 || pattern == 2;
	bool turn = false;
	float gap = 0.003;
	vec2 span = vec2(2.4, 0.194);
	if (pattern == 1) {
		span = vec2(0.39);
	} else if (pattern == 2) {
		span = vec2(0.52, 0.104);
		turn = mod(dot(floor(p / span.x), vec2(1.0)), 2.0) > 0.5;
		if (turn) {
			p = p.yx;
			footprint = footprint.yx;
		}
		gap = 0.0016;
	} else if (pattern == 3) {
		span = vec2(1.08, 0.64);
		gap = 0.01;
		p += (ground.rb - 0.5) * 0.034;
	}
	if (pattern == 0 || pattern == 3) {
		p.x += floor(p.y / span.y) * (pattern == 0 ? 0.8 : 0.54);
	}

	vec2 block = floor(p / span);
	vec2 local = (fract(p / span) - 0.5) * span;
	float seed = entropy(block + (turn ? 0.31 : 0.0));
	vec2 edge = 0.5 * span - abs(local);
	// Filter the millimetre-wide joints in screen space, including oblique views.
	vec2 bevel = 1.0 - smoothstep(vec2(gap) - footprint * 0.5,
			vec2(gap) + footprint * 0.5, edge);
	bevel *= min(vec2(1.0), vec2(gap * 1.65) / footprint);
	float joint = max(bevel.x, bevel.y);
	vec2 slope = sign(local) * bevel;
	float gloss = 0.03;
	float rough = mask.g;
	vec3 tint;
	if (wood) {
		float heartwood = entropy(block.yx + vec2(0.13,0.82));
		vec2 knot = local - vec2((seed - 0.5)*span.x,(fract(7.7*seed) - 0.5)*span.y);
		knot *= vec2(5.5, 17.0);
		float ring = length(knot);
		float swell = exp(-2.65*ring) * smoothstep(0.57,0.88,heartwood);
		float bow = 0.017 * sin(local.x * 6.7 + seed * 31.0) + knot.y * swell * 0.43;
		vec2 grain_uv = (p + vec2(seed * 4.6, bow + seed)) * vec2(0.21, 3.2);
		vec2 grain = texture(patina, grain_uv).rg;
		float grain_line = texture(wear, grain_uv * vec2(0.93, 2.6)).g;
		float fibre = 0.42 + 0.36 * grain.r + 0.21 * grain.g + 0.27 * grain_line;
		fibre *= 1.0 - swell * (0.48 + 0.18 * sin(ring * 48.0 + grain.r*7.0));
		tint = mix(vec3(0.153,0.107,0.085), vec3(0.322,0.247,0.19), seed) * fibre;
		if (pattern == 0) {
			float d = length(edge - vec2(0.051,0.038));
			float nail = 1.0 - smoothstep(0.005, 0.008 + min(0.006,footprint.x), d);
			nail *= 1.0 - smoothstep(0.008,0.023,footprint.x);
			tint *= 1.0 - 0.74 * nail;
			METALLIC = nail * 0.58;
		} else {
			tint *= vec3(1.15, 0.97, 0.9);
			gloss = 0.11;
		}
		bump *= 0.23;
		rough = mix(0.46, 0.85, grain_line);
	} else if (pattern == 1) {
		float check = mod(block.x + block.y, 2.0);
		tint = mix(vec3(0.109,0.148,0.144),vec3(0.257,0.293,0.262),check);
		tint *= 0.82 + 0.24 * seed;
		bump *= 0.13;
		rough = 0.22 + 0.43 * mask.g;
		gloss = 0.19;
	} else {
		tint = mix(vec3(0.109,0.142,0.161), vec3(0.256,0.287,0.297), seed);
		bump *= 0.51;
	}
	vec2 gradient = bump + (turn ? slope.yx : slope) * 0.31;
	vec3 world_slope = vec3(gradient.x, 0.0, gradient.y);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(world_slope, 0.0)).xyz);
	tint *= (vec3(0.41) + 0.73 * ground) * (1.0 - 0.79 * joint);
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
	ROUGHNESS = clamp(rough + 0.31 * joint, 0.15, 1.0);
	SPECULAR = 0.31 + gloss;
	AO = mask.r * (1.0 - 0.61 * joint);
}
