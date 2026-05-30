//
//  RailwayWorldBuilder.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/25.
//

import Foundation
import RealityKit
import CoreGraphics

class RailwayWorldBuilder {
    
    var worldScale: Float = 0.005
    var groundThickness: Float = 0.1
    var railHeight: Float = 0.07
    var scenery: RailwayScenery? = nil
    
    init(for anchor: AnchorEntity) {
        self.anchor = anchor
    }
    
    private let anchor: AnchorEntity
    
    private var imageY: Float { groundThickness + worldScale * 6 }
    private var railY: Float { imageY + worldScale }
    private var trainY: Float { railY + railHeight }
    
    @discardableResult
    func build(with contexts: [RailwayWorldContext]) async -> SIMD2<Float>? {
        
        guard
            let union2D = unionBounds2D(for: contexts),
            let bounds = worldBounds(for: contexts) else { return nil }
        
        await PlaneBuilder.placeGroundPlane(
            in: anchor,
            bounds: bounds,
            thickness: groundThickness,
            margin: 0.4)
        
        
        for context in contexts {
            await context.root.removeFromParent()
            
            await setupRails(for: context)
            
            await PlaneBuilder.placeImagePlane(in: context, yOffset: imageY)
            
            await MainActor.run {
                let position = worldPotion(for: context, unionBounds: union2D)
                context.root.position = position
                
                anchor.addChild(context.root)
            }
        }
        
        await MainActor.run {
            setupScenery(with: contexts)
           
            for context in contexts {
                setupTrain(for: context)
            }
        }
        
        return bounds.size
    }
    
    private func unionBounds2D(for contexts: [RailwayWorldContext]) -> CGRect? {
        let bounds2Ds = contexts.map(\.bounds2D)
        guard let first = bounds2Ds.first else { return nil }
        
        return bounds2Ds.dropFirst().reduce(first) {
            $0.union($1)
        }
    }
    
    private func worldBounds(for contexts: [RailwayWorldContext]) -> WorldBounds? {
        
        guard let union2D = unionBounds2D(for: contexts) else { return nil }
                     
        return WorldBounds(cgSize: union2D.size, worldScale: CGFloat(worldScale))
    }
    
    private func worldPotion(for context: RailwayWorldContext, unionBounds: CGRect) -> SIMD3<Float> {
        let unionCenter = CGPoint(x: unionBounds.midX, y: unionBounds.midY)
        let position = SIMD3<Float>(
            x: Float(context.center2D.x - unionCenter.x),
            y: 0,
            z: Float(context.center2D.y - unionCenter.y)
        )
        return position * worldScale
    }
    
    private func setupRails(for context: RailwayWorldContext) async {
        guard await context.root.children.isEmpty else {
            return
        }
        await RailBuilder.place(in: context, yOffset: railY)
        
        guard let image = context.canvasImage else { return }
        
        await PlaneBuilder.placeImagePlane(in: context, image: image)
    }
    
    private func setupScenery(with contexts: [RailwayWorldContext]) {
        guard let bounds = worldBounds(for: contexts) else { return }
        
        let builder = SceneryBuilder(for: contexts)
        builder.scenery = scenery
        builder.margin = 0.25
        builder.yOffset = groundThickness
        builder.placeSceneries(on: anchor, bounds: bounds)
    }
    
    private func setupTrain(for context: RailwayWorldContext) {
        guard let controller = context.trainController else {
            return
        }
        if controller.trainEntity1 == nil {
            controller.yOffset = trainY
            controller.setupTrainEntity()
            controller.addTrainEntity(to: context.root)
        }
        //controller.start(in: self.scene)
    }
}
