//
//  SceneryBuilder.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/14.
//

import UIKit
import RealityKit

class SceneryBuilder {
    
    // MARK: - Tunables
    
    let contexts: [RailwayWorldContext]
    
    var yOffset: Float = 0
    
    var margin: Float = 0.3
    
    var scenery: RailwayScenery?
    
    init(for contexts: [RailwayWorldContext]) {
        self.contexts = contexts
    }
    
    // MARK: - Place Entities
    
    func placeSceneries(on anchor: AnchorEntity, bounds: WorldBounds) {
        
        let railPolylines = collectRailPolylines(from: contexts)
        
        if railPolylines.isEmpty { return }
        
        let scenery: RailwayScenery
        
        if let cached = self.scenery {
            scenery = cached
        } else {
            guard let made = Self.makeScenery(bounds: bounds.marginApplied(margin), railPolylines: railPolylines) else {
                //print("[SceneryBuilder] Failed to make scenery")
                return
            }
            self.scenery = made
            scenery = made
        }
        
        if let tree1 = try? ModelEntity.load(named: "tree5"), let tree2 =  try? ModelEntity.load(named: "tree6") {
            placeEntity(on: anchor, points: scenery.trees, prototypes: [tree1, tree2], scale: 0.35)
        }
        
        if let stone = try? ModelEntity.load(named: "stone") {
            placeEntity(on: anchor, points: scenery.stones, prototypes: [stone], scale: 0.5)
        }
        
        if let tree = try? ModelEntity.load(named: "log") {
            placeEntity(on: anchor, points: scenery.logs, prototypes: [tree], scale: 0.4)
        }
    }
    
    // MARK: - Placer Core
    
    static func makeScenery(bounds: WorldBounds, railPolylines: [[SIMD2<Float>]], contexts: [RailwayWorldContext] = []) -> RailwayScenery? {
        
        let randomTriesPerItem = 200
        
        if bounds.width <= 0 || bounds.depth <= 0 {
            //print("[SceneryBuilder] unionBounds became invalid after margin/inset: \(bounds)")
            return nil
        }
        
        let treePoints = Self.generateRandomPoints(
            bounds: bounds,
            contexts: contexts,
            railPolylines: railPolylines,
            density: 0.25,
            baseCount: 4,
            minCount: 3,
            maxCount: 50,
            minRailDistance: 0.35,
            minSpacing: 0.85,
            maxRailDistanceForHighDensity: nil,
            farMinProbability: 0.18,
            triesPerItem: randomTriesPerItem
        )
        
        let stonePoints = Self.generateRandomPoints(
            bounds: bounds,
            contexts: contexts,
            railPolylines: railPolylines,
            density: 0.15,
            baseCount: 5,
            minCount: 3,
            maxCount: 20,
            minRailDistance: 0.5,
            minSpacing: 0.5,
            maxRailDistanceForHighDensity: nil,
            farMinProbability: 0.18,
            triesPerItem: randomTriesPerItem
        )
        
        let logPoints = Self.generateRandomPoints(
            bounds: bounds,
            contexts: contexts,
            railPolylines: railPolylines,
            density: 0.15,
            baseCount: 1,
            minCount: 1,
            maxCount: 8,
            minRailDistance: 0.35,
            minSpacing: 0.5,
            maxRailDistanceForHighDensity: nil,
            farMinProbability: 0.18,
            triesPerItem: randomTriesPerItem
        )
        
        return RailwayScenery(trees: treePoints, stones: stonePoints, logs: logPoints)
    }
    
    // p is world location 
//    private static func isImageArea(
//        at p: SIMD2<Float>,
//        contexts: [RailwayWorldContext]
//    ) -> Bool {
//        guard let context = contexts.first else { return false }
//        
//        let scale = context.worldScale
//        let images = contexts.compactMap(\.canvasImage)
//        
//        for image in images {
//            let ip = context.imagePlanePosition(for: image)
//            
//            let minX = ip.x - Float(image.frame.width / 2) * scale
//            let maxX = ip.x + Float(image.frame.width / 2) * scale
//            let minZ = ip.z - Float(image.frame.height / 2) * scale
//            let maxZ = ip.z + Float(image.frame.height / 2) * scale
//            
//            if minX < p.x && p.x < maxX && minZ < p.y && p.y < maxZ {
//                return true
//            }
//        }
//        return false
//    }
    
    private static func isPointInsidePolygon(_ p: SIMD2<Float>, polygon: [SIMD2<Float>]) -> Bool {
        // polygon は閉じてなくてもOK（最後->最初を自動で結ぶ）
        let n = polygon.count
        guard n >= 3 else { return false }

        var inside = false
        var j = n - 1
        for i in 0..<n {
            let pi = polygon[i]
            let pj = polygon[j]

            // pi.y と pj.y の間に p.y があるか（水平辺は安全にスキップされる）
            let intersect = ((pi.y > p.y) != (pj.y > p.y))
            if intersect {
                // 辺が p.y の高さで交差する x 座標を求める
                let x = (pj.x - pi.x) * (p.y - pi.y) / max(1e-6, (pj.y - pi.y)) + pi.x
                if p.x < x { inside.toggle() }
            }

            j = i
        }
        return inside
    }
    
    private func collectRailPolylines(from contexts: [RailwayWorldContext]) -> [[SIMD2<Float>]] {
        var result: [[SIMD2<Float>]] = []
        result.reserveCapacity(contexts.count)
        
        for ctx in contexts {
            let offset = ctx.root.position
            let ox = offset.x
            let oz = offset.z
            
            let poly = ctx.railPolyline.map { p in
                SIMD2<Float>(p.x + ox, p.z + oz)
            }
            if poly.count >= 2 {
                result.append(poly)
            }
        }
        return result
    }
    
