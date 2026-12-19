#include <metal_stdlib>
#include <SwiftUI/SwiftUI.h>
using namespace metal;

// Line-for-line port of the fragment shader in the web component
// korah-web/korah-bot/ui-components/liquid-glass-logo-reveal/components/ui/liquid-glass-logo-reveal.tsx
// (itself from zanwei/glass-icon-reveal, MIT). Differences are only what Metal needs:
//  - uniforms arrive as one float array (`u`, indices below, filled by GlassRevealView.swift);
//  - the two textures arrive as raw bytes (`data`) and are sampled by hand with the same filtering
//    WebGL used (bilinear, clamp to edge; trilinear across the mip chain for the colour);
//  - dFdx/dFdy are not available here, so the pixel footprint is a one-pixel forward difference.

#define TEX 1024
#define BOX_FRAC 0.75
#define MAX_LEVEL 10
#define SDF_BYTES (TEX * TEX * 2)

#define uCenter      float2(u[0], u[1])
#define uTile        u[2]
#define uFlipH       u[3]
#define uDpr         u[4]
#define uPlateScale  u[5]
#define uShapeN      u[6]
#define uCornerN     u[7]
#define uOptics      u[8]
#define uPlateAlpha  u[9]
#define uLogoHalf    u[10]
#define uLogoOff     float2(u[11], u[12])
#define uKeep        u[13]
#define uSheen       u[14]
#define uSweep       u[15]
#define uLightAng    u[16]
#define uBold        u[17]
#define uBlur        u[18]
#define uFrost       u[19]
#define uPinch       u[20]
#define uTilt        u[21]
#define uDome        u[22]
#define uDrop        u[23]
#define uRim         u[24]
#define uHalo        u[25]
#define uShadow      u[26]
#define uGhost       u[27]
#define uRipR        u[28]
#define uRipA        u[29]
#define uBare        u[30]
#define uReach       u[31]
#define uCornerPull  u[32]
#define uStreak      u[33]
#define uWiden       u[34]
#define uSlab        u[35]
#define uEtaSpread   u[36]
#define uFocus       u[37]
#define uFocusK      u[38]
#define uFocusSplit  u[39]
#define uRimLine     u[40]
#define uCornerOn    u[41]
#define uGlow        u[42]
#define uFaceDisp    u[43]
#define uVivid       u[44]
#define uDissolve    u[45]
#define uDisp        u[46]
#define uDouble      u[47]
#define uBevelW      u[48]
#define uSpec        u[49]
#define uIconPlate   u[50]
#define uUseColor    u[51]
#define uLightScene  u[52]
#define uLightGlass  u[53]
#define uBg          float3(u[54], u[55], u[56])
#define uPlateCol    float3(u[57], u[58], u[59])
#define uLogoCol     float3(u[60], u[61], u[62])
#define uCutout      u[63] // 1 = only the bare logo is opaque (for the exit zoom)

// MARK: - Texture sampling (what WebGL did in hardware)

// R16F signed distance, LINEAR, CLAMP_TO_EDGE.
static float sampleSdf(device const uchar *data, float2 uv) {
    device const half *sdf = (device const half *)data;
    float2 x = uv * float(TEX) - 0.5;
    float2 i0 = floor(x);
    float2 f = x - i0;
    int x0 = clamp(int(i0.x), 0, TEX - 1), x1 = clamp(int(i0.x) + 1, 0, TEX - 1);
    int y0 = clamp(int(i0.y), 0, TEX - 1), y1 = clamp(int(i0.y) + 1, 0, TEX - 1);
    float a = float(sdf[y0 * TEX + x0]), b = float(sdf[y0 * TEX + x1]);
    float c = float(sdf[y1 * TEX + x0]), d = float(sdf[y1 * TEX + x1]);
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// One mip level of the premultiplied RGBA8 colour texture, LINEAR, CLAMP_TO_EDGE.
static float4 sampleLevel(device const uchar *data, float2 uv, int level) {
    device const uchar4 *col = (device const uchar4 *)(data + SDF_BYTES);
    int n = TEX >> level;
    int base = ((1 << 22) - (1 << (22 - 2 * level))) / 3;
    float2 x = uv * float(n) - 0.5;
    float2 i0 = floor(x);
    float2 f = x - i0;
    int x0 = clamp(int(i0.x), 0, n - 1), x1 = clamp(int(i0.x) + 1, 0, n - 1);
    int y0 = clamp(int(i0.y), 0, n - 1), y1 = clamp(int(i0.y) + 1, 0, n - 1);
    float4 a = float4(col[base + y0 * n + x0]), b = float4(col[base + y0 * n + x1]);
    float4 c = float4(col[base + y1 * n + x0]), d = float4(col[base + y1 * n + x1]);
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y) / 255.0;
}

