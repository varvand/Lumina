#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

float prismaticHash(float2 p) {
    float3 q = fract(float3(p.x, p.y, p.x) * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float prismaticCapsule(float2 p, float2 a, float2 b, float radius) {
    float2 pa = p - a;
    float2 ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - radius;
}

float prismaticRoundedBox(float2 p, float2 center, float2 halfSize, float radius) {
    float2 q = abs(p - center) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float prismaticSmoothUnion(float a, float b, float radius) {
    float h = clamp(0.5 + 0.5 * (b - a) / radius, 0.0, 1.0);
    return mix(b, a, h) - radius * h * (1.0 - h);
}

float prismaticSmoothSubtract(float cut, float base, float radius) {
    float h = clamp(0.5 - 0.5 * (base + cut) / radius, 0.0, 1.0);
    return mix(base, -cut, h) + radius * h * (1.0 - h);
}

float prismaticGaussian(float2 p, float2 center, float spread) {
    float2 delta = p - center;
    return exp(-dot(delta, delta) / spread);
}

[[ stitchable ]] half4 prismaticDrift(
    float2 position,
    half4 sourceColor,
    float2 size,
    float time,
    float distortion,
    float glow,
    float grain,
    float2 touchPosition,
    float2 touchVelocity,
    float touchStrength
) {
    float2 uv = position / max(size, float2(1.0));
    float2 p = uv;

    // A layered, periodic domain warp keeps the silhouette recognizable while
    // its edges breathe and wander slowly.
    float phase = time * 1.18;
    float2 broadWarp = float2(
        sin(p.y * 6.2 + phase) + 0.62 * cos(p.x * 8.0 - phase * 0.67),
        cos(p.x * 5.4 - phase * 0.79) + 0.52 * sin(p.y * 8.8 + phase * 0.58)
    );
    float2 fineWarp = float2(
        sin((p.x + p.y) * 14.0 - phase * 1.13),
        cos((p.x - p.y) * 12.0 + phase * 0.91)
    );
    float2 liquidWarp = float2(
        sin(p.x * 3.2 + p.y * 4.8 + phase * 0.54) * cos(p.y * 3.7 - phase * 0.31),
        cos(p.x * 4.1 - p.y * 2.9 - phase * 0.47) * sin(p.x * 3.5 + phase * 0.36)
    );
    p += (broadWarp * 0.0090 + fineWarp * 0.0028 + liquidWarp * 0.0055) * distortion;

    // Pull the sampled field toward the finger. Drag velocity adds a directional
    // wake, while the radial term makes a stationary press feel soft and fluid.
    float2 touchUV = touchPosition / max(size, float2(1.0));
    float2 touchDelta = p - touchUV;
    float touchDistanceSquared = dot(touchDelta, touchDelta);
    float touchFalloff = exp(-touchDistanceSquared / 0.030) * touchStrength;
    float2 touchDirection = touchDelta / max(sqrt(touchDistanceSquared), 0.001);
    float2 normalizedVelocity = touchVelocity / max(min(size.x, size.y), 1.0);
    normalizedVelocity = clamp(normalizedVelocity, float2(-0.045), float2(0.045));
    p -= touchDirection * touchFalloff * 0.052;
    p -= normalizedVelocity * touchFalloff * 2.8;

    float wake = sin(sqrt(touchDistanceSquared) * 52.0 - phase * 1.8);
    p += touchDirection * wake * touchFalloff * 0.006;

    float driftA = sin(phase * 0.83);
    float driftB = cos(phase * 0.61 + 1.2);
    float driftC = sin(phase * 1.07 + 2.4);

    // The reference composition: one generously rounded mass that runs off the
    // right and bottom edges, a lower-left step, and a slit carved back out of
    // it. Carving rather than leaving a gap lets the outer silhouette stay soft
    // without the blend radius swallowing the negative space.
    float leftColumn = prismaticRoundedBox(
        p,
        float2(0.3545 + driftA * 0.008, 0.800 + driftB * 0.008),
        float2(0.2055, 0.620),
        0.150
    );
    float topBar = prismaticRoundedBox(
        p,
        float2(0.600 + driftC * 0.010, 0.248 + driftA * 0.008),
        float2(0.345, 0.150),
        0.130
    );
    float rightColumn = prismaticRoundedBox(
        p,
        float2(0.940 + driftB * 0.010, 0.782 + driftC * 0.010),
        float2(0.218, 0.609),
        0.175
    );
    float lowerLeft = prismaticRoundedBox(
        p,
        float2(0.200 + driftC * 0.012, 1.042 + driftA * 0.010),
        float2(0.300, 0.310),
        0.150
    );

    // A generous blend radius keeps the outer silhouette free of facets; the
    // slit is carved back afterwards so the blend cannot close it.
    float body = prismaticSmoothUnion(leftColumn, topBar, 0.100);
    body = prismaticSmoothUnion(body, rightColumn, 0.100);
    body = prismaticSmoothUnion(body, lowerLeft, 0.040);

    float slitCenterX = 0.643 + driftC * 0.008;
    float slit = prismaticCapsule(
        p,
        float2(slitCenterX, 0.490 + driftA * 0.010),
        float2(0.633 + driftB * 0.010, 1.400),
        0.062
    );
    float distanceToShape = prismaticSmoothSubtract(slit, body, 0.055);

    float edgeWobble = sin(p.y * 22.0 - phase * 1.4) * cos(p.x * 17.0 + phase * 0.9);
    float liquidPressure = sin(p.y * 7.2 + phase * 0.62) * 0.0032;
    liquidPressure += cos(p.x * 6.0 - p.y * 3.0 - phase * 0.51) * 0.0020;
    distanceToShape += (edgeWobble * 0.0022 + liquidPressure) * distortion;

    float softness = mix(0.030, 0.048, clamp(glow - 0.5, 0.0, 1.0));
    float shapeMask = smoothstep(softness, -softness * 0.45, distanceToShape);
    float halo = exp(-max(distanceToShape, 0.0) * (21.0 / max(glow, 0.05)));

    // sRGB values sampled from the reference. SwiftUI hands the shader's output
    // straight to the display, so these are plain (non-linearized) components.
    const float3 ink = float3(0.008, 0.006, 0.008);
    const float3 periwinkle = float3(0.541, 0.565, 0.910); // #8A90E8
    const float3 skyBlue = float3(0.545, 0.690, 0.945);    // #8BB0F1
    const float3 lilac = float3(0.725, 0.627, 0.902);      // #B9A0E6
    const float3 pink = float3(0.960, 0.648, 0.843);       // #F5A5D7
    const float3 palePink = float3(0.925, 0.702, 0.878);   // #ECB3E0
    const float3 magenta = float3(0.925, 0.443, 0.780);    // #EC71C7
    const float3 orange = float3(0.961, 0.660, 0.235);     // #F5A83C
    const float3 ember = float3(0.933, 0.478, 0.267);      // #EE7A44
    const float3 red = float3(0.847, 0.353, 0.169);        // #D85A2B

    // The palette is carried by its own flow field, much slower than the
    // silhouette's motion. `bulk` slides the whole field along a long lissajous
    // path; the shear terms below make neighbouring regions travel at different
    // rates, which is what reads as flowing rather than sliding. Every term is
    // periodic, so the field wanders without ever leaving the reference layout.
    float flow = time * 1.0;
    float2 bulk = float2(
        sin(flow * 0.41) * 0.042 + cos(flow * 0.23 + 1.7) * 0.024,
        cos(flow * 0.33 + 0.6) * 0.036 + sin(flow * 0.19 + 2.4) * 0.020
    );
    float2 q = p + bulk;
    q.x += sin(p.y * 3.1 - flow * 0.47) * 0.040;
    q.x += cos((p.x + p.y) * 4.6 + flow * 0.31) * 0.019;
    q.y += cos(p.x * 2.7 + flow * 0.39) * 0.035;
    q.y += sin((p.x - p.y) * 5.3 - flow * 0.28) * 0.017;

    // Accents that belong to a fixed part of the composition — the corner tips
    // and the glow over the slit — only partly ride the flow, so they stay put.
    float2 anchored = mix(p, q, 0.45);

    // Pink is the ground the rest of the palette is painted over.
    float3 color = pink;

    // Cool left flank: periwinkle at the outer edge, dissolving into the pink
    // centre and stopping short of the lower bloom.
    float cool = smoothstep(0.50, 0.14, q.x) * smoothstep(0.90, 0.52, q.y);
    color = mix(color, periwinkle, cool);
    color = mix(color, skyBlue, prismaticGaussian(q, float2(0.275, 0.255), 0.017));
    color = mix(color, lilac, prismaticGaussian(q, float2(0.400, 0.610), 0.020) * 0.72);

    // Warm upper right: orange ramps in across the top of the frame.
    float warm = smoothstep(0.50, 0.74, q.x) * smoothstep(0.50, 0.15, q.y);
    color = mix(color, orange, warm);

    // Magenta seam where the pink centre meets the warm band.
    color = mix(color, magenta, prismaticGaussian(q, float2(0.520, 0.120), 0.014) * 0.60);

    // Brick-red tips at the top-right and lower-left extremes.
    color = mix(color, red, prismaticGaussian(anchored, float2(1.045, 0.195), 0.009) * 0.85);
    color = mix(color, ember, prismaticGaussian(anchored, float2(0.030, 0.792), 0.011));
    color = mix(color, red, prismaticGaussian(anchored, float2(-0.060, 0.765), 0.004) * 0.55);

    // Cool patch partway down the right column, and a pale bloom lower centre.
    color = mix(color, periwinkle, prismaticGaussian(q, float2(0.905, 0.635), 0.022) * 0.42);
    color = mix(color, skyBlue, prismaticGaussian(q, float2(0.905, 0.635), 0.022) * 0.40);
    color = mix(color, palePink, prismaticGaussian(q, float2(0.360, 0.740), 0.050) * 0.28);

    // A warm rim traces the negative space: a bloom over its rounded top, and a
    // band down the left wall that the right wall only faintly echoes.
    color = mix(color, orange, prismaticGaussian(anchored, float2(0.628, 0.372), 0.018) * 0.95);
    float slitRim = smoothstep(0.070, 0.025, max(slit, 0.0));
    slitRim *= mix(1.0, 0.12, smoothstep(slitCenterX, slitCenterX + 0.10, p.x));
    slitRim *= smoothstep(0.18, 0.33, p.y) * smoothstep(0.92, 0.68, p.y);
    color = mix(color, orange, slitRim * 0.96);

    float3 result = mix(ink, color, shapeMask);
    result += color * halo * (1.0 - shapeMask) * 0.11;

    // Film grain on a cell sized as a fraction of the frame, so the texture
    // reads the same in a thumbnail as it does full screen.
    float grainCell = max(size.x, 1.0) / 640.0;
    float noise = prismaticHash(floor(position / grainCell) + floor(time * 24.0) * 17.0) - 0.5;
    result += noise * grain;
    result = mix(float3(dot(result, float3(0.299, 0.587, 0.114))), result, 1.05);
    result *= 0.98 + 0.02 * sin(uv.y * 3.14159);
    result = max(result, 0.0);

    return half4(half3(result), 1.0h);
}
