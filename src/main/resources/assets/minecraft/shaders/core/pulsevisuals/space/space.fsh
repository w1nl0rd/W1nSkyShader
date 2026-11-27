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


float n3(vec3 p) {
    return sin(p.x * 3.0 + sin(p.y * 2.7 + p.z * 1.3))
         * cos(p.y * 1.1 + cos(p.x * 2.3 + p.z * 0.7));
}

float fbm3(vec3 p) {
    float v = 0.0;
    float a = 1.0;
    for (int i = 0; i < 6; i++) {
        v += n3(p) * a;
        p *= 2.0;
        a *= 0.5;
    }
    return v;
}

vec3 hash33(vec3 p) {
    p = vec3(
        dot(p, vec3(127.1, 311.7, 74.7)),
        dot(p, vec3(269.5, 183.3, 246.1)),
        dot(p, vec3(113.5, 271.9, 124.6))
    );
    return -1.0 + 2.0 * fract(sin(p) * 43758.5453);
}

vec3 buildSide(vec3 axis) {
    vec3 up = abs(axis.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
    return normalize(cross(axis, up));
}

vec3 stellarColor(float temp) {
    if (temp < 0.25)      return vec3(1.00, 0.55, 0.35);   // M red dwarf
    else if (temp < 0.45) return vec3(1.00, 0.82, 0.55);   // K orange
    else if (temp < 0.65) return vec3(1.00, 0.97, 0.85);   // G yellow (sun-like)
    else if (temp < 0.85) return vec3(0.95, 0.96, 1.00);   // F/A white
    else                  return vec3(0.72, 0.85, 1.00);   // B/O blue
}

vec3 realStarfield(vec3 d, float t) {
    vec3 col = vec3(0.0);

    // === Layer 1: faint dust stars — VERY dense, sub-pixel sparkle ===
    {
        vec3 dS = d * 120.0;
        vec3 g = floor(dS);
        vec3 f = fract(dS);
        for (int x = -1; x <= 1; x++) {
            for (int y = -1; y <= 1; y++) {
                for (int z = -1; z <= 1; z++) {
                    vec3 nb = vec3(float(x), float(y), float(z));
                    vec3 h3 = hash33(g + nb + 17.3);
                    float density = (h3.x + 1.0) * 0.5;
                    if (density < 0.72) continue;
                    vec3 starPos = nb + (h3 * 0.5 + 0.5) - f;
                    float dist = length(starPos);
                    float intensity = smoothstep(0.04, 0.0, dist) * (density - 0.72) / 0.28;
                    vec3 sc = stellarColor((h3.z + 1.0) * 0.5);
                    col += sc * intensity * 0.45;
                }
            }
        }
    }

    // === Layer 2: small visible stars — tiny pinpricks, many of them ===
    {
        vec3 dS = d * 60.0;
        vec3 g = floor(dS);
        vec3 f = fract(dS);
        for (int x = -1; x <= 1; x++) {
            for (int y = -1; y <= 1; y++) {
                for (int z = -1; z <= 1; z++) {
                    vec3 nb = vec3(float(x), float(y), float(z));
                    vec3 h3 = hash33(g + nb + 41.1);
                    float density = (h3.x + 1.0) * 0.5;
                    if (density < 0.86) continue;
                    vec3 starPos = nb + (h3 * 0.5 + 0.5) - f;
                    float dist = length(starPos);
                    float bright = pow((density - 0.86) / 0.14, 1.5);
                    float size = 0.025 + bright * 0.020;     // much smaller than before
                    float intensity = smoothstep(size, 0.0, dist);
                    if (intensity <= 0.0) continue;
                    float tw = 0.75 + 0.25 * sin(t * (1.5 + abs(h3.y) * 1.5) + density * 70.0);
                    intensity *= max(tw, 0.0);
                    vec3 sc = stellarColor((h3.z + 1.0) * 0.5);
                    col += sc * intensity * bright * 1.8;
                }
            }
        }
    }

    // === Layer 3: bright hero stars — rare, small core + tight soft glow ===
    {
        vec3 dS = d * 22.0;
        vec3 g = floor(dS);
        vec3 f = fract(dS);
        for (int x = -1; x <= 1; x++) {
            for (int y = -1; y <= 1; y++) {
                for (int z = -1; z <= 1; z++) {
                    vec3 nb = vec3(float(x), float(y), float(z));
                    vec3 h3 = hash33(g + nb + 73.5);
                    float density = (h3.x + 1.0) * 0.5;
                    if (density < 0.94) continue;
                    vec3 starPos = nb + (h3 * 0.5 + 0.5) - f;
                    float dist = length(starPos);
                    float bright = pow((density - 0.94) / 0.06, 1.3);
                    float size = 0.030 + bright * 0.025;     // small core
                    float core = smoothstep(size, 0.0, dist);
                    float glow = exp(-dist * dist * 220.0) * 0.40;   // TIGHT halo (was 45)
                    float intensity = core + glow;
                    if (intensity <= 0.0) continue;
                    float tw = 0.80 + 0.20 * sin(t * (1.0 + abs(h3.y) * 1.2) + density * 40.0);
                    intensity *= max(tw, 0.4);
                    vec3 sc = stellarColor((h3.z + 1.0) * 0.5);
                    col += sc * intensity * bright * 3.0;

                    // Diffraction spikes only on the very brightest hero stars
                    if (bright > 0.80 && dist < 0.10) {
                        float spikeH = exp(-abs(starPos.y) * 280.0) * exp(-abs(starPos.x) * 25.0);
                        float spikeV = exp(-abs(starPos.x) * 280.0) * exp(-abs(starPos.y) * 25.0);
                        col += sc * (spikeH + spikeV) * bright * 0.50;
                    }
                }
            }
        }
    }

    return col;
}

vec3 nebulaCloud(vec3 d, vec3 center, float radiusRad,
                 vec3 emissionCol, vec3 reflectionCol, float seed, float t) {
    float c = dot(d, center);
    // Quick reject: anything more than `radius` away contributes nothing.
    float cosLimit = cos(radiusRad);
    if (c < cosLimit) return vec3(0.0);

    float ang = acos(clamp(c, -1.0, 1.0));
    float falloff = 1.0 - ang / radiusRad;          // 0 at edge, 1 at centre
    falloff = pow(max(falloff, 0.0), 2.5);          // strongly concentrated centre, soft edge

    // Sample noise in the cloud's local tangent plane so the structure stays put
    vec3 right = buildSide(center);
    vec3 up    = normalize(cross(center, right));
    vec3 perp  = d - center * c;
    vec2 uv    = vec2(dot(perp, right), dot(perp, up));

    // Lower frequencies → softer, less grainy structure
    vec3 p1 = vec3(uv * 3.0,  seed);
    vec3 p2 = vec3(uv * 6.0,  seed + 3.1);
    vec3 p3 = vec3(uv * 10.0, seed + 7.7);
    float n1 = fbm3(p1 + vec3(t * 0.01, 0.0, 0.0));
    float n2 = fbm3(p2);
    float n3 = fbm3(p3);
    float density = n1 * 0.55 + n2 * 0.30 + n3 * 0.15;
    density = max(density + 0.1, 0.0);
    density = smoothstep(0.0, 0.5, density);        // smooth out abrupt transitions
    density = pow(density, 1.2) * falloff;          // gentler contrast for soft edges

    // Two-component lighting: bright cores + diffuse outer halo
    float cores = smoothstep(0.25, 0.85, density);
    float halo  = smoothstep(0.02, 0.40, density) - cores * 0.6;

    // Saturated Hubble-style colours — generous contribution so the nebulae
    // pop against the deep-space black background.
    vec3 col = vec3(0.0);
    col += emissionCol   * halo  * 1.6;
    col += reflectionCol * cores * 2.4;
    col += emissionCol * reflectionCol * cores * halo * 2.8;  // mixing-zone glow

    // Dark dust lanes within the cloud
    float dustNoise = fbm3(p2 * 1.7);
    col *= 0.7 + 0.6 * dustNoise;
    return col;
}

vec3 realMilkyWay(vec3 d) {
    vec3 axis = normalize(vec3(0.4, 0.75, 0.5));
    float bandDist = abs(dot(d, axis));
    float band = exp(-pow(bandDist * 4.5, 2.0));

    // Galactic centre bulge
    vec3 centerDir = normalize(vec3(-0.55, 0.25, 0.78));
    float toCenter = max(dot(d, centerDir), 0.0);
    float bulge = pow(toCenter, 3.5) * 3.0;

    vec3 col = vec3(0.0);
    col += vec3(0.30, 0.32, 0.45) * band * 0.40;
    col += vec3(1.00, 0.78, 0.45) * band * bulge * 0.60;

    // Soft pink-purple tinge along the band away from the centre
    float awayFromCenter = pow(1.0 - toCenter, 2.0);
    col += vec3(0.35, 0.18, 0.32) * band * awayFromCenter * 0.25;

    // Dust lanes — softer dark streaks (wider smoothstep, lighter occlusion)
    vec3 dustP = d * 12.0;
    float dust = fbm3(dustP) * 0.6 + fbm3(dustP * 2.1) * 0.4;
    float dustMask = smoothstep(0.15, 0.65, dust) * band;
    col *= 1.0 - dustMask * 0.55;
    return col;
}

vec3 cosmosSun(vec3 d, vec3 sunDir, float t) {
    float a = max(dot(d, sunDir), 0.0);
    float core = pow(a, 1800.0);
    float chromosphere = pow(a, 250.0) * 0.55;
    float corona = pow(a, 22.0) * 0.18;
    float flare = pow(a, 5.0) * 0.04;
    vec3 col = vec3(1.0, 0.97, 0.85) * core * 3.0;
    col += vec3(1.0, 0.7, 0.3) * chromosphere;
    col += vec3(1.0, 0.45, 0.15) * corona;
    col += vec3(0.6, 0.3, 0.1) * flare;
    float surf = fbm3(d * 10.0 + t * 0.3);
    col += vec3(0.6, 0.2, 0.0) * pow(a, 800.0) * surf * 0.6;
    return col;
}

vec3 realPlanet(vec3 d, vec3 dir, vec3 sunDir, float angRadius,
                vec3 colorA, vec3 colorB, vec3 atmosCol,
                float seed, float t, bool isTerrestrial) {
    float c = dot(d, dir);
    float cosSurf = cos(angRadius);
    float cosAtm  = cos(angRadius * 1.07);
    if (c < cosAtm) return vec3(0.0);

    // Build a tangent frame on the planet so noise samples are stable
    vec3 right = buildSide(dir);
    vec3 up    = normalize(cross(dir, right));
    vec3 perp  = d - dir * c;
    vec2 uv    = vec2(dot(perp, right), dot(perp, up));

    // Sunlight direction in the planet's tangent frame
    float ndotl = max(dot(d, sunDir), 0.0);
    float litSoft = pow(ndotl, 0.7);

    // Atmosphere ring outside the surface disk
    if (c < cosSurf) {
        float ring = smoothstep(cosAtm, cosSurf, c);
        // Scattering: brighter on day side, almost invisible at night
        return atmosCol * ring * (0.15 + 0.85 * litSoft);
    }

    // === Inside the planet disk ===
    vec3 surfP = vec3(uv * 6.0, seed);
    vec3 surfCol;
    if (isTerrestrial) {
        float elev = fbm3(surfP);
        float land = smoothstep(0.0, 0.18, elev);
        surfCol = mix(colorA, colorB, land);
        // Highlands tint
        surfCol = mix(surfCol, colorB * 0.7, smoothstep(0.25, 0.5, elev));
    } else {
        // Gas giant — strong horizontal bands with turbulent jet streams
        float bandLat = uv.y * 9.0;
        float jets    = fbm3(vec3(uv.x * 4.0, uv.y * 12.0, seed));
        float band    = sin(bandLat + jets * 1.8 + seed) * 0.5 + 0.5;
        surfCol = mix(colorA, colorB, band);
        // Storm spots
        float storm = fbm3(surfP * 3.0);
        surfCol = mix(surfCol, colorB * 1.15, smoothstep(0.55, 0.8, storm) * 0.5);
    }

    // Drifting cloud layer
    float clouds = fbm3(surfP * 1.7 + vec3(t * 0.04, 0.0, 0.0));
    clouds = smoothstep(0.38, 0.62, clouds);
    float cloudAmount = isTerrestrial ? 0.55 : 0.25;
    surfCol = mix(surfCol, vec3(0.96, 0.96, 0.98), clouds * cloudAmount);

    // Day-night lighting with smooth terminator
    vec3 nightCol = isTerrestrial ? vec3(0.04, 0.03, 0.02) : vec3(0.02, 0.01, 0.03);
    surfCol = mix(nightCol, surfCol * (0.25 + 0.85 * litSoft), litSoft);

    // Limb darkening (subtle fade at the edge of the disk)
    float limbT = (c - cosSurf) / max(1.0 - cosSurf, 1e-5);
    surfCol *= mix(0.6, 1.0, sqrt(clamp(limbT, 0.0, 1.0)));

    // Atmospheric scattering forward-glow at the day-side limb (only terrestrial)
    if (isTerrestrial) {
        float edge = 1.0 - clamp(limbT, 0.0, 1.0);
        surfCol += atmosCol * pow(edge, 2.5) * litSoft * 0.7;
    }
    return surfCol;
}

float planetCoverage(vec3 d, vec3 dir, float angRadius) {
    float c = dot(d, dir);
    float cosSurf = cos(angRadius);
    // Tiny anti-aliased edge so the disk boundary is smooth at single-pixel level
    float aa = (1.0 - cosSurf) * 0.04;
    return smoothstep(cosSurf - aa, cosSurf + aa, c);
}

vec3 bendLight(vec3 d, vec3 bhDir, float rs, float t) {
    float c = dot(d, bhDir);
    float angSep = acos(clamp(c, -1.0, 1.0));
    if (angSep > 0.55 || angSep < 0.001) return d;

    // Base Schwarzschild-ish bending (light bends *away* from BH direction)
    float bend = rs * 1.3 / max(angSep, rs * 0.6);
    bend = clamp(bend, 0.0, 0.5);
    bend *= smoothstep(0.55, 0.12, angSep);

    // Spacetime ripples — bending strength oscillates as a function of
    // distance to the BH and time. Background image visibly ripples outward.
    float ripple = sin(angSep * 28.0 - t * 1.2) * 0.16
                 + sin(angSep * 14.0 + t * 0.7) * 0.08;
    bend *= 1.0 + ripple;

    vec3 perpDir = normalize(d - bhDir * c);

    // Frame-dragging: slowly rotate the perpendicular direction around bhDir,
    // so the lensed background appears to be swept around the black hole.
    vec3 bhT = buildSide(bhDir);
    vec3 bhB = normalize(cross(bhDir, bhT));
    float perpAngle = atan(dot(perpDir, bhB), dot(perpDir, bhT));
    float drag = sin(t * 0.45) * 0.10;
    float newAng = perpAngle + drag;
    perpDir = bhT * cos(newAng) + bhB * sin(newAng);

    return normalize(d * cos(bend) + perpDir * sin(bend));
}

vec3 realComet(vec3 d, vec3 cometPos, vec3 velDir, float brightness) {
    // Tail ray, tangent to the sphere at cometPos
    vec3 tailDir = -velDir;
    tailDir = normalize(tailDir - cometPos * dot(tailDir, cometPos));

    // Position of d relative to the comet, in 3D
    vec3 fromComet = d - cometPos;
    float along   = dot(fromComet, tailDir);                  // how far behind the comet
    float perpDist = length(cross(fromComet, tailDir));       // perpendicular distance to the ray

    // Width of the comet "tube":
    //   ~0.0015 at the nucleus → grows linearly along the tail
    // The same width function is used for head and tail, so there's no seam.
    float width = 0.0015 + max(along, 0.0) * 0.030;
    float perpFalloff = exp(-pow(perpDist / width, 2.0));

    // Length falloff:
    //   In front of the nucleus (along < 0) — sharp Gaussian cutoff so the head
    //   is a tiny bright dot, not a long forward streak.
    //   Behind the nucleus (along >= 0) — gentle exponential decay along the tail.
    float lengthFalloff;
    if (along < 0.0) {
        lengthFalloff = exp(-pow(along * 700.0, 2.0));
    } else {
        lengthFalloff = exp(-along * 2.8);
    }

    float intensity = perpFalloff * lengthFalloff;

    // Colour grades smoothly from white at the head to pale blue along the tail
    vec3 headCol    = vec3(1.00, 0.97, 0.90);
    vec3 tailEndCol = vec3(0.60, 0.78, 1.00);
    vec3 cometCol   = mix(headCol, tailEndCol, clamp(max(along, 0.0) * 6.0, 0.0, 1.0));

    return cometCol * intensity * 9.0 * brightness;
}

vec3 blackHoleSmooth(vec3 d, vec3 bhDir, float t, float rs, out float occlusion) {
    float c = dot(d, bhDir);
    float angSep = acos(clamp(c, -1.0, 1.0));

    // Big, strongly opaque shadow: high exponent (8.0) keeps the inside nearly
    // solid black out to ~rs*0.95, then drops off quickly. Smooth exponential,
    // so the boundary is well defined yet not a hard edge.
    occlusion = exp(-pow(angSep / (rs * 1.05), 8.0));

    if (angSep > 0.55) return vec3(0.0);

    vec3 contribution = vec3(0.0);

    // Tangent frame around bhDir — used for the disk orbital pattern below.
    vec3 perp = (angSep > 1e-3) ? normalize(d - bhDir * c) : buildSide(bhDir);
    vec3 dR = buildSide(bhDir);
    vec3 dU = normalize(cross(bhDir, dR));

    // === Photon ring — bright outline hugging the shadow's edge.
    // Slightly thicker than a single thin line, so the ring reads clearly
    // even on smaller screens; still much narrower than the shadow itself.
    float photonR = rs * 1.06;
    contribution += vec3(1.00, 0.95, 0.85)
                  * exp(-pow((angSep - photonR) * 180.0, 2.0)) * 7.5;
    // Tiny soft outer wisp just outside the ring — gives the ring a hint of
    // its own bloom without producing a wide halo.
    contribution += vec3(1.00, 0.92, 0.75)
                  * exp(-pow((angSep - photonR * 1.08) * 90.0, 2.0)) * 1.0;

    // === Accretion disk ===
    // Tighter inner/outer radii so the disk hugs the BH (more like real M87 /
    // Interstellar imagery), thicker for the bigger event-horizon scale.
    float diskIn  = rs * 1.40;
    float diskOut = rs * 5.50;

    if (angSep > diskIn * 0.95 && angSep < diskOut * 1.30) {
        float u = dot(perp, dR);
        float v = dot(perp, dU);

        // Tilt — squashes the vertical axis to project an ellipse
        float tilt = 0.32;
        float diskV = v / tilt;
        float diskR_perp = sqrt(u * u + diskV * diskV);
        float diskR = angSep;

        // Vertical thickness scales with rs (proportional disk)
        float thickness = mix(rs * 0.32, rs * 0.18, smoothstep(diskIn, diskOut, diskR));
        float planeBand = exp(-pow(v / thickness, 2.0));

        // Radial extent
        float radial = smoothstep(diskIn, diskIn * 1.15, diskR)
                     * smoothstep(diskOut, diskOut * 0.78, diskR);

        // Temperature gradient (inner hot/white → mid orange → outer red)
        float rT = clamp((diskR - diskIn) / (diskOut - diskIn), 0.0, 1.0);
        vec3 hot  = vec3(1.00, 0.96, 0.85);
        vec3 warm = vec3(1.00, 0.58, 0.18);
        vec3 cool = vec3(0.55, 0.12, 0.03);
        vec3 diskCol = mix(mix(hot, warm, smoothstep(0.0, 0.45, rT)),
                           cool, smoothstep(0.45, 1.0, rT));

        // Doppler beaming — approaching side glows brighter
        float dopplerSide = u / max(diskR_perp, 1e-3);
        float doppler = 1.0 + 1.8 * smoothstep(-0.4, 0.8, dopplerSide);

        // Multi-frequency orbital swirl — Keplerian-ish differential rotation.
        float orbitAng = atan(diskV, u);
        float orbital = sin(orbitAng * 5.0  + t * 2.6 / (rT * 1.2 + 0.4))       * 0.40
                      + sin(orbitAng * 11.0 - t * 3.4 / (rT * 1.4 + 0.5) + rT * 5.0) * 0.25
                      + sin(orbitAng * 19.0 + t * 4.5 / (rT * 1.6 + 0.6) - rT * 9.0) * 0.15;
        orbital = orbital * 0.5 + 0.5;
        orbital = pow(orbital, 1.3) * 0.6 + 0.4;

        contribution += diskCol * radial * planeBand * doppler * orbital * 3.5;

        // Wrap-over arc — the BACK half of the disk lensed up over the top of
        // the BH (the iconic Interstellar look). Positioned at the visible
        // band of pixels just above the photon ring, horizontal extent
        // matching the disk's outer reach.
        float wrapV  = rs * 1.05;                              // just above the photon ring
        float wrapW  = rs * 0.30;                              // band thickness
        float wrapBand   = exp(-pow((v - wrapV) / wrapW, 2.0));
        float wrapSide   = smoothstep(diskOut * 0.95, diskOut * 0.40, abs(u));
        float wrapRadial = smoothstep(rs * 1.10, rs * 1.45, angSep);

        // Reuse the disk's temperature gradient at the local radius
        float wrapRT = clamp((angSep - diskIn * 0.9) / (diskOut - diskIn * 0.9), 0.0, 1.0);
        vec3 wrapCol = mix(mix(hot, warm, smoothstep(0.0, 0.45, wrapRT)),
                           cool, smoothstep(0.45, 1.0, wrapRT));
        contribution += wrapCol * wrapBand * wrapSide * wrapRadial * doppler * orbital * 2.4;
    }

    return contribution;
}

vec3 cosmos(vec3 d, float t) {
    // ===== Black hole position (fixed) =====
    vec3 bhDir = normalize(vec3(-0.55, 0.42, -0.50));
    float bhRs = 0.038;        // angular radius of the event-horizon shadow

    // Apply gravitational lensing to background — light bends around the BH,
    // and the bending animates over time so the background visibly ripples.
    vec3 bentD = bendLight(d, bhDir, bhRs, t);

    // ===== Background (lensed) =====
    // Pure black void, with a *very* subtle dark-blue tint that strengthens
    // toward the Milky Way plane — gives the sky a sense of depth without
    // washing out the contrast.
    vec3 mwAxis = normalize(vec3(0.4, 0.75, 0.5));
    float mwProx = exp(-pow(abs(dot(bentD, mwAxis)) * 3.0, 2.0));
    vec3 col = vec3(0.0005, 0.0010, 0.003) + vec3(0.004, 0.008, 0.022) * mwProx;

    // Localized nebula clouds — Hubble-saturated palettes. Pink/magenta H-alpha,
    // cyan/blue reflection, teal/green OIII, violet/rose — each a concentrated
    // region against the otherwise pitch-black void.
    col += nebulaCloud(bentD,
                       normalize(vec3( 0.60,  0.20, -0.40)), 0.65,
                       vec3(1.00, 0.20, 0.45),    // saturated pink H-alpha
                       vec3(0.65, 0.10, 0.85),    // deep magenta reflection
                       3.7, t);
    col += nebulaCloud(bentD,
                       normalize(vec3(-0.50, -0.10,  0.60)), 0.50,
                       vec3(0.10, 0.30, 0.95),    // saturated cobalt blue
                       vec3(0.30, 0.85, 1.00),    // bright cyan
                       9.1, t);
    col += nebulaCloud(bentD,
                       normalize(vec3( 0.10,  0.65,  0.65)), 0.40,
                       vec3(0.10, 0.70, 0.45),    // saturated OIII teal-green
                       vec3(0.70, 0.95, 0.55),    // bright yellow-green
                       15.3, t) * 0.85;
    col += nebulaCloud(bentD,
                       normalize(vec3(-0.70,  0.50, -0.20)), 0.35,
                       vec3(0.75, 0.20, 0.95),    // electric violet
                       vec3(1.00, 0.55, 0.95),    // hot pink reflection
                       22.5, t) * 0.80;

    col += realMilkyWay(bentD);
    col += realStarfield(bentD, t);

    // ===== Sun (foreground, no lensing) =====
    vec3 sunDir = normalize(vec3(0.40 + sin(t * 0.05) * 0.05,
                                 0.18 + cos(t * 0.04) * 0.03,
                                 0.90));
    col += cosmosSun(d, sunDir, t);

    // ===== Solar system planets =====
    vec3 oR = buildSide(sunDir);
    vec3 oF = normalize(cross(sunDir, oR));

    // Earth-like — mask the background behind the disk, then composite the planet on top
    {
        float orbitR = 0.30;
        float ang = t * 0.13 + 0.5;
        vec3 sideDir = cos(ang) * oR + sin(ang) * oF;
        vec3 pDir = normalize(sunDir * cos(orbitR) + sideDir * sin(orbitR));
        col *= 1.0 - planetCoverage(d, pDir, 0.028);
        col += realPlanet(d, pDir, sunDir, 0.028,
                          vec3(0.07, 0.20, 0.45),
                          vec3(0.28, 0.38, 0.16),
                          vec3(0.45, 0.70, 1.00),
                          3.7, t, true);
    }
    // Mars-like
    {
        float orbitR = 0.48;
        float ang = t * 0.085 + 2.3;
        vec3 sideDir = cos(ang) * oR + sin(ang) * oF;
        vec3 pDir = normalize(sunDir * cos(orbitR) + sideDir * sin(orbitR));
        col *= 1.0 - planetCoverage(d, pDir, 0.020);
        col += realPlanet(d, pDir, sunDir, 0.020,
                          vec3(0.55, 0.28, 0.16),
                          vec3(0.80, 0.50, 0.28),
                          vec3(0.85, 0.45, 0.25),
                          7.1, t, true);
    }
    // Jupiter-like
    {
        float orbitR = 0.72;
        float ang = t * 0.045 + 4.1;
        vec3 sideDir = cos(ang) * oR + sin(ang) * oF;
        vec3 pDir = normalize(sunDir * cos(orbitR) + sideDir * sin(orbitR));
        col *= 1.0 - planetCoverage(d, pDir, 0.045);
        col += realPlanet(d, pDir, sunDir, 0.045,
                          vec3(0.72, 0.52, 0.28),
                          vec3(0.92, 0.83, 0.62),
                          vec3(0.95, 0.85, 0.60),
                          11.5, t, false);
    }

    // ===== Black hole (apply occlusion to background, then add emission) =====
    float bhOcc = 0.0;
    vec3 bhEmission = blackHoleSmooth(d, bhDir, t, bhRs, bhOcc);
    col *= 1.0 - bhOcc;
    col += bhEmission;

    // ===== Comets =====
    for (int i = 0; i < 2; i++) {
        float fi = float(i);
        float period = 24.0 + fi * 9.0;
        float ct = mod(t * 0.28 + fi * 6.0, period) / period;
        vec3 a1 = normalize(vec3(sin(fi * 7.3 + 0.5),  0.55 - fi * 0.10, cos(fi * 3.7)));
        vec3 a2 = normalize(vec3(cos(fi * 4.1) + 0.4, -0.20 - fi * 0.07, sin(fi * 5.9) - 0.35));
        vec3 cometPos = normalize(mix(a1, a2, ct));
        // Velocity direction = derivative of position along the arc, ~ (a2 - a1)
        vec3 velDir = normalize(a2 - a1);
        col += realComet(d, cometPos, velDir, 1.4 - fi * 0.3);
    }

    return col;
}

void main() {
    vec3 d = worldDir();
    float t = uTime * uSpeed;
    vec3 col = cosmos(d, t);
    col *= smoothstep(-0.35, -0.05, d.y);
    fragColor = vec4(col, uAlpha);
}
