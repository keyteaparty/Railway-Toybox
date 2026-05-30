//
//  WorldBounds.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/15.
//

import Foundation

struct WorldBounds {
    
    var minX: Float
    var maxX: Float
    var minZ: Float
    var maxZ: Float

    var width: Float { maxX - minX }
    var depth: Float { maxZ - minZ }
    
    init(minX: Float, maxX: Float, minZ: Float, maxZ: Float) {
        self.minX = minX
        self.maxX = maxX
        self.minZ = minZ
        self.maxZ = maxZ
    }
    
    init(cgSize: CGSize, worldScale: CGFloat) {
        let width = Float(cgSize.width * worldScale)
        let depth = Float(cgSize.height * worldScale)
        
        self.init(
            minX: width / 2 * -1,
            maxX: width / 2,
            minZ: depth / 2 * -1,
            maxZ: depth / 2)
    }
    
    var center: SIMD3<Float> {
        SIMD3<Float>((minX + maxX) * 0.5, 0, (minZ + maxZ) * 0.5)
    }
    
    var size: SIMD2<Float> {
        SIMD2<Float>(width, depth)
    }
    
    func marginApplied(_ margin: Float) -> WorldBounds {
        WorldBounds(
            minX: minX * (margin + 1),
            maxX: maxX * (margin + 1),
            minZ: minZ * (margin + 1),
            maxZ: maxZ * (margin + 1))
    }
    
    static func union(bounds: [WorldBounds]) -> WorldBounds? {
        guard let first = bounds.first else { return nil }

        var minX = first.minX
        var maxX = first.maxX
        var minZ = first.minZ
        var maxZ = first.maxZ

        for b in bounds.dropFirst() {
            minX = min(minX, b.minX)
            maxX = max(maxX, b.maxX)
            minZ = min(minZ, b.minZ)
            maxZ = max(maxZ, b.maxZ)
        }

        return WorldBounds(minX: minX, maxX: maxX, minZ: minZ, maxZ: maxZ)
    }
}
