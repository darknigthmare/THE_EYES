shader_type canvas_item;
uniform float danger : hint_range(0.0,1.0) = 0.0;
uniform float strength : hint_range(0.0,1.0) = 0.6;
uniform float outage : hint_range(0.0,1.0) = 0.0;
uniform float face : hint_range(0.0,3.0) = 0.0;
uniform float frost : hint_range(0.0,1.0) = 0.0;
uniform sampler2D ice : repeat_enable, filter_linear_mipmap;
uniform float blink : hint_range(0.0,1.0) = 0.0;
void fragment() {
    vec2 uv = UV * 2.0 - 1.0;
    float vignette = smoothstep(0.25, 1.5, length(uv));
    vec3 tint = mix(vec3(0.01, 0.025, 0.032), vec3(0.22, 0.025, 0.018), danger);
    COLOR = vec4(tint, vignette * (0.38 + danger * 0.36) * strength);
    if (outage > 0.0) {
        float darkness = outage * (.31 + .23 * vignette);
        COLOR = vec4(mix(COLOR.rgb, vec3(.007,.009,.012),outage),max(COLOR.a,darkness));
    }
    if (frost > 0.0) {
        vec2 grain = uv*vec2(1.7,1.);
        vec3 flakes = texture(ice,grain*.78).rgb;
        float cracks = texture(ice,grain*3.13+(flakes.gb-.5)*.084).r;
        float distance_to_rim = max(abs(uv.x),abs(uv.y));
        float chill = smoothstep(1.-.19*frost,1.033,distance_to_rim+.078*(flakes.g-.62));
        float crystal = 1.-smoothstep(.0,.13,abs(flakes.r-.29)+.046*cracks);
        float rime = .28*frost*chill*(.22+.42*cracks+.81*crystal);
        COLOR = vec4(mix(COLOR.rgb,vec3(.47,.59,.63),rime*2.35),max(COLOR.a,rime));
    }
    if (face > .5) {
        // A faint double seal sits behind the HUD. The view and FOV stay
        // intact at the joins and when reduced motion disables it.
        vec2 rim = abs(uv);
        float arc = length(vec2((rim.x-.36)*1.21, rim.y));
        float amount = smoothstep(.87,1.24,arc);
        float welt = 1.-smoothstep(.0,.018,abs(arc-1.08));
        vec3 lining = face < 1.5 ? vec3(.16,.095,.051) : (face < 2.5 ? vec3(.1,.135,.152) : vec3(.38,.235,.093));
        COLOR.rgb = mix(COLOR.rgb, lining, welt*.45+.09*amount);
        COLOR.a = min(.93,COLOR.a+.25*amount);
    }
    if (blink > 0.0) {
        float opening = (1.0 - blink) * (1.4 - 0.35 * uv.x * uv.x);
        float lid = smoothstep(opening - 0.03, opening + 0.03, abs(uv.y));
        COLOR = mix(COLOR, vec4(0.012, 0.022, 0.028, 1.0), lid);
    }
}