// textureLod with LINEAR_MIPMAP_LINEAR.
static float4 sampleColor(device const uchar *data, float2 uv, float lod) {
    lod = clamp(lod, 0.0, float(MAX_LEVEL));
    int l0 = int(floor(lod));
    int l1 = min(l0 + 1, MAX_LEVEL);
    float f = lod - float(l0);
    float4 c0 = sampleLevel(data, uv, l0);
    if (f <= 0.0 || l0 == l1) return c0;
    return mix(c0, sampleLevel(data, uv, l1), f);
}

// MARK: - Shader body

static float2 rot(float2 v, float a) { float c = cos(a), s = sin(a); return float2(c * v.x - s * v.y, s * v.x + c * v.y); }

// aa: footprint of one screen pixel at q, plate units.
static float4 logoAt(device const float *u, device const uchar *data, float2 q, float blur, float aa) {
    float L = uLogoHalf;
    float k = 0.5 * BOX_FRAC / L;
    float2 uv = float2(0.5 + (q.x - uLogoOff.x) * k, 0.5 - (q.y - uLogoOff.y) * k);
    float d = sampleSdf(data, uv) / k;
    float w = 0.75 * aa + blur;
    float a = 1.0 - smoothstep(-w, w, d - uBold * L);
    float3 c = uLogoCol;
    if (uUseColor > 0.5) {
        float lod = log2(max(1.0, w * k * float(TEX)));
        float4 c0 = sampleColor(data, uv, lod);
        float4 c1 = sampleColor(data, uv, lod + 3.0);
        float4 c2 = sampleColor(data, uv, 7.0);
        c = c2.rgb / max(c2.a, 1e-4);
        c = mix(c, c1.rgb / max(c1.a, 1e-4), smoothstep(0.0, 0.06, c1.a));
        c = mix(c, c0.rgb / max(c0.a, 1e-4), smoothstep(0.02, 0.3, c0.a));
    }
    return float4(c, a);
}

// Superellipse field. Returns signed distance (plate units, − inside); g = 1 on the rim.
static float shape(float2 p, float scale, float n, thread float2 &nOut, thread float &g, thread float2 &dg) {
    float2 pp = p / scale;
    float2 a = max(abs(pp), float2(1e-6));
    g = pow(pow(a.x, n) + pow(a.y, n), 1.0 / n);
    dg = sign(pp) * pow(a, float2(n - 1.0)) * pow(max(g, 1e-6), 1.0 - n);
    float dgl = max(length(dg), 1e-6);
    nOut = dg / dgl;
    return (g - 1.0) / dgl * scale;
}

// Curvature radius (plate units) of the shape's contour through p.
static float contourRadius(float2 p, float scale, float n) {
    float2 a = max(abs(p / scale), float2(1e-4));
    float2 a1 = pow(a, float2(n - 1.0));
    float2 a2 = pow(a, float2(n - 2.0));
    float k = (n - 1.0) * (a2.x * a1.y * a1.y + a2.y * a1.x * a1.x) / pow(max(dot(a1, a1), 1e-30), 1.5);
    return scale / max(k, 1e-3);
}

static float2 refractSample(device const float *u, float x, float bwF, float eta, float R, float2 dirOut, float2 p, float dome, float offMul) {
    float uu = clamp(1.0 - x, 0.0, 0.995);
    float th = asin(uu), thr = asin(uu / eta);
    float z = uSlab + bwF * sqrt(1.0 - uu * uu);
    float off = offMul * z * tan(th - thr);
    off = off / (1.0 + off / (6.0 * R));
    return p - (dirOut * off + p * dome) * uOptics;
}

static float gauss(float x, float c, float w) { float d = (x - c) / w; return exp(-0.5 * d * d); }
static float band(float x, float a, float b, float w) { return smoothstep(a - w, a, x) * (1.0 - smoothstep(b, b + w, x)); }

// Visible spectrum, red (0) to violet (1).
static float bump(float x, float c, float w) { float d = (x - c) / w; return exp(-0.5 * d * d); }
static float3 spectrum(float x) {
    return float3(bump(x, 0.34, 0.2) + 0.08 * bump(x, 0.93, 0.05), bump(x, 0.58, 0.1), bump(x, 0.8, 0.11));
}

