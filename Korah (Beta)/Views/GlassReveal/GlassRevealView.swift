import SwiftUI
import UIKit

// MARK: - Launch reveal
// Swift port of the web `KorahGlassReveal` in
// korah-web/korah-bot/ui-components/liquid-glass-logo-reveal/components/ui/liquid-glass-logo-reveal.tsx.
// Logo prep (fit, signed distance field, mipmaps), the spring timeline and the shader
// (GlassReveal.metal) are the same code, so the frames match the web version. It plays once, holds
// the bare mascot until the app beneath is ready, then the mascot accelerates toward the viewer while
// the black behind it fades, revealing the app.

struct GlassRevealView: View {
    /// Whether the content beneath the overlay is ready (auth check done).
    let isReady: Bool
    let onComplete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var logo: Data?
    @State private var start = Date()
    @State private var played = false
    @State private var exiting = false
    @State private var exitScale = 1.0
    @State private var fadeOut = false
    /// Mirrors `isReady` into @State: the long-running .task captures the view value from launch.
    @State private var ready = false

    var body: some View {
        ZStack {
            Color.black
                .opacity(fadeOut ? 0 : 1)

            GeometryReader { geo in
                TimelineView(.animation(paused: logo == nil || played)) { context in
                    if let logo {
                        Rectangle()
                            .fill(Color.black)
                            .layerEffect(
                                ShaderLibrary.glassReveal(
                                    .floatArray(GlassReveal.uniforms(at: time(at: context.date), size: geo.size, cutout: cutout)),
                                    .data(logo)
                                ),
                                maxSampleOffset: .zero
                            )
                    }
                }
            }
            .scaleEffect(exitScale)
            .opacity(fadeOut ? 0 : 1)
        }
        .ignoresSafeArea()
        .accessibilityLabel("Korah")
        .task {
            if isReady { ready = true }
            logo = await GlassReveal.logoData()
            start = Date()
            try? await Task.sleep(nanoseconds: UInt64(GlassReveal.end * 1_000_000_000))
            played = true
            maybeFinish()
        }
        .onChange(of: isReady) { _, newValue in
            if newValue {
                ready = true
                maybeFinish()
            }
        }
    }

    private func time(at date: Date) -> Double {
        // Reduced motion: the web component shows one still frame with the glass on.
        if reduceMotion { return 1.4 }
        if played { return GlassReveal.end }
        return min(date.timeIntervalSince(start), GlassReveal.end)
    }

    /// After the reveal only the logo stays opaque, so it can fly off over the app.
    /// Reduced motion keeps the glass still frame, so it stays a plain fade.
    private var cutout: Bool { played && !reduceMotion }

    /// Pulls the logo back from the screen, then launches it through once the reveal has played AND the app is ready.
    /// Reduced motion keeps a plain fade.
    private func maybeFinish() {
        guard played, ready, !exiting else { return }
        exiting = true
        let pullBack = reduceMotion ? 0 : 0.3
        if !reduceMotion {
            withAnimation(.easeOut(duration: pullBack)) { exitScale = 0.88 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + pullBack) {
            withAnimation(.timingCurve(0.7, 0, 0.9, 0.5, duration: 0.5)) {
                if !reduceMotion { exitScale = 12 }
                fadeOut = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + pullBack + 0.55) {
            onComplete()
        }
    }
}

#Preview {
    GlassRevealView(isReady: true, onComplete: {})
}

// MARK: - Engine

nonisolated enum GlassReveal {
    // The web component's "dark" look with KorahGlassReveal's props (black background,
    // original colours, no loop) merged in.
    private static let tileSize = 256.0, logoScale = 0.72, finalScale = 1.0
    private static let opticalDepth = 0.75, dispersion = 0.9, colorBleed = 0.45, doubleBevel = 1.0, bevelWidth = 0.22, corner = 5.0
    private static let cornerPull = 1.4, cornerWidth = 1.2, cornerFocus = 0.4, edgeSmear = 1.2, stretch = 0.0, tilt = 0.0, bulge = 1.0
    private static let specular = 1.0, halo = 1.0, shadow = 0.0, ripple = 0.5
    private static let bounce = 0.0, response = 0.42, startSize = 0.2, startZoom = 1.6, glide = 2.3, present = 2.4, drift = 0.05, swell = 0.5, focus = 1.0
    private static let sheen = 1.0, lightTurn = 0.9
    private static let background: [Float] = [0, 0, 0] // #000000
    private static let plateColor: [Float] = [5 / 255, 7 / 255, 11 / 255] // #05070b
    private static let logoColor: [Float] = [1, 1, 1] // #ffffff
    private static let iconPlate = true, originalColors = true, keepPlate = false

    private static let tail = 1.1 // from the glass letting go to everything at rest, seconds
    static let end = present + tail
    /// The web canvas caps devicePixelRatio at 2; the shader runs in those pixels.
    private static let dpr = 2.0

    // MARK: Spring timeline

    private static func clamp01(_ x: Double) -> Double { x < 0 ? 0 : x > 1 ? 1 : x }
    private static func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
    private static func smooth(_ a: Double, _ b: Double, _ x: Double) -> Double {
        let t = clamp01((x - a) / (b - a))
        return t * t * (3 - 2 * t)
    }
    private static func smoother(_ a: Double, _ b: Double, _ x: Double) -> Double {
        let t = clamp01((x - a) / (b - a))
        return t * t * t * (t * (t * 6 - 15) + 10)
    }
    private static func luminance(_ c: [Float]) -> Float { 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2] }

