shader_type spatial;
render_mode specular_schlick_ggx;

// Both hands, single opaque surface. Tints are authoring-space colours.
// The texture packs tangent detail in RG, oil and abrasion in BA.
uniform sampler2D hide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 complexion = vec3(.71,.55,.44);
uniform vec3 uniform_dye = vec3(.24,.27,.25);
uniform vec3 band = vec3(.48,.43,.32);
uniform int identity = 0;
uniform int finish = 0;
uniform float winded : hint_range(0.,1.) = 0.;
uniform float grip : hint_range(0.,1.) = 0.;
uniform float injury : hint_range(0.,1.) = 0.;
uniform vec3 radiant = vec3(0.);
uniform vec3 light_point = vec3(0.);
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

float arc_gauge(vec2 p, float turns) {
	float angle = atan(p.y,p.x+.0001)/TAU;
	float width = max(.035,fwidth(angle)*turns);
	return 1.-smoothstep(.032,.032+width,abs(fract(turns*angle)-.5));
}

vec3 badge(vec2 uv) {
	float r = length(uv);
	float ticks = (arc_gauge(uv,36.)*.51*smoothstep(.71,.75,r)+arc_gauge(uv,12.)*smoothstep(.55,.59,r));
	vec3 dial = mix(vec3(.32,.273,.186),vec3(.551,.48,.36),smoothstep(.42,.64,r));
	dial *= 1.-.86*min(1.,ticks);
	float needle = mix(2.69,.485,winded);
	vec2 axis = vec2(cos(needle),sin(needle));
	vec2 local = vec2(dot(uv,axis),dot(uv,vec2(-axis.y,axis.x)));
	float arrow = (1.-smoothstep(.015,.048,abs(local.y)))*smoothstep(-.21,-.16,local.x)*(1.-smoothstep(.72,.79,local.x));
	dial = mix(dial,vec3(.23,.021,.011),max(arrow,1.-smoothstep(.085,.116,r)));
	dial *= 1.-.76*smoothstep(.78,.89,r);
	float arc = (1.-smoothstep(.01,.21,abs(uv.y-.23*uv.x+.39+.21*r)))*.21;
	return dial+vec3(.53,.69,.74)*arc;
}

