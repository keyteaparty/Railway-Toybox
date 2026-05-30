//
//  RailMeshBuilder.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/09.
//

import Foundation
import RealityKit
import simd

class RailMeshBuilder {
    
    var centerPoints = [SIMD3<Float>]()
    var y: Float = 0
    var gauge: Float = 0.07
    
    private var meshBuilder = MeshBuilder()
    
    func buildRailMesh() -> MeshResource? {
        guard centerPoints.count > 2 else { return nil }
        resetMeshBuilder()
        
        makeRailLines()
        let built = try? meshBuilder.buildMesh()
        
        resetMeshBuilder()
        return built
    }
    
    func buildTieMesh() -> MeshResource? {
        guard centerPoints.count > 2 else { return nil }
        resetMeshBuilder()
        
        makeTies()
        let built = try? meshBuilder.buildMesh()
        
        resetMeshBuilder()
        return built
    }
    
    func resetMeshBuilder() {
        meshBuilder = MeshBuilder()
    }
    
    private var railSize: SIMD2<Float> {
        SIMD2<Float>(gauge * 0.2, gauge * 0.15)
    }
    
    private var tieSize: SIMD3<Float> {
        SIMD3<Float>(x: gauge * 1.5, y: gauge * 0.11, z: gauge * 0.28)
    }
    
    private var tieInterval: Float {
        gauge * 0.4
    }

    private func forward(at i: Int, points: [SIMD3<Float>]) -> SIMD3<Float> {
        let n = points.count
        guard n >= 2 else { return SIMD3<Float>(1, 0, 0) }

        let prevIndex = (i - 1 + n) % n
        let nextIndex = (i + 1) % n

        let prev = points[prevIndex]
        let curr = points[i]
        let next = points[nextIndex]

        func safeNormalize(_ v: SIMD3<Float>) -> SIMD3<Float> {
            let len = simd_length(v)
            return len > 1e-6 ? (v / len) : SIMD3<Float>(0, 0, 0)
        }

        let a = safeNormalize(SIMD3<Float>(curr.x - prev.x, 0, curr.z - prev.z))
        let b = safeNormalize(SIMD3<Float>(next.x - curr.x, 0, next.z - curr.z))

        let s = a + b
        
        if simd_length(s) > 1e-6 {
            return simd_normalize(s)
        }
        if simd_length(b) > 1e-6 {
            return b
        }
        if simd_length(a) > 1e-6 {
            return a
        }
        
        return SIMD3<Float>(1, 0, 0)
    }
    
    //MARK: - Make Rail
    
    private func makeRailLines() {
        var left = [SIMD3<Float>]()
        var right = [SIMD3<Float>]()
        
        for i in centerPoints.indices {
            let f = forward(at: i, points: centerPoints)
            let (l, r) = leftRightPoints(center: centerPoints[i], forward: f)
            left.append(l)
            right.append(r)
        }
        makeRailLine(from: left)
        makeRailLine(from: right)
    }
    
    private func makeRailLine(from points: [SIMD3<Float>]) {
        
        var pts = points
        pts.removeLast()
        
        let count = pts.count
        guard count >= 2 else { return }

        var left: [SIMD3<Float>] = []
        var right: [SIMD3<Float>] = []
        left.reserveCapacity(count)
        right.reserveCapacity(count)

        for i in 0..<count {
            let f = forward(at: i, points: pts)
            let normal = SIMD3<Float>(-f.z, 0, f.x) // left-right in XZ
            let p = SIMD3<Float>(pts[i].x, 0, pts[i].z)
            left.append(p + normal * (railSize.x * 0.5))
            right.append(p - normal * (railSize.x * 0.5))
        }

        for i in 0..<count {
            let j = (i + 1) % count
            meshBuilder.addBox(left[i], left[j], right[j], right[i], height: railSize.y)
        }
    }
    
    private func leftRightPoints(center: SIMD3<Float>, forward: SIMD3<Float>) -> (l: SIMD3<Float>, r: SIMD3<Float>) {
        let left = SIMD3<Float>(-forward.z, 0, forward.x)  // 90
        let l = center + left * gauge / 2
        let r = center - left * gauge / 2
        return (l, r)
    }
    
    //MARK: -Make Tie
    
    private func makeTies() {
        let halfW = tieSize.x / 2
        let halfD = tieSize.z / 2

        let frequency = 2
        var count = 0

        var lastN: SIMD3<Float>? = nil

        for i in 0..<centerPoints.count {
            if count < frequency {
                count += 1
                continue
            }

            let f = forward(at: i, points: centerPoints)
            var n = SIMD3<Float>(-f.z, 0, f.x) // left-right in XZ
            if let lastN, simd_dot(lastN, n) < 0 {
                n = -n
            }
            lastN = n

            let p = SIMD3<Float>(centerPoints[i].x, y, centerPoints[i].z)

            let a = p + n * halfW + f * halfD
            var b = p + n * halfW - f * halfD
            let c = p - n * halfW - f * halfD
            var d = p - n * halfW + f * halfD

            let crossY = simd_cross(b - a, c - a).y
            if crossY < 0 {
                (b, d) = (d, b)
            }

            meshBuilder.addBox(a, b, c, d, height: tieSize.y)
            count = 0
        }
    }

}