static float hash(float2 p) { return fract(sin(dot(p, float2(12.9898, 78.233))) * 43758.5453); }

// Everything about the glass at p that the refraction footprint depends on.
struct Geo {
    float2 nOut, dg; float g;
    float sd, s, R, diag, tilt, pinchPart, dome, cornerness, offMul, focusW, bwF, xf;
    float2 dirOut;
};

static Geo geoAt(device const float *u, float2 p) {
    Geo o;
    o.sd = shape(p, uPlateScale, uShapeN, o.nOut, o.g, o.dg);
    o.s = -o.sd;
    o.R = contourRadius(p, uPlateScale, uShapeN);
    float2 pq = p * p;
    o.diag = 4.0 * pq.x * pq.y / max((pq.x + pq.y) * (pq.x + pq.y), 1e-6);
    o.tilt = mix(1.0 - uTilt, 1.0, smoothstep(-0.02, 0.02, p.x * p.y));
    o.pinchPart = uPinch * min(o.g * o.g, 1.0) * o.diag * o.diag * o.tilt;
    o.dome = uDome * (1.0 - min(o.g * o.g, 1.0)) + o.pinchPart;
    o.dirOut = normalize(mix(o.nOut, p / max(length(p), 1e-4), 0.2));
    // Rounded corners curve both ways, so they draw content in from deeper than the sides.
    o.cornerness = max(smoothstep(0.1, 0.9, 4.0 * o.nOut.x * o.nOut.x * o.nOut.y * o.nOut.y), smoothstep(0.15, 0.75, o.diag));
    o.offMul = 1.0 + 0.4 * max(uCornerPull - 1.0, 0.0) * o.tilt * o.cornerness * uCornerOn;
    o.focusW = o.tilt * o.cornerness * uOptics * uCornerOn;
    o.bwF = max(uReach, 0.004) * (1.0 + uWiden * o.tilt * o.cornerness * uCornerOn);
    o.xf = clamp(o.s / o.bwF, 0.0, 1.0);
    return o;
}

static float2 qcAt(device const float *u, float2 p) {
    Geo o = geoAt(u, p);
    return refractSample(u, o.xf, o.bwF, 1.5, o.R, o.dirOut, p, o.dome, o.offMul);
}

