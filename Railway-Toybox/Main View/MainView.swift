//
//  MainView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/23.
//

import SwiftUI

struct MainView: View {
    
    @AppStorage("isTutorialEnded") private var isTutorialEnded = false
    
    init() {
        let tutorial = TutorialCoordinator()
        self.tutorial = tutorial
        
        if !isTutorialEnded {
            tutorial.startTutorial()
        }
    }
    
    @State private var tutorial: TutorialCoordinator
    
    var body: some View {
        RailwayCanvasView()
            .ignoresSafeArea(edges: [.bottom])
            .overlay {
                if tutorial.isOnboardingViewVisible {
                    OnboardingView()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .environment(tutorial)
            .animation(.smooth(duration: 0.3), value: tutorial.isOnboardingViewVisible)
    }
}

#Preview {
    MainView()
}