    // Step response of a spring released at t = 0, from 0 toward 1 (damping 1 = no overshoot,
    // response = period of the undamped spring, seconds).
    private static func spring(_ t: Double, _ response: Double, _ damping: Double) -> Double {
        if t <= 0 { return 0 }
        let w = (2 * Double.pi) / response
        if damping >= 1 { return 1 - exp(-w * t) * (1 + w * t) }
        let wd = w * (1 - damping * damping).squareRoot()
        return 1 - exp(-damping * w * t) * (cos(wd * t) + ((damping * w) / wd) * sin(wd * t))
    }

    private static func timeToReach(_ level: Double, _ response: Double, _ damping: Double) -> Double {
        var lo = 0.0
        var hi = 3.0
        for _ in 0..<40 {
            let mid = (lo + hi) / 2
            if spring(mid, response, damping) < level { lo = mid } else { hi = mid }
        }
        return hi
    }

    private static let damping = 1 - bounce
    private static let tl = timeToReach(0.85, response, damping) - 0.01 // the droplet lands: the ripple leaves
    private static let tm = timeToReach(0.92, response, damping) - 0.01 // and spreads into the tile

    /// The shader's uniforms at time T, in the index order GlassReveal.metal reads them.
    static func uniforms(at T: Double, size: CGSize, cutout: Bool) -> [Float] {
        let cw = Double(size.width), ch = Double(size.height)
        let w = max(1, (cw * dpr).rounded())
        let h = max(1, (ch * dpr).rounded())
        let tile = min(tileSize, min(cw, ch) / 1.75)

        let tx = present
        let keep = keepPlate ? 1.0 : 0.0
        let grow = spring(T + 0.01, response, damping)
        let morph = spring(T - tm, 0.4, 1)
        let drop = 1 - smooth(0.05, 1, morph)
        let appear = smooth(0, 0.08, T)
        let drift = self.drift * spring(T - 0.3, 2.2, 1)
        // A quarter of the zoom goes with the landing droplet, the rest glides slowly so the logo lingers
        // big against the rim, where the glass bends it most.
        let zoomIn = 0.25 * spring(T, 0.7, 1) + 0.75 * smoother(0, glide, T)
        let settle = spring(T - 0.5, 2.4, 1)
        let exit = spring(T - tx, 0.95, 1)
        let release = spring(T - tx - 0.05, 0.65, 1)
        let dome = 0.15 * bulge * (1 - smooth(0.4, 0.95, grow))
        let view = (1 + (startZoom - 1) * (1 - zoomIn)) * (1 - 0.045 * settle) * mix(1, finalScale, exit)
        let bandW = mix(bevelWidth, max(bevelWidth, 0.4), drop)
        let plateScale = mix(startSize, 1, grow) * (1 + drift) * (1 + 0.14 * release * (1 - keep)) * (1 - keep * (0.03 * release))

        let values: [Double] = [
            w / 2, h / 2,                                         // 0-1 uCenter
            tile * dpr,                                           // 2 uTile
            h,                                                    // 3 uFlipH
            dpr,                                                  // 4 uDpr
            plateScale,                                           // 5 uPlateScale
            mix(2, corner, morph),                                // 6 uShapeN
            corner,                                               // 7 uCornerN
            1 - smooth(0.55, 1, release),                         // 8 uOptics
            keep > 0 ? appear : appear * (1 - smooth(0.45, 1, release)), // 9 uPlateAlpha
            logoScale * view,                                     // 10 uLogoHalf
            0, 0,                                                 // 11-12 uLogoOff
            keep,                                                 // 13 uKeep
            sheen,                                                // 14 uSheen
            mix(-1.6, 1.6, smoother(0.9, tx - 0.1, T)),           // 15 uSweep
            lightTurn * smoother(0.4, tx + 0.4, T),               // 16 uLightAng
            swell * 0.03 * (1 - zoomIn),                          // 17 uBold
            focus * 0.05 * (1 - smooth(0.3, 0.95, grow)),         // 18 uBlur
            focus * (1 - smooth(0.5, 0.95, grow)),                // 19 uFrost
            0.38 * stretch * smooth(0.1, 0.9, morph) * smooth(0.75, 0.97, zoomIn), // 20 uPinch
            tilt,                                                 // 21 uTilt
            dome,                                                 // 22 uDome
            drop,                                                 // 23 uDrop
            1 + 0.8 * drop,                                       // 24 uRim
            halo * (0.5 + 0.5 * drop) * (1 - keep * release),     // 25 uHalo
            max(shadow * smooth(0.45, 0.8, grow) * (1 - smooth(0, 0.6, morph)), 0.8 * shadow * keep * release), // 26 uShadow
            smooth(0, 0.03, T) * (1 - smooth(0.04, 0.08, T)),     // 27 uGhost
            1 + 0.9 * max(0, T - tl),                             // 28 uRipR
            ripple * smooth(tl, tl + 0.06, T) * exp(-max(0, T - tl) / 0.6), // 29 uRipA
            (1 - keep) * smooth(tx - 0.25, tx, T),                // 30 uBare
            bandW * plateScale,                                   // 31 uReach
            cornerPull,                                           // 32 uCornerPull
            edgeSmear,                                            // 33 uStreak
            cornerWidth,                                          // 34 uWiden
            0.3 * opticalDepth,                                   // 35 uSlab
            0.06,                                                 // 36 uEtaSpread
            cornerFocus,                                          // 37 uFocus
            1.0,                                                  // 38 uFocusK
            0.056 * colorBleed,                                   // 39 uFocusSplit
            0.09,                                                 // 40 uRimLine
            smooth(0.35, 1, morph),                               // 41 uCornerOn
            0.012 * colorBleed,                                   // 42 uGlow
            0.012 * dispersion,                                   // 43 uFaceDisp
            0.85,                                                 // 44 uVivid
            release,                                              // 45 uDissolve
            dispersion,                                           // 46 uDisp
            doubleBevel,                                          // 47 uDouble
            bandW * (1 - release),                                // 48 uBevelW
            specular,                                             // 49 uSpec
            iconPlate ? 1 : 0,                                    // 50 uIconPlate
            originalColors ? 1 : 0,                               // 51 uUseColor
            luminance(background) > 0.5 ? 1 : 0,                  // 52 uLightScene
            luminance(iconPlate ? plateColor : background) > 0.5 ? 1 : 0, // 53 uLightGlass
        ]
        return values.map { Float($0) } + background + plateColor + logoColor + [cutout ? 1 : 0] // 54-63
    }

