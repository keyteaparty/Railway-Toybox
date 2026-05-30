//
//  TrainSpeedLever.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/21.
//

import SwiftUI

struct TrainSpeedLever: View {
    
    var controller: TrainController
    var color: Color
    
    init(controller: TrainController, color: Color) {
        self.controller = controller
        self.color = color
    }
    
    @Environment(TutorialCoordinator.self) private var tutorial
    
    @State private var knobOffset: CGFloat = .zero
    @State private var transY: CGFloat = .zero
    
    @GestureState private var isDragging: Bool = false
    
    private let height = 230.0
    private let knobHeight = 44.0

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 10)
                .fill(.black.opacity(0.65))
                .frame(width: 50)
                .overlay {
                    LeverKnob(
                        color: color,
                        height: knobHeight,
                        offsetY: knobOffset
                    )
                    .gesture(dragGesture)
                }
                .zIndex(1)
            
            VStack {
                Spacer()
                
                Group{
                    Image(systemName: "arrowtriangle.up.fill")
                    Spacer()
                    Image(systemName: "arrowtriangle.down.fill")
                }
                .font(.system(size: 20))
                .foregroundStyle(.secondary)
                
                Spacer()
                
                Image(systemName: "tachometer")
                    .font(.system(size: 24, weight: .semibold))
            }
            .padding(.bottom)
            .frame(width: 50)
            
        }
        .padding(.vertical, 18)
        .padding(.leading, 14)
        .frame(height: height)
        .background {
            let shape = RoundedRectangle(cornerRadius: 20)
            shape
                .fill(.regularMaterial)
                .overlay(.background.quaternary, in: shape.stroke(lineWidth: 1))
                .background(color.quaternary, in: shape)
                .shadow(color: color.opacity(0.7), radius: 14)
        }
        .opacity(isLeverDisabled ? 0.4 : 1)
        .overlay {
            if isLeverDisabled {
                Color.clear
            }
        }
        .onAppear {
            let targetSpeed = controller.targetSpeed
            defer {
                transY = knobOffset
            }
            if targetSpeed <= 0 {
                knobOffset = offsetLimit
                return
            }
            if targetSpeed >= controller.maxSpeed {
                knobOffset = offsetLimit * -1
                return
            }
            let normalize = CGFloat(targetSpeed) / maxSpeed
            knobOffset = offsetLimit * (1 - 2 * normalize)
        }
        .animation(.smooth, value: isLeverDisabled)
    }
    
    private var isLeverDisabled: Bool {
        if tutorial.isInTutorial, let id = tutorial.stepID {
            return id < TutorialStep.slideUpLever.rawValue
        } else {
            return false
        }
    }
    
    private var currentTarget: CGFloat {
        CGFloat(controller.targetSpeed)
    }
    
    private var offsetLimit: CGFloat {
        height / 2 - (22 + knobHeight / 2)
    }
    
    private var maxSpeed: CGFloat {
        CGFloat(controller.maxSpeed)
    }
    
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isDragging) { _, state, _ in
                state = true
            }
            .onChanged { value in
                let h = value.translation.height + transY
                knobOffset = max(-offsetLimit, min(h, offsetLimit))
                let normalize = 1 - (knobOffset + offsetLimit) / (2 * offsetLimit)
                let speed = Float(normalize * maxSpeed)
                controller.setTargetSpeed(speed)
            }
            .onEnded { _ in
                transY = knobOffset
                
                guard tutorial.isInStep(.slideUpLever), controller.targetSpeed > 0 else {
                    return
                }
                Task {
                    guard tutorial.isInStep(.slideUpLever) else { return }
                    await tutorial.incrementStep()
                }
            }
    }
}

private struct LeverKnob: View {
    
    let color: Color
    let height: CGFloat
    let offsetY: CGFloat
    
    private let shape = RoundedRectangle(cornerRadius: 12)
    
    var body: some View {
        shape
            .fill(leverGradient)
            .frame(width: 110)
            .overlay(.quaternary, in: shape.stroke(lineWidth: 2))
            .frame(height: height)
            .offset(y: offsetY)
    }
    
    private var leverGradient: LinearGradient {
        let mixed = color.mix(with: .black, by: 0.15)
        return LinearGradient(
            stops: [
                .init(color: mixed, location: 0.2),
                .init(color: color, location: 0.5),
                .init(color: mixed, location: 0.8)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
