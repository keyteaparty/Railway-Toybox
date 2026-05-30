//
//  EntitySpinController.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/25.
//

import UIKit
import Combine
import RealityKit

class EntitySpinController {
    
    private var sub: Cancellable?
    private weak var target: Entity?

    func start(target: Entity, radiansPerSecond: Float = 0.4) {
        self.target = target

        sub?.cancel()
        sub = target.scene?.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            guard let e = self?.target else { return }
            let dt = Float(event.deltaTime)
            let dq = simd_quatf(angle: radiansPerSecond * dt, axis: [0, 1, 0])
            e.transform.rotation = dq * e.transform.rotation
        }
    }

    func stop() {
        sub?.cancel()
        sub = nil
        target = nil
    }
}
