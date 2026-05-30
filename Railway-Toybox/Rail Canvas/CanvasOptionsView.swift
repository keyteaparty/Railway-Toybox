//
//  CanvasOptionsView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/27.
//

import SwiftUI
import PencilKit

struct CanvasOptionsView: View {
    
    @Environment(RailCanvasSession.self) private var session
    @Environment(TutorialCoordinator.self) private var tutorial
    @Environment(\.dismiss) private var dismiss
    
    @State private var isTutorialAlertVisible: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            
            if !tutorial.isInTutorial {
                Button {
                    isTutorialAlertVisible.toggle()
                } label: {
                    optionButtonLabel("Start tutorial", systemImage: "text.book.closed", tintColor: .blue)
                }
                .alert("Start the tutorial?", isPresented: $isTutorialAlertVisible) {
                    Button("Cancel", role: .cancel) {
                        isTutorialAlertVisible.toggle()
                        dismiss()
                    }
                    Button("Start Tutorial") {
                        dismiss()
                        session.resetCanvas()
                        tutorial.startTutorial()
                    }
                } message: {
                    Text("This will reset your current canvas.\nThe tutorial cannot be stopped once started.")
                }
                
                Divider()
            }
            
            VStack(spacing: 10) {
                Toggle("Show scenery", isOn: Binding(
                    get: { session.isSceneryVisible },
                    set: { session.isSceneryVisible = $0 })
                )
                .padding(.horizontal, 8)
                .opacity(tutorial.isInTutorial ? 0.4 : 1.0)
                
                Button {
                    updateScenery()
                } label: {
                    optionButtonLabel("Regenerate scenery", systemImage: "arrow.clockwise", tintColor: .green)
                }
                .disabled(!session.isSceneryVisible)
            }
            .disabled(tutorial.isInTutorial)
            
            Divider()
            
            Toggle("Draw with finger", isOn: Binding(
                get: { session.canvas?.drawingPolicy == .anyInput },
                set: {
                    session.canvas?.drawingPolicy = $0 ? .anyInput : .pencilOnly
                    session.scrollView?.panGestureRecognizer.minimumNumberOfTouches = $0 ? 2 : 1
                })
            )
            .padding(.horizontal, 8)
        }
        .padding()
        .frame(width: 280)
        .presentationBackground(.regularMaterial)
    }
    
    private func optionButtonLabel(_ title: String, systemImage: String, tintColor: Color) -> some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
            .background(.quinary, in: .capsule)
            .tint(tintColor)
    }
    
    private func updateScenery() {
        session.scrollView?.updateSceneryStickers()
    }
}

#Preview {
    CanvasOptionsView()
        .environment(RailCanvasSession())
        .environment(TutorialCoordinator())
}
