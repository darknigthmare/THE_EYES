shader_type spatial;
render_mode cull_disabled;

uniform sampler2D tissue : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform int surface = 0;
uniform vec3 trail;
varying float offset;

void vertex() {
	offset = fract(float(INSTANCE_ID)*.792734);
	if (surface == 0) {
		// Flared joints, tendons and asymmetric ridges along the shaft.
		float r = VERTEX.y;
		float bulge = 1.+.21*r+.08*cos(r*8.+offset*25.)+.048*sin(UV.x*31.+4.*r);
		VERTEX.xz *= bulge;
		VERTEX.x += .093*(1.-r*r)*sin(offset*18.+r*3.);
	} else if (surface == 2) {
		VERTEX += trail*smoothstep(.04,1.,UV.y);
	}
}

void fragment() {
	vec2 uv = UV * vec2(.73,.41) + vec2(offset,offset*.37);
	vec3 rust = texture(tissue,uv).rgb;
	vec3 tint = COLOR.rgb;
	float gloss = smoothstep(.16,.39,rust.g);
	float stain = texture(tissue,uv*vec2(4.5,.9)).g;
	if (surface == 1) {
		// Fine seams and dark mineral tracks on the plaster casts.
		float chip = 1.-smoothstep(.0,.08,abs(sin(UV.x*47.+1.7*sin(UV.y*42.)+UV.y*5.)));
		tint *= 1.-.56*chip*step(.61,stain);
		tint *= .43+.75*stain;
	} else if (surface == 2) {
		tint *= .68+.41*stain;
	} else {
		tint *= .62+.51*stain;
	}
	if (!OUTPUT_IS_SRGB) {
		tint = pow(tint,vec3(2.2));
	}
	ALBEDO = tint * (.59+.62*rust);
	ROUGHNESS = surface == 2 ? .91 : mix(.43,.84,gloss);
	SPECULAR = surface == 2 ? .22 : .39;
	NORMAL_MAP = texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH = .36;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = surface == 0 ? .12*(1.-gloss) : 0.;
#endif
}
