
#version 150

in vec2 vScreen;
out vec4 fragColor;

uniform float uTime;
uniform vec2 uResolution;
uniform vec3 uColor;
uniform float uAlpha;
uniform float uSpeed;
uniform float uScale;
uniform float uIntensity;
uniform vec3 uCamRight;
uniform vec3 uCamUp;
uniform vec3 uCamForward;
uniform float uFov;
uniform float FogStart;
uniform float FogEnd;
uniform vec4 FogColor;
uniform int FogShape;

vec3 worldDir() {
    float t = tan(radians(uFov) * 0.5);
    float aspect = uResolution.x / uResolution.y;
    return normalize(uCamRight * (vScreen.x * aspect * t)
                   + uCamUp * (vScreen.y * t)
                   + uCamForward);
}

vec3 aurora(vec3 d, float t) {
    float y = d.y;
    float band = 0.0;

    float scale = 5.0 / max(uScale, 0.001);
    vec3 p = vec3(d.x * scale, d.y, d.z * scale);

    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float phase = p.x * (4.5 + fi * 1.8) + p.z * (1.2 + fi * 0.6);
        float w = sin(phase + t * (0.6 + fi * 0.15)) * 0.25
                + cos(p.z * (6.9 - fi * 0.9) - p.x * 4.5 - t * 0.4) * 0.15;

        band += exp(-pow((y - w - 0.2 - fi * 0.05) * 6.0, 2.0)) * (0.8 - fi * 0.12);
    }

    vec3 col = mix(vec3(0.02, 0.05, 0.12), vec3(0.0), smoothstep(0.0, 0.6, y));

    vec3 green = vec3(0.2, 1.0, 0.5);
    vec3 violet = vec3(0.6, 0.3, 1.0);

    if (dot(uColor, uColor) > 0.000001) {
        float maxChannel = max(max(uColor.r, uColor.g), uColor.b);
        vec3 base = uColor / max(maxChannel, 0.0001);
        green = base;
        violet = mix(base, base.gbr, 0.65);
    }

    col += green * band;
    col += violet * band * smoothstep(0.0, 0.4, y);

    return col;
}

void main() {
    vec3 d = worldDir();
    float t = uTime * uSpeed;
    vec3 col = aurora(d, t);

    col *= smoothstep(-0.15, 0.05, d.y);
    col *= max(uIntensity, 0.0) * 100.0;

    float skyDist = mix(FogEnd, FogStart, clamp(d.y, 0.0, 1.0));
    float fogValue = skyDist <= FogStart ? 0.0
                   : (skyDist < FogEnd ? smoothstep(FogStart, FogEnd, skyDist) : 1.0);
    col = mix(col, FogColor.rgb, fogValue * FogColor.a);

    fragColor = vec4(col, uAlpha);
}