    private func placeEntity(
        on anchor: AnchorEntity,
        points: [SIMD2<Float>],
        prototypes: [Entity],
        scale: Float
    ) {
        for p in points {
            guard let entity = prototypes.randomElement()?.clone(recursive: true) else {
                continue
            }
            entity.transform.scale = SIMD3(repeating: scale)
            entity.transform.translation = SIMD3<Float>(p.x, yOffset, p.y)
            entity.transform.rotation = simd_quatf(
                angle: Float.random(in: 0..<(Float.pi * 2)),
                axis: [0, 1, 0]
            )
            anchor.addChild(entity)
        }
    }
    
    private static func generateRandomPoints(
        bounds: WorldBounds,
        contexts: [RailwayWorldContext],
        railPolylines: [[SIMD2<Float>]],
        density: Float,
        baseCount: Int,
        minCount: Int,
        maxCount: Int,
        minRailDistance: Float,
        minSpacing: Float,
        maxRailDistanceForHighDensity: Float?,
        farMinProbability: Float,
        triesPerItem: Int
    ) -> [SIMD2<Float>] {
        
        let area = bounds.width * bounds.depth
        
        // Expected count from density; rounded to an integer.
        var count = Int((area * density).rounded()) + baseCount

        count = max(count, minCount)
        count = min(count, maxCount)

        let maxFeasible = Int((area / max(1e-6, minSpacing * minSpacing)).rounded())
        count = min(count, maxFeasible)

        if count <= 0 {
            return []
        }
        
        if count <= 0 { return [] }
        
        let minX = bounds.minX
        let maxX = bounds.maxX
        let minZ = bounds.minZ
        let maxZ = bounds.maxZ
        
        // Grid acceleration for spacing checks
        let cellSize: Float = minSpacing / sqrt(2)
        let gridWidth = Int(ceil((maxX - minX) / cellSize))
        let gridHeight = Int(ceil((maxZ - minZ) / cellSize))
        if gridWidth <= 0 || gridHeight <= 0 { return [] }
        var grid = Array(repeating: -1, count: gridWidth * gridHeight)
        
        func gridIndex(_ p: SIMD2<Float>) -> Int? {
            let gx = Int(floor((p.x - minX) / cellSize))
            let gz = Int(floor((p.y - minZ) / cellSize))
            guard gx >= 0, gz >= 0, gx < gridWidth, gz < gridHeight else { return nil }
            return gz * gridWidth + gx
        }
        
        func inBounds(_ p: SIMD2<Float>) -> Bool {
            p.x >= minX && p.x <= maxX && p.y >= minZ && p.y <= maxZ
        }
        
        func randomPointInBounds() -> SIMD2<Float> {
            SIMD2<Float>(Float.random(in: minX...maxX), Float.random(in: minZ...maxZ))
        }
        
        func distancePointToSegment(_ p: SIMD2<Float>, _ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float {
            let ab = b - a
            let ap = p - a
            let abLen2 = simd_dot(ab, ab)
            if abLen2 <= 1e-10 { return simd_distance(p, a) }
            var t = simd_dot(ap, ab) / abLen2
            t = min(1, max(0, t))
            let proj = a + ab * t
            return simd_distance(p, proj)
        }
        
        func distanceToAnyRail(_ p: SIMD2<Float>) -> Float {
            var best: Float = .greatestFiniteMagnitude
            for poly in railPolylines {
                for i in 0..<(poly.count - 1) {
                    let d = distancePointToSegment(p, poly[i], poly[i + 1])
                    if d < best { best = d }
                }
            }
            return best
        }
        
        func railDensityAcceptance(_ dRail: Float) -> Bool {
            guard let band = maxRailDistanceForHighDensity else { return true }
            if dRail <= band { return true }
            let falloff: Float = band * 2.0
            let t = min(1, max(0, (dRail - band) / max(1e-6, falloff)))
            let prob = max(farMinProbability, 1.0 - t)
            return Float.random(in: 0...1) < prob
        }
        
        func isValid(_ p: SIMD2<Float>, placed: [SIMD2<Float>]) -> Bool {
            
            guard inBounds(p) else { return false }
            
            let dRail = distanceToAnyRail(p)
            if dRail < minRailDistance {
                return false
            }
            
            if !railDensityAcceptance(dRail) {
                return false
            }
            
            guard let gi = gridIndex(p) else {
                return false
            }
            
            let gx = gi % gridWidth
            let gz = gi / gridWidth
            
            for nz in max(0, gz - 2)...min(gridHeight - 1, gz + 2) {
                for nx in max(0, gx - 2)...min(gridWidth - 1, gx + 2) {
                    let idx = nz * gridWidth + nx
                    let pIndex = grid[idx]
                    if pIndex >= 0 {
                        if simd_distance(placed[pIndex], p) < minSpacing { return false }
                    }
                }
            }
            
            for polyline in railPolylines {
                if Self.isPointInsidePolygon(p, polygon: polyline) {
                    return false
                }
            }
            
            return true
        }
        
        var placed: [SIMD2<Float>] = []
        placed.reserveCapacity(count)
        
        let maxTries = max(1, triesPerItem) * count
        var tries = 0
        
        while placed.count < count && tries < maxTries {
            tries += 1
            let p = randomPointInBounds()
            if isValid(p, placed: placed) {
                let newIndex = placed.count
                placed.append(p)
                if let gi = gridIndex(p) { grid[gi] = newIndex }
            }
        }
        
        if placed.count < count {
            //print("[SceneryBuilder] Random placement stopped early: placed=\(placed.count), target=\(count), tries=\(tries)")
        }
        
        return placed
    }
}