[[ stitchable ]] half4 glassReveal(float2 position, SwiftUI::Layer layer,
                                   device const float *u, int uCount,
                                   device const void *rawData, int dataSize) {
    device const uchar *data = (device const uchar *)rawData;
    // gl_FragCoord of the web canvas: device pixels at the web's dpr, y up.
    float2 fragCoord = float2(position.x * uDpr, uFlipH - position.y * uDpr);

    float px = 2.0 / uTile;
    float2 p = (fragCoord - uCenter) * px;

    float4 lg = logoAt(u, data, p, uBlur, px);
    float3 plain = mix(uBg, lg.rgb, lg.a * uBare);

    Geo o = geoAt(u, p);
    float2 nOut = o.nOut, dg = o.dg; float g = o.g;
    float sd = o.sd;
    float s = o.s;
    float bw = max(uBevelW, 0.004) * uPlateScale;
    float x = clamp(s / bw, 0.0, 1.0);
    float R = o.R;
    float tilt = o.tilt;
    float pinchPart = o.pinchPart;
    float dome = o.dome;
    float2 dirOut = o.dirOut;
    float offMul = o.offMul;
    // Around a corner every sight line meets at one focus a little way in along the diagonal.
    float2 focus = sign(p) * (pow(0.5, 1.0 / uShapeN) - uFocus * 0.70710678) * uPlateScale;
    float focusW = o.focusW;
    float bwF = o.bwF;
    float xf = o.xf;
    // Footprint of one pixel after refraction.
    float2 qc = refractSample(u, xf, bwF, 1.5, R, dirOut, p, dome, offMul);
    float2 qx = qcAt(u, p + float2(px, 0.0)) - qc;
    float2 qy = qcAt(u, p + float2(0.0, px)) - qc;
    float foot = max(max(length(qx), length(qy)), 0.25 * px);

    // Backdrop: anticipation ghost, ripple, soft lift shadow and glow.
    float3 bg = uBg;
    float3 lift = mix(uBg + float3(0.06), mix(uBg, float3(1.0), 0.55), uLightScene);
    if (uGhost > 0.001) {
        float2 gn, gdg; float gg;
        float gsd = shape(p, 1.0, uCornerN, gn, gg, gdg);
        bg = mix(bg, lift, uGhost * 0.12 * (1.0 - smoothstep(-0.16, 0.14, gsd)));
        bg *= 1.0 - uGhost * 0.03 * uLightScene * exp(-max(gsd, 0.0) / 0.12) * step(0.0, gsd);
    }
    float outside = max(sd, 0.0);
    if (uRipA > 0.001) {
        float d0 = (uRipR - 1.0) * uPlateScale;
        float rx = (sd - d0) / 0.022;
        float ring = exp(-rx * rx);
        bg += uRipA * ring * (0.04 * (0.55 + 0.45 * dot(nOut, normalize(float2(-0.5, 0.8))))) * mix(0.5, 1.0, uLightScene);
        bg -= uRipA * 0.016 * uLightScene * exp(-(rx - 1.6) * (rx - 1.6));
    }
    float shadowFall = max(sd, 0.0) / (0.9 * uPlateScale);
    bg *= 1.0 - uShadow * 0.03 * exp(-shadowFall * shadowFall) * step(0.0, sd);
    float3 haloCol = mix(float3(0.62, 0.69, 0.80), float3(1.0), uLightScene);
    bg = mix(bg, haloCol, clamp(uHalo * (0.30 * exp(-outside / (0.025 * uPlateScale)) + 0.07 * exp(-outside / (0.12 * uPlateScale))), 0.0, 1.0) * step(0.0, sd));

    float3 col = bg;
    float soft = px + uBlur * 0.8 + 0.06 * uDissolve * (1.0 - uKeep) * uPlateScale;
    if (sd < soft) {
        // Lighting surface: a superellipse quarter, flat toward the face and steep at the rim.
        float y1 = 1.0 - x;
        const float K = 2.6;
        float base1 = max(1.0 - pow(y1, K), 1e-4);
        float db = min(pow(y1, K - 1.0) * pow(base1, 1.0 / K - 1.0), 25.0);
        // A second, lower step just inside the first draws the faint inner line.
        float s1 = bw * 0.62;
        float w2 = bw * 0.22;
        float t2 = clamp((s - s1) / w2, -1.0, 1.0);
        float dh2 = uDouble * bw * 0.16;
        float dd = dh2 * 0.5 * cos(t2 * 1.5707963) * 1.5707963 / w2 * step(abs(t2), 0.999);
        float2 gDome = -uDome * 2.0 * g * dg * step(g, 1.0);
        float2 grad = -(db + dd) * nOut + gDome;

        float3 back = mix(uBg, uPlateCol, uIconPlate);
        float3 liftG = mix(back + float3(0.06), mix(back, float3(1.0), 0.55), uLightGlass);
        float rblur = uBlur + 0.05 * length(qc - p) + min(uGlow * uOptics * (1.0 - xf) * foot / px, 0.04);

        // Each wavelength refracts by its own index, so everything the edge draws in fans into colour
        // while the face stays crisp. Around a corner the samples also smear along the rim.
        float cornerW = smoothstep(0.1, 0.9, 4.0 * nOut.x * nOut.x * nOut.y * nOut.y);
        float streak = 0.35 * uStreak * bw * mix(0.15, 1.0, cornerW) * pow(1.0 - xf, 1.5) * uOptics;
        float2 tangent = float2(-nOut.y, nOut.x);
        float3 acc = float3(0.0), wsum = float3(0.0);
        for (int i = 0; i < 20; i++) {
            float lam = (float(i) + 0.5) / 20.0;
            float c = uDisp * (1.0 - 2.0 * lam);
            float2 along = tangent * (streak * 2.0 * (fract(float(i) * 0.618034 + 0.31) - 0.5));
            float cf = uDisp * (1.0 - 2.0 * lam) * (lam > 0.5 ? 1.0 : 0.5);
            float2 sp = refractSample(u, xf, bwF, 1.5 + uEtaSpread * c, R, dirOut, p + along,
                                      dome + pinchPart * 0.3 * c, offMul);
            float2 focusL = focus - sign(p) * (0.70710678 * uFocusSplit * c * uPlateScale);
            float wFocus = pow(1.0 - xf, uFocusK) * smoothstep(0.0, uRimLine * (1.0 + 0.6 * c), xf);
            sp = mix(sp, mix(p + along, focusL, wFocus), focusW);
            float faceOnly = smoothstep(0.7, 1.0, xf) * uOptics;
            sp *= 1.0 + uFaceDisp * cf * faceOnly;
            float4 l = logoAt(u, data, sp, rblur + 0.12 * streak + uFaceDisp * 0.5 * max(c, 0.0) * faceOnly, foot);
            float3 w = spectrum(lam);
            acc += mix(back, l.rgb, l.a) * w;
            wsum += w;
        }
        float3 trans = acc / wsum;
        float tl = dot(trans, float3(0.2126, 0.7152, 0.0722));
        trans = clamp(tl + (trans - tl) * (1.0 + uVivid * uOptics), 0.0, 1.0);
        // A young droplet is milky; the haze only ever lightens.
        float hazeLum = dot(trans, float3(0.2126, 0.7152, 0.0722));
        float hazeGate = mix(1.0 - smoothstep(0.25, 0.75, hazeLum), smoothstep(0.25, 0.75, hazeLum), uLightGlass);
        trans = mix(trans, liftG, uFrost * 0.45 * hazeGate);

        float glassAmt = pow(1.0 - uDissolve, 1.5);
        float lit = uSpec * glassAmt;
        float3 rimCol = mix(float3(0.80, 0.87, 0.97), float3(1.0), uLightGlass);

        // Light backdrop: the thick edge glows softly white over a clear face, with a hairline that is
        // bright along the top and right and a thin dark silhouette down the left and bottom.
        float sc = uPlateScale;
        float tLum = dot(trans, float3(0.2126, 0.7152, 0.0722));
        float lightOnly = smoothstep(0.35, 0.85, tLum);
        float hw = smoothstep(-0.85, 0.5, dot(nOut, rot(float2(0.5, 0.866), uLightAng)));
        float tileBand = band(s, 0.016 * sc, 0.075 * sc, 0.022 * sc);
        float dropBand = (1.0 - smoothstep(0.06 * sc, 0.13 * sc, s)) * smoothstep(0.0, 0.004 * sc, s);
        float glow = mix(0.32 * tileBand, 0.75 * dropBand, uDrop) * lightOnly;
        float edgeLine = gauss(s, 0.005 * sc, 0.0045 * sc);
        float lip = gauss(s, 0.15 * sc, 0.007 * sc) * uDouble * (1.0 - uDrop);
        float3 lightGlass = mix(trans, float3(1.0), glow * glassAmt);
        lightGlass += (0.075 * hw * edgeLine + 0.06 * (0.4 + 0.6 * hw) * lip) * lit;
        lightGlass *= 1.0 - 0.05 * (1.0 - hw) * edgeLine * glassAmt * (1.0 - uDrop);
        lightGlass = mix(lightGlass, float3(1.0), 0.55 * uDrop * glassAmt * edgeLine);

        // Dark backdrop: a cool rim light that grows toward the steep edge, and a small key highlight.
        float3 Nl = normalize(float3(-grad, 1.0));
        float edge = 1.0 - Nl.z;
        float2 ldir = rot(normalize(float2(-0.62, 0.78)), uLightAng);
        float side = dot(nOut, ldir);
        float fres = pow(edge, 1.5);
        float3 rim = rimCol * fres * (0.35 + 0.65 * max(side, -side * 0.8)) * uRim * 0.65;
        float3 Hv = normalize(normalize(float3(-0.45, 0.6, 0.66)) + float3(0.0, 0.0, 1.0));
        float spc = pow(max(dot(Nl, Hv), 0.0), 140.0) * 0.8 * smoothstep(0.0, 0.25, y1);
        float3 darkGlass = trans * (1.0 - 0.25 * fres) + (rim + float3(spc)) * lit;
        darkGlass = mix(darkGlass, rimCol, uDrop * 0.4 * uSpec * (1.0 - smoothstep(0.0, 0.1 * uPlateScale, s)));
        float3 glass = mix(darkGlass, lightGlass, uLightGlass);

        // While the glass holds the logo a soft band of light crosses the face, brightest near the rim.
        float sweepD = dot(p / uPlateScale, normalize(float2(0.8, 0.6))) - uSweep;
        float sheen = uSheen * glassAmt * exp(-sweepD * sweepD / 0.03) * (0.55 + 0.45 * (1.0 - x));
        glass = mix(glass, float3(1.0), sheen * mix(0.22, 0.42, uLightGlass));

        float cov = clamp(0.5 - sd / soft, 0.0, 1.0);
        col = mix(bg, glass, cov);
    }

    float3 outc = mix(plain, col, uPlateAlpha);
    outc += (hash(fragCoord) - 0.5) / 255.0;
    // Once the glass has gone the frame is the bare logo over black, so outc is already the
    // logo premultiplied by its coverage and only the alpha needs to change.
    return half4(half3(outc), half(mix(1.0, lg.a * uBare, uCutout)));
}
