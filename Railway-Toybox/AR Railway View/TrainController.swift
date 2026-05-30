//
//  TrainBulder.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/14.
//

import RealityKit
import Combine
import SwiftUI
 
@Observable
class TrainController {
    
    weak var context: RailwayWorldContext?
    
    var currentSpeed: Float
    var targetSpeed: Float
    var color: Color = .blue
    var yOffset: Float = 1.0
    
    let maxSpeed: Float = 7.0
    
    private(set) var trainEntity1: Entity?
    private(set) var trainEntity2: Entity?
    
    private var updateSub: Cancellable?
    
    private let trainPath: [SIMD3<Float>]
    private let trainDistances: [Float]

    // Distance traveled along the path
    private var distance: Float = 0
    
    private var trainSize: SIMD3<Float> = [0.1, 0.1, 0.3]

    // Motion tuning
    private var acceleration: Float = 0.25
    private var deceleration: Float = 0.35


    private var tangentLookahead: Float = 0.05

    private var orientationSmoothing: Float = 0.5

    private var smoothedOrientation: simd_quatf?
    
    init(for context: RailwayWorldContext) {
        let path = context.railPolyline
        self.context = context
        self.trainPath = path
        self.trainDistances = Self.makeCumulativeDistances(from: path)
        self.targetSpeed = 0
        self.currentSpeed = 0
    }
    
    func setupTrainEntity() {
        if let loaded = try? ModelEntity.load(named: entityName) {
            loaded.name = "Train"
            loaded.orientation = simd_quatf(angle: -.pi, axis: [1, 0, 0])
            loaded.transform.scale = SIMD3<Float>(repeating: 0.2)
            self.trainEntity1 = loaded
        } else {
            let mesh = MeshResource.generateBox(size: trainSize, cornerRadius: 0.01)
            let material = SimpleMaterial(color: .red, isMetallic: false)
            let model = ModelEntity(mesh: mesh, materials: [material])
            model.name = "Train"
            self.trainEntity1 = model
        }
        
        updateTrainTransform()
    }
    
    private var entityName: String {
        switch color {
        case .red:
            "redTrain"
        case .blue:
            "blueTrain"
        case .green:
            "greenTrain"
        case .yellow:
            "yellowTrain"
        case .purple:
            "purpleTrain"
        default:
            ""
        }
    }

    func addTrainEntity(to parent: Entity) {
        
        guard let trainEntity1 else { return }
        if trainEntity1.parent == nil {
            parent.addChild(trainEntity1)
        }
    }

    func start(in scene: RealityKit.Scene) {
        stop()
        updateTrainTransform()

        updateSub = scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            guard let self else { return }
            let dt = Float(event.deltaTime) // seconds
            self.step(dt: dt)
            //print(dt)
        }
    }

    func stop() {
        updateSub?.cancel()
        updateSub = nil
    }

    private func step(dt: Float) {
        guard trainPath.count >= 2,
              let totalLength = trainDistances.last,
              totalLength > 0 else { return }

        let clampedDT = min(dt, 0.1)

        let rate = (targetSpeed >= currentSpeed) ? acceleration : deceleration
        currentSpeed = moveToward(current: currentSpeed, target: targetSpeed, maxDelta: rate * clampedDT)

        distance += currentSpeed * clampedDT

        distance = distance.truncatingRemainder(dividingBy: totalLength)
        if distance < 0 { distance += totalLength }

        updateTrainTransform()
    }
    
    private func moveToward(current: Float, target: Float, maxDelta: Float) -> Float {
        if current < target { return min(current + maxDelta, target) }
        if current > target { return max(current - maxDelta, target) }
        return current
    }

    private func updateTrainTransform() {
        guard let trainEntity1, trainPath.count >= 2 else { return }

        let pos = samplePosition(at: distance)
        trainEntity1.position = SIMD3<Float>(pos.x, yOffset, pos.z)

        let totalLength = trainDistances.last ?? 0
        if totalLength > 0 {
            let ahead = wrapDistance(distance + tangentLookahead, totalLength: totalLength)
            let behind = wrapDistance(distance - tangentLookahead, totalLength: totalLength)

            let pAhead = samplePosition(at: ahead)
            let pBehind = samplePosition(at: behind)

            var f = pAhead - pBehind
            f.y = 0

            if simd_length_squared(f) > 0.000001 {
                f = simd_normalize(f)
                let yaw = atan2(f.x, f.z)
                let target = simd_quatf(angle: yaw, axis: [0, 1, 0])

                if orientationSmoothing >= 1 {
                    smoothedOrientation = target
                } else if orientationSmoothing <= 0 {
                    if let current = smoothedOrientation {
                        smoothedOrientation = simd_slerp(current, target, orientationSmoothing)
                    } else {
                        smoothedOrientation = target
                    }
                }

                if let q = smoothedOrientation {
                    trainEntity1.orientation = q
                } else {
                    trainEntity1.orientation = target
                }
            }
        }
    }
    
    private func wrapDistance(_ d: Float, totalLength: Float) -> Float {
        guard totalLength > 0 else { return 0 }
        var x = d.truncatingRemainder(dividingBy: totalLength)
        if x < 0 { x += totalLength }
        return x
    }

    private func samplePosition(at dist: Float) -> SIMD3<Float> {
        guard trainPath.count >= 2 else { return SIMD3<Float>(0, 0, 0) }
        
        var idx = 0
        while idx < trainDistances.count - 1 && trainDistances[idx + 1] < dist {
            idx += 1
        }

        let d0 = trainDistances[idx]
        let d1 = trainDistances[min(idx + 1, trainDistances.count - 1)]
        let p0 = trainPath[idx]
        let p1 = trainPath[min(idx + 1, trainPath.count - 1)]

        let segLen = max(0.000001, d1 - d0)
        let t = max(0, min(1, (dist - d0) / segLen))
        return simd_mix(p0, p1, SIMD3<Float>(repeating: t))
    }
    
    private static func makeCumulativeDistances(from path: [SIMD3<Float>]) -> [Float] {
        var sum: Float = 0
        var distances: [Float] = [0]
        
        for (p0, p1) in zip(path, path.dropFirst()) {
            let dist = simd_distance(p0, p1)
            sum += dist
            distances.append(sum)
        }
        
        return distances
    }

    func setTargetSpeed(_ speed: Float) {
        targetSpeed = max(0, speed)
    }

    func setCurrentSpeed(_ speed: Float) {
        currentSpeed = max(0, speed)
    }
    
    deinit {
        stop()
    }
}
