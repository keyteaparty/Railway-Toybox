//
//  RailwayScenery.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/25.
//

import Foundation
import CoreGraphics

struct RailwayScenery {
    
    var trees: [SIMD2<Float>] = []
    var stones: [SIMD2<Float>] = []
    var logs: [SIMD2<Float>] = []
    
    var isEmpty: Bool {
        trees.isEmpty && stones.isEmpty && logs.isEmpty
    }
    
    func canvasCoordinates(
        origin: CGPoint = .zero,
        size: CGSize,
        scale: CGFloat = 1.0
    ) -> (trees: [CGPoint], stones: [CGPoint], logs: [CGPoint]) {
        
        func canvasP(_ p: SIMD2<Float>) -> CGPoint {
            let x = origin.x + size.width / 2 + CGFloat(p.x) / scale
            let y = origin.y + size.height / 2 - CGFloat(p.y) / scale
            return CGPoint(x: x, y: y)
        }
        
        let trees = trees.map(canvasP)
        let stones = stones.map(canvasP)
        let logs = logs.map(canvasP)
        
        return (trees, stones, logs)
    }
}
