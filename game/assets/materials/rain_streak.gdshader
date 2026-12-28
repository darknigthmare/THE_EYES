shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

// Long axis follows velocity. Only the transverse axis faces the lens.
uniform vec3 silver : source_color = vec3(.631,.736,.797);
varying float strength;
void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	vec3 horizontal = normalize(cross(axis,normalize(CAMERA_POSITION_WORLD-centre)) + vec3(.00001));
	vec3 position = centre + axis*VERTEX.y + horizontal*VERTEX.x;
	float distance_to_view = length(CAMERA_POSITION_WORLD-centre);
	strength = smoothstep(.46,2.,distance_to_view)*(1.-smoothstep(20.,32.,distance_to_view));
	strength *= smoothstep(.06,.48,centre.y)*(1.-smoothstep(11.,13.,centre.y));
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(position,1.);
}

void fragment() {
	float edge = 1.-smoothstep(.1,.5,abs(UV.x-.5));
	float fall = (.16+.84*UV.y)*smoothstep(.0,.25,UV.y)*(1.-smoothstep(.87,1.,UV.y));
	ALBEDO = silver;
	ALPHA = edge*fall*strength*.49;
}
