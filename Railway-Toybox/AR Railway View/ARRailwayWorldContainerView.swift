import SwiftUI
import RealityKit
import ARKit

struct ARRailwayWorldContainerView: UIViewRepresentable {

    let worldContexts: [RailwayWorldContext]
    let worldScale: Float
    let ARMode: ARView.CameraMode

    @Environment(RailCanvasSession.self) private var session
    @Environment(TutorialCoordinator.self.self) private var tutorial

    func makeUIView(context: Context) -> ARRailwayWorldView {

        let view = ARRailwayWorldView(
            contexts: worldContexts,
            ARMode: ARMode,
            worldScale: worldScale,
            canvasSession: session,
            tutorialCoordinator: tutorial
        )
        
        return view
    }
    
    func updateUIView(_ uiView: ARRailwayWorldView, context: Context) {
        //uiView.switchARMode(to: ARMode)
    }
    
    private func highlight(_ entity: ModelEntity) {
        guard var material = entity.model?.materials.first as? PhysicallyBasedMaterial else { return }

        let original = material
        
        material.emissiveColor = .init(color: .blue)
        material.emissiveIntensity = 2.0
        
        entity.model?.materials = [material]
        
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            entity.model?.materials = [original]
        }
    }
}
