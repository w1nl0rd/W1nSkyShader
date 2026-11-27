
#version 150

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

in vec2 vScreen;
out vec4 fragColor;

float hash3(vec3 p) {
    p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    vec3 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash3(i), hash3(i + vec3(1,0,0)), u.x),
                   mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), u.x), u.y),
               mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), u.x),
                   mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), u.x), u.y), u.z);
}

vec3 worldDir() {
    float t = tan(radians(uFov) * 0.5);
    float aspect = uResolution.x / uResolution.y;
    return normalize(uCamRight * (vScreen.x * aspect * t)
                   + uCamUp * (vScreen.y * t)
                   + uCamForward);
}

float starLayer(vec3 dir, float density, float ts, out vec3 starColor) {
    vec3 c = floor(dir);
    vec3 f = fract(dir) - 0.5;

    starColor = vec3(0.0);
    if (hash3(c) < 1.0 - density) return 0.0;

    vec3 pos = (vec3(hash3(c + 1.7), hash3(c + 3.1), hash3(c + 5.9)) - 0.5) * 0.8;
    float size = 0.02 + 0.06 * hash3(c + 9.3);
    float phase = hash3(c + 11.7) * 6.28318;
    float tint = hash3(c + 15.3);

    starColor = tint < 0.33 ? vec3(0.55, 0.78, 1.0)
              : tint < 0.66 ? vec3(1.0, 0.86, 0.55)
              : vec3(1.0);

    float twinkle = 0.4 + 0.6 * (0.5 + 0.5 * sin(ts * (1.5 + hash3(c + 13.1) * 2.5) + phase));
    float d = length(f - pos);

    return smoothstep(size, 0.0, d) * twinkle;
}

void main() {
    vec3 dir = worldDir();
    float ts = uTime * uSpeed;

    vec3 col = vec3(0.02, 0.02, 0.05);

    float milkyBand = 1.0 - abs(dir.y * 0.7 + dir.x * 0.3 - 0.1);
    milkyBand = pow(clamp(milkyBand, 0.0, 1.0), 8.0);
    float milkyClouds = vnoise3(dir * uScale * 2.0);
    col += vec3(0.15, 0.18, 0.3) * milkyBand * milkyClouds;

    vec3 smallColor, mediumColor, bigColor;

    float small = starLayer(dir * 90.0, 0.35, ts, smallColor);
    float medium = starLayer(dir * 45.0, 0.18, ts, mediumColor) * 1.5;
    float big = starLayer(dir * 22.0, 0.10, ts, bigColor) * 2.5;

    vec3 starCol = smallColor * small + mediumColor * medium + bigColor * big;

    if (dot(uColor, uColor) > 0.000001) starCol *= uColor;

    col += starCol;
    col *= 0.6 + uIntensity * 40.0;

    float skyDist = mix(FogEnd, FogStart, clamp(dir.y, 0.0, 1.0));
    float fogValue = skyDist <= FogStart ? 0.0
                   : (skyDist < FogEnd ? smoothstep(FogStart, FogEnd, skyDist) : 1.0);
    col = mix(col, FogColor.rgb, fogValue * FogColor.a);

    fragColor = vec4(col, uAlpha);
}
