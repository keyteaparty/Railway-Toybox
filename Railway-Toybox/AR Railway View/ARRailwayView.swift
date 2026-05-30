//
//  ARRailwayView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/20.
//

import SwiftUI
import RealityKit
import PencilKit

struct ARRailwayView: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(TutorialCoordinator.self) private var tutorial
    @Environment(RailCanvasSession.self) private var session
    
    @State private var ARMode: ARView.CameraMode = .ar

    @State private var worldContexts: [RailwayWorldContext]
    
    @Namespace private var namespace
    
    private let worldScale: Float
    
    init(railStrokes: [Stroke], canvasImages: [CanvasImage]) {
        let scale: Float = 0.005
        
        let c1 = Self.makeContexts(from: railStrokes, worldScale: scale)
        let c2 = Self.makeContexts(from: canvasImages, worldScale: scale)
        
        self.worldContexts = c1 + c2
        self.worldScale = scale
    }
    
    var body: some View {
        VStack {
            if ARMode == .ar {
                ARRailwayWorldContainerView(
                    worldContexts: worldContexts,
                    worldScale: worldScale,
                    ARMode: .ar)
            } else {
                ARRailwayWorldContainerView(
                    worldContexts: worldContexts,
                    worldScale: worldScale,
                    ARMode: .nonAR)
            }
        }
        .ignoresSafeArea()
        .overlay(alignment: .top) {
            HStack {
                dismissButton
                Spacer()
                ARModePicker
            }
            .padding()
            .ignoresSafeArea(edges: [.bottom])
        }
        .overlay(alignment: .bottom) {
            TrainControlView(
                controllers: worldContexts.compactMap(\.trainController)
            )
        }
        .overlay {
            HintBannerView()
        }
        .sensoryFeedback(.selection, trigger: ARMode)
    }
    
    private static func makeContexts(from strokes: [Stroke], worldScale: Float) -> [RailwayWorldContext] {
        strokes.compactMap { stroke in
            guard let context = RailwayWorldContext(
                railStroke: stroke,
                worldScale: worldScale)
            else {
                return nil
            }
            context.trainController = TrainController(for: context)
            
            return context
        }
    }
    
    private static func makeContexts(from canvasImages: [CanvasImage], worldScale: Float) -> [RailwayWorldContext] {
        canvasImages.compactMap { image in
            guard
                let stroke = image.subjectContour,
                let context = RailwayWorldContext(railStroke: stroke, canvasImage: image, worldScale: worldScale)
            else {
                return nil
            }
            context.trainController = TrainController(for: context)
            
            return context
        }
    }
    
    private var dismissButton: some View {
        Button {
            session.temporaryHint = nil
            session.canvas?.isDrawingEnabled = true
            session.isCanvasToolsDisabled = false
            dismiss()
            
            Task {
                guard tutorial.isInStep(.dismissARView) else { return }
                await tutorial.incrementStep()
            }
        } label: {
            Image(systemName: "xmark")
                .fontWeight(.semibold)
                .padding()
                .background(.regularMaterial, in: .circle)
                .shadow(color: .black.opacity(0.12), radius: 10)
                .overlay(.background, in: .circle.stroke(lineWidth: 1))
        }
        .tint(.primary)
        .buttonStyle(.scale(scale: 1.2))
        .opacity(isDismissDisable ? 0.4 : 1.0)
        .disabled(isDismissDisable)
    }
    
    private var isDismissDisable: Bool {
        tutorial.isInTutorial && !tutorial.isInStep(.dismissARView)
    }
    
    private var ARModePicker: some View {
        HStack(spacing: 0) {
            ARModeSegmentButton("AR", mode: .ar)
            
            if !tutorial.isInTutorial {
                ARModeSegmentButton("Object", mode: .nonAR)
            }
        }
        .background(.regularMaterial, in: .capsule)
        .shadow(color: .black.opacity(0.15), radius: 10)
        .overlay(.background, in: .capsule.stroke(lineWidth: 1))
    }
    
    @ViewBuilder
    private func ARModeSegmentButton(_ title: String, mode: ARView.CameraMode) -> some View {
        let isSelected = (ARMode == mode)
        Button {
            withAnimation(.smooth) {
                ARMode = mode
            }
        } label: {
            Text(title)
                .font(.body)
                .fontWeight(isSelected ? .medium : .regular)
                .frame(width: 96, height: 52)
                .contentShape(.rect)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(.quinary)
                            .padding(6)
                            .matchedGeometryEffect(id: "selection", in: namespace)
                    }
                }
        }
        .buttonStyle(.scale(scale: 0.96))
    }
}
