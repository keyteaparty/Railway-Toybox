//
//  ContentView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/05.
//

import SwiftUI
import PencilKit
import RealityKit

struct RailwayCanvasView: View {
    
    init() {
        let session = RailCanvasSession()
        let placer = CanvasImagePlacer(canvasSession: session)
        session.canvasImagePlacer = placer
        
        self.session = session
        self.canvasImagePlacer = placer
    }
    
    @AppStorage("isTutorialEnded") private var isTutorialEnded = false
    
    @Environment(\.undoManager) private var undoManager
    @Environment(TutorialCoordinator.self) private var tutorial
    
    @State private var session: RailCanvasSession
    @State private var canvasImagePlacer: CanvasImagePlacer

    var body: some View {
        ZStack(alignment: .leading) {
            RailDrawingContainerView()
                .ignoresSafeArea()
            
            Group {
                ImageControlPanel()
                    .zIndex(1)
                
                if !tutorial.isInStep(.onboarding) {
                    CanvasToolbarItems()
                        .transition(.opacity.animation(.smooth))
                }
            }
            .ignoresSafeArea(edges: [.bottom])
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { new in
            session.geometrySize = new
        }
        .fullScreenCover(isPresented: Binding(
            get: { session.isARRailWorldViewVisible },
            set: { session.isARRailWorldViewVisible = $0 })
        ) {
            arRailwayView
        }
        .overlay {
            HintBannerView()
        }
        .sheet(isPresented: Binding(
            get: { tutorial.isCanvasTutorialSheetVisible },
            set: { tutorial.isCanvasTutorialSheetVisible = $0 })
        ) {
            Task {
                guard tutorial.isInStep(.canvasTutorialSheet) else { return }
                await tutorial.incrementStep()
            }
        } content: {
            CanvasTutorialView()
        }
        .sheet(isPresented: Binding(
            get: { tutorial.isEndTutorialSheetVisible },
            set: { tutorial.isEndTutorialSheetVisible = $0 })
        ) {
            isTutorialEnded = true
            Task {
                guard tutorial.isInStep(.endTutorialSheet) else { return }
                await tutorial.incrementStep()
            }
        } content: {
            EndTutorialView()
                .presentationBackgroundInteraction(.disabled)
        }
        .onChange(of: session.strokes) { old, new in
            let loopNew = new.filter { $0.isLoop }
            let loopOld = old.filter { $0.isLoop }
            if tutorial.isInTutorial && loopOld.isEmpty && !loopNew.isEmpty {
                onFirstLoopDrawn()
            }
        }
        .task { @MainActor in
            session.scrollToCenter()
        }
        .environment(session)
        .environment(canvasImagePlacer)
        .sensoryFeedback(.pathComplete, trigger: session.startSnap?.snapPoint)
        .sensoryFeedback(.pathComplete, trigger: session.endSnap?.snapPoint)
    }
    
    private func onFirstLoopDrawn() {
        withAnimation(.smooth) {
            session.isCanvasToolsDisabled = true
        }
        session.canvas?.isDrawingEnabled = false
        Task {
            guard tutorial.isInStep(.drawLoop) else { return }
            await tutorial.incrementStep()
        }
    }
    
    @ViewBuilder
    private var arRailwayView: some View {
        let loops = session.strokes.filter { $0.isLoop }
        let images = session.images.filter { !$0.hidesAutoRail }
        
        ARRailwayView(railStrokes: loops, canvasImages: images)
            .sheet(isPresented: Binding(
                get: { tutorial.isARTutorialSheetVisible },
                set: { tutorial.isARTutorialSheetVisible = $0 })
            ) {
                Task {
                    guard tutorial.isInStep(.ARTutorialSheet) else { return }
                    await tutorial.incrementStep()
                }
            } content: {
                ARTutorialView()
            }
            .onAppear {
                session.canvas?.isDrawingEnabled = true
                session.isCanvasToolsDisabled = false
            }
    }
}

#Preview {
    RailwayCanvasView()
        .environment(TutorialCoordinator())
}

#Preview {
    
    @Previewable @State var v: Bool = false
    
    Color.red.fullScreenCover(isPresented: .constant(true)) {
        Color.blue
            .sheet(isPresented: $v) {
                Text("gggt")
            }
            .onTapGesture {
                v.toggle()
            }
    }
}
