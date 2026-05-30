//
//  MeshBuilder.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/09.
//

import Foundation
import RealityKit
import simd

struct MeshBuilder {
    
    var positions = [SIMD3<Float>]()
    var indicies = [UInt32]()
    var normals = [SIMD3<Float>]()
    
    func buildMesh() throws -> MeshResource {
        var descriptor = MeshDescriptor()
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.primitives = .triangles(indicies)
        descriptor.normals = MeshBuffers.Normals(normals)
        return try MeshResource.generate(from: [descriptor])
    }
    
    mutating func addQuad(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ d: SIMD3<Float>, normal: SIMD3<Float>) {
        let base = UInt32(positions.count)
        positions += [a, b, c, d]
        normals += [normal, normal, normal, normal]
        indicies += [base, base + 1, base + 2, base, base + 2, base + 3]
    }
    
    mutating func addBox(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ d: SIMD3<Float>, height: Float) {

        let e = SIMD3<Float>(a.x, a.y + height, a.z)
        let f = SIMD3<Float>(b.x, b.y + height, b.z)
        let g = SIMD3<Float>(c.x, c.y + height, c.z)
        let h = SIMD3<Float>(d.x, d.y + height, d.z)

        func faceNormal(_ p0: SIMD3<Float>, _ p1: SIMD3<Float>, _ p2: SIMD3<Float>) -> SIMD3<Float> {
            let n = simd_cross(p1 - p0, p2 - p0)
            let len = simd_length(n)
            return len > 1e-6 ? (n / len) : SIMD3<Float>(0, 1, 0)
        }

        // Bottom
        addQuad(a, d, c, b, normal: faceNormal(a, d, c))
        // Top
        addQuad(e, f, g, h, normal: faceNormal(e, f, g))

        // Sides (wind so normals point outward assuming a->b->c->d is CCW when viewed from +Y).
        // AB side
        addQuad(a, b, f, e, normal: faceNormal(a, b, f))
        // BC side
        addQuad(b, c, g, f, normal: faceNormal(b, c, g))
        // CD side
        addQuad(c, d, h, g, normal: faceNormal(c, d, h))
        // DA side
        addQuad(d, a, e, h, normal: faceNormal(d, a, e))
    }
}
