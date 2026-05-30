//
//  RailBuilder.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/14.
//

import RealityKit
import UIKit

struct RailBuilder {
    
    static func place(in context: RailwayWorldContext, yOffset: Float = 0) async {
        let builder = RailMeshBuilder()
        //builder.y = yOffset
        builder.centerPoints = context.railPolyline
        
        guard
            let railResource = builder.buildRailMesh(),
            let tieResource = builder.buildTieMesh()
        else {
            //print("Rail mesh building was failed.")
            return
        }
        
        await MainActor.run {
            let railMaterials = [SimpleMaterial(color: .rail, isMetallic: false)]
            let rail = ModelEntity(mesh: railResource, materials: railMaterials)
            rail.position = [0, yOffset, 0]
            
            let tieMaterials = [SimpleMaterial(color: .tie, isMetallic: false)]
            let tie = ModelEntity(mesh: tieResource, materials: tieMaterials)
            tie.position = [0, yOffset, 0]
            
            rail.components.set(RailComponent())
            tie.components.set(RailComponent())
            
            context.root.addChild(rail)
            context.root.addChild(tie)
        }
    }
}