    // MARK: Logo → texture + signed distance field

    private static let TEX = 1024 // logo texture size
    private static let BOX = 0.75 // share of the texture the logo fills (the rest is room for the SDF)
    @MainActor private static var cached: Data?

    /// SDF (R16F, TEX×TEX) followed by the premultiplied RGBA8 colour mip chain, rows top-down,
    /// the same bytes the web component uploads to its two textures. Built once per launch.
    @MainActor static func logoData() async -> Data {
        if let cached { return cached }
        let data = await Task.detached(priority: .userInitiated) {
            let image = UIImage(named: "newlogo2")!.cgImage!
            let rgba = fitToTexture(image)
            return pack(sdf: buildSdf(rgba), rgba: rgba)
        }.value
        cached = data
        return data
    }

    private static func context() -> CGContext {
        let ctx = CGContext(
            data: nil, width: TEX, height: TEX, bitsPerComponent: 8, bytesPerRow: TEX * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.interpolationQuality = .high
        return ctx
    }

    /// Draws in canvas coordinates (y down) into a context whose rows are stored top-down.
    private static func draw(_ image: CGImage, in ctx: CGContext, x: Double, y: Double, w: Double, h: Double) {
        ctx.draw(image, in: CGRect(x: x, y: Double(TEX) - y - h, width: w, height: h))
    }

    private static func pixels(_ ctx: CGContext) -> UnsafeMutablePointer<UInt8> {
        ctx.data!.assumingMemoryBound(to: UInt8.self)
    }

    // Draws the source into a TEX×TEX canvas, cropped to its visible pixels and fitted into the logo box.
    // Opaque images (JPG, flat PNG) get their corner colour keyed out so the mark becomes the shape.
    private static func fitToTexture(_ source: CGImage) -> [UInt8] {
        let T = Double(TEX)
        let sw = Double(source.width), sh = Double(source.height)
        let tmp = context()
        let s0 = min(T / sw, T / sh)
        let dx0 = (T - sw * s0) / 2
        let dy0 = (T - sh * s0) / 2
        draw(source, in: tmp, x: dx0, y: dy0, w: sw * s0, h: sh * s0)
        let d = pixels(tmp)
        let n = TEX * TEX * 4

        var opaque = true
        var i = 3
        while i < n { if d[i] < 250 { opaque = false; break }; i += 4 * 97 }
        let key = [Double(d[0]), Double(d[1]), Double(d[2])]
        func keyAlpha(_ r: Double, _ g: Double, _ b: Double) -> Double {
            let dist = ((r - key[0]) * (r - key[0]) + (g - key[1]) * (g - key[1]) + (b - key[2]) * (b - key[2])).squareRoot()
            return min(1, max(0, (dist / 441 - 0.08) / 0.2))
        }

        var x0 = TEX, y0 = TEX, x1 = -1, y1 = -1
        for y in 0..<TEX {
            for x in 0..<TEX {
                let i = (y * TEX + x) * 4
                let a = opaque ? keyAlpha(Double(d[i]), Double(d[i + 1]), Double(d[i + 2])) * 255 : Double(d[i + 3])
                if a > 8 {
                    if x < x0 { x0 = x }
                    if x > x1 { x1 = x }
                    if y < y0 { y0 = y }
                    if y > y1 { y1 = y }
                }
            }
        }
        let bw = Double(x1 - x0 + 1)
        let bh = Double(y1 - y0 + 1)
        let s = (T * BOX) / max(bw, bh)

        let out = context()
        draw(source, in: out,
             x: T / 2 - (Double(x0) + bw / 2 - dx0) * s, y: T / 2 - (Double(y0) + bh / 2 - dy0) * s,
             w: sw * s0 * s, h: sh * s0 * s)
        let e = pixels(out)
        if opaque {
            var i = 0
            while i < n {
                let a = Double(e[i + 3])
                let r = a > 0 ? Double(e[i]) * 255 / a : 0, g = a > 0 ? Double(e[i + 1]) * 255 / a : 0, b = a > 0 ? Double(e[i + 2]) * 255 / a : 0
                let na = (a * keyAlpha(r, g, b)).rounded()
                e[i] = UInt8((r * na / 255).rounded()); e[i + 1] = UInt8((g * na / 255).rounded()); e[i + 2] = UInt8((b * na / 255).rounded())
                e[i + 3] = UInt8(na)
                i += 4
            }
        }
        return Array(UnsafeBufferPointer(start: e, count: n))
    }

    // Signed distance field from alpha (TinySDF method): + outside, − inside, in texture units.
    private static func buildSdf(_ rgba: [UInt8]) -> [Float] {
        let n = TEX * TEX
        let INF = 1e20
        var outer = [Double](repeating: 0, count: n)
        var inner = [Double](repeating: 0, count: n)
        for i in 0..<n {
            let a = Double(rgba[i * 4 + 3]) / 255
            if a >= 1 { outer[i] = 0; inner[i] = INF }
            else if a <= 0 { outer[i] = INF; inner[i] = 0 }
            else {
                let dd = 0.5 - a
                outer[i] = dd > 0 ? dd * dd : 0
                inner[i] = dd < 0 ? dd * dd : 0
            }
        }
        var f = [Double](repeating: 0, count: TEX)
        var z = [Double](repeating: 0, count: TEX + 1)
        var v = [Int](repeating: 0, count: TEX)
        f.withUnsafeMutableBufferPointer { f in
            z.withUnsafeMutableBufferPointer { z in
                v.withUnsafeMutableBufferPointer { v in
                    outer.withUnsafeMutableBufferPointer { edt($0, f, v, z, INF) }
                    inner.withUnsafeMutableBufferPointer { edt($0, f, v, z, INF) }
                }
            }
        }
        var sdf = [Float](repeating: 0, count: n)
        for i in 0..<n { sdf[i] = Float((outer[i].squareRoot() - inner[i].squareRoot()) / Double(TEX)) }
        return sdf
    }

    private typealias Buf<T> = UnsafeMutableBufferPointer<T>

    private static func edt(_ grid: Buf<Double>, _ f: Buf<Double>, _ v: Buf<Int>, _ z: Buf<Double>, _ INF: Double) {
        for x in 0..<TEX { edt1d(grid, x, TEX, f, v, z, INF) }
        for y in 0..<TEX { edt1d(grid, y * TEX, 1, f, v, z, INF) }
    }

    private static func edt1d(_ grid: Buf<Double>, _ offset: Int, _ stride: Int, _ f: Buf<Double>, _ v: Buf<Int>, _ z: Buf<Double>, _ INF: Double) {
        v[0] = 0
        z[0] = -INF
        z[1] = INF
        f[0] = grid[offset]
        var k = 0
        var s = 0.0
        for q in 1..<TEX {
            f[q] = grid[offset + q * stride]
            let q2 = Double(q * q)
            while true {
                let r = v[k]
                s = (f[q] - f[r] + q2 - Double(r * r)) / Double(q - r) / 2
                if s <= z[k] {
                    k -= 1
                    if k > -1 { continue }
                }
                break
            }
            k += 1
            v[k] = q
            z[k] = s
            z[k + 1] = INF
        }
        k = 0
        for q in 0..<TEX {
            while z[k + 1] < Double(q) { k += 1 }
            let r = v[k]
            let qr = Double(q - r)
            grid[offset + q * stride] = f[r] + qr * qr
        }
    }

    /// SDF as half floats, then the colour texture and its box-filtered mips down to 1×1
    /// (what generateMipmap gives).
    private static func pack(sdf: [Float], rgba: [UInt8]) -> Data {
        var data = Data(capacity: TEX * TEX * 2 + TEX * TEX * 4 * 4 / 3 + 4)
        sdf.map { Float16($0).bitPattern }.withUnsafeBytes { data.append(contentsOf: $0) }
        var level = rgba
        var size = TEX
        data.append(contentsOf: level)
        while size > 1 {
            let half = size / 2
            var next = [UInt8](repeating: 0, count: half * half * 4)
            for y in 0..<half {
                for x in 0..<half {
                    for c in 0..<4 {
                        let a = Int(level[((2 * y) * size + 2 * x) * 4 + c])
                        let b = Int(level[((2 * y) * size + 2 * x + 1) * 4 + c])
                        let d = Int(level[((2 * y + 1) * size + 2 * x) * 4 + c])
                        let e = Int(level[((2 * y + 1) * size + 2 * x + 1) * 4 + c])
                        next[(y * half + x) * 4 + c] = UInt8((a + b + d + e + 2) / 4)
                    }
                }
            }
            level = next
            size = half
            data.append(contentsOf: level)
        }
        return data
    }
}
