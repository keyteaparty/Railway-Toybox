//
//  SG.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/16.
//

import Foundation
import CoreGraphics
import simd

struct SavitzkyGolay {
    
    enum EdgeMode {
        case clamp   // 端は端の値で埋める（開いた線向け）
        case wrap    // 端を循環させる（閉じた輪郭向け）
    }
    
    // MARK: - Savitzky–Golay (polyOrder=2) for CGPoint
    
    static func savitzkyGolaySmooth2(
        points: [CGPoint],
        window: Int = 9,
        edge: EdgeMode = .clamp
    ) -> [CGPoint] {
        guard points.count >= window, window % 2 == 1 else { return points }
        let coeff = Self.sgCoeffPoly2(window: window)
        guard !coeff.isEmpty else { return points }
        
        let m = window / 2
        
        func idx(_ i: Int) -> Int {
            switch edge {
            case .clamp:
                return min(max(i, 0), points.count - 1)
            case .wrap:
                let n = points.count
                var x = i % n
                if x < 0 { x += n }
                return x
            }
        }
        
        var out = points
        out.reserveCapacity(points.count)
        
        for i in points.indices {
            var sx: CGFloat = 0
            var sy: CGFloat = 0
            for k in -m...m {
                let p = points[idx(i + k)]
                let c = coeff[k + m]
                sx += p.x * c
                sy += p.y * c
            }
            out[i] = CGPoint(x: sx, y: sy)
        }
        return out
    }
    
    // MARK: - Savitzky–Golay (polyOrder=2) for SIMD3<Float>
    
    static func savitzkyGolaySmooth2(points: [SIMD3<Float>],
                              window: Int = 9,
                              edge: EdgeMode = .clamp) -> [SIMD3<Float>] {
        guard points.count >= window, window % 2 == 1 else { return points }
        let coeffF = Self.sgCoeffPoly2(window: window).map { Float($0) }
        guard !coeffF.isEmpty else { return points }
        
        let m = window / 2
        
        func idx(_ i: Int) -> Int {
            switch edge {
            case .clamp:
                return min(max(i, 0), points.count - 1)
            case .wrap:
                let n = points.count
                var x = i % n
                if x < 0 { x += n }
                return x
            }
        }
        
        var out = points
        for i in points.indices {
            var s = SIMD3<Float>(repeating: 0)
            for k in -m...m {
                let p = points[idx(i + k)]
                let c = coeffF[k + m]
                s += p * c
            }
            out[i] = s
        }
        return out
    }
    
    // MARK: - Fixed coefficients (polyOrder=2, smoothing)
    
    private static func sgCoeffPoly2(window: Int) -> [CGFloat] {
        switch window {
        case 7:
            // [-2, 3, 6, 7, 6, 3, -2] / 21
            let w: [CGFloat] = [-2, 3, 6, 7, 6, 3, -2]
            return w.map { $0 / 21 }
        case 9:
            // [-21, 14, 39, 54, 59, 54, 39, 14, -21] / 231
            let w: [CGFloat] = [-21, 14, 39, 54, 59, 54, 39, 14, -21]
            return w.map { $0 / 231 }
        case 11:
            // [-36, 9, 44, 69, 84, 89, 84, 69, 44, 9, -36] / 429
            let w: [CGFloat] = [-36, 9, 44, 69, 84, 89, 84, 69, 44, 9, -36]
            return w.map { $0 / 429 }
        default:
            return []
        }
    }
}
