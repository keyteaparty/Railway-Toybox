//
//  GlassTileGenerator.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/15.
//

import SwiftUI

#Preview {
    Image(uiImage: GrassTileGenerator.makeTile())
        .resizable()
        .scaledToFit()
}

enum GrassTileGenerator {

    static func makeTile(
        size: Int = 512,
        seed: UInt64 = 0xC0FFEE,
        triangleCount: Int = 900,
        baseScale: CGFloat = 1.0
    ) -> UIImage {
        precondition(size > 0)

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: {
            let f = UIGraphicsImageRendererFormat()
            f.opaque = true
            f.scale = 1
            return f
        }())

        var rng = SplitMix64(seed: seed)
        let S = CGFloat(size)

        let base = RGB(r: 0.45, g: 0.80, b: 0.35)

        let topMul: CGFloat = 1.05
        let bottomMul: CGFloat = 0.95

        return renderer.image { ctx in
            let cg = ctx.cgContext

            drawVerticalGradient(
                cg: cg,
                rect: CGRect(x: 0, y: 0, width: S, height: S),
                top: base * topMul,
                bottom: base * bottomMul
            )

            let minR: CGFloat = 3.0 * baseScale
            let maxR: CGFloat = 10.0 * baseScale

            for _ in 0..<triangleCount {

                let cx = rng.nextCGFloat(0, S)
                let cy = rng.nextCGFloat(0, S)

                let r = rng.nextCGFloat(minR, maxR)
                let angle = rng.nextCGFloat(0, .pi * 2)
                let brightness = rng.nextCGFloat(0.90, 1.10)

                var triColor = base * brightness
                triColor = triColor.jitter(
                    rng: &rng,
                    amount: 0.03
                )

                let tri = equilateralTriangle(center: CGPoint(x: cx, y: cy), radius: r, angle: angle)

                drawWrappedPolygon(
                    cg: cg,
                    polygon: tri,
                    tileSize: S,
                    fill: triColor.uiColor,
                    alpha: 0.80
                )
            }

            sprinkleNoise(cg: cg, size: S, rng: &rng, count: Int(S * S / 500), alpha: 0.03)
        }
    }
}

// MARK: - Drawing helpers

private func drawVerticalGradient(cg: CGContext, rect: CGRect, top: RGB, bottom: RGB) {
    let colors = [top.cgColor, bottom.cgColor] as CFArray
    let space = CGColorSpaceCreateDeviceRGB()
    guard let grad = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) else { return }

    cg.saveGState()
    cg.addRect(rect)
    cg.clip()
    cg.drawLinearGradient(
        grad,
        start: CGPoint(x: rect.midX, y: rect.minY),
        end: CGPoint(x: rect.midX, y: rect.maxY),
        options: []
    )
    cg.restoreGState()
}

private func equilateralTriangle(center: CGPoint, radius: CGFloat, angle: CGFloat) -> [CGPoint] {

    let a0 = angle
    let a1 = angle + 2 * .pi / 3
    let a2 = angle + 4 * .pi / 3

    func p(_ a: CGFloat) -> CGPoint {
        CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
    }
    return [p(a0), p(a1), p(a2)]
}

private func drawWrappedPolygon(
    cg: CGContext,
    polygon: [CGPoint],
    tileSize: CGFloat,
    fill: UIColor,
    alpha: CGFloat
) {
    cg.saveGState()
    cg.setFillColor(fill.withAlphaComponent(alpha).cgColor)

    for ox in [-1, 0, 1] {
        for oy in [-1, 0, 1] {
            let dx = CGFloat(ox) * tileSize
            let dy = CGFloat(oy) * tileSize

            cg.beginPath()
            if let first = polygon.first {
                cg.move(to: CGPoint(x: first.x + dx, y: first.y + dy))
                for p in polygon.dropFirst() {
                    cg.addLine(to: CGPoint(x: p.x + dx, y: p.y + dy))
                }
                cg.closePath()
                cg.fillPath()
            }
        }
    }
    cg.restoreGState()
}

private func sprinkleNoise(cg: CGContext, size: CGFloat, rng: inout SplitMix64, count: Int, alpha: CGFloat) {
    cg.saveGState()
    cg.setFillColor(UIColor(white: 0, alpha: alpha).cgColor)
    for _ in 0..<count {
        let x = rng.nextCGFloat(0, size)
        let y = rng.nextCGFloat(0, size)
        cg.fill(CGRect(x: x, y: y, width: 1, height: 1))
    }
    cg.restoreGState()
}

// MARK: - Small utilities

private struct RGB {
    var r: CGFloat
    var g: CGFloat
    var b: CGFloat

    static func *(lhs: RGB, rhs: CGFloat) -> RGB {
        RGB(r: clamp01(lhs.r * rhs), g: clamp01(lhs.g * rhs), b: clamp01(lhs.b * rhs))
    }

    func jitter(rng: inout SplitMix64, amount: CGFloat) -> RGB {
        func j(_ v: CGFloat) -> CGFloat {
            clamp01(v + rng.nextCGFloat(-amount, amount))
        }
        return RGB(r: j(r), g: j(g), b: j(b))
    }

    var uiColor: UIColor { UIColor(red: r, green: g, blue: b, alpha: 1) }
    var cgColor: CGColor { uiColor.cgColor }
}

private func clamp01(_ x: CGFloat) -> CGFloat { min(1, max(0, x)) }

private struct SplitMix64 {
    private var state: UInt64
    init(seed: UInt64) { self.state = seed }

    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextDouble01() -> Double {
        let x = nextUInt64() >> 11
        return Double(x) * (1.0 / Double(1 << 53))
    }

    mutating func nextCGFloat(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        let t = CGFloat(nextDouble01())
        return a + (b - a) * t
    }
}
