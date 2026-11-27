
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

vec3 sunset(vec3 d, float t) {
    float ty = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);
    vec3 horizon = vec3(1.00, 0.42, 0.18);
    vec3 mid = vec3(0.55, 0.18, 0.38);
    vec3 zenith = vec3(0.04, 0.06, 0.22);

    vec3 col = mix(horizon, mid, smoothstep(0.0, 0.35, ty));
    col = mix(col, zenith, smoothstep(0.35, 0.9, ty));

    vec3 sunDir = normalize(vec3(cos(t * 0.2), 0.05, sin(t * 0.2)));
    float sunScale = 64.0 * max(uScale, 0.001) / 5.0;
    float sunAmt = pow(clamp(dot(d, sunDir), 0.0, 1.0), sunScale);
    col += vec3(1.0, 0.85, 0.6) * sunAmt;

    if (dot(uColor, uColor) > 0.000001) {
        col *= uColor / max(max(uColor.r, max(uColor.g, uColor.b)), 0.0001);
    }

    return col;
}


void main() {
    vec3 d = worldDir();
    float t = uTime * uSpeed;
    vec3 col = sunset(d, t);

    col *= smoothstep(-0.15, 0.05, d.y);
    col *= max(uIntensity, 0.0) * 100.0;

    fragColor = vec4(col, uAlpha);
}
