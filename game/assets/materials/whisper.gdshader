shader_type spatial;

// Opaque enamelled glass. Three layers of the internal fault catch the
// viewer at slightly different angles, without a screen-read pass.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D etched : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float mark = 0.0;

void fragment() {
	vec2 uv = UV*vec2(2.,1.)+vec2(.13*mark,.0);
	vec3 incident = normalize(vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL)));
	float rim = pow(1.-clamp(incident.z,0.,1.),2.);
	float cracks = texture(patina,uv).r;
	float cloud = texture(patina,uv+incident.xy*.047).g;
	float depth = texture(patina,uv*.5+incident.xy*.092).r;
	float milk = smoothstep(.18,.7,cloud*.74+.48*depth);
	float line = UV.y+.086*sin(2.*TAU*UV.x+mark)+.042*sin(3.*TAU*UV.x);
	float band = 1.-smoothstep(.013,.018,abs(line-.47));
	band += 1.-smoothstep(.002,.006,abs(abs(line-.47)-.028));
	vec3 oxide = vec3(.32,.204,.082)*(.52+cracks);
	vec3 shell = mix(vec3(.016,.047,.046),vec3(.22,.39,.33),milk);
	ALBEDO = mix(shell,oxide,band);
	SPECULAR = .71;
	METALLIC = band*.71;
	ROUGHNESS = .18+.24*cracks+.18*band;
	NORMAL_MAP = texture(etched,uv).rgb;
	NORMAL_MAP_DEPTH = .13+.34*band;
	vec3 glow = vec3(.36,.78,.68)*(.11+milk*.41+rim*.4);
	EMISSION = glow*(1.-band);
}
