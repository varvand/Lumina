#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Self-contained and prefixed: every .metal file in the target links into one
// default library, so helpers must not share names with the other components.

float canopyHash(float2 p) {
    float3 q = fract(float3(p.x, p.y, p.x) * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float2 canopyRotate(float2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

/// Vesica — two overlapping circles, which is the cleanest way to get a pointed
/// leaf. Keeping the form analytic rather than noise-carved is what lets the
/// shapes stay as readable as the silhouettes in the rest of the library.
float canopyVesica(float2 p, float radius, float offset) {
    p = abs(p);
    float b = sqrt(max(radius * radius - offset * offset, 0.0));
    return ((p.y - b) * offset > p.x * b)
        ? length(p - float2(0.0, b))
        : length(p - float2(-offset, 0.0)) - radius;
}

/// A backlit leaf. Weighted toward the rim and the halo rather than the fill:
/// a flat interior reads as a cut-out sticker, where a bright edge bleeding into
/// a soft halo reads as light coming through something.
float canopyLeafProfile(float distance, float glow) {
    float fill = smoothstep(0.045, -0.130, distance);
    float rim = exp(-abs(distance) * 20.0);
    float halo = exp(-max(distance, 0.0) * (23.0 / max(glow, 0.05)));
    return fill * 0.13 + rim * 0.74 + halo * 0.19;
}

/// Sampled once per channel across the leaf edge. Light bending past a leaf
/// separates, so every rim carries the library's chromatic split — here it is
/// doing the work of sun through foliage.
float3 canopyLeaf(
    float2 p,
    float2 centre,
    float angle,
    float radius,
    float offset,
    float dispersion,
    float glow
) {
    float distance = canopyVesica(canopyRotate(p - centre, angle), radius, offset);
    return float3(
        canopyLeafProfile(distance - dispersion, glow),
        canopyLeafProfile(distance, glow),
        canopyLeafProfile(distance + dispersion * 1.3, glow)
    );
}

[[ stitchable ]] half4 canopyLight(
    float2 position,
    half4 sourceColor,
    float2 size,
    float time,
    float wind,
    float bloom,
    float grain,
    float2 touchPosition,
    float2 touchVelocity,
    float touchStrength
) {
    float2 uv = position / max(size, float2(1.0));
    float2 p = uv;

    float phase = time;

    // Wind: a slow bulk sway, kept smooth so the leaves stay legible.
    p.x += sin(p.y * 2.7 + phase * 0.43) * 0.014 * wind;
    p.y += cos(p.x * 2.2 - phase * 0.35) * 0.011 * wind;

    // The finger pushes the foliage aside. Scaled by the offset itself so the
    // displacement falls to zero at the centre rather than pinching there.
    float2 touchUV = touchPosition / max(size, float2(1.0));
    float2 touchDelta = p - touchUV;
    float touchDistanceSquared = dot(touchDelta, touchDelta);
    float touchFalloff = exp(-touchDistanceSquared / 0.042) * touchStrength;
    float2 normalizedVelocity = touchVelocity / max(min(size.x, size.y), 1.0);
    normalizedVelocity = clamp(normalizedVelocity, float2(-0.045), float2(0.045));
    p -= touchDelta * touchFalloff * 0.68;
    p -= normalizedVelocity * touchFalloff * 2.9;

    const float3 sap = float3(0.694, 0.933, 0.427);   // #B1EE6D
    const float3 fern = float3(0.400, 0.855, 0.408);  // #66DA68
    const float3 jade = float3(0.243, 0.867, 0.639);  // #3EDDA3
    const float3 spring = float3(0.545, 0.945, 0.769); // #8BF1C4
    const float3 gold = float3(0.973, 0.816, 0.290);  // #F8D04A
    const float3 amber = float3(0.980, 0.588, 0.216); // #FA9637
    const float3 sky = float3(0.612, 0.878, 0.973);   // #9CE0F8

    float dispersion = 0.011 * wind;
    float glow = 1.0;
    float3 light = float3(0.0);

    // Each leaf turns on its own slow clock, so the canopy never settles into a
    // pattern. Amplitudes stay small — this is a breeze, not a storm.
    float turn1 = sin(phase * 0.23);
    float turn2 = cos(phase * 0.19 + 1.3);
    float turn3 = sin(phase * 0.29 + 2.7);
    float turn4 = cos(phase * 0.16 + 4.1);

    // Four large leaves, heavily overlapped and running off the frame. Scale is
    // what keeps this in the same register as the rest of the library — a spread
    // of evenly sized shapes reads as a repeating pattern instead of a canopy.
    {
        float2 centre = float2(0.300 + turn1 * 0.038, 0.330 + turn2 * 0.034);
        float angle = -0.46 + turn1 * 0.22;
        float3 tint = mix(sap, jade, smoothstep(-0.30, 0.34, p.y - centre.y));
        light += canopyLeaf(p, centre, angle, 0.385, 0.276, dispersion, glow) * tint * 0.88;
    }
    {
        float2 centre = float2(0.660 + turn2 * 0.040, 0.230 + turn3 * 0.034);
        float angle = 0.72 + turn2 * 0.20;
        float3 tint = mix(gold, sap, smoothstep(-0.32, 0.30, p.x - centre.x));
        light += canopyLeaf(p, centre, angle, 0.350, 0.251, dispersion, glow) * tint * 0.96;
    }
    {
        float2 centre = float2(0.780 + turn3 * 0.044, 0.720 + turn1 * 0.038);
        float angle = -1.02 + turn3 * 0.24;
        float3 tint = mix(jade, gold, smoothstep(-0.28, 0.32, p.y - centre.y));
        light += canopyLeaf(p, centre, angle, 0.360, 0.258, dispersion, glow) * tint * 0.82;
    }
    {
        float2 centre = float2(0.140 + turn4 * 0.040, 0.780 + turn2 * 0.038);
        float angle = 0.40 + turn4 * 0.25;
        float3 tint = mix(fern, gold, smoothstep(-0.30, 0.30, p.x - centre.x));
        light += canopyLeaf(p, centre, angle, 0.305, 0.219, dispersion, glow) * tint * 0.76;
    }

    // Two smaller leaves nearer the eye, to give the crown some depth.
    {
        float2 centre = float2(0.520 + turn4 * 0.032, 0.560 + turn1 * 0.030);
        float angle = 1.02 + turn4 * 0.30;
        float3 tint = mix(spring, sky, smoothstep(-0.20, 0.22, p.y - centre.y));
        light += canopyLeaf(p, centre, angle, 0.200, 0.144, dispersion * 1.4, glow) * tint * 0.62;
    }
    {
        float2 centre = float2(0.925 + turn2 * 0.034, 0.360 + turn3 * 0.030);
        float angle = -0.62 + turn2 * 0.28;
        float3 tint = mix(amber, sap, smoothstep(-0.22, 0.20, p.y - centre.y));
        light += canopyLeaf(p, centre, angle, 0.190, 0.137, dispersion * 1.4, glow) * tint * 0.56;
    }

    // Sun behind the crown, so the leaves are lit from somewhere. Kept tight so
    // the ground stays ink rather than lifting to olive.
    float2 sunDelta = p - float2(0.470 + turn1 * 0.052, 0.330 + turn2 * 0.052);
    light += mix(gold, sky, 0.20) * exp(-dot(sunDelta, sunDelta) / 0.024) * 0.17;

    // A press opens the foliage and lets more through.
    light *= 1.0 + touchFalloff * 0.55;

    // Filmic rolloff, so overlapping leaves run to pale gold instead of clipping.
    float3 color = 1.0 - exp(-light * bloom);

    color += float3(0.011, 0.020, 0.014) * (1.0 - color);
    color = mix(float3(dot(color, float3(0.299, 0.587, 0.114))), color, 1.22);

    float grainCell = max(size.x, 1.0) / 640.0;
    float noise = canopyHash(floor(position / grainCell) + floor(time * 24.0) * 61.0) - 0.5;
    color += noise * grain;

    float2 vignetteDelta = uv - 0.5;
    color *= 1.0 - 0.44 * dot(vignetteDelta, vignetteDelta);
    color = clamp(color, 0.0, 1.0);

    return half4(half3(color), 1.0h);
}
