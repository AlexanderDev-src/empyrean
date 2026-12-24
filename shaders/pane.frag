#version 440
// A pane of liquid glass that comes down over the desktop. Both pictures stay where they are; only
// the glass moves. Near its lower edge it is a lens, further in it is frosted, and there the
// wallpaper comes up through it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float shown;    // 0 all desktop, 1 all lock screen
    vec2 size;      // of the screen, in pixels
};
layout(binding = 1) uniform sampler2D desk;
layout(binding = 2) uniform sampler2D wall;

const float LENS = 90.0; // how far in from the edge the glass bends light

vec3 frosted(sampler2D t, vec2 uv, float r) {
    vec3 sum = vec3(0.0);
    float lod = max(0.0, log2(max(r, 1.0)) - 1.0);
    for (int i = 0; i < 16; i++) { // points on a spiral, so no direction shows
        float a = float(i) * 2.39996;
        vec2 o = vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 16.0) * r;
        sum += textureLod(t, clamp(uv + o / size, vec2(0.001), vec2(0.999)), lod).rgb;
    }
    return sum / 16.0;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float x = uv.x - 0.5;
    // The edge is a little bowed, and flat again at both ends of the way.
    float bow = 46.0 * sin(3.14159 * shown) * (1.0 - 4.0 * x * x);
    float edge = shown * (size.y + LENS + 60.0) - 60.0 + bow;
    float d = edge - uv.y * size.y;

    if (d <= 0.0) {
        float shade = 0.30 * exp(d / 34.0) * smoothstep(0.0, 0.06, shown);
        fragColor = vec4(texture(desk, uv).rgb * (1.0 - shade), 1.0) * qt_Opacity;
        return;
    }

    float t = clamp(d / LENS, 0.0, 1.0);
    float slope = (1.0 - t) / max(sqrt(1.0 - (1.0 - t) * (1.0 - t)), 0.16); // side of a round edge
    float bend = 15.0 * slope * (1.0 - t);
    vec2 up = vec2(0.0, -bend / size.y);
    float r = 34.0 * smoothstep(0.1, 1.0, t);

    float through = max(smoothstep(LENS * 0.7, LENS + size.y * 0.5, d), smoothstep(0.72, 1.0, shown));
    vec3 color = vec3(0.0);
    if (through < 1.0) {
        vec3 behind = frosted(desk, uv + up, r);
        if (t < 0.6) { // red bends least and blue most, which gives the edge its thin rainbow
            behind.r = frosted(desk, uv + up * 0.86, r).r;
            behind.b = frosted(desk, uv + up * 1.16, r).b;
        }
        color = mix(behind * 1.05 + 0.03, vec3(1.0), 0.07);
    }
    if (through > 0.0) {
        float clearing = 34.0 * (1.0 - smoothstep(0.5, 1.0, through));
        color = mix(color, clearing > 0.5 ? frosted(wall, uv + up, clearing) : texture(wall, uv + up).rgb, through);
    }

    float rim = exp(-d / 1.8) * 0.95 + exp(-abs(d - 9.0) / 6.0) * 0.20;
    float glint = 0.55 + 0.45 * sin(uv.x * 5.0 + shown * 7.0); // light runs along it as it moves
    color += rim * glint * (1.0 - smoothstep(0.9, 1.0, shown));
    fragColor = vec4(color, 1.0) * qt_Opacity;
}
