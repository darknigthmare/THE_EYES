shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

// Each shaft is a bounded volume. Integrate up to the nearest opaque surface,
// including when the camera or the surface is inside the shaft.
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint : source_color = vec3(0.52, 0.73, 0.80);
varying vec3 local_eye;
varying vec3 local_exit;

void vertex() {
    local_eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
    local_exit = VERTEX;
}

void fragment() {
    float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    depth = depth * 2.0 - 1.0;
#endif
    vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
    float stop = min(1.0, hit.z / (hit.w * VERTEX.z));
    vec3 ray = local_exit - local_eye;
    // The box spans [-1, 1]. Each entry plane lies two units from its exit plane.
    vec3 t = 1.0 - (vec3(1.0) + sign(ray) * local_exit) / max(abs(ray), vec3(0.00001));
    float start = max(0.0, max(t.x, max(t.y, t.z)));
    if (stop <= start) {
        discard;
    }
    float density = 0.0;
    // Short segments warrant fewer samples. Stop integrating as soon
    // as the depth buffer clips the volume to a narrow strip.
    float span = (stop - start) * length(VERTEX);
    int taps = (span < 1.6) ? 3 : 6;
    for (int i = 0; i < taps; i++) {
        vec3 p = local_eye + ray * mix(start, stop, (float(i) + 0.5) / float(taps));
        float radial = 1.0 - smoothstep(0.0, 1.0, length(p.xz) * (1.3 + 0.3 * p.y));
        float ends = smoothstep(-1.0, -0.5, p.y) * (1.0 - smoothstep(0.75, 1.0, p.y));
        float ribs = 0.75 + 0.25 * sin(p.x * 17.0 + p.z * 5.0);
        density += radial * ends * ribs;
    }
    ALBEDO = tint;
    ALPHA = min(0.24, density * span * (0.080 / float(taps)));
}
