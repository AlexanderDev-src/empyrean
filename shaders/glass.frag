#version 440
// Liquid glass in the shape of "mask" (white on nothing), lying on the wallpaper.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float depth;    // how far in from its edge the shape is rounded, in pixels
    float solid;    // 0 only bends what is behind, 1 is plain tint
    float frost;    // blur of what is behind, in pixels
    vec2 area;      // size of this item
    vec2 origin;    // where it is on the screen
    vec2 size;      // of the screen
    vec4 tint;
};
layout(binding = 1) uniform sampler2D mask;
layout(binding = 2) uniform sampler2D wall;

void main() {
    vec2 uv = qt_TexCoord0;
    float a = texture(mask, uv).a;
    // Which way is out, from how much of the shape is on each side.
    vec2 lean = vec2(0.0);
    float full = 0.0;
    for (int i = 0; i < 24; i++) {
        float w = float(i) * 0.7854 + float(i / 8) * 0.26;
        vec2 dir = vec2(cos(w), sin(w));
        float m = texture(mask, uv + dir * depth * (float(i / 8) + 1.0) / 3.0 / area).a;
        lean -= dir * m;
        full += m;
    }
    lean /= 12.0;
    float side = clamp(1.0 - full / 24.0, 0.0, 1.0); // 0 in the middle, towards 1 at an edge
    float steep = min(length(lean), 1.0);

    vec2 at = (origin + uv * area - lean * depth * 1.7) / size;
    vec3 behind = vec3(0.0);
    float lod = max(0.0, log2(max(frost, 1.0)) - 1.0);
    for (int i = 0; i < 12; i++) {
        float w = float(i) * 2.39996;
        vec2 o = vec2(cos(w), sin(w)) * sqrt((float(i) + 0.5) / 12.0) * frost;
        behind += textureLod(wall, clamp(at + o / size, vec2(0.001), vec2(0.999)), lod).rgb;
    }
    behind /= 12.0;
    vec3 color = mix(behind * 1.08, tint.rgb, solid);

    // Light from the upper left: bright there, a weaker echo on the far side, darker between.
    float facing = dot(lean, normalize(vec2(-0.45, -0.9)));
    color += side * (0.10 + steep * (1.5 * max(facing, 0.0) + 0.75 * max(-facing, 0.0)));
    fragColor = vec4(clamp(color, 0.0, 1.0) * a, a) * qt_Opacity;
}