void fragment() {
	vec4 grain = texture(hide,UV);
	vec4 weather = texture(hide,UV*.496+vec2(.25,.667));
	float tag = round(UV2.x);
	float wear = UV2.y;
	float shine = .29;
	float metal = 0.;
	float roughness = .55;
	float strength = .72;
	float dirt = smoothstep(.15,.83,weather.b+.29*grain.a);
	float fray = smoothstep(.28,.92,grain.a*.77+wear*.46);
	vec3 dye = COLOR.rgb;
	float footprint = max(fwidth(UV.x),fwidth(UV.y));
	float close = 1.-smoothstep(.003,.023,footprint);
	float fine = sin(602.*UV.x+2.7*sin(411.*UV.y))*cos(461.*UV.y+grain.g);
	if (tag==1. || tag==8.) {
		vec3 cloth = tag==1. ? uniform_dye : band;
		if (tag==8. && finish>0) {
			cloth = finish==1 ? vec3(.68,.62,.49) : (finish==2 ? vec3(.21,.41,.38) : vec3(.46,.29,.35));
		}
		float twill = .12*sin((UV.x+.72*UV.y)*275.+2.*weather.r)+.19*fine;
		if (tag==8.) {
			float seam = abs(sin(UV.y*42.+.15*sin(81.*UV.x)));
			if (identity==0 && local_point.x<0.) {
				cloth = mix(cloth,vec3(.69,.651,.533),1.-smoothstep(.65,.86,seam));
			}
			if (identity==2) {
				float tape = smoothstep(.67,.91,sin(17.*UV.y-2.7*UV.x));
				cloth = mix(cloth,vec3(.47,.418,.32),tape);
			}
			cloth *= .83+.11*seam;
		}
		dye *= cloth*(.81+twill*close+.34*grain.b);
		dye += vec3(.118,.087,.048)*fray;
		roughness = .82-.19*dirt;
		shine = .15;
		strength = .84;
	} else if (tag==4. || tag==5.) {
		float flesh = smoothstep(.21,.73,weather.b);
		vec3 skin = complexion*mix(vec3(.73,.65,.59),vec3(1.11,1.02,.93),flesh);
		float blood = smoothstep(.55,.79,.42*grain.b+.56*weather.a+.29*injury);
		float folds = sin(UV.y*238.+.83*sin(108.*UV.x)+2.5*weather.b);
		float crease = smoothstep(.71,.96,folds)*close;
		vec3 nail = mix(complexion,vec3(.86,.738,.612),.57);
		dye *= tag==5. ? nail : skin;
		dye *= 1.-vec3(.19,.62,.57)*blood-.13*crease-.17*(grain.a-.21);
		dye *= .86+.34*grain.b+.067*close*fine;
		roughness = (tag==4. ? .49-.095*winded : .31)+.063*crease;
		shine = .36;
		strength = tag==5. ? .155 : .27;
	} else if (tag==6.) {
		metal = .89;
		roughness = .286+grain.a*.31;
		dye = mix(dye,vec3(.125,.14,.123),grain.a*.72);
		strength = .36;
	} else if (tag==7.) {
		roughness = .795;
		dye *= .59+.39*grain.b;
		strength = .49;
	} else if (tag==9.) {
		roughness = .22;
		shine = .49;
		dye = badge(UV)*(.91+.21*grain.b);
		strength = .08;
	} else {
		// Pressure polishes the raised grain. Oil gathers around the
		// seam. Bare patches expose the pale layer underneath the dye.
		vec3 edge = vec3(.69,.493,.314);
		float bright = .85+.15*float(identity%4)/3.;
		dye = mix(dye*bright,edge,fray*.46);
		dye *= mix(.49,1.41,grain.b)*(.875+.24*weather.b);
		dye *= 1.-.34*smoothstep(.39,.72,dirt)*(.53+.47*weather.a);
		roughness = .57-.19*wear-.074*winded+.24*grain.a-.081*grip*wear;
		shine = .36+.075*wear;
		if (tag==3.) {
			dye *= .79;
			roughness += .112;
		}
		if (tag==10.) {
			roughness += .035;
			shine = .43;
		}
	}
	// A soft frontal bounce keeps the silhouettes legible below the HUD.
	// Only the receiving hand sees the light from carried glass or embers.
	vec2 slope = (grain.rg*2.-1.)*strength;
	vec3 normal = normalize(NORMAL+slope.x*TANGENT+slope.y*BINORMAL);
	float facing = max(0.,dot(normal,normalize(vec3(-.26,.85,.39))));
	float roll = pow(1.-clamp(dot(normal,VIEW),0.,1.),2.);
	float gleam = pow(max(0.,dot(normal,normalize(VIEW+vec3(-.36,.91,.41)))),13.)*(1.-roughness);
	vec3 distance_to_object = light_point-local_point;
	float d = length(distance_to_object);
	float tint = (1.-smoothstep(.058,.239,d))*(.32+.68*max(0.,dot(normal,normalize(distance_to_object+vec3(.0001)))));
	vec3 ambient = vec3(.361,.394,.43)+vec3(.356,.386,.421)*facing;
	vec3 gloss = vec3(.48,.535,.576)*(.183*gleam+.071*roll);
	if (!OUTPUT_IS_SRGB) {
		dye = pow(max(dye,vec3(0.)),vec3(2.2));
		gloss *= .184;
		ambient *= .71;
	}
	ALBEDO = dye;
	ROUGHNESS = clamp(roughness,.18,.94);
	SPECULAR = shine;
	METALLIC = metal;
	NORMAL_MAP = vec3(slope,1.)*.5+.5;
	EMISSION = dye*ambient+gloss+radiant*tint*(dye*.57+vec3(.038));
	if (tag==4.) {
		BACKLIGHT = dye*vec3(.35,.185,.13);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		SSS_STRENGTH = .19;
#endif
	}
}
