shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// A short, centred exposure of the opaque room. The canvas, lettering and
// translucent telltales are drawn later. No history buffer or echo image.
uniform sampler2D room : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D distance_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform mat4 previous_view;
uniform float exposure;
uniform float span;
uniform int pairs;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

void fragment() {
	float depth = textureLod(distance_buffer, SCREEN_UV, 0.).r;
	vec2 ndc = SCREEN_UV*2.-1.;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float clip = depth*2.-1.;
#else
	float clip = depth;
#endif
	vec4 hit = INV_PROJECTION_MATRIX * vec4(ndc,clip,1.);
	vec4 last = PROJECTION_MATRIX * (previous_view * hit);
	vec2 travel = (last.xy/max(.001,last.w)-ndc)*(.5*exposure);
	float length_px = length(travel*VIEWPORT_SIZE);
	// Leave hand-held objects, sudden changes and stationary surfaces dry.
	if (last.w<=0. || length_px<.32 || -hit.z<.43*hit.w) {
		discard;
	}
	travel *= min(1.,span/length_px);
	vec3 light = textureLod(room,SCREEN_UV,0.).rgb;
	float count = 1.;
	for(int i=1;i<=4;++i) {
		if (i>pairs) {
			break;
		}
		float offset = .5*float(i)/float(pairs);
		for(int side=-1;side<=1;side+=2) {
			vec2 uv = SCREEN_UV + travel*(offset*float(side));
			float d = textureLod(distance_buffer,uv,0.).r;
			// Reverse-Z is proportional to inverse distance. Suppress taps
			// across a foreground edge so they cannot erase a narrow clue.
			float error = abs(d-depth)/max(.00008,max(depth,d));
			float weight = (1.-.61*offset)*(1.-smoothstep(.055,.185,error));
			light += textureLod(room,uv,0.).rgb*weight;
			count += weight;
		}
	}
	ALBEDO = light/count;
	ALPHA = 1.;
}
