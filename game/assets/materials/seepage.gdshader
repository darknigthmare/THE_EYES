shader_type spatial;
render_mode depth_draw_never, blend_mix;

// One seamless noise map serves every joint. UV2 offsets each colony and
// distinguishes horizontal pools from the vertical faces, in a single draw.
uniform sampler2D reflection : source_color, filter_linear, repeat_disable, hint_default_black;
uniform bool reflecting = false;
uniform bool still = false;
uniform float rain = 0.;
uniform float rain_time = 0.;
uniform float wet_index = -1.;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 damp : source_color = vec3(0.048, 0.063, 0.064);
uniform vec3 spores : source_color = vec3(0.3, 0.285, 0.19);
uniform vec3 rust : source_color = vec3(0.37, 0.159, 0.072);
uniform vec3 ripple = vec3(0.0, 0.0, -1.0);
uniform vec3 boot = vec3(0.,0.,-1.);
uniform vec3 previous = vec3(0.,0.,-1.);
varying vec3 local_point;

vec3 wake(vec2 point, vec3 hit, float speed) {
	if (hit.z < 0.) return vec3(0.);
	vec2 offset = point-hit.xy;
	float wave = length(offset)-hit.z*speed;
	float crest = sin(wave*87.)*(1.-smoothstep(.0,.175,abs(wave)))*(1.-hit.z);
	return vec3(offset*crest,crest);
}

// Analytic rings at the two exposed catchments. Phase follows the
// simulation clock, which stays still through a pause or accessibility cut.
vec3 shower(vec2 at) {
	vec2 uv = at*3.;
	vec2 cell = floor(uv);
	float phase = fract(dot(fract(cell*vec2(.7061,.4593)),vec2(17.191,11.73)));
	float age = fract(phase+rain_time*1.478);
	vec2 off = fract(uv)-.5+(vec2(phase,fract(phase*13.9))-.5)*.24;
	float signed_range = length(off)-.37*age;
	float height = (1.-age)*sin(signed_range*69.)*(1.-smoothstep(.0,.121,abs(signed_range)));
	return vec3(off*3.,1.)*height*rain*.68;
}

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = UV + UV2.xx;
	float cloud = texture(grain, q).r;
	float grit = texture(grain, q * 5.3).r;
	float fleck = texture(grain, q * 27.1).r;
	float edge = 1.0 - smoothstep(0.8, 1.0, max(abs(p.x), abs(p.y)));
	if (UV2.y > 1.5) {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		ALBEDO = damp;
		// Narrow upper highlight and a dim lower caustic inside each drop.
		float glint = pow(max(0.0, dot(NORMAL, normalize(VIEW + vec3(-0.45, 0.72, 0.0)))), 38.0);
		float caustic = pow(max(0.0, dot(NORMAL, normalize(VIEW - vec3(0.14, 0.82, 0.0)))), 10.0);
		EMISSION = vec3(0.67, 0.79, 0.82) * (0.15 * rim + glint + 0.3 * caustic);
		ROUGHNESS = 0.055;
		SPECULAR = 0.95;
		ALPHA = 0.65 - 0.28 * rim + 0.25 * glint;
	} else if (UV2.y > 0.5) {
		float margin = length(p) + 0.52 * (cloud - 0.5) + 0.16 * (grit - 0.5);
		float film = 1.0 - smoothstep(0.61, 0.65, margin);
		vec3 rings = wake(local_point.xz,ripple,.58)+wake(local_point.xz,boot,1.19)+wake(local_point.xz,previous,1.19);
		if (rain>.02 && !still) { rings += shower(local_point.xz); }
		vec2 slope = rings.xy*.68 + vec2(grit-.5,fleck-.5)*.043;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz);
		float crest = rings.z;
		float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
		// Narrow, broken glints along an oily tideline.
		float tide = (1.-smoothstep(.0,.055,abs(margin-.65)))*grit;
		EMISSION = vec3(.12,.173,.19)*(film*fresnel+.25*tide);
		if (reflecting && abs(floor(UV2.x*.1)-wet_index)<.1) {
			// This batch uses increasing V along -Z. Both axes reverse.
			vec2 wobble = still ? vec2(0.) : slope.xy*.11;
			vec3 reflected = texture(reflection,vec2(1.)-UV+wobble).rgb;
			EMISSION += reflected*film*(.29+.48*fresnel)*vec3(.85,.96,.93);
		}
		ALBEDO = damp * (1.3 + 0.7 * grit) + vec3(max(0.0, crest) * 0.18);
		ROUGHNESS = mix(0.56, 0.075, film);
		SPECULAR = 0.87;
		ALPHA = edge * (0.50 * film + 0.29 * (1.0 - smoothstep(0.7, 0.89, margin)));
	} else {
		// Rust follows gravity. Moss spreads from the splash zone and
		// advances in ragged colonies along the wet channels.
		float run = texture(grain, q * vec2(3.9, 0.23) + 0.028 * cloud).r;
		float track = 1.0 - abs(p.x) - (1.0 - UV.y) * 0.61;
		float wet = smoothstep(0.46, 0.75, track + (run - 0.5) * 2.3 + (grit - 0.5) * 0.41);
		float stain = cloud + 0.43 * grit + 0.26 * fleck - 0.28 * abs(p.x) - 0.20 * UV.y + 0.14 * wet;
		float moss = smoothstep(0.77, 0.855, stain);
		float colony = smoothstep(.61,.71,cloud+.21*grit-.26*UV.y-.25*abs(p.x));
		float mould = colony*smoothstep(.43,.64,fleck);
		moss = max(moss,mould);
		float beads = smoothstep(0.71, 0.80, fleck) * wet;
		vec3 oxide = mix(damp, rust, smoothstep(0.60, 0.81, run) * UV.y);
		ALBEDO = mix(oxide, spores * (0.1 + 1.3 * fleck), moss) + vec3(0.075 * beads);
		ALBEDO = mix(ALBEDO,vec3(.039,.071,.052)*(.5+grit),mould);
		ROUGHNESS = mix(0.78, 0.09, wet * (1.0 - moss));
		SPECULAR = 0.42 + 0.5 * beads;
		ALPHA = edge * min(0.83, 0.60 * wet + 0.72 * moss + 0.42 * smoothstep(0.52, 0.75, stain));
	}
}
