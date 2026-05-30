//
//  RailwayWorldContext.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/15.
//

import Foundation
import RealityKit
import CoreGraphics

class RailwayWorldContext {
    
    let root = Entity()
    let bounds2D: CGRect
    
    let railPolyline: [SIMD3<Float>]
    let canvasImage: CanvasImage?
    //let imagePlanePosition: SIMD3<Float>?
    
    let bounds: WorldBounds
    let worldPosition: SIMD3<Float>? = nil
    let worldScale: Float
    
    var trainController: TrainController? = nil
    //var trainState: TrainState
    
    init?(railStroke: Stroke, canvasImage: CanvasImage? = nil, worldScale: Float) {
        
        self.worldScale = worldScale
        
        self.railPolyline = Self.makeWorldPolyline(from: railStroke, worldScale: worldScale)

        guard let bounds = Self.makeBounds(for: railPolyline) else { return nil }
        self.bounds = bounds
        
        self.bounds2D = Self.makeBounds2D(from: railStroke)
        self.canvasImage = canvasImage
    }
    
    init(railPolyline: [SIMD3<Float>], bounds: WorldBounds, bounds2D: CGRect, worldScale: Float) {
        self.railPolyline = railPolyline
        self.bounds2D = bounds2D
        self.worldScale = worldScale
        self.bounds = bounds
        self.canvasImage = nil
    }
    
    var size2D: SIMD2<Float> {
        SIMD2<Float>(x: bounds.width, y: bounds.depth) / worldScale
    }
    
    var center2D: CGPoint {
        CGPoint(x: bounds2D.midX, y: bounds2D.midY)
    }
    
    func imagePlanePosition(for image: CanvasImage) -> SIMD3<Float> {
        Self.makeImagePlanePosition(from: image, center2D: center2D, worldScale: worldScale)
    }
    
    static func makeBounds2D(from stroke: Stroke) -> CGRect {
        stroke.points.reduce(.null) { rect, point in
            rect.union(CGRect(origin: point, size: .zero))
        }
    }
    
    static func worldPosition(of point: CGPoint, center2D: CGPoint, worldScale: Float) -> SIMD3<Float> {
        let x = Float(point.x - center2D.x) * worldScale
        let z = Float(point.y - center2D.y) * worldScale
        return SIMD3<Float>(x, 0, z)
    }
    
    private static func makeWorldPolyline(from stroke: Stroke, worldScale: Float) -> [SIMD3<Float>] {
        let center2D = stroke.centerPoint
        let sg = SavitzkyGolay.savitzkyGolaySmooth2(points: stroke.points, window: 9, edge: .wrap)
        return sg.map { point in
            worldPosition(of: point, center2D: center2D, worldScale: worldScale)
        }
    }
    
    private static func makeImagePlanePosition(from image: CanvasImage, center2D: CGPoint, worldScale: Float) -> SIMD3<Float> {
        let frame = image.frame
        let imageCenter = CGPoint(x: frame.midX, y: frame.midY)
        return worldPosition(of: imageCenter, center2D: center2D, worldScale: worldScale)
    }
    
    private static func makeBounds(for polyline: [SIMD3<Float>]) -> WorldBounds? {
        guard !polyline.isEmpty else { return nil }
        let xValues = polyline.map(\.x)
        let zValues = polyline.map(\.z)

        let minX = xValues.min() ?? 0
        var maxX = xValues.max() ?? 0
        let minZ = zValues.min() ?? 0
        var maxZ = zValues.max() ?? 0

        // Avoid zero-size planes.
        if maxX - minX < 0.001 { maxX = minX + 0.001 }
        if maxZ - minZ < 0.001 { maxZ = minZ + 0.001 }

        return WorldBounds(minX: minX, maxX: maxX, minZ: minZ, maxZ: maxZ)
    }
}
