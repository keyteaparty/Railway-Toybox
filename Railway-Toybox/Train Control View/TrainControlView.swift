//
//  TrainControlView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/20.
//

import SwiftUI
import RealityKit

struct TrainControlView: View {
    
    let controllers: [TrainController]
    
    @State private var currentIndex: Int = 0
    
    @State private var allColor: [Color] = [.blue, .red, .green, .yellow, .purple]
    @State private var colors: [Color] = []

    @State private var highlightTask: Task<Void, Never>?
    
    init(controllers: [TrainController]) {
        self.controllers = controllers
    }

    private let displayMaxSpeed = 100.0

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            ViewThatFits {
                ControlRailPicker(colors: colors, selection: $currentIndex)
                
                compactRailPicker
            }
            
            Spacer()
            
            HStack(alignment: .bottom, spacing: 42) {
                trainSpeedView
                TrainSpeedLever(controller: currentController, color: currentColor)
            }
            .transition(
                .scale(0.97)
                .combined(with: .opacity)
                .animation(.bouncy)
            )
            .id(currentIndex)
        }
        .padding([.bottom, .horizontal], 32)
        .onChange(of: controllers.count, initial: true) { _, newValue in
            colors = controllers.indices.map { i in
                let deckIndex = i % allColor.count
                if deckIndex == 0 {
                    allColor.shuffle()
                }
                return allColor[deckIndex]
            }
            for (i, controller) in controllers.enumerated() {
                controller.color = colors[i]
            }
        }
        .onChange(of: currentIndex) {
            guard let context = currentController.context else { return }
            flashGlowOverlay(on: context.root)
        }
    }
    
    private var currentController: TrainController {
        controllers[currentIndex]
    }
    
    private var currentColor: Color {
        if colors.isEmpty {
            return .black
        }
        return colors[currentIndex]
    }
    
    private var displayCurrentSpeed: CGFloat {
        CGFloat(currentController.currentSpeed / currentController.maxSpeed) * displayMaxSpeed
    }
    
    private var displayTargetSpeed: CGFloat {
        CGFloat(currentController.targetSpeed / currentController.maxSpeed) * displayMaxSpeed
    }
    
    private var trainSpeedView: some View {
        Button {
            
        } label: {
            VStack(spacing: 0) {
                Text(Int(displayCurrentSpeed).description)
                    .font(.system(size: 28, weight: .medium))
                    .contentTransition(.numericText(countsDown: true))
                    .monospaced()
                    .animation(.smooth(duration: 0.3), value: displayCurrentSpeed)
                
                Text("Speed")
                    .padding(.bottom, 4)
                    .font(.system(size: 16, weight: .medium))
            }
            .frame(width: 90, height: 90)
            .background(.regularMaterial, in: .circle)
            .background(currentColor.quinary, in: .circle)
            .overlay(.background, in: .circle.stroke(lineWidth: 1))
            .shadow(color: currentColor.opacity(0.7), radius: 14)
            .padding(.bottom)
        }
        .buttonStyle(.scale(scale: 1.2))
    }
    
    private var compactRailPicker: some View {
        Menu {
            Picker("", selection: $currentIndex) {
                ForEach(colors.indices, id: \.self) { i in
                    Text("Rail \(i + 1)")
                }
            }
        } label: {
            HStack {
                Image(systemName: "chevron.up.chevron.down")
                    .foregroundStyle(.secondary)
                
                Text("Rail \(currentIndex + 1)")
                    .font(.title3.weight(.medium))
            }
            .padding(.init(top: 16, leading: 24, bottom: 16, trailing: 24))
            .background(.regularMaterial, in: .capsule)
            .background(currentColor.quinary, in: .capsule)
            .overlay(.background, in: .capsule.stroke(lineWidth: 1))
        }
        .shadow(color: currentColor.opacity(0.7), radius: 14)
        .tint(.primary)
    }
    
    private func flashGlowOverlay(on railRoot: Entity) {
        let sources = collectModelEntities(in: railRoot)

        let glowMat = SimpleMaterial(color: UIColor.yellow.withAlphaComponent(0.4), isMetallic: false)

        
        for source in sources.filter({ $0.components[RailComponent.self] != nil }) {
            guard let model = source.model, source.name != "Train" else { continue }
            
            let glow = ModelEntity(mesh: model.mesh, materials: [glowMat])
            glow.transform = source.transform
            glow.scale *= 1.01
            
            source.parent?.addChild(glow)
            
            Task {
                try? await Task.sleep(for: .seconds(0.7))
                glow.removeFromParent()
            }
        }
    }

    private func collectModelEntities(in root: Entity) -> [ModelEntity] {
        var result: [ModelEntity] = []

        if let m = root as? ModelEntity {
            result.append(m)
        }

        for child in root.children {
            result += collectModelEntities(in: child)
        }

        return result
    }
}

struct RailComponent: Component {}
