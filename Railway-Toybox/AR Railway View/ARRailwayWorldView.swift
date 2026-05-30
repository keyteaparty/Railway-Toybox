//
//  RailwayWorldContainerView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/08.
//

import UIKit
import RealityKit
import ARKit

class ARRailwayWorldView: ARView {
    
    let ARMode: CameraMode
    let canvasSession: RailCanvasSession?
    let tutorial: TutorialCoordinator?
    let scenery: RailwayScenery?
    let isForWelcome: Bool
    
    var onAnchorPlaced: () -> Void
    
    private let contexts: [RailwayWorldContext]
    private let anchor: AnchorEntity
    private let worldScale: Float
    
    private var hasPlacedAnchor: Bool = false
    
    private let groundThickness: Float = 0.1
    private let railHeight: Float = 0.007
    
    private let spinController = EntitySpinController()
    private let gestureDelegate = GestureCoordinator()
    
    private var worldSize: SIMD2<Float>?

    init(
        contexts: [RailwayWorldContext],
        scenery: RailwayScenery? = nil,
        ARMode: CameraMode,
        worldScale: Float = 0.005,
        canvasSession: RailCanvasSession? = nil,
        tutorialCoordinator: TutorialCoordinator? = nil,
        isForWelcome: Bool = false,
        onAnchorPlaced: @escaping () -> Void = {}
    ) {
        self.anchor = AnchorEntity(world: .zero)
        self.worldScale = worldScale
        self.ARMode = ARMode
        self.contexts = contexts
        self.scenery = scenery
        self.isForWelcome = isForWelcome
        self.canvasSession = canvasSession
        self.tutorial = tutorialCoordinator
        self.onAnchorPlaced = onAnchorPlaced
        
        super.init(
            frame: .zero,
            cameraMode: ARMode,
            automaticallyConfigureSession: ARMode == .ar)
        
        Task {
            await setupWorld(with: contexts)
            
            await MainActor.run {
                if ARMode == .ar {
                    setupARView()
                }
                else if ARMode == .nonAR {
                    setupNonARView()
                }
            }
        }
        
        //debugOptions = [.showStatistics]
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    required init(frame frameRect: CGRect) {
        fatalError("init(frame:) has not been implemented")
    }

    deinit {
        session.pause()
    }
    
    private func setupWorld(with contexts: [RailwayWorldContext]) async {
        let builder = RailwayWorldBuilder(for: anchor)
        builder.worldScale = worldScale
        builder.groundThickness = groundThickness
        builder.railHeight = railHeight
        builder.scenery = scenery
        
        let size = await builder.build(with: contexts)
        self.worldSize = size
        
        await MainActor.run {
            for context in contexts {
                context.trainController?.start(in: self.scene)
            }
        }
    }
    
    // MARK: - Setup ARView
    
    private func setupNonARView() {
        cameraMode = .nonAR
        automaticallyConfigureSession = false
        environment.background = .color(.clear)
        
        setupCameraToFit()
        
        scene.addAnchor(anchor)
        
        onAnchorPlaced()
        
        hasPlacedAnchor = true
        
        canvasSession?.temporaryHint = nil
        
        if isForWelcome {
            anchor.position.y = 0.3
            spinController.start(target: anchor)
        } else {
            
            let panGesture1 = UIPanGestureRecognizer(target: self, action: #selector(handleRotatePan))
            panGesture1.maximumNumberOfTouches = 1
            addGestureRecognizer(panGesture1)
            
            let panGesture2 = UIPanGestureRecognizer(target: self, action: #selector(handleTwoFingerPan))
            panGesture2.minimumNumberOfTouches = 2
            addGestureRecognizer(panGesture2)
            
            let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handleNonARPinch))
            addGestureRecognizer(pinchGesture)
            
            panGesture1.delegate = gestureDelegate
            panGesture2.delegate = gestureDelegate
            pinchGesture.delegate = gestureDelegate
        }
    }

    private func setupARView() {
        
        if let tutorial, !tutorial.isInTutorial {
            canvasSession?.temporaryHint = .tapSurface2
        }
        
        // setup session
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal]
        config.environmentTexturing = .automatic
        
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.personSegmentationWithDepth) {
            config.frameSemantics.insert(.personSegmentationWithDepth)
        }
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
            
        }
        
        config.isAutoFocusEnabled = false
        
        //session.delegate = self
        session.run(config)
        environment.background = .cameraFeed()
        
        // add gestures
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        addGestureRecognizer(tapGesture)
        
        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handleARPinch))
        addGestureRecognizer(pinchGesture)
        
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handleRotatePan))
        addGestureRecognizer(panGesture)
    }
    
    // MARK: - AR Gesture
    
    private let arMinScale: Float = 0.02
    private let arMaxScale: Float = 0.5
    private var arScale: Float = 0.05
    private var arYaw: Float = 0
    
    private func applyARScale() {
        arScale = max(arMinScale, min(arMaxScale, arScale))
        anchor.transform.scale = SIMD3<Float>(repeating: arScale)
    }
    
    private func applyARRotation() {
        let rotation = simd_quatf(angle: arYaw, axis: [0, 1, 0])
        anchor.transform.rotation = rotation
    }
    
    @objc private func handleTap(_ g: UITapGestureRecognizer) {
        let location = g.location(in: self)
        
        let results = raycast(from: location, allowing: .existingPlaneGeometry, alignment: .horizontal)
        
        guard let hit = results.first else { return }
        
        anchor.transform = Transform(matrix: hit.worldTransform)
        applyARScale()
        applyARRotation()
        
        if !hasPlacedAnchor {
            scene.addAnchor(anchor)
            onAnchorPlaced()
            hasPlacedAnchor = true
            canvasSession?.temporaryHint = nil
            
            Task {
                await tutorial?.incrementStep()
            }
        }
        
        //print(contexts.map(\.root.position))
    }
    
    @objc private func handleARPinch(_ g: UIPinchGestureRecognizer) {
        
        let next = arScale * Float(g.scale)
        arScale = max(arMinScale, min(arMaxScale, next))
        anchor.transform.scale = SIMD3<Float>(repeating: arScale)
        g.scale = 1.0
    }

    
    //MARK: - NonAR Gesture
    
    private var nonARYaw: Float = 0
    private var nonARPitch: Float = 0
    private var translationXZ = SIMD2<Float>(0, 0)
    
    @objc private func handleRotatePan(_ g: UIPanGestureRecognizer) {
        let rotationSpeed: Float = 0.005
        
        let t = g.translation(in: self)
        g.setTranslation(.zero, in: self)
        
        nonARYaw += Float(t.x) * rotationSpeed
        nonARPitch += Float(t.y) * rotationSpeed
        nonARPitch = max(-1.2, min(1.2, nonARPitch))

        let qYaw = simd_quatf(angle: nonARYaw, axis: [0, 1, 0])
        let qPitch = simd_quatf(angle: 0, axis: [1, 0, 0])
        anchor.transform.rotation = simd_mul(qYaw, qPitch)
    }
    
    @objc private func handleTwoFingerPan(_ g: UIPanGestureRecognizer) {
        let panSpeed: Float = 0.005
        
        let t = g.translation(in: self)
        g.setTranslation(.zero, in: self)
        
        translationXZ.x += Float(t.x) * panSpeed
        translationXZ.y += Float(t.y) * panSpeed
        anchor.transform.translation = SIMD3<Float>(translationXZ.x, 0, translationXZ.y)
    }
    
    @objc private func handleNonARPinch(_ g: UIPinchGestureRecognizer) {
        let minScale: Float = 0.1
        let maxScale: Float = 3.0
        
        let currentScale = anchor.transform.scale.x
        var newScale = currentScale * Float(g.scale)
        newScale = max(minScale, min(maxScale, newScale))

        let pinchLocation = g.location(in: self)
        if let worldPoint = worldPointOnGround(at: pinchLocation) {
            
            let inverse = simd_inverse(anchor.transform.matrix)
            let localPoint4 = inverse * SIMD4<Float>(worldPoint, 1)
            let localPoint = SIMD3<Float>(localPoint4.x, localPoint4.y, localPoint4.z)
            let rotated = anchor.transform.rotation.act(localPoint * newScale)
            let newTranslation = worldPoint - rotated

            anchor.transform.scale = SIMD3<Float>(repeating: newScale)
            anchor.transform.translation = SIMD3<Float>(
                newTranslation.x,
                anchor.transform.translation.y,
                newTranslation.z
            )
            translationXZ = SIMD2<Float>(newTranslation.x, newTranslation.z)
        } else {
            anchor.transform.scale = SIMD3<Float>(repeating: newScale)
        }
        
        g.scale = 1.0
    }

    private func worldPointOnGround(at location: CGPoint) -> SIMD3<Float>? {
        guard let ray = ray(through: location) else { return nil }
        let directionY = ray.direction.y
        if abs(directionY) < 0.0001 { return nil }
        let t = -ray.origin.y / directionY
        if t < 0 { return nil }
        return ray.origin + ray.direction * t
    }
    
    //MARK: - Camera
    
    func setupCameraToFit() {
        
        if isForWelcome {
            
            let dist: Float = 3.3
            let target = SIMD3<Float>(0, 0, 0)
            let from = SIMD3<Float>(0, dist * 0.8, dist)

            addCamera(target: target, from: from)
            return
        }
        
        guard let size = worldSize else { return }

        let dist = cameraDistanceToFit(size: size, verticalFOVDegrees: 60, margin: 1.7)

        let target = SIMD3<Float>(0, 0, 0)
        let from = SIMD3<Float>(0, dist * 0.8, dist)

        addCamera(target: target, from: from)
    }
    
    private func addCamera(target: SIMD3<Float>, from: SIMD3<Float>) {
        let camera = PerspectiveCamera()
        camera.look(at: target, from: from, relativeTo: nil)

        let cameraAnchor = AnchorEntity(world: .zero)
        cameraAnchor.addChild(camera)
        scene.addAnchor(cameraAnchor)
    }
    
    private func cameraDistanceToFit(size: SIMD2<Float>, verticalFOVDegrees: Float = 60, margin: Float = 1.2) -> Float {
        let r = max(size.x, size.y) * 0.5 * margin
        let fov = verticalFOVDegrees * .pi / 180
        return max(0.2, r / tan(fov * 0.5))
    }
}

final class GestureCoordinator: NSObject, UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        guard
            let pan = gestureRecognizer as? UIPanGestureRecognizer ?? otherGestureRecognizer as? UIPanGestureRecognizer,
            pan.minimumNumberOfTouches == 2
        else { return false }
        
        return gestureRecognizer is UIPinchGestureRecognizer || otherGestureRecognizer is UIPinchGestureRecognizer
    }
}
