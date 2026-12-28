shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Thin glass over the captive whisper. The meniscus follows the same
// reading as the solid float. No framebuffer copy or refraction pass.
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform float charge : hint_range(0.,1.) = 0.;

varying float local_height;

void vertex() {
	local_height = VERTEX.y;
}

void fragment() {
	vec2 sample_position = UV*vec2(1.0,1.52);
	vec3 marks = texture(wear,sample_position).rgb;
	float dirt = texture(wear,UV*4.74).g;
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.3);
	float film = smoothstep(.47,.79,marks.g*.81+dirt*.19);
	float y = -.366+.706*charge-local_height;
	float water = smoothstep(-.003,.003,y);
	float lip = 1.-smoothstep(.0,.012,abs(y));
	vec3 tint = mix(vec3(.147,.154,.131),vec3(.056,.178,.152),water);
	ALBEDO = tint*(.78+.22*marks.g)+vec3(.18,.16,.12)*film;
	EMISSION = vec3(.12,.244,.21)*(charge*(water*.21+lip)+rim*.12);
	ALPHA = clamp(.082+film*.24+rim*.62+water*.24+lip*.48,.06,.93);
	ROUGHNESS = .11+.23*film;
	SPECULAR = .71;
}
