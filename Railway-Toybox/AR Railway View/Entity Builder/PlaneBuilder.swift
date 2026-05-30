//
//  GroundBuilder.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/14.
//

import UIKit
import RealityKit

class PlaneBuilder {
    
    static func placeImagePlane(in context: RailwayWorldContext, image: CanvasImage? = nil, yOffset: Float = 0) async {
        
        guard let image = image ?? context.canvasImage else { return }
        
        let frame = image.frame
        let width = Float(frame.width) * context.worldScale
        let depth = Float(frame.height) * context.worldScale

        let uiImage = image.subjectImage ?? image.image
        let options = TextureResource.CreateOptions(semantic: .color)
        
        guard
            let cgImage = uiImage.cgImage,
            let texture = try? await TextureResource(image: cgImage, withName: nil, options: options) else {
            return
        }
        
        await MainActor.run {
            var material = UnlitMaterial(texture: texture)
            material.blending = .transparent(opacity: 1.0)
            
            let plane = ModelEntity(mesh: .generatePlane(width: width, depth: depth), materials: [material])
            plane.position = context.imagePlanePosition(for: image)
            plane.position.y = yOffset

            context.root.addChild(plane)
        }
    }
    
    static func placeGroundPlane(
        in anchor: AnchorEntity,
        bounds: WorldBounds,
        thickness: Float,
        margin: Float = 0.5
    ) async {
        let h = thickness
        let w = bounds.width * (1 + margin)
        let d = bounds.depth * (1 + margin)

        let boxSize = SIMD3<Float>(w, h, d)
        let maxSide = max(w, d)
        let cornerRadius: Float = h / 2

        let grassImage = GrassTileGenerator.makeTile(size: Int(maxSide) * 200, triangleCount: Int(maxSide) * 400)
//        let sideTextureImage = Self.makeGroundSideTextureImage(
//            size: CGSize(width: CGFloat(w * 100), height: CGFloat(h * 100)),
//            topColor: UIColor(red: 0.45, green: 0.80, blue: 0.35, alpha: 1),
//            bottomColor: .tie
//        )

        let options = TextureResource.CreateOptions(semantic: .color)
        guard
            let grassCGImage = grassImage.cgImage,
            let topTexture = try? await TextureResource(image: grassCGImage, withName: nil, options: options)
        else {
            return
        }

        await MainActor.run {
            var topMaterial = UnlitMaterial()
            topMaterial.color = .init(tint: .white, texture: .init(topTexture))

            let ground = ModelEntity(
                mesh: .generateBox(size: boxSize, cornerRadius: cornerRadius),
                materials: [topMaterial]
            )

            ground.position.y = boxSize.y / 2
            anchor.addChild(ground)
        }
    }
}
